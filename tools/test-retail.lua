-- Rauchtest der Ultima-Engine gegen die Retail-Routendaten (data/retail/): laedt die Routen,
-- prueft ihr Schema, die Wegpunkt-Handlungen, die Routenwahl und die Schritt-Auswertung.
-- Aufruf aus dem Projektordner: lua tools/test-retail.lua
-- Aufbau wie tools/test-engine.lua, aber Retail: WOW_PROJECT_ID wird vor dem Laden von
-- src/Core.lua auf den Mainline-Wert gesetzt, damit sich die Engine als RETAIL erkennt.
_G.WOW_PROJECT_ID = 1
_G.WOW_PROJECT_MAINLINE = 1

local ns = {}
local function load(path) assert(loadfile(path))("UltimaLevelingXP", ns) end

local fails, checks = 0, 0
local function oneLine(text) return (tostring(text):gsub("%s*\n.*$", ""):gsub("\n", " ")) end
local function check(text, ok, detail)
    checks = checks + 1
    if not ok then fails = fails + 1 end
    io.write((ok and "OK " or "FEHLER ") .. text
        .. (detail ~= nil and detail ~= "" and (" (" .. oneLine(detail) .. ")") or "") .. "\n")
end
local function finish()
    io.write(fails == 0 and ("Alle " .. checks .. " Pruefungen OK\n") or (fails .. " Pruefungen fehlgeschlagen\n"))
    os.exit(fails == 0 and 0 or 1)
end

-- Engine laden; ohne sie ist kein weiterer Test moeglich.
local engineOk, engineErr = pcall(function()
    for _, f in ipairs({ "src/Core.lua", "src/Locale/Locale.lua", "src/Locale/enUS.lua", "src/Locale/deDE.lua",
        "src/Engine/Conditions.lua", "src/Engine/State.lua", "src/Engine/Progress.lua",
        "src/Engine/Text.lua", "src/Engine/Runner.lua" }) do
        load(f)
    end
end)
check("Engine geladen (RETAIL erkannt)", engineOk and ns.RETAIL == true,
    engineOk and ("GAME=" .. tostring(ns.GAME)) or engineErr)
if not engineOk or not ns.Runner or not ns.Progress then finish() end

ns.InitDB({ lang = "deDE", langChosen = true }, {})
local S, R, P = ns.State, ns.Runner, ns.Progress

-------------------------------------------------------------------------------
-- Simulierte Spielwelt wie in test-engine.lua: leere Welt, der Testcharakter wird gesetzt.
-------------------------------------------------------------------------------
local player = { race = "Human", class = "WARRIOR", faction = "Alliance", level = 80,
    game = "RETAIL", sex = 2, locale = "enUS", hc = false }
local function SetChar(race, faction, level)
    player.race, player.faction, player.level = race, faction, level
end
local function ResetCdb()
    if ns.cdb then
        ns.cdb.route, ns.cdb.returnRoute = nil, nil
        ns.cdb.pointer, ns.cdb.manual, ns.cdb.marks = {}, {}, {}
        ns.cdb.open, ns.cdb.back, ns.cdb.unavail = {}, {}, {}
        ns.cdb.comp, ns.cdb.carry = {}, {}
    end
    ns.questsReady = true
end
S.Player = function() return player end
S.Level = function() return player.level end
S.XP = function() return 0, 1000 end
S.OnQuest = function() return false end
S.TurnedIn = function() return false end
S.QuestComplete = function() return false end
S.Objective = function() return nil end
S.HasOpenObjectives = function() return false end
S.QuestTitle = function(q) return "Quest " .. tostring(q) end
S.ItemCount = function() return 0 end
S.ItemOwned = function() return 0 end
S.ItemName = function(i) return "Item " .. tostring(i) end
S.KnowsSpell = function() return false end
S.SkillLevel = function() return nil end
S.SpellName = function(sp) return "Spell " .. tostring(sp) end
S.Aura = function() return false end
S.Reputation = function() return nil end
S.Money = function() return 0 end
S.Cooldown = function() return nil end
S.Now = function() return 0 end
S.HasMap = function() return false end
S.ZoneText = function() return "" end
S.SubzoneText = function() return "" end
S.AreaName = function(area) return "Area " .. tostring(area) end
S.MapName = function(m) return "Map " .. tostring(m) end
S.InMap = function() return false end
S.BoundTo = function() return false end
S.BoundToName = function() return false end
S.BindLocation = function() return nil end
S.Distance = function() return 999 end

