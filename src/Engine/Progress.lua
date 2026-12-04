-- Fortschritt: ist eine Handlung erledigt, und gilt ein Schritt ueberhaupt für diesen Charakter?
local _, ns = ...
local P = {}
ns.Progress = P
local S = ns.State

-- Handlungen, die einen Schritt erst abschliessen, wenn sie erledigt sind.
P.BLOCKING = {
    accept = true, turnin = true, complete = true, collect = true, xp = true, train = true,
    hs = true, home = true, fly = true, fp = true, zone = true, subzone = true, abandon = true,
    aura = true, reputation = true,
}
-- Reise-Handlungen: gelten auch als erledigt, wenn du das Ziel auf anderem Weg erreicht hast
-- (siehe Runner, "überholt"). Ein Ruhestein auf Abklingzeit darf die Route nie anhalten.
-- home zählt dazu: Ruhestein-Orte ohne Gebiets-ID lassen sich nur über das Ereignis erkennen; bist du schon
-- am nächsten Wegpunkt, hast du dich gegen das Binden entschieden (oder warst schon gebunden).
P.TRAVEL = { hs = true, fly = true, zone = true, subzone = true, fp = true, home = true }
local DEFAULT_RADIUS = 10 -- Yards

-------------------------------------------------------------------------------
-- Berufe entlang der Route (Erste Hilfe, Kochen, Angeln), je Charakter abschaltbar (ns.cdb.professions).
-- Die Guides haben für jeden Beruf zwei Wege: einen für "Beruf vorhanden" und einen für "Beruf fehlt"
-- (Duskwood: Wölfe töten mit Fleisch fürs Kochen oder ohne). Abgeschaltet heißt deshalb: Ultima rechnet
-- mit Stufe 0, als hättest du den Beruf nie gelernt. Zusätzlich fallen Schritte weg, die den Beruf
-- beibringen oder hochziehen (Lehrer, "Kochen auf 50 bringen"), solange sie keine Quest und keine
-- Reise enthalten. Lehrer-Zauber laut Routen-Daten: "Train Cooking" 2550, "Train First Aid" 3273,
-- "Train Journeyman First Aid" 3274, "Level First Aid to 80" 7934, "Train Fishing" 7734.
-------------------------------------------------------------------------------
P.PROFESSIONS = { "firstaid", "cooking", "fishing" }
local PROFESSION_TRAIN = { [2550] = "cooking", [3273] = "firstaid", [3274] = "firstaid", [7934] = "firstaid",
    [7734] = "fishing" }
local KEEPS_STEP = { accept = true, turnin = true, complete = true, zone = true, subzone = true, fly = true,
    fp = true, hs = true, home = true }

function P.ProfessionOff(name)
    local list = ns.cdb and ns.cdb.professions
    return list ~= nil and name ~= nil and list[name] == false
end

-- Schritt dient nur einem abgeschalteten Beruf (Lehrer besuchen, Beruf hochziehen)?
local function ProfessionOnly(step)
    local hit = false
    for _, a in ipairs(step.a) do
        local tag = a[1]
        if KEEPS_STEP[tag] then return false end
        if (tag == "train" or tag == "trainskip") and P.ProfessionOff(PROFESSION_TRAIN[a.sp]) then hit = true end
        -- Ziel "Beruf auf Stufe X" oder Hochzieh-Schritt ("zeigen, solange unter X", X > 1)
        if tag == "skill" and P.ProfessionOff(a.name) and (not a.skip or (not a.rev and (a.lvl or 0) > 1)) then
            hit = true
        end
    end
    return hit
end

-- Quest beim Questgeber nicht im Angebot (Voraussetzung fehlt, Level zu niedrig): Annahme blockiert nicht.
-- Wird beim Gespräch mit dem Questgeber gesetzt (Live.lua) und bei Levelaufstieg geleert.
local function Unavailable(q)
    return ns.cdb and ns.cdb.unavail and ns.cdb.unavail[q] == true
end

