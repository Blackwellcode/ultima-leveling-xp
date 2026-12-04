-- Reise-Simulator (Konzept docs/KONZEPT-REISE.md, Abschnitte 4.1 und 8): spielt alle Leveling-Routen einer
-- Fraktion ab und lässt einen gedachten Spieler nur dem Pfeil folgen (echter Code: Nav, Travel, Paths). Misst je
-- Übergang von Arbeitsziel zu Arbeitsziel: Ankunft, Kehrtwenden, Rücksprünge, Zeit gegen Anzeige, Regelverstöße.
-- Aufruf aus dem Projektordner: lua tools/test-travel.lua [A|H] [--report N] [--only <Routenteil>]
--   [--trace "Routenname#Schritt"]  (Ziele des Pfeils je Takt ausgeben)
-- Exit 0, wenn die Szenarien grün sind; die Messung selbst ist ein Bericht (Ausgangslage, noch keine Pflicht).
local FACTION = (arg[1] == "H") and "H" or "A"
local REPORT, ONLY, TRACE = 20, nil, nil
for i = 2, #arg do
    if arg[i] == "--report" then REPORT = tonumber(arg[i + 1]) or REPORT end
    if arg[i] == "--only" then ONLY = arg[i + 1] end
    if arg[i] == "--trace" then TRACE = arg[i + 1] end -- "Routenname#Schritt": Ziele des Pfeils je Takt ausgeben
end

-------------------------------------------------------------------------------
-- Spielumgebung (Auszug aus tools/test-ui.lua, ohne Oberflächen-Prüfungen)
-------------------------------------------------------------------------------
local function P(name) local o = { _n = name }
    return setmetatable(o, { __index = function(_, k)
        if k:match("^[%l_]") then return nil end
        if k == "SetScript" then return function(s, ev, fn) s["_" .. ev] = fn end end
        if k == "Show" then return function(s) s._shown = true end end
        if k == "Hide" then return function(s) s._shown = false end end
        if k == "IsShown" then return function(s) return s._shown == true end end
        if k == "SetText" then return function(s, v) s._text = v end end
        if k == "GetStringHeight" then return function() return 14 end end
        if k == "GetStringWidth" or k == "GetUnboundedStringWidth" then return function() return 40 end end
        if k == "GetEffectiveScale" then return function() return 1 end end
        if k == "GetWidth" then return function() return 356 end end
        if k == "GetPoint" then return function() return "TOP", nil, "TOP", 0, 0 end end
        if k == "GetFont" then return function() return "f", 12, "" end end
        if k == "CreateFontString" or k == "CreateTexture" or k == "CreateAnimationGroup" or k == "CreateAnimation" then
            return function() return P(k) end end
        return function() end end })
end
local created = {}
CreateFrame = function(_, name) local f = P(name); f._shown = true; created[#created + 1] = f; if name then _G[name] = f end; return f end
GetPhysicalScreenSize = function() return 3440, 1440 end
UIParent = P("UIParent"); GameTooltip = P("GT"); GameTooltip_Hide = function() end
STANDARD_TEXT_FONT = "f"; SlashCmdList = {}
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() end }
local function Run() local n = 0 while #timers > 0 and n < 100 do n = n + 1; table.remove(timers, 1)() end end
local realPrint = print
print = function() end
local CHAR = FACTION == "A" and { race = "Human", class = "PALADIN", faction = "Alliance" }
    or { race = "Orc", class = "WARRIOR", faction = "Horde" }
UnitRace = function() return CHAR.race, CHAR.race end
UnitClass = function() return CHAR.class, CHAR.class end
UnitFactionGroup = function() return CHAR.faction end
local level = 1
UnitLevel = function() return level end; UnitSex = function() return 2 end
GetLocale = function() return "enUS" end; UnitXP = function() return 0 end; UnitXPMax = function() return 1000 end
GetXPExhaustion = function() return 0 end; GetMaxPlayerLevel = function() return 60 end
C_QuestLog = { IsOnQuest = function() return false end, IsQuestFlaggedCompleted = function() return false end,
    IsComplete = function() return false end, GetQuestObjectives = function() return nil end,
    GetTitleForQuestID = function(q) return "Quest " .. q end, GetNumQuestLogEntries = function() return 0 end }
C_Item = { GetItemCount = function(i) return i == 6948 and 1 or 0 end, GetItemNameByID = function(i) return "Item " .. i end }
IsSpellKnown = function() return false end; C_Spell = { GetSpellName = function(s) return "Spell " .. s end }
GetRealZoneText = function() return "" end; GetSubZoneText = function() return "" end
C_Map = { GetAreaInfo = function() return nil end, GetMapInfo = function(m) return { name = "Map " .. m } end,
    GetBestMapForUnit = function() return nil end }