-------------------------------------------------------------------------------
-- 1. Retail-Routendaten laden und Schema pruefen
-------------------------------------------------------------------------------
local loadDetail, loadedFiles = {}, 0
for _, f in ipairs({ "data/retail/Routes_A.lua", "data/retail/Routes_H.lua", "data/retail/Routes_B.lua" }) do
    local before = type(UltimaRouteData) == "table" and #UltimaRouteData or 0
    local fn, fnErr = loadfile(f)
    local ok, err = false, fnErr
    if fn then ok, err = pcall(fn) end
    local added = type(UltimaRouteData) == "table" and #UltimaRouteData - before or 0
    if ok and added > 0 then loadedFiles = loadedFiles + 1 end
    loadDetail[#loadDetail + 1] = f .. ": " .. (ok and (added .. " Routen") or ("FEHLER " .. oneLine(err)))
end
check("Alle drei Retail-Routendateien geladen", loadedFiles == 3, table.concat(loadDetail, ", "))

local routes = type(UltimaRouteData) == "table" and UltimaRouteData or {}
ns.routes = routes
if R.Reindex then R.Reindex() end

check("Anzahl Routen ueber 80", #routes > 80, #routes .. " Routen")

do
    local bad, examples = 0, {}
    for _, r in ipairs(routes) do
        local ok = type(r) == "table"
            and type(r.id) == "string" and r.id ~= ""
            and type(r.n) == "string" and r.n ~= ""
            and (r.f == "A" or r.f == "H" or r.f == "B")
            and type(r.k) == "string" and r.k ~= ""
            and type(r.s) == "table"
        if not ok then
            bad = bad + 1
            if #examples < 3 then
                examples[#examples + 1] = tostring(type(r) == "table" and (r.id or r.n) or type(r))
            end
        end
    end
    check("Jede Route hat id, n, f in {A,H,B}, k und s (Liste)", #routes > 0 and bad == 0,
        bad .. " fehlerhaft" .. (#examples > 0 and ", z. B. " .. table.concat(examples, ", ") or ""))
end

-------------------------------------------------------------------------------
-- 2. Jede goto-Handlung: Zahl m (uiMapID) und x,y in 0..100
-------------------------------------------------------------------------------
do
    local total, bad, examples = 0, 0, {}
    for _, r in ipairs(routes) do
        for si, s in ipairs(type(r) == "table" and type(r.s) == "table" and r.s or {}) do
            for _, a in ipairs(type(s) == "table" and type(s.a) == "table" and s.a or {}) do
                if type(a) == "table" and a[1] == "goto" then
                    total = total + 1
                    local ok = type(a.m) == "number"
                        and type(a.x) == "number" and a.x >= 0 and a.x <= 100
                        and type(a.y) == "number" and a.y >= 0 and a.y <= 100
                    if not ok then
                        bad = bad + 1
                        if #examples < 3 then
                            examples[#examples + 1] = ("%s Schritt %d (m=%s, x=%s, y=%s)"):format(
                                tostring(r.id), si, tostring(a.m), tostring(a.x), tostring(a.y))
                        end
                    end
                end
            end
        end
    end
    check("Jede goto-Handlung hat Zahl m und x,y in 0..100", total > 0 and bad == 0,
        ("%d goto-Handlungen, %d fehlerhaft%s"):format(total, bad,
            #examples > 0 and ", z. B. " .. table.concat(examples, "; ") or ""))
end

-------------------------------------------------------------------------------
-- 3. Routenwahl: je ein Testcharakter (Krieger) findet eine Route im Levelbereich
-------------------------------------------------------------------------------
for _, probe in ipairs({
    { label = "Allianz Mensch Krieger Level 10", race = "Human", faction = "Alliance", level = 10 },
    { label = "Horde Ork Krieger Level 10", race = "Orc", faction = "Horde", level = 10 },
    { label = "Allianz Level 75", race = "Human", faction = "Alliance", level = 75, head = "ba) DF Alliance Intro Midnight" },
    { label = "Horde Level 45", race = "Orc", faction = "Horde", level = 45, head = "b1) BfA Intro" },
    { label = "Horde Level 85", race = "Orc", faction = "Horde", level = 85, head = "caa) Midnight Intro" },
    { label = "Allianz Level 90", race = "Human", faction = "Alliance", level = 90, head = "caa) Midnight Intro" },
    { label = "Horde Level 90", race = "Orc", faction = "Horde", level = 90, head = "caa) Midnight Intro" },
}) do
    SetChar(probe.race, probe.faction, probe.level)
    ResetCdb()
    local ok, found = pcall(R.FindRoute, player, "route")
    if not ok then
        check("Routenwahl " .. probe.label, false, found)
    else
        local inRange = found ~= nil and type(found.lo) == "number" and type(found.hi) == "number"
            and found.lo <= probe.level and probe.level <= found.hi
        check("Routenwahl " .. probe.label .. ": Route mit lo <= Level <= hi", inRange,
            found and (tostring(found.id) .. " (" .. tostring(found.lo) .. "-" .. tostring(found.hi) .. ")")
                or "keine Route gefunden")
        -- Kettenkopf: neue Figur ohne Fortschritt beginnt das Band am Anfang der Kette, nicht mitten drin
        if probe.head then
            local id = found and tostring(found.id) or ""
            check("Routenwahl " .. probe.label .. ": Kettenanfang " .. probe.head,
                id:find(probe.head, 1, true) ~= nil, id)
        end
    end
end

-------------------------------------------------------------------------------
-- 4. Engine-Auswertung je Route und Schritt ohne Lua-Fehler (Level 80, beide Fraktionen).
--    Wie in test-engine.lua ueber Progress.Applies/Actions je Schritt (Kern von Runner.Evaluate).
-------------------------------------------------------------------------------
for _, probe in ipairs({
    { label = "Allianz", race = "Human", faction = "Alliance" },
    { label = "Horde", race = "Orc", faction = "Horde" },
}) do
    SetChar(probe.race, probe.faction, 80)
    ResetCdb()
    local steps, bad, firstErr = 0, 0, nil
    for _, r in ipairs(routes) do
        for si, s in ipairs(type(r) == "table" and type(r.s) == "table" and r.s or {}) do
            steps = steps + 1
            local ok, err = pcall(function()
                P.Applies(s, player)
                P.Actions(s, player)
            end)
            if not ok then
                bad = bad + 1
                if not firstErr then
                    firstErr = ("%s Schritt %d: %s"):format(tostring(r.id), si, oneLine(err))
                end
            end
        end
    end
    check("Schritt-Auswertung Level 80 " .. probe.label .. " ohne Lua-Fehler",
        #routes > 0 and bad == 0,
        ("%d Routen, %d Schritte, %d Fehler%s"):format(#routes, steps, bad,
            firstErr and (", erster: " .. firstErr) or ""))
end

-------------------------------------------------------------------------------
-- 5. Jede nx-Folge-Route existiert in den Daten (FEHLER nur wenn mehr als 5 % fehlen)
-------------------------------------------------------------------------------
do
    local known = {}
    for _, r in ipairs(routes) do
        if type(r) == "table" and type(r.id) == "string" then known[r.id] = true end
    end
    local total, missing, examples = 0, 0, {}
    for _, r in ipairs(routes) do
        for _, ref in ipairs(type(r) == "table" and type(r.nx) == "table" and r.nx or {}) do
            total = total + 1
            if not (type(ref) == "table" and known[ref.id]) then
                missing = missing + 1
                if #examples < 3 then
                    examples[#examples + 1] = tostring(r.id) .. " -> " .. tostring(ref and ref.id)
                end
            end
        end
    end
    local pct = total > 0 and missing * 100 / total or 0
    check("nx-Folge-Routen existieren in den Daten (FEHLER erst ab >5 % fehlend)", pct <= 5,
        ("%d von %d Verweisen fehlen (%.1f%%)%s"):format(missing, total, pct,
            #examples > 0 and ", z. B. " .. table.concat(examples, "; ") or ""))
end

finish()
