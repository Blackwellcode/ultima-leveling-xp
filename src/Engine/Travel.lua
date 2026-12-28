-- Reiseplaner: liegt das naechste Ziel auf einem anderen Kontinent, waehlt er die Faehre mit dem
-- kuerzesten Gesamtweg (du -> Hafen, Ankunft -> Ziel) und liefert Etappen für Panel und Pfeil.
-- Faehrdaten: UltimaTravelData aus tools/convert.lua (Schiffe, Zeppeline aus den Routen).
local _, ns = ...
local T = {}
ns.Travel = T
local S = ns.State
local L = ns.L

local DOCK_RADIUS = 15        -- Yards: Hafen erreicht
local DOCK_MEMORY = 150       -- Sekunden nach dem Verlassen des Stegs: Überfahrt bis zum Ladebildschirm
-- Faehren ohne Gegenrichtung in den Daten sind oft Fehleintraege ("Schiff nach X" mitten im Land).
-- Sie bleiben moeglich (z. B. Zeppeline der Horde), zaehlen aber deutlich teurer (NO_RETURN_TIME unten).
local KIND_NAME = { boat = "Boat", zeppelin = "Zeppelin", tram = "Tram" } -- Schlüssel für ns.L

local docks -- vorbereitete Faehren mit Weltpunkt und Kontinenten
local GUESS_SPREAD = 300 -- Yards: so nah liegen alle Häfen einer Zielzone, damit einer als Ankunft geschätzt wird