local bind = nil
GetBindLocation = function() return bind end
local speed = 7
GetUnitSpeed = function() return speed end; GetPlayerFacing = function() return 0 end
C_UnitAuras = { GetAuraDataBySpellName = function() return nil end }
IsResting = function() return false end; IsInGroup = function() return false end; IsInInstance = function() return false, "none" end
local clock = 0
GetTime = function() return clock end; UIErrorsFrame = { AddMessage = function() end }
local hearthUntil = -1
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemInfo = function() return nil end,
    GetItemCooldown = function() if clock < hearthUntil then return hearthUntil - 3600, 3600 end return 0, 0 end }
InCombatLockdown = function() return false end; debugprofilestop = function() return 0 end
C_NamePlate = { GetNamePlates = function() return {} end, GetNamePlateForUnit = function() end }
C_AddOns = { IsAddOnLoaded = function() return false end,
    LoadAddOn = function(name)
        if name ~= "UltimaLevelingXP_" .. FACTION then return false, "MISSING" end
        for _, f in ipairs({ "data/Routes_" .. FACTION .. ".lua", "data/Routes_B.lua" }) do assert(loadfile(f))() end
        return true
    end }
-- Zonen-Prozent -> Welt: nur grob (wie test-ui). Gemessen werden nur Übergänge mit Weltkoordinaten (w).
local KALIMDOR = { [1411] = true, [1413] = true, [1438] = true, [1439] = true, [1440] = true, [1441] = true,
    [1442] = true, [1443] = true, [1444] = true, [1445] = true, [1446] = true, [1447] = true, [1448] = true,
    [1449] = true, [1450] = true, [1451] = true, [1452] = true, [1454] = true, [1456] = true, [1457] = true }
