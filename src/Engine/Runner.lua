-- Runner: waehlt die Route, findet den aktuellen Schritt und wechselt zur Folge-Route.
--
-- Ein Schritt mit blockierenden Handlungen (annehmen, abgeben, Ziele, ...) ist "Haupt-Schritt".
-- Schritte ohne solche Handlungen (nur Weg, Hinweis, Händler) sind "Vorlauf": sie werden mit dem
-- naechsten offenen Haupt-Schritt angezeigt und blockieren nie. So bleibt die Route nicht an einem
-- Wegpunkt haengen, an dem du schon vorbei bist.
local _, ns = ...
local R = {}
ns.Runner = R
local P, S = ns.Progress, ns.State

local OPTIONAL_LOOKAHEAD = 15
local WORK_LOOKAHEAD = 15     -- so viele Schritte weit sucht die Reise-Regel den nächsten Arbeitsschritt
local FP_DETOUR = 60          -- Sekunden: höchstens so viel Umweg für einen unbekannten Flugpunkt
-- Reise der Quelle, die der Reiseplaner ersetzt (Flugpunkt lernen und Ruhestein binden sind Arbeit)
local PLANNER_TRAVEL = { fly = true, zone = true, subzone = true, hs = true }
-- Hinweise der Quelle mit Reisewissen, das der Planer nicht hat (Tor, Tunnel, Boot/Portal auf demselben
-- Kontinent, Logout-Skip, Sprung): ein solcher Reise-Schritt bleibt Pflicht
local TRAVEL_KNOWLEDGE = { "boat", "ship", "zeppelin", "tram", "portal", "tunnel", "gate", "door", "interact",
    "logout", "skip", "jump", "elevator", "lift", "swim", "spirit healer", "die and" }
