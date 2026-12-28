-- Offline-Test der Ultima-Engine gegen die echte Datenbank: ein simulierter Charakter spielt Routen durch.
-- Aufruf aus dem Projektordner: lua tools/test-engine.lua
local ns = {}
local function load(path) assert(loadfile(path))("UltimaLevelingXP", ns) end
for _, f in ipairs({ "src/Core.lua", "src/Locale/Locale.lua", "src/Locale/enUS.lua", "src/Locale/deDE.lua",
    "src/Engine/Conditions.lua", "src/Engine/State.lua", "src/Engine/Progress.lua",
    "src/Engine/Text.lua", "src/Engine/Runner.lua" }) do
    load(f)
end
for _, f in ipairs({ "data/Routes_A.lua", "data/Routes_B.lua" }) do assert(loadfile(f))() end
ns.routes = UltimaRouteData
-- Oberflächen-Sprache Deutsch: die Text-Prüfungen unten erwarten deutsche Texte
ns.InitDB({ lang = "deDE", langChosen = true }, {})
local S, R, P = ns.State, ns.Runner, ns.Progress

-------------------------------------------------------------------------------
-- Simulierte Spielwelt
-------------------------------------------------------------------------------
local W = {}
local function ResetWorld(level)
    if ns.cdb then ns.cdb.pointer, ns.cdb.manual, ns.cdb.marks, ns.cdb.open, ns.cdb.unavail = {}, {}, {}, {}, {} end
    W = { level = level, xp = 0, onLog = {}, turned = {}, obj = {}, all = {}, items = {}, known = {},
        auras = {}, reps = {}, zone = "Westfall", subzone = "", pos = nil, map = 1436, bound = nil }
end
ResetWorld(13)
local player = { race = "Human", class = "PALADIN", faction = "Alliance", game = "FOREVER", sex = 2, locale = "enUS" }
S.Player = function() player.level = W.level; return player end
S.Level = function() return W.level end
S.XP = function() return W.xp, 1000 end
S.OnQuest = function(q) return W.onLog[q] == true end
S.TurnedIn = function(q) return W.turned[q] == true end
S.QuestComplete = function(q) return W.all[q] == true end
S.Objective = function(q, o) if not W.onLog[q] then return nil end return W.obj[q .. ":" .. o] == true, nil end
S.QuestTitle = function(q) return "Quest " .. q end
S.ItemCount = function(i) return W.items[i] or 0 end
S.ItemName = function(i) return "Item " .. i end
S.KnowsSpell = function(sp) return W.known[sp] == true end
S.SkillLevel = function() return nil end
S.SpellName = function(sp) return "Spell " .. sp end
S.Aura = function(id, unit, duration, stacks)
    local a = W.auras and W.auras[id]
    if not a then return false end
    if stacks and (a.stacks or 1) < stacks then return false end
    if duration and duration > 0 and (a.remaining or math.huge) <= duration then return false end
    return true
end
S.Reputation = function(factionID)
    local r = W.reps and W.reps[factionID]
    if not r then return nil end
    return r.standing, r.earned, r.bottom, r.top
end
S.FactionName = function(factionID) return "Faction " .. tostring(factionID) end
S.ZoneText = function() return W.zone end
S.SubzoneText = function() return W.subzone end
S.AreaName = function(area) return "Area " .. area end
S.MapName = function(m) return "Map " .. tostring(m) end
-- Quests mit Zielen: alle, für die irgendeine Route ein complete/collect enthaelt (Liefer-Quests haben keine)
local HAS_OBJECTIVES = {}
for _, r in ipairs(ns.routes) do
    for _, s in ipairs(r.s) do
        for _, a in ipairs(s.a) do
            if (a[1] == "complete" or a[1] == "collect") and a.q then HAS_OBJECTIVES[a.q] = true end
        end
    end
end
S.HasOpenObjectives = function(q) return HAS_OBJECTIVES[q] == true and W.all[q] ~= true end
S.InMap = function(m) return m ~= nil and W.map == m end
S.BoundTo = function(area) return area ~= nil and W.bound == area end
S.Distance = function(a)
    if not W.pos then return 999 end
    if W.pos == a then return 0 end
    return 999
end

-- Fuehrt eine offene Handlung im simulierten Spiel aus.
local performed = {}
local function Perform(view, si, entry)
    local a = entry.a
    local tag = a[1]
    performed[tag] = (performed[tag] or 0) + 1
    if tag == "accept" then W.onLog[a.q] = true
    elseif tag == "complete" then
        if a.o then W.obj[a.q .. ":" .. a.o] = true else W.all[a.q] = true end
        W.all[a.q] = true
    elseif tag == "turnin" then W.onLog[a.q] = nil; W.turned[a.q] = true; W.xp = W.xp + 400
        if W.xp >= 1000 then W.xp = W.xp - 1000; W.level = W.level + 1 end
    elseif tag == "collect" then W.items[a.i] = a.n or 1
    elseif tag == "xp" then
        if a.away then W.level = a.lvl - 1; W.xp = 1000 - a.away
        else
            W.level = math.max(W.level, a.lvl)
            if a.pct then W.xp = math.ceil(a.pct * 1000) end
            if a.into then W.xp = a.into end
        end
    elseif tag == "train" then W.known[a.sp] = true
    elseif tag == "abandon" then W.onLog[a.q] = nil
    elseif tag == "zone" then W.zone = a.to; W.map = a.zm
    elseif tag == "subzone" then W.subzone = "Area " .. a.area
    elseif tag == "aura" then
        if a.id then
            if a.rev then W.auras[a.id] = nil else W.auras[a.id] = { stacks = a.st or 1, remaining = (a.dur and a.dur > 0) and (a.dur + 1) or math.huge } end
        end
    elseif tag == "reputation" then
        local fac = a.fac
        if fac then
            local stand = a.stand or 1
            local rep = a.rep or 0
            local top, bottom = 3000, 0
            local earned = bottom
            if a.below then
                -- below: done when NOT met -> set just below threshold
                local targetStand = math.max(1, stand - 1)
                W.reps[fac] = { standing = targetStand, earned = 0, bottom = 0, top = 3000 }
            else
                if rep < 0 then
                    earned = top + rep -- e.g. -500 means 500 before top
                elseif rep >= 1 then
                    earned = bottom + rep
                elseif rep > 0 and rep < 1 then
                    earned = bottom + math.ceil((top - bottom) * rep)
                else
                    earned = bottom
                end
                W.reps[fac] = { standing = stand, earned = earned, bottom = bottom, top = top }
            end
        end
    elseif tag == "hs" or tag == "home" or tag == "fly" or tag == "fp" then
        P.SetMark(view.route.id, si, entry.i)
    end
end