local docksFaction
local function Prepare()
    -- nur Fähren der eigenen Fraktion (Häfen in Städten der Gegenseite sind keine Option)
    local own = UnitFactionGroup("player") == "Alliance" and "A" or "H"
    if docks and docksFaction == own then return docks end
    docks, docksFaction = {}, own
    local travelData = UltimaTravelData or ns.travelData or {}
    if type(travelData) ~= "table" then travelData = {} end
    for _, t in ipairs(travelData) do
        local x, y, ci = S.WorldPoint(t)
        local destCi = S.ZoneContinent(t.dest)
        -- auch Verbindungen auf demselben Kontinent (Zeppelin Tirisfal -> Grom'gol, Tiefenbahn Stormwind ->
        -- Ironforge); der Planer nimmt sie dort nur mit deutlicher Ersparnis (SAME_CI_FERRY_SAVING)
        if x and ci and destCi and (t.f == nil or t.f == "B" or t.f == own) then
            docks[#docks + 1] = { t = t, x = x, y = y, ci = ci, destCi = destCi }
        end
    end
    -- Ankunftshafen: Faehre in der Zielzone, die zurück in die Abfahrtszone faehrt. Derselbe Hafen steht oft
    -- mehrfach in den Daten (Weltkoordinaten und Zonen-Prozent): Weltkoordinaten haben Vorrang, sie sind genauer.
    local function Better(cand, cur) return not cur or (cand.t.w and not cur.t.w) end
    for _, d in ipairs(docks) do
        for _, back in ipairs(docks) do
            if back.t.m == d.t.dest and back.t.dest == d.t.m and back.t.kind == d.t.kind and Better(back, d.arrival) then
                d.arrival = back
            end
        end
        -- ohne Rückfahrt in den Daten: ein Hafen derselben Art in der Zielzone ist derselbe Steg oder Turm
        -- (Grom'gol: der Zeppelin nach Durotar fehlt, der nach Tirisfal fährt am selben Turm ab). Nur wenn alle
        -- solchen Häfen der Zielzone nah beieinander liegen (ein Hafenort), und als Schätzung mit Aufschlag
        -- (arrivalGuess), damit Fehleinträge ohne Rückfahrt teurer bleiben.
        if not d.arrival then
            local same = {}
            for _, other in ipairs(docks) do
                if other.t.m == d.t.dest and other.t.kind == d.t.kind and other.ci == d.destCi then
                    same[#same + 1] = other
                end
            end
            local onePlace = #same > 0
            for i = 1, #same do
                for j = i + 1, #same do
                    local dx, dy = same[i].x - same[j].x, same[i].y - same[j].y
                    if dx * dx + dy * dy > GUESS_SPREAD * GUESS_SPREAD then onePlace = false end
                end
            end
            if onePlace then
                local guess
                for _, other in ipairs(same) do if Better(other, guess) then guess = other end end
                d.arrival, d.arrivalGuess = guess, true
            end
        end
    end
    return docks
end

local function ZoneName(m, fallback) return S.MapName(m) or fallback or "?" end

-------------------------------------------------------------------------------
-- Reisen auf demselben Kontinent: Laufen gegen Fliegen und Ruhestein abwägen.
-- Flugnetz: UltimaFlightData (Flugpunkte mit Weltposition und Flugzeiten in Sekunden, aus tools/convert.lua).
-- Geflogen wird nur zwischen Flugpunkten, die der Charakter kennt (ns.cdb.taxi, beim Flugmeister gemerkt).
-- Kosten in Sekunden: Reisezeit je Strecke, der Ruhestein ist ein Sprung.
-------------------------------------------------------------------------------
local WALK_SPEED = 7          -- Yards je Sekunde zu Fuß
local WALK_DETOUR = 1.3       -- Luftlinie -> geschätzter Laufweg
local TAXI_OVERHEAD = 12      -- Sekunden: ansprechen, abheben, landen
local HEARTH_COST = 20        -- Sekunden: wirken und Ladebildschirm
-- Mindest-Ersparnis in Sekunden: Einstellung travel.minSaving (Vorgabe 90)
local MIN_SAVING_SHARE = 0.25 -- und mindestens dieser Anteil der Laufzeit
local HEARTHSTONE_ITEM = 6948
T.FLIGHT_RADIUS = 15

-- Eigene Geschwindigkeit: auf dem Reittier schneller als zu Fuß (sonst rät der Plan Berittenen zum Flug, obwohl
-- Reiten schneller wäre). Mindestens Laufen, höchstens das schnellste Reittier (Schwimmen, Fallen, Flug zählen nicht).
local MAX_SPEED = 14
local function Speed()
    local speed = ns.RunSpeed and ns.RunSpeed() or WALK_SPEED
    return math.min(MAX_SPEED, math.max(WALK_SPEED, speed))
end

-------------------------------------------------------------------------------
-- Fußwege zwischen Zonen: über begehbare Zonenübergänge (data/Walk.lua, aus den Routen), nicht über die Luftlinie.
-- Klippen und Gebirge trennen Zonen, die Luftlinie nah beieinander liegen (Theramore - Schimmernde Ebenen: Luftlinie
-- kürzer als von Thalanaar, zu Fuß über das Brachland viel weiter, Bericht 2026-12-02). Innerhalb einer Zone
-- bleibt die Luftlinie. Netz je Kontinent: Endpunkte der Übergänge (gleiche Zone, nah beieinander: ein Punkt),
-- kürzeste Wege zwischen allen Endpunkten einmal vorberechnet (Floyd-Warshall).
-------------------------------------------------------------------------------
local MAX_CROSS = 1000   -- Yards: weiter auseinander liegende Paare sind kein Fußweg (Schiff, Tod, Sprung)
local MERGE = 120        -- Yards: Endpunkte derselben Zone so nah beieinander sind ein Punkt
local FAR = 1e9
local NOT_ZONE = ns.RETAIL and { [947] = true, [946] = true, [13] = true, [12] = true }
    or { [947] = true, [1414] = true, [1415] = true } -- Welt und Kontinente sind keine Zonen
local walkNets = {}      -- [ci] = { nodes = { { x, y, m } }, byMap = { [m] = { Index } }, d = { [i] = { [j] = yd } } }

-- Netz eines Kontinents (erst bei Bedarf: nur dein Kontinent wird gerechnet)
local function BuildWalkNet(want)
    local net = { nodes = {}, byMap = {}, d = {}, nx = {} }
    local function NodeOf(m, x, y, ci)
        for _, i in ipairs(net.byMap[m] or {}) do
            local n = net.nodes[i]
            if (S.WorldDistance(ci, n.x, n.y, x, y) or FAR) <= MERGE then return i end
        end
        net.nodes[#net.nodes + 1] = { x = x, y = y, m = m }
        net.byMap[m] = net.byMap[m] or {}
        table.insert(net.byMap[m], #net.nodes)
        return #net.nodes
    end
    local cross = {}
    for _, c in ipairs(UltimaWalkData or {}) do
        -- c[7]: Kontinent, Punkte in Weltkoordinaten; sonst Zonen-Prozent. Keine Welt- oder Kontinentkarten (der
        -- Konverter lässt sie aus; hier noch einmal, falls Daten älter sind)
        local w, ci7 = c[7] ~= nil, c[7]
        local ax, ay, aci, bx, by, bci
        if not (NOT_ZONE[c[1]] or NOT_ZONE[c[4]]) then
            ax, ay, aci = S.WorldPoint({ m = c[1], x = c[2], y = c[3], w = w or nil, ci = ci7 })
            bx, by, bci = S.WorldPoint({ m = c[4], x = c[5], y = c[6], w = w or nil, ci = ci7 })
        end
        local d = ax and bx and aci == want and bci == want and S.WorldDistance(want, ax, ay, bx, by)
        if d and d <= MAX_CROSS then
            local i, j = NodeOf(c[1], ax, ay, want), NodeOf(c[4], bx, by, want)
            cross[#cross + 1] = { i = i, j = j, d = d }
        end
    end
    local ci = want
    do
        -- nx[i][j]: nächster Punkt auf dem kürzesten Weg von i nach j (für die Etappen des Laufwegs, T.WalkPath)
        local n, d, nx = #net.nodes, net.d, net.nx
        for i = 1, n do
            d[i], nx[i] = {}, {}
            for j = 1, n do
                nx[i][j] = j
                local a, b = net.nodes[i], net.nodes[j]
                -- innerhalb einer Zone Luftlinie; zwischen Zonen nur über einen Übergang (unten)
                if i == j then
                    d[i][j] = 0
                elseif a.m == b.m then
                    d[i][j] = S.WorldDistance(ci, a.x, a.y, b.x, b.y) or FAR
                else
                    d[i][j] = FAR
                end
            end
        end
        for _, c in ipairs(cross) do
            if c.d < d[c.i][c.j] then d[c.i][c.j], d[c.j][c.i] = c.d, c.d end
        end
        for k = 1, n do
            local dk = d[k]
            for i = 1, n do
                local di, nxi = d[i], nx[i]
                local dik = di[k]
                if dik < FAR then
                    local toK = nxi[k]
                    for j = 1, n do
                        local via = dik + dk[j]
                        if via < di[j] then di[j], nxi[j] = via, toK end
                    end
                end
            end
        end
    end
    walkNets[want] = net
    return net
end

-- Weglänge in Yards von a nach b auf Kontinent ci; am, bm: Karten der beiden Punkte (nil: unbekannt -> Luftlinie).
-- Ohne Verbindung der beiden Zonen im Netz bleibt die Luftlinie (fehlende Daten machen nichts schlechter als bisher).
-- Kürzester Weg über das Netz: Länge, erster und letzter Netzpunkt (nil ohne Verbindung) und das Netz
local function WalkRoute(ci, ax, ay, bx, by, am, bm)
    local net = walkNets[ci] or BuildWalkNet(ci)
    local from, to = net and net.byMap[am], net and net.byMap[bm]
    if not (from and to) then return nil end
    local best, bi, bj
    for _, i in ipairs(from) do
        local ni = net.nodes[i]
        local toI = S.WorldDistance(ci, ax, ay, ni.x, ni.y) or FAR
        local di = net.d[i]
        for _, j in ipairs(to) do
            if di[j] < FAR then
                local nj = net.nodes[j]
                local total = toI + di[j] + (S.WorldDistance(ci, nj.x, nj.y, bx, by) or FAR)
                if not best or total < best then best, bi, bj = total, i, j end
            end
        end
    end
    return best, bi, bj, net
end

local function WalkDistance(ci, ax, ay, bx, by, am, bm)
    local straight = S.WorldDistance(ci, ax, ay, bx, by) or FAR
    if not (am and bm) or am == bm or straight >= FAR then return straight end
    local best = WalkRoute(ci, ax, ay, bx, by, am, bm)
    if not best then return straight end
    return math.max(straight, best)
end
T.WalkDistance = WalkDistance

-- Zonenübergänge auf dem Fußweg von a nach b, in Reihenfolge: je Übergang der erste Punkt in der neuen Zone
-- { m, x, y, ci, from = Karte davor }. Leer, wenn a und b in derselben Zone liegen oder das Netz sie nicht verbindet.
function T.WalkPath(ci, ax, ay, bx, by, am, bm)
    local path = {}
    if not (am and bm) or am == bm then return path end
    local _, i, j, net = WalkRoute(ci, ax, ay, bx, by, am, bm)
    if not i then return path end
    local prevM = am
    local guard = #net.nodes + 1
    while i and guard > 0 do
        local n = net.nodes[i]
        if n.m ~= prevM then
            path[#path + 1] = { m = n.m, x = n.x, y = n.y, ci = ci, from = prevM }
            prevM = n.m
        end
        if i == j then break end
        i = net.nx[i][j]
        guard = guard - 1
    end
    return path
end
-- Netz neu aufbauen (Tests, geänderte Daten)
function T.ResetWalk() walkNets = {} end

local function WalkTime(ci, ax, ay, bx, by, am, bm)
    return WalkDistance(ci, ax, ay, bx, by, am, bm) * WALK_DETOUR / Speed()
end
T.WalkTime = WalkTime -- auch für den Runner (Umweg zu einem Flugpunkt)

-- Karte, auf der du stehst (für die Zonenübergänge); nil, wenn unbekannt
local function PlayerMap()
    local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if ns.IsSecret(m) then return nil end
    return m
end
T.PlayerMap = PlayerMap

function T.Flights()
    local letter = UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and "A" or "H"
    local data = UltimaFlightData or ns.flightData or {}
    if type(data) ~= "table" then return {} end
    local flights = data[letter]
    return type(flights) == "table" and flights or {}
end

-- Ruhestein bereit? Abklingzeit geschützt oder unbekannt: gilt als nicht bereit (lieber kein falscher Rat).
local function HearthReady()
    if S.ItemCount(HEARTHSTONE_ITEM) < 1 then return false end
    local getCooldown = C_Container and C_Container.GetItemCooldown or GetItemCooldown
    if not getCooldown then return false end
    local start, duration = getCooldown(HEARTHSTONE_ITEM)
    if ns.IsSecret(start) or ns.IsSecret(duration) or start == nil then return false end
    return start == 0 or duration == 0
end

-- Flugpunkt am Ruhestein-Ort: Name des Flugpunkts beginnt mit dem Ort ("Auberdine" -> "Auberdine, Darkshore").
-- Die Position des Gasthauses selbst steht nicht in den Daten; der Flugpunkt daneben ist die Näherung.
local function HearthNode(flights)
    local bind = GetBindLocation and GetBindLocation()
    if not bind or bind == "" then return nil end
    -- Der Ort kommt in Client-Sprache: verglichen wird mit dem beim Flugmeister gesehenen Namen des
    -- Flugpunkts (ebenfalls Client-Sprache), sonst mit dem englischen Namen aus den Daten.
    local seen = ns.cdb.taxiNames or {}
    for id, node in pairs(flights) do
        local name = seen[id] or node.n
        if name:sub(1, #bind + 1) == bind .. "," or node.n:sub(1, #bind + 1) == bind .. "," then return id end
    end
    return nil
end

-------------------------------------------------------------------------------
-- Reiseplaner v2 (docs/KONZEPT-REISE.md, Abschnitt 3.2): ein Graph, Kosten in Sekunden.
-- Knoten: du, das Ziel, deine bekannten Flugpunkte, Häfen (Abfahrt und Ankunft) deiner Fraktion.
-- Kanten: zu Fuß/reitend zwischen allen Knoten eines Kontinents, Flug zwischen bekannten Flugpunkten (Umsteigen
-- ohne neuen Aufwand), Ruhestein zu seinem Flugpunkt, Fähre von Abfahrt zu Ankunft (auch zwischen Kontinenten).
-- Ein Dijkstra über alles; so entstehen auch Kombinationen (Flug zum Hafen, Schiff, Flug auf dem anderen
-- Kontinent). Auf einem Kontinent gilt ein Plan nur, wenn er deutlich schneller ist als laufen.
-------------------------------------------------------------------------------
local RIDE_TIME = 180         -- Sekunden: Warten auf die Fähre und Überfahrt (Mittelwert, nicht gemessen)
local NO_RETURN_TIME = 430    -- Sekunden Aufschlag für Fähren ohne Gegenhafen in den Daten (Ankunft unsicher)
local GUESS_TIME = 120        -- Sekunden Aufschlag, wenn die Ankunft nur geschätzt ist (Hafen gleicher Art im Zielort)
local HEARTH_MIN_SAVING = 300 -- Ruhestein nur, wenn er gegenüber dem besten Plan ohne ihn so viel spart (Abklingzeit 1 h)
local SAME_CI_FERRY_SAVING = 300 -- Fähre auf demselben Kontinent nur mit so viel Ersparnis (Fahrzeit nur geschätzt)

-- Knoten des Graphen für diese Suche
local function Nodes(px, py, pci, tx, ty, tci, useHearth, useDocks, pm, tm)
    local nodes = {}
    local start = { kind = "start", x = px, y = py, ci = pci, m = pm }
    local goal = { kind = "goal", x = tx, y = ty, ci = tci, m = tm }
    nodes[#nodes + 1] = start
    nodes[#nodes + 1] = goal
    local flights = T.Flights()
    local fpNode = {}
    for id, node in pairs(flights) do
        if ns.KnowsNode(id, node) and ns.db.travel.flights then
            local n = { kind = "fp", id = id, x = node.x, y = node.y, ci = node.ci, m = node.m }
            nodes[#nodes + 1] = n
            fpNode[id] = n
        end
    end
    for _, d in ipairs(useDocks and Prepare() or {}) do
        local dep = { kind = "dock", dock = d, x = d.x, y = d.y, ci = d.ci, m = d.t.m }
        local ax, ay, aci
        if d.arrival then
            ax, ay, aci = d.arrival.x, d.arrival.y, d.arrival.ci
        else
            ax, ay, aci = S.WorldPoint({ m = d.t.dest, x = 50, y = 50 })
        end
        if ax and aci then
            dep.arr = { kind = "arrival", dock = d, x = ax, y = ay, ci = aci, m = d.arrival and d.arrival.t.m or d.t.dest }
            nodes[#nodes + 1] = dep
            nodes[#nodes + 1] = dep.arr
        end
    end
    -- Ruhestein gehört zur Option "Flüge und Ruhestein vorschlagen" (travel.flights)
    local hearth = useHearth and ns.db.travel.flights and HearthReady() and HearthNode(flights) or nil
    -- Ruhestein ohne bekannten Flugpunkt am Ort: eigener Landeknoten an dessen Position
    local hearthNode
    if hearth then
        hearthNode = fpNode[hearth]
        if not hearthNode then
            local node = flights[hearth]
            hearthNode = { kind = "land", id = hearth, x = node.x, y = node.y, ci = node.ci, m = node.m }
            nodes[#nodes + 1] = hearthNode
        end
    end
    return nodes, start, goal, fpNode, hearthNode
end

-- Dijkstra über den Graphen. Liefert Zeit bis zum Ziel und die Kette (Knoten mit Ankunftsart via).
local function Search(nodes, start, goal, hearthNode, fromArrival)
    local flights = T.Flights()
    local dist, prev, via, done = {}, {}, {}, {}
    local origin = fromArrival or start
    dist[origin] = 0
    while true do
        local best
        for _, n in ipairs(nodes) do
            if dist[n] and not done[n] and (not best or dist[n] < dist[best]) then best = n end
        end
        if not best or best == goal then break end
        done[best] = true
        local function Relax(n, cost, how)
            local d = dist[best] + cost
            if not dist[n] or d < dist[n] then dist[n], prev[n], via[n] = d, best, how end
        end
        -- zu Fuß zu jedem Knoten desselben Kontinents (Ankunftsknoten erreicht man nur mit der Fähre)
        for _, n in ipairs(nodes) do
            if n ~= best and n.kind ~= "arrival" and n.kind ~= "start" and n.ci == best.ci then
                Relax(n, WalkTime(best.ci, best.x, best.y, n.x, n.y, best.m, n.m), "walk")
            end
        end
        if best.kind == "fp" then
            for dest, seconds in pairs(flights[best.id].t) do
                local n
                for _, m in ipairs(nodes) do if m.kind == "fp" and m.id == dest then n = m break end end
                if n then Relax(n, seconds + (via[best] == "fly" and 0 or TAXI_OVERHEAD), "fly") end
            end
        end
        if best == start and hearthNode then Relax(hearthNode, HEARTH_COST, "hearth") end
        if best.kind == "dock" and best.arr then
            local extra = not best.dock.arrival and NO_RETURN_TIME or best.dock.arrivalGuess and GUESS_TIME or 0
            Relax(best.arr, RIDE_TIME + extra, "ride")
        end
    end
    if not dist[goal] then return nil end
    local chain, n = {}, goal
    while n do
        table.insert(chain, 1, { node = n, via = via[n] })
        n = prev[n]
    end
    return dist[goal], chain
end

-- Fußweg zwischen zwei Knoten über Zonengrenzen: je Übergang eine Etappe „Laufe zu <Zone>“, der Pfeil zeigt auf
-- den ersten Punkt in der neuen Zone (Bericht 2026-12-04: der Weg nach Tanaris über die Schimmernden Ebenen war nicht
-- zu sehen). Wer die Grenze überschritten hat, steht in der neuen Zone; der nächste Plan beginnt dort.
local CROSS_RADIUS = 40
local function CrossLegs(legs, from, to)
    if not (from and to) or from.ci ~= to.ci then return end
    for _, p in ipairs(T.WalkPath(from.ci, from.x, from.y, to.x, to.y, from.m, to.m)) do
        legs[#legs + 1] = { kind = "goto", text = ns.F("Go to %s", ZoneName(p.m)), sub = ZoneName(p.from),
            point = { m = p.m, x = p.x, y = p.y, w = true, ci = p.ci, r = CROSS_RADIUS }, done = false, icon = "goto" }
    end
end

-- Nur laufen, aber über Zonengrenzen: die Übergänge als Etappen, dann weiter zum Ziel; nil ohne Übergang
local function WalkLegs(a, px, py, pci, tx, ty, pm, tm)
    local legs = {}
    CrossLegs(legs, { x = px, y = py, ci = pci, m = pm }, { x = tx, y = ty, ci = pci, m = tm })
    if #legs == 0 then return nil end
    legs[#legs + 1] = { kind = "info", text = ns.F("Continue to your destination in %s", ZoneName(a.m, a.z)), done = false,
        icon = "goto" }
    return legs
end

-- Kette in Etappen für Panel und Pfeil übersetzen. firstDone: erste Etappe ist schon erreicht (am Ort).
local function Legs(chain, a, px, py, pci, saved)
    local flights = T.Flights()
    local legs = {}
    local firstTransport = true -- bis zur ersten Fähre: Flugziel und Fähre dieses Plans merken
    local i = 2
    while i <= #chain do
        local step, nextStep = chain[i], chain[i + 1]
        local n = step.node
        -- schon erreichter Hafen (auf dem Schiff): kein Weg mehr dorthin
        if step.via == "walk" and not step.reached then CrossLegs(legs, chain[i - 1].node, n) end
        if step.via == "walk" and nextStep and nextStep.via == "fly" and n.kind == "fp" then
            local node = flights[n.id]
            local here = chain[i - 1].node
            legs[#legs + 1] = { kind = "goto", text = ns.F("To the flight master: %s", node.n),
                point = { m = a.m, x = node.x, y = node.y, w = true, ci = node.ci, r = T.FLIGHT_RADIUS },
                done = here.kind == "start" and (S.WorldDistance(pci, px, py, node.x, node.y) or 1e9) <= T.FLIGHT_RADIUS,
                icon = "fly" }
        elseif step.via == "fly" then
            -- aufeinanderfolgende Flüge sind ein durchgehender Flug (Umsteigen erledigt der Flugmeister)
            local last = i
            while chain[last + 1] and chain[last + 1].via == "fly" do last = last + 1 end
            local dest = flights[chain[last].node.id]
            legs[#legs + 1] = { kind = "ride", text = ns.F("Fly to %s", dest.n), done = false, icon = "fly" }
            -- Flugziel für den Auto-Flug nur auf deinem Kontinent (nach Fähre oder Ruhestein dorthin plant der
            -- nächste Plan nach der Ankunft neu)
            if firstTransport and dest.ci == pci then T.flyTarget, T.flyTargetId = dest.n, chain[last].node.id end
            firstTransport = false
            i = last
        elseif step.via == "hearth" then
            local node = flights[n.id]
            -- Ruhestein auf deinem Kontinent: ein Flug danach ist noch das Flugziel dieses Plans; auf einen anderen
            -- Kontinent nicht
            legs[#legs + 1] = { kind = "ride", text = L["Use your Hearthstone"], sub = node.n, done = false, icon = "home" }
            if n.ci ~= pci then firstTransport = false end
        elseif step.via == "walk" and nextStep and nextStep.via == "ride" and n.kind == "dock" then
            local d = n.dock
            local name = ns.L[KIND_NAME[d.t.kind] or d.t.kind]
            local destName = ZoneName(d.t.dest, d.t.destName)
            local here = chain[i - 1].node
            local atDock = here.kind == "start" and (S.WorldDistance(pci, px, py, d.x, d.y) or 1e9) <= DOCK_RADIUS
            legs[#legs + 1] = { kind = "goto", text = ns.F("To the dock: %s to %s", name, destName),
                sub = ZoneName(d.t.m), point = { m = d.t.m, x = d.x, y = d.y, w = true, ci = d.ci, r = DOCK_RADIUS },
                done = atDock, icon = d.t.kind }
        elseif step.via == "ride" then
            local d = n.dock
            local name = ns.L[KIND_NAME[d.t.kind] or d.t.kind]
            legs[#legs + 1] = { kind = "ride", text = ns.F("Take the %s to %s", name, ZoneName(d.t.dest, d.t.destName)),
                done = false, icon = d.t.kind }
            T.ferry = T.ferry or d -- erste Fähre des Plans
            firstTransport = false
        end
        i = i + 1
    end
    local target = ZoneName(a.m, a.z)
    legs[#legs + 1] = { kind = "info", text = ns.F("Continue to your destination in %s", target), done = false, icon = "goto",
        sub = saved and ns.F("saves about %d min", saved) or nil }
    return legs
end

-- Einen Plan suchen. Auf demselben Kontinent nil, wenn laufen genügt.
local function PlanGraph(a, px, py, pci, tx, ty, tci)
    local sameCi = pci == tci
    local pm, tm = PlayerMap(), a.m
    local walk = sameCi and WalkTime(pci, px, py, tx, ty, pm, tm) or nil
    -- nur laufen: über Zonengrenzen trotzdem die Übergänge als Etappen (WalkLegs), sonst kein Plan
    if sameCi and walk < ns.db.travel.minSaving then return WalkLegs(a, px, py, pci, tx, ty, pm, tm) end
    -- Hafen schon erreicht und auf dem Schiff (noch derselbe Kontinent bis zum Ladebildschirm): dieser Hafen
    -- bleibt erledigt, die Suche beginnt an seiner Ankunft
    local now = S.Now() or 0
    local reached = T.dockReached
    -- verfällt mit dem Ladebildschirm (anderer Kontinent) oder nach DOCK_MEMORY; auch Wege mit Fähre auf demselben
    -- Kontinent (Theramore -> Menethil -> Auberdine) behalten den erreichten Hafen
    -- Neues Ziel auf deinem Kontinent: von vorn planen (sonst führte es über einen alten Hafen). Neues Ziel auf
    -- einem anderen Kontinent (der Schritt springt während der Überfahrt weiter): du bist schon auf dem Schiff.
    local goalKey = ("%.0f:%.0f:%s"):format(tx, ty, tostring(tci))
    if reached and (reached.ci ~= pci or now - reached.t > DOCK_MEMORY or (reached.goal ~= goalKey and sameCi)) then
        reached, T.dockReached = nil, nil
    end
    if reached then reached.goal = goalKey end

    local function Run(useHearth, useDocks)
        local nodes, start, goal, _, hearthNode = Nodes(px, py, pci, tx, ty, tci, useHearth, useDocks, pm, tm)
        local fromArrival, dockNode
        if reached then
            for _, n in ipairs(nodes) do
                if n.kind == "dock" and n.dock.t == reached.dock then dockNode = n; fromArrival = n.arr end
            end
        end
        local time, chain = Search(nodes, start, goal, hearthNode, fromArrival)
        if chain and dockNode then
            table.insert(chain, 1, { node = dockNode, via = "walk", reached = true })
            table.insert(chain, 1, { node = start })
            chain[3].via = "ride"
        end
        return time, chain
    end
    local function Uses(c, how)
        for _, step in ipairs(c or {}) do if step.via == how then return true end end
        return false
    end
    local time, chain = Run(true, true)
    -- Fähre auf demselben Kontinent (z. B. hin und zurück über einen anderen) nur mit deutlicher Ersparnis
    if sameCi and not reached and Uses(chain, "ride") then
        local landTime, landChain = Run(true, false)
        if landTime and landTime - time < SAME_CI_FERRY_SAVING then time, chain = landTime, landChain end
    end
    if Uses(chain, "hearth") then
        -- Vergleich ohne Ruhestein mit denselben Fähren wie der gewählte Plan (auf demselben Kontinent nur, wenn er
        -- selbst eine nimmt)
        local plainTime, plainChain = Run(false, not sameCi or reached ~= nil or Uses(chain, "ride"))
        if plainTime and plainTime - time < HEARTH_MIN_SAVING then time, chain = plainTime, plainChain end
    end
    if not chain then
        if sameCi then return WalkLegs(a, px, py, pci, tx, ty, pm, tm) end
        return { { kind = "info", text = ns.F("Travel to %s: no ferry connection in the data", ZoneName(a.m, a.z)) } }
    end
    -- nur laufen: nur die Zonenübergänge; auf einem Kontinent Flug oder Fähre nur mit deutlicher Ersparnis
    local transport = false
    for _, step in ipairs(chain) do if step.via and step.via ~= "walk" then transport = true end end
    if not transport then return sameCi and WalkLegs(a, px, py, pci, tx, ty, pm, tm) or nil end
    local saved
    if sameCi then
        if walk - time < math.max(ns.db.travel.minSaving, walk * MIN_SAVING_SHARE) then
            return WalkLegs(a, px, py, pci, tx, ty, pm, tm)
        end
        saved = math.floor((walk - time) / 60 + 0.5)
    end
    local legs = Legs(chain, a, px, py, pci, saved)
    -- am Hafen angekommen: merken, damit der Pfeil nach dem Ablegen nicht zurück zum Steg zeigt
    for _, leg in ipairs(legs) do
        if leg.kind == "goto" and leg.icon ~= "fly" and leg.done and T.ferry then
            T.dockReached = { dock = T.ferry.t, ci = pci, t = now, goal = goalKey }
        end
        if leg.kind ~= "goto" then break end
    end
    if reached then legs[1].done = true end
    return legs
end
T.PlanGraph = PlanGraph

-- Etappen zum Wegpunkt a, oder nil, wenn keine Reise noetig ist.
-- Etappe: { kind = "goto"|"ride"|"info", text, point = { m, x, y, w, ci, r }, done }
local PLAN_TTL = 1 -- Sekunden
T.knowledge = 0     -- zählt hoch, wenn neue Flugpunkte bekannt werden (Assist.lua)
local cache = {}

function T.Plan(a)
    -- Flugziel gilt nur für diesen Plan: ein altes Ziel darf beim nächsten Flugmeister keinen Flug auslösen
    T.flyTarget, T.flyTargetId = nil, nil
    T.ferry = nil -- gewählte Fähre (Abfahrt, Ankunft) für Prüfwerkzeuge (tools/test-travel.lua)
    if not a then return nil end
    local tx, ty, tci = S.WorldPoint(a)
    local px, py, pci = S.PlayerWorld()
    if not (tx and px and tci and pci) then return nil end
    if tci == pci then
        -- gleicher Zielpunkt innerhalb einer Sekunde: gemerkten Plan liefern (Suche über das Flugnetz sparen)
        -- Der Schlüssel enthält alles, wovon der Plan abhängt: Ziel, grobe Spielerposition (25 Yards),
        -- Stand der bekannten Flugpunkte, ob der Ruhestein bereit ist und wohin er führt.
        local now = S.Now() or 0
        -- dazu Spieler- und Zielkarte: der Fußweg läuft über Zonenübergänge (WalkTime)
        local key = ("%s:%s:%.0f:%.0f:%.0f:%.0f:%d:%s:%s:%s:%s:%s:%s:%d"):format(tostring(PlayerMap()), tostring(a.m),
            tx, ty, px / 25, py / 25, T.knowledge,
            tostring(ns.cdb.taxi), tostring(ns.cdb.taxiIds), tostring(ns.db.travel.flights),
            tostring(ns.db.travel.minSaving), tostring(HearthReady()),
            tostring(GetBindLocation and GetBindLocation()), math.floor(Speed()))
        if cache.key == key and now - cache.t < PLAN_TTL then
            T.flyTarget, T.flyTargetId, T.ferry = cache.fly, cache.flyId, cache.ferry
            return cache.plan
        end
        local plan = PlanGraph(a, px, py, pci, tx, ty, tci)
        cache.key, cache.t, cache.plan, cache.fly, cache.flyId, cache.ferry = key, now, plan, T.flyTarget, T.flyTargetId, T.ferry
        return plan
    end
    -- anderer Kontinent: Fähre (mit Flügen und Ruhestein davor und danach) über denselben Graphen
    return PlanGraph(a, px, py, pci, tx, ty, tci)
end

-- Plan zu einem Ziel nur ansehen (Navi-Vorschau): Flugziel, Fähre und erreichter Hafen des laufenden Plans
-- bleiben unverändert, damit ein Blick auf ein anderes Ziel keinen Auto-Flug dorthin auslöst. Auch der gemerkte
-- Plan des laufenden Ziels bleibt, sonst rechnete jeder Blick den echten Plan neu. Wirft die Planung einen Fehler,
-- wird trotzdem erst alles zurückgesetzt und der Fehler dann weitergereicht (ns.Guard meldet ihn).
function T.Preview(a)
    local fly, flyId, ferry, reached = T.flyTarget, T.flyTargetId, T.ferry, T.dockReached
    local saved = { key = cache.key, t = cache.t, plan = cache.plan, fly = cache.fly, flyId = cache.flyId, ferry = cache.ferry }
    local ok, plan = pcall(T.Plan, a)
    T.flyTarget, T.flyTargetId, T.ferry, T.dockReached = fly, flyId, ferry, reached
    for k in pairs(cache) do cache[k] = nil end
    for k, v in pairs(saved) do cache[k] = v end
    if not ok then error(plan, 0) end
    return plan
end

-- Ziel für den Pfeil: Hafen, solange er nicht erreicht ist; sonst nichts (auf dem Schiff warten).
function T.ArrowTarget(legs)
    if not legs then return nil end
    for _, leg in ipairs(legs) do
        if leg.kind == "goto" and not leg.done then return leg.point end
        if leg.kind == "ride" then return nil end
    end
    return nil
end