-- Gebiete auf einem Kontinent, die nur Boot oder Portal verbinden: Teldrassil mit Rut'theran (Boot nach
-- Darkshore) und Darnassus (nur über das Portal in Rut'theran) sind je ein eigenes Gebiet
local function Region(inMap, m)
    if ns.RETAIL then return nil end
    if inMap then
        if S.InMap(1457) then return 1457 end
        if S.InMap(1438) then return 1438 end
        return nil
    end
    if m == 1457 or m == 1438 then return m end
    return nil
end
local byId

local function FactionLetter(faction)
    return faction == "Alliance" and "A" or faction == "Horde" and "H" or "B"
end

function R.Index()
    if byId then return byId end
    byId = {}
    for _, r in ipairs(ns.routes or {}) do byId[r.id] = r end
    return byId
end

function R.Get(id) return R.Index()[id] end

-- Nach dem Nachladen oder Ergaenzen von Routen den Index neu aufbauen.
local sources -- Quest-ID -> { { route, si }, ... } (Schritte mit complete/collect dieser Quest)
function R.Reindex() byId, sources = nil, nil end

-------------------------------------------------------------------------------
-- Routenwahl (Locator)
-------------------------------------------------------------------------------
-- Alle Routen, die für diesen Charakter gelten, nach Startlevel sortiert.
-- Gilt die Route für diesen Charakter? Kopfbedingung der Quelle ("<< Alliance Hunter"): sonst bekäme
-- z. B. ein Krieger die Jäger-Route.
function R.Allowed(r, player)
    return not r.c or ns.Cond.Eval(r.c, player)
end

function R.Candidates(player, kind)
    local f = FactionLetter(player.faction)
    local list = {}
    for _, r in ipairs(ns.routes or {}) do
        if (r.f == f or r.f == "B") and r.k == kind and r.lo and r.hi and R.Allowed(r, player)
            and (not r.df or ns.Cond.Eval(r.df, player)) then
            list[#list + 1] = r
        end
    end
    -- Retail: mehrere Startgebiete teilen denselben Bereich (Exile's Reach, Heimatgebiet der Rasse). Vorn steht
    -- die Route, deren erstes Ziel in der Karte liegt, in der der Spieler steht; danach die ohne "(Alternative)".
    local here = {}
    if ns.RETAIL and ns.State and ns.State.InMap then
        for _, r in ipairs(list) do here[r] = R.StartsHere(r) end
    end
    table.sort(list, function(a, b)
        if a.lo ~= b.lo then return a.lo < b.lo end
        if ns.RETAIL then
            if (here[a] or false) ~= (here[b] or false) then return here[a] == true end
            if (a.o or 999) ~= (b.o or 999) then return (a.o or 999) < (b.o or 999) end
            local altA, altB = a.n:find("%(Alternative%)") ~= nil, b.n:find("%(Alternative%)") ~= nil
            if altA ~= altB then return altB end
        end
        return a.n < b.n
    end)
    return list
end

-- Erstes Wegziel einer Route liegt in der aktuellen Karte des Spielers (nur Retail-Startwahl)
function R.StartsHere(route)
    for _, s in ipairs(route.s or {}) do
        for _, a in ipairs(s.a or {}) do
            if a[1] == "goto" and a.m then return ns.State.InMap(a.m) end
        end
    end
    return false
end

-- Beste Route für das Level: die frueheste noch nicht abgeschlossene Route, deren Bereich das Level
-- enthaelt. So bleibt die Reihenfolge der Kette erhalten (Westfall vor Darkshore), und bereits erledigte
-- Routen werden uebersprungen. Classic-Fassungen gibt es seit 2026-11-29 nicht mehr in den Daten.
-- Wie viele Quests einer Route sind für diesen Charakter noch zu holen (weder im Log noch abgegeben)?
-- Maß dafür, ob sich eine Vorgänger-Route noch lohnt; Reise- und Trainer-Schritte zählen nicht.
local PREDECESSOR_MIN = 3
function R.OpenQuests(route, player)
    local open, seen = 0, {}
    for _, s in ipairs(route.s) do
        if ns.Cond.Eval(s.c, player) then
            for _, a in ipairs(s.a) do
                if a[1] == "accept" and a.q and not seen[a.q] and ns.Cond.Eval(a.c, player) then
                    seen[a.q] = true
                    if not S.OnQuest(a.q) and not S.TurnedIn(a.q) then open = open + 1 end
                end
            end
        end
    end
    return open
end

local function RouteInRange(player, kind)
    local fallback
    -- Erst Routen, in denen das Level echt innen liegt (am Bereichsende lohnt die Route kaum noch),
    -- dann Routen, an deren Ende du stehst.
    for _, inside in ipairs({ true, false }) do
        for _, r in ipairs(R.Candidates(player, kind)) do
            local upper
            if inside then upper = player.level < r.hi else upper = player.level <= r.hi end
            local fits = r.lo <= player.level and upper
            if fits then
                fallback = fallback or r
                if not R.Evaluate(r.id).finished then
                    -- Vorgänger zuerst: führt eine noch unfertige Route in diese hinein und passt dein
                    -- Level noch in ihren Bereich, spielst du erst die zu Ende. Sonst fehlen dir ihre
                    -- Level und Quests, und die Folge-Route schickt dich zu viel zu starken Gegnern.
                    for _, p in ipairs(ns.db.predecessorFirst and R.Candidates(player, kind) or {}) do
                        if p.id ~= r.id and p.lo <= player.level and player.level <= p.hi then
                            for _, nx in ipairs(p.nx or {}) do
                                if nx.id == r.id and ns.Cond.Eval(nx.c, player) and R.OpenQuests(p, player) >= PREDECESSOR_MIN then
                                    return p
                                end
                            end
                        end
                    end
                    return r
                end
            end
        end
    end
    return fallback
end

-- Lücke zwischen zwei Routen (Nachtelf Level 12 und 13: "6-11 Teldrassil", dann erst "14-16 Darkshore"): die
-- nächste Route darüber, wie beim Weiterschalten am Routenende. Sonst gäbe es gar keine Route.
-- Hast du die Route davor schon angefangen und lohnt sie noch, bleibt sie dran (Einstellung "Vorgänger zuerst").
local function RouteAbove(player, kind)
    local list = R.Candidates(player, kind)
    for _, r in ipairs(list) do
        if r.lo > player.level and not R.Evaluate(r.id).finished then
            for _, p in ipairs(ns.db.predecessorFirst and list or {}) do
                if p.hi < player.level and ns.cdb.pointer[p.id] then
                    for _, nx in ipairs(p.nx or {}) do
                        if nx.id == r.id and ns.Cond.Eval(nx.c, player) and R.OpenQuests(p, player) >= PREDECESSOR_MIN
                            and not R.Evaluate(p.id).finished then
                            return p
                        end
                    end
                end
            end
            return r
        end
    end
end

function R.FindRoute(player, kind)
    kind = kind or (ns.db and ns.db.routeKind) or "route"
    local plain = kind ~= "route"
    return RouteInRange(player, kind) or plain and RouteInRange(player, "route")
        or RouteAbove(player, kind) or plain and RouteAbove(player, "route") or nil
end

-------------------------------------------------------------------------------
-- Auswertung
-------------------------------------------------------------------------------
local function LabelIndex(route, label, player)
    route.labels = route.labels or {}
    local list = route.labels[label]
    if not list then
        list = {}
        for i, s in ipairs(route.s) do if s.lb == label then list[#list + 1] = i end end
        -- Label eines Schritts, den der Konverter entfernt hat (andere Inhaltsphase): Verweis der Route
        if #list == 0 and route.la and route.la[label] then list[1] = route.la[label] end
        route.labels[label] = list
    end
    -- doppelte Labels: das letzte gilt, sonst endet ein "erledigt mit" zu früh; wie in der Quelle zählen nur
    -- Schritte, die für diesen Charakter gelten (andere Klasse, Hardcore)
    for k = #list, 1, -1 do
        local s = route.s[list[k]]
        -- "#label X << Dwarf": das Label gilt nur für diese Charaktere
        local own = s.lbc and s.lb == label and s.lbc[label]
        if ns.Cond.Eval(s.c, player) and (not own or ns.Cond.Eval(own, player)) then return list[k] end
    end
    return list[#list]
end

-------------------------------------------------------------------------------
-- Nachholen: Quellen für Questziele aus allen Routen
-------------------------------------------------------------------------------
-- erster Wegpunkt des Schritts, der für den Charakter gilt ("<< Hunter" an der Zeile)
local function FirstGoto(step, player)
    for _, a in ipairs(step.a) do
        if a[1] == "goto" and ns.Cond.Eval(a.c, player) then return a end
    end
end

-- Route für diesen Charakter gedacht? Fraktion, Kopfbedingung ("<< Alliance Hunter"), Startgebiet (df)
local function RouteFits(r, player)
    local f = FactionLetter(player.faction)
    return (r.f == f or r.f == "B") and ns.Cond.Eval(r.c, player) and (not r.df or ns.Cond.Eval(r.df, player))
end

-- Nimmt diese Route Quest q für diesen Charakter irgendwo an? (Schritt und Handlung gelten)
function R.AcceptsQuest(route, q, player)
    if not route.accepts then
        local set = {}
        for si, s in ipairs(route.s) do
            for _, a in ipairs(s.a) do
                if a[1] == "accept" and a.q then
                    set[a.q] = set[a.q] or {}
                    table.insert(set[a.q], { si, a.c })
                end
            end
        end
        route.accepts = set
    end
    for _, e in ipairs(route.accepts[q] or {}) do
        if ns.Cond.Eval(route.s[e[1]].c, player) and ns.Cond.Eval(e[2], player) then return true end
    end
    return false
end

-- Zwischenspeicher der Nachhol-Quellen verwerfen (Routen geändert)
function R.QuestSourcesReset() sources = nil end

function R.QuestSources(q)
    if not sources then
        sources = {}
        for _, r in ipairs(ns.routes or {}) do
            for si, s in ipairs(r.s) do
                for _, a in ipairs(s.a) do
                    if (a[1] == "complete" or a[1] == "collect") and a.q then
                        local list = sources[a.q] or {}
                        sources[a.q] = list
                        -- je Bedingung ein Eintrag ("<< !Hunter" und "<< Hunter" im selben Schritt)
                        local last = list[#list]
                        if last == nil or last.route ~= r or last.si ~= si or last.c ~= a.c then
                            list[#list + 1] = { route = r, si = si, c = a.c }
                        end
                    end
                end
            end
        end
    end
    return sources[q] or {}
end

-- Bester offener Schritt aus irgendeiner Route, der die Ziele von Quest q erledigt.
-- Nur Quellen in derselben Zone wie der hängende Schritt: so holst du nach, was am Weg liegt,
-- statt quer über den Kontinent geschickt zu werden.
local function CatchUp(q, route, step, player)
    local here = FirstGoto(step, player)
    local zone = here and here.m
    local best, bestScore
    for _, src in ipairs(R.QuestSources(q)) do
        local s = src.route.s[src.si]
        local g = FirstGoto(s, player)
        -- nur Routen und Ziel-Handlungen für diesen Charakter (keine Horde-, Jäger- oder Krieger-Schritte)
        if g and zone and g.m == zone and RouteFits(src.route, player) and ns.Cond.Eval(src.c, player)
            and not S.ClassicMisfit(src.route, g) and P.Applies(s, player)
            and not P.StepDone(s, player, src.route.id, src.si) then
            local score = 0
            if src.route.k == route.k then score = score + 2 end
            if src.route.f == route.f then score = score + 1 end
            if not bestScore or score > bestScore then best, bestScore = src, score end
        end
    end
    return best
end

-- Ergebnis: { route, main = Index, lead = {Index...}, sticky = {...}, with = {...}, finished = bool,
--   catchup = { route, si, q } (Nachhol-Schritt vor dem Haupt-Schritt),
--   open = { Index... } (zurückgestellte Abgaben, die jetzt möglich sind), waiting = Anzahl zurückgestellt }
-- routeId: optional eine andere als die aktive Route pruefen (für die Routenwahl).
local OVERTAKE_LOOKAHEAD = 6
local OVERTAKE_RADIUS = 60 -- Yards

function R.Evaluate(routeId)
    local id = routeId or ns.cdb.route
    local route = id and R.Get(id)
    local view = { route = route, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 }
    if not route then return view end
    local player = S.Player()
    local manual = ns.cdb.manual[route.id] or {}
    local steps = route.s
    local doneAt = {}
    local active = route.id == ns.cdb.route
    -- Lineare Questreihe (Schlafsack): kein Schritt gilt als "Reihe nie begonnen" und keine Abgabe wird
    -- zurückgestellt. Sonst bleibt kein offener Schritt übrig und die Kette meldet sich mittendrin fertig
    -- ("Bonus route finished"), etwa wenn die Quest ein offenes Ziel hat oder das Abgabe-Flag nachhinkt.
    local chain = route.chain == true
    -- Erst wenn das Questlog geladen ist, darf die Auswertung Zustand schreiben (Zeiger, Zurückgestellt).
    local ready = ns.questsReady ~= false
    ns.cdb.open = ns.cdb.open or {}
    local open = ns.cdb.open[route.id] or {}

    -- Dungeon-Vorbereitung: offene Annahmen gelten nie als übersprungen oder hinter dem Zeiger
    local prepOpen = route.k == "dungeonquests" and R.PrepOpenSteps(route, player) or {}
    -- Von Hand übersprungene Annahmen holt die Vorbereitung erst zurück, wenn sonst nichts mehr offen ist:
    -- "Überspringen" wirkt sofort, gesammelt wird die Quest trotzdem noch.
    local unskipped = false
    for si in pairs(prepOpen) do if not manual[si] then unskipped = true end end
    if unskipped then
        for si in pairs(prepOpen) do if manual[si] then prepOpen[si] = nil end end
    end
    -- "Zurück": dieser Schritt bleibt Haupt-Schritt, auch wenn er schon erledigt ist, bis du weiterklickst
    local forced = active and ns.cdb.back and ns.cdb.back[route.id]

    local function IsDone(si)
        if doneAt[si] == nil then
            local s = steps[si]
            if (manual[si] and not prepOpen[si]) or not P.Applies(s, player) then
                doneAt[si] = true
            else
                local done = P.StepDone(s, player, route.id, si)
                doneAt[si] = done and true or false
            end
        end
        return doneAt[si]
    end

    local function Blocking(s)
        for _, entry in ipairs(P.Actions(s, player)) do
            if P.BLOCKING[entry.a[1]] then return true end
        end
        return false
    end

    -- Ist irgendein spaeterer Haupt-Schritt schon erledigt? Dann gilt ein optionaler Schritt als verpasst.
    -- Beleg, dass du einen späteren Schritt wirklich gemacht hast: eine seiner Quests ist angenommen oder
    -- abgegeben. "Erledigt", nur weil die Quest nie im Log war (Ziel einer nicht angenommenen Quest), zählt nicht.
    local function QuestEvidence(s)
        for _, entry in ipairs(P.Actions(s, player)) do
            local a = entry.a
            local tag = a[1]
            if a.q and (tag == "accept" or tag == "turnin" or tag == "complete" or tag == "collect") then
                if S.TurnedIn(a.q) then return true end
                if tag ~= "turnin" and S.OnQuest(a.q) and P.Done(a) then return true end
            end
        end
        return false
    end

    local function PassedOptional(si)
        for j = si + 1, math.min(#steps, si + OPTIONAL_LOOKAHEAD) do
            local s = steps[j]
            if not P.Optional(s, player) and P.Applies(s, player) and Blocking(s) and IsDone(j) and not manual[j]
                and QuestEvidence(s) then
                return true
            end
        end
        return false
    end

    -- Reise-Schritt überholt? Du stehst schon an einem späteren Wegpunkt: dann bist du angekommen,
    -- egal ob per Ruhestein, Flug, Boot oder zu Fuß. Nur der Ort zählt, nicht der Questzustand
    -- (eine früher angenommene Quest sagt nichts darüber, wo du gerade bist).
    local function Overtaken(si)
        for j = si + 1, math.min(#steps, si + OVERTAKE_LOOKAHEAD) do
            local s = steps[j]
            if P.Applies(s, player) then
                for _, entry in ipairs(P.Actions(s, player)) do
                    local a = entry.a
                    if a[1] == "goto" then
                        local d = S.Distance(a)
                        if d and d <= math.max(a.r or 0, OVERTAKE_RADIUS) then return true end
                    end
                end
            end
        end
        return false
    end

    -- Dungeon-Vorbereitung: führt eine Reise ins Leere? Die Schritte nach ihr bis zur nächsten Reise
    -- enthalten keine offene Quest-Arbeit mehr (alles schon angenommen, erledigt oder abgegeben). Dann
    -- entfällt sie, sonst fliegst du für eine Quest, die du längst hast, quer über den Kontinent.
    local QUEST_WORK = { accept = true, turnin = true, complete = true, collect = true }
    local function TravelLeadsNowhere(si)
        if route.k ~= "dungeonquests" then return false end
        -- Ein Ruhestein vor einer Flugstrecke bringt dich erst zum Flugmeister: den ersetzt der Flug nicht
        local ownHs = false
        for _, entry in ipairs(P.Pending(steps[si], player, route.id, si)) do
            if entry.a[1] == "hs" then ownHs = true end
        end
        for j = si + 1, #steps do
            local s = steps[j]
            if P.Applies(s, player) and not IsDone(j) then
                local pending = P.Pending(s, player, route.id, j)
                if P.OnlyTravel(pending) then
                    -- Eine spätere Flugstrecke (von jedem Flugmeister) oder ein Ruhestein macht diese Reise
                    -- überflüssig. Laufwege und Flugpunkte bauen auf dem Ort davor auf: weitersuchen.
                    for _, entry in ipairs(pending) do
                        local tag = entry.a[1]
                        if tag == "hs" or (tag == "fly" and not ownHs) then return true end
                    end
                else
                    for _, entry in ipairs(pending) do
                        if QUEST_WORK[entry.a[1]] then return false end
                    end
                end
            end
        end
        return true
    end

    -- Reise-Konzept (docs/KONZEPT-REISE.md 3.1): Ziel statt Anweisung. Wegpunkt des nächsten Arbeitsschritts
    -- (offene Handlung, die nicht nur Reise ist) innerhalb der nächsten Schritte, sonst nil.
    local function NextWorkGoal(si)
        for j = si + 1, math.min(#steps, si + WORK_LOOKAHEAD) do
            local s = steps[j]
            if P.Applies(s, player) and not IsDone(j) and not manual[j] and not open[j] then
                local pending = P.Pending(s, player, route.id, j)
                if #pending > 0 and not P.OnlyTravel(pending) then
                    for _, entry in ipairs(P.Actions(s, player)) do
                        if entry.a[1] == "goto" then return entry.a end
                    end
                    return nil
                end
            end
        end
        return nil
    end

    -- Reine Reise der Quelle (Flug, Zone, Unterzone, Ruhestein): kein Pflichtschritt, wenn der Reiseplaner zum
    -- nächsten Arbeitsschritt führt. Er rechnet mit deinem echten Stand (bekannte Flugpunkte, Ruhestein, Fähren)
    -- statt mit dem Weg, den die Quelle voraussetzt. Ohne Wegpunkt dort oder ohne Fährweg bleibt der Schritt.
    local planMemo = {} -- Pläne dieser Auswertung je Ziel (mehrere Reise-Schritte vor demselben Ziel)
    local function PlannerCovers(pending, si)
        for _, entry in ipairs(pending) do
            if not PLANNER_TRAVEL[entry.a[1]] then return false end
        end
        local function Knows(text)
            text = type(text) == "string" and text:lower() or ""
            for _, word in ipairs(TRAVEL_KNOWLEDGE) do
                if text:find(word, 1, true) then return true end
            end
            return false
        end
        -- Reisewissen steht im englischen Text; im übersetzten Client liegt er in hEn/tEn (Live.ApplyRouteText)
        for _, h in ipairs(P.Hints(steps[si], player, true)) do
            if Knows(h) then return false end
        end
        local goal = NextWorkGoal(si)
        if not goal then return false end
        local gx, _, gci = S.WorldPoint(goal)
        local px, _, pci = S.PlayerWorld()
        if not (gx and px and gci and pci) then return false end
        if Region(true) ~= Region(false, goal.m) then return false end
        -- Ziel auf demselben Kontinent: auch der Text der Reise-Handlung kann Wissen tragen ("Take the elevator
        -- down"). Auf einem anderen Kontinent nennt er meist nur die Fähre, und die kennt der Planer.
        if gci == pci then
            for _, entry in ipairs(P.Actions(steps[si], player)) do
                if Knows(entry.a.tEn or entry.a.t) then return false end
            end
        end
        if gci ~= pci then
            if planMemo[goal] == nil then planMemo[goal] = ns.Travel and ns.Travel.Plan(goal) or false end
            local plan = planMemo[goal]
            if not (plan and plan[1] and plan[1].kind ~= "info") then return false end
        end
        return true
    end

    -- Flugpunkt lernen (offen, unbekannt): nur, wenn der Umweg dorthin höchstens FP_DETOUR Sekunden kostet
    -- (Entscheidung 2026-11-23); sonst entfällt der Schritt und der Weg führt direkt zur Arbeit.
    local function FpDetourTooBig(pending, si)
        for _, entry in ipairs(pending) do
            if entry.a[1] ~= "fp" then return false end
        end
        local fm
        for _, entry in ipairs(P.Actions(steps[si], player)) do
            if entry.a[1] == "goto" then fm = entry.a end
        end
        local goal = NextWorkGoal(si)
        if not (fm and goal) then return false end
        local fx, fy, fci = S.WorldPoint(fm)
        local gx, gy, gci = S.WorldPoint(goal)
        local px, py, pci = S.PlayerWorld()
        if not (fx and gx and px) or fci ~= pci or gci ~= pci then return false end
        -- Laufzeit wie im Reiseplaner (deine Geschwindigkeit, beritten schneller)
        local walk = ns.Travel and ns.Travel.WalkTime
        if not walk then return false end
        -- mit Karten: Fußwege zwischen Zonen über die Zonenübergänge (Travel.WalkDistance)
        local pm = ns.Travel.PlayerMap and ns.Travel.PlayerMap()
        return walk(pci, px, py, fx, fy, pm, fm.m) + walk(pci, fx, fy, gx, gy, fm.m, goal.m)
            - walk(pci, px, py, gx, gy, pm, goal.m) > FP_DETOUR
    end

    -- Zurückgestellte Abgaben: erledigt -> vergessen; jetzt abgebbar -> anzeigen; sonst weiter warten.
    for si, q in pairs(open) do
        local s = steps[si]
        -- abgebrochen (weder im Log noch abgegeben): die Abgabe gibt es nicht mehr, auch nicht eine
        -- Folge-Annahme im selben Schritt
        local abandoned = type(q) == "number" and not S.OnQuest(q) and not S.TurnedIn(q)
        -- gilt der Schritt nur gerade nicht (Überspring-Bedingung wie zoneskip) und die Quest ist noch im Log:
        -- weiter merken statt vergessen (Audit H6); sonst ginge die Abgabe verloren
        local paused = s and type(q) == "number" and S.OnQuest(q) and not P.Applies(s, player)
        if paused then
            view.waiting = view.waiting + 1
        elseif not s or IsDone(si) or abandoned then
            if ready and active then open[si] = nil end
        else
            local pending = P.Pending(s, player, route.id, si)
            local waiting, unknown = P.WaitsOnQuest(pending)
            if unknown then
                view.waiting = view.waiting + 1 -- Questziele laden noch: nichts parken oder als abgebbar zeigen
            elseif waiting then
                view.waiting = view.waiting + 1
            else
                view.open[#view.open + 1] = si
            end
        end
    end
    table.sort(view.open)

    -- Aus früheren Routen mitgenommene Abgaben: fertig -> anzeigen, sonst warten; abgegeben, verschwunden
    -- oder von dieser Route selbst abgedeckt -> aus der Liste
    view.carried = {}
    if active and ns.cdb.carry then
        local keep = {}
        for _, c in ipairs(ns.cdb.carry) do
            local r = R.Get(c.r)
            local s = r and r.s[c.si]
            -- Die aktive Route gibt dieselbe Quest selbst noch ab (Abgabe ab ihrem Zeiger): nur ausblenden, nicht
            -- löschen; liegt ihre Abgabe schon dahinter, zeigt die Mitnahme sie weiter
            local own = c.q and R.HasTurnin(route, c.q, player)
            local covered = own and own >= (ns.cdb.pointer[route.id] or 1)
            -- oder die Route hat dieselbe Abgabe selbst zurückgestellt: nicht doppelt zeigen
            if own and not covered then
                for _, q in pairs(open) do if q == c.q then covered = true end end
            end
            -- gilt der Schritt nur gerade nicht, die Quest ist aber im Log: weiter mitnehmen (Audit H6)
            local applies = s and P.Applies(s, player)
            local paused = s and not applies and c.q and S.OnQuest(c.q)
            local drop = not s
                or (c.q and not S.OnQuest(c.q) and not S.TurnedIn(c.q))
                or (not applies and not paused) or (applies and P.StepDone(s, player, r.id, c.si))
            if drop then
                if not ready then keep[#keep + 1] = c end
            elseif paused then
                keep[#keep + 1] = c
                view.waiting = view.waiting + 1
            elseif covered then
                keep[#keep + 1] = c
            else
                keep[#keep + 1] = c
                local waiting, unknown = P.WaitsOnQuest(P.Pending(s, player, r.id, c.si))
                if unknown then
                    view.waiting = view.waiting + 1
                elseif waiting then
                    view.waiting = view.waiting + 1
                else
                    view.carried[#view.carried + 1] = { route = r, si = c.si }
                end
            end
        end
        ns.cdb.carry = keep
    end

    -- Fortschrittszeiger: Schritte vor dem Zeiger gelten als erledigt, auch wenn sich der Spielzustand
    -- zurueckdreht (Quest abgebrochen, Items verbraucht). Er läuft nur vorwaerts, ausser per "Zurück".
    local start = active and ns.cdb.pointer[route.id] or 1
    for si in pairs(prepOpen) do if si < start then start = si end end
    if forced and forced < start then start = forced end
    -- Begleiter vor dem Zeiger (Vorlauf, Dauer-, "erledigt mit"-Schritte der letzten Auswertung): weiter
    -- zeigen, solange sie offen sind. Der Zeiger selbst bleibt beim Haupt-Schritt und schützt ihn.
    local comp = active and ns.cdb.comp and ns.cdb.comp[route.id]
    if comp then
        table.sort(comp)
        for _, si in ipairs(comp) do
            local s = steps[si]
            if s and si < start and not manual[si] and not open[si] and P.Applies(s, player) then
                if Blocking(s) then
                    if not IsDone(si) and #P.Pending(s, player, route.id, si) > 0 then
                        if P.Cw(s, player) then view.with[#view.with + 1] = si
                        elseif s.st then view.sticky[#view.sticky + 1] = si end
                    end
                else
                    local reached = false
                    for _, entry in ipairs(P.Actions(s, player)) do
                        if entry.a[1] == "goto" and P.Done(entry.a) then reached = true end
                    end
                    if not reached then view.lead[#view.lead + 1] = si end
                end
            end
        end
    end
    for si = start, #steps do
        local s = steps[si]
        if si == forced and steps[si] then
            view.main = si
            break
        elseif (manual[si] and not prepOpen[si]) or open[si] then
            -- übersprungen oder zurückgestellt: ein Vorlauf davor führte zu diesem Schritt, nicht weiter
            if Blocking(s) then view.lead = {} end
        elseif P.Applies(s, player) then
            if Blocking(s) then
                local pending = (not IsDone(si)) and P.Pending(s, player, route.id, si) or nil
                local waitsOn, unknown
                if pending then waitsOn, unknown = P.WaitsOnQuest(pending) end
                if not pending then
                    view.lead = {}
                elseif unknown then
                    -- Unbekannte Zieltexte dürfen weder übersprungen noch zurückgestellt werden.
                    view.main = si
                    break
                elseif P.Cw(s, player) then
                    view.with[#view.with + 1] = si
                elseif s.st then
                    view.sticky[#view.sticky + 1] = si
                elseif P.Optional(s, player) and PassedOptional(si) then
                    -- verpasst, weiter
                    view.lead = {}
                elseif P.OnlyTravel(pending) and (Overtaken(si) or TravelLeadsNowhere(si)
                    or PlannerCovers(pending, si) or FpDetourTooBig(pending, si)) then
                    -- schon am Ziel der Reise, Reise ohne Quest dahinter, der Reiseplaner führt zur Arbeit oder der
                    -- Flugpunkt liegt zu weit ab: weiter
                    view.lead = {}
                elseif ready and not chain and P.ChainNotStarted(s, player, pending) then
                    -- Folgequest einer Reihe, die du nie angefangen hast: gibt es nicht, weiter
                    view.lead = {}
                elseif waitsOn then
                    -- Abgabe, deren Quest noch nicht fertig ist: Ziel in dieser Zone nachholen,
                    -- sonst zurückstellen und mit der Route weitermachen.
                    local src = CatchUp(waitsOn, route, s, player)
                    if src then
                        view.catchup = { route = src.route, si = src.si, q = waitsOn }
                        view.main = si
                        break
                    elseif active and ready and not chain then
                        open[si] = waitsOn
                        ns.cdb.open[route.id] = open
                        view.waiting = view.waiting + 1
                        view.lead = {}
                    else
                        view.main = si
                        break
                    end
                else
                    view.main = si
                    break
                end
            else
                -- Vorlauf: Weg oder Hinweis. Erreichte Wegpunkte fallen heraus.
                local reached = false
                for _, entry in ipairs(P.Actions(s, player)) do
                    if entry.a[1] == "goto" and P.Done(entry.a) then reached = true end
                end
                if not reached then view.lead[#view.lead + 1] = si end
            end
        end
    end

    -- "erledigt mit"-Schritte nur, solange ihr Ziel noch nicht vorbei ist
    if view.main then
        local keep = {}
        for _, si in ipairs(view.with) do
            local cw = P.Cw(steps[si], player)
            local target = cw == "next" and si + 1 or LabelIndex(route, cw, player)
            -- kein geltendes Ziel: der nächste geltende Schritt danach zählt
            while target and steps[target] and not ns.Cond.Eval(steps[target].c, player) do target = target + 1 end
            if not target or target >= view.main then keep[#keep + 1] = si end
        end
        view.with = keep
    end
    -- Fertig erst, wenn auch nichts mehr zurückgestellt ist: sonst wechselt die Route und die
    -- geparkten Abgaben tauchen nie wieder auf.
    view.finished = view.main == nil and #view.sticky == 0 and #view.open == 0
    -- Dungeon-Vorbereitung endet, sobald alle Quests für den Dungeon im Questlog sind (Dungeon und Abgabe
    -- gehören nicht mehr dazu)
    if route.k == "dungeonquests" and ready and R.PrepDone(route, player) then view.finished = true end
    -- "Zurück" gilt nur, solange der erzwungene Schritt auch Haupt-Schritt ist (eine frühere Vorbereitung oder
    -- ein Nachholen hat Vorrang): sonst hinge er später unerklärlich als erledigter Schritt in der Route
    if forced and active and ready and view.main ~= forced and ns.cdb.back then ns.cdb.back[route.id] = nil end
    -- Zeiger auf den Haupt-Schritt (Schutz gegen Rückfall); Begleiter davor merken, sonst wären sie ab der
    -- nächsten Auswertung verschwunden
    if active and ready and view.main then
        ns.cdb.pointer[route.id] = view.main
        local keep = {}
        for _, list in ipairs({ view.lead, view.sticky, view.with }) do
            for _, si in ipairs(list) do if si < view.main then keep[#keep + 1] = si end end
        end
        ns.cdb.comp = ns.cdb.comp or {}
        ns.cdb.comp[route.id] = #keep > 0 and keep or nil
    end
    return view
end

-------------------------------------------------------------------------------
-- Steuerung
-------------------------------------------------------------------------------
-- Gespeicherte Schrittnummern gehören zu einer Fassung der Route (Fingerabdruck v aus tools/convert.lua).
-- Ändert ein Datenupdate die Schrittfolge, zeigten Zeiger, Skips, Marken und geparkte Abgaben sonst auf
-- falsche Schritte. Dann wird der Stand dieser Route verworfen; erledigte Quests erkennt die Auswertung
-- weiter am Questlog. Erster Lauf ohne gemerkte Fassung: nur merken, nichts verwerfen.
local STEP_TABLES = { "pointer", "manual", "marks", "open", "back", "comp" }
function R.CheckVersions()
    local cdb = ns.cdb
    if not cdb then return 0 end
    cdb.ver = cdb.ver or {}
    local reset, changed = 0, {}
    for _, r in ipairs(ns.routes or {}) do
        if r.v then
            local old = cdb.ver[r.id]
            if old and old ~= r.v then
                changed[r.id] = true
                reset = reset + 1
                for _, name in ipairs(STEP_TABLES) do
                    if cdb[name] then cdb[name][r.id] = nil end
                end
                R.ResetPassed(r.id)
            end
            cdb.ver[r.id] = r.v
        end
    end
    if cdb.carry and next(changed) then
        local keep = {}
        for _, c in ipairs(cdb.carry) do
            if not changed[c.r] then keep[#keep + 1] = c end
        end
        cdb.carry = keep
    end
    return reset
end

-- Gemerkte Route, die es nicht mehr gibt: Die Classic-Doppel (IDs mit "~2") sind seit 2026-11-29 aus den
-- Daten entfernt. Steht ein Charakter auf einer, geht es mit der Forever-Fassung gleichen Namens weiter
-- (ohne deren Schrittstand zu ändern); fehlt auch die, wählt die Auswertung eine passende Route.
-- Liefert die Anzahl umgestellter Verweise.
function R.MigrateRouteIds()
    local cdb = ns.cdb
    if not cdb then return 0 end
    local moved = 0
    for _, key in ipairs({ "route", "returnRoute" }) do
        local id = cdb[key]
        if type(id) == "string" and not R.Get(id) then
            local base = id:match("^(.-)~%d+$")
            if base and R.Get(base) then
                cdb[key] = base
                moved = moved + 1
            end
        end
    end
    if cdb.returnRoute and cdb.returnRoute == cdb.route then cdb.returnRoute = nil end
    return moved
end

-- Zurückgestellte Abgaben einer Route in die Mitnahme-Liste verschieben (Routenwechsel): sie erscheinen
-- in jeder folgenden Route, sobald die Quest fertig ist, bis sie abgegeben oder verschwunden sind.
function R.CarryOpen(fromId)
    local open = ns.cdb.open and ns.cdb.open[fromId]
    if not open then return end
    ns.cdb.carry = ns.cdb.carry or {}
    for si, q in pairs(open) do
        local known = false
        for _, c in ipairs(ns.cdb.carry) do
            if c.r == fromId and c.si == si then known = true end
        end
        if not known then ns.cdb.carry[#ns.cdb.carry + 1] = { r = fromId, si = si, q = q } end
    end
    ns.cdb.open[fromId] = nil
end

-- Enthält die Route eine Abgabe dieser Quest? Liefert den letzten Schritt mit dieser Abgabe oder nil.
function R.HasTurnin(route, q, player)
    player = player or S.Player()
    if not route.turnins then
        local set = {}
        for si, s in ipairs(route.s) do
            for _, a in ipairs(s.a) do
                if a[1] == "turnin" and a.q then
                    set[a.q] = set[a.q] or {}
                    table.insert(set[a.q], { si, a.c })
                end
            end
        end
        route.turnins = set
    end
    -- letzte Abgabe, deren Schritt und Handlung für diesen Charakter gelten
    local list = route.turnins[q]
    for k = #(list or {}), 1, -1 do
        local si, c = list[k][1], list[k][2]
        if ns.Cond.Eval(route.s[si].c, player) and ns.Cond.Eval(c, player) then return si end
    end
    return nil
end

-- entry: nur bei der ersten Routenwahl einer Figur oder einer Handwahl (Liste, "Automatisch"), nie beim Weiterschalten
-- (Folge-Routen wiederholen Quests der Vorgänger-Route, ein Sprung übersprang sonst offene Schritte)
function R.Load(id, entry)
    local route = R.Get(id)
    if not route then return false end
    local old = ns.cdb.route
    if old and old ~= id then R.CarryOpen(old) end
    -- zurück in eine Route, aus der Abgaben mitgenommen wurden: sie gehören wieder ihr (ihr Zeiger steht
    -- schon dahinter, sonst gingen sie verloren)
    if ns.cdb.carry then
        local keep = {}
        for _, c in ipairs(ns.cdb.carry) do
            if c.r == id then
                ns.cdb.open[id] = ns.cdb.open[id] or {}
                ns.cdb.open[id][c.si] = c.q or true
            else
                keep[#keep + 1] = c
            end
        end
        ns.cdb.carry = keep
    end
    ns.cdb.route = id
    -- eine eigentliche Route von Hand gewählt: ein gemerkter Rückweg aus einer Zusatz-Route ist hinfällig
    if not R.BONUS[route.k] then ns.cdb.returnRoute = nil end
    -- erstes Laden dieser Route: Einstieg hinter dem Fortschritt, den Questlog und Abgaben belegen
    if entry and ns.cdb.pointer[id] == nil and not R.BONUS[route.k] and ns.questsReady then
        local at = R.EntryPoint(route, S.Player())
        if at then ns.cdb.pointer[id] = at end
    end
    return true
end

-- Einstieg mitten drin (Umsteiger, Figur schon unterwegs): H ist der letzte geltende Schritt, der eine
-- abgegebene Quest annimmt oder abgibt oder eine Quest annimmt, die im Log steht. Gibt es keinen, beginnt
-- die Route vorn (nil). Sonst beginnt sie beim ersten Schritt bis H, der eine Quest aus dem Log annimmt oder
-- noch offene Arbeit an ihr hat (Ziel oder Abgabe), spätestens bei H + 1: so bleibt alles zur Quest im Log
-- erreichbar, auch ihre Annahme, falls du sie abbrichst. Davor liegende
-- Lehrer-, Ruhestein-, Flug- und nie angenommene Quest-Schritte entfallen: wer schon hier ist, hat sie
-- erledigt oder bewusst ausgelassen.
function R.EntryPoint(route, player)
    local steps = route.s or {}
    local last
    for si = 1, #steps do
        local s = steps[si]
        if P.Applies(s, player) then
            for _, entry in ipairs(P.Actions(s, player)) do
                local a = entry.a
                if a.q and ((a[1] == "accept" or a[1] == "turnin") and S.TurnedIn(a.q)
                    or a[1] == "accept" and S.OnQuest(a.q)) then
                    last = si
                end
            end
        end
    end
    if not last or last >= #steps then return nil end
    for si = 1, last do
        local s = steps[si]
        if P.Applies(s, player) then
            for _, entry in ipairs(P.Actions(s, player)) do
                local a = entry.a
                if a.q and S.OnQuest(a.q) and (a[1] == "accept" or a[1] == "turnin" or a[1] == "complete"
                    or a[1] == "collect") then
                    return si > 1 and si or nil
                end
            end
        end
    end
    return last + 1
end

-- Route frisch starten: Zeiger, übersprungene und zurückgestellte Schritte vergessen, dann laden. Für
-- Zusatz-Routen (Schlafsack-Questreihe): sonst beginnt ein neuer Start beim alten Zeiger, die Schritte
-- dort gelten als "Kette nie begonnen", und die Route meldet sich sofort als fertig. Wo die Kette
-- wirklich steht, ergibt sich ohne Zeiger aus dem Questlog.
function R.Restart(id)
    if not R.Get(id) then return false end
    ns.cdb.pointer[id] = nil
    if ns.cdb.manual then ns.cdb.manual[id] = nil end
    if ns.cdb.back then ns.cdb.back[id] = nil end
    if ns.cdb.open then ns.cdb.open[id] = nil end
    -- Ereignis-Marken (Flug, Ruhestein, Flugpunkt) gehören zum alten Durchlauf: sonst gilt ein Flug sofort als
    -- erledigt und die Reise fehlt
    if ns.cdb.marks then ns.cdb.marks[id] = nil end
    if ns.cdb.comp then ns.cdb.comp[id] = nil end
    R.ResetPassed(id)
    return R.Load(id)
end

-------------------------------------------------------------------------------
-- Zusatz-Routen: Schlafsack-Questreihe (extra) und Dungeon-Vorbereitung (dungeonquests). Sie laufen
-- neben der eigentlichen Route; ist eine fertig, geht es mit der gemerkten Route weiter (Live.lua).
-------------------------------------------------------------------------------
R.BONUS = { extra = true, dungeonquests = true }

function R.IsBonus(route)
    return route ~= nil and R.BONUS[route.k] == true
end

-- Zusatz-Route frisch starten. Läuft schon eine Zusatz-Route, bleibt die gemerkte eigentliche Route
-- erhalten (Schlafsack, dann Dungeon: danach geht es mit der Leveling-Route weiter, nicht mit dem Schlafsack).
function R.StartBonus(id)
    if not R.Get(id) then return false end
    local current = ns.cdb.route and R.Get(ns.cdb.route)
    if current and current.id ~= id and not R.IsBonus(current) then ns.cdb.returnRoute = current.id end
    if ns.cdb.route ~= id then return R.Restart(id) end
    return true
end

-- Zusatz-Route verlassen: zurück zur gemerkten Route. Liefert deren ID oder nil.
function R.EndBonus()
    local back = ns.cdb.returnRoute
    if not (back and R.Get(back)) then return nil end
    ns.cdb.returnRoute = nil
    R.Load(back)
    return back
end

-- Anzeigename: "03. The Deadmines" -> "The Deadmines" (die Nummer sortiert nur die Quelle)
function R.DisplayName(route)
    if not route then return nil end
    if route.k == "dungeonquests" then return (route.n:gsub("^%d+%a?%.?%s+", "")) end
    return route.n
end

-- Dungeons mit Quest-Vorbereitung für diesen Charakter: Forever-eigene Liste, nur mit mindestens einer
-- Quest, in Reihenfolge der Quelle. Je Eintrag: route, name, range (grobe Stufe laut Quelle), total (Quests
-- der Vorbereitung), done (abgegeben), active (im Questlog), minLevel/maxLevel (Mindestlevel der Quests laut
-- Daten: ab wann die erste bzw. jede annehmbar ist, nil = unbekannt), openLevel (niedrigstes Mindestlevel der
-- noch nicht angenommenen Quests), locked (es gibt noch anzunehmende Quests, aber keine davon schon für dein
-- Level: gerade gibt es für diesen Dungeon nichts zu holen), grey (jede nicht abgegebene Quest ist für dein
-- Level grau: lohnt kaum noch).
-- Vorquests eines Schritts erfüllt (.isQuestTurnedIn)? Sonst bietet der Questgeber die Quest nicht an.
local function PrereqMet(s, player)
    for _, a in ipairs(s.a) do
        if a[1] == "isQuestTurnedIn" and ns.Cond.Eval(a.c, player) then
            local any = false
            for _, q in ipairs(a.ids or {}) do if S.TurnedIn(q) then any = true end end
            if not any then return false end
        end
    end
    return true
end

function R.DungeonList(player)
    player = player or S.Player()
    local f = FactionLetter(player.faction)
    local list = {}
    for _, r in ipairs(ns.routes or {}) do
        if r.k == "dungeonquests" and (r.f == f or r.f == "B") and R.Allowed(r, player) then
            local seen, total, done, active, open = {}, 0, 0, 0, 0
            local minLevel, maxLevel, openLevel, unknown = nil, nil, nil, false
            -- grau: jede noch nicht abgegebene Quest liegt so weit unter deinem Level, dass sie kaum Erfahrung bringt
            local range = S.QuestGreenRange()
            local greyAll, greyKnown = range ~= nil, false
            for _, s in ipairs(r.s) do
                if ns.Cond.Eval(s.c, player) and PrereqMet(s, player) then
                    for _, a in ipairs(s.a) do
                        if a[1] == "accept" and a.q and not seen[a.q] and ns.Cond.Eval(a.c, player) then
                            seen[a.q] = true
                            total = total + 1
                            local waiting = false
                            if S.TurnedIn(a.q) then done = done + 1
                            elseif S.OnQuest(a.q) then active = active + 1
                            else open, waiting = open + 1, true end
                            if greyAll and not S.TurnedIn(a.q) then
                                if a.ql and player.level - a.ql > range then greyKnown = true else greyAll = false end
                            end
                            if a.lv then
                                minLevel = math.min(minLevel or a.lv, a.lv)
                                maxLevel = math.max(maxLevel or a.lv, a.lv)
                                if waiting then openLevel = math.min(openLevel or a.lv, a.lv) end
                            else
                                unknown = true
                            end
                        end
                    end
                end
            end
            if total > 0 then
                -- ein Level unbekannt: kein "ab Level" behaupten, das vielleicht zu hoch ist
                if unknown then minLevel, maxLevel, openLevel = nil, nil, nil end
                list[#list + 1] = { route = r, name = R.DisplayName(r), range = r.sg, total = total, done = done,
                    active = active, minLevel = minLevel, maxLevel = maxLevel, openLevel = openLevel,
                    locked = open > 0 and openLevel ~= nil and player.level < openLevel,
                    grey = greyAll and greyKnown,
                    order = tonumber(r.n:match("^(%d+)")) or 999 }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return a.name < b.name
    end)
    return list
end

-- Quests, die im Dungeon erledigt werden: eine Quest mit Ziel (complete), deren Annahme in der Route vor
-- oder bei ihrem ersten Ziel steht. Je Quest die Schritte ihrer Annahme. Einmal je Route berechnet.
-- Gilt die Annahme dieser Dungeon-Quest im Schritt si für den Charakter? Schritt- und Handlungsbedingung.
local function PrepApplies(route, q, si, player)
    if not P.Applies(route.s[si], player) then return false end
    local c = route.prepCond and route.prepCond[q] and route.prepCond[q][si]
    return not c or ns.Cond.Eval(c, player)
end

local function PrepQuests(route)
    if route.prepQuests then return route.prepQuests end
    local accepts, firstComplete = {}, {}
    route.prepCond = {} -- [q][si] = Bedingung der Annahme selbst (z. B. nur Priester)
    for si, s in ipairs(route.s) do
        for _, a in ipairs(s.a) do
            if a.q and a[1] == "accept" then
                accepts[a.q] = accepts[a.q] or {}
                accepts[a.q][#accepts[a.q] + 1] = si
                route.prepCond[a.q] = route.prepCond[a.q] or {}
                route.prepCond[a.q][si] = a.c or false
            elseif a.q and a[1] == "complete" and not firstComplete[a.q] then
                firstComplete[a.q] = si
            end
        end
    end
    local list = {}
    for q, si in pairs(firstComplete) do
        local steps = accepts[q]
        if steps and steps[1] <= si then list[q] = steps end
    end
    route.prepQuests = list
    return list
end

-- Alle Quests für den Dungeon gesammelt? Jede ist im Log, schon abgegeben, beim Questgeber nicht im Angebot,
-- oder ihre Annahme wurde übersprungen bzw. gilt für diesen Charakter nicht.
function R.PrepDone(route, player)
    local any = false
    for q, steps in pairs(PrepQuests(route)) do
        any = true
        if not P.Done({ "accept", q = q }) then
            -- gilt die Annahme für diesen Charakter (Klasse, Rasse)? Übersprungen zählt nicht als gesammelt.
            for _, si in ipairs(steps) do
                if PrepApplies(route, q, si, player) then return false end
            end
        end
    end
    return any
end

-- Schritte mit noch offener Annahme einer Dungeon-Quest: set[si] = true. Die Vorbereitung führt dorthin
-- zurück, auch wenn der Schritt übersprungen wurde oder der Zeiger schon weiter ist.
function R.PrepOpenSteps(route, player)
    local set = {}
    for q, steps in pairs(PrepQuests(route)) do
        if not P.Done({ "accept", q = q }) then
            for _, si in ipairs(steps) do
                if PrepApplies(route, q, si, player) then set[si] = true end
            end
        end
    end
    return set
end

-- Quest-Namen einer Vorbereitung (für den Tooltip): { { q = id, text = "Annehmen: X" }, ... }
function R.DungeonQuests(route, player)
    player = player or S.Player()
    local list, seen = {}, {}
    for _, s in ipairs(route.s) do
        if ns.Cond.Eval(s.c, player) and PrereqMet(s, player) then
            for _, a in ipairs(s.a) do
                if a[1] == "accept" and a.q and not seen[a.q] and ns.Cond.Eval(a.c, player) then
                    seen[a.q] = true
                    list[#list + 1] = { q = a.q, a = a }
                end
            end
        end
    end
    return list
end

-- Folge-Route laden, wenn die aktuelle fertig ist. Liefert die neue ID oder nil.
function R.Advance(view)
    if not (view and view.finished and view.route) then return nil end
    local player = S.Player()
    for _, nx in ipairs(view.route.nx or {}) do
        if R.Get(nx.id) and ns.Cond.Eval(nx.c, player) and R.Allowed(R.Get(nx.id), player) then
            R.Load(nx.id)
            return nx.id
        end
    end
    local best = R.FindRoute(player)
    if best and best.id ~= view.route.id then
        R.Load(best.id)
        return best.id
    end
    return nil
end

-- Waehlt eine Route, falls keine aktiv ist oder die aktive nicht mehr zum Level passt.
function R.AutoSelect(force)
    local player = S.Player()
    local current = ns.cdb.route and R.Get(ns.cdb.route)
    -- von Hand ausgelöst (force) oder erste Route der Figur: Einstieg beim belegten Fortschritt
    local entry = force or ns.cdb.route == nil
    -- Route einer anderen Klasse oder Rasse (vor 2026-11-17 möglich): nicht behalten
    if current and not R.Allowed(current, player) then current, force = nil, true end
    if current and not force and current.hi and player.level <= current.hi + 1 then return current.id end
    -- eine gestartete Zusatz-Route (Schlafsack, Dungeon-Vorbereitung) ersetzt kein Levelaufstieg
    if current and not force and R.IsBonus(current) then return current.id end
    local best = R.FindRoute(player)
    if best then R.Load(best.id, entry) return best.id end
    return nil
end

-- Abgabe zurückstellen (">" während ein Nachhol-Schritt angezeigt wird, Audit 2026-11-23): die Route geht weiter,
-- die Abgabe erscheint wieder, sobald die Quest fertig ist. Vorher übersprang ">" die Abgabe ganz.
function R.Postpone(si, q)
    local id = ns.cdb.route
    if not (id and si and q) then return end
    ns.cdb.open = ns.cdb.open or {}
    ns.cdb.open[id] = ns.cdb.open[id] or {}
    ns.cdb.open[id][si] = q
end

function R.Skip(si)
    local id = ns.cdb.route
    if not id then return end
    ns.cdb.manual[id] = ns.cdb.manual[id] or {}
    ns.cdb.manual[id][si] = true
    -- nur das Überspringen des "Zurück"-Schritts selbst beendet "Zurück", nicht eine andere Zeile
    if ns.cdb.back and ns.cdb.back[id] == si then ns.cdb.back[id] = nil end
end

-- Einen Haupt-Schritt zurück: Zeiger auf den vorigen geltenden Schritt mit blockierenden Handlungen. Steps mit
-- "erledigt mit" (cw, etwa die Bank vor dem Flug) zählen mit: "Zurück" erzwingt sie als Haupt-Schritt, sonst
-- kämst du an ihren Inhalt nie wieder heran (Bericht 2026-12-06: Bank-Schritt nicht mehr lesbar). Gibt es in der Route keinen davor (erster
-- Schritt, den deine Figur macht), geht es zum letzten Schritt der Route, die in diese führt (Bericht
-- 2026-12-06: Knopf tat am Routenanfang nichts). Liefert den Schritt (und die Route, wenn sie wechselt).
-- Dazu Schritte, die nichts blockieren, aber eine Anweisung tragen, die du nachlesen willst
local BACK_ALSO = { bankdeposit = true, bankwithdraw = true, vendor = true, trainer = true }
local function StepBefore(route, from, player)
    for si = from - 1, 1, -1 do
        local s = route.s[si]
        if P.Applies(s, player) then
            for _, entry in ipairs(P.Actions(s, player)) do
                local tag = entry.a[1]
                if P.BLOCKING[tag] or BACK_ALSO[tag] then return si end
            end
        end
    end
    return nil
end

-- Route, deren Folge-Liste (nx) für deine Figur in diese führt; gleiche Art bevorzugt
local function RouteBefore(route, player)
    local found
    for _, r in ipairs(ns.routes or {}) do
        if r.id ~= route.id and R.Allowed(r, player) then
            for _, nx in ipairs(r.nx or {}) do
                if nx.id == route.id and ns.Cond.Eval(nx.c, player) then
                    if r.k == route.k then return r end
                    found = found or r
                end
            end
        end
    end
    return found
end

local function GoBack(route, si)
    ns.cdb.pointer[route.id] = si
    ns.cdb.back = ns.cdb.back or {}
    ns.cdb.back[route.id] = si
    local m = ns.cdb.manual[route.id]
    if m then m[si] = nil end
    local o = ns.cdb.open and ns.cdb.open[route.id]
    if o then o[si] = nil end
    return R.ResetPassed(route.id) -- zurück heißt: die Wegkette dieses Schritts wieder von vorn
end

-- Vorigen Schritt der (geladenen) Route suchen, der nach dem Zurücksetzen auch wirklich Haupt-Schritt wird. Reine
-- Reise-Schritte (Flug, Zone) überspringt die Auswertung zugunsten des nächsten Arbeitsschritts; Zurück auf so
-- einen Schritt hieße sonst: kein Haupt-Schritt, Route fertig, zurück in die Folge-Route (Bericht 2026-12-06,
-- 36-38 Stranglethorn Vale II Schritt 116 "Flug nach Stormwind"). Gescheiterte Versuche werden zurückgenommen.
local function TryBack(route, from, player)
    local si = StepBefore(route, from, player)
    while si do
        -- Die Auswertung schreibt auch Begleiter (comp) und offene Quests (open) neu: alles sichern, was sie anfasst
        local id = route.id
        local m, o = ns.cdb.manual[id], ns.cdb.open and ns.cdb.open[id]
        local openCopy = o and {}
        if o then for k, v in pairs(o) do openCopy[k] = v end end
        local saved = { ns.cdb.pointer[id], ns.cdb.back and ns.cdb.back[id], m and m[si], ns.cdb.comp and ns.cdb.comp[id] }
        local removed = GoBack(route, si) -- zurückgesetzte Wegpunkte dieser Route
        if R.Evaluate(id).main == si then return si end
        ns.cdb.pointer[id] = saved[1]
        ns.cdb.back[id] = saved[2]
        if m then m[si] = saved[3] end
        if ns.cdb.open then ns.cdb.open[id] = openCopy end
        if ns.cdb.comp then ns.cdb.comp[id] = saved[4] end
        R.RestorePassed(removed) -- gescheitert: die Wegpunkte wieder zurückschreiben
        si = StepBefore(route, si, player)
    end
    return nil
end

function R.Back(view)
    local route = view and view.route
    if not (route and view.main) then return nil end
    local player = S.Player()
    local si = TryBack(route, view.main, player)
    if si then return si end
    if R.IsBonus(route) then return nil end
    local prev = RouteBefore(route, player)
    if not prev then return nil end
    R.Load(prev.id)
    si = TryBack(prev, #prev.s + 1, player)
    if si then return si, prev.id end
    R.Load(route.id)
    return nil
end

-- Angezeigte Schritte in Reihenfolge: Vorlauf, Dauerläufer, "erledigt mit", Nachholen, Haupt-Schritt,
-- jetzt abgebbare zurückgestellte Quests. Jeder Eintrag: { route, si, kind }.
-- full = false lässt Dauerläufer und "erledigt mit" weg (für Pfeil und Ereignis-Marken).
function R.Shown(view, full)
    local list = {}
    local route = view.route
    if not route then return list end
    local function add(r, si, kind) list[#list + 1] = { route = r, si = si, kind = kind } end
    for _, si in ipairs(view.lead) do add(route, si, "lead") end
    if full ~= false then
        for _, si in ipairs(view.sticky) do add(route, si, "sticky") end
        for _, si in ipairs(view.with) do add(route, si, "with") end
    end
    if view.catchup then add(view.catchup.route, view.catchup.si, "catchup") end
    if view.main then add(route, view.main, "main") end
    for _, si in ipairs(view.open or {}) do add(route, si, "open") end
    for _, c in ipairs(view.carried or {}) do add(c.route, c.si, "open") end
    return list
end

-- Annahmen kommender Schritte, deren Questgeber in deiner Nähe steht (Bericht 2026-12-04): stehen mehrere NPCs
-- am selben Ort, sprichst du sie in beliebiger Reihenfolge an. Geprüft werden die nächsten AHEAD_STEPS geltenden
-- Schritte der Route hinter dem Haupt-Schritt; Ort eines Schritts ist sein erster Wegpunkt, ohne Wegpunkt der
-- des Schritts davor. Von Hand übersprungene Schritte und schon erledigte Annahmen bleiben draußen.
-- Ergebnis: Liste der accept-Handlungen (a, mit a.q und ggf. a.na).
local AHEAD_STEPS, AHEAD_RADIUS = 15, 100 -- Schritte, Yards
function R.NearbyAccepts(view, player)
    local list = {}
    local route = view and view.route
    if not (route and view.main) then return list end
    player = player or S.Player()
    local manual = (ns.cdb and ns.cdb.manual and ns.cdb.manual[route.id]) or {}
    local function Near(g)
        local d = g and S.Distance(g)
        return d ~= nil and d <= math.max(g.r or 0, AHEAD_RADIUS)
    end
    -- Ort des angezeigten Schritts; ohne eigenes goto der letzte Ort davor (wie bei den Folgeschritten)
    local here
    for si = view.main, 1, -1 do
        here = FirstGoto(route.s[si], player)
        if here then break end
    end
    local near = Near(here)
    local counted = 0
    for si = view.main + 1, #route.s do
        local s = route.s[si]
        if P.Applies(s, player) then
            counted = counted + 1
            if counted > AHEAD_STEPS then break end
            local g = FirstGoto(s, player)
            if g then near = Near(g) end
            if near and not manual[si] then
                for _, entry in ipairs(P.Actions(s, player)) do
                    local a = entry.a
                    if a[1] == "accept" and a.q
                        and not P.Done(a, { routeId = route.id, si = si, ai = entry.i }) then
                        list[#list + 1] = a
                    end
                end
            end
        end
    end
    return list
end

-- Erste offene Handlung einer Art in den angezeigten Schritten als Ereignis-Marke setzen.
function R.MarkFirst(view, tag)
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Actions(ref.route.s[ref.si], player)) do
            if entry.a[1] == tag and not P.Done(entry.a, { routeId = ref.route.id, si = ref.si, ai = entry.i }) then
                P.SetMark(ref.route.id, ref.si, entry.i)
                return true
            end
        end
    end
    return false
end

-- Eine Landung belegt nur den Flug zum gewählten Knoten. Ohne Ziel (z. B. /reload im Flug)
-- ist die Marke nur eindeutig, wenn genau eine sichtbare Flughandlung offen ist.
function R.MarkLanding(view, target)
    if not (view and view.route) then return 0 end
    -- leeres Ziel (Hook lieferte weder Knoten-ID noch Namen): wie "kein Ziel", aber einmal melden; ein fehlendes
    -- Ziel nach /reload im Flug ist normal und wird nicht gemeldet
    local emptyTarget = target ~= nil and not target.id and (type(target.name) ~= "string" or target.name == "")
    if emptyTarget then target = nil end
    local pending = {}
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Pending(ref.route.s[ref.si], player, ref.route.id, ref.si)) do
            if entry.a[1] == "fly" then
                pending[#pending + 1] = { ref = ref, entry = entry }
            end
        end
    end
    if target == nil then
        if emptyTarget and not ns.emptyFlightTargetSeen then
            ns.emptyFlightTargetSeen = true
            ns.emptyFlightTargetDiagnosis = true
        end
        ns.lastFlightLanding = { target = "unbekannt", matches = #pending == 1 and 1 or 0 }
        if #pending ~= 1 then return 0 end
        local item = pending[1]
        P.SetMark(item.ref.route.id, item.ref.si, item.entry.i)
        return 1
    end

    local flights = ns.Travel and ns.Travel.Flights and ns.Travel.Flights() or {}
    local node = target.id and flights[target.id]
    local targetName = node and node.n or target.name
    local function matches(a)
        return type(targetName) == "string" and type(a.to) == "string"
            and targetName:lower():find(a.to:lower(), 1, true) ~= nil
    end
    local marked = 0
    for _, item in ipairs(pending) do
        if matches(item.entry.a) then
            P.SetMark(item.ref.route.id, item.ref.si, item.entry.i)
            marked = marked + 1
        end
    end
    ns.lastFlightLanding = { target = targetName or (target.id and tostring(target.id)) or "unbekannt", matches = marked }
    return marked
end

-- Zu welchem NPC gehört ein Wegpunkt? Die Quelle schreibt ".target X" vor oder nach das ".goto" desselben
-- Ortes ("Shoni ... goto A ... accept ... goto B, target Wilder"). Regel: der letzte NPC seit dem vorigen
-- Wegpunkt; gibt es keinen, der erste NPC danach (bis zum nächsten Wegpunkt). actions aus P.Actions.
-- Annahmen, die der angesprochene NPC nicht im Angebot hat. Ein Schritt kann Quests mehrerer NPCs
-- enthalten: zuständig ist der NPC im selben Abschnitt (Handlungen zwischen zwei Wegpunkten). Abschnitte
-- mit einem anderen oder mehreren NPCs oder mit offener Abgabe (Folgequest kommt erst danach) lassen
-- keinen Schluss zu. actions: Einträge aus P.Actions; isOpen(entry): Handlung noch offen;
-- isNpc(name): Name passt zum NPC; offered[q]: im Angebot. Liefert eine Liste von Quest-IDs.
function R.NotOffered(actions, isOpen, isNpc, offered)
    local missing, seg = {}, { accepts = {} }
    local function flush()
        if seg.npc and not seg.other and not seg.turnin then
            for _, q in ipairs(seg.accepts) do
                if not offered[q] then missing[#missing + 1] = q end
            end
        end
        seg = { accepts = {} }
    end
    for _, entry in ipairs(actions) do
        local a = entry.a
        if a[1] == "goto" then
            flush()
        elseif a[1] == "target" and a.names and a.names[1] then
            local match = false
            for _, n in ipairs(a.names) do if isNpc(n) then match = true end end
            if match then seg.npc = true else seg.other = true end
        elseif a[1] == "accept" and a.q and isOpen(entry) then
            seg.accepts[#seg.accepts + 1] = a.q
        elseif a[1] == "turnin" and isOpen(entry) then
            seg.turnin = true
        end
    end
    flush()
    return missing
end

function R.GotoNpc(actions, gotoEntry)
    local before, at
    for i, entry in ipairs(actions) do
        local a = entry.a
        if entry == gotoEntry then
            at = i
            break
        elseif a[1] == "goto" then
            before = nil
        elseif a[1] == "target" and a.names and a.names[1] then
            before = a.names[1]
        end
    end
    if not at then return nil end
    if before then return before end
    for i = at + 1, #actions do
        local a = actions[i].a
        if a[1] == "goto" then return nil end
        if a[1] == "target" and a.names and a.names[1] then return a.names[1] end
    end
    return nil
end

-- Naechster Wegpunkt für den Pfeil: erster nicht erreichter goto in Vorlauf, Nachholen, Haupt-Schritt
-- und abgebbaren zurückgestellten Quests.
-- Ist die Arbeit an einem Wegpunkt schon getan? Zum Wegpunkt gehören die Handlungen seit dem vorigen
-- Wegpunkt ("annehmen bei Shoni, dann goto Shoni"); gibt es davor keine, die danach bis zum nächsten
-- ("goto, dann annehmen"). Reine Wege (nur Wegpunkte hintereinander) haben keine Arbeit und zählen nie
-- als getan. ctx: { routeId, si } für Ereignis-Marken. Zweiter Wert: hat der Wegpunkt überhaupt Arbeit?
function R.GotoWorkDone(actions, gotoEntry, ctx)
    local work, at = {}, nil
    for i, entry in ipairs(actions) do
        if entry == gotoEntry then
            at = i
            break
        elseif entry.a[1] == "goto" then
            work = {}
        elseif P.BLOCKING[entry.a[1]] then
            work[#work + 1] = entry
        end
    end
    if not at then return false end
    if #work == 0 then
        for i = at + 1, #actions do
            local entry = actions[i]
            if entry.a[1] == "goto" then break end
            if P.BLOCKING[entry.a[1]] then work[#work + 1] = entry end
        end
    end
    if #work == 0 then return false, false end
    for _, entry in ipairs(work) do
        if not P.Done(entry.a, { routeId = ctx.routeId, si = ctx.si, ai = entry.i }) then return false, true end
    end
    return true, true
end

-- Wegketten: der weiteste erreichte Wegpunkt je Schritt (nur für diese Sitzung). Ein reiner Zwischenpunkt
-- (ohne Arbeit, nicht der letzte des Schritts) bis dahin bleibt erreicht, auch wenn du seinen Radius
-- wieder verlässt; sonst schickt der Pfeil dich zum vorigen Punkt zurück (Grenze Ashenvale/Brachland).
local passed = {}
-- Entfernt die gemerkten Wegpunkte einer Route und liefert sie als { key = far } zurück.
-- routeId nil verwerft die ganze Tabelle und gibt sie als alte zurück. Ein gescheiterter
-- "Zurück"-Versuch bekommt die Einträge über R.RestorePassed wieder zurückgeschrieben.
function R.ResetPassed(routeId)
    if not routeId then
        local old = passed
        passed = {}
        return old
    end
    local prefix = routeId .. "#"
    local removed = {}
    for key in pairs(passed) do
        if key:sub(1, #prefix) == prefix then
            removed[key] = passed[key]
            passed[key] = nil
        end
    end
    return removed
end

-- Schreibt Einträge, die R.ResetPassed entfernt hat, zurück in die Wegketten.
function R.RestorePassed(entries)
    if not entries then return end
    for key, value in pairs(entries) do passed[key] = value end
end

function R.Waypoint(view)
    -- laufende Reise zu einer Zone (Zones.lua) geht vor dem Routen-Wegpunkt
    local zoneGoal = ns.Zones and ns.Zones.Goal()
    if zoneGoal then return zoneGoal end
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        local actions = P.Actions(ref.route.s[ref.si], player)
        local ctx = { routeId = ref.route.id, si = ref.si }
        local key = ref.route.id .. "#" .. ref.si
        -- Der Reihe nach vorrücken: nur der nächste Punkt nach dem bisher weitesten zählt als neu erreicht. Bei
        -- Rundwegen liegt der letzte Punkt am Start; ein Sprung auf ihn übersprang sonst den ganzen Rundweg.
        -- Einen ausgelassenen Punkt überspringen (Abkürzung) nur, wenn du keine schon passierte Stelle mehr
        -- berührst: am Start eines Rundwegs ist der gleiche Endpunkt erreicht, zählt aber noch nicht.
        local last
        local far = passed[key] or 0
        local gotos = {}
        for _, entry in ipairs(actions) do
            if entry.a[1] == "goto" then
                last = entry.i
                gotos[#gotos + 1] = entry
            end
        end
        local moved = true
        while moved do
            moved = false
            local atPassed, nextOpen, laterReached = false, nil, nil
            for _, entry in ipairs(gotos) do
                local done = P.Done(entry.a)
                if entry.i <= far then
                    if done then atPassed = true end
                elseif not nextOpen then
                    if done then
                        far, moved = entry.i, true
                        break
                    end
                    nextOpen = entry
                elseif done and not laterReached then
                    laterReached = entry
                end
            end
            if not moved and nextOpen and laterReached and not atPassed then
                far, moved = laterReached.i, true
            end
        end
        if far > 0 then passed[key] = far end
        for _, entry in ipairs(actions) do
            if entry.a[1] == "goto" and not P.Done(entry.a) then
                -- Wegpunkte, an denen nichts mehr zu tun ist, überspringen (Quest dort schon angenommen)
                local workDone, hasWork = R.GotoWorkDone(actions, entry, ctx)
                local behind = not hasWork and entry.i <= far and entry.i ~= last
                if not workDone and not behind then return entry.a, ref.si, ref end
            end
        end
    end
    return nil
end

-- Offene Ruhestein-Handlung ("Ruhestein benutzen") in den angezeigten Schritten? Pfeil und Panel zeigen dann den
-- Ruhestein als Knopf.
function R.OpenHearth(view)
    if not (view and view.route) then return false end
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Actions(ref.route.s[ref.si], player)) do
            if entry.a[1] == "hs" and not P.Done(entry.a, { routeId = ref.route.id, si = ref.si, ai = entry.i }) then
                return true
            end
        end
    end
    return false
end

-- Steht der Spieler am Ziel des Haupt-Schritts (alle Wegpunkte erreicht, Handlungen noch offen)?
-- Eine offene Reise in eine Zone ohne Koordinaten ("Reise nach Steinkrallengebirge") zählt wie ein offener
-- Wegpunkt: außerhalb der Zone ist niemand am Ziel.
function R.AtGoal(view)
    if not (view.route ~= nil and view.main ~= nil and R.Waypoint(view) == nil) then return false end
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Actions(ref.route.s[ref.si], player)) do
            local tag = entry.a[1]
            if (tag == "zone" or tag == "subzone") and not P.Done(entry.a) then return false end
        end
    end
    return true
end