-- Spielt die aktive Route durch. Liefert Anzahl Hauptschritte, Fehlertext bei Haenger.
local function PlayRoute(maxIter)
    local mains, lastMain, same = 0, nil, 0
    for _ = 1, maxIter do
        local view = R.Evaluate()
        if view.finished then return mains, nil, view end
        if view.main == lastMain then
            same = same + 1
            if same > 3 then
                local at = view.main or view.open[1]
                local tags = {}
                for _, e in ipairs(P.Actions(view.route.s[at], S.Player())) do tags[#tags + 1] = e.a[1] end
                return mains, ("haengt an Schritt %d (%s)"):format(at, table.concat(tags, ",")), view
            end
        else
            same, lastMain, mains = 0, view.main, mains + 1
        end
        -- Wegpunkt erreichen, dann alle offenen blockierenden Handlungen erledigen
        local wp = R.Waypoint(view)
        if wp then W.pos = wp end
        for _, si in ipairs(view.sticky) do
            for _, e in ipairs(P.Actions(view.route.s[si], S.Player())) do
                if P.BLOCKING[e.a[1]] then Perform(view, si, e) end
            end
        end
        -- Nachhol-Schritt aus einer anderen Route zuerst erledigen
        if view.catchup then
            local c = view.catchup
            for _, e in ipairs(P.Actions(c.route.s[c.si], S.Player())) do
                if P.BLOCKING[e.a[1]] then Perform(view, c.si, e) end
            end
        end
        -- Haupt-Schritt und zurueckgestellte, jetzt abgebbare Schritte (eine Route ist erst fertig,
        -- wenn auch die erledigt sind)
        local todo = {}
        if view.main then todo[#todo + 1] = view.main end
        for _, si in ipairs(view.open) do todo[#todo + 1] = si end
        for _, si in ipairs(todo) do
            for _, e in ipairs(P.Actions(view.route.s[si], S.Player())) do
                if P.BLOCKING[e.a[1]] and not P.Done(e.a, { routeId = view.route.id, si = si, ai = e.i }) then
                    Perform(view, si, e)
                end
            end
        end
    end
    return mains, "Iterationsgrenze erreicht"
end

-------------------------------------------------------------------------------
local fails = 0
local function check(label, ok, detail)
    if not ok then fails = fails + 1 end
    io.write(("%-62s %s%s\n"):format(label, ok and "OK" or "FEHLER", detail and ("  " .. detail) or ""))
end

-- Bedingungen
local function C(text, over)
    local ctx = { race = "Human", class = "PALADIN", faction = "Alliance", level = 14, game = "FOREVER", sex = 2, locale = "enUS" }
    for k, v in pairs(over or {}) do ctx[k] = v end
    return ns.Cond.Eval(text, ctx)
end
check("Bedingung 'Human' fuer Mensch", C("Human"))
check("Bedingung '!Hunter' fuer Paladin", C("!Hunter"))
check("Bedingung 'NightElf/Dwarf' fuer Mensch falsch", not C("NightElf/Dwarf"))
check("Bedingung '!NightElf !Hunter/!Dwarf !Hunter'", C("!NightElf !Hunter/!Dwarf !Hunter"))
check("Bedingung 'Dwarf Hunter/Human Hunter' fuer Paladin falsch", not C("Dwarf Hunter/Human Hunter"))
check("Bedingung Level '15' bei Level 14 falsch", not C("15"))
check("Bedingung Klammern '!(Hunter/Warrior) Human'", C("!(Hunter/Warrior) Human"))
check("Bedingung Spiel 'FOREVER'", C("FOREVER") and not C("TBC"))

-- Routenwahl
-- Seit 2026-11-17 führt "11-13 Loch Modan" (Menschen-Weg) laut Quelle in "13-15 Westfall" (vorher ging diese
-- #next-Zeile verloren). Unfertig gilt dort "Vorgänger zuerst" wie bei Darkshore unten; die Westfall-Prüfung
-- setzt daher einen gespielten Loch-Modan-Abschnitt voraus.
ns.cdb.route = nil
local lochFirst = R.FindRoute(S.Player())
check("Routenwahl Level 13 Mensch, Loch Modan unfertig: Vorgänger 11-13 Loch Modan zuerst",
    lochFirst and lochFirst.n == "11-13 Loch Modan", lochFirst and lochFirst.n)
local function PlayedLochModan()
    for _, s in ipairs(R.Get("A:route:11-13 Loch Modan").s) do
        for _, a in ipairs(s.a) do if a.q then W.turned[a.q] = true end end
    end
end
PlayedLochModan()
local best = R.FindRoute(S.Player())
check("Routenwahl Level 13 Mensch Paladin: 13-15 Westfall", best and best.n == "13-15 Westfall", best and best.n)
for q in pairs(W.turned) do W.turned[q] = nil end

-- Durchlauf Westfall. Spielwelt wie nach den Vorgaenger-Routen: Quests, die Westfall abgibt, aber nicht
-- selbst annimmt, stehen fertig im Log (sonst entfallen ihre Abgaben zu Recht).
do
    local acceptedHere, turnedHere = {}, {}
    for _, s in ipairs(R.Get("A:route:13-15 Westfall").s) do
        for _, a in ipairs(s.a) do
            if a[1] == "accept" then acceptedHere[a.q] = true end
            if a[1] == "turnin" then turnedHere[a.q] = true end
        end
    end
    for q in pairs(turnedHere) do
        if not acceptedHere[q] then W.onLog[q], W.all[q] = true, true end
    end
end
R.Load("A:route:13-15 Westfall")
local mains, err, view = PlayRoute(4000)
check("Westfall komplett durchgespielt ohne Haenger", err == nil, err or (mains .. " Hauptschritte"))
check("Westfall: Quests angenommen und abgegeben", (performed.accept or 0) > 10 and (performed.turnin or 0) > 10,
    ("%d angenommen, %d abgegeben"):format(performed.accept or 0, performed.turnin or 0))
local nextId = view and R.Advance(view)
check("Folge-Route geladen: 14-16 Darkshore", nextId == "A:route:14-16 Darkshore", tostring(nextId))

-- Einstieg mitten in der Route: halbe Westfall-Quests schon abgegeben
ResetWorld(14)
local west = R.Get("A:route:13-15 Westfall")
local turnins = {}
for _, s in ipairs(west.s) do for _, a in ipairs(s.a) do if a[1] == "turnin" then turnins[#turnins + 1] = a.q end end end
for i = 1, math.floor(#turnins / 2) do W.turned[turnins[i]] = true end
R.Load(west.id)
local v = R.Evaluate()
check("Einstieg in der Mitte: aktueller Schritt nach Schritt 1", v.main and v.main > 1, "Schritt " .. tostring(v.main))

-- Texte
local t = ns.Text.Action({ "accept", q = 6285, t = "Accept Return to Lewis" })
check("Text: Annahme mit Questname", t and t:find("Annehmen") and t:find("Quest 6285"))
check("Text: Marken werden eingefaerbt", ns.Text.Render("{enemy:Defias}"):find("|cffff5f4aDefias|r", 1, true) ~= nil)

-------------------------------------------------------------------------------
-- Haenger aus dem Spiel (2026-11-09): 16-19 Darkshore, Schritt 4 "The Cliffspring River" abgeben,
-- Quest im Log, Ziel aber nie erledigt, weil Route 14-16 uebersprungen wurde.
-------------------------------------------------------------------------------
local DS = "A:route:16-19 Darkshore"
ResetWorld(16)
ns.cdb.open = {}
W.onLog[4762], W.onLog[4740] = true, true
R.Load(DS)
v = R.Evaluate()
check("Darkshore: Haupt-Schritt bleibt die Abgabe (Schritt 4)", v.main == 4, "Schritt " .. tostring(v.main))
-- Schritt mit dem Ziel von Quest 4762 in 14-16 Darkshore (vor 2026-11-17 Nummer 185; seit #include stehen
-- eingebundene Schritte davor, die Nummer ergibt sich deshalb aus den Daten)
local goalStep
for si, s in ipairs(R.Get("A:route:14-16 Darkshore").s) do
    for _, a in ipairs(s.a) do if a[1] == "complete" and a.q == 4762 and not goalStep then goalStep = si end end
end
check("Darkshore: Ziel wird aus 14-16 Darkshore nachgeholt",
    v.catchup and v.catchup.route.id == "A:route:14-16 Darkshore" and v.catchup.si == goalStep,
    v.catchup and (v.catchup.route.id .. " #" .. v.catchup.si) or "kein Nachholen")
local wp = R.Waypoint(v)
check("Darkshore: Pfeil zeigt zum Fluss (Nachhol-Ziel), nicht zum Questgeber",
    wp and math.floor(wp.x) == -387 and math.floor(wp.y) == 7219, wp and (wp.x .. "," .. wp.y) or "kein Ziel")
W.obj["4762:1"], W.all[4762] = true, true
v = R.Evaluate()
check("Darkshore: Ziel erledigt -> kein Nachholen, Abgabe ist dran", v.main == 4 and v.catchup == nil,
    "Schritt " .. tostring(v.main))
W.onLog[4762], W.turned[4762], W.onLog[4763] = nil, true, true
v = R.Evaluate()
check("Darkshore: nach Abgabe geht es weiter", v.main and v.main > 4, "Schritt " .. tostring(v.main))
local mainsDS, errDS = PlayRoute(4000)
check("Darkshore 16-19 ab hier ohne Haenger durchgespielt", errDS == nil, errDS or (mainsDS .. " Hauptschritte"))

-- Ohne Nachhol-Quelle in der Zone: Abgabe wird zurueckgestellt, Route laeuft weiter
ResetWorld(16)
ns.cdb.open = {}
W.onLog[4762], W.onLog[4740] = true, true
local realSources = R.QuestSources
R.QuestSources = function() return {} end
R.Load(DS)
v = R.Evaluate()
check("Ohne Quelle: Abgabe zurueckgestellt, Route geht weiter", v.main and v.main > 4 and v.waiting == 1
    and ns.cdb.open[DS] and ns.cdb.open[DS][4] == 4762, "Schritt " .. tostring(v.main) .. ", wartend " .. v.waiting)
W.all[4762] = true
v = R.Evaluate()
check("Zurueckgestellte Abgabe erscheint, sobald die Quest fertig ist", v.open[1] == 4, "offen: " .. tostring(v.open[1]))
W.onLog[4762], W.turned[4762], W.onLog[4763] = nil, true, true -- abgegeben, Folgequest angenommen
v = R.Evaluate()
check("Abgegebene zurueckgestellte Quest wird vergessen", #v.open == 0 and ns.cdb.open[DS][4] == nil)
R.QuestSources = realSources

-- Quest nie angenommen: Abgabe und Folgequest werden uebersprungen
ResetWorld(16)
ns.cdb.open = {}; W.onLog[4740] = true
R.Load(DS)
v = R.Evaluate()
check("Nie begonnene Reihe: Abgabe + Folgequest uebersprungen", v.main and v.main > 4, "Schritt " .. tostring(v.main))

-- Questlog noch nicht geladen: nichts ueberspringen, Zeiger bleibt
ResetWorld(16)
ns.cdb.open = {}
ns.questsReady = false
R.Load(DS)
ns.cdb.pointer[DS] = 4
W.onLog[4762] = nil
R.Evaluate()
check("Questlog nicht geladen: Zeiger und Zurueckgestellt unveraendert",
    ns.cdb.pointer[DS] == 4 and next(ns.cdb.open[DS] or {}) == nil, "Zeiger " .. tostring(ns.cdb.pointer[DS]))
ns.questsReady = nil

-- Flugmarken: Ziel muss zum Schritt passen; ohne bekanntes Ziel nur eindeutiger Einzelflug.
local flyRoute = { id = "TEST:flights", s = { { a = {
    { "fly", to = "Stormwind" }, { "fly", to = "Ironforge" },
} } } }
local flyView = { route = flyRoute, main = 1, lead = {}, sticky = {}, with = {} }
ns.cdb.marks[flyRoute.id] = nil
check("Landung am richtigen Ziel markiert den Flug", R.MarkLanding(flyView, { name = "Stormwind" }) == 1
    and ns.cdb.marks[flyRoute.id]["1:1"] == true and not ns.cdb.marks[flyRoute.id]["1:2"])
ns.cdb.marks[flyRoute.id] = nil
check("Landung an anderem Ziel markiert keinen Flug", R.MarkLanding(flyView, { name = "Darnassus" }) == 0
    and ns.cdb.marks[flyRoute.id] == nil)
flyRoute.s[1].a = { { "fly", to = "Stormwind" } }
check("Landung ohne gemerktes Ziel markiert einen einzigen offenen Flug", R.MarkLanding(flyView, nil) == 1
    and ns.cdb.marks[flyRoute.id]["1:1"] == true)
ns.cdb.marks[flyRoute.id] = nil
ns.emptyFlightTargetSeen = nil
ns.emptyFlightTargetDiagnosis = nil
ns.missingEvents = {}
R.MarkLanding(flyView, nil)
check("Nil-Flugziel wird nicht als leeres Ziel gemeldet", ns.emptyFlightTargetSeen == nil
    and ns.emptyFlightTargetDiagnosis == nil and #ns.missingEvents == 0)
ns.cdb.marks[flyRoute.id] = nil
local emptyTargetMarked = R.MarkLanding(flyView, {})
R.MarkLanding(flyView, {})
local emptyTargetNotices = ns.emptyFlightTargetSeen and ns.emptyFlightTargetDiagnosis and 1 or 0
check("Leeres Flugziel nutzt den eindeutigen Rückfall und wird einmal gemeldet", emptyTargetMarked == 1
    and emptyTargetNotices == 1 and ns.cdb.marks[flyRoute.id]["1:1"] == true
    and #ns.missingEvents == 0)
ns.cdb.marks[flyRoute.id] = nil
local unknownNodeMarked = R.MarkLanding(flyView, { id = 999999, name = "Unknown destination" })
check("Landung ohne passenden Flugknoten wird im Debug gemerkt", unknownNodeMarked == 0
    and ns.lastFlightLanding.target == "Unknown destination" and ns.lastFlightLanding.matches == 0)
ns.lastFlightLanding = nil
flyRoute.s[1].a = { { "fly", to = "Stormwind" }, { "fly", to = "Ironforge" } }
ns.cdb.marks[flyRoute.id] = nil
check("Landung ohne gemerktes Ziel lässt zwei offene Flüge unverändert", R.MarkLanding(flyView, nil) == 0
    and ns.cdb.marks[flyRoute.id] == nil)

local realOpenObjectives = S.HasOpenObjectives
W.onLog[12345] = true
S.HasOpenObjectives = function() return nil end
local waits, unknown = P.WaitsOnQuest({ { a = { "turnin", q = 12345 } } })
check("Abgabe mit nicht geladenen Zielen bleibt ausdrücklich unbekannt", waits == nil and unknown == true)
S.HasOpenObjectives = realOpenObjectives
W.onLog[12345] = nil

local uncertain = { id = "TEST:uncertain-objective", k = "route", n = "Unbekannt", f = "A", lo = 1, hi = 60, s = {
    { a = { { "turnin", q = 12345 } } }, { a = { { "accept", q = 12346 } } },
} }
ns.routes[#ns.routes + 1] = uncertain
R.Reindex()
ns.cdb.route, ns.cdb.pointer[uncertain.id], ns.cdb.open[uncertain.id] = uncertain.id, 1, {}
ns.questsReady = true
W.onLog[12345] = true
S.HasOpenObjectives = function() return nil end
local uncertainView = R.Evaluate()
check("Unbekanntes Ziel hält Hauptschritt, parkt nichts und lässt Zeiger stehen",
    uncertainView.main == 1 and uncertainView.waiting == 0 and next(ns.cdb.open[uncertain.id]) == nil
        and ns.cdb.pointer[uncertain.id] == 1)
S.HasOpenObjectives = function() return true end
uncertainView = R.Evaluate()
check("Abgelaufene Ungewissheit läuft wie ein offenes Ziel weiter",
    uncertainView.main == 2 and uncertainView.waiting == 1 and ns.cdb.open[uncertain.id][1] == 12345)
table.remove(ns.routes)
R.Reindex()
ns.cdb.route = "A:route:13-15 Westfall"
S.HasOpenObjectives = realOpenObjectives
W.onLog[12345] = nil

-- Reise ueberholt: Ruhestein-Schritt gilt, sobald du an einem spaeteren Wegpunkt stehst
local hsRoute, hsSi, hsGoto
for _, r in ipairs(R.Candidates(S.Player(), "route")) do
    for si, s in ipairs(r.s) do
        local only = #P.Actions(s, S.Player()) > 0
        for _, e in ipairs(P.Actions(s, S.Player())) do
            if P.BLOCKING[e.a[1]] and e.a[1] ~= "hs" then only = false end
        end
        local hasHs = false
        for _, e in ipairs(P.Actions(s, S.Player())) do if e.a[1] == "hs" then hasHs = true end end
        local probe = { level = r.lo }
        for k, val in pairs(S.Player()) do if k ~= "level" then probe[k] = val end end
        if only and hasHs and not s.c and not s.cw and not s.st and not s.o and P.Applies(s, probe) then
            for j = si + 1, math.min(#r.s, si + 3) do
                for _, a in ipairs(r.s[j].a) do
                    if a[1] == "goto" and not r.s[j].c and not a.c and P.Applies(r.s[j], probe) then
                        hsGoto = a
                        break
                    end
                end
                if hsGoto then break end
            end
            if hsGoto then hsRoute, hsSi = r, si break end
        end
    end
    if hsRoute then break end
end
if hsRoute then
    ResetWorld(hsRoute.lo)
    ns.cdb.open = {}
    R.Load(hsRoute.id)
    ns.cdb.pointer[hsRoute.id] = hsSi
    v = R.Evaluate()
    local before = v.main
    W.pos = hsGoto
    v = R.Evaluate()
    check("Ruhestein-Schritt ueberholt, wenn spaeterer Wegpunkt erreicht",
        before == hsSi and v.main ~= hsSi,
        hsRoute.n .. " #" .. hsSi .. ": vorher " .. tostring(before) .. ", nachher " .. tostring(v.main))
else
    check("Ruhestein-Schritt fuer Test gefunden", false)
end

-- Zone und Ruhestein-Ort sprachunabhaengig ueber IDs
local zoneA = { "zone", to = "Darkshore", zm = 1439 }
W.map = 1439
check("Zone per Karten-ID erledigt", P.Done(zoneA) == true)
W.map = 1436
check("Zone per Karten-ID offen in anderer Zone", P.Done(zoneA) == false)
W.bound = 442
check("Ruhestein-Ort per Gebiets-ID erkannt", P.Done({ "home", area = 442 }, { routeId = "x", si = 1, ai = 1 }) == true)

-- Datenbank: Zonen-Handlungen tragen Karten-IDs, home traegt den Ort
-- (Nur Schritte mit bindlocation liefern einen Ort; die übrigen erkennt Live.lua am Ereignis
-- HEARTHSTONE_BOUND oder die Überholt-Regel.)
local zoneTotal, zoneIds, homeTotal, homeArea = 0, 0, 0, 0
for _, r in ipairs(ns.routes) do
    for _, s in ipairs(r.s) do
        local hasBind = false
        for _, a in ipairs(s.a) do if a[1] == "bindlocation" and tonumber(a.to) then hasBind = true end end
        for _, a in ipairs(s.a) do
            if a[1] == "zone" then zoneTotal = zoneTotal + 1; if a.zm then zoneIds = zoneIds + 1 end end
            if a[1] == "home" and hasBind then homeTotal = homeTotal + 1; if a.area then homeArea = homeArea + 1 end end
        end
    end
end
check("Zonen-Handlungen mit Karten-ID", zoneIds == zoneTotal, zoneIds .. "/" .. zoneTotal)
check("home-Handlungen mit bindlocation tragen die Gebiets-ID", homeTotal > 0 and homeArea == homeTotal,
    homeArea .. "/" .. homeTotal)

-- Alle Allianz-Startrouten bis Level 20 ohne Haenger (Human Paladin)
local function TravelDone()
    return (performed.fly or 0) + (performed.zone or 0) + (performed.subzone or 0) + (performed.hs or 0)
end
local travelBefore = TravelDone()
local stuck, tested = {}, 0
for _, r in ipairs(R.Candidates(S.Player(), "route")) do
    if r.hi <= 60 then
        ResetWorld(r.lo)
        tested = tested + 1
        R.Load(r.id)
        local _, e = PlayRoute(6000)
        if e then stuck[#stuck + 1] = r.n .. ": " .. e end
    end
end
check("Alle Routen 1-60 (Mensch Paladin, Forever) ohne Haenger", #stuck == 0, #stuck > 0 and table.concat(stuck, " | ") or (tested .. " Routen gespielt"))
local travelPlain = TravelDone() - travelBefore

-- Dieselben Routen mit Weltpositionen (Reise-Konzept Phase 3): der Spieler steht am Wegpunkt des Haupt-Schritts,
-- reine Reise-Schritte der Quelle entfallen, wenn der nächste Arbeitsschritt einen Wegpunkt hat. Keine Route darf
-- dadurch hängen bleiben.
do
    local worldPoint, playerWorld = S.WorldPoint, S.PlayerWorld
    S.WorldPoint = function(a) if a and a.w then return a.x, a.y, a.ci end return nil end
    S.PlayerWorld = function() if W.pos and W.pos.w then return W.pos.x, W.pos.y, W.pos.ci end return nil end
    local stuckW, testedW, travelStart = {}, 0, TravelDone()
    for _, r in ipairs(R.Candidates(S.Player(), "route")) do
        if r.hi <= 60 then
            ResetWorld(r.lo)
            testedW = testedW + 1
            R.Load(r.id)
            local _, e = PlayRoute(6000)
            if e then stuckW[#stuckW + 1] = r.n .. ": " .. e end
        end
    end
    S.WorldPoint, S.PlayerWorld = worldPoint, playerWorld
    local travelWorld = TravelDone() - travelStart
    check("Alle Routen 1-60 mit Weltpositionen (Reise-Schritte entfallen) ohne Haenger", #stuckW == 0,
        #stuckW > 0 and table.concat(stuckW, " | ") or (testedW .. " Routen gespielt"))
    check("Reise-Schritte der Quelle entfallen mit Weltpositionen (weniger Reise-Handlungen ausgeführt)",
        travelWorld < travelPlain, ("ohne Positionen %d, mit Positionen %d"):format(travelPlain, travelWorld))
end

-- Eskorte (Therylune, 2026-11-10): Quest fertig, das einzelne Ziel meldet der Client weiter als offen
ResetWorld(16)
W.onLog[945] = true
local escort = { "complete", q = 945, o = 1 }
check("Eskorte: offenes Ziel, Quest nicht fertig -> Schritt offen", P.Done(escort) == false)
W.all[945] = true -- Quest als Ganzes fertig, W.obj["945:1"] bleibt leer
check("Eskorte: Quest fertig -> Schritt erledigt, auch wenn das Ziel 0/1 meldet", P.Done(escort) == true)
-- Vorgaenger zuerst (2026-11-10): Level 16, Route 14-16 nie gespielt -> erst 14-16, nicht 16-19
ResetWorld(16)
ns.cdb.route = nil
local pick = R.FindRoute(S.Player())
check("Routenwahl Level 16 ohne Vorgaenger-Quests: 14-16 Darkshore zuerst", pick and pick.n == "14-16 Darkshore", pick and pick.n)
-- Vorgaenger erledigt (alle Abgaben gemacht) -> Folge-Route
for _, s in ipairs(R.Get("A:route:14-16 Darkshore").s) do
    for _, a in ipairs(s.a) do if a.q then W.turned[a.q] = true end end
end
pick = R.FindRoute(S.Player())
check("Routenwahl Level 16 mit erledigtem Vorgaenger: 16-19 Darkshore", pick and pick.n == "16-19 Darkshore", pick and pick.n)
ResetWorld(13)
PlayedLochModan()
pick = R.FindRoute(S.Player())
check("Routenwahl Level 13 bleibt 13-15 Westfall", pick and pick.n == "13-15 Westfall", pick and pick.n)
-- Lücke zwischen zwei Routen (2026-12-28): Nachtelfen haben nach "6-11 Teldrassil" erst "14-16 Darkshore". Auf
-- Level 12 und 13 passte keine Route, "Automatisch für dein Level" tat nichts und das Fenster blieb leer.
do
    local race, routeKind = player.race, ns.db.routeKind
    player.race = "NightElf"
    for level = 11, 14 do
        local want = level == 11 and "6-11 Teldrassil" or "14-16 Darkshore"
        ResetWorld(level)
        ns.cdb.route = nil
        ns.db.routeKind = "route"
        local id = R.AutoSelect(true)
        check("Routenwahl Nachtelf Level " .. level .. ": " .. want, id == "A:route:" .. want, tostring(id))
    end
    ResetWorld(12)
    ns.db.routeKind = "dungeonroute"
    pick = R.FindRoute(S.Player())
    check("Routenwahl Nachtelf Level 12 mit Dungeons: passende Dungeon-Route bleibt vorn",
        pick and pick.id == "A:dungeonroute:11-16 Darkshore/Loch Modan", pick and pick.id)
    -- schon angefangene, unfertige Route unter der Lücke: erst zu Ende spielen, auch nach Hin- und Herschalten
    ResetWorld(12)
    ns.db.routeKind = "route"
    ns.cdb.route = "A:route:6-11 Teldrassil"
    ns.cdb.pointer["A:route:6-11 Teldrassil"] = 5
    check("Routenwahl Nachtelf Level 12, Teldrassil läuft: bleibt", R.AutoSelect(true) == "A:route:6-11 Teldrassil", tostring(ns.cdb.route))
    ns.db.routeKind = "dungeonroute"
    R.AutoSelect(true)
    ns.db.routeKind = "route"
    check("Routenwahl Nachtelf Level 12, Dungeon-Schalter an und aus: zurück zu Teldrassil",
        R.AutoSelect(true) == "A:route:6-11 Teldrassil", tostring(ns.cdb.route))
    for _, s in ipairs(R.Get("A:route:6-11 Teldrassil").s) do
        for _, a in ipairs(s.a) do if a.q then W.turned[a.q] = true end end
    end
    check("Routenwahl Nachtelf Level 12, Teldrassil erledigt: 14-16 Darkshore",
        R.AutoSelect(true) == "A:route:14-16 Darkshore", tostring(ns.cdb.route))
    player.race, ns.db.routeKind = race, routeKind
    ResetWorld(13)
    ns.cdb.route = nil
end
-- Verschachtelte Klammern in Bedingungen
check("Bedingung verschachtelt '!(Hunter/(Warrior Human))' fuer Paladin", C("!(Hunter/(Warrior Human))"))
check("Bedingung verschachtelt '(Human (Paladin/Mage))'", C("(Human (Paladin/Mage))") and not C("(Human (Hunter/Mage))"))
-- Dungeon-Schritte: Vorgabe aus, per Einstellung an
local dungeonStep = { a = { { "dungeon", to = "DM" }, { "accept", q = 1 } } }
ns.db.dungeonSteps = false
check("Dungeon-Schritt ohne Einstellung ausgeblendet", P.Applies(dungeonStep, S.Player()) == false)
ns.db.dungeonSteps = true
check("Dungeon-Schritt mit Einstellung sichtbar", P.Applies(dungeonStep, S.Player()) == true)
ns.db.dungeonSteps = false
-- Stufen-Bedingungen der Quelle (Audit 2026-11-23, K4): ".xp 20,1" lässt den Schritt ab Level 20 entfallen, ".xp <20,1"
-- lässt ihn unter Level 20 entfallen; beide sind keine Pflicht. ".xp 20" bleibt Pflicht.
do
    local level = W.level
    local skipAt = { a = { { "xpskip", lvl = 20 }, { "accept", q = 1 } } }
    local onlyFrom = { a = { { "xpskip", lvl = 20, rev = true }, { "accept", q = 1 } } }
    W.level = 15
    check("Stufe: '.xp 20,1' mit Level 15 gilt, ohne auf Level 20 zu warten",
        P.Applies(skipAt, S.Player()) == true and P.BLOCKING.xpskip == nil)
    check("Stufe: '.xp <20,1' mit Level 15 entfällt", P.Applies(onlyFrom, S.Player()) == false)
    W.level = 21
    check("Stufe: '.xp 20,1' mit Level 21 entfällt", P.Applies(skipAt, S.Player()) == false)
    check("Stufe: '.xp <20,1' mit Level 21 gilt", P.Applies(onlyFrom, S.Player()) == true)
    W.level, W.xp = 20, 300
    check("Stufe: '.xp 20+500' erst mit 500 XP in Level 20", P.Done({ "xp", lvl = 20, into = 500 }) == false)
    W.xp = 600
    check("Stufe: '.xp 20+500' mit 600 XP in Level 20 erreicht", P.Done({ "xp", lvl = 20, into = 500 }) == true)
    check("Stufe: '.xp 20' bleibt Pflicht", P.BLOCKING.xp == true and P.Done({ "xp", lvl = 21 }) == false)
    W.level, W.xp = level, 0
end
-- Gegenstandsanzahl (Audit H1): ".itemcount 159,<20" gilt nur unter 20 Stück, ohne Zeichen ab der Zahl
do
    local below = { a = { { "itemcount", i = 159, n = 20, op = -1 }, { "accept", q = 1 } } }
    local atLeast = { a = { { "itemcount", i = 159, n = 20 }, { "accept", q = 1 } } }
    local exactly = { a = { { "itemcount", i = 159, n = 2, eq = true }, { "accept", q = 1 } } }
    W.items[159] = 5
    check("Anzahl: '<20' mit 5 Stück gilt", P.Applies(below, S.Player()) == true)
    check("Anzahl: '20' mit 5 Stück entfällt", P.Applies(atLeast, S.Player()) == false)
    W.items[159] = 25
    check("Anzahl: '<20' mit 25 Stück entfällt", P.Applies(below, S.Player()) == false)
    check("Anzahl: '20' mit 25 Stück gilt", P.Applies(atLeast, S.Player()) == true)
    W.items[159] = 2
    check("Anzahl: '=2' mit 2 Stück gilt, mit 25 nicht", P.Applies(exactly, S.Player()) == true)
    W.items[159] = nil
end
-- Gruppen-Schritte bleiben optional (Entscheidung 2026-11-29): in den Daten als optional markiert
do
    local groupSteps, optional = 0, 0
    for _, r in ipairs(ns.routes) do
        for _, s in ipairs(r.s) do
            if s.grp then
                groupSteps = groupSteps + 1
                if s.o then optional = optional + 1 end
            end
        end
    end
    check("Gruppen-Schritte: alle optional", groupSteps > 0 and optional == groupSteps, optional .. " von " .. groupSteps)
end
-- Zauber als Bedingung (Audit K3): ".train ID,1" entfällt, sobald der Zauber bekannt ist, und hält die Route nicht
-- an; einer von mehreren reicht. ".train ID,3" umgekehrt. Ohne Flag bleibt Lernen Pflicht.
do
    local step = { a = { { "trainskip", sp = 7001, fl = 1 }, { "trainskip", sp = 7002, fl = 1 }, { "goto", m = 1, x = 1, y = 1 } } }
    local rev = { a = { { "trainskip", sp = 7001, fl = 3 }, { "goto", m = 1, x = 1, y = 1 } } }
    W.known[7001], W.known[7002] = nil, nil
    check("Zauber: '.train ID,1' unbekannt -> Schritt gilt, keine Pflicht", P.Applies(step, S.Player()) == true
        and P.BLOCKING.trainskip == nil)
    W.known[7002] = true
    check("Zauber: einer von zwei bekannt -> Schritt entfällt", P.Applies(step, S.Player()) == false)
    check("Zauber: '.train ID,3' unbekannt -> Schritt entfällt", P.Applies(rev, S.Player()) == false)
    W.known[7001] = true
    check("Zauber: '.train ID,3' bekannt -> Schritt gilt", P.Applies(rev, S.Player()) == true)
    check("Zauber: '.train ID' bleibt Pflicht", P.BLOCKING.train == true and P.Done({ "train", sp = 7003 }) == false)
    W.known[7001], W.known[7002] = nil, nil
end
-- Weitere Bedingungen der Quelle (Audit H3): ".dungeon !X", ".money", ".cooldown", ".subzoneskip"
do
    local noDungeon = { a = { { "dungeon", to = "!DM" }, { "accept", q = 1 } } }
    ns.db.dungeonSteps = false
    check("Bedingung: '.dungeon !DM' ohne Dungeon-Schritte gilt", P.Applies(noDungeon, S.Player()) == true)
    ns.db.dungeonSteps = true
    check("Bedingung: '.dungeon !DM' mit Dungeon-Schritten entfällt", P.Applies(noDungeon, S.Player()) == false)
    ns.db.dungeonSteps = false
    local money = 5
    GetMoney = function() return money end
    local poor = { a = { { "money", cmp = "<0.0010" }, { "accept", q = 1 } } }
    check("Bedingung: '.money <0.0010' mit 5 Kupfer entfällt", P.Applies(poor, S.Player()) == false)
    money = 20
    check("Bedingung: '.money <0.0010' mit 20 Kupfer gilt", P.Applies(poor, S.Player()) == true)
    GetMoney = nil
    local now, cd = 100, nil
    local cooldownFn, getTime = S.Cooldown, GetTime
    GetTime = function() return now end
    S.Cooldown = function() return cd and cd[1], cd and cd[2] end
    local hs = { a = { { "cooldown", ctype = "item", cid = 6948, op = 1, rem = 2 }, { "hs" } } }
    cd = { 50, 1800 }
    check("Bedingung: Ruhestein klingt ab -> Ruhestein-Schritt entfällt", P.Applies(hs, S.Player()) == false)
    cd = { 0, 0 }
    check("Bedingung: Ruhestein bereit -> Ruhestein-Schritt gilt", P.Applies(hs, S.Player()) == true)
    S.Cooldown, GetTime = cooldownFn, getTime
    local area = { a = { { "subzoneskip", area = 40 }, { "accept", q = 1 } } }
    W.subzone = "Area 40"
    check("Bedingung: '.subzoneskip' im Gebiet entfällt", P.Applies(area, S.Player()) == false)
    W.subzone = ""
    check("Bedingung: '.subzoneskip' außerhalb gilt", P.Applies(area, S.Player()) == true)
end
-- Datenfehler "Foreverstep" (Audit K2): der erste Schritt von 1-9 Zephras Isle mit der Annahme 92460 ist da
do
    local zephras = R.Get("A:route:1-9 Zephras Isle")
    local has = false
    for _, a in ipairs(zephras and zephras.s[1] and zephras.s[1].a or {}) do if a[1] == "accept" and a.q == 92460 then has = true end end
    check("Datenfehler 'Forever': Zephras Isle beginnt mit Annahme 92460", has)
end
-- Berufsstufen (2026-11-11: "Kochen auf 10 farmen" erschien bei Kochen 38)
local cookStep = { a = { { "collect", i = 6889, n = 10 }, { "skill", name = "cooking", lvl = 10, skip = true },
  { "skill", name = "cooking", lvl = 1, rev = true, skip = true } } }
local cookLevel
S.SkillLevel = function(name) if name == "cooking" then return cookLevel end end
cookLevel = 38
check("Beruf: Kochen 38 -> Farm-Schritt fuer Kochen 10 entfaellt", P.Applies(cookStep, S.Player()) == false)
cookLevel = 5
check("Beruf: Kochen 5 -> Farm-Schritt bleibt", P.Applies(cookStep, S.Player()) == true)
cookLevel = -1
check("Beruf: Kochen nicht erlernt -> Schritt entfaellt (<1)", P.Applies(cookStep, S.Player()) == false)
cookLevel = nil
check("Beruf: Stufe unbekannt -> Schritt bleibt sichtbar", P.Applies(cookStep, S.Player()) == true)
S.SkillLevel = function() return nil end
-- Datenbank: Fertigkeits-Bedingungen tragen Stufe und Kennzeichen
local skillTotal, skillOk = 0, 0
for _, r in ipairs(ns.routes) do
  for _, s in ipairs(r.s) do
    for _, a in ipairs(s.a) do
      if a[1] == "skill" then skillTotal = skillTotal + 1; if a.lvl and a.name then skillOk = skillOk + 1 end end
    end
  end
end
check("Datenbank: alle Fertigkeits-Bedingungen mit Beruf und Stufe", skillTotal > 0 and skillOk == skillTotal, skillOk .. "/" .. skillTotal)
-------------------------------------------------------------------------------
-- Schlafsack-Questreihe (2026-11-13): "Bonus route finished" mitten in der Kette. Zustand aus den
-- SavedVariables: Zeiger 3 (Abgabe 79192, Annahme 79980), Rückweg zur Leveling-Route gemerkt.
-------------------------------------------------------------------------------
load("src/Data/Extra.lua")
for _, r in ipairs(ns.BuildExtraRoutes()) do
    if r.f == "A" then ns.routes[#ns.routes + 1] = r end
end
R.Reindex()
local BAG = ns.SLEEPING_BAG_ROUTE.Alliance
local BACK = "A:route:16-19 Darkshore"
local function BagState()
    ResetWorld(18)
    ns.cdb.route, ns.cdb.returnRoute = BAG, BACK
    ns.cdb.pointer[BAG] = 3
    W.turned[79008] = true
end
check("Schlafsack-Route geladen", R.Get(BAG) ~= nil)

-- a) Questziel offen, keine Nachhol-Quelle: die Abgabe darf nicht zurückgestellt werden, sonst ist die
--    Kette ohne offenen Schritt und meldet sich fertig.
BagState()
W.onLog[79192] = true
local realOpen = S.HasOpenObjectives
S.HasOpenObjectives = function(q) if q == 79192 then return true end return realOpen(q) end
v = R.Evaluate()
check("Schlafsack: Quest mit offenem Ziel -> nicht fertig, Schritt 3 bleibt",
    not v.finished and v.main == 3 and v.waiting == 0,
    "fertig " .. tostring(v.finished) .. ", Schritt " .. tostring(v.main) .. ", wartend " .. v.waiting)
S.HasOpenObjectives = realOpen

-- b) Quest gerade abgegeben, Abschluss-Flag noch nicht gesetzt (oder Quest nicht im Log): die
--    Folgeschritte gelten nicht als "Kette nie begonnen".
BagState()
v = R.Evaluate()
check("Schlafsack: Quest weder im Log noch abgegeben -> nicht fertig",
    not v.finished and v.main == 3, "fertig " .. tostring(v.finished) .. ", Schritt " .. tostring(v.main))

-- c) Mitten in der Kette neu gestartet: Stand ergibt sich aus dem Questlog
BagState()
ns.cdb.pointer[BAG] = nil
W.turned[79192], W.onLog[79980] = true, true
v = R.Evaluate()
check("Schlafsack: Neustart mit 79980 im Log -> Abgabe 79980 (Schritt 4)", not v.finished and v.main == 4,
    "Schritt " .. tostring(v.main))

-- d) Ganze Kette abgegeben: fertig
BagState()
for _, q in ipairs({ 79192, 79980, 79974, 79975, 79976 }) do W.turned[q] = true end
v = R.Evaluate()
check("Schlafsack: alle Quests abgegeben -> fertig", v.finished == true, "Schritt " .. tostring(v.main))

-- e) Durchspielen ab Zeiger 3 ohne Haenger und ohne vorzeitiges Ende
BagState()
W.onLog[79192] = true
local _, bagErr, bagView = PlayRoute(200)
check("Schlafsack: ab Schritt 3 bis zur letzten Abgabe durchgespielt",
    bagErr == nil and bagView and bagView.finished and W.turned[79976] == true,
    bagErr or ("79976 abgegeben: " .. tostring(W.turned[79976])))
ns.cdb.route, ns.cdb.returnRoute = nil, nil

-------------------------------------------------------------------------------
-- Audit 2026-11-16: synthetische Routen für Randfälle der Auswertung
-------------------------------------------------------------------------------
local function AddRoute(r)
    r.f, r.lo, r.hi = r.f or "A", r.lo or 1, r.hi or 60
    ns.routes[#ns.routes + 1] = r
    R.Reindex()
    return r
end

-- a) Reisekette in der Dungeon-Vorbereitung: Flug, dann Laufweg, dann Quest. Der Flug entfällt nicht,
--    nur weil danach noch eine Reise kommt (Audit: "Flug nach Wetlands" wurde übersprungen).
ResetWorld(22)
W.zone = "Westfall"
AddRoute({ id = "T:dungeonquests:kette", k = "dungeonquests", n = "Kette", s = {
    { a = { { "fly", to = "Wetlands" } } },
    { a = { { "zone", to = "Hillsbrad Foothills" } } },
    { a = { { "accept", q = 900201 }, { "target", names = { "NpcA" } } } },
    { a = { { "complete", q = 900201 } } },
} })
ns.cdb.route = "T:dungeonquests:kette"
local tv = R.Evaluate()
check("Vorbereitung: Flug vor einem Laufweg bleibt Haupt-Schritt", tv.main == 1, "Schritt " .. tostring(tv.main))

-- b) Reise in eine Gegend, deren Quests du schon hast, entfällt weiter, wenn danach ein Flug folgt
ResetWorld(22)
W.onLog[900202] = true
AddRoute({ id = "T:dungeonquests:leer", k = "dungeonquests", n = "Leer", s = {
    { a = { { "fly", to = "Wetlands" } } },
    { a = { { "accept", q = 900202 }, { "target", names = { "NpcA" } } } },
    { a = { { "fly", to = "Southshore" } } },
    { a = { { "accept", q = 900203 }, { "target", names = { "NpcB" } } } },
    { a = { { "complete", q = 900202 } } },
    { a = { { "complete", q = 900203 } } },
} })
ns.cdb.route = "T:dungeonquests:leer"
tv = R.Evaluate()
check("Vorbereitung: Flug ins Leere entfällt, Flug zur offenen Quest bleibt", tv.main == 3, "Schritt " .. tostring(tv.main))

-- c) "Nicht angeboten" gilt nur für Quests des angesprochenen NPCs (Audit: Gespräch mit A strich die Quests von B)
do
    local step = { a = { { "accept", q = 900101 }, { "target", names = { "NpcA" } }, { "goto", m = 1, x = 1, y = 1 },
        { "accept", q = 900102 }, { "target", names = { "NpcB" } }, { "goto", m = 1, x = 2, y = 2 } } }
    local actions = P.Actions(step, S.Player())
    local all = function() return true end
    local miss = R.NotOffered and R.NotOffered(actions, all, function(n) return n == "NpcA" end, {}) or {}
    check("Nicht angeboten: nur die Quest von NpcA", #miss == 1 and miss[1] == 900101, table.concat(miss, ","))
    miss = R.NotOffered and R.NotOffered(actions, all, function(n) return n == "NpcC" end, {}) or { 0 }
    check("Nicht angeboten: fremder NPC folgert nichts", #miss == 0, table.concat(miss, ","))
    local mixed = { a = { { "accept", q = 900103 }, { "target", names = { "NpcA" } }, { "target", names = { "NpcB" } } } }
    miss = R.NotOffered and R.NotOffered(P.Actions(mixed, S.Player()), all, function(n) return n == "NpcA" end, {}) or { 0 }
    check("Nicht angeboten: zwei NPCs im selben Abschnitt -> kein Schluss", #miss == 0, table.concat(miss, ","))
    local withTurnin = { a = { { "turnin", q = 900104 }, { "accept", q = 900105 }, { "target", names = { "NpcA" } } } }
    miss = R.NotOffered and R.NotOffered(P.Actions(withTurnin, S.Player()), all, function(n) return n == "NpcA" end, {}) or { 0 }
    check("Nicht angeboten: offene Abgabe beim selben NPC -> kein Schluss", #miss == 0, table.concat(miss, ","))
end

-- d) "Zurück" zeigt den vorigen Schritt, auch wenn er erledigt ist, bis du weiterklickst
ResetWorld(22)
AddRoute({ id = "T:route:zurueck", k = "route", n = "Zurueck", s = {
    { a = { { "accept", q = 900301 } } },
    { a = { { "accept", q = 900302 } } },
    { a = { { "accept", q = 900303 } } },
} })
ns.cdb.route = "T:route:zurueck"
W.onLog[900301], W.onLog[900302] = true, true
tv = R.Evaluate()
local backTo = R.Back(tv)
local tv2 = R.Evaluate()
check("Zurück: voriger (erledigter) Schritt bleibt Haupt-Schritt", tv.main == 3 and backTo == 2 and tv2.main == 2,
    ("vorher %s, zurück %s, danach %s"):format(tostring(tv.main), tostring(backTo), tostring(tv2.main)))
R.Skip(tv2.main)
tv2 = R.Evaluate()
check("Zurück: Überspringen geht wieder vorwärts", tv2.main == 3, "Schritt " .. tostring(tv2.main))
-- Zurück auf einen "erledigt mit"-Schritt (Bericht 2026-12-06: Bank-Schritt vor dem Flug nicht mehr lesbar): er
-- wird per Zurück Haupt-Schritt, Überspringen geht wieder vorwärts
ResetWorld(22)
AddRoute({ id = "T:route:bank", k = "route", n = "Bank", s = {
    { a = { { "accept", q = 900321 } } },
    { a = { { "bankdeposit", raw = "2589" } }, cw = "next" },
    { a = { { "accept", q = 900322 } } },
} })
ns.cdb.route = "T:route:bank"
W.onLog[900321] = true
tv = R.Evaluate()
local bankFrom = tv.main
backTo = R.Back(tv)
tv2 = R.Evaluate()
check("Zurück: Bank-Schritt (erledigt mit) wird Haupt-Schritt", bankFrom == 3 and backTo == 2 and tv2.main == 2,
    ("vorher %s, zurück %s, danach %s"):format(tostring(bankFrom), tostring(backTo), tostring(tv2.main)))
R.Skip(tv2.main)
tv2 = R.Evaluate()
check("Zurück: nach dem Bank-Schritt wieder vorwärts", tv2.main == 3, "Schritt " .. tostring(tv2.main))
-- Zurück am Routenanfang (Bericht 2026-12-06: Knopf tat nichts): letzter Schritt der Route, die hierher führt;
-- ein reiner Wegpunkt davor ist kein Haupt-Schritt und zählt nicht
ResetWorld(22)
AddRoute({ id = "T:route:vorher", k = "route", n = "Vorher", nx = { { id = "T:route:nachher" } }, s = {
    { a = { { "accept", q = 900311 } } },
    { a = { { "accept", q = 900312 } } },
} })
AddRoute({ id = "T:route:nachher", k = "route", n = "Nachher", s = {
    { a = { { "goto", m = 1, x = 1, y = 1 } } },
    { a = { { "accept", q = 900314 } } },
    { a = { { "accept", q = 900315 } } },
} })
ns.cdb.route = "T:route:nachher"
ns.cdb.pointer["T:route:nachher"] = 2
W.onLog[900311], W.onLog[900312], W.onLog[900313] = true, true, true
tv = R.Evaluate()
local startMain = tv.main
local prevSi, prevId = R.Back(tv)
tv2 = R.Evaluate()
check("Zurück am Routenanfang: letzter Schritt der vorigen Route", startMain == 2 and prevId == "T:route:vorher" and prevSi == 2
    and ns.cdb.route == "T:route:vorher" and tv2.main == 2,
    ("vorher %s, zurück %s/%s, Route %s, danach %s"):format(tostring(startMain), tostring(prevSi), tostring(prevId),
        tostring(ns.cdb.route), tostring(tv2.main)))
R.Skip(tv2.main)
tv2 = R.Evaluate()
check("Zurück am Routenanfang: Überspringen beendet die vorige Route wieder", tv2.finished == true, tostring(tv2.main))

-- h) Wegkette: gescheiterter Zurückversuch stellt die gemerkten Wegpunkte wieder her
--    (als Round-Trip über R.ResetPassed / R.RestorePassed, da ein fehlgeschlagenes R.Back schwer
--    herbeizuführen ist)
ResetWorld(22)
AddRoute({ id = "T:route:passed", k = "route", n = "Passed", s = {
    { a = { { "goto", m = 1, x = 1, y = 1 }, { "accept", q = 900701 } } },
} })
ns.cdb.route = "T:route:passed"
local acts = P.Actions(R.Get("T:route:passed").s[1], S.Player())
W.pos = acts[1].a -- am Wegpunkt: der goto ist erreicht
local tv = R.Evaluate()
local key = "T:route:passed#1"
R.Waypoint(tv) -- merkt den erreichten Wegpunkt
local removed = R.ResetPassed("T:route:passed")
check("Passed: ResetPassed liefert die entfernten Einträge {key = far}",
    type(removed) == "table" and removed[key] == 1 and next(removed, key) == nil,
    tostring(removed and removed[key]))
local nochmal = R.ResetPassed("T:route:passed")
check("Passed: danach ist nichts mehr entfernt", next(nochmal) == nil, tostring(nochmal))
R.RestorePassed(removed)
local wieder = R.ResetPassed("T:route:passed")
check("Passed: RestorePassed schreibt die Einträge zurück", wieder[key] == 1, tostring(wieder and wieder[key]))
R.RestorePassed(wieder) -- Eintrag wieder vorhanden, bevor ResetPassed(nil) die alte Tabelle liefert
local alt = R.ResetPassed(nil) -- ohne routeId: die alte Tabelle
check("Passed: ResetPassed ohne ID liefert die alte Tabelle", alt[key] == 1, tostring(alt and alt[key]))
R.RestorePassed(alt)
R.ResetPassed("T:route:passed") -- Aufräumen: nichts gemerkt bleibt
ns.cdb.route = nil

-- e) Optionale Abgabe (negative ID in der Quelle): wird abgegeben, wenn fertig, hält sonst nicht an
check("Optionale Abgabe: Konverter liefert positive IDs",
    (function()
        for _, r in ipairs(ns.routes) do for _, st in ipairs(r.s) do for _, a in ipairs(st.a) do
            if a[1] == "turnin" and a.q and a.q < 0 then return false end
        end end end
        return true
    end)())
ResetWorld(22)
local optTurnin = { "turnin", q = 900401, opt = true }
W.onLog[900401] = true
HAS_OBJECTIVES[900401] = true
check("Optionale Abgabe: Quest mit offenem Ziel blockiert nicht", P.Done(optTurnin) == true)
W.all[900401] = true
check("Optionale Abgabe: fertige Quest wird abgegeben", P.Done(optTurnin) == false)
ns.cdb.route = nil

-- f) Überspringen in der Dungeon-Vorbereitung wirkt sofort; die Quest wird am Ende trotzdem noch geholt
ResetWorld(22)
AddRoute({ id = "T:dungeonquests:skip", k = "dungeonquests", n = "Skip", s = {
    { a = { { "accept", q = 900501 }, { "target", names = { "NpcA" } } } },
    { a = { { "accept", q = 900502 }, { "target", names = { "NpcB" } } } },
    { a = { { "complete", q = 900501 } } },
    { a = { { "complete", q = 900502 } } },
} })
ns.cdb.route = "T:dungeonquests:skip"
tv = R.Evaluate()
R.Skip(tv.main)
tv2 = R.Evaluate()
check("Vorbereitung: Überspringen geht zur nächsten offenen Quest", tv.main == 1 and tv2.main == 2,
    ("vorher %s, danach %s"):format(tostring(tv.main), tostring(tv2.main)))
W.onLog[900502] = true
tv2 = R.Evaluate()
check("Vorbereitung: danach zurück zur übersprungenen Quest", tv2.main == 1 and not tv2.finished,
    "Schritt " .. tostring(tv2.main))
ns.cdb.route = nil

-- g) Zurückgestellte Abgabe beim Routenwechsel in die Folgeroute mitnehmen (Entscheidung 2026-11-16)
ResetWorld(22)
ns.cdb.carry = {}
AddRoute({ id = "T:route:alt", k = "route", n = "Alt", s = {
    { a = { { "accept", q = 900601 } } },
    { a = { { "turnin", q = 900601 } } },
} })
AddRoute({ id = "T:route:neu", k = "route", n = "Neu", s = {
    { a = { { "accept", q = 900602 } } },
} })
HAS_OBJECTIVES[900601] = true
W.onLog[900601] = true
ns.cdb.route = "T:route:alt"
tv = R.Evaluate()
check("Mitnahme: Abgabe mit offenem Ziel zurückgestellt, Route fertig", tv.finished == true and tv.waiting == 1,
    "fertig " .. tostring(tv.finished) .. ", wartend " .. tv.waiting)
R.Load("T:route:neu")
tv = R.Evaluate()
check("Mitnahme: Folgeroute zählt die Abgabe als wartend", tv.waiting == 1 and #tv.carried == 0,
    "wartend " .. tv.waiting .. ", mitgenommen " .. #(tv.carried or {}))
W.all[900601] = true
tv = R.Evaluate()
local shownCarry = false
for _, ref in ipairs(R.Shown(tv)) do
    if ref.route.id == "T:route:alt" and ref.si == 2 and ref.kind == "open" then shownCarry = true end
end
check("Mitnahme: Quest fertig -> Abgabe erscheint in der Folgeroute", shownCarry and tv.main == 1,
    "angezeigt " .. tostring(shownCarry) .. ", Schritt " .. tostring(tv.main))
W.onLog[900601], W.turned[900601] = nil, true
tv = R.Evaluate()
check("Mitnahme: abgegeben -> aus der Liste", #tv.carried == 0 and #(ns.cdb.carry or {}) == 0 and tv.waiting == 0,
    "Liste " .. #(ns.cdb.carry or {}))
ns.cdb.route, ns.cdb.carry = nil, {}

-- h) Wegkette (Screenshot 2026-11-17, "Reise nach Ratchet"): ein erreichter Zwischenpunkt bleibt erreicht.
--    Vorher galt er wieder als offen, sobald du seinen Radius verlassen hast, und der Pfeil schickte dich
--    zurück ("Laufe zu Ashenvale", vor und zurück).
ResetWorld(22)
do
    local g1 = { "goto", m = 1440, x = 1, y = 1, w = true, ci = 1, r = 50 }
    local g2 = { "goto", m = 1413, x = 2, y = 2, w = true, ci = 1, r = 35 }
    local g3 = { "goto", m = 1413, x = 3, y = 3, w = true, ci = 1 }
    AddRoute({ id = "T:route:wegkette", k = "route", n = "Wegkette", s = {
        { a = { g1, g2, g3, { "subzone", area = 392 } } },
    } })
    ns.cdb.route = "T:route:wegkette"
    local function Wp() return (R.Waypoint(R.Evaluate())) end
    local start = Wp()
    W.pos = g1
    local atFirst = Wp()
    W.pos = nil -- unterwegs zwischen erstem und zweitem Punkt
    local between = Wp()
    check("Wegkette: erst Punkt 1, dort Punkt 2", start == g1 and atFirst == g2)
    check("Wegkette: nach Punkt 1 unterwegs weiter Punkt 2, nicht zurück", between == g2,
        between == g1 and "zurück zu Punkt 1" or tostring(between and between.x))
    W.pos = g3
    local atEnd = Wp()
    W.pos = nil
    check("Wegkette: Endpunkt verlassen -> Pfeil wieder zum Endpunkt", atEnd == nil and Wp() == g3)
    ns.cdb.route = nil
end

-- j) Audit 2026-11-17: Mitgenommene Abgabe kommt bei der Rückkehr in ihre Route zurück (vorher verwarf die
--    Route sie, weil sie die Abgabe selbst enthält, ihr Zeiger aber schon dahinter stand: Abgabe weg)
ResetWorld(22)
ns.cdb.carry = {}
AddRoute({ id = "T:route:hin", k = "route", n = "Hin", s = {
    { a = { { "accept", q = 900701 } } },
    { a = { { "turnin", q = 900701 } } },
    { a = { { "accept", q = 900702 } } },
} })
HAS_OBJECTIVES[900701] = true
W.onLog[900701] = true
R.Load("T:route:hin")
tv = R.Evaluate()
R.Load("T:route:neu")
R.Load("T:route:hin")
tv = R.Evaluate()
check("Mitnahme: zurück in der eigenen Route wartet die Abgabe weiter", tv.waiting == 1,
    "wartend " .. tv.waiting .. ", Schritt " .. tostring(tv.main))
W.all[900701] = true
tv = R.Evaluate()
local backShown = false
for _, ref in ipairs(R.Shown(tv)) do if ref.route.id == "T:route:hin" and ref.si == 2 then backShown = true end end
check("Mitnahme: Quest fertig -> Abgabe wieder sichtbar", backShown, "Schritt " .. tostring(tv.main))
ns.cdb.route, ns.cdb.carry = nil, {}

-- k) Audit 2026-11-17: Zurückgestellte Abgabe einer abgebrochenen Quest blockiert die Route nicht (vorher
--    blieb die Folge-Annahme im selben Schritt offen, und die Route wurde nie fertig)
ResetWorld(22)
AddRoute({ id = "T:route:abbruch", k = "route", n = "Abbruch", s = {
    { a = { { "accept", q = 900801 } } },
    { a = { { "turnin", q = 900801 }, { "accept", q = 900802 } } },
} })
HAS_OBJECTIVES[900801] = true
W.onLog[900801] = true
R.Load("T:route:abbruch")
tv = R.Evaluate()
local parked = tv.waiting
W.onLog[900801] = nil -- abgebrochen
tv = R.Evaluate()
check("Zurückgestellt: abgebrochene Quest gibt die Route frei (neu annehmen statt toter Folge-Annahme)",
    parked == 1 and #tv.open == 0 and tv.main == 1,
    "geparkt " .. parked .. ", Schritt " .. tostring(tv.main) .. ", offen " .. #tv.open)
ns.cdb.route = nil

-- l) Audit 2026-11-17: Kopfbedingung der Quelle gilt ("<< Alliance Hunter"). Vorher bekam der Paladin die
--    Jäger-Route 21-23 Ashenvale/Stonetalon angeboten.
ResetWorld(21)
do
    local hunterRoute, other = false, false
    for _, r in ipairs(R.Candidates(S.Player(), "route")) do
        if r.id == "A:route:21-23 Ashenvale/Stonetalon" then hunterRoute = true end
        if r.id == "A:route:21-23 Stonetalon/Ashenvale" then other = true end
    end
    check("Routenwahl: Paladin bekommt keine Jäger-Route, aber die allgemeine", not hunterRoute and other,
        "Jäger-Route " .. tostring(hunterRoute) .. ", allgemeine " .. tostring(other))
end

-- m) Audit 2026-11-17: Neustart einer Route vergisst Ereignis-Marken (vorher galt ein früherer Flug sofort
--    als erledigt)
ResetWorld(22)
AddRoute({ id = "T:dungeonquests:neustart", k = "dungeonquests", n = "Neustart", s = {
    { a = { { "fly", to = "Wetlands" } } },
    { a = { { "accept", q = 900901 } } },
} })
P.SetMark("T:dungeonquests:neustart", 1, 1)
R.Restart("T:dungeonquests:neustart")
tv = R.Evaluate()
check("Neustart: Flug-Schritt wieder offen", tv.main == 1, "Schritt " .. tostring(tv.main))
ns.cdb.route = nil

-- n) Audit 2026-11-17: Datenupdate ändert die Schrittfolge -> gespeicherte Schrittnummern dieser Route gelten
--    nicht mehr (vorher zeigte der alte Zeiger auf falsche Schritte)
ResetWorld(22)
do
    local r = AddRoute({ id = "T:route:fassung", k = "route", n = "Fassung", v = 111, s = {
        { a = { { "accept", q = 901001 } } }, { a = { { "accept", q = 901002 } } },
    } })
    ns.cdb.ver = {}
    R.CheckVersions()
    ns.cdb.pointer["T:route:fassung"], ns.cdb.manual["T:route:fassung"] = 2, { [1] = true }
    local same = R.CheckVersions()
    local kept = ns.cdb.pointer["T:route:fassung"] == 2
    r.v = 222
    local reset = R.CheckVersions()
    check("Fassung: gleiche Daten behalten den Stand, geänderte verwerfen ihn", same == 0 and kept and reset == 1
        and ns.cdb.pointer["T:route:fassung"] == nil and ns.cdb.manual["T:route:fassung"] == nil,
        ("gleich %d, behalten %s, verworfen %d"):format(same, tostring(kept), reset))
end

-- o) Regression 2026-11-17: Rundweg (erster und letzter Punkt gleich). Am Startpunkt führt der Pfeil zu
--    Punkt 2, nicht ins Leere (das Gedächtnis sprang auf den letzten, gleichen Punkt und übersprang alles)
ResetWorld(22)
do
    local g1 = { "goto", m = 1440, x = 1, y = 1, w = true, ci = 1, r = 30 }
    local g2 = { "goto", m = 1440, x = 2, y = 2, w = true, ci = 1, r = 30 }
    local g3 = { "goto", m = 1440, x = 3, y = 3, w = true, ci = 1, r = 30 }
    AddRoute({ id = "T:route:rundweg", k = "route", n = "Rundweg", s = {
        { a = { g1, g2, g3, g1, { "complete", q = 901101, o = 1 } } },
    } })
    W.onLog[901101] = true
    HAS_OBJECTIVES[901101] = true
    ns.cdb.route = "T:route:rundweg"
    W.pos = g1
    local atStart = R.Waypoint(R.Evaluate())
    W.pos = nil
    local leaving = R.Waypoint(R.Evaluate())
    W.pos = g2
    local atTwo = R.Waypoint(R.Evaluate())
    check("Rundweg: am Start zu Punkt 2, unterwegs weiter 2, dort zu Punkt 3", atStart == g2 and leaving == g2 and atTwo == g3,
        ("Start %s, unterwegs %s, an 2 %s"):format(atStart and atStart.x or "nil", leaving and leaving.x or "nil",
            atTwo and atTwo.x or "nil"))
    ns.cdb.route = nil
end

-- p) Regression 2026-11-17: Vorlauf zu einem übersprungenen Schritt verschwindet; der Pfeil führt zum
--    nächsten Schritt (vorher blieb der Zeiger auf dem Vorlauf und der Pfeil zeigte weiter dorthin)
ResetWorld(22)
do
    local gx = { "goto", m = 1440, x = 10, y = 10, w = true, ci = 1 }
    local gx2 = { "goto", m = 1440, x = 10, y = 10, w = true, ci = 1 }
    local gy = { "goto", m = 1440, x = 20, y = 20, w = true, ci = 1 }
    AddRoute({ id = "T:route:vorlauf", k = "route", n = "Vorlauf", s = {
        { a = { gx } },
        { a = { { "accept", q = 901201 }, gx2 } },
        { a = { { "accept", q = 901202 }, gy } },
    } })
    ns.cdb.route = "T:route:vorlauf"
    local v1 = R.Evaluate()
    R.Skip(2)
    R.Evaluate()
    local v2 = R.Evaluate()
    check("Vorlauf: nach Überspringen des Ziels zeigt der Pfeil zum nächsten Schritt",
        v1.main == 2 and v2.main == 3 and #v2.lead == 0 and R.Waypoint(v2) == gy,
        ("vorher %s, nachher %s, Vorlauf %d"):format(tostring(v1.main), tostring(v2.main), #v2.lead))
    ns.cdb.route = nil
end

-- q) Regression 2026-11-17: Ein offener Dauer-Schritt hebt den Zeigerschutz nicht auf. Quest abgebrochen ->
--    der Haupt-Schritt springt nicht zurück (vorher stand der Zeiger auf dem Dauer-Schritt)
ResetWorld(22)
do
    W.onLog[901300] = true
    HAS_OBJECTIVES[901300] = true
    AddRoute({ id = "T:route:schutz", k = "route", n = "Schutz", s = {
        { st = true, a = { { "complete", q = 901300, o = 1 } } },
        { a = { { "accept", q = 901301 } } },
        { a = { { "accept", q = 901302 } } },
        { a = { { "accept", q = 901303 } } },
    } })
    ns.cdb.route = "T:route:schutz"
    W.onLog[901301], W.onLog[901302] = true, true
    local before = R.Evaluate()
    R.Evaluate()
    W.onLog[901301] = nil -- abgebrochen
    local after = R.Evaluate()
    check("Zeigerschutz: Dauer-Schritt offen, abgebrochene Quest -> Haupt-Schritt bleibt", before.main == 4
        and after.main == 4 and #after.sticky == 1,
        ("vorher %s, nachher %s, Dauer %d"):format(tostring(before.main), tostring(after.main), #after.sticky))
    ns.cdb.route = nil
end

-- r) Regression 2026-11-17: Wer schon auf der Route einer anderen Klasse steht (vor der Kopfbedingung
--    möglich), bekommt beim nächsten Abgleich eine passende Route (vorher blieb er bis Stufe hi+1 darauf)
ResetWorld(22)
ns.cdb.route = "A:route:21-23 Ashenvale/Stonetalon" -- Jäger-Route, Spieler ist Paladin
local switched = R.AutoSelect(false)
check("Routenwahl: Jäger-Route eines Paladins wird ersetzt", switched ~= nil
    and switched ~= "A:route:21-23 Ashenvale/Stonetalon" and R.Allowed(R.Get(switched), S.Player()), tostring(switched))
ns.cdb.route = nil

-- s) Regression 2026-11-17: Mitgenommene Abgabe, die auch die neue Route enthält, deren Zeiger aber schon
--    dahinter steht: erscheint weiter (vorher wurde sie gelöscht und tauchte nirgends mehr auf)
ResetWorld(22)
ns.cdb.carry = {}
do
    AddRoute({ id = "T:route:mitA", k = "route", n = "MitA", s = {
        { a = { { "accept", q = 901401 } } }, { a = { { "turnin", q = 901401 } } },
    } })
    AddRoute({ id = "T:route:mitB", k = "route", n = "MitB", s = {
        { a = { { "turnin", q = 901401 } } }, { a = { { "accept", q = 901402 } } },
    } })
    HAS_OBJECTIVES[901401] = true
    W.onLog[901401] = true
    R.Load("T:route:mitA")
    R.Evaluate()
    ns.cdb.pointer["T:route:mitB"] = 2
    R.Load("T:route:mitB")
    local waitingInB = R.Evaluate().waiting
    W.all[901401] = true
    local v = R.Evaluate()
    local shown = false
    for _, ref in ipairs(R.Shown(v)) do if ref.route.id == "T:route:mitA" and ref.si == 2 then shown = true end end
    check("Mitnahme: neue Route hat die Abgabe schon hinter sich -> Abgabe erscheint trotzdem",
        waitingInB == 1 and shown, ("wartend %d, angezeigt %s"):format(waitingInB, tostring(shown)))
    ns.cdb.route, ns.cdb.carry = nil, {}
end

-- t) Simulation 2026-11-17: Schritt mit Annahme und Abgabe derselben Quest (annehmen, sofort abgeben) gilt
--    nicht als "Reihe nie begonnen" (vorher fiel er still weg, 151 Schritte bei der Allianz)
ResetWorld(22)
W.onLog[901500] = true
AddRoute({ id = "T:route:sofort", k = "route", n = "Sofort", s = {
    { a = { { "accept", q = 901500 } } },
    { a = { { "accept", q = 901501 }, { "turnin", q = 901501 } } },
} })
ns.cdb.route = "T:route:sofort"
tv = R.Evaluate()
check("Annehmen und sofort abgeben: Schritt bleibt Haupt-Schritt", tv.main == 2, "Schritt " .. tostring(tv.main))
ns.cdb.route = nil

-- u) Simulation 2026-11-17: Optionaler Schritt gilt nicht als verpasst, nur weil ein späterer Schritt scheinbar
--    erledigt ist (Ziel einer noch nicht angenommenen Quest)
ResetWorld(22)
W.onLog[901601] = true
AddRoute({ id = "T:route:optional", k = "route", n = "Optional", s = {
    { o = true, a = { { "turnin", q = 901601 } } },
    { a = { { "complete", q = 901602, o = 1 } } },
    { a = { { "accept", q = 901603 } } },
} })
ns.cdb.route = "T:route:optional"
tv = R.Evaluate()
check("Optional: späterer Schritt nur scheinbar erledigt -> optionale Abgabe bleibt", tv.main == 1,
    "Schritt " .. tostring(tv.main))
W.turned[901602], W.onLog[901603] = true, true
tv = R.Evaluate()
ns.cdb.pointer["T:route:optional"] = nil
tv = R.Evaluate()
check("Optional: späterer Schritt wirklich gemacht -> optionale Abgabe verpasst", tv.main ~= 1,
    "Schritt " .. tostring(tv.main))
ns.cdb.route = nil

-- v) Simulation 2026-11-17: Dungeon-Vorbereitung wartet nicht auf die Quest einer anderen Klasse (Bedingung an
--    der Annahme selbst, z. B. nur Priester; vorher wurde die Vorbereitung für den Paladin nie fertig)
ResetWorld(40)
AddRoute({ id = "T:dungeonquests:klasse", k = "dungeonquests", n = "Klasse", s = {
    { a = { { "accept", q = 901701, c = "Priest" }, { "accept", q = 901702 } } },
    { a = { { "complete", q = 901701, o = 1 }, { "complete", q = 901702, o = 1 } } },
} })
W.onLog[901702] = true
check("Vorbereitung: Quest nur für Priester hält den Paladin nicht auf",
    R.PrepDone(R.Get("T:dungeonquests:klasse"), S.Player()) == true)

-- w) Regression 2026-11-17: Rechtsklick auf eine andere Zeile beendet "Zurück" nicht
ResetWorld(22)
AddRoute({ id = "T:route:zurueck2", k = "route", n = "Zurueck2", s = {
    { a = { { "accept", q = 901801 } } }, { a = { { "accept", q = 901802 } } },
    { a = { { "accept", q = 901803 } } }, { a = { { "accept", q = 901804 } } },
} })
W.onLog[901801], W.onLog[901802] = true, true
ns.cdb.route = "T:route:zurueck2"
tv = R.Evaluate()
R.Back(tv)
R.Skip(4) -- andere Zeile
tv = R.Evaluate()
check("Zurück: Überspringen einer anderen Zeile lässt den Schritt stehen", tv.main == 2, "Schritt " .. tostring(tv.main))
ns.cdb.route = nil