local pos = { 0, 0, 0 }
local HBD = { GetPlayerWorldPosition = function() return pos[1], pos[2], pos[3] end,
    GetWorldDistance = function(_, _, ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end,
    GetWorldVector = function(_, _, ax, ay, bx, by)
        local d = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
        return math.atan(by - ay, bx - ax), d
    end,
    GetWorldCoordinatesFromZone = function(_, x, y, m)
        local base = ({ [1453] = { 1300, -8600 }, [1437] = { -600, -3800 }, [1439] = { 850, 6450 } })[m] or { m * 10, m * 10 }
        return base[1] + x * 100, base[2] + y * 100, KALIMDOR[m] and 1 or 0
    end }
LibStub = function(name)
    if name == "HereBeDragons-2.0" then return HBD end
    if name == "LibDataBroker-1.1" then return { NewDataObject = function(_, _, o) return o end } end
    if name == "LibDBIcon-1.0" then return { Register = function() end, Show = function() end, Hide = function() end } end
end
local onTaxi = false
UnitOnTaxi = function() return onTaxi end

assert(loadfile("data/Travel.lua"))()
-- Zonenübergänge (data/Walk.lua) stehen in Zonen-Prozent; die grobe Umrechnung unten legt sie tausende Yards neben
-- den echten Ort. Der Simulator rechnet Fußwege deshalb mit der Luftlinie (Zonenweg: tools/test-ui.lua, feste Weltpunkte).
UltimaWalkData = {}
assert(loadfile("data/Flights.lua"))()
local ns = {}
for _, f in ipairs({ "Core.lua", "Locale/Locale.lua", "Locale/enUS.lua", "Theme.lua", "Kit.lua", "Settings.lua",
    "Engine/Conditions.lua", "Engine/State.lua", "Engine/Progress.lua", "Engine/Text.lua", "Engine/Runner.lua",
    "Engine/Travel.lua", "Engine/Paths.lua", "Engine/Talents.lua", "Data/Extra.lua", "Live.lua", "Assist.lua",
    "UI/Nav.lua" }) do
    assert(loadfile("src/" .. f))("UltimaLevelingXP", ns)
end
local function fire(event, ...) for _, f in ipairs(created) do if f._OnEvent then f._OnEvent(f, event, ...) end end end
UltimaAccountDB = { lang = "enUS", langChosen = true }
fire("ADDON_LOADED", "UltimaLevelingXP")
fire("PLAYER_ENTERING_WORLD", true, false); Run()
assert(ns.routes and #ns.routes > 100, "Routen nicht geladen")
local R, S, T, Nav = ns.Runner, ns.State, ns.Travel, ns.Nav
local flights = T.Flights()

-- Wegnetz nur aus Wegpunkten mit Weltkoordinaten: Zonen-Prozent rechnet der Testaufbau nur grob um (Kästen von
-- 100 Yards neben dem echten Ort), sie würden das Netz verfälschen
do
    local worldPoint = S.WorldPoint
    S.WorldPoint = function(a) if not a.w then return nil end return worldPoint(a) end
    ns.Paths.Build(true)
    S.WorldPoint = worldPoint
end
ns.db.trail = {}

-------------------------------------------------------------------------------
-- Gedachter Spieler: Wissen (Flugpunkte, Ruhestein) und Bewegung
-------------------------------------------------------------------------------
local function Dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function Contains(h, n) return h and n and h:lower():find(n:lower(), 1, true) ~= nil end
local function NodesNamed(text)
    local set = {}
    for id, node in pairs(flights) do if Contains(node.n, text) then set[id] = true end end
    return set
end
local function Learn(id)
    if flights[id] then
        ns.cdb.taxiIds[id] = true
        ns.cdb.taxi[flights[id].n] = true
        T.knowledge = T.knowledge + 1
    end
end
local function NearestNode(x, y, ci, maxDist)
    local best, bestD
    for id, node in pairs(flights) do
        if node.ci == ci then
            local d = Dist(x, y, node.x, node.y)
            if d <= (maxDist or 1e9) and (not bestD or d < bestD) then best, bestD = id, d end
        end
    end
    return best, bestD
end

-- Ziel des Pfeils: ein Wegpunkt, der dem Simulator von außen vorgegeben wird (Runner bleibt außen vor)
local goalAction
R.Waypoint = function() return goalAction end
R.AtGoal = function() return false end
R.Shown = function() return {} end
local view = { route = { id = "sim", s = {} } }

-- Häfen der Gegenfraktion (Regel 1): eine Fähre, deren Gegenrichtung nur für die andere Fraktion eingetragen
-- ist, liegt in deren Stadt (z. B. Stormwind <-> Darkshore für die Horde)
local ENEMY = FACTION == "A" and "H" or "A"
local function EnemyDock(t)
    local enemy, own = false, false
    for _, back in ipairs(UltimaTravelData) do
        if back.m == t.dest and back.dest == t.m and back.kind == t.kind then
            if back.f == ENEMY then enemy = true else own = true end
        end
    end
    return enemy and not own
end

local NL = string.char(10)
local tracing = false
local function Trace(fmt, ...) if tracing then io.write(fmt:format(...), NL) end end
-- Ablaufverfolgung: jede Wegsuche mit ihren ersten Punkten
do
    local find = ns.Paths.Find
    ns.Paths.Find = function(ci, px, py, tx, ty)
        local pts, len, why = find(ci, px, py, tx, ty)
        if tracing then
            local t = {}
            for i = 1, math.min(5, pts and #pts or 0) do t[#t + 1] = ("%.0f,%.0f"):format(pts[i].x, pts[i].y) end
            Trace("    Wegsuche ab %.0f,%.0f: %s", px, py, pts and table.concat(t, " ") or "Luftlinie")
        end
        return pts, len, why
    end
end

-- Flug vom Flugmeister am Ort zum geplanten Ziel (Sprung mit Flugzeit aus den Daten)
local function Fly(res, fromId)
    local destId = T.flyTargetId
    local dest = flights[destId]
    local secs = (flights[fromId].t[destId] or Dist(pos[1], pos[2], dest.x, dest.y) / 30) + 12
    res.flyTo[#res.flyTo + 1] = destId
    res.rides[#res.rides + 1] = "fly"
    Trace("    t=%.0f Flug %s -> %s (%.0fs)", res.time, flights[fromId].n, dest.n, secs)
    pos[1], pos[2], pos[3] = dest.x, dest.y, dest.ci
    res.time, clock = res.time + secs, clock + secs
    T.knowledge = T.knowledge + 1
end

-- Ein Übergang: Spieler bei pos, Ziel a. Folgt dem Pfeil im Sekundentakt.
-- Kehrtwende: Pfeil dreht um mehr als 120° gegenüber dem Takt davor; Wendungen innerhalb von 5 s zählen als ein
-- Ereignis (hin und zurück); nach Flug, Fahrt oder Ruhestein beginnt die Zählung neu (Etappenwechsel).
-- Rücksprung: das neue Ziel liegt hinter dem Spieler, also höchstens 10 Yards neben einer Stelle, die er vor
-- mindestens 3 s passiert hat (und mehr als 10 Yards von ihm weg); innerhalb von 5 s nur einmal gezählt.
local function Walk(a, budget)
    local tx, ty, tci = S.WorldPoint(a)
    local res = { arrived = false, time = 0, revisits = 0, turns = 0, flyTo = {}, violations = {}, rides = {},
        est = nil, legs = nil }
    local flagged = {}
    local function Violation(text)
        if not flagged[text] then flagged[text] = true; res.violations[#res.violations + 1] = text end
    end
    goalAction = a
    Nav.Update(view)
    local target = Nav.Target()
    res.legs = T.Plan(a)
    res.ferry = T.ferry
    if target and pos[3] == tci and not res.legs then
        local rem = Nav.Remaining(pos[1], pos[2], pos[3])
        res.est = rem and rem / speed
    end
    local passed, lastTarget, lastBearing, lastTurn, lastBack = {}, nil, nil, -100, -100
    local radius = math.max(a.r or 0, 10)
    for _ = 1, budget do
        if pos[3] == tci and Dist(pos[1], pos[2], tx, ty) <= radius then res.arrived = true break end
        Nav.Update(view)
        target = Nav.Target()
        local plan = T.Plan(a)
        -- Regel 1 am Ziel der Etappe: Flugmeister nur, wenn bekannt; Hafen nur der eigenen Fraktion
        for _, leg in ipairs(plan or {}) do
            if leg.kind == "goto" and leg.point and not leg.done then
                if leg.icon == "fly" then
                    local id = NearestNode(leg.point.x, leg.point.y, leg.point.ci, 20)
                    if id and not ns.cdb.taxiIds[id] then Violation("Flugmeister unbekannt: " .. flights[id].n) end
                elseif T.ferry and EnemyDock(T.ferry.t) then
                    Violation("Hafen der Gegenfraktion: " .. tostring(T.ferry.t.m) .. " -> " .. tostring(T.ferry.t.destName))
                end
                break
            end
        end
        if not target then
            -- Wartephase: Flug, Schiff, Ruhestein
            local leg
            for _, l in ipairs(plan or {}) do if not l.done and l.kind == "ride" then leg = l break end end
            if leg and leg.icon == "home" then
                local hb
                for nid, n in pairs(flights) do
                    if bind and n.n:sub(1, #bind + 1) == bind .. "," then hb = nid break end
                end
                if not hb then Violation("Ruhestein ohne Ort") break end
                Trace("    t=%.0f Ruhestein -> %s", res.time, flights[hb].n)
                pos[1], pos[2], pos[3] = flights[hb].x, flights[hb].y, flights[hb].ci
                hearthUntil = clock + 3600
                res.time, clock = res.time + 20, clock + 20
                res.rides[#res.rides + 1] = "hs"
                lastBearing = nil
                T.knowledge = T.knowledge + 1
            elseif leg and leg.icon == "fly" and T.flyTargetId then
                local fromId = NearestNode(pos[1], pos[2], pos[3], 25)
                if not fromId or not ns.cdb.taxiIds[fromId] then Violation("Flug ohne bekannten Flugmeister am Ort") break end
                Fly(res, fromId)
                lastBearing = nil
            elseif leg and T.ferry then
                -- Fahrt mit der Fähre, die der Planer gewählt hat; ohne Gegenhafen in den Daten wie der Planer:
                -- Mitte der Zielzone (grob, Zonen-Prozent)
                local f = T.ferry
                local ax, ay, aci
                if f.arrival then
                    ax, ay, aci = f.arrival.x, f.arrival.y, f.arrival.ci
                else
                    ax, ay, aci = S.WorldPoint({ m = f.t.dest, x = 50, y = 50 })
                    res.noArrival = true
                end
                -- Hafen nur in Zonen-Prozent oder Ankunft in der Zonenmitte: rechnet der Testaufbau nur grob um
                if not f.arrival or not f.t.w or (f.arrival and not f.arrival.t.w) then res.rough = true end
                Trace("    t=%.0f Fahrt %s -> %s%s", res.time, tostring(f.t.kind), tostring(f.t.destName),
                    f.arrival and "" or " (ohne Gegenhafen)")
                pos[1], pos[2], pos[3] = ax, ay, aci
                res.time, clock = res.time + 180, clock + 180
                res.rides[#res.rides + 1] = f.t.kind
                lastBearing = nil
            else
                Violation("kein Ziel und keine Überfahrt")
                for _, l in ipairs(plan or {}) do
                    Trace("    Etappe %s %s %s done=%s", tostring(l.kind), tostring(l.icon), tostring(l.text), tostring(l.done))
                end
                break
            end
        else
            local fromId = T.flyTargetId and NearestNode(pos[1], pos[2], pos[3], T.FLIGHT_RADIUS)
            if fromId and fromId ~= T.flyTargetId and ns.cdb.taxiIds[fromId] then
                Fly(res, fromId)
                lastBearing = nil
            else
                if target.ci ~= pos[3] then Violation("Ziel auf anderem Kontinent") break end
                -- Rücksprung: neues Ziel hinter dem Spieler (an einer schon passierten Stelle)
                local counted = false
                if lastTarget and Dist(lastTarget.x, lastTarget.y, target.x, target.y) > 1
                    and Dist(pos[1], pos[2], target.x, target.y) > 10 then
                    for i = 1, #passed - 3 do
                        local p = passed[i]
                        if Dist(p.x, p.y, target.x, target.y) <= 10 then
                            if res.time - lastBack > 5 then res.revisits, counted = res.revisits + 1, true end
                            lastBack = res.time
                            break
                        end
                    end
                end
                lastTarget = { x = target.x, y = target.y }
                passed[#passed + 1] = { x = pos[1], y = pos[2] }
                local d = Dist(pos[1], pos[2], target.x, target.y)
                local turned = false
                if d > 1 then
                    local bearing = math.atan(target.y - pos[2], target.x - pos[1])
                    if lastBearing then
                        local diff = math.abs(bearing - lastBearing) % (2 * math.pi)
                        if diff > math.pi then diff = 2 * math.pi - diff end
                        if diff > math.rad(120) then
                            turned = true
                            if res.time - lastTurn > 5 then res.turns = res.turns + 1 end
                            lastTurn = res.time
                        end
                    end
                    lastBearing = bearing
                end
                Trace("    t=%.0f pos %.0f,%.0f -> Ziel %.0f,%.0f%s%s", res.time, pos[1], pos[2], target.x, target.y,
                    counted and "  RÜCKSPRUNG" or "", turned and "  KEHRTWENDE" or "")
                local step = math.min(speed, d)
                if d > 0 then
                    pos[1] = pos[1] + (target.x - pos[1]) / d * step
                    pos[2] = pos[2] + (target.y - pos[2]) / d * step
                end
                res.time, clock = res.time + 1, clock + 1
            end
        end
    end
    return res
end

-------------------------------------------------------------------------------
-- Routen abspielen. Je Routenkette (Startroute, dann Folgerouten über nx) ein neuer Charakter: Flugpunkte lernt
-- er nur an fp-Schritten, den Ruhestein bindet er an home-Schritten, er steht immer am letzten Arbeitsziel.
-------------------------------------------------------------------------------
local WORK = { accept = true, turnin = true, complete = true, collect = true, fp = true, home = true, train = true }
local player = S.Player()
local own, byId, isNext = {}, {}, {}
for _, r in ipairs(ns.routes) do
    if r.k == "route" and r.f ~= ENEMY and R.Allowed(r, player) then own[#own + 1] = r; byId[r.id] = r end
end
for _, r in ipairs(own) do
    for _, nx in ipairs(r.nx or {}) do if byId[nx.id] then isNext[nx.id] = true end end
end
table.sort(own, function(a, b) if (a.lo or 0) ~= (b.lo or 0) then return (a.lo or 0) < (b.lo or 0) end return a.n < b.n end)
-- Ketten: jede Route ohne Vorgänger startet eine; Folge über die erste passende nx; jede Route höchstens einmal
local chains, used = {}, {}
local function Follow(start)
    local chain, r = {}, start
    while r and not used[r.id] do
        used[r.id] = true
        chain[#chain + 1] = r
        local nextR
        for _, nx in ipairs(r.nx or {}) do
            if byId[nx.id] and ns.Cond.Eval(nx.c, player) and not used[nx.id] then nextR = byId[nx.id] break end
        end
        r = nextR
    end
    return chain
end
for _, r in ipairs(own) do if not isNext[r.id] then chains[#chains + 1] = Follow(r) end end
for _, r in ipairs(own) do if not used[r.id] then chains[#chains + 1] = Follow(r) end end

local stats = { routes = 0, transitions = 0, measured = 0, arrived = 0, stuck = 0, rough = 0, revisits = 0, revisitTransitions = 0,
    turns = 0, turnTransitions = 0, violations = 0, timeChecked = 0, timeOff = 0, skippedZone = 0, noArrival = 0,
    rides = {}, sourceUnknownFly = 0 }
local kinds = {}
local worst = {}
for _, chain in ipairs(chains) do
    ns.cdb.taxi, ns.cdb.taxiIds, bind, hearthUntil = {}, {}, nil, -1
    local prev
    for _, r in ipairs(chain) do
        if not ONLY or r.n:find(ONLY, 1, true) then
            stats.routes = stats.routes + 1
            level = r.lo or 1
            player = S.Player()
            for si, s in ipairs(r.s) do
                if ns.Cond.Eval(s.c, player) then
                    local gt, work = nil, false
                    for _, a in ipairs(s.a) do
                        if ns.Cond.Eval(a.c, player) then
                            if a[1] == "goto" and not gt then gt = a end
                            if WORK[a[1]] then work = true end
                            -- Quelle verlangt einen Flug zu einem Punkt, den ihr Weg (fp-Schritte) nicht gelehrt hat
                            if a[1] == "fly" and a.to then
                                local any, known = false, false
                                for id in pairs(NodesNamed(a.to)) do any = true; if ns.cdb.taxiIds[id] then known = true end end
                                if any and not known then stats.sourceUnknownFly = stats.sourceUnknownFly + 1 end
                            end
                            if a[1] == "fp" and a.to then for id in pairs(NodesNamed(a.to)) do Learn(id) end end
                            if a[1] == "home" and a.place then bind = a.place end
                        end
                    end
                    if gt and work then
                        if not gt.w then
                            stats.skippedZone = stats.skippedZone + 1
                        else
                            if prev then
                                stats.transitions = stats.transitions + 1
                                local direct = prev.ci == gt.ci and Dist(prev.x, prev.y, gt.x, gt.y) or nil
                                if not direct or direct > 30 then
                                    stats.measured = stats.measured + 1
                                    pos[1], pos[2], pos[3] = prev.x, prev.y, prev.ci
                                    local budget = direct and math.max(240, math.floor(direct * 1.3 / speed * 3)) or 1800
                                    tracing = TRACE == (r.n .. "#" .. si)
                                    Trace("TRACE %s#%d von %.0f,%.0f nach %.0f,%.0f", r.n, si, prev.x, prev.y, gt.x, gt.y)
                                    local res = Walk(gt, budget)
                                    if res.rough then
                                        stats.rough = stats.rough + 1 -- nicht messbar: Fähre mit grob umgerechnetem Hafen
                                    elseif res.arrived then
                                        stats.arrived = stats.arrived + 1
                                    else
                                        stats.stuck = stats.stuck + 1
                                    end
                                    if res.revisits > 0 then
                                        stats.revisits = stats.revisits + res.revisits
                                        stats.revisitTransitions = stats.revisitTransitions + 1
                                    end
                                    if res.turns > 0 then
                                        stats.turns = stats.turns + res.turns
                                        stats.turnTransitions = stats.turnTransitions + 1
                                    end
                                    if res.noArrival then stats.noArrival = stats.noArrival + 1 end
                                    stats.violations = stats.violations + #res.violations
                                    for _, v in ipairs(res.violations) do
                                        local kind = v:match("^[^:]+")
                                        kinds[kind] = (kinds[kind] or 0) + 1
                                    end
                                    for _, k in ipairs(res.rides) do stats.rides[k] = (stats.rides[k] or 0) + 1 end
                                    local off
                                    if res.arrived and res.est and res.est > 30 and #res.rides == 0 then
                                        stats.timeChecked = stats.timeChecked + 1
                                        off = math.abs(res.time - res.est) / res.est
                                        if off > 0.2 then stats.timeOff = stats.timeOff + 1 end
                                    end
                                    local score = ((res.arrived or res.rough) and 0 or 1000) + res.turns * 20 + res.revisits * 10
                                        + #res.violations * 100 + (off or 0)
                                    if score > 0.2 then
                                        worst[#worst + 1] = { score = score, text = ("%s #%d: %s, %.0fs%s, Kehrtwenden %d, Rücksprünge %d%s%s"):format(
                                            r.n, si, res.arrived and "angekommen" or "NICHT angekommen", res.time,
                                            res.est and (" (Anzeige " .. math.floor(res.est) .. "s)") or "", res.turns, res.revisits,
                                            #res.rides > 0 and (", " .. table.concat(res.rides, "+")) or "",
                                            #res.violations > 0 and (", " .. table.concat(res.violations, "; ")) or "") }
                                    end
                                end
                            end
                            prev = { x = gt.x, y = gt.y, ci = gt.ci }
                        end
                    end
                end
            end
        end
    end
end

local function pct(a, b) return b > 0 and ("%.1f %%"):format(a * 100 / b) or "-" end
local function line(fmt, ...) io.write(fmt:format(...), NL) end
line("Reise-Simulator %s: %d Ketten, %d Routen, %d Übergänge, %d gemessen (%d Arbeitsziele nur mit Zonen-Koordinaten übersprungen)",
    FACTION, #chains, stats.routes, stats.transitions, stats.measured, stats.skippedZone)
line("  Ankunft:            %d von %d (%s), hängengeblieben %d, nicht messbar (Fähre mit grobem Hafen) %d",
    stats.arrived, stats.measured - stats.rough, pct(stats.arrived, stats.measured - stats.rough), stats.stuck, stats.rough)
line("  Kehrtwenden >120°:  %d Übergänge, %d Ereignisse", stats.turnTransitions, stats.turns)
line("  Rücksprünge:        %d Übergänge, %d Rücksprünge (Ziel hinter dem Spieler)", stats.revisitTransitions, stats.revisits)
line("  Zeit > 20 %% daneben: %d von %d geprüften Fußwegen (%s)", stats.timeOff, stats.timeChecked, pct(stats.timeOff, stats.timeChecked))
local kl = {}
for k, n in pairs(kinds) do kl[#kl + 1] = k .. " " .. n end
table.sort(kl)
line("  Regelverstöße:      %d%s", stats.violations, #kl > 0 and (" (" .. table.concat(kl, ", ") .. ")") or "")
local rl = {}
for k, n in pairs(stats.rides) do rl[#rl + 1] = k .. " " .. n end
table.sort(rl)
line("  Reisemittel:        %s; Fähren ohne Gegenhafen in den Daten: %d", #rl > 0 and table.concat(rl, ", ") or "-", stats.noArrival)
line("  Quelle verlangt Flug zu einem Punkt ohne fp-Schritt davor: %d", stats.sourceUnknownFly)
table.sort(worst, function(a, b) return a.score > b.score end)
if REPORT > 0 then
    line("Auffälligste Übergänge (%d von %d):", math.min(REPORT, #worst), #worst)
    for i = 1, math.min(REPORT, #worst) do io.write("  " .. worst[i].text .. NL) end
end

-------------------------------------------------------------------------------
-- Feste Szenarien aus den Screenshots (Konzept 4.2). Szenarien 3-5 prüfen test-paths (Delle) und test-ui
-- (Wailing Caverns, Stormwind).
-------------------------------------------------------------------------------
local fails = 0
local function check(label, ok, detail)
    if not ok then fails = fails + 1 end
    io.write(("%-72s %s%s"):format(label, ok and "OK" or "FEHLER", detail and ("  " .. detail) or ""), NL)
end

-- Pflichten des Pfeils (Konzept 3.5 und 11, Phase 5): gelten für jede vollständige Messung (ohne --only)
if not ONLY then
    check("Pfeil: jedes messbare Arbeitsziel erreicht", stats.stuck == 0, stats.stuck .. " hängengeblieben")
    check("Pfeil: kein Vor und Zurück (Kehrtwenden, Rücksprünge)", stats.turns == 0 and stats.revisits == 0,
        ("%d Kehrtwenden, %d Rücksprünge"):format(stats.turns, stats.revisits))
    check("Pfeil: keine Regelverstöße (Flugmeister, Hafen der Gegenfraktion)", stats.violations == 0,
        stats.violations .. " Verstöße")
    -- Zeit: die Anzeige rechnet unterwegs neu; Abweichungen entstehen, wenn ein kürzerer Weg auftaucht
    check("Pfeil: Zeitanzeige bei höchstens 2 % der Fußwege mehr als 20 % daneben",
        stats.timeChecked == 0 or stats.timeOff / stats.timeChecked <= 0.02, pct(stats.timeOff, stats.timeChecked))
end
local function Scenario(known, from, a, bindTo)
    ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
    for _, id in ipairs(known) do Learn(id) end
    bind, hearthUntil, level = bindTo, clock + 3600, 30
    player = S.Player()
    pos[1], pos[2], pos[3] = from[1], from[2], from[3]
    return Walk(a, 4000)
end
if FACTION == "A" then
    -- 1. Southshore (Hillsbrad) zu Thundris Windweaver in Auberdine (Screenshot 2026-11-23). Zwei echte Wege: Boot ab
    -- Southshore (nur eine Quelldatei, Ankunft geschätzt, deshalb mit Aufschlag) oder Flug nach Menethil und Boot.
    -- 1a: erste Fähre ist das Boot nach Darkshore an einem der beiden Stege. 1b: höchstens 400 s (zu Fuß zum
    -- Hafen von Menethil waren es vor Phase 2 680 s).
    local r1 = Scenario({ 2, 6, 7, 14 }, { -515.48, -711.48, 0 },
        { "goto", m = 1439, ci = 1, w = true, x = 492.3, y = 6580.9 }, "Southshore")
    local dockLeg
    for _, leg in ipairs(r1.legs or {}) do if leg.kind == "goto" and leg.icon == "boat" then dockLeg = leg break end end
    local boat = false
    for _, k in ipairs(r1.rides) do if k == "boat" then boat = true end end
    local dockX = dockLeg and dockLeg.point and dockLeg.point.x
    local dockY = dockLeg and dockLeg.point and dockLeg.point.y
    local atDock = dockX and (Dist(dockX, dockY, -551.6, -1087.0) <= 60 or Dist(dockX, dockY, -578, -3723) <= 60)
    check("Szenario 1a: Steg in Southshore oder Menethil, Boot nach Darkshore, angekommen",
        r1.arrived and boat and #r1.violations == 0 and r1.ferry and r1.ferry.t.dest == 1439 and r1.ferry.t.kind == "boat"
            and atDock,
        ("%s, %s, %.0fs, Steg %s"):format(r1.arrived and "angekommen" or "nicht angekommen", table.concat(r1.rides, "+"),
            r1.time, dockX and ("%.0f,%.0f"):format(dockX, dockY) or "keiner"))
    check("Szenario 1b: höchstens 400 s", r1.arrived and r1.time <= 400, ("%.0fs"):format(r1.time))
    -- 2. Auberdine ohne Flugpunkt Stonetalon zu Keeper Albagorm: genau ein Flug nach Astranaar (28), dann zu Fuß
    local r2 = Scenario({ 26, 27, 28 }, { 557.67, 6341.38, 1 },
        { "goto", m = 1442, ci = 1, w = true, x = 1433.97, y = 2652.91 }, "Auberdine")
    check("Szenario 2: Auberdine ohne Stonetalon -> ein Flug nach Astranaar, dann zu Fuß, angekommen",
        r2.arrived and #r2.rides == 1 and r2.flyTo[1] == 28 and #r2.violations == 0,
        ("%s, Reise %s, %.0fs"):format(r2.arrived and "angekommen" or "nicht angekommen",
            table.concat(r2.rides, "+"), r2.time))

    -- Planer-Regeln aus der Code-Prüfung 2026-11-23 (Pläne direkt, ohne Laufen)
    local function Plan(known, from, a, bindTo)
        ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
        for _, id in ipairs(known) do Learn(id) end
        bind, hearthUntil = bindTo, -1
        pos[1], pos[2], pos[3] = from[1], from[2], from[3]
        clock = clock + 5 -- kein gemerkter Plan
        return T.Plan(a)
    end
    local function Uses(legs, icon)
        for _, l in ipairs(legs or {}) do if l.icon == icon then return true end end
        return false
    end
    -- 3. Option "Flüge und Ruhestein vorschlagen" aus: kein Ruhestein (Hillsbrad, gebunden in Menethil, Ziel Stormwind)
    ns.db.travel.flights = false
    local p3 = Plan({ 7, 14, 2 }, { -515.48, -711.48, 0 }, { "goto", m = 1453, ci = 0, w = true, x = 489.7, y = -8840.6 },
        "Menethil Harbor")
    ns.db.travel.flights = true
    check("Szenario 3: Option Flüge/Ruhestein aus -> kein Ruhestein, kein Flug",
        not Uses(p3, "home") and not Uses(p3, "fly"), p3 and (#p3 .. " Etappen") or "kein Plan")
    -- 4. Ruhestein auf einen anderen Kontinent: kein Flugziel auf dem fremden Kontinent (Gadgetzan, gebunden in
    -- Stormwind, Ziel Light's Hope Chapel)
    local p4 = Plan({ 39, 2, 6, 67 }, { -3734.59, -7223.97, 1 }, { "goto", m = 1423, ci = 0, w = true, x = -5340.8, y = 2271.1 },
        "Stormwind")
    local flyCi = T.flyTargetId and flights[T.flyTargetId] and flights[T.flyTargetId].ci
    check("Szenario 4: Ruhestein auf anderen Kontinent, dann Flug -> kein Flugziel auf dem fremden Kontinent",
        Uses(p4, "home") and Uses(p4, "fly") and (flyCi == nil or flyCi == pos[3]), ("Flugziel %s auf Kontinent %s, du auf %s"):format(tostring(T.flyTarget),
            tostring(flyCi), tostring(pos[3])))
    -- 5. Am Steg in Menethil, Schiff legt ab, das Ziel springt weiter (anderer Punkt in Darkshore): Steg bleibt erledigt
    local p5 = Plan({}, { -578.16, -3723.39, 0 }, { "goto", m = 1439, ci = 1, w = true, x = 492.3, y = 6580.9 })
    local dock5 = p5 and p5[1] and p5[1].point
    if dock5 then pos[1], pos[2] = dock5.x, dock5.y end
    clock = clock + 5
    T.Plan({ "goto", m = 1439, ci = 1, w = true, x = 492.3, y = 6580.9 })
    pos[1], pos[2] = pos[1] + 40, pos[2] + 20
    clock = clock + 5
    local p5b = T.Plan({ "goto", m = 1439, ci = 1, w = true, x = 600, y = 6400 })
    check("Szenario 5: Ziel wechselt auf dem Schiff -> Steg bleibt erledigt, kein Pfeil zurück",
        p5b and p5b[1].kind == "goto" and p5b[1].done == true and T.ArrowTarget(p5b) == nil,
        p5b and (p5b[1].text .. " erledigt " .. tostring(p5b[1].done)) or "kein Plan")
    T.dockReached = nil
end
if FACTION == "H" then
    -- H1. Untoter am Zeppelinturm in Tirisfal, Ziel in Durotar: Zeppelin nach Durotar (Phase 4: Rückweg aus dem
    -- Einzelfund ergänzt, Hafen auf den Turm gelegt); kein Hafen der Allianz
    local h1 = Scenario({}, { 236.7, 2056.7, 0 }, { "goto", m = 1411, ci = 1, w = true, x = -4600, y = 1400 }, nil)
    check("Szenario H1: Tirisfal -> Durotar mit dem Zeppelin, angekommen, ohne Regelverstoß",
        h1.arrived and h1.ferry and h1.ferry.t.kind == "zeppelin" and h1.ferry.t.dest == 1411 and #h1.violations == 0,
        ("%s, %s, %.0fs%s"):format(h1.arrived and "angekommen" or "nicht angekommen", table.concat(h1.rides, "+"), h1.time,
            #h1.violations > 0 and (", " .. table.concat(h1.violations, "; ")) or ""))
end
print = realPrint
os.exit(fails == 0 and 0 or 1)