-------------------------------------------------------------------------------
-- Questreihen: maßgeblich aus QuestieDB (Feld 22 nextQuestInChain, data/Chains.lua), als Fallback die
-- Heuristik aus den Routen (gleicher Titel bei Abgabe/Annahme im selben Schritt). Die Heuristik darf keine
-- Rückwärtskante, keinen Zyklus und keine Kante erzeugen, die einer QuestieDB-Kante widerspricht
-- (Audit 2026-11-23, H7: Uldaman 725/726).
-------------------------------------------------------------------------------
local chainNext, chainRoutes, chainData = {}, nil, nil

local function ChainTitle(t)
    if type(t) ~= "string" then return nil end
    local title = t:match("^Accept%s+(.+)$") or t:match("^Turn%s+in%s+(.+)$")
    return title and title:lower():gsub("[%s%.]+", " "):gsub("^%s+", ""):gsub("%s+$", "") or nil
end

local function ChainReachable(from, target)
    local seen, queue, head = { [from] = true }, { from }, 1
    while queue[head] and head <= 80 do
        for nxt in pairs(chainNext[queue[head]] or {}) do
            if nxt == target then return true end
            if not seen[nxt] then seen[nxt] = true; queue[#queue + 1] = nxt end
        end
        head = head + 1
    end
    return false
end

function P.BuildChains(routes)
    chainNext, chainRoutes = {}, routes
    chainData = ns.chainData or {}

    -- Maßgebliche Kanten aus QuestieDB (nur Vorwärtskanten, keine Selbstkante)
    local auth = {}
    for q, nxt in pairs(chainData) do
        if type(q) == "number" and type(nxt) == "number" and q ~= nxt then
            chainNext[q] = { [nxt] = true }
            auth[q .. ">" .. nxt] = true
        end
    end

    -- Heuristik nur für Quests ohne QuestieDB-Eintrag; keine Widersprüche, keine Zyklen
    for _, r in ipairs(routes or {}) do
        for _, s in ipairs(r.s) do
            local turnins, accepts = {}, {}
            for _, a in ipairs(s.a) do
                if a.q and a[1] == "turnin" then turnins[#turnins + 1] = { a.q, ChainTitle(a.t) } end
                if a.q and a[1] == "accept" then accepts[#accepts + 1] = { a.q, ChainTitle(a.t) } end
            end
            for _, t in ipairs(turnins) do
                for _, n in ipairs(accepts) do
                    local from, to = t[1], n[1]
                    if t[2] and t[2] == n[2] and from ~= to and chainData[from] == nil
                        and not auth[to .. ">" .. from] and not ChainReachable(to, from) then
                        chainNext[from] = chainNext[from] or {}
                        chainNext[from][to] = true
                    end
                end
            end
        end
    end
end

-- Ist die Reihe schon über Quest q hinaus? Eine spätere Quest der Reihe ist im Log oder abgegeben.
function P.ChainAhead(q)
    if chainRoutes ~= ns.routes then P.BuildChains(ns.routes) end
    local seen, queue, head = { [q] = true }, { q }, 1
    while queue[head] and head <= 60 do
        for nextQ in pairs(chainNext[queue[head]] or {}) do
            if not seen[nextQ] then
                if S.OnQuest(nextQ) or S.TurnedIn(nextQ) then return true end
                seen[nextQ] = true
                queue[#queue + 1] = nextQ
            end
        end
        head = head + 1
    end
    return false
end

local function Mark(routeId, si, ai)
    local m = ns.cdb and ns.cdb.marks[routeId]
    return m and m[si .. ":" .. ai]
end

-- Fuer Ereignisse ohne abfragbaren Zustand (Ruhestein, Flug, Flugpunkt): Handlung als erledigt merken.
function P.SetMark(routeId, si, ai)
    local marks = ns.cdb.marks
    marks[routeId] = marks[routeId] or {}
    marks[routeId][si .. ":" .. ai] = true
end

local function ContainsCI(haystack, needle)
    return needle and haystack ~= "" and haystack:lower():find(needle:lower(), 1, true) ~= nil
end

-- train mit Flag-Bit 2 ("2" oder "3" in der Quelle): bezieht sich auf "Zauber NICHT bekannt"
function P.TrainReverse(a)
    return a.fl ~= nil and a.fl % 4 >= 2
end

-- Stufe einer xp-Handlung erreicht? Level lvl; away: höchstens so viele XP vor lvl; into: so viele XP in lvl;
-- pct: Anteil in lvl (wie xp der Quelle)
function P.XpReached(a)
    local level = S.Level()
    if not a.lvl then return true end
    if a.away then
        if level >= a.lvl then return true end
        if level == a.lvl - 1 then
            local xp, max = S.XP()
            return max - xp <= a.away
        end
        return false
    end
    if level > a.lvl then return true end
    if level < a.lvl then return false end
    if a.into then
        local xp = S.XP()
        return xp >= a.into
    end
    if a.pct then
        local xp, max = S.XP()
        return max > 0 and xp / max >= a.pct
    end
    return true
end

-- Ruf-Schwelle erreicht? Wie reputation der Quelle: rep < 0 = Abstand vor dem Stand,
-- rep >= 1 = absolute Punkte im Stand, 0 < rep < 1 = Anteil im Stand, rep nil/0 = Stand erreicht.
function P.ReputationMet(a, standing, earnedValue, bottomValue, topValue)
    local secret = ns.IsSecret
    if secret and (secret(standing) or secret(earnedValue) or secret(bottomValue) or secret(topValue)) then
        return nil
    end
    if not standing then return false end
    earnedValue = tonumber(earnedValue) or 0
    bottomValue = tonumber(bottomValue) or 0
    topValue = tonumber(topValue) or 0
    local replength = topValue - bottomValue
    local relativeValue
    if earnedValue < 0 then
        relativeValue = replength + earnedValue
    else
        relativeValue = earnedValue - bottomValue
    end
    local repValue = a.rep or 0
    local need = a.stand or 1
    if repValue < 0 then
        return standing >= need or (standing == need - 1 and earnedValue >= topValue + repValue)
    elseif repValue >= 1 then
        return standing > need or (standing == need and earnedValue >= bottomValue + repValue)
    elseif repValue >= 0 and repValue < 1 then
        local target = replength * repValue
        return standing > need or (standing == need and relativeValue >= target)
    end
    return standing >= need
end

-- Namen aller Bindeorte der Routen (Client-Sprache): Gebiete und Gasthäuser der Binde- und Ruhestein-Schritte
local bindNames, bindRoutes
local function KnownBindNames()
    -- Routenliste ausgetauscht oder nachgeladen: neu aufbauen
    if bindRoutes ~= ns.routes or (ns.routes and bindNames and bindNames.n ~= #ns.routes) then bindNames = nil end
    if bindNames then return bindNames end
    local names, any = {}, false
    for _, r in ipairs(ns.routes or {}) do
        for _, s in ipairs(r.s) do
            for _, a in ipairs(s.a) do
                if a[1] == "home" or a[1] == "hs" then
                    for _, id in ipairs({ a.area or false, a.parea or false }) do
                        local n = id and S.AreaName(id)
                        if n then names[n], any = true, true end
                    end
                    for _, id in ipairs(a.alt or {}) do
                        local n = S.AreaName(id)
                        if n then names[n], any = true, true end
                    end
                end
            end
        end
    end
    if any then -- erst merken, wenn der Client Gebietsnamen liefert
        bindNames, bindRoutes = names, ns.routes
        names.n = #(ns.routes or {})
    end
    return names
end

-- Ruhestein nachweislich woanders gebunden? Nur, wenn der Bindeort bekannt ist, keiner der Namen dieses Ortes
-- (Gebiet, Gasthäuser) ist und ein anderer bekannter Bindeort der Routen ist.
local function BoundElsewhere(a)
    local bound = S.BindLocation()
    if not bound then return false end
    local known = false
    for _, id in ipairs({ a.area or false, a.parea or false }) do
        local n = id and S.AreaName(id)
        if n then
            known = true
            if n == bound then return false end
        end
    end
    for _, id in ipairs(a.alt or {}) do
        if S.AreaName(id) == bound then return false end
    end
    return known and KnownBindNames()[bound] == true
end

-- Erledigt-Pruefung je Handlung. ctx = { routeId, si, ai } für Ereignis-Marken.
function P.Done(a, ctx)
    local tag = a[1]
    if tag == "accept" then return S.OnQuest(a.q) or S.TurnedIn(a.q) or Unavailable(a.q) or P.ChainAhead(a.q) end
    -- Abgabe einer Quest, die nicht im Log ist: nie angenommen oder abgebrochen, nichts abzugeben
    if tag == "turnin" then
        if S.TurnedIn(a.q) or not S.OnQuest(a.q) then return true end
        -- optionale Abgabe: nur, wenn die Quest schon fertig ist; sonst hält sie die Route nicht an
        return a.opt == true and S.HasOpenObjectives(a.q) == true
    end
    if tag == "complete" then
        if S.TurnedIn(a.q) then return true end
        if not S.OnQuest(a.q) then return true end -- Quest fehlt: nicht blockieren, Annahme-Schritt zeigt es
        -- Quest als Ganzes fertig: dann ist auch jedes einzelne Ziel fertig. Bei Eskorten und
        -- Ereignis-Zielen meldet der Client das einzelne Ziel teils weiter als offen (0/1).
        if S.QuestComplete(a.q) then return true end
        if a.o then
            local finished = S.Objective(a.q, a.o)
            if finished ~= nil then return finished end
        end
        return S.QuestComplete(a.q)
    end
    if tag == "collect" then
        if a.q and (S.TurnedIn(a.q) or not S.OnQuest(a.q)) then return true end
        return S.ItemCount(a.i) >= (a.n or 1)
    end
    if tag == "xp" then
        if not a.lvl then return true end
        local reached = P.XpReached(a)
        if a.rev then return not reached end
        return reached
    end
    -- Flag-Bit 2: umgekehrt, erledigt, solange der Zauber NICHT bekannt ist (wie train der Quelle)
    if tag == "train" or tag == "trainskip" then return S.KnowsSpell(a.sp) ~= P.TrainReverse(a) end
    if tag == "aura" then
        if not a.id then return true end
        local ok = S.Aura(a.id, a.unit, a.dur, a.st)
        if ok == nil then return false end -- geheim/geschützt: nicht als erledigt annehmen
        return ok ~= (a.rev == true)
    end
    if tag == "reputation" then
        if not a.fac or not a.stand then return true end
        local standing, earned, bottom, top = S.Reputation(a.fac)
        if not standing then return false end
        local met = P.ReputationMet(a, standing, earned, bottom, top)
        if met == nil then return false end
        return met ~= (a.below == true)
    end

    if tag == "abandon" then return not S.OnQuest(a.q) end
    if tag == "zone" then
        if a.zm then return S.InMap(a.zm) end
        return ContainsCI(S.ZoneText(), a.to)
    end
    if tag == "fly" then
        -- Zielflugpunkt unbekannt: das setzt Assist.lua beim Öffnen der Flugkarte als Marke (Beleg statt Vermutung)
        return (ctx and Mark(ctx.routeId, ctx.si, ctx.ai)) or ContainsCI(S.SubzoneText(), a.to)
            or ContainsCI(S.ZoneText(), a.to)
    end
    if tag == "subzone" then
        local name = S.AreaName(a.area)
        return name ~= nil and S.SubzoneText() == name
    end
    if tag == "home" then
        if a.area and S.BoundTo(a.area) then return true end
        -- Gebiet aus dem Ortsnamen (Konverter, QuestieDB-Gebietsliste): sprachunabhängig wie area
        if a.parea and S.BoundTo(a.parea) then return true end
        -- im Gasthaus desselben Ortes gebunden (Deepwater Tavern für Menethil Harbor)
        for _, id in ipairs(a.alt or {}) do if S.BoundTo(id) then return true end end
        if a.place and S.BoundToName(a.place) then return true end
        return ctx and Mark(ctx.routeId, ctx.si, ctx.ai) or false
    end
    if tag == "fp" then
        -- schon bekannt (beim Flugmeister gemerkt): nichts zu holen
        if a.to and ns.KnowsTaxi and ns.KnowsTaxi(a.to) then return true end
        return ctx and Mark(ctx.routeId, ctx.si, ctx.ai) or false
    end
    if tag == "hs" then
        -- "Hearth to Nijel's Point", der Ruhestein ist aber eindeutig an einem anderen bekannten Bindeort gebunden:
        -- dort führt er nicht hin, nichts zu tun; der Reiseplaner führt zum nächsten Ziel (Bericht 2026-12-01).
        -- Unbekannte Namen (Gasthaus ohne Beleg, Standard-Bindung neuer Figuren) ändern nichts.
        if a.area and BoundElsewhere(a) then return true end
        return ctx and Mark(ctx.routeId, ctx.si, ctx.ai) or false
    end
    if tag == "goto" then
        local d = S.Distance(a)
        return d ~= nil and d <= (a.r and a.r > 0 and a.r or DEFAULT_RADIUS)
    end
    return true
end

-- Ueberspring-Bedingungen eines Schritts. true = Schritt gilt nicht (wird uebersprungen).
local function SkipByAction(a)
    local tag = a[1]
    if tag == "isOnQuest" then
        for _, q in ipairs(a.ids) do if S.OnQuest(q) then return false end end
        return true
    end
    if tag == "isQuestTurnedIn" then
        for _, q in ipairs(a.ids) do if S.TurnedIn(q) then return false end end
        return true
    end
    if tag == "isQuestAvailable" then
        for _, q in ipairs(a.ids) do if S.TurnedIn(q) or S.OnQuest(q) then return true end end
        return false
    end
    if tag == "isQuestComplete" then
        for _, q in ipairs(a.ids) do if S.OnQuest(q) and S.QuestComplete(q) then return false end end
        return true
    end
    if tag == "isNotOnQuest" then
        for q in tostring(a.raw or ""):gmatch("%d+") do if S.OnQuest(tonumber(q)) then return true end end
        return false
    end
    if tag == "isQuestNotComplete" then
        for q in tostring(a.raw or ""):gmatch("%d+") do
            q = tonumber(q)
            if S.OnQuest(q) and S.QuestComplete(q) then return true end
        end
        return false
    end
    if tag == "maxlevel" then
        local n = tonumber(tostring(a.raw or ""):match("%d+"))
        return n ~= nil and S.Level() > n
    end
    if tag == "itemcount" then
        -- Schritt gilt nur bei passender Anzahl: ab n (Standard), unter n (op -1), über n (op 1), genau n (eq)
        local count = 0
        for _, i in ipairs(a.ids or { a.i }) do count = count + (S.ItemOwned(i) or 0) end
        local n = a.n or 1
        local fits = (a.eq and count == n) or (a.op == -1 and count < n) or (a.op == 1 and count > n)
            or (not a.op and not a.eq and count >= n)
        return not fits
    end
    if tag == "trainskip" then
        -- Bedingung aus ".train ID,1": entfällt, sobald der Zauber bekannt ist (",3": solange er es nicht ist).
        -- Mehrere im selben Schritt: einer reicht, wie in der Quelle.
        return S.KnowsSpell(a.sp) ~= P.TrainReverse(a)
    end
    if tag == "auraskip" then
        -- Ohne Text in der Quelle: Überspring-Bedingung (wie xpskip). Geschützt/unbekannt -> nicht entfallen.
        if not a.id then return false end
        local ok = S.Aura(a.id, a.unit, a.dur, a.st)
        if ok == nil then return false end
        return ok ~= (a.rev == true)
    end
    if tag == "xpskip" then
        -- Bedingung aus ".xp N,1": entfällt, sobald die Stufe erreicht ist; rev ("<N,1"): solange sie es nicht ist
        return P.XpReached(a) ~= (a.rev == true)
    end
    if tag == "reputationskip" then
        local standing, earned, bottom, top = S.Reputation(a.fac)
        if not standing then return false end
        local met = P.ReputationMet(a, standing, earned, bottom, top)
        if met == nil then return false end
        return met == (not a.below)
    end
    if tag == "skill" and a.skip and a.lvl then
        -- Schritt entfällt, sobald die Bedingung erfüllt ist ("Kochen 10 farmen" bei Kochen 38)
        -- abgeschalteter Beruf zählt als nie gelernt (Stufe 0), siehe P.ProfessionOff
        local level = P.ProfessionOff(a.name) and 0 or S.SkillLevel(a.name)
        if level == nil then return false end -- Stufe unbekannt: Schritt lieber zeigen
        return (level >= a.lvl) ~= (a.rev == true)
    end
    if tag == "zoneskip" then
        local inZone
        if a.zm then inZone = S.InMap(a.zm) else inZone = ContainsCI(S.ZoneText(), a.to) end
        if a.flag and tonumber(a.flag) and tonumber(a.flag) % 2 == 1 then return not inZone end
        return inZone
    end
    if tag == "dungeon" then
        -- ".dungeon X": nur mit eingeschalteten Dungeon-Schritten; ".dungeon !X": umgekehrt, der Weg ohne Dungeon
        local name, negate = a.to, false
        if type(name) == "string" and name:sub(1, 1) == "!" then name, negate = name:sub(2), true end
        local enabled = ns.db ~= nil and (ns.db.dungeonSteps or (ns.db.dungeons ~= nil and ns.db.dungeons[name])) and true or false
        if negate then return enabled end
        return not enabled
    end
    if tag == "subzoneskip" then
        -- entfällt im Unterzonen-Gebiet (Flag 1: außerhalb; Flag 2: nur ohne Karte, also im Dungeon), Audit H3
        local name = S.AreaName(a.area)
        if not name then return false end
        local inside = S.SubzoneText() == name or S.ZoneText() == name
        if a.flag and a.flag % 4 >= 2 then inside = inside and not S.HasMap() end
        return inside ~= (a.flag ~= nil and a.flag % 2 == 1)
    end
    if tag == "cooldown" then
        -- entfällt, solange mehr (op 1) bzw. weniger (op -1) als rem Sekunden Abklingzeit übrig sind
        local start, duration = S.Cooldown(a.ctype, a.cid)
        local now = S.Now()
        if not (start and now) then return false end
        local target = start + duration - (a.rem or 2)
        local op = a.op or 1
        return now * op < target * op
    end
    if tag == "money" then
        -- "<X": entfällt, solange du weniger als X Gold hast; ">X": sobald du so viel hast (wie money der Quelle)
        local prefix, amount = tostring(a.cmp or ""):match("^([<>])%s*(%d+%.?%d*)")
        local money = S.Money()
        if not (prefix and money) then return false end
        return (prefix == ">") == (money >= tonumber(amount) * 1e4)
    end
    return false
end

-- Gilt der Schritt für diesen Charakter und Zustand?
function P.Applies(step, player)
    if not ns.Cond.Eval(step.c, player) then return false end
    if ProfessionOnly(step) then return false end
    for _, a in ipairs(step.a) do
        if ns.Cond.Eval(a.c, player) and SkipByAction(a) then return false end
    end
    return true
end

-- Hinweise, die für diesen Charakter gelten ("<< Warrior" an der Zeile). en: englische Fassung (hEn), falls
-- übersetzt; die Bedingungen hängen am Index und gelten für beide Fassungen.
local EMPTY = {}
function P.Hints(step, player, en)
    local list = (en and step.hEn) or step.h
    if not list then return EMPTY end
    if not step.hc then return list end
    local out = {}
    for i, h in ipairs(list) do
        if not step.hc[i] or ns.Cond.Eval(step.hc[i], player) then out[#out + 1] = h end
    end
    return out
end

-- "erledigt mit"-Ziel für diesen Charakter: die erste geltende Zeile der Quelle (cwl in Reihenfolge)
function P.Cw(step, player)
    if not step.cwl then return step.cw end
    for _, e in ipairs(step.cwl) do
        if not e[2] or ns.Cond.Eval(e[2], player) then return e[1] end
    end
    return nil
end

-- Optional für diesen Charakter? "#optional << Rogue" macht den Schritt nur für Schurken optional.
function P.Optional(step, player)
    if step.o then return true end
    if step.oc then
        for _, c in ipairs(step.oc) do
            if ns.Cond.Eval(c, player) then return true end
        end
    end
    return false
end

-- Handlungen, die für diesen Charakter gelten.
function P.Actions(step, player)
    local list = {}
    for i, a in ipairs(step.a) do
        if ns.Cond.Eval(a.c, player) then list[#list + 1] = { a = a, i = i } end
    end
    return list
end

-- Schritt erledigt? Liefert erledigt, hatBlockierendeHandlung.
function P.StepDone(step, player, routeId, si)
    local blocking = false
    for _, entry in ipairs(P.Actions(step, player)) do
        local a = entry.a
        if P.BLOCKING[a[1]] then
            blocking = true
            if not P.Done(a, { routeId = routeId, si = si, ai = entry.i }) then return false, true end
        end
    end
    return blocking, blocking
end

-- Offene blockierende Handlungen eines Schritts: Liste von { a, i }.
function P.Pending(step, player, routeId, si)
    local list = {}
    for _, entry in ipairs(P.Actions(step, player)) do
        if P.BLOCKING[entry.a[1]] and not P.Done(entry.a, { routeId = routeId, si = si, ai = entry.i }) then
            list[#list + 1] = entry
        end
    end
    return list
end

-- Hängt der Schritt an einer Abgabe, deren Quest im Log steht, aber noch nicht fertig ist?
-- Dann liefert die Funktion die Quest-ID. Annahmen im selben Schritt hängen meist an dieser Abgabe
-- (Folgequest) und zählen mit; jede andere offene Handlung macht den Schritt zu einem normalen Schritt.
function P.WaitsOnQuest(pending)
    local q, unknown
    for _, entry in ipairs(pending) do
        local a = entry.a
        if a[1] == "turnin" and S.OnQuest(a.q) then
            local open = S.HasOpenObjectives(a.q)
            if open == nil then unknown = true
            elseif open then q = q or a.q end
        elseif a[1] ~= "accept" then
            return nil
        end
    end
    return q, unknown
end

-- Folgequest einer nie begonnenen Reihe? Offen sind nur Annahmen, und der Schritt gibt eine Quest ab,
-- die weder im Log steht noch je abgegeben wurde. Dann bietet der NPC die Folgequest nicht an.
function P.ChainNotStarted(step, player, pending)
    if #pending == 0 then return false end
    for _, entry in ipairs(pending) do
        if entry.a[1] ~= "accept" then return false end
    end
    -- Quests, die dieser Schritt selbst annimmt: ihre Abgabe im selben Schritt ist keine Folgequest einer
    -- fremden Reihe ("annehmen und sofort abgeben", Lieferquests); sonst fiel der Schritt still weg
    local acceptedHere = {}
    for _, entry in ipairs(pending) do acceptedHere[entry.a.q or false] = true end
    for _, entry in ipairs(P.Actions(step, player)) do
        local a = entry.a
        if a[1] == "turnin" and a.q and not acceptedHere[a.q] and not S.OnQuest(a.q) and not S.TurnedIn(a.q) then
            return true
        end
    end
    return false
end

-- Sind nur noch Reise-Handlungen offen (Ruhestein, Flug, Zone, Flugpunkt)?
function P.OnlyTravel(pending)
    if #pending == 0 then return false end
    for _, entry in ipairs(pending) do
        if not P.TRAVEL[entry.a[1]] then return false end
    end
    return true
end