-- x) 2026-11-17: Riverglades-Routen der Allianz binden ihre Schritte per #include aus eigenen Guides ein. Vorher
--    hatte "38-40 Riverglades" nur 3 Schritte; jetzt die eingebundenen Quests und die Route läuft durch.
do
    local rg = R.Get("A:route:38-40 Riverglades")
    local accepts = 0
    for _, s in ipairs(rg and rg.s or {}) do
        for _, a in ipairs(s.a) do if a[1] == "accept" then accepts = accepts + 1 end end
    end
    check("Riverglades: eingebundene Schritte vorhanden", rg ~= nil and #rg.s > 100 and accepts > 50,
        rg and (#rg.s .. " Schritte, " .. accepts .. " Annahmen") or "Route fehlt")
    ResetWorld(38)
    ns.cdb.route = "A:route:38-40 Riverglades"
    local mains, stuck = PlayRoute(4 * #rg.s)
    check("Riverglades: Route läuft im Testspiel bis zum Ende", stuck == nil and mains > 30,
        stuck or (mains .. " Haupt-Schritte"))
    ns.cdb.route = nil
end

-- i) Audit 2026-11-17: Der Fortschrittszeiger überspringt keine offenen Vorlauf-, Dauer- und "erledigt mit"-
--    Schritte vor dem Haupt-Schritt (vorher sprang er auf den Haupt-Schritt, und sie verschwanden nach der
--    ersten Auswertung).
ResetWorld(22)
W.onLog[900301] = true
AddRoute({ id = "T:route:zeiger", k = "route", n = "Zeiger", s = {
    { a = { { "accept", q = 900301 } } },
    { st = true, a = { { "complete", q = 900301, o = 1 } } },
    { cw = "next", a = { { "complete", q = 900301, o = 2 } } },
    { a = { { "accept", q = 900303 } } },
} })
ns.cdb.route = "T:route:zeiger"
local z1 = R.Evaluate()
local z2 = R.Evaluate()
check("Zeiger: Dauer- und Mit-Schritt bleiben nach der zweiten Auswertung", z1.main == 4 and z2.main == 4
    and #z2.sticky == 1 and #z2.with == 1, ("1.: %d/%d, 2.: %d/%d"):format(#z1.sticky, #z1.with, #z2.sticky, #z2.with))
ns.cdb.route = nil

-- Label doppelt, das letzte gilt für diesen Charakter nicht: das letzte GELTENDE zählt. "next" auf einen nie
-- geltenden Schritt: der nächste geltende zählt (Code-Prüfung Block A, 2026-11-23).
ResetWorld(22)
W.onLog[900311] = true
AddRoute({ id = "T:route:label", k = "route", n = "Label", s = {
    { cw = "ziel", a = { { "complete", q = 900311, o = 2 } } },
    { lb = "ziel", a = { { "accept", q = 900311 } } },
    { a = { { "accept", q = 900313 } } },
    { lb = "ziel", c = "skip", a = { { "accept", q = 900314 } } },
} })
ns.cdb.route = "T:route:label"
local l1 = R.Evaluate()
check("Label: letztes geltendes Ziel zählt, Begleiter danach weg", l1.main == 3 and #l1.with == 0,
    ("main %s, mit %d"):format(tostring(l1.main), #l1.with))
ResetWorld(22)
W.onLog[900321] = true
AddRoute({ id = "T:route:next", k = "route", n = "Next", s = {
    { cw = "next", a = { { "complete", q = 900321, o = 2 } } },
    { c = "HC", a = { { "accept", q = 900322 } } },
    { a = { { "accept", q = 900323 } } },
} })
ns.cdb.route = "T:route:next"
local l2 = R.Evaluate()
check("Label: next überspringt nie geltenden Schritt", l2.main == 3 and #l2.with == 1,
    ("main %s, mit %d"):format(tostring(l2.main), #l2.with))
ns.cdb.route = nil

-- Audit H7: Questreihen maßgeblich aus QuestieDB (Feld 22 nextQuestInChain). Die Heuristik darf keine
-- Rückwärtskante erzeugen, die einer QuestieDB-Kante widerspricht. Uldaman: 725 -> 726 -> 762, aber der
-- Schritt enthält turnin 726 und accept 725 mit gleichem Titel ("Passing Word of a Threat") - das wäre eine
-- Rückwärtskante. Ohne Fix: ChainAhead(726) sieht 725 als erledigt und überspringt 726 still.
ResetWorld(40)
ns.chainData = { [725] = 726, [726] = 762 }
AddRoute({ id = "T:route:chain", k = "route", n = "Chain", s = {
    { a = {
        { "turnin", q = 724, t = "Turn in Prospect of Faith" },
        { "accept", q = 725, t = "Accept Passing Word of a Threat" },
        { "turnin", q = 725, t = "Turn in Passing Word of a Threat" },
        { "accept", q = 726, t = "Accept Passing Word of a Threat" },
        { "turnin", q = 726, t = "Turn in Passing Word of a Threat" },
    } },
} })
ns.cdb.route = "T:route:chain"
P.BuildChains(ns.routes)
W.turned[724] = true
W.turned[725] = true -- 725 abgegeben, 726 noch offen
check("H7 Uldaman: maßgebliche Kette 725->726 vorhanden", P.ChainAhead(725) == false)
check("H7 Uldaman: Rückwärtskante 726->725 wird nicht erzeugt", P.ChainAhead(726) == false)
check("H7 Uldaman: Accept 726 nicht fälschlich erledigt", P.Done({ "accept", q = 726 }, { routeId = "T:route:chain", si = 1, ai = 4 }) == false)
W.turned[726] = true
check("H7 Uldaman: echte Vorwärtskante 725->726 bleibt wirksam", P.ChainAhead(725) == true)
-- Heuristik nur ohne QuestieDB-Eintrag: Quest 9001 hat keinen Eintrag, darf per Titel verknüpft werden.
ns.chainData = { [725] = 726 }
ResetWorld(40)
AddRoute({ id = "T:route:chain2", k = "route", n = "Chain2", s = {
    { a = { { "turnin", q = 9001, t = "Turn in Foo" }, { "accept", q = 9002, t = "Accept Foo" } } },
} })
ns.cdb.route = "T:route:chain2"
P.BuildChains(ns.routes)
W.turned[9002] = true
check("H7 Heuristik: ohne QuestieDB-Eintrag greift gleichnamige Kette", P.ChainAhead(9001) == true)
ns.chainData = {}

-- H3 Aura: Blocking-Bedingung wie aura der Quelle. Negatives ID/Rev kehrt um; nil (geheim) zählt nicht als erledigt.
ResetWorld(40)
local oldAura = S.Aura
S.Aura = function(id, unit, duration, stacks)
    if id == 30430 then return true end
    if id == 70794 then return false end
    if id == 99999 then return nil end
    return false
end
check("H3 Aura: Buff vorhanden erledigt", P.Done({ "aura", id = 30430 }, { routeId = "t", si = 1, ai = 1 }) == true)
check("H3 Aura: Buff fehlt nicht erledigt", P.Done({ "aura", id = 70794 }, { routeId = "t", si = 1, ai = 1 }) == false)
check("H3 Aura: reverse erledigt wenn Buff fehlt", P.Done({ "aura", id = 70794, rev = true }, { routeId = "t", si = 1, ai = 1 }) == true)
check("H3 Aura: reverse nicht erledigt wenn Buff da", P.Done({ "aura", id = 30430, rev = true }, { routeId = "t", si = 1, ai = 1 }) == false)
check("H3 Aura: geheim/nil nie als erledigt", P.Done({ "aura", id = 99999 }, { routeId = "t", si = 1, ai = 1 }) == false)
S.Aura = oldAura

-- B1 Auraskip: ohne Text in der Quelle Überspring-Bedingung, nicht blockierend. Geschützt/unbekannt -> nicht entfallen.
ResetWorld(40)
local oldAura2 = S.Aura
S.Aura = function(id)
    if id == 30430 then return true end
    if id == 70794 then return false end
    if id == 99999 then return nil end
    return false
end
check("B1 Auraskip: nicht blockierend", P.BLOCKING.auraskip == nil)
check("B1 Auraskip: Buff vorhanden -> Schritt entfällt", ns.Progress.Applies({ a = { { "auraskip", id = 30430 } } }, S.Player()) == false)
check("B1 Auraskip: Buff fehlt -> Schritt bleibt", ns.Progress.Applies({ a = { { "auraskip", id = 70794 } } }, S.Player()) == true)
check("B1 Auraskip: umgekehrt (rev/negative ID), Buff fehlt -> Schritt entfällt", ns.Progress.Applies({ a = { { "auraskip", id = 70794, rev = true } } }, S.Player()) == false)
check("B1 Auraskip: umgekehrt, Buff vorhanden -> Schritt bleibt", ns.Progress.Applies({ a = { { "auraskip", id = 30430, rev = true } } }, S.Player()) == true)
check("B1 Auraskip: geschützt/unbekannt (nil) -> nicht entfallen", ns.Progress.Applies({ a = { { "auraskip", id = 99999 } } }, S.Player()) == true)
S.Aura = oldAura2

-- H3 Reputation: blocking und reputationskip wie reputation der Quelle.
ResetWorld(40)
local oldRep = S.Reputation
S.Reputation = function(factionID)
    if factionID == 942 then return 5, 3200, 3000, 9000 end -- friendly, 200 into friendly
    if factionID == 576 then return 4, 100, 0, 3000 end -- neutral, 100 into neutral
    return nil
end
check("H3 Ruf: friendly erreicht", P.Done({ "reputation", fac = 942, stand = 5 }, { routeId = "t", si = 1, ai = 1 }) == true)
check("H3 Ruf: honored noch nicht erreicht", P.Done({ "reputation", fac = 942, stand = 6 }, { routeId = "t", si = 1, ai = 1 }) == false)
check("H3 Ruf: below-Operator (<) erfüllt wenn unter Schwelle", P.Done({ "reputation", fac = 942, stand = 6, below = true }, { routeId = "t", si = 1, ai = 1 }) == true)
check("H3 Ruf: unbekannte Fraktion nicht erledigt", P.Done({ "reputation", fac = 1, stand = 4 }, { routeId = "t", si = 1, ai = 1 }) == false)
local repSkipStep = { a = { { "reputationskip", fac = 942, stand = 6, below = true, skip = true } } }
-- SkipByAction ist lokal; teste über Applies: reputationskip below+unter honored => skip => Applies false
check("H3 Ruf skip: reputationskip below unter Schwelle überspringt Schritt", ns.Progress.Applies(repSkipStep, S.Player()) == false)
local repNoSkipStep = { a = { { "reputationskip", fac = 942, stand = 5, below = true, skip = true } } }
check("H3 Ruf skip: reputationskip below bei erreichtem Stand überspringt nicht", ns.Progress.Applies(repNoSkipStep, S.Player()) == true)
S.Reputation = oldRep

-- C1/C2: Geschützte/Secret-Werte dürfen nicht verglichen werden -> nil (unbekannt), Schritt hält/entfällt nicht.
do
    local oldIsSecret = ns.IsSecret
    local oldC = C_UnitAuras
    local oldUB, oldUD = UnitBuff, UnitDebuff
    local oldGetTime = GetTime
    local oldAuraFn = S.Aura
    local SECRET = {}
    ns.IsSecret = function(v) return v == SECRET end
    -- Echte State-Aura laden (test-engine stubbt S.Aura global; hier brauchen wir die echte Secret-Logik)
    local tmp = {}
    for k, v in pairs(ns) do tmp[k] = v end
    tmp.IsSecret = ns.IsSecret
    assert(loadfile("src/Engine/State.lua"))("UltimaLevelingXP", tmp)
    S.Aura = tmp.State.Aura
    GetTime = function() return 100 end
    S._auraCache = nil
    C_UnitAuras = { GetAuraDataByIndex = function(_, i, filter)
        if i == 1 and filter == "HELPFUL" then
            return { spellId = SECRET, applications = 1, duration = 0, expirationTime = 0 }
        end
        return nil
    end }
    UnitBuff = nil; UnitDebuff = nil
    check("C1 Aura: geheimer spellId -> nil", S.Aura(12345) == nil)
    check("C1 Aura: geheimer spellId -> Done nicht erledigt", P.Done({ "aura", id = 12345 }, { routeId = "t", si = 1, ai = 1 }) == false)
    check("C1 Aura: geheimer spellId -> auraskip entfällt nicht", ns.Progress.Applies({ a = { { "auraskip", id = 12345 } } }, S.Player()) == true)
    S._auraCache = nil
    C_UnitAuras = { GetAuraDataByIndex = function(_, i, filter)
        if i == 1 and filter == "HELPFUL" then
            return { spellId = 12345, applications = SECRET, duration = 0, expirationTime = 0 }
        end
        return nil
    end }
    check("C1 Aura: geheimer count -> nil", S.Aura(12345) == nil)
    tmp.State._auraCache = { abgelaufen = { t = 99, v = true } }
    S.Aura(67890)
    check("C1 Aura: Cache-Eintrag älter als 0,5 s wird entfernt", tmp.State._auraCache["abgelaufen"] == nil)
    S.Aura = oldAuraFn
    ns.IsSecret = oldIsSecret
    C_UnitAuras = oldC
    UnitBuff, UnitDebuff = oldUB, oldUD
    GetTime = oldGetTime
    S._auraCache = nil
end
do
    local oldIsSecret = ns.IsSecret
    local oldG, oldCR = GetFactionInfoByID, C_Reputation
    local oldRepFn = S.Reputation
    local SECRET = {}
    ns.IsSecret = function(v) return v == SECRET end
    local tmp = {}
    for k, v in pairs(ns) do tmp[k] = v end
    tmp.IsSecret = ns.IsSecret
    assert(loadfile("src/Engine/State.lua"))("UltimaLevelingXP", tmp)
    S.Reputation = tmp.State.Reputation
    GetFactionInfoByID = function(factionID)
        if factionID == 942 then return "Test", "desc", SECRET, 3000, 9000, 3200 end
        return nil
    end
    C_Reputation = nil
    check("C2 Ruf: geheimer standing -> nil", S.Reputation(942) == nil)
    check("C2 Ruf: geheimer standing -> Done nicht erledigt", P.Done({ "reputation", fac = 942, stand = 5 }, { routeId = "t", si = 1, ai = 1 }) == false)
    check("C2 Ruf: geheimer standing -> reputationskip entfällt nicht", ns.Progress.Applies({ a = { { "reputationskip", fac = 942, stand = 6, below = true, skip = true } } }, S.Player()) == true)
    GetFactionInfoByID = function(factionID)
        if factionID == 942 then return "Test", "desc", 5, 3000, 9000, SECRET end
        return nil
    end
    check("C2 Ruf: geheimer earnedValue -> nil", S.Reputation(942) == nil)
    check("C2 Ruf: ReputationMet mit geheimem earnedValue -> keine Entscheidung",
        P.ReputationMet({ rep = 100, stand = 5 }, 5, SECRET, 3000, 9000) == nil)
    S.Reputation = oldRepFn
    ns.IsSecret = oldIsSecret
    GetFactionInfoByID, C_Reputation = oldG, oldCR
end

-- Bedingungen an Hinweisen, "erledigt mit", "optional" und Labels ("<< Warrior"): gelten nur für diese Charaktere.
-- Anlass: Paladin bekam "Liferoot für die Whirlwind-Axe-Quest aufheben" (nur Krieger), Bericht 2026-11-30.
do
    local warrior = { race = "Human", class = "WARRIOR", faction = "Alliance", game = "FOREVER", sex = 2, locale = "enUS", level = 35 }
    local paladin = S.Player()
    -- echte Daten: alle Whirlwind-Axe-Hinweise in Allianz-Routen
    local seen, forPaladin, forWarrior = 0, 0, 0
    for _, r in ipairs(ns.routes) do
        for _, st in ipairs(r.s) do
            local raw = false
            for _, h in ipairs(st.h or {}) do if h:find("Whirlwind Axe", 1, true) then raw = true end end
            if raw and ns.Cond.Eval(st.c, warrior) then
                seen = seen + 1
                if ns.Cond.Eval(st.c, paladin) then -- Krieger-Schritte ("step << Warrior") gelten für ihn gar nicht
                    for _, h in ipairs(P.Hints(st, paladin)) do if h:find("Whirlwind Axe", 1, true) then forPaladin = forPaladin + 1 end end
                end
                for _, h in ipairs(P.Hints(st, warrior)) do if h:find("Whirlwind Axe", 1, true) then forWarrior = forWarrior + 1 end end
            end
        end
    end
    check("Hinweise: Whirlwind Axe nur für Krieger (echte Daten)", seen > 0 and forPaladin == 0 and forWarrior > 0,
        ("%d Schritte, Paladin %d, Krieger %d"):format(seen, forPaladin, forWarrior))
    local st = { a = {}, h = { "alle", "nur Krieger", "kein Krieger" }, hc = { [2] = "Warrior", [3] = "!Warrior" } }
    local function joined(pl) return table.concat(P.Hints(st, pl), "|") end
    check("Hinweise: Bedingung je Zeile", joined(paladin) == "alle|kein Krieger" and joined(warrior) == "alle|nur Krieger",
        joined(paladin) .. " / " .. joined(warrior))
    st.hEn = { "all", "warrior only", "no warrior" }
    check("Hinweise: englische Fassung gefiltert wie die übersetzte", table.concat(P.Hints(st, paladin, true), "|") == "all|no warrior")
    -- erledigt mit nur für Krieger: für den Paladin ein normaler Haupt-Schritt
    ResetWorld(22)
    W.onLog[900331] = true
    AddRoute({ id = "T:route:cwbedingt", k = "route", n = "CwBedingt", s = {
        { cwl = { { "next", "Warrior" } }, a = { { "complete", q = 900331, o = 1 } } },
        { a = { { "accept", q = 900332 } } },
    } })
    ns.cdb.route = "T:route:cwbedingt"
    local v1 = R.Evaluate()
    check("Erledigt mit << Warrior: Paladin hat den Schritt als Haupt-Schritt", v1.main == 1 and #v1.with == 0,
        ("main %s, mit %d"):format(tostring(v1.main), #v1.with))
    check("Erledigt mit << Warrior: Krieger hat ihn nebenher", P.Cw(ns.routes[#ns.routes].s[1], warrior) == "next"
        and P.Cw(ns.routes[#ns.routes].s[1], paladin) == nil)
    -- erste geltende Zeile gewinnt (Quelle GuideLoader: Wert nur setzen, wenn noch leer)
    local two = { cw = "TurtleSouth", cwl = { { "TurtleSouth" }, { "prospector", "Hunter" } }, a = {} }
    local hunter = { race = "Human", class = "HUNTER", faction = "Alliance", game = "FOREVER", level = 18 }
    check("Erledigt mit: erste geltende Zeile gewinnt", P.Cw(two, hunter) == "TurtleSouth" and P.Cw(two, paladin) == "TurtleSouth")
    local first = { cw = "b", cwl = { { "a", "Hunter" }, { "b" } }, a = {} }
    check("Erledigt mit: bedingte Zeile vorn gilt für ihre Klasse", P.Cw(first, hunter) == "a" and P.Cw(first, paladin) == "b")
    -- Auswertung nutzt P.Optional: verpasster optionaler Schritt nur für Schurken übersprungen
    ResetWorld(22)
    AddRoute({ id = "T:route:optbedingt", k = "route", n = "OptBedingt", s = {
        { oc = { "Rogue" }, a = { { "accept", q = 900351 } } },
        { a = { { "accept", q = 900352 } } },
        { a = { { "accept", q = 900353 } } },
    } })
    W.onLog[900352] = true
    ns.cdb.route = "T:route:optbedingt"
    local v3 = R.Evaluate()
    check("Optional << Rogue: Paladin muss den Schritt trotzdem machen", v3.main == 1, "main " .. tostring(v3.main))
    -- Gegenfälle über die Auswertung: Schurke überspringt den verpassten Schritt, Krieger hat den Begleiter
    local realPlayer = S.Player
    S.Player = function() return { race = "Human", class = "ROGUE", faction = "Alliance", game = "FOREVER", sex = 2,
        locale = "enUS", level = W.level } end
    ns.cdb.pointer, ns.cdb.open = {}, {}
    local v4 = R.Evaluate()
    check("Optional << Rogue: Schurke überspringt den verpassten Schritt", v4.main ~= 1, "main " .. tostring(v4.main))
    S.Player = function() return { race = "Human", class = "WARRIOR", faction = "Alliance", game = "FOREVER", sex = 2,
        locale = "enUS", level = W.level } end
    ResetWorld(22)
    W.onLog[900331] = true
    ns.cdb.route = "T:route:cwbedingt"
    local v5 = R.Evaluate()
    check("Erledigt mit << Warrior: Krieger hat den Schritt nebenher (Auswertung)", v5.main == 2 and #v5.with == 1,
        ("main %s, mit %d"):format(tostring(v5.main), #v5.with))
    S.Player = realPlayer
    -- Reisewissen in englischem Hinweis nur, wenn der Hinweis für den Charakter gilt
    local hs = { a = {}, h = { "Lauf", "Boot" }, hEn = { "run", "take the boat" }, hc = { [2] = "Warrior" } }
    check("Hinweise englisch: Bedingung gilt auch dort", table.concat(P.Hints(hs, paladin, true), "|") == "run")
    -- optional nur für Schurken: für den Paladin Pflicht
    local opt = { oc = { "Rogue" }, a = {} }
    check("Optional << Rogue: für Paladin Pflicht, für Schurken optional", P.Optional(opt, paladin) == false
        and P.Optional(opt, { class = "ROGUE", race = "Human", faction = "Alliance", level = 30 }) == true
        and P.Optional({ o = true, a = {} }, paladin) == true)
    -- Label nur für Zwerge: für den Menschen zählt es nicht
    ResetWorld(22)
    W.onLog[900341] = true
    AddRoute({ id = "T:route:labelbedingt", k = "route", n = "LabelBedingt", s = {
        { cw = "ende", a = { { "complete", q = 900341, o = 1 } } },
        { lb = "ende", a = { { "accept", q = 900342 } } },
        { a = { { "accept", q = 900343 } } },
        { lb = "ende", lbc = { ende = "Dwarf" }, a = { { "accept", q = 900344 } } },
    } })
    ns.cdb.route = "T:route:labelbedingt"
    local v2 = R.Evaluate()
    -- Ziel ist Schritt 2 (das Label ohne Bedingung), nicht 4: der Begleiter endet mit Schritt 2
    W.turned[900342] = true
    v2 = R.Evaluate()
    check("Label << Dwarf: Mensch nimmt das Label ohne Bedingung", v2.main == 3 and #v2.with == 0,
        ("main %s, mit %d"):format(tostring(v2.main), #v2.with))
    ns.cdb.route = nil
end

-- Nachholen und Abgabe-Abdeckung beachten Fraktion, Kopfbedingung der Route und Bedingung der Handlung
-- (Logikprüfung 2026-11-30: ein Paladin durfte in Horde- oder Jäger-Schritte geschickt werden).
do
    ResetWorld(16)
    ns.cdb.open = {}
    W.onLog[4762], W.onLog[4740] = true, true
    local function Src(f, c, ac, df)
        return { route = { id = "T:quelle:" .. f .. tostring(c) .. tostring(ac), f = f, c = c, df = df, k = "route", s = {
            { a = { { "goto", m = 1439, x = -387, y = 7219, w = true, ci = 1 }, { "complete", q = 4762, o = 1, c = ac } } },
        } }, si = 1, c = ac }
    end
    local realSources = R.QuestSources
    R.QuestSources = function() return { Src("H"), Src("A", "Hunter"), Src("A", nil, "Warrior"), Src("A", nil, nil, "Skyborne") } end
    R.Load("A:route:16-19 Darkshore")
    local vx = R.Evaluate()
    check("Nachholen: keine Horde-, Jäger-, Krieger- oder Skyborne-Quelle für einen Paladin", vx.catchup == nil,
        vx.catchup and vx.catchup.route.id or "keine")
    R.QuestSources = function() return { Src("H"), Src("A") } end
    -- ohne passende Quelle wurde die Abgabe eben zurückgestellt: Zustand für den Gegenfall frisch
    ns.cdb.open, ns.cdb.pointer = {}, {}
    vx = R.Evaluate()
    check("Nachholen: passende Quelle wird weiter genommen", vx.catchup ~= nil and vx.catchup.route.id == "T:quelle:Anilnil",
        vx.catchup and vx.catchup.route.id or "keine")
    R.QuestSources = realSources
    local own = { id = "T:route:abgabe", s = {
        { a = { { "turnin", q = 900361 } }, c = "Warrior" },
        { a = { { "turnin", q = 900362, c = "Warrior" } } },
        { a = { { "turnin", q = 900363 } } },
    } }
    -- zwei Handlungen derselben Quest mit verschiedenen Bedingungen: beide bleiben Quellen
    local saved = R.QuestSourcesReset and R.QuestSourcesReset()
    local twoSrc = AddRoute({ id = "T:route:zweiquellen", k = "route", n = "ZweiQuellen", s = {
        { a = { { "goto", m = 1439, x = 1, y = 1 }, { "complete", q = 900371, o = 1, c = "!Paladin" },
            { "complete", q = 900371, o = 1, c = "Paladin" } } },
    } })
    if R.QuestSourcesReset then R.QuestSourcesReset() end
    local conds = {}
    for _, src in ipairs(R.QuestSources(900371)) do if src.route == twoSrc then conds[#conds + 1] = tostring(src.c) end end
    check("Nachhol-Quellen: je Bedingung ein Eintrag", #conds == 2, table.concat(conds, ","))
    -- erster Wegpunkt der Quelle nur, wenn er für den Charakter gilt (Jäger-Wegpunkt in anderer Zone zuerst)
    ResetWorld(16)
    ns.cdb.open, ns.cdb.pointer = {}, {}
    W.onLog[4762], W.onLog[4740] = true, true
    local realSources2 = R.QuestSources
    local hunterFirst = { route = { id = "T:quelle:jaegerweg", f = "A", k = "route", s = {
        { a = { { "goto", m = 1440, x = 1, y = 1, c = "Hunter" }, { "goto", m = 1439, x = -387, y = 7219, w = true, ci = 1 },
            { "complete", q = 4762, o = 1 } } } } }, si = 1 }
    R.QuestSources = function() return { hunterFirst } end
    R.Load("A:route:16-19 Darkshore")
    local v6 = R.Evaluate()
    check("Nachholen: Wegpunkt mit fremder Bedingung zählt nicht für die Zone", v6.catchup ~= nil
        and v6.catchup.route.id == "T:quelle:jaegerweg", v6.catchup and v6.catchup.route.id or "keine")
    R.QuestSources = realSources2
    check("Abgabe-Abdeckung: nur Schritte und Handlungen, die für den Charakter gelten",
        R.HasTurnin(own, 900361, S.Player()) == nil and R.HasTurnin(own, 900362, S.Player()) == nil
        and R.HasTurnin(own, 900363, S.Player()) == 3)
end

-- Bank (Bericht 2026-12-06): "Lege folgende Items in die Bank" ohne Liste; die Zeile nennt jetzt die Items aus den
-- IDs der Daten, noch nicht geladene werden angefordert und bis dahin mit ID genannt
do
    local realName = S.ItemName
    local hadItem = C_Item
    local requested = {}
    C_Item = setmetatable({ RequestLoadItemDataByID = function(i) requested[#requested + 1] = i end }, { __index = hadItem or {} })
    S.ItemName = function(i) return ({ [5233] = "Stone of Relu", [5234] = "Flagongut's Fossil" })[i] end
    local dep = ns.Text.Action({ "bankdeposit", raw = "5233,5234,5996", t = "Deposit the following items into your bank:" })
    check("Bank: Einlagern nennt die Items", dep:find("Stone of Relu", 1, true) ~= nil and dep:find("Flagongut's Fossil", 1, true) ~= nil
        and dep:find("5996", 1, true) ~= nil and dep:find("following", 1, true) == nil, dep)
    check("Bank: ungeladenes Item wird angefordert", #requested == 1 and requested[1] == 5996, table.concat(requested, ","))
    local wd = ns.Text.Action({ "bankwithdraw", raw = "5233", t = "Withdraw the following items from your bank:" })
    check("Bank: Herausnehmen nennt das Item", wd:find("Stone of Relu", 1, true) ~= nil and wd:find("Bank", 1, true) ~= nil, wd)
    local empty = ns.Text.Action({ "bankdeposit", raw = "", t = "Deposit" })
    check("Bank: ohne IDs bleibt der Datentext", empty == "Deposit", tostring(empty))
    -- Bericht 2026-12-06: 25 Namen, die meisten nicht dabei; Seiten-Serien zusammengefasst, nur Mitgeführtes genannt
    local pages = { [601] = "Green Hills - Page 1", [604] = "Green Hills - Page 4", [606] = "Green Hills - Page 6",
        [700] = "Silk Cloth", [701] = "Blue Pearl" }
    S.ItemName = function(i) return pages[i] end
    local bags = { [601] = 1, [604] = 1, [700] = 5 }
    C_Item.GetItemCount = function(i) return bags[i] or 0 end
    local plain = function(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local grouped = plain(ns.Text.Action({ "bankdeposit", raw = "700,601,604,606,701" }))
    check("Bank: nur Mitgeführtes, Seiten zusammengefasst", grouped:find("Silk Cloth; Green Hills - Page 1, 4", 1, true) ~= nil
        and not grouped:find("Page 6", 1, true) and not grouped:find("Blue Pearl", 1, true), grouped)
    bags = {}
    local none = plain(ns.Text.Action({ "bankdeposit", raw = "700,601,604" }))
    check("Bank: nichts dabei, dann die ganze Liste", none:find("Silk Cloth; Green Hills - Page 1, 4", 1, true) ~= nil, none)
    local unloaded = plain(ns.Text.Action({ "bankdeposit", raw = "8001,8002" }))
    check("Bank: ungeladene Platzhalter bleiben einzeln", unloaded:find("8001; ", 1, true) ~= nil
        and unloaded:find("8002", 1, true) ~= nil, unloaded)
    S.ItemName, C_Item = realName, hadItem
end

-- Ruhestein (Bericht 2026-12-01): Binde-Schritt nennt den Ort, Benutzen-Schritt das Ziel; "Hearth to Nijel's
-- Point" ist nichts zu tun, wenn der Ruhestein woanders gebunden ist.
do
    local realBind = S.BindLocation
    S.BindLocation = function() return W.bound and ("Area " .. W.bound) or nil end
    local home = { "home", area = 442, place = "Nijel's Point", t = "Set your Hearthstone to Nijel's Point" }
    local text = ns.Text.Action(home)
    check("Ruhestein binden: Zeile nennt den Ort", text:find("Area 442", 1, true) ~= nil, text)
    local homeNoArea = { "home", place = "Nijel's Point" }
    check("Ruhestein binden: ohne Gebiets-ID der Ort aus den Daten", ns.Text.Action(homeNoArea):find("Nijel's Point", 1, true) ~= nil,
        ns.Text.Action(homeNoArea))
    ResetWorld(35)
    local realBoundTo = S.BoundTo
    S.BoundTo = function(area) local b = S.BindLocation(); return b ~= nil and S.AreaName(area) == b end
    local ctx = { routeId = "x", si = 1, ai = 1 }
    -- Nijel's Point (608) mit Gasthaus 6080 als gleichwertig; Astranaar (415) ist ein bekannter anderer Bindeort
    local hs = { "hs", area = 608, alt = { 6080 }, place = "Nijel's Point", t = "Hearth to Nijel's Point" }
    W.bound = 415
    check("Ruhestein benutzen: Zeile nennt den gebundenen Ort", ns.Text.Action(hs):find("Area 415", 1, true) ~= nil, ns.Text.Action(hs))
    check("Ruhestein benutzen: an bekanntem anderem Ort gebunden -> nichts zu tun", P.Done(hs, ctx) == true)
    W.bound = 608
    check("Ruhestein benutzen: dort gebunden -> bleibt offen", P.Done(hs, ctx) == false)
    W.bound = 6080
    check("Ruhestein benutzen: im Gasthaus des Ortes gebunden -> bleibt offen", P.Done(hs, ctx) == false)
    W.bound = 987654
    check("Ruhestein benutzen: unbekannter Bindeort (Gasthaus ohne Beleg) -> bleibt offen", P.Done(hs, ctx) == false)
    W.bound = nil
    check("Ruhestein benutzen: Bindung unbekannt -> bleibt offen", P.Done(hs, ctx) == false)
    local realName = S.AreaName
    S.AreaName = function() return nil end
    W.bound = 415
    check("Ruhestein benutzen: Gebietsnamen nicht geladen -> bleibt offen", P.Done(hs, ctx) == false)
    S.AreaName = realName
    -- Binde-Schritt: im Gasthaus des Ortes gebunden zählt als erledigt
    local home2 = { "home", area = 150, alt = { 2104 }, place = "Menethil Harbor" }
    W.bound = 2104
    check("Ruhestein binden: Gasthaus des Ortes zählt als gebunden", P.Done(home2, ctx) == true)
    S.BoundTo = realBoundTo
    -- echte Daten: Gasthäuser aus der Quelle, Shadowprey korrigiert
    local found = {}
    for _, r in ipairs(ns.routes) do
        for _, st in ipairs(r.s) do
            for _, a in ipairs(st.a) do
                if (a[1] == "hs" or a[1] == "home") and a.place then
                    found[a[1] .. ":" .. a.place] = { a.area or a.parea, table.concat(a.alt or {}, ",") }
                end
            end
        end
    end
    local k, m = found["hs:Kharanos"], found["hs:Menethil Harbor"]
    check("Daten: Kharanos kennt Thunderbrew (2102), Menethil die Deepwater Tavern (2104)",
        k and k[2]:find("2102", 1, true) ~= nil and m and m[2]:find("2104", 1, true) ~= nil,
        tostring(k and k[2]) .. " / " .. tostring(m and m[2]))
    -- echte Daten: Nijel's Point kennt sein Gebiet
    local withArea, total = 0, 0
    for _, r in ipairs(ns.routes) do
        for _, st in ipairs(r.s) do
            for _, a in ipairs(st.a) do
                if a[1] == "hs" and a.t and a.t:find("Nijel's Point", 1, true) then
                    total = total + 1
                    if a.area then withArea = withArea + 1 end
                end
            end
        end
    end
    check("Daten: Ruhestein nach Nijel's Point kennt das Gebiet", total > 0 and withArea == total, withArea .. " von " .. total)
    S.BindLocation = realBind
end

-------------------------------------------------------------------------------
-- XPRate: reine Funktion mit injizierter Zeit (Engine/State.lua)
-- Platzhalter unter 2 Min, Rate, Levelwechsel mit alter Max-XP, Restzeit, Fenster 15 Min
-------------------------------------------------------------------------------
do
    local XPRate = ns.XPRate
    XPRate.Reset()
    local rate, remaining = XPRate.Rate(100, 620, 1000)
    check("XP-Rate: ohne Messung ist Rate nil", rate == nil and remaining == nil)

    -- 300 XP in 10 Minuten: 1800 XP/h, Rest 700 XP = 1400 s
    XPRate.Reset()
    XPRate.Update(100, 0, 1000, 14)
    XPRate.Update(700, 300, 1000, 14)
    rate, remaining = XPRate.Rate(700, 300, 1000)
    check("XP-Rate: 300 XP in 10 Min -> 1800 XP/h", rate ~= nil and math.floor(rate + 0.5) == 1800,
        tostring(rate) .. " XP/h")
    check("XP-Rate: Restzeit 700 XP bei 1800 XP/h -> 1400 s", remaining ~= nil and math.floor(remaining + 0.5) == 1400,
        tostring(remaining) .. " s")

    -- Unter 2 Minuten Messzeit: Platzhalter
    XPRate.Reset()
    XPRate.Update(100, 0, 1000, 14)
    XPRate.Update(200, 200, 1000, 14)
    rate = XPRate.Rate(200, 200, 1000)
    check("XP-Rate: unter 2 Min Messzeit -> Platzhalter", rate == nil, tostring(rate))

    -- Levelwechsel: Level 14 bei 900 XP, Aufstieg, dann 200 XP in Level 15 (Max 1200);
    -- die Max-XP 1000 vor dem Wechsel gilt als Meilenstein (300 XP in 200 s = 5400 XP/h)
    XPRate.Reset()
    XPRate.Update(100, 900, 1000, 14)
    XPRate.Update(300, 200, 1200, 15)
    rate, remaining = XPRate.Rate(300, 200, 1200)
    check("XP-Rate: Levelwechsel verrechnet Max-XP vor dem Wechsel",
        rate ~= nil and math.floor(rate + 0.5) == 5400, tostring(rate) .. " XP/h")
    check("XP-Rate: Restzeit ueber den Levelwechsel -> 11 Min",
        remaining ~= nil and math.floor(remaining / 60 + 0.5) == 11,
        tostring(math.floor(remaining / 60 + 0.5)) .. " Min")

    -- Gleitendes Fenster 15 Minuten: alte Proben fallen heraus
    XPRate.Reset()
    XPRate.Update(100, 0, 1000, 14)
    XPRate.Update(1000, 500, 1000, 14)
    rate = XPRate.Rate(1000, 500, 1000)
    check("XP-Rate: 500 XP in 15 Min -> 2000 XP/h", rate ~= nil and math.floor(rate + 0.5) == 2000,
        tostring(rate) .. " XP/h")
    -- Eine neue Probe setzt das Fenster neu; die alte bei t=100 fallt heraus,
    -- zu wenig Zeit seit der neuen Probe -> Platzhalter
    XPRate.Update(1900, 600, 1000, 14)
    rate = XPRate.Rate(1900, 600, 1000)
    check("XP-Rate: alte Probe außerhalb des Fensters verworfen (100 XP in 15 Min -> 400 XP/h)",
        rate ~= nil and math.floor(rate + 0.5) == 400, tostring(rate) .. " XP/h")
    rate = XPRate.Rate(1901, 600, 1000)
    check("XP-Rate: nur die neue Probe bleibt -> unter 2 Min -> Platzhalter", rate == nil, tostring(rate))
end

-- Einstieg mitten drin (Analyse 2026-12-07, Stufe 2 Punkt 7): erstes Laden einer Route setzt den Zeiger hinter
-- den belegten Fortschritt; Quests im Log bleiben samt Annahme erreichbar
do
    local function Entry(id, steps)
        AddRoute({ id = id, k = "route", n = id, s = steps })
        ns.cdb.pointer[id] = nil
        R.Load(id, true)
        return ns.cdb.pointer[id], R.Evaluate()
    end
    ns.questsReady = true
    ResetWorld(22)
    -- Lehrer, Ruhestein und abgegebene Quests vorn, danach eine nie angenommene Quest
    W.turned[900951], W.turned[900952] = true, true
    local ptr, v = Entry("T:route:einstieg1", {
        { a = { { "train", sp = 900990 } } },
        { a = { { "accept", q = 900951 } } },
        { a = { { "hs" } } },
        { a = { { "turnin", q = 900951 }, { "accept", q = 900952 } } },
        { a = { { "turnin", q = 900952 } } },
        { a = { { "accept", q = 900953 } } },
    })
    check("Einstieg: Zeiger hinter der letzten abgegebenen Quest", ptr == 6 and v.main == 6,
        "Zeiger " .. tostring(ptr) .. ", Schritt " .. tostring(v.main))

    -- Quest im Log: ihre Annahme bleibt erreichbar (Abbruch -> neu annehmen)
    ResetWorld(22)
    W.turned[900961] = true
    W.onLog[900962] = true
    HAS_OBJECTIVES[900962] = true
    ptr = Entry("T:route:einstieg2", {
        { a = { { "train", sp = 900991 } } },
        { a = { { "accept", q = 900962 } } },
        { a = { { "accept", q = 900961 } } },
        { a = { { "turnin", q = 900961 } } },
        { a = { { "turnin", q = 900962 } } },
    })
    check("Einstieg: beginnt bei der Annahme einer Quest im Log", ptr == 2, "Zeiger " .. tostring(ptr))

    -- frische Figur ohne Fortschritt: Route beginnt vorn
    ResetWorld(22)
    ptr = Entry("T:route:einstieg3", {
        { a = { { "train", sp = 900992 } } },
        { a = { { "accept", q = 900971 } } },
    })
    check("Einstieg: ohne Fortschritt vorn", ptr == nil or ptr == 1, "Zeiger " .. tostring(ptr))

    -- vorhandener Zeiger bleibt unangetastet (zweites Laden)
    ResetWorld(22)
    W.turned[900981] = true
    AddRoute({ id = "T:route:einstieg4", k = "route", n = "e4", s = {
        { a = { { "train", sp = 900993 } } },
        { a = { { "turnin", q = 900981 } } },
        { a = { { "accept", q = 900982 } } },
    } })
    ns.cdb.pointer["T:route:einstieg4"] = 1
    R.Load("T:route:einstieg4", true)
    check("Einstieg: gespeicherter Zeiger bleibt", ns.cdb.pointer["T:route:einstieg4"] == 1)

    -- Questlog noch nicht gelesen: kein Einstieg berechnet
    ResetWorld(22)
    W.turned[900981] = true
    ns.questsReady = false
    ns.cdb.pointer["T:route:einstieg4"] = nil
    R.Load("T:route:einstieg4", true)
    check("Einstieg: ohne gelesenes Questlog kein Sprung", ns.cdb.pointer["T:route:einstieg4"] == nil)
    ns.questsReady = true

    -- Weiterschalten in eine Folge-Route (R.Load ohne entry): kein Sprung, auch wenn ihre ersten Quests
    -- schon in der Vorgänger-Route abgegeben wurden (code-pruefer 2026-12-07, Befund hoch)
    ResetWorld(22)
    W.turned[900985], W.turned[900986] = true, true
    AddRoute({ id = "T:route:einstieg5", k = "route", n = "e5", s = {
        { a = { { "accept", q = 900987 } } },
        { a = { { "turnin", q = 900985 } } },
        { a = { { "turnin", q = 900986 } } },
        { a = { { "accept", q = 900988 } } },
    } })
    ns.cdb.pointer["T:route:einstieg5"] = nil
    R.Load("T:route:einstieg5")
    check("Einstieg: Folge-Route ohne Sprung", ns.cdb.pointer["T:route:einstieg5"] == nil)

    -- "Automatisch" ist eine Handwahl: Sprung auch, wenn die Figur schon eine andere Route hat
    local find = R.FindRoute
    R.FindRoute = function() return R.Get("T:route:einstieg5") end
    ns.cdb.route, ns.cdb.pointer["T:route:einstieg5"] = "T:route:einstieg4", nil
    R.AutoSelect(true)
    R.FindRoute = find
    check("Einstieg: Automatisch springt hinter den Fortschritt", ns.cdb.route == "T:route:einstieg5"
        and ns.cdb.pointer["T:route:einstieg5"] == 4, "Zeiger " .. tostring(ns.cdb.pointer["T:route:einstieg5"]))
    ns.cdb.route = nil
end

io.write(fails == 0 and "Alle Pruefungen OK\n" or (fails .. " Pruefungen fehlgeschlagen\n"))
os.exit(fails == 0 and 0 or 1)
