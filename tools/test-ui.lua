-- Stub-Test der Oberflaeche mit echten Allianz-Daten: Laden, Routenwahl, Panel, Chips, Pfeil, Befehle.
-- Aufruf aus dem Projektordner: lua tools/test-ui.lua
-- Geschaetzte Breite eines Textes in Pixeln (fuer die Ueberlappungs-Pruefung aller Sprachen)
function TextWidthEstimate(text, size)
  if type(text) ~= "string" then return 0 end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
  local w = 0
  for _, cp in utf8.codes(text) do w = w + ((cp >= 0x1100) and 1.0 or 0.56) end
  return w * size
end
local function P(name) local o = { _n = name }
  return setmetatable(o, { __index = function(_, k)
    if k:match("^[%l_]") then return nil end
    if k == "SetScript" then return function(s, ev, fn) s["_" .. ev] = fn end end
    if k == "Show" then return function(s) s._shown = true end end
    if k == "Hide" then return function(s) s._shown = false end end
    if k == "IsShown" then return function(s) return s._shown == true end end
    if k == "SetShown" then return function(s, v) s._shown = v and true or false end end
    if k == "SetText" then return function(s, v) s._text = v end end
    if k == "SetHeight" then return function(s, v) s._h = v end end
    if k == "SetAlpha" then return function(s, v) s._alpha = v end end
    if k == "SetValue" then return function(s, v) s._value = v end end
    if k == "SetRotation" then return function(s, v) s._rot = v end end
    if k == "GetStringHeight" then return function() return 14 end end
    if k == "GetStringWidth" then return function() return 40 end end
    if k == "GetEffectiveScale" then return function() return 1 end end
    if k == "GetFrameLevel" then return function() return 1 end end
    if k == "SetAttribute" then return function(s, key, v) s._attr = s._attr or {}; s._attr[key] = v end end
    if k == "GetWidth" then return function() return 356 end end
    if k == "GetPoint" then return function() return "TOP", nil, "TOP", 0, 0 end end
    if k == "SetFont" then return function(s, path, size) s._font = path; s._size = size end end
    if k == "GetFont" then return function(s) return s._font, s._size or 12, "" end end
    if k == "SetWidth" then return function(s, v) s._width = v end end
    if k == "SetWordWrap" then return function(s, v) s._wrap = v end end
    if k == "GetText" then return function(s) return s._text end end
    -- Textbreite geschaetzt: Latein/Kyrillisch 0,56 em je Zeichen, Hangul/CJK 1 em; Farb- und Bildcodes zaehlen nicht
    if k == "GetUnboundedStringWidth" then return function(s) return TextWidthEstimate(s._text, s._size or 12) end end
    if k == "CreateFontString" or k == "CreateTexture" or k == "CreateAnimationGroup" or k == "CreateAnimation" then
      return function() return P(k) end end
    return function() end end }) end
local created = {}
CreateFrame = function(_, name) local f = P(name); f._shown = true; created[#created + 1] = f; if name then _G[name] = f end; return f end
GetPhysicalScreenSize = function() return 3440, 1440 end
UIParent = P("UIParent"); GameTooltip = P("GT"); GameTooltip_Hide = function() end
STANDARD_TEXT_FONT = "f"; SlashCmdList = {}
local timers = {}
C_Timer = { After = function(delay, fn) timers[#timers + 1] = { delay = delay, fn = fn } end, NewTicker = function() return { Cancel = function() end } end }
local function Run() local n = 0 while #timers > 0 and n < 100 do n = n + 1; table.remove(timers, 1).fn() end end
local out = {}; print = function(s) out[#out + 1] = tostring(s) end
UnitRace = function() return "Human", "Human" end; UnitClass = function() return "Paladin", "PALADIN" end
UnitFactionGroup = function() return "Alliance" end; UnitLevel = function() return 14 end; UnitSex = function() return 2 end
GetLocale = function() return "enUS" end; UnitXP = function() return 620 end; UnitXPMax = function() return 1000 end
GetXPExhaustion = function() return 300 end; GetMaxPlayerLevel = function() return 60 end
C_QuestLog = { IsOnQuest = function() return false end, IsQuestFlaggedCompleted = function() return false end,
  IsComplete = function() return false end, GetQuestObjectives = function() return nil end,
  GetTitleForQuestID = function(q) return "Quest " .. q end, GetNumQuestLogEntries = function() return 0 end }
C_Item = { GetItemCount = function() return 0 end, GetItemNameByID = function(i) return "Item " .. i end }
IsSpellKnown = function() return false end; C_Spell = { GetSpellName = function(s) return "Spell " .. s end }
GetRealZoneText = function() return "Westfall" end; GetSubZoneText = function() return "" end
C_Map = { GetAreaInfo = function() return nil end, GetMapInfo = function(m) return { name = "Map " .. m } end,
  GetBestMapForUnit = function() return 1436 end }
GetBindLocation = function() return "Goldshire" end
GetUnitSpeed = function() return 7 end; GetPlayerFacing = function() return 0 end
C_UnitAuras = { GetAuraDataBySpellName = function() return nil end }
IsResting = function() return false end; IsInGroup = function() return false end; IsInInstance = function() return false, "none" end
local testNow = 0
GetTime = function() return testNow end; UIErrorsFrame = { AddMessage = function() end }
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemInfo = function() return nil end }
InCombatLockdown = function() return false end; debugprofilestop = function() return 0 end
RegisterStateDriver = function(f, state, cond) f._driver = state .. ":" .. cond end
C_NamePlate = { GetNamePlates = function() return {} end, GetNamePlateForUnit = function() end }
C_AddOns = { IsAddOnLoaded = function() return false end,
  LoadAddOn = function(name)
    if name ~= "UltimaLevelingXP_A" then return false, "MISSING" end
    for _, f in ipairs({ "data/Routes_A.lua", "data/Routes_B.lua" }) do assert(loadfile(f))() end
    return true
  end }
local KALIMDOR = { [1411] = true, [1413] = true, [1438] = true, [1439] = true, [1445] = true, [1446] = true }
local playerPos = { 0, 0, 0 }
local HBD = { GetPlayerWorldPosition = function() return playerPos[1], playerPos[2], playerPos[3] end,
  GetWorldVector = function() return 1.0, 350 end,
  GetWorldDistance = function(_, _, ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end,
  -- Grobe Geografie: Zonenpunkte liegen nahe ihrer echten Weltlage (Stormwind, Wetlands, Darkshore)
  GetWorldCoordinatesFromZone = function(_, x, y, m)
    local base = ({ [1453] = { 1300, -8600 }, [1437] = { -600, -3800 }, [1439] = { 850, 6450 } })[m] or { m * 10, m * 10 }
    return base[1] + x * 100, base[2] + y * 100, KALIMDOR[m] and 1 or 0
  end }
local icons = {}
LibStub = function(name)
  if name == "HereBeDragons-2.0" then return HBD end
  if name == "LibDataBroker-1.1" then return { NewDataObject = function(_, n, o) icons.obj = o; return o end } end
  if name == "LibDBIcon-1.0" then return { Register = function(_, n) icons.name = n end, Show = function() icons.hidden = false end, Hide = function() icons.hidden = true end } end
end

assert(loadfile("data/Travel.lua"))(); assert(loadfile("data/Walk.lua"))()
-- Zonenübergänge: der Karten-Mock meldet immer Westfall und rechnet Zonen-Prozent grob um; mit echten Übergängen
-- rechnete der Planer hier Unsinn. Aus, außer im Block "Fußwege zwischen Zonen" (eigene Daten, echte nur gelesen).
local REAL_WALK = UltimaWalkData
UltimaWalkData = {}
assert(loadfile("data/Flights.lua"))()
local ns = {}
for _, f in ipairs({ "Core.lua", "Locale/Locale.lua", "Locale/enUS.lua", "Locale/deDE.lua", "Locale/frFR.lua", "Theme.lua", "Kit.lua", "Settings.lua", "Engine/Conditions.lua", "Engine/State.lua", "Engine/Progress.lua",
    "Engine/Text.lua", "Engine/Runner.lua", "Engine/Travel.lua", "Engine/Paths.lua", "Engine/Zones.lua", "Engine/Talents.lua", "Data/Extra.lua", "Live.lua",
    "Auto.lua", "Loot.lua", "QuestItems.lua", "Speed.lua", "UI/Bonus.lua", "UI/Panel.lua", "UI/Dungeons.lua", "UI/Navi.lua", "UI/Where.lua", "UI/Item.lua", "Assist.lua", "UI/Nav.lua", "UI/Arrow.lua",
    "UI/Minimap.lua", "UI/Plates.lua", "UI/Talents.lua", "UI/Options.lua", "UI/Welcome.lua", "UI/MaxLevel.lua", "Slash.lua" }) do
  assert(loadfile("src/" .. f))("UltimaLevelingXP", ns)
end
assert(loadfile("data/Talents.lua"))("UltimaLevelingXP", ns)
local function fire(event, ...) for _, f in ipairs(created) do if f._OnEvent then f._OnEvent(f, event, ...) end end end

local fails = 0
local function check(label, ok, detail)
  if not ok then fails = fails + 1 end
  io.write(("%-58s %s%s\n"):format(label, ok and "OK" or "FEHLER", detail and ("  " .. detail) or ""))
end

-- Oberflächen-Sprache Deutsch (Client englisch): die Prüfungen erwarten deutsche Texte
UltimaAccountDB = { lang = "deDE", langChosen = true }
fire("ADDON_LOADED", "UltimaLevelingXP")
check("Gespeicherte Daten angelegt", UltimaAccountDB and UltimaCharDB and ns.db.questPlates.dangerDiff == 5)
check("Panel, Pfeil und Minimap gebaut", UltimaPanel ~= nil and UltimaArrow ~= nil and icons.name == "UltimaLevelingXP")
fire("PLAYER_ENTERING_WORLD", true, false); Run()
check("Allianz-Routen nachgeladen", ns.routes and #ns.routes > 200, ns.routes and (#ns.routes .. " Routen"))
check("Globale Uebergabe wieder geleert", UltimaRouteData == nil)
-- H10: Bei offenen, noch nicht geladenen Zielen ist der Zustand unbekannt.
local getObjectives, isComplete = C_QuestLog.GetQuestObjectives, C_QuestLog.IsComplete
local readyBeforeObjectives, questLogAtBeforeObjectives = ns.questsReady, ns.questLogAt
ns.questsReady, ns.questLogAt = true, GetTime()
C_QuestLog.IsComplete = function() return false end
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = nil } } end
check("Questziel ohne Text: offener Zustand unbekannt", ns.State.HasOpenObjectives(1) == nil)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = "" } } end
check("Questziel mit leerem Text: offener Zustand unbekannt", ns.State.HasOpenObjectives(1) == nil)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = nil, numFulfilled = 1, numRequired = 3 } } end
check("Questziel-Zähler erkennen trotz fehlendem Text offene Ziele", ns.State.HasOpenObjectives(1) == true)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = nil, numFulfilled = 3, numRequired = 3 } } end
check("Erfüllte Questziel-Zähler behandeln das Ziel als erledigt", ns.State.HasOpenObjectives(1) == false)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = "Speak to the keeper", numFulfilled = 0, numRequired = 0 } } end
check("Offenes 0/0-Ziel mit Text bleibt offen", ns.State.HasOpenObjectives(1) == true)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = nil, numFulfilled = 0, numRequired = 0 } } end
check("Offenes 0/0-Ziel ohne Text bleibt unbekannt", ns.State.HasOpenObjectives(1) == nil)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = "Kill wolves" } } end
check("Questziel mit Text: als offen erkannt", ns.State.HasOpenObjectives(1) == true)
C_QuestLog.GetQuestObjectives = function() return { { finished = true, text = "Kill wolves" } } end
check("Erledigte Ziele: nicht mehr offen", ns.State.HasOpenObjectives(1) == false)
C_QuestLog.GetQuestObjectives = function() return { { finished = false, text = nil } } end
ns.questsReady, ns.questLogAt, testNow = true, 100, 110
check("Unbekanntes Questziel bleibt bis zehn Sekunden nach Update unbekannt", ns.State.HasOpenObjectives(1) == nil)
testNow = 111
check("Unbekanntes Questziel gilt nach zehn Sekunden als offen", ns.State.HasOpenObjectives(1) == true)
ns.questsReady, ns.questLogAt, testNow = readyBeforeObjectives, questLogAtBeforeObjectives, 0
C_QuestLog.GetQuestObjectives, C_QuestLog.IsComplete = getObjectives, isComplete
fire("LOADING_SCREEN_ENABLED")
check("Questlog-Sperre beginnt am Ladebildschirm", ns.questsReady == false)
fire("LOADING_SCREEN_DISABLED")
check("Questlog bleibt nach dem Ladebildschirm gesperrt", ns.questsReady == false)
fire("QUEST_LOG_UPDATE")
check("Questlog wird erst nach QUEST_LOG_UPDATE freigegeben", ns.questsReady == true)
-- Dieselbe Ladesequenz darf durch PLAYER_ENTERING_WORLD/LOADING_SCREEN_DISABLED nicht erneut sperren.
fire("LOADING_SCREEN_ENABLED")
fire("PLAYER_ENTERING_WORLD", true, false)
fire("QUEST_LOG_UPDATE")
fire("LOADING_SCREEN_DISABLED")
check("Ladesequenz mit Questupdate vor DISABLED bleibt freigegeben", ns.questsReady == true)
fire("LOADING_SCREEN_ENABLED")
fire("LOADING_SCREEN_DISABLED")
fire("PLAYER_ENTERING_WORLD", true, false)
fire("QUEST_LOG_UPDATE")
check("Umgekehrte Ladesequenz wird nach Questupdate freigegeben", ns.questsReady == true)
-- Ohne Welteintritt darf der 5-Sekunden-Rückfall das Questlog nicht freigeben.
fire("PLAYER_LEAVING_WORLD")
fire("LOADING_SCREEN_ENABLED")
local fallback
for i = #timers, 1, -1 do if timers[i].delay == 5 then fallback = table.remove(timers, i).fn; break end end
if fallback then fallback() end
check("Questlog bleibt fünf Sekunden ohne Welteintritt gesperrt", ns.questsReady == false)
fire("PLAYER_ENTERING_WORLD", true, false)
fire("LOADING_SCREEN_DISABLED")
fallback = nil
for i = #timers, 1, -1 do if timers[i].delay == 5 then fallback = table.remove(timers, i).fn; break end end
if fallback then fallback() end
check("Questlog-Rückfall gibt nach Welteintritt frei", ns.questsReady == true)
check("Route automatisch gewaehlt: 13-15 Westfall", ns.cdb.route == "A:route:13-15 Westfall", tostring(ns.cdb.route))
ns.Update()
local p = UltimaPanel
check("Kopf: Routenname", p.title._text == "13-15 Westfall", tostring(p.title._text))
check("Kopf: Schrittanzeige", type(p.sub._text) == "string" and p.sub._text:find("Schritt") ~= nil, tostring(p.sub._text))
check("XP-Zeile mit fehlenden XP", p.xpLeft._text and p.xpLeft._text:find("noch 380 XP") ~= nil, tostring(p.xpLeft._text))
-- mit gemessener Rate (State.lua XPRate): Prozent, XP/h und Restzeit statt fehlender XP
do
  local rate = ns.XPRate.Rate
  ns.XPRate.Rate = function() return 6000, 600 end
  ns.Update()
  check("XP-Zeile mit Rate: Prozent, XP/h, Restzeit", p.xpLeft._text == "62 %, 6.0 k XP/h · 10 min", tostring(p.xpLeft._text))
  ns.XPRate.Rate = rate
  ns.Update()
  check("XP-Zeile ohne Messung zurück bei fehlenden XP", p.xpLeft._text:find("noch 380 XP") ~= nil, tostring(p.xpLeft._text))
end
check("Erholt 30 %", p.xpRight._text == "Erholt 30 %")
check("Hero-Karte JETZT sichtbar", p.hero._shown)
local shownRows = 0
for _, f in ipairs(created) do if f._n == nil and f.icon and f.text and f._shown then shownRows = shownRows + 1 end end
check("Handlungszeilen gezeichnet", shownRows > 0, shownRows .. " Zeilen")
check("Bonus-Chips im Panel (kein eigenes Fenster)", _G.UltimaWatcher == nil)
check("Pfeil hat Wegpunkt und dreht", (function()
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  -- seit dem Hausstil: Entfernung als Zahl, Laufzeit in eigener Zeile darunter.
  -- Reise-Konzept Phase 5 (Regel 4, ehrliche Zahlen): bis zum Rand des Ziels, dort gilt der Schritt als erreicht:
  -- 350 Yards (Testaufbau) minus 15 Yards Radius = 335 Yards = 306 m, 335 / 7 Yards/s = 0:48 (vorher 320 m, 0:50)
  return UltimaArrow.tex._rot == 1.0 and UltimaArrow.dist._text == "306 m" and UltimaArrow.time._text == "0:48"
end)(), tostring(UltimaArrow.dist._text) .. " / " .. tostring(UltimaArrow.time and UltimaArrow.time._text))
local before = ns.view.main
SlashCmdList.ULTIMALEVELING("status")
check("/ultima status nennt Route", out[#out]:find("13%-15 Westfall") ~= nil or out[#out - 1]:find("13%-15 Westfall") ~= nil)
local priorFlightDiagnosis = ns.emptyFlightTargetDiagnosis
ns.emptyFlightTargetDiagnosis = true
local statusStart = #out
SlashCmdList.ULTIMALEVELING("status")
local statusDiagnosis = table.concat(out, " | ", statusStart + 1)
check("/ultima status zeigt Flugziel-Diagnose separat", statusDiagnosis:find("leeres Flugziel", 1, true) ~= nil)
statusStart = #out
SlashCmdList.ULTIMALEVELING("debug")
local debugDiagnosis = table.concat(out, " | ", statusStart + 1)
check("/ultima debug zeigt Flugziel-Diagnose", debugDiagnosis:find("flightTarget:", 1, true) ~= nil)
ns.emptyFlightTargetDiagnosis = priorFlightDiagnosis

-- /ultima help: eine Zeile je Befehl, alle Befehle und der Alias /ulx
local outBefore = #out
SlashCmdList.ULTIMALEVELING("help")
local helpText = table.concat(out, " | ", outBefore + 1)
-- die Hilfe nennt die englischen Befehle (die deutschen bleiben als Alias gültig)
for _, cmd in ipairs({ "travel", "welcome", "dungeon", "arrow", "routes", "auto", "border", "hints",
    "options", "quests", "language", "talents", "reset", "trails", "debug", "status", "help" }) do
    check("/ultima help nennt den Befehl " .. cmd, helpText:find(cmd, 1, true) ~= nil, cmd)
end
check("/ultima help nennt den Alias /ulx", helpText:find("/ulx", 1, true) ~= nil)
-- Unbekannter Befehl verweist auf /ultima help
outBefore = #out
SlashCmdList.ULTIMALEVELING("gibtesnicht")
local unknownText = table.concat(out, " | ", outBefore + 1)
check("Unbekannter Befehl verweist auf /ultima help", unknownText:find("/ultima help", 1, true) ~= nil,
    unknownText)
check("/ultima help: Kopfzeile plus 17 Befehlszeilen", #out - outBefore >= 0 and (function()
  local n, start = 0, #out
  SlashCmdList.ULTIMALEVELING("help")
  for i = start + 1, #out do if out[i]:find("  /ultima ", 1, true) then n = n + 1 end end
  return n == 17
end)())

-- Leerer Zustand nennt den Grund (Routen-Daten fehlen, Questdaten laden, sonst Routen-Knopf)
do
  local view, routeError, ready = ns.view, ns.routeError, ns.questsReady
  ns.view = {}
  ns.routeError = "DISABLED"
  ns.Fire("ROUTE_ERROR")
  check("Leer: Routen-Daten nicht geladen mit Grund", p.title._text == "Keine Route"
    and p.sub._text == "Routen-Daten nicht geladen: DISABLED", tostring(p.title._text) .. " / " .. tostring(p.sub._text))
  ns.routeError = nil
  ns.questsReady = false
  ns.Fire("ROUTE_ERROR")
  check("Leer: Questdaten laden noch", p.sub._text == "Questdaten werden geladen ...", tostring(p.sub._text))
  ns.questsReady = true
  ns.Fire("ROUTE_ERROR")
  check("Leer: Hinweis auf den Routen-Knopf", p.sub._text ~= "Questdaten werden geladen ..."
    and not p.sub._text:find("Routen-Daten", 1, true), tostring(p.sub._text))
  ns.view, ns.routeError, ns.questsReady = view, routeError, ready
  ns.Update()
end

-- Fenster ein/aus im Kampf: vorgemerkt, nach dem Kampf ausgeführt, zweiter Druck hebt auf
do
  local shown = p:IsShown()
  InCombatLockdown = function() return true end
  local o = #out
  ns.TogglePanel()
  check("Kampf: Fenster bleibt, Wechsel vorgemerkt", p:IsShown() == shown and p.toggleAfterCombat == true
    and (out[o + 1] or ""):find("nach dem Kampf", 1, true) ~= nil, tostring(out[o + 1]))
  ns.TogglePanel()
  check("Kampf: zweiter Druck hebt den Wechsel auf", p.toggleAfterCombat == false
    and (out[o + 2] or ""):find("abgebrochen", 1, true) ~= nil, tostring(out[o + 2]))
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED")
  check("Nach dem Kampf ohne Vormerkung: nichts geändert", p:IsShown() == shown)
  InCombatLockdown = function() return true end
  fire("PLAYER_REGEN_DISABLED")
  ns.TogglePanel()
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED")
  check("Nach dem Kampf: vorgemerkter Wechsel ausgeführt", p:IsShown() == not shown and not p.toggleAfterCombat)
  ns.TogglePanel()
  check("Außerhalb des Kampfes: sofort zurück", p:IsShown() == shown)
end
ns.Runner.Skip(before); ns.Update()
check("Ueberspringen geht zum naechsten Schritt", ns.view.main and ns.view.main > before, before .. " -> " .. tostring(ns.view.main))
ns.Runner.Back(ns.view); ns.Update()
check("Zurueck kehrt um", ns.view.main and ns.view.main < (before + 50))
-- Boni-Kacheln: Schlafsack fehlt, Level 14 -> Aktion "Questreihe" startet die Zusatz-Route
local tiles = ns.Bonus.Tiles()
check("Vier Boni-Kacheln", #tiles == 4, #tiles .. " Kacheln")
check("Schlafsack-Kachel bietet die Questreihe an", tiles[3].action and tiles[3].action.type == "route"
    and tiles[3].actionText == "Questreihe", tiles[3].actionText)
check("Kacheln sind geschützte Knöpfe mit fester Position", UltimaBonusTile3 ~= nil)
local before2 = ns.cdb.route
UltimaBonusTile3.routeAction = true
UltimaBonusTile3._PostClick(UltimaBonusTile3)
check("Klick startet Schlafsack-Route", ns.cdb.route == "A:extra:Schlafsack-Questreihe", tostring(ns.cdb.route))
check("Eigene Route wird gemerkt", ns.cdb.returnRoute == before2, tostring(ns.cdb.returnRoute))
ns.Runner.Load(before2)

-- Umlaute in sichtbaren Texten
check("Umlaute: Knopf-Hinweis 'überspringen'", (function()
  for _, f in ipairs({ "src/Locale/deDE.lua" }) do -- deutsche Texte liegen seit der Mehrsprachigkeit hier
    local h = io.open(f, "rb"); local s = h:read("a"); h:close()
    return s:find("Schritt überspringen", 1, true) ~= nil and s:find("ueberspringen", 1, true) == nil
  end
end)())

-- Wegnetz: synchron aus den echten Allianz-Routen bauen und einen Weg in Westfall suchen
ns.Paths.Build(true)
check("Wegnetz aufgebaut", ns.Paths.IsReady() and ns.Paths.stats.nodes > 1000,
  ns.Paths.stats.nodes .. " Knoten, " .. ns.Paths.stats.edges .. " Kanten")
local west = ns.Runner.Get("A:route:13-15 Westfall")
local pts = {}
for _, s in ipairs(west.s) do for _, a in ipairs(s.a) do if a[1] == "goto" and a.w then pts[#pts + 1] = a end end end
local first, last = pts[1], pts[#pts]
local path, length = ns.Paths.Find(first.ci, first.x, first.y, last.x, last.y)
local direct = math.sqrt((first.x - last.x) ^ 2 + (first.y - last.y) ^ 2)
check("Weg durch Westfall über Zwischenpunkte", path and #path > 2, path and (#path .. " Punkte"))
check("Weg nicht absurd länger als Luftlinie", path and length <= 3 * direct + 300,
  path and ("%.0f statt %.0f Yards"):format(length, direct))

fire("PLAYER_REGEN_DISABLED")
check("Kampf dimmt Panel", p._alpha == 0.6)

-- Reise: Spieler in Stormwind (Kontinent 0), Ziel in Darkshore (Kontinent 1)
playerPos[1], playerPos[2], playerPos[3] = 1300, -8600, 0
local plan = ns.Travel.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 })
check("Reise geplant: 3 Etappen", plan and #plan == 3, plan and (#plan .. " Etappen"))
check("Etappe 1: Hafen Stormwind, Schiff nach Darkshore", plan and plan[1].kind == "goto" and plan[1].point.m == 1453
    and plan[1].text:find("Schiff nach") ~= nil, plan and plan[1].text)
check("Etappe 2: Ueberfahrt", plan and plan[2].kind == "ride")
check("Pfeil-Ziel ist der Hafen", plan and ns.Travel.ArrowTarget(plan) == plan[1].point)
playerPos[1], playerPos[2], playerPos[3] = -600, -3800, 0
local plan2 = ns.Travel.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 })
check("Spieler in Wetlands: Hafen Menethil statt Stormwind", plan2 and plan2[1].point.m == 1437,
    plan2 and ("Karte " .. plan2[1].point.m))
-- Audit 2026-11-17: am Hafen angekommen, dann legt das Schiff ab (noch derselbe Kontinent): der Pfeil zeigt
-- nicht zurück zum Steg
do
  local dock = plan2 and plan2[1].point
  playerPos[1], playerPos[2] = dock.x, dock.y
  local atDock = ns.Travel.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 })
  playerPos[1], playerPos[2] = dock.x + 120, dock.y + 60
  local sailing = ns.Travel.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 })
  check("Fähre: nach dem Ablegen kein Pfeil zurück zum Hafen", atDock and atDock[1].done == true
    and sailing and sailing[1].done == true and ns.Travel.ArrowTarget(sailing) == nil,
    sailing and ("Hafen erledigt " .. tostring(sailing[1].done)) or "kein Plan")
end
playerPos[1], playerPos[2], playerPos[3] = 900, 6400, 1
check("Auf dem Zielkontinent keine Reise mehr", ns.Travel.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 }) == nil)
-- Reise-Konzept Phase 4: Fährdaten. Fraktion nach Hafenort (Zeppeline Horde, Allianz-Häfen Allianz, Goblin-Boote
-- neutral); fehlende Gegenrichtung aus einem Einzelfund (Zeppelin Tirisfal -> Durotar)
do
  local wrong, zepBack, zepAll = {}, false, true
  local ALLIANCE_PORT = { [1453] = true, [1455] = true, [1437] = true, [1439] = true, [1438] = true, [1445] = true }
  for _, t in ipairs(UltimaTravelData) do
    if ALLIANCE_PORT[t.m] and t.f ~= "A" then wrong[#wrong + 1] = t.m .. "->" .. t.dest .. " " .. tostring(t.f) end
    if t.kind == "zeppelin" and t.f ~= "H" then zepAll = false end
    if t.kind == "zeppelin" and t.m == 1420 and t.dest == 1411 then zepBack = true end
  end
  check("Fährdaten: Allianz-Häfen nur für die Allianz", #wrong == 0, #wrong > 0 and table.concat(wrong, ", ") or nil)
  check("Fährdaten: Zeppeline nur Horde, Tirisfal -> Durotar vorhanden", zepAll and zepBack,
    ("alle Horde %s, Tirisfal->Durotar %s"):format(tostring(zepAll), tostring(zepBack)))
  -- Code-Prüfung 2026-11-23: keine Häfen dort, wo es keine gibt (Dun Morogh, Elwynn: Reittier-Händler aus einem
  -- "falls ..."-Satz der Quelle wurde als Steg gelesen)
  local fake = {}
  for _, t in ipairs(UltimaTravelData) do
    if t.m == 1426 or t.m == 1429 then fake[#fake + 1] = t.kind .. " " .. t.m .. "->" .. t.dest end
  end
  check("Fährdaten: kein Boot ab Dun Morogh oder Elwynn", #fake == 0, #fake > 0 and table.concat(fake, ", ") or nil)
  -- Eastvale (Elwynn) nach Menethil: kein Boot im Plan
  local pos0 = { playerPos[1], playerPos[2], playerPos[3] }
  playerPos[1], playerPos[2], playerPos[3] = -1300, -9400, 0
  local east = ns.Travel.Plan({ "goto", m = 1437, x = -783, y = -3792, w = true, ci = 0 })
  local eastBoat = false
  for _, l in ipairs(east or {}) do if l.icon == "boat" then eastBoat = true end end
  check("Reise: Elwynn -> Menethil ohne Boot", not eastBoat, east and east[1] and east[1].text or "kein Plan")
  playerPos[1], playerPos[2], playerPos[3] = pos0[1], pos0[2], pos0[3]
end

-- Hänger aus dem Spiel: 16-19 Darkshore, am Questgeber Thundris, "The Cliffspring River" im Log, Ziel offen
fire("PLAYER_REGEN_ENABLED")
local riverDone = false
C_QuestLog.IsOnQuest = function(q) return q == 4762 or q == 4740 end
C_QuestLog.GetQuestObjectives = function(q)
  if q == 4762 then return { { finished = riverDone, text = "Cliffspring River Sample", numFulfilled = 0, numRequired = 1 } } end
end
ns.cdb.route, ns.cdb.pointer, ns.cdb.open = "A:route:16-19 Darkshore", {}, {}
playerPos[1], playerPos[2], playerPos[3] = 492.36, 6581.08, 1
ns.Update()
local catchHint = false
for _, f in ipairs(created) do
  if f.hint and f._shown and type(f.hint._text) == "string" and f.hint._text:find("Nachholen aus 14%-16 Darkshore") then
    catchHint = true
  end
end
check("Darkshore: Nachhol-Schritt im Panel", ns.view.catchup ~= nil and catchHint)
UltimaArrow._OnUpdate(UltimaArrow, 1)
check("Darkshore: Pfeil führt zum Fluss", UltimaArrow.tex._shown and not UltimaArrow.check._shown,
  tostring(UltimaArrow.dist._text))
-- ">" beim Nachholen stellt die wartende Abgabe zurück, statt sie zu überspringen (Audit 2026-11-23, Prüfer 2026-11-29)
do
  local id = "A:route:16-19 Darkshore"
  local mainBefore, q = ns.view.main, ns.view.catchup and ns.view.catchup.q
  local skipButton = UltimaPanel.buttonByKey.skip
  skipButton._OnClick(skipButton)
  ns.Update()
  local parked = ns.cdb.open[id] and ns.cdb.open[id][mainBefore]
  local skipped = ns.cdb.manual[id] and ns.cdb.manual[id][mainBefore]
  check("Nachholen: > stellt die Abgabe zurück, Route geht weiter", q ~= nil and parked == q and not skipped
    and ns.view.main ~= mainBefore, ("zurückgestellt %s, Schritt %s -> %s"):format(tostring(parked), tostring(mainBefore),
    tostring(ns.view.main)))
  ns.cdb.open, ns.cdb.pointer = {}, {}
  ns.Update()
end
riverDone = true
ns.Update()
UltimaArrow._OnUpdate(UltimaArrow, 1)
check("Darkshore: Probe da, am Questgeber: Häkchen \"Am Ziel\"", ns.view.catchup == nil and ns.view.main == 4
  and UltimaArrow.check._shown and UltimaArrow.dist._text == "Am Ziel", tostring(UltimaArrow.dist._text))
-- Englische und franzoesische Oberflaeche: dieselben Elemente in der anderen Sprache
ns.db.lang = "enUS"; ns.ApplyLanguage(); ns.Update()
check("Englisch: Kopfzeile", type(p.sub._text) == "string" and p.sub._text:find("^Step %d+ of %d+") ~= nil, tostring(p.sub._text))
check("Englisch: Erholt-Anzeige", p.xpRight._text == "Rested 30 %", tostring(p.xpRight._text))
check("Englisch: Handlungstext", ns.Text.Action({ "accept", q = 1 }):find("^Accept: ") ~= nil)
ns.db.lang = "frFR"; ns.ApplyLanguage(); ns.Update()
check("Franzoesisch: Kopfzeile", type(p.sub._text) == "string" and p.sub._text:find("^Étape") ~= nil, tostring(p.sub._text))
ns.db.lang = "deDE"; ns.ApplyLanguage()
-- /ultima debug: läuft durch und meldet; Fehler im Befehl erscheinen als Chatzeile statt das Senden zu blockieren
local outBefore = #out
local okDebug = pcall(SlashCmdList.ULTIMALEVELING, "debug")
local debugText = table.concat(out, " | ", outBefore + 1)
check("/ultima debug läuft ohne Abbruch", okDebug and debugText:find("lang: deDE") ~= nil and debugText:find("title: shown=") ~= nil,
  debugText:sub(-260))
local realPaths = ns.Paths
ns.Paths = nil
outBefore = #out
local okBroken = pcall(SlashCmdList.ULTIMALEVELING, "debug")
ns.Paths = realPaths
check("Fehler in /ultima debug wird gemeldet, nicht geworfen", okBroken and table.concat(out, " | ", outBefore + 1):find("paths: Fehler") ~= nil)
local fontWarn = false
for _, line in ipairs(out) do if line:find("nicht ladbar", 1, true) then fontWarn = true end end
check("Keine falsche Schrift-Warnung, wenn die Schrift sitzt", not fontWarn)
-- Keine Ueberlappung in allen Sprachen: jedes Textfeld mit Nachbarn hat eine feste Breite und passt hinein
-- (verkleinert bis zur Mindestgroesse; darueber hinaus kuerzt WoW mit "..."). Breiten sind geschaetzt, siehe oben.
local FULL = 384 - 2 * 16
for _, code in ipairs(ns.LANGUAGES) do
  ns.db.lang = code; ns.ApplyLanguage(); ns.Update()
  local fields = { { "Titel", p.title }, { "Unterzeile", p.sub }, { "XP links", p.xpLeft }, { "XP rechts", p.xpRight } }
  for i = 1, 4 do
    local t = _G["UltimaBonusTile" .. i]
    fields[#fields + 1] = { "Kachel " .. i .. " Titel", t.title }
    fields[#fields + 1] = { "Kachel " .. i .. " Status", t.status }
  end
  local bad, shrunk, cut = {}, {}, {}
  for _, f in ipairs(fields) do
    local name, fs = f[1], f[2]
    local text = fs._text or ""
    if text ~= "" then
      local w = TextWidthEstimate(text, fs._size or 12)
      if not fs._width then
        bad[#bad + 1] = name .. " ohne Breite"
      elseif w > fs._width + 0.5 then
        cut[#cut + 1] = name .. " '" .. text .. "'"
      end
      if fs.fitBase and fs._size and fs._size < fs.fitBase then shrunk[#shrunk + 1] = name end
    end
  end
  -- XP-Zeile: links + rechts + Abstand innerhalb der Gesamtbreite
  local leftW = TextWidthEstimate(p.xpLeft._text, p.xpLeft._size or 11)
  local rightW = TextWidthEstimate(p.xpRight._text, p.xpRight._size or 11)
  if (p.xpRight._text or "") ~= "" and leftW + rightW + 10 > FULL + 0.5 then bad[#bad + 1] = "XP-Zeile ueberlappt" end
  -- Kachel-Titel sollen lesbar bleiben: nicht gekuerzt
  local titleCut = {}
  for _, c in ipairs(cut) do if c:find("Titel") then titleCut[#titleCut + 1] = c end end
  check(code .. ": keine Ueberlappung", #bad == 0 and #titleCut == 0,
    (#bad > 0 and table.concat(bad, ", ") or "") .. (#titleCut > 0 and table.concat(titleCut, ", ") or "")
      .. ("  verkleinert %d, gekuerzt %d%s"):format(#shrunk, #cut, #cut > 0 and (": " .. table.concat(cut, ", ")) or ""))
end
ns.db.lang = "deDE"; ns.ApplyLanguage(); ns.Update()
-- Buffs per Zauber-ID: Schlafsack 429959, Camp 1229741, ohne englischen Namen
C_UnitAuras.GetPlayerAuraBySpellID = function(id)
  if id == 429959 then return { spellId = id, applications = 3, expirationTime = 0 } end
  if id == 1229741 then return { spellId = id, expirationTime = 0 } end
end
local tilesById = ns.Bonus.Tiles()
check("Schlafsack-Buff per ID 429959 erkannt (3/3)", tilesById[3].state == "ok" and tilesById[3].status == "3/3",
  tostring(tilesById[3].status))
check("Camp-Buff per ID 1229741 erkannt", tilesById[4].state == "ok", tostring(tilesById[4].state))
C_UnitAuras.GetPlayerAuraBySpellID = nil
-- Kampf: der Client liefert die Geschwindigkeit als geschuetzten Wert (secret value). Vergleiche damit
-- werfen im Spiel einen Fehler; Pfeil und Panel muessen ohne ihn auskommen (BugSack 2026-11-09, 469x).
local SECRET = setmetatable({}, { __lt = function() error("attempt to compare (a secret number value)") end,
  __le = function() error("attempt to compare (a secret number value)") end })
issecretvalue = function(v) return v == SECRET end
issecrettable = issecretvalue -- der Mock-Wert ist eine Lua-Tabelle; im Spiel ist er eine geschuetzte Zahl
local realSpeed = GetUnitSpeed
GetUnitSpeed = function() return SECRET end
local outBefore2 = #out
ns.Update()
UltimaArrow._OnUpdate(UltimaArrow, 1)
local guardLines = 0
for i = outBefore2 + 1, #out do if out[i]:find("Panel:") or out[i]:find("Arrow:") then guardLines = guardLines + 1 end end
local okSpeed, speedValue = pcall(ns.RunSpeed)
check("Kampf (geschuetzte Geschwindigkeit): Panel und Pfeil ohne Fehler", guardLines == 0 and p.hero._shown
  and okSpeed and type(speedValue) == "number" and speedValue >= 1, tostring(speedValue) .. " yd/s, Pfeil: " .. tostring(UltimaArrow.dist._text))
GetUnitSpeed, issecretvalue, issecrettable = realSpeed, nil, nil
-- Ein Fehler in der Bild-Schleife erscheint genau einmal als Chatzeile, die Schleife laeuft weiter
local guardOut = #out
for _ = 1, 5 do ns.Guard("Test", function() error("Testfehler") end) end
local guardCount = 0
for i = guardOut + 1, #out do if out[i]:find("Testfehler") then guardCount = guardCount + 1 end end
check("Fehler in Bild-Schleife: genau eine Meldung statt Flut", guardCount == 1, guardCount .. " Meldungen")
-- Quest-Automatik: nimmt nur Quests des angezeigten Schritts an und gibt sie ab
ns.cdb.route, ns.cdb.pointer, ns.cdb.open = "A:route:16-19 Darkshore", {}, {}
C_QuestLog.IsOnQuest = function(q) return q == 4762 or q == 4740 end
C_QuestLog.GetQuestObjectives = function() return nil end -- 4762 abgebbar
ns.Update()
local did = {}
IsShiftKeyDown = function() return false end
C_GossipInfo = {
  GetActiveQuests = function() return { { questID = 4762, isComplete = true }, { questID = 1, isComplete = true } } end,
  GetAvailableQuests = function() return { { questID = 4763 }, { questID = 2 } } end,
  SelectActiveQuest = function(q) did[#did + 1] = "abgeben " .. q end,
  SelectAvailableQuest = function(q) did[#did + 1] = "annehmen " .. q end,
}
local questId = 4763
GetQuestID = function() return questId end
AcceptQuest = function() did[#did + 1] = "AcceptQuest " .. questId end
IsQuestCompletable = function() return true end
CompleteQuest = function() did[#did + 1] = "CompleteQuest " .. questId end
local choices = 0
GetNumQuestChoices = function() return choices end
GetQuestReward = function() did[#did + 1] = "GetQuestReward " .. questId end
fire("GOSSIP_SHOW")
check("Automatik: Gespräch wählt die Abgabe der Routen-Quest", did[1] == "abgeben 4762" and #did == 1, table.concat(did, ", "))
did = {}; fire("QUEST_DETAIL")
check("Automatik: Routen-Quest wird angenommen", did[1] == "AcceptQuest 4763", table.concat(did, ", "))
did = {}; questId = 2; fire("QUEST_DETAIL")
check("Automatik: fremde Quest bleibt unberührt", #did == 0, table.concat(did, ", "))
did = {}; questId = 4762; fire("QUEST_PROGRESS"); fire("QUEST_COMPLETE")
check("Automatik: Abgabe ohne Auswahl läuft durch", did[1] == "CompleteQuest 4762" and did[2] == "GetQuestReward 4762", table.concat(did, ", "))
did = {}; choices = 3; fire("QUEST_COMPLETE")
check("Automatik: Belohnung mit Auswahl wählt Ultima nicht", #did == 0, table.concat(did, ", "))
did = {}; choices = 0; IsShiftKeyDown = function() return true end; fire("QUEST_DETAIL")
check("Automatik: Umschalt setzt aus", #did == 0)
IsShiftKeyDown = function() return false end
did = {}; questId = 4763; ns.cdb.paused = true; fire("QUEST_DETAIL")
check("Automatik: Pause-Knopf setzt aus", #did == 0, table.concat(did, ", "))
ns.cdb.paused = false; did = {}; fire("QUEST_DETAIL")
check("Automatik: nach Fortsetzen nimmt Ultima wieder an", did[1] == "AcceptQuest 4763", table.concat(did, ", "))
questId = 4762
did = {}; ns.db.autoQuest = false; fire("QUEST_COMPLETE")
check("Automatik: abschaltbar", #did == 0)
ns.db.autoQuest = true
-- Sperre der Quelle (na): Annahme bzw. Abgabe nur von Hand (PvP-Quest 1324, Eskorten; Audit K1, 2026-11-23)
do
  local shownBefore, gossip = ns.Runner.Shown, C_GossipInfo.GetAvailableQuests
  local function Show(...)
    local acts = { ... }
    ns.Runner.Shown = function() return { { route = { id = "t", s = { { a = acts } } }, si = 1, kind = "main" } } end
  end
  C_GossipInfo.GetAvailableQuests = function() return { { questID = 1324 } } end
  Show({ "accept", q = 1324, na = true })
  did = {}; questId = 1324; fire("GOSSIP_SHOW"); fire("QUEST_DETAIL")
  check("Automatik: gesperrte Annahme bleibt Handarbeit", #did == 0, table.concat(did, ", "))
  check("Automatik: Protokoll nennt die Sperre", (ns.db.autoLog[#ns.db.autoLog] or ""):find("von Hand", 1, true) ~= nil,
    tostring(ns.db.autoLog[#ns.db.autoLog]))
  Show({ "accept", q = 1324 }, { "accept", q = 1324, na = true })
  did = {}; fire("QUEST_DETAIL")
  check("Automatik: Sperre gewinnt gegen denselben Eintrag ohne Sperre", #did == 0, table.concat(did, ", "))
  -- gleicher Titel, nur IDs unterscheiden sich: Begrüßungsfenster ohne IDs wählt nicht
  do
    local nActive, nAvail, aTitle, title, sel = GetNumActiveQuests, GetNumAvailableQuests, GetAvailableTitle, GetActiveTitle, SelectAvailableQuest
    local realTitle = C_QuestLog.GetTitleForQuestID
    GetNumActiveQuests, GetNumAvailableQuests = function() return 0 end, function() return 1 end
    GetAvailableTitle, GetActiveTitle = function() return "Zwilling" end, function() return nil end
    SelectAvailableQuest = function(i) did[#did + 1] = "wählt " .. i end
    C_QuestLog.GetTitleForQuestID = function() return "Zwilling" end
    Show({ "accept", q = 4244 }, { "accept", q = 4245, na = true })
    did = {}; fire("QUEST_GREETING")
    check("Automatik: Titel einer gesperrten Quest wird nicht gewählt", #did == 0, table.concat(did, ", "))
    Show({ "accept", q = 4244 })
    did = {}; fire("QUEST_GREETING")
    check("Automatik: ohne gesperrten Zwilling wird gewählt", did[1] == "wählt 1", table.concat(did, ", "))
    GetNumActiveQuests, GetNumAvailableQuests, GetAvailableTitle, GetActiveTitle, SelectAvailableQuest = nActive, nAvail, aTitle, title, sel
    C_QuestLog.GetTitleForQuestID = realTitle
  end
  -- Panel sagt, dass du selbst klicken musst; ohne Automatik kein Hinweis
  for _, auto in ipairs({ true, false }) do
    ns.db.autoQuest = auto
    Show({ "accept", q = 1324, na = true })
    ns.Update()
    local said = false
    for _, f in ipairs(created) do
      if f.hint and f._shown and f.hint._shown and f.hint._text == ns.L["By hand: the automation leaves this quest to you."] then said = true end
    end
    check("Automatik: Panel nennt die Sperre " .. (auto and "" or "nicht, wenn sie aus ist"), said == auto, tostring(said))
  end
  ns.db.autoQuest = true
  Show({ "turnin", q = 1324, na = true })
  did = {}; fire("QUEST_PROGRESS"); fire("QUEST_COMPLETE")
  check("Automatik: gesperrte Abgabe bleibt Handarbeit", #did == 0, table.concat(did, ", "))
  Show({ "accept", q = 1324 })
  did = {}; fire("QUEST_DETAIL")
  check("Automatik: ohne Sperre wird weiter angenommen", did[1] == "AcceptQuest 1324", table.concat(did, ", "))
  -- echte Daten: 33-34 Thousand Needles, Private Hendel
  local open, total = 0, 0
  for _, r in ipairs(ns.routes) do
    for _, st in ipairs(r.s) do
      for _, act in ipairs(st.a) do
        if act[1] == "accept" and act.q == 1324 and not r.era then
          total = total + 1
          if not act.na then open = open + 1 end
        end
      end
    end
  end
  check("Daten: Annahme von 1324 ist überall gesperrt", total > 0 and open == 0, open .. " von " .. total .. " offen")
  -- Hardcore-Schritte: im normalen Reich nie, auf Hardcore-Servern schon
  local me = ns.State.Player()
  check("Hardcore: normales Reich", ns.Cond.Eval("HC", me) == false and ns.Cond.Eval("!HC", me) == true)
  local rules = C_GameRules
  C_GameRules = { IsHardcoreActive = function() return true end }
  check("Hardcore: Hardcore-Server", ns.Cond.Eval("HC", ns.State.Player()) == true and ns.Cond.Eval("!HC", ns.State.Player()) == false)
  C_GameRules = rules
  check("Hardcore: zurück im normalen Reich (Zwischenspeicher)", ns.Cond.Eval("HC", ns.State.Player()) == false)
  local shownBoth, locked, tn = 0, 0, nil
  for _, r in ipairs(ns.routes) do if r.id == "A:route:33-34 Thousand Needles" then tn = r end end
  for _, st in ipairs(tn and tn.s or {}) do
    for _, act in ipairs(st.a) do
      if act[1] == "accept" and act.q == 1324 and ns.Cond.Eval(st.c, me) then
        shownBoth = shownBoth + 1
        if act.na then locked = locked + 1 end
      end
    end
  end
  check("Hardcore: 1324 im normalen Reich nur einmal (von drei Varianten), gesperrt", tn ~= nil and shownBoth == 1
    and locked == 1, shownBoth .. " Schritte, " .. locked .. " gesperrt")
  -- Bericht 2026-12-04: Questgeber in der Nähe in beliebiger Reihenfolge (R.NearbyAccepts)
  do
    local S = ns.State
    local dist, manualBefore = S.Distance, ns.cdb.manual
    S.Distance = function(a) return a.d end
    local route = { id = "nah", s = {
      { a = { { "goto", d = 5 }, { "accept", q = 990001 } } },          -- 1 aktueller Schritt
      { a = { { "accept", q = 990002 } } },                              -- 2 erbt den Ort, nah
      { a = { { "goto", d = 40 }, { "accept", q = 990003, na = true } } }, -- 3 nah, gesperrt
      { a = { { "goto", d = 30 }, { "accept", q = 990004 } } },          -- 4 nah, übersprungen
      { a = { { "goto", d = 900 }, { "accept", q = 990005 } } },         -- 5 fern
      { a = { { "accept", q = 990006 } } },                              -- 6 erbt fern
    } }
    ns.cdb.manual = { nah = { [4] = true } }
    local got = {}
    for _, a in ipairs(ns.Runner.NearbyAccepts({ route = route, main = 1 }, S.Player())) do got[#got + 1] = a.q end
    local seen = table.concat(got, ",")
    check("Nähe: kommende Annahmen in der Nähe zählen, ferne und übersprungene nicht", seen == "990002,990003", seen)
    got = {}
    for _, a in ipairs(ns.Runner.NearbyAccepts({ route = route, main = 2 }, S.Player())) do got[#got + 1] = a.q end
    check("Nähe: Schritt ohne goto erbt den Ort davor", table.concat(got, ",") == "990003", table.concat(got, ","))
    check("Nähe: ohne angezeigten Schritt leer", #ns.Runner.NearbyAccepts({ route = route }, S.Player()) == 0)
    S.Distance = function() return nil end
    check("Nähe: unbekannte Entfernung zählt nicht", #ns.Runner.NearbyAccepts({ route = route, main = 1 }, S.Player()) == 0)
    ns.cdb.manual = manualBefore
    S.Distance = dist
    -- Automatik nimmt eine Quest eines späteren Schritts in der Nähe an, Sperre (na) gilt auch dort
    local nearby = ns.Runner.NearbyAccepts
    Show({ "accept", q = 4763 })
    ns.Runner.NearbyAccepts = function() return { { "accept", q = 990002 }, { "accept", q = 990003, na = true } } end
    did = {}; questId = 990002; fire("QUEST_DETAIL")
    check("Automatik: Quest eines späteren Schritts in der Nähe wird angenommen", did[1] == "AcceptQuest 990002", table.concat(did, ", "))
    did = {}; questId = 990003; fire("QUEST_DETAIL")
    check("Automatik: gesperrte Quest in der Nähe bleibt Handarbeit", #did == 0, table.concat(did, ", "))
    ns.Runner.NearbyAccepts = nearby
  end
  ns.Runner.Shown, C_GossipInfo.GetAvailableQuests = shownBefore, gossip
end

-- Item-Knopf: Schritt 5 verlangt "Empty Cleansing Bowl" (12346) zu benutzen
C_QuestLog.IsOnQuest = function(q) return q == 4763 or q == 4740 end
C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 4762 end
C_Item.GetItemCount = function(i) return i == 12346 and 1 or 0 end
local attrs = {}
UltimaItemButton.SetAttribute = function(_, k, val) attrs[k] = val end
ns.Update()
check("Item-Knopf zeigt das Quest-Item des Schritts", ns.view.main == 5 and attrs.item == "item:12346" and UltimaItemButton._shown == true,
  "Schritt " .. tostring(ns.view.main) .. ", " .. tostring(attrs.item))
InCombatLockdown = function() return true end
C_Item.GetItemCount = function() return 0 end
ns.Update()
check("Item-Knopf bleibt im Kampf unverändert", attrs.item == "item:12346" and UltimaItemButton._shown == true)
InCombatLockdown = function() return false end
fire("PLAYER_REGEN_ENABLED")
check("Item-Knopf verschwindet nach dem Kampf, wenn das Item weg ist", attrs.item == nil and UltimaItemButton._shown == false)
C_Item.GetItemCount = function() return 0 end
C_QuestLog.IsQuestFlaggedCompleted = function() return false end
-- Das Fenster traegt geschuetzte Kacheln: Groesse und Lage des Fensters selbst duerfen sich beim Zeichnen
-- nie aendern (im Kampf: ADDON_ACTION_BLOCKED UltimaPanel:SetHeight, BugGrabber 2026-11-10). Nur die Huelle waechst.
local blocked = {}
for _, m in ipairs({ "SetHeight", "SetWidth", "SetSize", "SetPoint", "ClearAllPoints", "Show", "Hide", "SetShown", "SetScale" }) do
  UltimaPanel[m] = function() blocked[#blocked + 1] = m end
end
ns.cdb.pointer = {}
ns.Update()
check("Zeichnen ruft keine geschuetzte Fenster-Methode auf", #blocked == 0, table.concat(blocked, ", "))
check("Huelle waechst mit dem Inhalt", UltimaPanel.body and (UltimaPanel.body._h or 0) > 190, tostring(UltimaPanel.body and UltimaPanel.body._h))
-- Bank-Zeile (Bericht 2026-12-06): "Bank" in die Verb-Spalte, auch mit chinesischem Doppelpunkt
do
  local v, o = ns.PanelSplitVerb("Bank: einlagern Silk Cloth")
  check("Bank-Zeile: Verb Bank, Rest als Text", v == "Bank" and o == "einlagern Silk Cloth", tostring(v) .. " / " .. tostring(o))
  local had = rawget(ns.L, "Bank: deposit %s")
  rawset(ns.L, "Bank: deposit %s", "银行：存入 %s")
  v, o = ns.PanelSplitVerb("银行：存入 Silk Cloth")
  check("Bank-Zeile: breiter Doppelpunkt (zhCN)", v == "银行" and o == "存入 Silk Cloth", tostring(v) .. " / " .. tostring(o))
  rawset(ns.L, "Bank: deposit %s", had)
end
-- Trim und PanelSplitVerb mit mehrbyteigen Zeichen am Textende ("朚"): nicht zerlegen
do
  local v, o = ns.PanelSplitVerb("Bank: einlagern 朚")
  check("PanelSplitVerb: auf 朚 endend unbeschaedigt", v == "Bank" and o == "einlagern 朚",
    tostring(v) .. " / " .. tostring(o))
  check("Trim: auf 朚 endend unbeschaedigt", ns.Trim("Reiseerinnerung 朚") == "Reiseerinnerung 朚",
    tostring(ns.Trim("Reiseerinnerung 朚")))
  check("Trim: 朚 gefolgt von Doppelpunkten und Leerzeichen",
    ns.Trim("Reiseerinnerung 朚：   :  ") == "Reiseerinnerung 朚",
    tostring(ns.Trim("Reiseerinnerung 朚：   :  ")))
end
-- Am Ziel, NPC fehlt (Eskorte Therylune, 2026-11-10): Hinweis statt ratlosem "Am Ziel"
for _, m in ipairs({ "SetHeight", "SetWidth", "SetSize", "SetPoint", "ClearAllPoints", "Show", "Hide", "SetShown", "SetScale" }) do UltimaPanel[m] = nil end
C_QuestLog.IsOnQuest = function(q) return q == 4762 or q == 4740 end
C_QuestLog.GetQuestObjectives = function() return nil end
ns.cdb.route, ns.cdb.pointer, ns.cdb.open = "A:route:16-19 Darkshore", {}, {}
playerPos[1], playerPos[2], playerPos[3] = 492.36, 6581.08, 1
ns.db.lang = "deDE"; ns.db.langChosen = true; ns.ApplyLanguage(); ns.Update()
check("Am Ziel ohne NPC: Hinweis im Panel", ns.view.main == 4 and type(p.tip._text) == "string" and p.tip._text:find("Niemand da", 1, true) ~= nil,
  tostring(p.tip._text):sub(-90))
-- Schriften neu setzen: jedes Feld behaelt Text und bekommt wieder eine Schrift
p.title._font = nil
ns.EnsureFonts()
check("EnsureFonts setzt fehlende Schrift neu", p.title._font ~= nil and p.title._text ~= nil and p.title._text ~= "")
-- Umgestelltes Feld (Zeile -> Schrittsatz) behält nach EnsureFonts den neuen Stil (Audit 2026-11-16)
local restyled = ns.Label(UIParent, 15, nil, nil, "Medium")
if ns.Restyle then ns.Restyle(restyled, "Bold", 22) else restyled:SetFont(ns.FontPath("Bold"), 22, ""); restyled.baseSize = 22 end
ns.EnsureFonts()
check("EnsureFonts behält umgestellten Schrittsatz", restyled._size == 22 and restyled._font == ns.FontPath("Bold"),
  tostring(restyled._font) .. " " .. tostring(restyled._size))
-- Ziel-Knopf: visiert den NPC des Schritts an (Schritt 4: Thundris Windweaver)
local tAttrs = {}
UltimaTargetButton.SetAttribute = function(_, k, val) tAttrs[k] = val end
ns.cdb.pointer = {}; ns.Update()
-- (das Makro wurde schon beim ersten Zeichnen gesetzt; geprueft wird der Zustand des Knopfs)
check("Ziel-Knopf: zeigt den Schritt-NPC an", UltimaTargetButton._shown == true and UltimaTargetButton.names
  and UltimaTargetButton.names[1] == "Thundris Windweaver", tostring(UltimaTargetButton.names and UltimaTargetButton.names[1]))
-- Lehrer: kauft nur den Zauber, den ein offener train-Schritt verlangt
local bought = {}
GetNumTrainerServices = function() return 3 end
GetTrainerServiceInfo = function(i) return ({ "Spell 111", "Spell 222", "Spell 333" })[i], nil, i == 3 and "unavailable" or "available" end
BuyTrainerService = function(i) bought[#bought + 1] = i end
local realShown = ns.Runner.Shown
ns.Runner.Shown = function() return { { route = { id = "t", s = { { a = { { "train", sp = 222 }, { "train", sp = 333 } } } } }, si = 1, kind = "main" } } end
fire("TRAINER_SHOW")
check("Lehrer: nur der verlangte, verfügbare Zauber wird gekauft", #bought == 1 and bought[1] == 2, table.concat(bought, ","))
-- Lehrer: genau der verlangte Rang, beide Rückgabe-Formen des Clients, keine Überspring-Bedingung (Audit H2)
do
  local oldInfo, oldNum, oldSub, oldName = GetTrainerServiceInfo, GetNumTrainerServices, C_Spell.GetSpellSubtext, C_Spell.GetSpellName
  local oldCached, oldLoad, oldTimer = C_Spell.IsSpellDataCached, C_Spell.RequestLoadSpellData, C_Timer.After
  local cached, requested, later = true, 0, {}
  C_Spell.GetSpellName = function(sp) return (sp == 9001 or sp == 9002 or sp == 9003) and "Fireball" or "Spell " .. sp end
  C_Spell.GetSpellSubtext = function(sp) return cached and ({ [9001] = "Rank 1", [9002] = "Rank 2", [9003] = "Rank 3" })[sp] or "" end
  C_Spell.IsSpellDataCached = function() return cached end
  C_Spell.RequestLoadSpellData = function() requested = requested + 1 end
  C_Timer.After = function(_, fn) later[#later + 1] = fn end
  GetNumTrainerServices = function() return 3 end
  local function Want(...)
    local acts = { ... }
    ns.Runner.Shown = function() return { { route = { id = "t", s = { { a = acts } } }, si = 1, kind = "main" } } end
  end
  local old = function(i) return "Fireball", "Rank " .. i, "available" end
  local new = function(i) return "Fireball", "available", 135812, 1, "Rank " .. i end
  for form, info in pairs({ alt = old, neu = new }) do
    GetTrainerServiceInfo = info
    bought = {}; Want({ "train", sp = 9002 }); fire("TRAINER_SHOW")
    -- Rang 2 verlangt: fehlender Rang 1 und Rang 2, nie Rang 3
    check("Lehrer: höchstens der verlangte Rang (" .. form .. "e Rückgabe)", table.concat(bought, ",") == "2,1", table.concat(bought, ","))
    bought = {}; Want({ "train", sp = 9002, fl = 1 }, { "train", sp = 9003, fl = 3 }); fire("TRAINER_SHOW")
    check("Lehrer: \"überspringen, wenn unbekannt\" kauft nichts, \"wenn bekannt\" kauft (" .. form .. ")",
      table.concat(bought, ",") == "2,1", table.concat(bought, ","))
    -- seit 2026-11-29 ist ".train ID,1" in den Daten eine Bedingung (trainskip), gekauft wird trotzdem
    bought = {}; Want({ "trainskip", sp = 9002, fl = 1 }, { "trainskip", sp = 9003, fl = 3 }); fire("TRAINER_SHOW")
    check("Lehrer: Bedingung \"überspringen, wenn bekannt\" kauft den fehlenden Zauber (" .. form .. ")",
      table.concat(bought, ",") == "2,1", table.concat(bought, ","))
  end
  -- Rang noch nicht geladen: nichts kaufen, Daten anfordern, später ein neuer Versuch
  cached, later = false, {}
  bought = {}; Want({ "train", sp = 9002 }); fire("TRAINER_SHOW")
  check("Lehrer: ohne Rang-Daten kein Kauf, aber Anforderung", #bought == 0 and requested > 0 and #later == 1,
    #bought .. " gekauft, " .. requested .. " angefordert, " .. #later .. " Versuche")
  cached = true
  if later[1] then later[1]() end
  check("Lehrer: Kauf beim zweiten Versuch", table.concat(bought, ",") == "2,1", table.concat(bought, ","))
  -- Umschalt oder Einstellung aus zwischen den Versuchen
  for _, way in ipairs({ "Umschalt", "Einstellung" }) do
    cached, later, bought = false, {}, {}
    fire("TRAINER_SHOW"); cached = true
    if way == "Umschalt" then IsShiftKeyDown = function() return true end else ns.db.autoTrain = false end
    if later[1] then later[1]() end
    check("Lehrer: " .. way .. " während der Wiederholung stoppt den Kauf", #later == 1 and #bought == 0, table.concat(bought, ","))
    IsShiftKeyDown = function() return false end; ns.db.autoTrain = true
  end
  -- Zaubername noch nicht geladen: neuer Versuch statt still nichts
  local named = C_Spell.GetSpellName
  C_Spell.GetSpellName = function() return nil end
  cached, later, bought = false, {}, {}
  fire("TRAINER_SHOW")
  check("Lehrer: ohne Zaubername neuer Versuch", #later == 1 and #bought == 0, #later .. " Versuche")
  C_Spell.GetSpellName, cached = named, true
  -- nur ein höherer Rang beim Lehrer: kein Kauf; nur ein niedrigerer: Kauf
  GetNumTrainerServices = function() return 1 end
  GetTrainerServiceInfo = function() return "Fireball", "Rank 3", "available" end
  bought = {}; fire("TRAINER_SHOW")
  check("Lehrer: nie ein höherer Rang", #bought == 0, table.concat(bought, ","))
  GetTrainerServiceInfo = function() return "Fireball", "Rank 1", "available" end
  bought = {}; fire("TRAINER_SHOW")
  check("Lehrer: fehlender niedrigerer Rang wird gekauft", #bought == 1, table.concat(bought, ","))
  -- Beruf: Rang-Text ohne Zahl, Lehrerzeile leer, einzige Zeile dieses Namens; bei zwei Zeilen keine Wahl
  C_Spell.GetSpellSubtext = function() return "Apprentice" end
  GetTrainerServiceInfo = function() return "Fireball", nil, "available" end
  bought = {}; fire("TRAINER_SHOW")
  check("Lehrer: Beruf ohne Rang in der Liste", #bought == 1, table.concat(bought, ","))
  GetNumTrainerServices = function() return 2 end
  bought = {}; fire("TRAINER_SHOW")
  check("Lehrer: zwei ununterscheidbare Zeilen, kein Kauf", #bought == 0, table.concat(bought, ","))
  cached, later, bought = false, {}, {}
  fire("TRAINER_SHOW"); fire("TRAINER_CLOSED"); cached = true
  if later[1] then later[1]() end
  check("Lehrer: Fenster inzwischen zu, kein Kauf", #bought == 0, table.concat(bought, ","))
  GetTrainerServiceInfo, GetNumTrainerServices, C_Spell.GetSpellSubtext, C_Spell.GetSpellName = oldInfo, oldNum, oldSub, oldName
  C_Spell.IsSpellDataCached, C_Spell.RequestLoadSpellData, C_Timer.After = oldCached, oldLoad, oldTimer
end
-- Flugmeister: bekannte Punkte merken, Ziel des fly-Schritts wählen
ns.Runner.Shown = function() return { { route = { id = "t", s = { { a = { { "fly", to = "Astranaar" } } } } }, si = 1, kind = "main" } } end
local took
NumTaxiNodes = function() return 3 end
TaxiNodeName = function(i) return ({ "Auberdine, Darkshore", "Astranaar, Ashenvale", "Theramore, Dustwallow Marsh" })[i] end
TaxiNodeGetType = function(i) return ({ "CURRENT", "REACHABLE", "DISTANT" })[i] end
TakeTaxiNode = function(i) took = i end
fire("TAXIMAP_OPENED")
check("Flug: Ziel des Schritts wird gewählt", took == 2, tostring(took))
check("Flug: bekannte Flugpunkte gemerkt, unbekannte nicht", ns.KnowsTaxi("Auberdine") and ns.KnowsTaxi("Astranaar") and not ns.KnowsTaxi("Theramore"))
check("fp-Schritt für bekannten Flugpunkt gilt als erledigt", ns.Progress.Done({ "fp", to = "Auberdine" }, { routeId = "t", si = 1, ai = 1 }) == true
  and ns.Progress.Done({ "fp", to = "Theramore" }, { routeId = "t", si = 1, ai = 1 }) == false)
ns.Runner.Shown = realShown
-- Reiseplaner auf einem Kontinent: Spieler in Auberdine, Ziel bei Astranaar (echte Flugdaten)
local goal = { "goto", m = 1440, x = -300, y = 2800, w = true, ci = 1 }
playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
C_Item.GetItemCount = function() return 0 end
ns.cdb.taxi = {}
check("Reise: ohne bekannte Flugpunkte kein Flugvorschlag", ns.Travel.Plan(goal) == nil)
ns.cdb.taxi = { ["Auberdine, Darkshore"] = true, ["Astranaar, Ashenvale"] = true }
local fp = ns.Travel.Plan(goal)
check("Reise: Flug Auberdine -> Astranaar wird vorgeschlagen", fp and #fp == 3 and fp[1].kind == "goto"
  and fp[1].text:find("Auberdine", 1, true) and fp[2].kind == "ride" and fp[2].text:find("Astranaar", 1, true)
  and ns.Travel.flyTarget == "Astranaar, Ashenvale", fp and (fp[1].text .. " | " .. fp[2].text .. " | " .. tostring(fp[3].sub)) or "kein Plan")
check("Reise: am Flugmeister ist die erste Etappe erledigt", fp and fp[1].done == true)
-- Audit 2026-11-17: beritten rechnet der Plan mit Reitgeschwindigkeit (vorher immer 7 Yards/s zu Fuß)
do
  local function Saved(plan) return plan and tonumber((plan[#plan].sub or ""):match("(%d+)")) or 0 end
  local onFoot = Saved(fp)
  local speed = GetUnitSpeed
  GetUnitSpeed = function() return 14 end
  ns.RunSpeed()
  playerPos[1] = playerPos[1] + 1 -- anderer Cache-Schlüssel
  local mounted = Saved(ns.Travel.Plan(goal))
  GetUnitSpeed = speed
  ns.RunSpeed()
  playerPos[1] = playerPos[1] - 1
  check("Reise: beritten kleinere Ersparnis durch den Flug als zu Fuß", onFoot > 0 and mounted < onFoot,
    ("zu Fuß %d min, beritten %d min"):format(onFoot, mounted))
  -- Regression 2026-11-17: Fluggeschwindigkeit (Greif) wird nicht als Reisegeschwindigkeit übernommen
  local onTaxi = UnitOnTaxi
  UnitOnTaxi = function() return true end
  GetUnitSpeed = function() return 30 end
  local inFlight = ns.RunSpeed()
  UnitOnTaxi, GetUnitSpeed = onTaxi, speed
  check("Geschwindigkeit: im Flug nicht übernommen", inFlight < 30, tostring(inFlight))
end
-- Audit 2026-11-17: Flug nur über bekannte Zwischenpunkte. Thalanaar -> Rut'theran führt über Feathermoon und
-- Auberdine; die Daten hatten dafür eine Gesamtzeit als Direktkante, der Plan schlug den Flug ohne die
-- Zwischenpunkte vor, und die Flugkarte bot ihn nicht an.
do
  local taxi = ns.cdb.taxi
  local thal = UltimaFlightData.A[31]
  local rut = UltimaFlightData.A[27]
  local saveX, saveY = playerPos[1], playerPos[2]
  playerPos[1], playerPos[2], playerPos[3] = thal.x, thal.y, 1
  local far = { "goto", m = 1438, x = rut.x + 5, y = rut.y + 5, w = true, ci = 1 }
  ns.cdb.taxi = { ["Thalanaar, Feralas"] = true, ["Rut'theran Village, Teldrassil"] = true }
  ns.Travel.Plan(far)
  local without = ns.Travel.flyTarget
  ns.cdb.taxi = { ["Thalanaar, Feralas"] = true, ["Rut'theran Village, Teldrassil"] = true,
    ["Feathermoon, Feralas"] = true, ["Auberdine, Darkshore"] = true }
  ns.Travel.Plan(far)
  local with = ns.Travel.flyTarget
  check("Flug: ohne bekannte Zwischenpunkte kein Flug nach Rut'theran, mit ihnen schon",
    without ~= "Rut'theran Village, Teldrassil" and with == "Rut'theran Village, Teldrassil",
    ("ohne: %s, mit: %s"):format(tostring(without), tostring(with)))
  ns.cdb.taxi = taxi
  playerPos[1], playerPos[2] = saveX, saveY
end
playerPos[1], playerPos[2] = -280, 2830
check("Reise: am Ziel-Flugpunkt kein Vorschlag mehr", ns.Travel.Plan(goal) == nil and ns.Travel.flyTarget == nil)
-- kurzer Weg: laufen
playerPos[1], playerPos[2] = 560, 6340
check("Reise: kurzer Weg ohne Flug", ns.Travel.Plan({ "goto", m = 1439, x = 500, y = 6000, w = true, ci = 1 }) == nil)
-- Ruhestein: gebunden in Astranaar, bereit, Spieler weit weg ohne Flugpunkt in der Naehe
ns.cdb.taxi = { ["Astranaar, Ashenvale"] = true }
playerPos[1], playerPos[2] = 2000, 7000
C_Item.GetItemCount = function(i) return i == 6948 and 1 or 0 end
GetBindLocation = function() return "Astranaar" end
C_Container.GetItemCooldown = function() return 0, 0 end
local hp = ns.Travel.Plan(goal)
check("Reise: Ruhestein nach Astranaar wird vorgeschlagen", hp and hp[1].kind == "ride" and hp[1].icon == "home", hp and hp[1].text or "kein Plan")
C_Container.GetItemCooldown = function() return 100, 3600 end
local hp2 = ns.Travel.Plan(goal)
check("Reise: Ruhestein auf Abklingzeit wird nicht vorgeschlagen", not (hp2 and hp2[1].icon == "home"))
GetBindLocation = function() return "Goldshire" end
C_Item.GetItemCount = function() return 0 end
ns.cdb.taxi = {}
-- Fußwege zwischen Zonen über Zonenübergänge statt Luftlinie (Bericht 2026-12-02): Ziel in den Schimmernden Ebenen,
-- bekannt Theramore und Thalanaar. Luftlinie liegt Theramore näher, zu Fuß führt der Weg aber über das Brachland und
-- den Großen Aufzug; Thalanaar grenzt direkt an Tausend Nadeln. Übergänge hier als feste Weltpunkte.
do
  local realWP, realData, realMap = ns.State.WorldPoint, UltimaWalkData, C_Map.GetBestMapForUnit
  local world = {}
  local function Cross(m1, x1, y1, m2, x2, y2)
    local i = #world + 1
    world[m1 .. ":" .. i .. ":1"] = { x1, y1 }
    world[m2 .. ":" .. i .. ":2"] = { x2, y2 }
    return { m1, i, 1, m2, i, 2 }
  end
  UltimaWalkData = {
    Cross(1444, -900, -4450, 1441, -1000, -4550),   -- Feralas - Tausend Nadeln bei Thalanaar
    Cross(1445, -3000, -3300, 1413, -2900, -3200),  -- Düstermarschen - Brachland
    Cross(1413, -1500, -4000, 1441, -1600, -4100),  -- Brachland - Tausend Nadeln (Großer Aufzug)
  }
  -- Kreuzungen Prozent-Schlüssel -> fester Weltpunkt; alles andere wie bisher
  ns.State.WorldPoint = function(a)
    local w = not a.w and a.m and world[a.m .. ":" .. tostring(a.x) .. ":" .. tostring(a.y)]
    if w then return w[1], w[2], 1 end
    return realWP(a)
  end
  ns.Travel.ResetWalk()
  C_Map.GetBestMapForUnit = function() return 1439 end
  local flats = { "goto", m = 1441, x = -3865, y = -6225, w = true, ci = 1 }
  -- Luftlinie gegen Zonenweg
  local thal, thera = UltimaFlightData.A[31], UltimaFlightData.A[32]
  local dThal = ns.Travel.WalkDistance(1, thal.x, thal.y, flats.x, flats.y, thal.m, 1441)
  local dThera = ns.Travel.WalkDistance(1, thera.x, thera.y, flats.x, flats.y, thera.m, 1441)
  check("Fußweg: Flugpunkte tragen ihre Karte (Thalanaar Feralas, Theramore Düstermarschen)", thal.m == 1444 and thera.m == 1445,
    tostring(thal.m) .. "/" .. tostring(thera.m))
  check("Fußweg: zu den Schimmernden Ebenen ist Thalanaar näher als Theramore", dThal < dThera,
    ("Thalanaar %.0f yd, Theramore %.0f yd"):format(dThal, dThera))
  check("Fußweg: in derselben Zone und ohne Karte bleibt die Luftlinie",
    ns.Travel.WalkDistance(1, 0, 0, 300, 400, 1441, 1441) == 500 and ns.Travel.WalkDistance(1, 0, 0, 300, 400, nil, 1441) == 500)
  check("Fußweg: Zonen ohne Übergang in den Daten -> Luftlinie", ns.Travel.WalkDistance(1, 0, 0, 300, 400, 1447, 1441) == 500)
  -- Filter: Paare über 1000 Yards (Schiff, Tod, Sprung) und Welt-/Kontinentkarten bilden keinen Übergang
  local synth = UltimaWalkData
  UltimaWalkData = {
    { 1440, 0, 0, 1442, 0, 1500, 1 },        -- 1500 yd: verworfen
    { 1414, 0, 0, 1442, 100, 0, 1 },         -- Kontinentkarte: verworfen
    { 1440, 5000, 0, 1442, 5100, 0, 1 },     -- 100 yd: gilt
  }
  ns.Travel.ResetWalk()
  local viaNear = ns.Travel.WalkDistance(1, 0, 0, 0, 1500, 1440, 1442)
  check("Fußweg: Übergang über 1000 yd zählt nicht, der nahe gilt (Umweg)", viaNear > 9000,
    ("%.0f yd"):format(viaNear))
  check("Fußweg: Kontinentkarte ist keine Zone", ns.Travel.WalkDistance(1, 0, 0, 100, 0, 1414, 1442) == 100)
  UltimaWalkData = synth
  ns.Travel.ResetWalk()
  -- Planer: von Auberdine aus, bekannt Auberdine, Feathermoon, Thalanaar, Theramore -> Flug nach Thalanaar (mit Luftlinie
  -- wäre es Theramore: Direktflug 675 s plus 462 s Fußweg gegen 635 s Flug plus 658 s Fußweg)
  local taxi = ns.cdb.taxi
  ns.cdb.taxi = { ["Auberdine, Darkshore"] = true, ["Feathermoon, Feralas"] = true, ["Thalanaar, Feralas"] = true,
    ["Theramore, Dustwallow Marsh"] = true }
  local saveX, saveY, saveC = playerPos[1], playerPos[2], playerPos[3]
  local auberdine = UltimaFlightData.A[26]
  playerPos[1], playerPos[2], playerPos[3] = auberdine.x, auberdine.y, 1
  ns.Travel.Plan(flats)
  check("Reise: Schimmernde Ebenen -> Flug nach Thalanaar, nicht Theramore", ns.Travel.flyTarget == "Thalanaar, Feralas",
    tostring(ns.Travel.flyTarget))
  ns.cdb.taxi = taxi
  playerPos[1], playerPos[2], playerPos[3] = saveX, saveY, saveC
  ns.State.WorldPoint, UltimaWalkData, C_Map.GetBestMapForUnit = realWP, realData, realMap
  ns.Travel.ResetWalk()
  -- echte Daten (Weltpunkte der Routen): Stormwind liegt in der Stadt, Tausend Nadeln grenzt an Feralas und Tanaris
  check("Fußweg: Flugpunkt Stormwind trägt die Stadtkarte", UltimaFlightData.A[2].m == 1453, tostring(UltimaFlightData.A[2].m))
  local function Links(a, b)
    for _, c in ipairs(REAL_WALK) do
      if c[7] and ((c[1] == a and c[4] == b) or (c[1] == b and c[4] == a)) then return true end
    end
    return false
  end
  check("Fußweg: echte Übergänge Tausend Nadeln - Feralas und - Tanaris (Weltpunkte)", Links(1441, 1444) and Links(1441, 1446))
  local noCont = true
  for _, c in ipairs(REAL_WALK) do if c[1] == 1414 or c[4] == 1414 or c[1] == 1415 or c[4] == 1415 then noCont = false end end
  check("Fußweg: keine Kontinentkarten in den Übergängen", noCont)
  -- Dun Morogh -> Sumpfland gibt es nur per Sprung-/Todestrick über die Berge, keinen Weg
  local noTrick = true
  for _, c in ipairs(REAL_WALK) do
    if (c[1] == 1426 and c[4] == 1437) or (c[1] == 1437 and c[4] == 1426) then noTrick = false end
  end
  check("Fußweg: kein Übergang Dun Morogh - Sumpfland (nur Trick über die Berge)", noTrick)
  -- Brennende Steppe - Rotkammgebirge ist ein echter Weg und bleibt
  check("Fußweg: echter Übergang Brennende Steppe - Rotkammgebirge bleibt", Links(1428, 1433))
end

-- Ruhestein schon vorher gebunden (kein HEARTHSTONE_BOUND im Schritt): Wetlands 23-24, "Set your Hearthstone
-- to Menethil Harbor" ohne bindlocation in der Quelle. Gebunden in Menethil -> erledigt, sonst offen.
do
  local homeA, homeSi, homeRoute
  for _, r in ipairs(ns.routes) do
    for si, s in ipairs(r.s) do
      for _, a in ipairs(s.a) do
        if not homeA and a[1] == "home" and not a.area and (a.t or ""):find("Menethil Harbor", 1, true) then
          homeA, homeSi, homeRoute = a, si, r
        end
      end
    end
  end
  local ctx = homeRoute and { routeId = homeRoute.id, si = homeSi, ai = 1 }
  GetBindLocation = function() return "Menethil Harbor" end
  local bound = homeA and ns.Progress.Done(homeA, ctx)
  GetBindLocation = function() return "Goldshire" end
  local elsewhere = homeA and ns.Progress.Done(homeA, ctx)
  check("Ruhestein: vorher in Menethil gebunden zählt als erledigt, woanders nicht",
    homeA and bound == true and elsewhere == false,
    homeA and ("Menethil " .. tostring(bound) .. ", Goldshire " .. tostring(elsewhere)) or "Schritt fehlt")
end
-- Audit 2026-11-16, Reiseplaner
do
  local T = ns.Travel
  -- a) Fähren nach Fraktion: ein Horde-Charakter bekommt keinen Hafen aus Allianz-Routen
  local allianceDock
  for _, t in ipairs(UltimaTravelData) do
    if t.f == "A" and t.w and t.ci == 1 then allianceDock = t break end
  end
  local faction = UnitFactionGroup
  UnitFactionGroup = function() return "Horde" end
  playerPos[1], playerPos[2], playerPos[3] = allianceDock.x, allianceDock.y, 1
  local hplan = T.Plan({ "goto", m = allianceDock.dest, x = 50, y = 50 })
  local usesAlliance = false
  for _, t in ipairs(UltimaTravelData) do
    if hplan and hplan[1].point and t.f == "A" and t.w and t.x == hplan[1].point.x and t.y == hplan[1].point.y then usesAlliance = true end
  end
  check("Reise: Horde bekommt keinen Allianz-Hafen", allianceDock ~= nil and not usesAlliance,
    hplan and hplan[1].text .. " Karte " .. tostring(hplan[1].point and hplan[1].point.m) or "kein Plan")
  UnitFactionGroup = faction
  check("Reise: Allianz nutzt den Allianz-Hafen weiter", (function()
    local ap = T.Plan({ "goto", m = allianceDock.dest, x = 50, y = 50 })
    return ap and ap[1].point and ap[1].point.x == allianceDock.x
  end)())

  -- b) Altes Flugziel verfällt, sobald ein Plan ohne Flug entsteht (sonst Auto-Flug zum falschen Ziel)
  ns.cdb.taxi = { ["Auberdine, Darkshore"] = true, ["Astranaar, Ashenvale"] = true }
  playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
  T.Plan(goal)
  local before = T.flyTarget
  playerPos[1], playerPos[2], playerPos[3] = 1300, -8600, 0
  T.Plan({ "goto", m = 1439, x = 900, y = 6500, w = true, ci = 1 })
  check("Reise: Flugziel verfällt bei Plan zu anderem Kontinent", before == "Astranaar, Ashenvale" and T.flyTarget == nil,
    tostring(before) .. " -> " .. tostring(T.flyTarget))
  T.flyTarget = "Astranaar, Ashenvale"
  T.Plan(nil)
  check("Reise: Flugziel verfällt ohne Wegpunkt", T.flyTarget == nil, tostring(T.flyTarget))

  -- c) Ruhestein, dann Flug: der Flug gehört zum Plan und wird als Flugziel gemerkt
  local flights = T.Flights()
  local astr
  for id, node in pairs(flights) do if node.n == "Astranaar, Ashenvale" then astr = id end end
  local farId, farDist
  for dest in pairs(flights[astr].t) do
    local node = flights[dest]
    if node and node.ci == 1 then
      local d = math.sqrt((node.x - 2000) ^ 2 + (node.y - 7000) ^ 2) + math.sqrt((node.x - flights[astr].x) ^ 2 + (node.y - flights[astr].y) ^ 2)
      if not farDist or d > farDist then farId, farDist = dest, d end
    end
  end
  ns.cdb.taxi = { ["Astranaar, Ashenvale"] = true, [flights[farId].n] = true }
  playerPos[1], playerPos[2], playerPos[3] = 2000, 7000, 1
  C_Item.GetItemCount = function(i) return i == 6948 and 1 or 0 end
  GetBindLocation = function() return "Astranaar" end
  C_Container.GetItemCooldown = function() return 0, 0 end
  local far = flights[farId]
  local hf = T.Plan({ "goto", m = 1440, x = far.x + 5, y = far.y + 5, w = true, ci = 1 })
  check("Reise: Ruhestein und Flug -> beide Etappen, Flugziel gemerkt", hf and hf[1].icon == "home" and hf[2].kind == "ride"
    and hf[2].icon == "fly" and T.flyTarget == far.n,
    hf and (hf[1].text .. " | " .. hf[2].text .. " | " .. tostring(T.flyTarget)) or "kein Plan")

  -- d) Ruhestein im deutschen Client: Ort in Client-Sprache, Abgleich über den gesehenen Namen des Flugpunkts
  ns.cdb.taxi = { ["Astranaar, Ashenvale"] = true }
  ns.cdb.taxiNames = { [astr] = "Astranaar, Eschental" }
  GetBindLocation = function() return "Astranaar" end
  T.Plan(goal) -- gleicher Ort in beiden Sprachen: Vergleich darf nicht schaden
  ns.cdb.taxiNames = { [astr] = "Astranar-DE, Eschental" }
  GetBindLocation = function() return "Astranar-DE" end
  playerPos[1], playerPos[2] = 2100, 7000 -- andere Position: kein gemerkter Plan aus dem Aufruf davor
  local de = T.Plan(goal)
  check("Reise: Ruhestein mit Ort in Client-Sprache wird erkannt", de and de[1].icon == "home", de and de[1].text or "kein Plan")
  ns.cdb.taxiNames = {}
  GetBindLocation = function() return "Goldshire" end
  C_Item.GetItemCount = function() return 0 end
  C_Container.GetItemCooldown = function() return 100, 3600 end
  ns.cdb.taxi = {}

  -- e) Ziel ohne Fährverbindung (eigener Kontinent): Pfeil zeigt keine Überfahrt
  local realWaypoint = ns.Runner.Waypoint
  ns.Runner.Waypoint = function() return { "goto", m = 1439, x = 10, y = 10, w = true, ci = 77 } end
  playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
  ns.Nav.Update({ route = { id = "t", s = {} }, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 })
  check("Reise: ohne Fährverbindung keine Anzeige 'Überfahrt'", ns.Nav.onRide == false, tostring(ns.Nav.onRide))
  ns.Runner.Waypoint = realWaypoint
end
-- Gefahr: Gegner 3+ Level ueber dem Spieler (Darkshore-Murlocs 19/20 bei Level 16, 2026-11-10)
local myLevel = UnitLevel("player")
local plateLevels = { e1 = myLevel + 4, e2 = myLevel + 3, e3 = myLevel + 1 }
C_NamePlate.GetNamePlates = function() return { { namePlateUnitToken = "e1" }, { namePlateUnitToken = "e2" }, { namePlateUnitToken = "e3" } } end
local realExists, realLevel = UnitExists, UnitLevel
UnitExists = function(u) return plateLevels[u] ~= nil or (realExists and realExists(u)) end
UnitLevel = function(u) return plateLevels[u] or realLevel(u) end
UnitCanAttack = function() return true end
UnitIsDead = function() return false end
local _, dangerAlerts = ns.Bonus.Tiles()
local danger
for _, a in ipairs(dangerAlerts) do if a.state == "bad" and a.text:find(tostring(myLevel + 4), 1, true) then danger = a end end
check("Gefahr: Warnung bei Gegnern 3+ Level drueber", danger ~= nil and danger.tip:find("2 ", 1, true) ~= nil, danger and danger.text or "keine Warnung")
plateLevels = { e3 = myLevel + 1 }
C_NamePlate.GetNamePlates = function() return { { namePlateUnitToken = "e3" } } end
_, dangerAlerts = ns.Bonus.Tiles()
local still = false
for _, a in ipairs(dangerAlerts) do if a.text:find("Gefahr", 1, true) or a.text:find("Danger", 1, true) then still = true end end
check("Gefahr: keine Warnung bei Gegnern auf deinem Level", not still)
C_NamePlate.GetNamePlates = function() return {} end
UnitExists, UnitLevel = realExists, realLevel
-- Stockwerk (Wizbang Cranktoggle im Gasthaus Auberdine, 2026-11-10): am Ziel, aber ein Stockwerk tiefer
C_QuestLog.IsOnQuest = function() return false end
C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 3524 or q == 963 end
ns.cdb.route, ns.cdb.pointer, ns.cdb.open = "A:route:14-16 Darkshore", { ["A:route:14-16 Darkshore"] = 7 }, {}
playerPos[1], playerPos[2], playerPos[3] = 519.74, 6406.1, 1
ns.db.lang = "deDE"; ns.ApplyLanguage(); ns.Update()
UltimaArrow._OnUpdate(UltimaArrow, 1)
check("Stockwerk: Daten kennzeichnen Schritt 7 als oben", ns.view.main == 7 and ns.view.route.s[7].fl == "up", "Schritt " .. tostring(ns.view.main))
check("Stockwerk: Pfeil sagt \"Oben\" statt \"Am Ziel\"", UltimaArrow.dist._text == "Oben", tostring(UltimaArrow.dist._text))
check("Stockwerk: Tipp nennt das Stockwerk", type(p.tip._text) == "string" and p.tip._text:find("Stockwerk über dir", 1, true) ~= nil, tostring(p.tip._text):sub(-70))
local rowSays = false
for _, f in ipairs(created) do if f.text and f._shown and type(f.text._text) == "string" and f.text._text:find("Oben", 1, true) then rowSays = true end end
check("Stockwerk: Ziel-Zeile trägt den Zusatz \"Oben\"", rowSays)
-- Ziel/Abgabe einer Quest, die du weder hast noch abgegeben hast (Klassenquest anderer Klasse in einem
-- allgemeinen Schritt, Quest der Gegenfraktion): keine graue Zeile (Logikprüfung 2026-11-30)
do
  local before, realEval = ns.Runner.Shown, ns.Runner.Evaluate
  local onLog, turned = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  local st = { a = { { "complete", q = 94466, o = 1, t = "Fire Tar (Call of Fire)" }, { "turnin", q = 8232, t = "Turn in The Green Drake" },
    { "complete", q = 983, o = 1, t = "Eigenes Ziel" } } }
  ns.Runner.Shown = function() return { { route = { id = "t", s = { st } }, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = { id = "t", s = { st }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  C_QuestLog.IsOnQuest = function(q) return q == 983 end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  ns.Update()
  local rows = {}
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.full) == "string" then rows[#rows + 1] = f.full end
  end
  local all = table.concat(rows, " | ")
  check("Fremde Quest: keine graue Ziel- oder Abgabezeile", not all:find("Fire Tar", 1, true) and not all:find("8232", 1, true), all)
  check("Fremde Quest: eigenes Ziel steht weiter da", all:find("Eigenes Ziel", 1, true) ~= nil or all:find("983", 1, true) ~= nil, all)
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 8232 end
  ns.Update()
  rows = {}
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.full) == "string" then rows[#rows + 1] = f.full end
  end
  -- Quest, die die Route selbst annimmt (später oder im selben Schritt): Ziel und Vorab-Sammeln bleiben sichtbar
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  local own = { a = { { "collect", i = 4306, n = 3, q = 2746, t = "Silk Cloth sammeln" }, { "complete", q = 983, o = 1, t = "Eigenes Ziel" } } }
  local later = { a = { { "accept", q = 2746, t = "Accept Klassenfremd nein" } } }
  ns.Runner.Shown = function() return { { route = { id = "t2", s = { own, later } }, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = { id = "t2", s = { own, later }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  ns.Update()
  local seenCollect = false
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.full) == "string" and f.full:find("4306", 1, true) then seenCollect = true end
    if f.icon and f.text and f._shown and type(f.full) == "string" and f.full:find("Silk", 1, true) then seenCollect = true end
  end
  check("Vorab-Sammeln für eine später angenommene Quest bleibt sichtbar", seenCollect)
  -- Vorschau: Ziel einer Quest, die der aktuelle Schritt annimmt, steht im "Next"
  local step1 = { a = { { "accept", q = 1033, t = "Accept Elune's Tear" } } }
  local step2 = { a = { { "complete", q = 1033, o = 1, t = "Elune's Tear holen" } } }
  local r2 = { id = "t3", n = "T3", s = { step1, step2 } }
  ns.Runner.Shown = function() return { { route = r2, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = r2, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  local nextMain = ns.Runner.NextMain
  ns.db.showNext = true
  ns.Update()
  check("Vorschau: Ziel der gerade angenommenen Quest steht da", p.nextText._shown == true
    and tostring(p.nextText._text):find("Elune", 1, true) ~= nil, tostring(p.nextText._text))
  ns.Runner.Shown = function() return { { route = { id = "t", s = { st } }, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = { id = "t", s = { st }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 8232 end
  ns.Update()
  check("Abgegebene Quest: Zeile bleibt (erledigt)", table.concat(rows, " | "):find("8232", 1, true) ~= nil, table.concat(rows, " | "))
  ns.Runner.Shown, ns.Runner.Evaluate = before, realEval
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onLog, turned
  ns.Update()
end
-- Quest-Items und Kurzbeschreibung (Auftrag 2026-12-02): Sammel-Zeile zeigt das Item mit Tooltip und Link;
-- unter der ersten Zeile einer angenommenen Quest steht ihr Questziel-Text aus dem Questlog (Client-Sprache)
do
  local before, realEval = ns.Runner.Shown, ns.Runner.Evaluate
  local onLog, turned = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  local realIndex, realText, realSelect, realSel = C_QuestLog.GetLogIndexForQuestID, GetQuestLogQuestText, SelectQuestLogEntry, GetQuestLogSelection
  local realModified, realTip, realCount, realQI = HandleModifiedItemClick, GameTooltip, C_Item.GetItemCount, ns.db.questInfo
  local goalText = "Sammelt 8 Gnollpfoten und bringt sie zu Wachmann Thomas nach Elwynn."
  local st = { a = { { "collect", i = 782, n = 8, q = 47 }, { "complete", q = 47, o = 1, t = "Gnollpfoten" },
    { "turnin", q = 47, t = "Turn in Gold Dust Exchange" } } }
  ns.Runner.Shown = function() return { { route = { id = "ti", s = { st } }, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = { id = "ti", s = { st }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  C_QuestLog.IsOnQuest = function(q) return q == 47 end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  C_Item.GetItemCount = function() return 2 end
  -- moderne Abfrage: Index aus der Quest-ID, Text mit Index
  local selected
  C_QuestLog.GetLogIndexForQuestID = function(q) return q == 47 and 5 or nil end
  GetQuestLogQuestText = function(i) if i == 5 then return "Lange Beschreibung", goalText end return nil end
  ns.db.questInfo = true
  ns.Update()
  local function Shown()
    local itemBtn, goals = nil, {}
    for _, f in ipairs(created) do
      if f.itemId and f._shown then itemBtn = f end
      if f.goal and f._shown and f.goal._shown then goals[#goals + 1] = f.goal._text end
    end
    return itemBtn, goals
  end
  local itemBtn, goals = Shown()
  check("Quest-Item: Sammel-Zeile zeigt das Item-Symbol", itemBtn ~= nil and itemBtn.itemId == 782, tostring(itemBtn and itemBtn.itemId))
  check("Kurzbeschreibung: einmal je Quest unter ihrer Zeile", #goals == 1 and goals[1] == goalText, #goals .. ": " .. tostring(goals[1]))
  -- Tooltip zeigt das Item, Shift-Klick verlinkt
  local tipItem, linked
  GameTooltip = setmetatable({ SetItemByID = function(_, id) tipItem = id end }, { __index = function() return function() end end })
  HandleModifiedItemClick = function(link) linked = link; return true end
  local infoBefore = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(id) return "Gnollpfote", "|cffffffff|Hitem:" .. id .. "::::::::|h[Gnollpfote]|h|r" end
  if itemBtn then
    itemBtn._OnEnter(itemBtn)
    itemBtn._OnClick(itemBtn, "LeftButton")
  end
  check("Quest-Item: Tooltip zeigt das Item", tipItem == 782, tostring(tipItem))
  check("Quest-Item: Klick mit Umschalt/Strg geht an das Spiel (Link, Anprobe)", type(linked) == "string" and linked:find("|Hitem:782", 1, true) ~= nil, tostring(linked))
  C_Item.GetItemInfo = infoBefore
  GameTooltip = realTip
  -- alte Abfrage: Text nur über die Auswahl; die Auswahl wird zurückgesetzt
  C_QuestLog.GetLogIndexForQuestID = nil
  GetQuestLogIndexByID = function(q) return q == 47 and 7 or 0 end
  GetQuestLogSelection = function() return 2 end
  SelectQuestLogEntry = function(i) selected = i end
  GetQuestLogQuestText = function(i) if i == nil and selected == 7 then return "Lang", goalText .. " (alt)" end return nil end
  ns.Text.ResetGoals()
  ns.Update()
  _, goals = Shown()
  check("Kurzbeschreibung: alte Questlog-Abfrage, Auswahl zurückgesetzt", goals[1] == goalText .. " (alt)" and selected == 2,
    tostring(goals[1]) .. ", Auswahl " .. tostring(selected))
  -- Client überhört den Index und liefert die gewählte Quest: Text kommt trotzdem von der eigenen Quest
  -- (Release-Prüfung 2026-12-04)
  selected = 2
  GetQuestLogSelection = function() return selected end
  GetQuestLogQuestText = function() return "x", selected == 7 and goalText or "Text einer anderen Quest" end
  C_QuestLog.GetLogIndexForQuestID = function() return 7 end
  ns.Text.ResetGoals()
  ns.Update()
  _, goals = Shown()
  check("Kurzbeschreibung: Client ohne Index-Argument liefert nicht den Text der gewählten Quest",
    goals[1] == goalText and selected == 2, tostring(goals[1]) .. ", Auswahl " .. tostring(selected))
  GetQuestLogSelection = function() return 2 end
  -- Kürzung: lange Texte enden an einer Wortgrenze mit Auslassung
  local long = ("Töte die Gnolle im Wald und sammle ihre Pfoten. "):rep(8)
  C_QuestLog.GetLogIndexForQuestID = function() return 5 end
  GetQuestLogQuestText = function() return "x", long end
  ns.Text.ResetGoals()
  ns.Update()
  _, goals = Shown()
  check("Kurzbeschreibung: gekürzt auf höchstens 160 Zeichen, Ende mit Auslassung",
    goals[1] ~= nil and utf8.len(goals[1]) <= 161 and goals[1]:sub(-3) == "…", tostring(goals[1] and utf8.len(goals[1])))
  -- Sammeln erledigt, Abgabe offen: Beschreibung wandert an die erste offene Zeile (Code-Prüfung 2026-12-02)
  C_QuestLog.GetLogIndexForQuestID = function() return 5 end
  GetQuestLogQuestText = function() return "x", goalText end
  ns.Text.ResetGoals()
  C_Item.GetItemCount = function() return 8 end
  C_QuestLog.IsComplete = function(q) return q == 47 end
  ns.Update()
  _, goals = Shown()
  check("Kurzbeschreibung: Sammeln erledigt -> steht an der offenen Abgabe", #goals == 1 and goals[1] == goalText, #goals .. " sichtbar")
  C_QuestLog.IsComplete = nil
  C_Item.GetItemCount = function() return 2 end
  -- leerer Zieltext: gemerkt, Auswahl im Questlog höchstens einmal je Quest umgestellt
  local textCalls, selects = 0, 0
  GetQuestLogQuestText = function() textCalls = textCalls + 1; return "x", "" end
  SelectQuestLogEntry = function() selects = selects + 1 end
  GetQuestLogSelection = function() return 0 end
  ns.Text.ResetGoals()
  for _ = 1, 5 do ns.Update() end
  check("Kurzbeschreibung: leerer Text wird nicht jede Sekunde neu gelesen", textCalls <= 2 and selects <= 2,
    textCalls .. " Abfragen, " .. selects .. " Auswahlwechsel")
  -- Klick ohne geladenen Link: nichts in den Chat, Daten anfordern
  local requested, linked2 = nil, nil
  local realInfo, realReq = C_Item.GetItemInfo, C_Item.RequestLoadItemDataByID
  C_Item.GetItemInfo = function() return nil end
  C_Item.RequestLoadItemDataByID = function(id) requested = id end
  HandleModifiedItemClick = function(link) linked2 = link; return true end
  ns.Update()
  itemBtn = Shown()
  if itemBtn then itemBtn._OnClick(itemBtn, "LeftButton") end
  check("Quest-Item: ohne geladenen Link kein Rohtext im Chat, Daten angefordert", linked2 == nil and requested == 782,
    tostring(linked2) .. " / " .. tostring(requested))
  C_Item.GetItemInfo, C_Item.RequestLoadItemDataByID = realInfo, realReq
  -- Symbol im Datentext und Item-Knopf: kein doppeltes Symbol
  st.a[1] = { "use", i = 9241, t = "Use the |T133056:0|t[Sacred Mallet] on the altar" }
  ns.Update()
  local useRow
  for _, f in ipairs(created) do
    if f.itemId == 9241 and f._shown then useRow = true end
  end
  local doubled = false
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.text._text) == "string" and f.text._text:find("Sacred Mallet", 1, true)
      and f.text._text:find("|T", 1, true) then doubled = true end
  end
  check("Quest-Item: Symbol im Text entfällt, wenn der Item-Knopf es zeigt", useRow == true and not doubled)
  st.a[1] = { "collect", i = 782, n = 8, q = 47 }
  -- abgeschaltet: keine Beschreibung, Item bleibt
  ns.db.questInfo = false
  ns.Update()
  itemBtn, goals = Shown()
  check("Kurzbeschreibung: Schalter aus blendet sie aus, Item bleibt", #goals == 0 and itemBtn ~= nil, #goals .. " Beschreibungen")
  -- Quest nicht im Log: keine Beschreibung (nichts zu lesen)
  ns.db.questInfo = true
  C_QuestLog.IsOnQuest = function() return false end
  ns.Update()
  _, goals = Shown()
  check("Kurzbeschreibung: nur für angenommene Quests", #goals == 0, #goals .. " Beschreibungen")
  ns.Runner.Shown, ns.Runner.Evaluate = before, realEval
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onLog, turned
  C_QuestLog.GetLogIndexForQuestID, GetQuestLogQuestText, SelectQuestLogEntry, GetQuestLogSelection = realIndex, realText, realSelect, realSel
  HandleModifiedItemClick, C_Item.GetItemCount, ns.db.questInfo = realModified, realCount, realQI
  ns.Text.ResetGoals()
  ns.Update()
end
-- Ruhestein als Knopf (Auftrag 2026-12-02): steht "Ruhestein benutzen" an, zeigt der Pfeil statt der Richtung den
-- Ruhestein als geschützten Knopf, ebenso die Zeile im Fenster und die Ruhestein-Etappe des Reiseplans
do
  local before, realEval, realCount, realPlan = ns.Runner.Shown, ns.Runner.Evaluate, C_Item.GetItemCount, ns.Travel.Plan
  local arrowBtn, rowBtn = UltimaHearthButton, UltimaHearthRowButton
  check("Ruhestein: Knöpfe für Pfeil und Fenster gebaut", arrowBtn ~= nil and rowBtn ~= nil)
  local st = { a = { { "hs" } } }
  ns.Runner.Shown = function() return { { route = { id = "th", s = { st } }, si = 1, kind = "main" } } end
  ns.Runner.Evaluate = function() return { route = { id = "th", s = { st }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  local bags = 1
  C_Item.GetItemCount = function(i) if i == 6948 then return bags end return 0 end
  -- Lage der Symbole: das Fenster liegt bei (100, 500), jedes sichtbare Symbol mittig bei (130, 480)
  p.GetLeft = function() return 100 end
  p.GetTop = function() return 500 end
  local placed
  rowBtn.SetPoint = function(_, point, rel, relPoint, x, y) placed = { point, rel, relPoint, x, y } end
  local function Visible(f)
    -- Texturen sind im Spiel ohne Show sichtbar; nur ausdrücklich versteckte nicht
    f.IsVisible = function(s) return s._shown ~= false end
    f.GetCenter = function() return 130, 480 end
  end
  for _, f in ipairs(created) do if f.item then Visible(f.item) end end
  ns.Update()
  for _, f in ipairs(created) do if f.item then Visible(f.item) end end
  ns.Update()
  local hearthRow
  for _, f in ipairs(created) do if f.itemId == 6948 and f._shown then hearthRow = f end end
  check("Ruhestein: Zeile zeigt das Ruhestein-Symbol", hearthRow ~= nil)
  check("Ruhestein: Knopf im Fenster liegt über dem Symbol", rowBtn._shown == true and placed ~= nil
    and placed[1] == "CENTER" and placed[2] == p and placed[4] == 30 and placed[5] == -20,
    placed and (tostring(placed[4]) .. "/" .. tostring(placed[5])) or "nicht gesetzt")
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Ruhestein: Pfeil zeigt den Ruhestein-Knopf statt Richtung oder Häkchen",
    arrowBtn._shown == true and arrowBtn.active == true and not UltimaArrow.tex._shown and not UltimaArrow.check._shown
    and UltimaArrow.dist._text == ns.F("Use your Hearthstone (to %s)", "Goldshire"), tostring(UltimaArrow.dist._text))
  -- Tooltip: das Spiel beschreibt den Ruhestein (mit Bindeort)
  local tipItem
  local realTip = GameTooltip
  GameTooltip = setmetatable({ SetItemByID = function(_, id) tipItem = id end }, { __index = function() return function() end end })
  arrowBtn._OnEnter(arrowBtn)
  check("Ruhestein: Tooltip des Pfeil-Knopfs zeigt den Ruhestein", tipItem == 6948, tostring(tipItem))
  tipItem = nil
  rowBtn._OnEnter(rowBtn)
  check("Ruhestein: Tooltip des Zeilen-Knopfs zeigt den Ruhestein", tipItem == 6948, tostring(tipItem))
  check("Ruhestein: beide Knöpfe benutzen den Ruhestein (Attribute)",
    arrowBtn._attr and arrowBtn._attr.type == "item" and arrowBtn._attr.item == "item:6948"
    and rowBtn._attr and rowBtn._attr.type == "item" and rowBtn._attr.item == "item:6948")
  -- im Kampf versteckt das Spiel die Hüllen beider Knöpfe (Sichtbarkeitstreiber): kein Klickbereich im Kampf
  local drivers = 0
  for _, f in ipairs(created) do if f._driver == "visibility:[combat] hide; show" then drivers = drivers + 1 end end
  check("Ruhestein: Hüllen beider Knöpfe sind im Kampf versteckt (Treiber)", drivers == 2, drivers .. " Treiber")
  -- im Kampf erledigt: geschützte Knöpfe bleiben geschaltet (Hülle versteckt), die Scheibe zeigt wieder normal
  InCombatLockdown = function() return true end
  st.a = { { "complete", q = 47, o = 1 } }
  ns.Update()
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Ruhestein: im Kampf erledigt -> Knopf nicht angefasst, Scheibe wieder normal",
    arrowBtn._shown == true and arrowBtn.active == false and UltimaArrow.dist._text ~= ns.F("Use your Hearthstone (to %s)", "Goldshire"),
    tostring(arrowBtn._shown) .. "/" .. tostring(arrowBtn.active) .. " " .. tostring(UltimaArrow.dist._text))
  check("Ruhestein: im Kampf Zeilen-Knopf nicht angefasst", rowBtn._shown == true)
  -- Ziehen: Loslassen im Kampf fasst den geschützten Pfeil nicht an; Kampfbeginn beendet ein laufendes Ziehen
  local stops = 0
  UltimaArrow.StartMoving = function() end
  UltimaArrow.StopMovingOrSizing = function() stops = stops + 1 end
  UltimaArrow._OnDragStart(UltimaArrow)
  check("Ruhestein: Ziehen startet im Kampf nicht", not UltimaArrow.moving)
  InCombatLockdown = function() return false end
  UltimaArrow._OnDragStart(UltimaArrow)
  fire("PLAYER_REGEN_DISABLED")
  local atStart = stops
  InCombatLockdown = function() return true end
  UltimaArrow.moving = true -- Loslassen im Kampf darf auch ein noch laufendes Ziehen nicht anfassen
  UltimaArrow._OnDragStop(UltimaArrow)
  check("Ruhestein: Kampfbeginn beendet das Ziehen, Loslassen im Kampf nichts", atStart == 1 and stops == 1, atStart .. "/" .. stops .. " Stopps")
  UltimaArrow.moving = nil
  UltimaArrow.StartMoving, UltimaArrow.StopMovingOrSizing = nil, nil
  -- Pfeil ist durch den Knopf geschützt: Aus- und Einblenden im Kampf erst danach
  local shownBefore = ns.db.arrow.shown
  ns.db.arrow.shown = false
  ns.ApplyArrow()
  check("Ruhestein: Pfeil im Kampf nicht versteckt (geschützt)", UltimaArrow._shown == true)
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED")
  check("Ruhestein: nach dem Kampf wird Verstecken nachgeholt", UltimaArrow._shown == false)
  ns.db.arrow.shown = shownBefore
  ns.ApplyArrow()
  check("Ruhestein: nach dem Kampf Zeilen-Knopf weg", rowBtn._shown == false)
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Ruhestein: nach dem Kampf Pfeil-Knopf weg", arrowBtn._shown == false)
  -- kein Ruhestein in den Taschen: kein Knopf
  st.a = { { "hs" } }
  bags = 0
  ns.Update()
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  hearthRow = nil
  for _, f in ipairs(created) do if f.itemId == 6948 and f._shown then hearthRow = f end end
  check("Ruhestein: ohne Ruhestein kein Knopf und kein Symbol", hearthRow == nil and not arrowBtn._shown and not rowBtn._shown)
  -- Reiseplan mit Ruhestein-Etappe: Symbol an der Etappe, Knopf darüber, Pfeil zeigt den Knopf
  bags = 1
  st.a = { { "goto", m = 1429, x = 40, y = 60 } }
  ns.Travel.Plan = function() return { { kind = "ride", icon = "home", text = ns.L["Use your Hearthstone"], done = false } } end
  for _, f in ipairs(created) do if f.mark then Visible(f.mark) end end
  placed = nil
  ns.Update()
  for _, f in ipairs(created) do if f.mark then Visible(f.mark) end end
  ns.Update()
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Ruhestein: Reiseetappe trägt den Knopf", rowBtn._shown == true and placed ~= nil, placed and "gesetzt" or "nicht gesetzt")
  check("Ruhestein: Reiseplan wartet auf Ruhestein -> Pfeil zeigt den Knopf", ns.Nav.onRide == true and arrowBtn._shown == true
    and arrowBtn.active == true and not UltimaArrow.ship._shown, "onRide=" .. tostring(ns.Nav.onRide))
  -- schon im Flug (Flugziel bekannt): kein Ruhestein-Knopf
  ns.Nav.flyTo = "Westfall"
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Ruhestein: im Flug kein Ruhestein-Knopf", arrowBtn.active == false)
  ns.Nav.flyTo = nil
  GameTooltip = realTip
  ns.Travel.Plan = realPlan
  ns.Runner.Shown, ns.Runner.Evaluate, C_Item.GetItemCount = before, realEval, realCount
  p.GetLeft, p.GetTop, rowBtn.SetPoint = nil, nil, nil
  ns.Update()
  UltimaArrow._OnUpdate(UltimaArrow, 1)
end
-- Hinweis "<< Warrior" erscheint beim Paladin nicht im Tipp (Whirlwind Axe, Bericht 2026-11-30)
do
  local before = ns.Runner.Shown
  local st = { a = { { "complete", q = 983, o = 1 } }, h = { "Allgemeiner Tipp", "Liferoot aufheben (Whirlwind Axe)" }, hc = { [2] = "Warrior" } }
  ns.Runner.Shown = function() return { { route = { id = "t", s = { st } }, si = 1, kind = "main" } } end
  local realEval = ns.Runner.Evaluate
  ns.Runner.Evaluate = function() return { route = { id = "t", s = { st }, n = "T" }, main = 1, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 } end
  ns.Update()
  local tip = tostring(p.tip._text)
  -- anklickbares Objekt nur aus geltenden Hinweisen
  st.a = { { "goto", m = 1439, x = 10, y = 10 } }
  st.h = { "Nur Krieger: {pick:Kriegertruhe}", "{pick:Allgemeine Kiste} anklicken" }
  st.hc = { [1] = "Warrior" }
  ns.Update()
  local pickRow
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.full) == "string" and (f.full:find("Kiste", 1, true) or f.full:find("truhe", 1, true)) then pickRow = f.full end -- sprachunabhängig
  end
  check("Objekt-Ziel: nur aus Hinweisen, die für den Charakter gelten", pickRow ~= nil and pickRow:find("Allgemeine Kiste", 1, true) ~= nil
    and pickRow:find("Kriegertruhe", 1, true) == nil, tostring(pickRow))
  st.a = { { "complete", q = 983, o = 1 } }
  st.h = { "Allgemeiner Tipp", "Liferoot aufheben (Whirlwind Axe)" }
  st.hc = { [2] = "Warrior" }
  ns.Update()
  check("Tipp: Krieger-Hinweis fehlt beim Paladin, allgemeiner steht da", tip:find("Allgemeiner Tipp", 1, true) ~= nil
    and tip:find("Whirlwind", 1, true) == nil, tip:sub(1, 80))
  ns.Runner.Shown, ns.Runner.Evaluate = before, realEval
  ns.Update()
end
-- Rundgang mit drei Wegpunkten und zwei Gegnerarten: je eine Zeile, nicht drei bzw. zwei (Screenshot 2026-11-10)
local realShown2 = ns.Runner.Shown
local loop = { id = "loop", n = "Loop", s = { { a = {
  { "goto", m = 1439, x = 100, y = 100, w = true, ci = 1 }, { "goto", m = 1439, x = 200, y = 200, w = true, ci = 1 },
  { "goto", m = 1439, x = 300, y = 300, w = true, ci = 1 }, { "complete", q = 983, o = 1 },
  { "mob", names = { "Pygmy Tide Crawler" } }, { "mob", names = { "Young Reef Crawler" } } } } } }
ns.Runner.Shown = function() return { { route = loop, si = 1, kind = "main" } } end
ns.db.lang = "enUS"; ns.ApplyLanguage(); ns.Update()
local gotoRows, enemyRows, enemyText = 0, 0, nil
for _, f in ipairs(created) do
  -- f.full ist der ganze Satz der Zeile; seit dem Hausstil steht das Verb in einer eigenen Spalte
  if f.icon and f.text and f._shown and type(f.full) == "string" then
    if f.full:find("^Go to ") then gotoRows = gotoRows + 1 end
    if f.full:find("^Enemies: ") then enemyRows = enemyRows + 1; enemyText = f.full end
  end
end
check("Rundgang: genau eine Wegzeile", gotoRows == 1, gotoRows .. " Zeilen")
check("Rundgang: eine Gegner-Zeile mit beiden Namen", enemyRows == 1 and enemyText:find("Pygmy Tide Crawler", 1, true)
  and enemyText:find("Young Reef Crawler", 1, true) ~= nil, tostring(enemyText))
ns.Runner.Shown = realShown2
-- 29-30 Ashenvale (Screenshot 2026-11-23): vier Abbrüche, nur Songblade Search (95772) im Log -> eine Zeile
do
  local ash
  for _, r in ipairs(ns.routes) do if r.id == "A:route:29-30 Ashenvale" then ash = r end end
  local onQuest = C_QuestLog.IsOnQuest
  C_QuestLog.IsOnQuest = function(q) return q == 95772 end
  ns.Runner.Shown = function() return { { route = ash, si = 2, kind = "main" } } end
  ns.db.lang = "enUS"; ns.ApplyLanguage(); ns.Update()
  local abandonRows, abandonText = 0, nil
  for _, f in ipairs(created) do
    if f.icon and f.text and f._shown and type(f.full) == "string" and f.full:find("^Abandon") then
      abandonRows = abandonRows + 1; abandonText = f.full
    end
  end
  check("Abbrechen: nur Quests im Log stehen da (1 von 4)", abandonRows == 1 and abandonText:find("95772", 1, true) ~= nil,
    abandonRows .. " Zeilen, " .. tostring(abandonText))
  -- Schritt 4: Anleger-Wegpunkt ohne eigenen Text erbt "Travel to the Menethil Harbor Dock" aus Schritt 3
  local dock
  for _, a in ipairs(ash.s[4].a) do if a[1] == "goto" then dock = a end end
  check("Anleger: Wegpunkt nennt den Hafen statt nur die Zone", dock and type(dock.t) == "string"
    and dock.t:find("Menethil Harbor Dock", 1, true) ~= nil, dock and tostring(dock.t))
  -- Geerbte Texte (ti) nur dort, wo sonst nur die Zone stünde: kein NPC, Gegner, Objekt im Schritt, gleiche
  -- Bedingung wie der Vorgänger, keine Warnung/Anweisung, kein "erledigt mit"-Schritt (Code-Prüfung 2026-11-23)
  local inherited, bad = 0, {}
  for _, r in ipairs(ns.routes) do
    for si, s in ipairs(r.s) do
      for _, a in ipairs(s.a) do
        if a[1] == "goto" and a.ti then
          inherited = inherited + 1
          local why
          for _, b in ipairs(s.a) do
            if b[1] == "target" or b[1] == "mob" or b[1] == "unitscan" then why = "Name im Schritt" end
          end
          for _, h in ipairs(s.h or {}) do if h:find("{pick:", 1, true) then why = "Objekt im Schritt" end end
          if s.cw then why = "erledigt-mit-Schritt" end
          if a.t:find("{", 1, true) or a.t:find("|", 1, true) then why = "Warnung/Formatierung" end
          local prev = r.s[si - 1]
          if not prev or prev.c ~= s.c then why = "andere Bedingung" end
          if why and #bad < 3 then bad[#bad + 1] = r.n .. " #" .. si .. ": " .. why end
          if why then bad.n = (bad.n or 0) + 1 end
        end
      end
    end
  end
  check("Anleger: geerbte Wegpunkt-Texte nur ohne NPC/Gegner/Objekt und bei gleicher Bedingung",
    inherited > 0 and not bad.n, inherited .. " geerbt, " .. (bad.n or 0) .. " falsch " .. table.concat(bad, "; "))
  -- Abkürzung zum Tome of Mel'Thandris (Screenshot 2026-11-23): erster Wegpunkt ohne Text, der zweite sagt
  -- "Run up here for a shortcut". Die Zeile nennt diesen Text, nicht "Go to Ashenvale" (du stehst schon dort).
  local shortcut
  for si, s in ipairs(ash.s) do
    for _, a in ipairs(s.a) do
      if a[1] == "goto" and a.x == -1338.92 and a.y == 3221.55 then shortcut = si end
    end
  end
  -- Zeilen des Panels: Wegzeile mit "find" im Satz, "Go to"-Zeile, Hinweise mit "find"
  local function PanelRows(find)
    local hit, zone, hints = nil, nil, 0
    for _, f in ipairs(created) do
      if f.icon and f.text and f._shown and type(f.full) == "string" then
        if f.full:find(find, 1, true) then hit = f.full end
        -- Zonenname im Test ohne Spieldaten: "Map 1440"
        if f.full:find("^Go to ") then zone = f.full end
        if f.hint and f.hint._shown and type(f.hint._text) == "string" and f.hint._text:find(find, 1, true) then
          hints = hints + 1
        end
      end
    end
    return hit, zone, hints
  end
  local savedPos = { playerPos[1], playerPos[2], playerPos[3] }
  ns.Runner.Shown = function() return { { route = ash, si = shortcut, kind = "lead" } } end
  ns.Update()
  local shortcutRow, zoneRow = PanelRows("shortcut")
  check("Abkürzung: Wegpunkt ohne Text nennt den Text des Schritts statt der Zone",
    shortcut ~= nil and shortcutRow ~= nil and zoneRow == nil,
    "Schritt " .. tostring(shortcut) .. ", Zeile " .. tostring(shortcutRow or zoneRow))
  -- Abschnitt 2 (Code-Prüfung 2026-11-23): am ersten Wegpunkt angekommen, Zeile zeigt den zweiten, der den
  -- Text selbst trägt. Gleiche Zeile wie in Abschnitt 1, der Text nicht noch einmal als Hinweis darunter.
  playerPos[1], playerPos[2], playerPos[3] = -1381.7066, 3284.1312, 1
  ns.Update()
  local row2, zone2, hints2 = PanelRows("shortcut")
  check("Abkürzung: zweiter Abschnitt zeigt denselben Text, ohne doppelten Hinweis",
    row2 ~= nil and zone2 == nil and hints2 == 0,
    tostring(row2 or zone2) .. ", Hinweise " .. hints2)
  playerPos[1], playerPos[2], playerPos[3] = savedPos[1], savedPos[2], savedPos[3]
  -- Vorrang: NPC im Schritt -> "Go to <NPC>"; Warnung im späteren Text -> Zone bleibt, Text nicht als Zeile
  local function Single(acts) return { id = "t:single", n = "Single", s = { { a = acts } } } end
  local npcRoute = Single({ { "goto", m = 1440, x = 0, y = 0, w = true, ci = 1 },
    { "goto", m = 1440, x = 100, y = 100, w = true, ci = 1, t = "Run to the camp" }, { "target", names = { "Anilia" } } })
  ns.Runner.Shown = function() return { { route = npcRoute, si = 1, kind = "main" } } end
  ns.Update()
  local campRow, npcRow = PanelRows("Run to the camp")
  check("Abkürzung: NPC im Schritt hat Vorrang vor dem Wegtext",
    campRow == nil and npcRow ~= nil and npcRow:find("Anilia", 1, true) ~= nil, tostring(campRow or npcRow))
  local warnRoute = Single({ { "goto", m = 1440, x = 0, y = 0, w = true, ci = 1 },
    { "goto", m = 1440, x = 100, y = 100, w = true, ci = 1, t = "{warn:Jump on the pillar} and Logout Skip" } })
  ns.Runner.Shown = function() return { { route = warnRoute, si = 1, kind = "main" } } end
  ns.Update()
  local warnRow, warnZone = PanelRows("pillar")
  check("Abkürzung: Warnung im späteren Text bleibt Hinweis, Zeile nennt die Zone",
    warnRow == nil and warnZone ~= nil, tostring(warnRow or warnZone))
  -- Datenfehler t="1" (Zephras Isle, Code-Prüfung 2026-11-23): keine Zeile "1", die Zone bleibt
  local digitRoute = Single({ { "goto", m = 1440, x = 0, y = 0, w = true, ci = 1, t = "1" } })
  ns.Runner.Shown = function() return { { route = digitRoute, si = 1, kind = "main" } } end
  ns.Update()
  local _, digitZone = PanelRows("1")
  check("Abkürzung: Text nur aus Ziffern wird keine Zeile", digitZone ~= nil, tostring(digitZone))
  -- Hinweise aus: Text der Anleitung erscheint auch nicht als Zeile
  ns.db.hints = false
  ns.Runner.Shown = function() return { { route = ash, si = shortcut, kind = "lead" } } end
  ns.Update()
  local offRow, offZone = PanelRows("shortcut")
  ns.db.hints = true
  check("Abkürzung: Hinweise aus zeigt die Zone wie bisher", offRow == nil and offZone ~= nil, tostring(offRow or offZone))
  -- 80 Zeichen mit Umlaut (82 Bytes) gilt, 81 Zeichen nicht
  local text80 = "Über" .. ("x"):rep(76)
  local longRoute = Single({ { "goto", m = 1440, x = 0, y = 0, w = true, ci = 1, t = text80 } })
  ns.Runner.Shown = function() return { { route = longRoute, si = 1, kind = "main" } } end
  ns.Update()
  local row80 = PanelRows("xxxx")
  longRoute.s[1].a[1].t = text80 .. "x"
  ns.Update()
  local row81, zone81 = PanelRows("xxxx")
  check("Abkürzung: Grenze 80 Zeichen (UTF-8) gilt, 81 nicht", row80 ~= nil and row80:find("^Über") ~= nil
    and zone81 ~= nil and zone81:find("^Go to ") ~= nil, tostring(row80) .. " / " .. tostring(zone81))
  -- Schritt 6 "Fly to Stonetalon" (Screenshot 2026-11-23): Flugpunkt Stonetalon Peak (33) unbekannt. Beleg erst
  -- beim Öffnen der Flugkarte: Ziel auf diesem Kontinent, Karte liefert IDs, Ziel nicht erreichbar -> Flug entfällt.
  local fly
  for _, a in ipairs(ash.s[6].a) do if a[1] == "fly" then fly = a end end
  local flyAi
  for i, a in ipairs(ash.s[6].a) do if a == fly then flyAi = i end end
  local ctx = { routeId = ash.id, si = 6, ai = flyAi }
  local taxi, taxiIds, marks, pos6 = ns.cdb.taxi, ns.cdb.taxiIds, ns.cdb.marks, { playerPos[1], playerPos[2], playerPos[3] }
  local took
  TakeTaxiNode = function(i) took = i end
  playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1 -- Auberdine
  ns.Runner.Shown = function() return { { route = ash, si = 6, kind = "main" } } end
  local function Map(nodes)
    C_TaxiMap = { GetAllTaxiNodes = function()
      local out = {}
      for i, n in ipairs(nodes) do out[i] = { slotIndex = i, nodeID = n[1] } end
      return out
    end }
    NumTaxiNodes = function() return #nodes end
    TaxiNodeName = function(i) return nodes[i][2] end
    TaxiNodeGetType = function(i) return nodes[i][3] end
  end
  -- ohne Flugkarte: keine Vermutung, der Flug bleibt offen
  ns.cdb.taxi, ns.cdb.taxiIds, ns.cdb.marks = { ["Auberdine, Darkshore"] = true }, { [26] = true }, {}
  local before = ns.Progress.Done(fly, ctx)
  -- Karte offen, Stonetalon fehlt: echte Route an Schritt 6 (Flugmeister Auberdine), nächstes Ziel Keeper
  -- Albagorm in Stonetalon. Der Reiseplaner wählt den bekannten Punkt, über den du am schnellsten ankommst.
  local shownMock, routeBefore = ns.Runner.Shown, ns.cdb.route
  ns.Runner.Shown = realShown2
  local onQ, flag = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function() return false end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  ns.Runner.Load(ash.id)
  ns.cdb.pointer[ash.id] = 6
  playerPos[1], playerPos[2], playerPos[3] = 561.66, 6343.27, 1
  ns.Update()
  local atSix = ns.view.main
  Map({ { 26, "Auberdine, Darkshore", "CURRENT" }, { 28, "Astranaar, Ashenvale", "REACHABLE" } })
  took = nil
  fire("TAXIMAP_OPENED")
  local missing, tookMissing = ns.Progress.Done(fly, ctx), took
  -- Reise-Konzept Phase 3: der Flug-Schritt 6 ist reine Reise; der Planer führt zum Arbeitsschritt 7 (Keeper
  -- Albagorm), am Flugmeister also schon vor dem Öffnen der Karte
  check("Flug: Flug-Schritt 6 entfällt, Arbeitsschritt 7 ist dran (Reise-Konzept Phase 3)", atSix == 7,
    "Schritt " .. tostring(atSix))
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQ, flag
  ns.Runner.Load(routeBefore)
  ns.Runner.Shown = shownMock
  playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
  -- Karte offen, Stonetalon erreichbar: kein Überspringen, Auto-Flug dorthin
  ns.cdb.marks = {}
  Map({ { 26, "Auberdine, Darkshore", "CURRENT" }, { 33, "Stonetalon Peak, Stonetalon Mountains", "REACHABLE" } })
  took = nil
  fire("TAXIMAP_OPENED")
  local present, tookPresent = ns.Progress.Done(fly, ctx), took
  -- Karte ohne Knoten-IDs (C_TaxiMap fehlt, z. B. übersetzter Client ohne IDs): keine Aussage
  ns.cdb.marks = {}
  Map({ { 26, "Auberdine, Dunkelküste", "CURRENT" } })
  C_TaxiMap = nil
  fire("TAXIMAP_OPENED")
  local noIds = ns.Progress.Done(fly, ctx)
  -- Die Marke beim Öffnen der Karte braucht es hier nicht mehr (Schritt 6 ist schon übersprungen); geprüft wird sie
  -- weiter unten mit zwei angezeigten Flügen. Geblieben: Auto-Flug zum schnellsten bekannten Punkt (Astranaar).
  check("Flug: Auto-Flug zum schnellsten bekannten Punkt (Astranaar), bekanntes Ziel wird geflogen, ohne IDs keine Marke",
    fly and before == false and tookMissing == 2 and present == false and tookPresent == 2
      and noIds == false,
    ("vorher %s, fehlt %s/%s, da %s/%s, ohne IDs %s"):format(tostring(before), tostring(missing), tostring(tookMissing),
      tostring(present), tostring(tookPresent), tostring(noIds)))
  -- Zwei Flüge gleichzeitig angezeigt: Astranaar erreichbar (davor), Stonetalon nicht -> nur Stonetalon markiert
  local extra = { id = "x:fly", n = "X", s = { { a = { { "fly", to = "Astranaar" } } } } }
  ns.cdb.marks = {}
  ns.Runner.Shown = function() return { { route = extra, si = 1, kind = "lead" }, { route = ash, si = 6, kind = "main" } } end
  Map({ { 26, "Auberdine, Darkshore", "CURRENT" }, { 28, "Astranaar, Ashenvale", "REACHABLE" } })
  fire("TAXIMAP_OPENED")
  local twoA = ns.Progress.Done(extra.s[1].a[1], { routeId = "x:fly", si = 1, ai = 1 })
  local twoS = ns.Progress.Done(fly, ctx)
  -- Karte mit Lücke: eine erreichbare Position ohne ID -> keine Aussage
  ns.cdb.marks = {}
  ns.Runner.Shown = function() return { { route = ash, si = 6, kind = "main" } } end
  Map({ { 26, "Auberdine, Darkshore", "CURRENT" }, { 28, "Astranaar, Ashenvale", "REACHABLE" } })
  local full = C_TaxiMap.GetAllTaxiNodes
  C_TaxiMap.GetAllTaxiNodes = function() local l = full(); l[2] = nil; return l end
  fire("TAXIMAP_OPENED")
  local gap = ns.Progress.Done(fly, ctx)
  -- anderer Kontinent (Ironforge-Karte, Ziel Stonetalon in Kalimdor) -> keine Aussage
  ns.cdb.marks = {}
  playerPos[1], playerPos[2], playerPos[3] = -1155, -4821, 0
  Map({ { 6, "Ironforge, Dun Morogh", "CURRENT" }, { 7, "Menethil Harbor, Wetlands", "REACHABLE" } })
  fire("TAXIMAP_OPENED")
  local other = ns.Progress.Done(fly, ctx)
  check("Flug: genau der unbekannte Flug, keine Marke bei Kartenlücke oder anderem Kontinent",
    twoA == false and twoS == true and gap == false and other == false,
    ("Astranaar %s, Stonetalon %s, Lücke %s, Kontinent %s"):format(tostring(twoA), tostring(twoS), tostring(gap), tostring(other)))
  ns.cdb.taxi, ns.cdb.taxiIds, ns.cdb.marks = taxi, taxiIds, marks
  playerPos[1], playerPos[2], playerPos[3] = pos6[1], pos6[2], pos6[3]
  C_TaxiMap = nil
  C_QuestLog.IsOnQuest = onQuest
  ns.Runner.Shown = realShown2
end
ns.db.lang = "deDE"; ns.ApplyLanguage(); ns.Update()
-- Auto-Skalierung nach UI-Hoehe (Aufloesung und UI-Skalierung stecken in UIParent:GetHeight)
local uiHeight = 1181
UIParent.GetHeight = function() return uiHeight end
check("Auto-Skalierung: 3440x1440 bei UI-Skalierung 0,65 (Hoehe 1181) -> 0,83", ns.AutoScale() == 0.83, tostring(ns.AutoScale()))
uiHeight = 1000
check("Auto-Skalierung: Hoehe 1000 -> 0,70", ns.AutoScale() == 0.7, tostring(ns.AutoScale()))
uiHeight = 400
check("Auto-Skalierung: untere Grenze 0,60", ns.AutoScale() == 0.6, tostring(ns.AutoScale()))
uiHeight = 3000
check("Auto-Skalierung: obere Grenze 1,30", ns.AutoScale() == 1.3, tostring(ns.AutoScale()))
uiHeight = 1181
local appliedScale
UltimaPanel.SetScale = function(_, v) appliedScale = v end
ns.db.window.autoScale = true
ns.ApplySettings()
check("Einstellungen: Auto-Massstab wird auf das Fenster angewendet", appliedScale == 0.83 and ns.db.window.scale == 0.83, tostring(appliedScale))
ns.db.window.autoScale, ns.db.window.scale = false, 1.25
ns.ApplySettings()
check("Einstellungen: fester Massstab bleibt", appliedScale == 1.25, tostring(appliedScale))
InCombatLockdown = function() return true end
ns.db.window.scale = 0.8
ns.ApplySettings()
check("Einstellungen: im Kampf wird die Fenstergroesse nicht angefasst", appliedScale == 1.25, tostring(appliedScale))
InCombatLockdown = function() return false end
fire("PLAYER_REGEN_ENABLED")
check("Einstellungen: nach dem Kampf wird nachgeholt", appliedScale == 0.8, tostring(appliedScale))
UltimaPanel.SetScale = nil
ns.db.window.autoScale = true

-- Optionsfenster: jede Einstellung hat eine Vorgabe, das Fenster laesst sich bauen und zeigen
local noDefault, optionCount = {}, 0
for _, category in ipairs(ns.OPTION_CATEGORIES) do
  for _, opt in ipairs(category.options) do
    if opt.path then
      optionCount = optionCount + 1
      -- "char.<Pfad>" sind Einstellungen je Charakter (Vorgaben in DEFAULTS.char), seit der Berufe-Seite
      local t, path = ns.DEFAULTS.account, opt.path
      if path:sub(1, 5) == "char." then t, path = ns.DEFAULTS.char, path:sub(6) end
      for key in path:gmatch("[^%.]+") do if type(t) == "table" then t = t[key] else t = nil end end
      if t == nil then noDefault[#noDefault + 1] = opt.path end
    end
  end
end
check("Optionen: jede Einstellung hat eine Vorgabe", #noDefault == 0, #noDefault > 0 and table.concat(noDefault, ", ") or (optionCount .. " Einstellungen in " .. #ns.OPTION_CATEGORIES .. " Kategorien"))
UISpecialFrames = {}
ns.ToggleOptions()
check("Optionen: Fenster oeffnet", UltimaOptions ~= nil and UltimaOptions._shown == true)
do -- Seiten scrollen nicht: jede muss in ihre Höhe passen
  local over = {}
  for key, page in pairs(UltimaOptions.pages or {}) do
    if not (page.used and page.limit) or page.used > page.limit then over[#over + 1] = key .. " " .. tostring(page.used) .. "/" .. tostring(page.limit) end
  end
  check("Optionen: jede Seite passt ohne Scrollen", UltimaOptions.pages ~= nil and #over == 0, table.concat(over, ", "))
end
ns.ToggleOptions()
check("Optionen: Fenster schliesst", UltimaOptions._shown == false)
-- Kacheln ausblendbar
ns.db.tiles.shown = false
UltimaBonusTile1.IsShown = function(s) return s._shown ~= false end
ns.Update()
check("Optionen: Kacheln lassen sich ausblenden", UltimaBonusTile1._shown == false)
ns.db.tiles.shown = true
ns.Update()
-- Flugpunkte ueber Knoten-ID: deutscher Client, Namen passen nicht zu den englischen Flugdaten
ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
C_TaxiMap = { GetAllTaxiNodes = function() return { { slotIndex = 1, nodeID = 26 }, { slotIndex = 2, nodeID = 28 }, { slotIndex = 3, nodeID = 32 } } end }
NumTaxiNodes = function() return 3 end
TaxiNodeName = function(i) return ({ "Auberdine, Dunkelküste", "Astranaar, Eschental", "Theramore, Düstermarschen" })[i] end
TaxiNodeGetType = function(i) return ({ "CURRENT", "REACHABLE", "DISTANT" })[i] end
local tookId
TakeTaxiNode = function(i) tookId = i end
playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
local realShown3 = ns.Runner.Shown
ns.Runner.Shown = function() return {} end
fire("TAXIMAP_OPENED")
check("Flug per ID: bekannte Knoten gemerkt (26, 28), unbekannter nicht (32)", ns.cdb.taxiIds[26] and ns.cdb.taxiIds[28] and not ns.cdb.taxiIds[32])
check("Flug per ID: fp-Schritt 'Auberdine' gilt trotz deutschem Namen als bekannt", ns.KnowsTaxi("Auberdine") == true and ns.KnowsTaxi("Theramore") == false)
local goal2 = { "goto", m = 1440, x = -300, y = 2800, w = true, ci = 1 }
local fp2 = ns.Travel.Plan(goal2)
check("Flug per ID: Reiseplan nutzt die IDs", fp2 and #fp2 == 3 and ns.Travel.flyTargetId == 28, fp2 and fp2[2].text or "kein Plan")
tookId = nil
fire("TAXIMAP_OPENED")
check("Flug per ID: geplantes Ziel wird gewählt (Platz 2)", tookId == 2, tostring(tookId))
local planA, planB = ns.Travel.Plan(goal2), ns.Travel.Plan(goal2) -- zweimal ohne Aenderung dazwischen
check("Reiseplan wird innerhalb einer Sekunde wiederverwendet", planA ~= nil and planA == planB)
ns.Runner.Shown = realShown3
ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
C_TaxiMap = nil
-- Buff-Essen im Rucksack (2026-11-11 nicht erkannt): Tooltip anfangs nicht geladen, dann mit "well fed"
local FOOD_ID = 2684
local tipLoaded = false
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) if bag == 0 and slot == 2 then return { itemID = FOOD_ID } end end
C_TooltipInfo = { GetBagItem = function(bag, slot)
  if bag ~= 0 or slot ~= 2 then return nil end
  if not tipLoaded then return { lines = { { leftText = "Retrieving item information" } } } end
  return { lines = { { leftText = "Coyote Steak" }, { leftText = "Use: Restores 243 health over 21 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 4 Stamina and Spirit for 15 min." } } }
end }
C_Item.GetItemNameByID = function(i) return i == FOOD_ID and "Coyote Steak" or nil end
C_Item.GetItemIconByID = function() return 134021 end
ns.Bonus.BagsChanged()
local t1 = ns.Bonus.Tiles()
check("Essen: Tooltip noch nicht geladen -> (noch) keine Aktion", t1[2].action == nil)
tipLoaded = true
fire("GET_ITEM_INFO_RECEIVED")
local t2 = ns.Bonus.Tiles()
check("Essen: nach dem Laden erkannt, Kachel bietet Essen an", t2[2].action and t2[2].action.item == FOOD_ID,
  t2[2].action and tostring(t2[2].action.item) or "keine Aktion")
local outBefore3 = #out
SlashCmdList.ULTIMALEVELING("debug")
local bagsLine = table.concat(out, " | ", outBefore3 + 1)
check("Essen: /ultima debug nennt das gefundene Essen", bagsLine:find("food Coyote Steak", 1, true) ~= nil, bagsLine:match("bags: [^|]*") or "keine bags-Zeile")
-- Audit 2026-11-17: ein Kochrezept vor dem Essen nennt im Tooltip auch "well fed", ist aber kein Essen
-- (Itemklasse 9); "Sattel" ist nicht "Satt"
do
  local RECIPE_ID, SADDLE_ID = 2698, 2699
  local itemInfo, tip, slots, slotInfo = C_Item.GetItemInfoInstant, C_TooltipInfo.GetBagItem,
    C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo
  C_Item.GetItemInfoInstant = function(i)
    if i == RECIPE_ID then return i, "Recipe", "Cooking", "", 0, 9, 5 end
    return i, "Consumable", "Food", "", 0, 0, 5
  end
  C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 3 or 0 end
  C_Container.GetContainerItemInfo = function(bag, slot)
    if bag ~= 0 then return nil end
    return ({ { itemID = RECIPE_ID }, { itemID = SADDLE_ID }, { itemID = FOOD_ID } })[slot]
  end
  C_TooltipInfo.GetBagItem = function(bag, slot)
    if slot == 1 then return { lines = { { leftText = "Recipe: Roast Boar" }, { leftText = "Teaches you how to cook. You will become well fed." } } } end
    if slot == 2 then return { lines = { { leftText = "Saddle Bag" }, { leftText = "Use: wellfedness? no: Sattelzeug" } } } end
    return tip(bag, slot)
  end
  ns.Bonus.BagsChanged()
  local t3 = ns.Bonus.Tiles()
  check("Essen: Rezept vor dem Essen wird übersprungen, das Essen angeboten",
    t3[2].action and t3[2].action.item == FOOD_ID, t3[2].action and tostring(t3[2].action.item) or "keine Aktion")
  C_Item.GetItemInfoInstant, C_TooltipInfo.GetBagItem = itemInfo, tip
  C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo = slots, slotInfo
end
-- Audit 2026-11-17: im Dungeon zählen auch Quests der Vorbereitung, die unter der Zone stehen (Westfall),
-- nicht unter dem Dungeon (vorher Hinweis "Dungeon 0 Q", obwohl die Quests im Log waren)
do
  local inInstance, instanceInfo, num, getInfo = IsInInstance, GetInstanceInfo, C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo
  local dmQuest
  for _, s in ipairs(ns.Runner.Get("A:dungeonquests:03. The Deadmines").s) do
    for _, a in ipairs(s.a) do if a[1] == "accept" and a.q and not dmQuest then dmQuest = a.q end end
  end
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "The Deadmines" end
  C_QuestLog.GetNumQuestLogEntries = function() return 2 end
  C_QuestLog.GetInfo = function(i)
    if i == 1 then return { isHeader = true, title = "Westfall" } end
    return { isHeader = false, title = "Quest", questID = dmQuest }
  end
  local _, alerts = ns.Bonus.Tiles()
  local text = ""
  for _, a in ipairs(alerts or {}) do if (a.text or ""):find("Dungeon", 1, true) then text = a.text end end
  check("Dungeon: Quest der Vorbereitung unter der Zone zählt mit", text == ns.F("Dungeon %d Q", 1), text)
  IsInInstance, GetInstanceInfo, C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo = inInstance, instanceInfo, num, getInfo
end
C_Container.GetContainerNumSlots = function() return 0 end
ns.Bonus.BagsChanged()
-- Leveling-Talente: Karte neben dem Talentfenster (Paladin, Stufe 14, ein Punkt frei), Befehl, keine
-- Ueberlappung in allen Sprachen
local tnodes, torder = {}, {}
for _, b in ipairs(ns.TalentBuilds.PALADIN) do
  for id, rank in b.order:gmatch("(%d+):(%d+)") do
    id, rank = tonumber(id), tonumber(rank)
    if not tnodes[id] then tnodes[id] = { max = rank, ranks = 0 }; torder[#torder + 1] = id
    elseif rank > tnodes[id].max then tnodes[id].max = rank end
  end
end
C_ClassTalents = { GetActiveConfigID = function() return 1 end }
C_Traits = {
  GetConfigInfo = function() return { treeIDs = { 10 } } end,
  GetGroupDisplayInfoByTreeID = function() return { { orderIndex = 0, displayName = "Heilig" },
    { orderIndex = 1, displayName = "Schutz" }, { orderIndex = 2, displayName = "Vergeltung" } } end,
  GetTreeNodes = function() return torder end,
  GetNodeInfo = function(_, id) return { ID = id, maxRanks = tnodes[id].max, ranksPurchased = tnodes[id].ranks, entryIDs = { id } } end,
  GetEntryInfo = function(_, id) return { definitionID = id } end,
  GetDefinitionInfo = function(id) return { spellID = id } end,
  GetTreeCurrencyInfo = function() return { { quantity = 1 } } end,
}
local talentButtons = {}
for _, id in ipairs(torder) do
  local b = P("TalentButton")
  b.GetNodeID = function() return id end
  b.IsVisible = function() return true end
  b.GetFrameLevel = function() return 5 end
  b.GetWidth = function() return 38 end
  talentButtons[#talentButtons + 1] = b
end
local talentsFrame = P("TalentsFrame")
talentsFrame.IsVisible = function() return true end
talentsFrame.EnumerateAllTalentButtons = function() local i = 0; return function() i = i + 1; return talentButtons[i] end end
PlayerSpellsFrame = P("PlayerSpellsFrame"); PlayerSpellsFrame.TalentsFrame = talentsFrame
hooksecurefunc = function() end
ns.db.lang = "deDE"; ns.ApplyLanguage()
fire("ADDON_LOADED", "Blizzard_PlayerSpells")
Run()
local card = _G.UltimaTalentCard
check("Talente: Karte neben dem Talentfenster", card ~= nil and card._shown == true)
check("Talente: Build aus dem Baumnamen des Clients", card and card.build._text == "Vergeltung 14/6/31", card and tostring(card.build._text))
check("Talente: erster Punkt bereit", card and card.rows[1] and card.rows[1].info._text == "Jetzt verteilen"
  and card.rows[1].name._text:find("Spell 20101", 1, true) ~= nil, card and card.rows[1] and tostring(card.rows[1].name._text))
local outBeforeTalents = #out
SlashCmdList.ULTIMALEVELING("talents")
local talentLines = table.concat(out, " | ", outBeforeTalents + 1)
check("Talente: /ultima talents nennt Build und Punkte", talentLines:find("Build: Vergeltung 14/6/31", 1, true) ~= nil
  and talentLines:find("Freie Talentpunkte: 1", 1, true) ~= nil, talentLines)
ns.db.talents.overlay = false
ns.RefreshTalents(); Run()
check("Talente: Option aus blendet die Karte aus", card._shown == false)
ns.db.talents.overlay = true
for _, code in ipairs(ns.LANGUAGES) do
  ns.db.lang = code; ns.ApplyLanguage()
  ns.cdb.talentBuild = 1 -- Heilig: Liste beginnt erst bei Punkt 6, Zeilen mit Stufenangabe
  ns.RefreshTalents(); Run()
  local fields = { { "Titel", card.title }, { "Build", card.build }, { "Variante", card.mode }, { "Punkte", card.points },
    { "Verteilt", card.spent } }
  for i, row in ipairs(card.rows) do
    if row._shown then
      fields[#fields + 1] = { "Zeile " .. i, row.name }
      fields[#fields + 1] = { "Zeile " .. i .. " Info", row.info }
    end
  end
  local bad, cut = {}, {}
  for _, f in ipairs(fields) do
    local text = f[2]._text or ""
    if text ~= "" then
      if not f[2]._width then bad[#bad + 1] = f[1] .. " ohne Breite"
      elseif TextWidthEstimate(text, f[2]._size or 12) > f[2]._width + 0.5 then cut[#cut + 1] = f[1] .. " '" .. text .. "'" end
    end
  end
  check(code .. ": Talent-Karte ohne Ueberlappung", #bad == 0 and #cut == 0, table.concat(bad, ", ") .. table.concat(cut, ", "))
end
ns.cdb.talentBuild = nil
ns.db.lang = "deDE"; ns.ApplyLanguage()

-- Ereignisbus: ein fehlerhafter Listener stoppt die übrigen nicht und wird einmal gemeldet
local busHits, busOut = 0, #out
ns.On("TEST_BUS", function() error("kaputt") end)
ns.On("TEST_BUS", function(v) busHits = busHits + v end)
ns.Fire("TEST_BUS", 2); ns.Fire("TEST_BUS", 3)
local busMsgs = 0
for i = busOut + 1, #out do if out[i]:find("kaputt", 1, true) then busMsgs = busMsgs + 1 end end
check("Ereignisbus: Fehler stoppt andere Listener nicht", busHits == 5, tostring(busHits))
check("Ereignisbus: Fehler einmal gemeldet", busMsgs == 1, busMsgs .. " Meldungen")

-- Balken: OnUpdate hängt sich nach Ankunft ab und bei neuem Ziel wieder an
ns.Update()
check("Balken: Gleiten aktiv nach neuem Ziel", p._OnUpdate ~= nil)
for _ = 1, 3 do if p._OnUpdate then p._OnUpdate(p, 1) end end
check("Balken: OnUpdate nach Ankunft entfernt", p._OnUpdate == nil)
ns.Update()
check("Balken: neues Rendern hängt wieder an", p._OnUpdate ~= nil)

-- Wegnetz: der Aufbau-Treiber hängt nur, solange gebaut wird
ns.Paths.Build()
local driver
for _, f in ipairs(created) do
  if f._OnUpdate and debug.getinfo(f._OnUpdate, "S").source:find("Paths.lua", 1, true) then driver = f end
end
check("Wegnetz: Treiber beim Aufbau angehängt", driver ~= nil)
if driver then driver._OnUpdate(driver) end
check("Wegnetz: Treiber nach Aufbau entfernt", driver ~= nil and driver._OnUpdate == nil and ns.Paths.IsReady())

-- QuestSource: passende Questie-Struktur liefert Ziele, eine geänderte schaltet die Quelle ab statt zu werfen
local origLoaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(n) return n == "Questie" end
QuestieLoader = { ImportModule = function() return { lookupByKey = {
  m_42 = { { objective = { Update = function() end, Completed = false, Needed = 5, Collected = 2 } } },
  m_43 = { { objective = { Update = function() error("struct changed") end } } } } } end }
ns.QuestSource.Attach()
local qFirst = ns.QuestSource.Objectives("42")
check("QuestSource: Ziel aus Questie gelesen", qFirst and qFirst.Needed == 5)
local qBad = ns.QuestSource.Objectives("43")
check("QuestSource: fremde Struktur schaltet ab", qBad == nil and type(ns.questieIncompatible) == "string"
  and ns.questieIncompatible:find("struct changed", 1, true) ~= nil, tostring(ns.questieIncompatible))
check("QuestSource: danach keine Abfragen mehr", ns.QuestSource.Objectives("42") == nil)
C_AddOns.IsAddOnLoaded = origLoaded
QuestieLoader = nil
ns.questieIncompatible = nil

-- Schritt nur mit Zonen-Reise ("Reise nach Steinkrallengebirge", Screenshot 2026-11-12): in Westfall darf
-- Ultima weder "Am Ziel" melden noch den Hinweis "Niemand da?" zeigen
do
  local zoneOnly = { id = "t:zone", s = { { a = { { "zone", to = "Stonetalon Mountains", zm = 1442 }, { "turnin", q = 79192 } } } } }
  local zoneView = { route = zoneOnly, main = 1, lead = {}, sticky = {}, with = {}, open = {} }
  check("Zonen-Schritt ausserhalb der Zone ist nicht am Ziel", ns.Runner.AtGoal(zoneView) == false,
    "AtGoal=" .. tostring(ns.Runner.AtGoal(zoneView)))
  -- Schlafsack-Route: jede Station hat einen Wegpunkt (Koordinaten aus zwei Guides, siehe src/Data/Extra.lua)
  local bag = ns.Runner.Get("A:extra:Schlafsack-Questreihe")
  local expect = { [3] = { 1442, 40.6 }, [4] = { 1442, 39.6 }, [5] = { 1432, 49.45 }, [6] = { 1424, 87.36 } }
  for si, e in pairs(expect) do
    local view = { route = bag, main = si, lead = {}, sticky = {}, with = {}, open = {} }
    local wp = bag and ns.Runner.Waypoint(view)
    check(("Schlafsack Schritt %d: Pfeil-Ziel Karte %d bei x %.2f"):format(si, e[1], e[2]),
      wp ~= nil and wp.m == e[1] and wp.x == e[2] and ns.Runner.AtGoal(view) == false, tostring(wp and wp.m))
  end
end

-- Schlafsack-Route neu starten mit altem Zeiger (Spielstand 2026-11-12: pointer = 6, Kette steht bei
-- "Stepping Stones"): die Route muss beim Questzustand weitermachen, nicht sofort "fertig" melden
do
  local bagId = "A:extra:Schlafsack-Questreihe"
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function(q) return q == 79192 end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 79008 end
  ns.Runner.Load("A:route:13-15 Westfall")
  ns.cdb.returnRoute = nil
  ns.cdb.pointer[bagId] = 6
  local outBefore = #out
  UltimaBonusTile3.routeAction = true
  UltimaBonusTile3._PostClick(UltimaBonusTile3)
  ns.Update()
  local finishedMsg = table.concat(out, " | ", outBefore + 1):find("Bonus route finished", 1, true) ~= nil
    or table.concat(out, " | ", outBefore + 1):find("Zusatz-Route", 1, true) ~= nil
  check("Schlafsack-Start mit altem Zeiger: Route bleibt aktiv", ns.cdb.route == bagId and not finishedMsg, tostring(ns.cdb.route))
  check("Schlafsack-Start mit altem Zeiger: Schritt 3 (Stepping Stones abgeben)", ns.view.main == 3, tostring(ns.view.main))
  -- Kette nie begonnen: Start in Westfall (Schritt 1), auch mit altem Zeiger
  local function Restart(pointer, onQ, done)
    C_QuestLog.IsOnQuest = function(q) return onQ[q] == true end
    C_QuestLog.IsQuestFlaggedCompleted = function(q) return done[q] == true end
    ns.Runner.Load("A:route:13-15 Westfall")
    ns.cdb.returnRoute = nil
    ns.cdb.pointer[bagId] = pointer
    UltimaBonusTile3._PostClick(UltimaBonusTile3)
    ns.Update()
    return ns.cdb.route, ns.view.main
  end
  local r1, m1 = Restart(6, {}, {})
  check("Schlafsack nie begonnen: Start bei Schritt 1", r1 == bagId and m1 == 1, tostring(r1) .. " " .. tostring(m1))
  -- Scramble abgebrochen (79192 abgegeben, 79980 weder im Log noch fertig): Schritt 3 nimmt Scramble wieder an
  local r2, m2 = Restart(6, {}, { [79008] = true, [79192] = true })
  check("Schlafsack Scramble abgebrochen: Schritt 3", r2 == bagId and m2 == 3, tostring(r2) .. " " .. tostring(m2))
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Berufe abschalten (Willkommensfenster): Muster aus den Routen-Daten (Erhebung 2026-11-12)
do
  local P, S = ns.Progress, ns.State
  local player = S.Player()
  local skillLevel = S.SkillLevel
  local levels = { cooking = 60, firstaid = 0 }
  S.SkillLevel = function(name) return levels[name] end
  local train = { a = { { "goto", m = 1453, x = 40, y = 40 }, { "target", names = { "Trainer" } }, { "train", sp = 3273 } } }
  local farm = { a = { { "collect", i = 769, n = 50 }, { "mob", names = { "Boar" } }, { "skill", name = "cooking", lvl = 50, skip = true } } }
  local withMeat = { a = { { "complete", q = 1, o = 1 }, { "skill", name = "cooking", lvl = 50, rev = true, skip = true } } }
  local noMeat = { a = { { "complete", q = 1, o = 1 }, { "skill", name = "cooking", lvl = 50, skip = true } } }
  local cookQuest = { a = { { "accept", q = 2 }, { "skill", name = "cooking", lvl = 50, skip = true } } }
  ns.cdb.professions = { firstaid = true, cooking = true, fishing = true }
  levels.cooking = 10
  check("Berufe an: Lehrer-Schritt Erste Hilfe gilt", P.Applies(train, player))
  check("Berufe an, Kochen 10: Hochzieh-Schritt gilt", P.Applies(farm, player))
  ns.cdb.professions.firstaid = false
  ns.cdb.professions.cooking = false
  levels.cooking = 60
  check("Erste Hilfe aus: Lehrer-Schritt entfällt", not P.Applies(train, player))
  check("Kochen aus: Hochzieh-Schritt entfällt", not P.Applies(farm, player))
  check("Kochen aus (gelernt 60): Weg mit Fleisch entfällt", not P.Applies(withMeat, player))
  check("Kochen aus (gelernt 60): Weg ohne Fleisch gilt", P.Applies(noMeat, player))
  check("Kochen aus: Schritt mit Quest bleibt", P.Applies(cookQuest, player))
  -- echte Route: Duskwood mit Kochquests, an und aus im Vergleich
  local duskwood
  -- Quest-Route, nicht die gleichnamige Survival-Route (2026-11-29: die Suche traf vorher zufällig das
  -- Classic-Doppel, das seitdem entfernt ist; danach traf sie die Survival-Route ohne Kochschritte)
  for _, r in ipairs(ns.routes) do if r.n == "24-27 Duskwood/Redridge" and r.k == "route" then duskwood = r end end
  local function Count()
    local n = 0
    for _, s in ipairs(duskwood.s) do if P.Applies(s, player) then n = n + 1 end end
    return n
  end
  local off = duskwood and Count()
  ns.cdb.professions = { firstaid = true, cooking = true, fishing = true }
  levels.cooking = 0
  local on = duskwood and Count()
  check("Echte Route Duskwood: Kochen aus zeigt weniger Schritte als Kochen an", duskwood ~= nil and off < on,
    tostring(off) .. " / " .. tostring(on))
  S.SkillLevel = skillLevel
  ns.cdb.professions = { firstaid = true, cooking = true, fishing = true }
end

-- Willkommensfenster: erscheint beim ersten Start des Charakters, Schalter wirken auf die Einstellungen
do
  check("Willkommen: nach dem Start gebaut und offen", UltimaWelcome ~= nil and UltimaWelcome._shown == true,
    tostring(UltimaWelcome and UltimaWelcome._shown))
  ns.cdb.professions = { firstaid = true, cooking = true, fishing = true }
  ns.ShowWelcome()
  local switches = UltimaWelcome.choices and UltimaWelcome.choices.switches or {}
  check("Willkommen: Seite Route mit fünf Schaltern (drei Berufe, zwei Dungeon-Schalter)", #switches == 5, #switches .. " Schalter")
  local helpers = UltimaWelcome.helpers and UltimaWelcome.helpers.switches or {}
  check("Willkommen: Seite Hilfen mit neun Schaltern", #helpers == 9, #helpers .. " Schalter")
  local train = ns.db.autoTrain
  if helpers[2] then helpers[2]._OnClick(helpers[2]) end
  check("Willkommen: Schalter Zauber kaufen wirkt auf die Einstellung", ns.db.autoTrain == not train)
  ns.db.autoTrain = train
  if switches[1] then switches[1]._OnClick(switches[1]) end
  check("Willkommen: Schalter Erste Hilfe schaltet nur diesen Charakter", ns.cdb.professions.firstaid == false
    and ns.db.professions == nil)
  UltimaWelcome:Hide()
  if UltimaWelcome._OnHide then UltimaWelcome._OnHide(UltimaWelcome) end
  check("Willkommen: Schließen merkt sich den Charakter", ns.cdb.welcomed == true)
  -- Oberfläche ausgeblendet (Alt+Z): Fenster bleibt "gezeigt" und gilt nicht als gesehen (Audit 2026-11-16)
  ns.cdb.welcomed = nil
  UltimaWelcome:Show()
  if UltimaWelcome._OnHide then UltimaWelcome._OnHide(UltimaWelcome) end
  check("Willkommen: Ausblenden der Oberfläche zählt nicht als gesehen", ns.cdb.welcomed == nil, tostring(ns.cdb.welcomed))
  UltimaWelcome:Hide()
  if UltimaWelcome._OnHide then UltimaWelcome._OnHide(UltimaWelcome) end
  -- Optionen: Routentyp wählt die Route sofort neu, Sprache meldet den /reload-Hinweis
  local kindOpt, langOpt
  for _, category in ipairs(ns.OPTION_CATEGORIES) do
    for _, opt in ipairs(category.options) do
      if opt.path == "routeKind" then kindOpt = opt elseif opt.path == "lang" then langOpt = opt end
    end
  end
  local autoSelect, forced = ns.Runner.AutoSelect, nil
  ns.Runner.AutoSelect = function(force) forced = force end
  if kindOpt and kindOpt.after then kindOpt.after() end
  ns.Runner.AutoSelect = autoSelect
  check("Optionen: Routentyp wählt die Route sofort neu", forced == true, tostring(forced))
  local outLang = #out
  if langOpt and langOpt.after then langOpt.after() end
  check("Optionen: Sprachwechsel nennt /reload", table.concat(out, " | ", outLang + 1):find("/reload", 1, true) ~= nil)
  ns.cdb.professions = { firstaid = true, cooking = true, fishing = true }
end

-- Dungeon-Vorbereitung: Liste, Start als Zusatz-Route, Verschachtelung mit dem Schlafsack, Rückkehr
do
  local R = ns.Runner
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function() return false end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  local list = R.DungeonList()
  local names, era, empty = {}, false, false
  for _, e in ipairs(list) do
    names[#names + 1] = e.name
    if e.route.era then era = true end
    if e.total == 0 then empty = true end
  end
  check("Dungeons: Forever-Liste der Allianz ohne Classic-Doppel und ohne leere", #list >= 20 and not era and not empty,
    #list .. " Dungeons")
  check("Dungeons: Anzeigename ohne Nummer, Reihenfolge der Quelle", names[1] == "Hall of Thanes" and names[3] == "The Deadmines",
    tostring(names[1]) .. ", " .. tostring(names[3]))
  local deadmines
  for _, e in ipairs(list) do if e.name == "The Deadmines" then deadmines = e end end
  check("Dungeons: Deadmines mit 13 Quests, keine erledigt", deadmines and deadmines.total == 13 and deadmines.done == 0,
    deadmines and (deadmines.total .. "/" .. deadmines.done))
  -- Eigene Ergänzung (tools/guides): Wailing Caverns für die Allianz, direkt nach Deadmines, 4 Quests
  -- Smart Drinks (1491) gibt Mebok erst nach Raptor Horns (865): ohne 865 zählt sie nicht, die Vorbereitung
  -- führt nicht zu Mebok und wartet nicht auf sie
  local wcNo
  for _, e in ipairs(list) do if e.name == "Wailing Caverns" then wcNo = e end end
  local mebokOpen = false
  if wcNo then
    for si in pairs(R.PrepOpenSteps(wcNo.route)) do
      for _, a in ipairs(wcNo.route.s[si].a) do if a[1] == "accept" and a.q == 1491 then mebokOpen = true end end
    end
  end
  check("Dungeons: Wailing Caverns ohne Raptor Horns: 4 Quests, Smart Drinks nicht gefordert",
    wcNo and wcNo.total == 4 and not mebokOpen,
    wcNo and (wcNo.total .. " Quests, Mebok offen: " .. tostring(mebokOpen)) or "fehlt")
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 865 end
  list = R.DungeonList()
  local wc, wcAt
  for i, e in ipairs(list) do if e.name == "Wailing Caverns" then wc, wcAt = e, i end end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  check("Dungeons: Allianz-Liste enthält Wailing Caverns nach Deadmines mit 5 Quests",
    wc and wc.total == 5 and names[wcAt - 1] == "The Deadmines" and wc.range == "15-30",
    wc and (wc.total .. " Quests, Platz " .. wcAt .. ", " .. tostring(wc.range)) or "fehlt")
  -- Start aus der Leveling-Route, dann Schlafsack: Rückweg bleibt die Leveling-Route
  R.Load("A:route:13-15 Westfall")
  R.StartBonus(deadmines.route.id)
  check("Dungeons: Start merkt die Leveling-Route", ns.cdb.route == deadmines.route.id and ns.cdb.returnRoute == "A:route:13-15 Westfall",
    tostring(ns.cdb.returnRoute))
  R.StartBonus("A:extra:Schlafsack-Questreihe")
  check("Dungeons: Schlafsack danach behält den Rückweg zur Leveling-Route", ns.cdb.returnRoute == "A:route:13-15 Westfall",
    tostring(ns.cdb.returnRoute))
  R.StartBonus(deadmines.route.id)
  check("Dungeons: Levelaufstieg wechselt die Vorbereitung nicht", R.AutoSelect(false) == deadmines.route.id)
  -- Alles abgegeben: Vorbereitung fertig, zurück zur Leveling-Route
  C_QuestLog.IsQuestFlaggedCompleted = function() return true end
  ns.Update()
  check("Dungeons: fertig -> zurück zur Leveling-Route", ns.cdb.route == "A:route:13-15 Westfall" and ns.cdb.returnRoute == nil,
    tostring(ns.cdb.route))
  -- Mittendrin: 65 und 132 schon abgegeben (Redridge erledigt), du stehst in Westfall. Kein Flug nach
  -- Redridge mehr, weiter mit der nächsten offenen Quest (135 in Westfall, Schritt 6)
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 65 or q == 132 end
  R.StartBonus(deadmines.route.id)
  ns.Update()
  check("Dungeons: Reise zu erledigten Quests entfällt", ns.cdb.route == deadmines.route.id and ns.view.main == 6,
    tostring(ns.view.main))
  -- Von Hand verlassen
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  R.StartBonus(deadmines.route.id)
  check("Dungeons: von Hand zurück", R.EndBonus() == "A:route:13-15 Westfall" and ns.cdb.route == "A:route:13-15 Westfall")
  -- Oberfläche (2026-11-29 eigenes Fenster statt Liste, abgestimmt): /ultima dungeon zeigt jede
  -- Vorbereitung als Kachel mit Fortschritt, ein Klick startet sie, die Routenwahl bietet den Rückweg
  if UltimaRoutePicker then UltimaRoutePicker:Hide() end
  SlashCmdList.ULTIMALEVELING("dungeon")
  local win = UltimaDungeonPicker
  local shown = {}
  for _, t in ipairs(win and win.tiles or {}) do
    if t._shown then shown[#shown + 1] = t end
  end
  local dmTile
  for _, t in ipairs(shown) do if t.name._text == "The Deadmines" then dmTile = t end end
  check("Dungeons: Auswahl zeigt jeden Dungeon als Kachel mit Fortschritt", win ~= nil and win._shown == true
    and #shown == #list and dmTile ~= nil and dmTile.count._text == "0/13",
    #shown .. " Kacheln, " .. tostring(dmTile and dmTile.count._text))
  if dmTile then dmTile._OnClick(dmTile) end
  ns.Update()
  check("Dungeons: Klick startet die Vorbereitung, Kopf ohne Nummer", ns.cdb.route == deadmines.route.id
    and UltimaPanel.title._text == "The Deadmines" and (UltimaPanel.sub._text or ""):find("^Dungeon%-Quests") ~= nil,
    tostring(UltimaPanel.title._text) .. " / " .. tostring(UltimaPanel.sub._text))
  check("Dungeons: Klick schließt die Auswahl", win ~= nil and win._shown == false)
  ns.ToggleRoutePicker()
  local first = UltimaRoutePicker.buttons[1]
  check("Dungeons: Routenwahl bietet den Rückweg zuerst", first and (first.label._text or ""):find("^Zurück zu 13%-15 Westfall") ~= nil,
    tostring(first and first.label._text))
  UltimaRoutePicker:Hide()
  R.EndBonus()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Knopfleiste: acht Knöpfe aus ns.PANEL_BUTTONS (2026-12-06: Pause dazu; Route, Dungeon und Zone wieder je ein Knopf mit
-- eigenem Fenster, gleicher Aufbau; Pfeil und Hilfe über Optionen, Minimap und Befehl), die Willkommens-Seite
-- erklärt jeden
do
  local by = UltimaPanel.buttonByKey or {}
  local n = 0
  for _ in pairs(by) do n = n + 1 end
  check("Knöpfe: acht Knöpfe im Fenster", n == 8 and #ns.PANEL_BUTTONS == 8, n .. " Knöpfe")
  check("Knöpfe: Route, Dungeon und Zone haben je einen Knopf", by.route ~= nil and by.dungeon ~= nil and by.navi ~= nil
    and by.where == nil)
  if UltimaRoutePicker then UltimaRoutePicker:Hide() end
  if UltimaDungeonPicker then UltimaDungeonPicker:Hide() end
  if UltimaNavi then UltimaNavi:Hide() end
  ns.db.window.whereTab = nil
  by.route._OnClick(by.route)
  local picker = UltimaRoutePicker
  check("Routenwahl: Knopf öffnet ein Fenster mit Titel", picker and picker._shown == true
    and picker.title and picker.title._text == ns.L["Choose route"], picker and picker.title and tostring(picker.title._text))
  check("Ziel-Fenster: keine schwebende Reiterleiste mehr", UltimaWhereTabs == nil)
  local section = picker.sections and picker.sections[1]
  check("Routenwahl: Routen unter eigener Überschrift", section ~= nil and section.label._shown == true
    and section.label._text == ns.F("Available at level %d", ns.State.Player().level), section and tostring(section.label._text))
  local currentRow
  for _, b in ipairs(picker.buttons) do if b._shown and b.isCurrent then currentRow = b end end
  check("Routenwahl: laufende Route mit Glutmarke", currentRow == nil or currentRow.ember._shown == true)
  by.dungeon._OnClick(by.dungeon)
  check("Dungeon-Knopf: öffnet die Dungeon-Vorbereitung und schließt die Routenwahl",
    UltimaDungeonPicker._shown == true and picker._shown == false)
  by.navi._OnClick(by.navi)
  check("Zonen-Knopf: öffnet das Navi und schließt die Dungeon-Vorbereitung",
    UltimaNavi and UltimaNavi._shown == true and UltimaDungeonPicker._shown == false)
  -- Klick auf den eigenen Knopf zählt als drinnen: der Knopf schließt selbst, nicht doppelt
  local savedOver, savedBtn = UltimaNavi.IsMouseOver, by.navi.IsMouseOver
  UltimaNavi.IsMouseOver = function() return false end
  by.navi.IsMouseOver = function() return true end
  fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check("Zonen-Knopf: Klick darauf schließt das Navi nicht vorab", UltimaNavi._shown == true)
  UltimaNavi.IsMouseOver, by.navi.IsMouseOver = savedOver, savedBtn
  by.navi._OnClick(by.navi)
  check("Zonen-Knopf: zweiter Klick schließt", UltimaNavi._shown == false)
  -- Mittelklick auf das Minimap-Symbol: zuletzt benutztes Fenster
  ns.Where.Toggle()
  check("Minimap-Mittelklick: öffnet das zuletzt benutzte Fenster", UltimaNavi._shown == true and ns.db.window.whereTab == "zone")
  -- Routenwahl braucht das Panel: im Kampf bei verstecktem Panel bleibt das offene Fenster stehen
  local combat = InCombatLockdown
  UltimaPanel:Hide()
  InCombatLockdown = function() return true end
  ns.Where.Open("route")
  check("Ziel-Fenster: Wechsel, der nicht öffnen kann, schließt nichts", UltimaNavi._shown == true
    and UltimaRoutePicker._shown ~= true and ns.db.window.whereTab == "zone")
  InCombatLockdown = combat
  UltimaPanel:Show()
  ns.Where.Toggle()
  check("Minimap-Mittelklick: offen -> schließt", UltimaNavi._shown == false)
  ns.db.window.whereTab = "gibtsnicht"
  ns.Where.Toggle()
  check("Minimap-Mittelklick: unbekannter gemerkter Wert fällt auf Route zurück", UltimaRoutePicker._shown == true
    and ns.db.window.whereTab == "route")
  UltimaRoutePicker:Hide()
  UltimaNavi:Hide()
  ns.db.window.whereTab = nil
  UltimaWelcome:Hide()
  ns.ShowWelcome()
  check("Knöpfe: Anleitung erklärt jeden Knopf", UltimaWelcome.buttonsPage ~= nil and #UltimaWelcome.buttonsPage.items == 8,
    tostring(UltimaWelcome.buttonsPage and #UltimaWelcome.buttonsPage.items))
  UltimaWelcome:Hide()
  -- Pause-Knopf: pro Figur, keine Automatik, kein Pfeil, keine Schrittzeilen; derselbe Knopf setzt fort
  local pb = by.pause
  local glyphs, tips = {}, {}
  if pb then
    pb.glyph.SetTexture = function(_, t) glyphs[#glyphs + 1] = t end
    local setTip = pb.SetTip
    pb.SetTip = function(self, name, text) tips[#tips + 1] = name; return setTip(self, name, text) end
  end
  UltimaPanel:Show()
  ns.cdb.paused = false
  ns.Update()
  local arrowBefore = UltimaArrow._shown
  if pb then pb._OnClick(pb, "LeftButton") end
  ns.Update()
  check("Pause: Knopf setzt die Pause für diese Figur", ns.cdb.paused == true and ns.Paused() == true)
  do
    local R = ns.Runner
    local skip, back, hits = R.Skip, R.Back, 0
    R.Skip, R.Back = function() hits = hits + 1 end, function() hits = hits + 1 end
    ns.panel.buttonByKey.skip._OnClick(ns.panel.buttonByKey.skip)
    ns.panel.buttonByKey.back._OnClick(ns.panel.buttonByKey.back)
    R.Skip, R.Back = skip, back
    check("Pause: Überspringen und Zurück wirken nicht", hits == 0, hits .. " Treffer")
  end
  check("Pause: Symbol wird zu Fortsetzen", (glyphs[#glyphs] or ""):find("ulx%-glyph%-play$") ~= nil, tostring(glyphs[#glyphs]))
  check("Pause: Hinweis nennt Fortsetzen", tips[#tips] == ns.L["Resume guide"], tostring(tips[#tips]))
  check("Pause: Fenster zeigt die Pause-Zeile", UltimaPanel.tip._text == ns.L["Paused. No automation, arrow or map pins until you resume."]
    and UltimaPanel.tip._shown == true, tostring(UltimaPanel.tip._text))
  check("Pause: kein Reiseplan", UltimaPanel.travel._shown == false)
  check("Pause: Pfeil versteckt", UltimaArrow._shown == false, tostring(UltimaArrow._shown))
  if pb then pb._OnClick(pb, "LeftButton") end
  ns.Update()
  check("Pause: derselbe Knopf setzt fort", ns.cdb.paused == false and (glyphs[#glyphs] or ""):find("ulx%-glyph%-pause$") ~= nil
    and tips[#tips] == ns.L["Pause guide"], tostring(glyphs[#glyphs]))
  check("Pause: nach Fortsetzen ist der Pfeil wie vorher", UltimaArrow._shown == arrowBefore,
    tostring(arrowBefore) .. " -> " .. tostring(UltimaArrow._shown))
  -- Pause im Kampf: der Pfeil (trägt den geschützten Ruhestein-Knopf) wird sofort durchsichtig, nach dem Kampf versteckt
  local combatNow, alphaSet = InCombatLockdown, nil
  local setAlpha = UltimaArrow.SetAlpha
  UltimaArrow.SetAlpha = function(_, a) alphaSet = a end
  InCombatLockdown = function() return true end
  if pb then pb._OnClick(pb, "LeftButton") end
  check("Pause im Kampf: Pfeil sofort unsichtbar", alphaSet == 0, tostring(alphaSet))
  InCombatLockdown = combatNow
  ns.ApplyArrow()
  check("Pause im Kampf: nach dem Kampf versteckt, Deckkraft zurück", UltimaArrow._shown == false and alphaSet == 1,
    tostring(UltimaArrow._shown) .. " / " .. tostring(alphaSet))
  if pb then pb._OnClick(pb, "LeftButton") end
  UltimaArrow.SetAlpha = setAlpha
  if pb then pb.glyph.SetTexture = nil; pb.SetTip = nil end
end

-- Dungeon-Auswahl (2026-11-29): Mindestlevel der Quests aus den Daten, Sperre unter dem Mindestlevel, Bilder aus
-- dem Client, Schließen bei Klick daneben und mit Escape, Routenliste ohne Classic-Doppel
do
  local R = ns.Runner
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function() return false end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  R.Load("A:route:13-15 Westfall")
  local byName = {}
  for _, d in ipairs(R.DungeonList()) do byName[d.name] = d end
  local dm, stock, thanes = byName["The Deadmines"], byName["The Stockade"], byName["Hall of Thanes"]
  -- QuestieDB (Forever), Feld requiredLevel: Deadmines 14 bis 16, Stockade 16 bis 22 (ohne die Vorquests aus
  -- Westfall und Redridge gilt für diesen Charakter erst eine spätere Quest), Hall of Thanes 9 bis 10
  check("Mindestlevel: Deadmines ab 14, alle ab 16, mit Level 14 offen", dm and dm.minLevel == 14 and dm.maxLevel == 16
    and dm.locked == false, dm and (tostring(dm.minLevel) .. "-" .. tostring(dm.maxLevel)))
  check("Mindestlevel: Stockade (ab 16 oder später) ist mit Level 14 gesperrt", stock and (stock.minLevel or 0) >= 16
    and stock.locked == true, stock and tostring(stock.minLevel))
  -- gesperrt richtet sich nach den noch offenen Quests: sind die niedrigen erledigt und nur höhere offen, ist
  -- gerade nichts annehmbar (Prüfer 2026-11-29)
  local lowDm = {}
  for _, q in ipairs(dm and R.DungeonQuests(dm.route) or {}) do if (q.a.lv or 0) <= 14 then lowDm[q.q] = true end end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return lowDm[q] == true end
  local dmLater
  for _, d in ipairs(R.DungeonList()) do if d.name == "The Deadmines" then dmLater = d end end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  check("Mindestlevel: Deadmines mit erledigten Level-14-Quests ist mit Level 14 gesperrt, ab 15",
    dmLater and dmLater.locked == true and dmLater.openLevel == 15 and dmLater.minLevel == 14,
    dmLater and (tostring(dmLater.locked) .. ", offen ab " .. tostring(dmLater.openLevel)))
  local underground
  for _, q in ipairs(dm and R.DungeonQuests(dm.route) or {}) do if q.q == 2040 then underground = q end end
  check("Mindestlevel: Underground Assault (2040) ab Level 15", underground and underground.a.lv == 15,
    underground and tostring(underground.a.lv))

  -- Fenster: Abschnitte nach Level, gesperrte Kachel startet nichts, Tooltip nennt die Level
  local hidden = UltimaDungeonPicker and UltimaDungeonPicker._shown
  if hidden then UltimaDungeonPicker:Hide() end
  ns.ToggleDungeonPicker()
  local win = UltimaDungeonPicker
  local tiles = {}
  for _, t in ipairs(win.tiles) do if t._shown then tiles[#tiles + 1] = t end end
  local firstLocked, lastOpen, order = nil, nil, true
  for i, t in ipairs(tiles) do
    if t.data.locked then firstLocked = firstLocked or i else lastOpen = i end
    if i > 1 and not t.data.locked == not tiles[i - 1].data.locked
      and (t.data.minLevel or 999) < (tiles[i - 1].data.minLevel or 999) then order = false end
  end
  check("Dungeon-Auswahl: erst Mögliches, dann Gesperrtes, je nach Mindestlevel", firstLocked ~= nil and lastOpen ~= nil
    and lastOpen < firstLocked and order, tostring(lastOpen) .. " < " .. tostring(firstLocked))
  local sections = {}
  for _, s in ipairs(win.sections) do if s.label._shown then sections[#sections + 1] = s.label._text end end
  check("Dungeon-Auswahl: zwei Abschnitte mit deinem Level", #sections == 2 and sections[1] == "Möglich mit Level 14"
    and sections[2] == "Braucht ein höheres Level", table.concat(sections, " | "))
  local stockTile, dmTile, thanesTile
  for _, t in ipairs(tiles) do
    if t.data.name == "The Stockade" then stockTile = t end
    if t.data.name == "The Deadmines" then dmTile = t end
    if t.data.name == "Hall of Thanes" then thanesTile = t end
  end
  check("Dungeon-Auswahl: Kachel nennt das Mindestlevel", dmTile and dmTile.level._text == "Ab Level 14"
    and stockTile and stockTile.level._text == ns.F("From level %d", stock.minLevel),
    tostring(dmTile and dmTile.level._text) .. " / " .. tostring(stockTile and stockTile.level._text))
  local routeBefore = ns.cdb.route
  if stockTile then stockTile._OnClick(stockTile) end
  check("Dungeon-Auswahl: gesperrte Kachel startet nichts", ns.cdb.route == routeBefore and win._shown == true,
    tostring(ns.cdb.route))
  local lines = {}
  local tip = GameTooltip
  GameTooltip = setmetatable({ SetText = function(_, s) lines[#lines + 1] = s end,
    AddLine = function(_, s) lines[#lines + 1] = s end }, { __index = function() return function() end end })
  if dmTile then dmTile._OnEnter(dmTile) end
  GameTooltip = tip
  local all = table.concat(lines, " | ")
  check("Dungeon-Auswahl: Tooltip nennt je Quest ihr Mindestlevel", all:find("Quest 2040 (Level 15)", 1, true) ~= nil
    and all:find("Alle Quests ab Level 16", 1, true) ~= nil and all:find("Gelb: erledigt", 1, true) ~= nil, all)
  -- Bericht 2026-12-04: Zustände unterscheidbar (gelb erledigt, grün im Log, rot zu niedrig, weiß offen) mit Zeichen davor
  check("Dungeon-Auswahl: Tooltip markiert zu niedrige Quest mit !", all:find("! Quest 2040 (Level 15)", 1, true) ~= nil, all)
  do
    local st, CC = ns.DungeonQuestState, ns.COLORS
    local saveT, saveO = ns.State.TurnedIn, ns.State.OnQuest
    local pl = { level = 10 }
    ns.State.TurnedIn = function(q) return q == 1 end
    ns.State.OnQuest = function(q) return q == 2 end
    local c1, m1 = st({ q = 1, a = {} }, pl)
    local c2, m2 = st({ q = 2, a = {} }, pl)
    local c3, m3 = st({ q = 3, a = { lv = 12 } }, pl)
    local c4, m4 = st({ q = 4, a = { lv = 9 } }, pl)
    ns.State.TurnedIn, ns.State.OnQuest = saveT, saveO
    check("Dungeon-Auswahl: Questzustand erledigt=gelb, Log=grün, zu niedrig=rot, offen=weiß",
      c1 == CC.warn and c2 == CC.ok and c3 == CC.bad and c4 == CC.text
      and m1:find("ReadyCheck-Ready", 1, true) ~= nil and m2 == "> " and m3 == "! " and m4 == "- ",
      tostring(m1) .. "/" .. tostring(m2) .. "/" .. tostring(m3) .. "/" .. tostring(m4))
  end
  -- Bilder: jeder Dungeon der Allianz hat einen Ladebildschirm aus dem Client, Schlüssel unabhängig von der Sprache
  local noArt = {}
  for _, d in ipairs(R.DungeonList()) do
    if not ns.DUNGEON_ART[ns.DungeonArtKey(d.route)] then noArt[#noArt + 1] = ns.DungeonArtKey(d.route) end
  end
  check("Dungeon-Auswahl: Bild für jeden Dungeon der Allianz", #noArt == 0, table.concat(noArt, ", "))
  check("Dungeon-Auswahl: Hall of Thanes zeigt den Ladebildschirm (Old Ironforge)", thanesTile
    and thanesTile.image._shown == true and thanesTile.artKey == "Hall of Thanes"
    and ns.DUNGEON_ART["Hall of Thanes"][1] == 7963781)
  check("Dungeon-Auswahl: /ultima debug nennt die gesetzten Bilder", (ns.DungeonArtReport() or ""):find("^%d+ ok") ~= nil,
    tostring(ns.DungeonArtReport()))

  -- Erledigte Dungeons stehen am Ende ihres Abschnitts (Screenshot 2026-11-29: Stockade 4/4 mittendrin)
  local thanesQ = {} -- alle Annahmen der Route, auch Folgequests, die erst nach ihrer Vorquest zählen
  for _, s in ipairs(thanes.route.s) do
    for _, a in ipairs(s.a) do if a[1] == "accept" and a.q then thanesQ[a.q] = true end end
  end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return thanesQ[q] == true end
  win.Render(true)
  local lastOpen -- Name merken: die Kacheln werden beim nächsten Zeichnen neu belegt
  for _, t in ipairs(win.tiles) do if t._shown and not t.data.locked then lastOpen = t.data.name end end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  win.Render(true)
  check("Dungeon-Auswahl: erledigter Dungeon steht am Ende seines Abschnitts", lastOpen == "Hall of Thanes", tostring(lastOpen))

  -- Graue Dungeons (2026-11-29): mit Level 30 und Grau-Grenze 5 bringt Hall of Thanes kaum noch Erfahrung
  local unitLevel = UnitLevel
  UnitLevel = function() return 30 end
  C_QuestLog.GetTrivialRange = function() return 5 end
  win.Render(true)
  local greyThanes, greySection
  for _, d in ipairs(R.DungeonList()) do if d.name == "Hall of Thanes" then greyThanes = d end end
  for _, s in ipairs(win.sections) do
    if s.label._shown and s.label._text == ns.F("Hardly worth it at level %d", 30) then greySection = true end
  end
  C_QuestLog.GetTrivialRange = nil
  local noRange
  for _, d in ipairs(R.DungeonList()) do if d.name == "Hall of Thanes" then noRange = d end end
  UnitLevel = unitLevel
  win.Render(true)
  check("Dungeon-Auswahl: grauer Dungeon im Abschnitt \"lohnt kaum noch\"", greyThanes and greyThanes.grey == true
    and greySection == true, greyThanes and tostring(greyThanes.grey))
  check("Dungeon-Auswahl: ohne Grau-Grenze des Clients nichts als grau markiert", noRange and noRange.grey == false)

  -- Schließen bei Klick daneben: GLOBAL_MOUSE_DOWN ohne Maus über dem Fenster oder dem Tor-Knopf
  local over = {}
  local function Hover(f, v) f.IsMouseOver = function() return v end; over[#over + 1] = f end
  local gate = UltimaPanel.buttonByKey.dungeon
  Hover(win, true); Hover(gate, false)
  fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check("Dungeon-Auswahl: Klick ins Fenster lässt es offen", win._shown == true)
  Hover(win, false); Hover(gate, true)
  fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check("Dungeon-Auswahl: Klick auf den Tor-Knopf schließt nicht doppelt", win._shown == true)
  Hover(gate, false)
  fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check("Dungeon-Auswahl: Klick daneben schließt", win._shown == false)
  ns.ToggleRoutePicker()
  local picker = UltimaRoutePicker
  Hover(picker, false); Hover(UltimaPanel.buttonByKey.route, false)
  fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check("Routenwahl: Klick daneben schließt", picker._shown == false)
  -- Minimap-Symbol (Mittelklick öffnet die Routenwahl) zählt als drinnen
  ns.ToggleRoutePicker()
  local mmButton = CreateFrame("Button")
  local minimapButton = ns.MinimapButton
  ns.MinimapButton = function() return mmButton end
  Hover(mmButton, true)
  fire("GLOBAL_MOUSE_DOWN", "MiddleButton")
  check("Routenwahl: Klick auf das Minimap-Symbol schließt nicht doppelt", picker._shown == true)
  ns.MinimapButton = minimapButton
  picker:Hide()
  -- Offenes Dungeon-Fenster zeichnet bei unverändertem Stand nichts neu, bei neuem Stand schon
  ns.ToggleDungeonPicker()
  local sigBefore = win.signature
  local someTile = win.tiles[1]
  someTile.count._text = "unverändert?"
  win.Render()
  check("Dungeon-Auswahl: gleicher Stand zeichnet nicht neu", win.signature == sigBefore and someTile.count._text == "unverändert?")
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 65 end
  win.Render()
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  check("Dungeon-Auswahl: neuer Stand zeichnet neu", win.signature ~= sigBefore and someTile.count._text ~= "unverändert?",
    tostring(someTile.count._text))
  win:Hide()
  local escape = {}
  for _, name in ipairs(UISpecialFrames or {}) do escape[name] = true end
  check("Escape schließt Routenwahl und Dungeon-Auswahl", escape.UltimaRoutePicker == true and escape.UltimaDungeonPicker == true)
  for _, f in ipairs(over) do f.IsMouseOver = nil end

  -- Routenliste: keine Classic-Fassung und kein Zusatz "Classic" mehr
  ns.ToggleRoutePicker()
  local classic, names = 0, {}
  for _, b in ipairs(picker.buttons) do
    if b._shown then
      local text = b.label._text or ""
      if text:find("Classic", 1, true) then classic = classic + 1 end
      if names[text] then classic = classic + 1 end
      names[text] = true
    end
  end
  picker:Hide()
  check("Routenwahl: jede Route nur einmal, ohne Classic", classic == 0, classic .. " doppelt")
  -- Dungeon-Routen nur, wenn der Schalter "Dungeon-Routen" an ist, und dann nur sie (Screenshot 2026-11-29)
  local function Kinds()
    ns.ToggleRoutePicker()
    local plain, dungeon = 0, 0
    -- Art aus der Route, die der Klick lädt (Zeilen tragen kein Etikett mehr, 2026-12-06)
    local rows = {}
    for _, b in ipairs(picker.buttons) do
      local text = b._shown and b.label._text or ""
      if text:find("^%d+%-%d+ ") then rows[#rows + 1] = b end
    end
    local load, loaded = ns.Runner.Load, nil
    ns.Runner.Load = function(id) loaded = id end
    for _, b in ipairs(rows) do
      loaded = nil
      b._OnClick(b, "LeftButton")
      local r = loaded and ns.Runner.Get(loaded)
      if r and r.k == "dungeonroute" then dungeon = dungeon + 1 elseif r then plain = plain + 1 end
      if ns.L["Dungeon"] and (b.label._text or ""):find("  " .. ns.L["Dungeon"], 1, true) then dungeon = -99 end
    end
    ns.Runner.Load = load
    picker:Hide()
    return plain, dungeon
  end
  local kindBefore = ns.db.routeKind
  ns.db.routeKind = "route"
  local p1, d1 = Kinds()
  ns.db.routeKind = "dungeonroute"
  local p2, d2 = Kinds()
  ns.db.routeKind = kindBefore
  check("Routenwahl: Dungeon-Routen nur bei eingeschaltetem Schalter", p1 > 0 and d1 == 0 and p2 == 0 and d2 > 0,
    ("aus: %d/%d, an: %d/%d"):format(p1, d1, p2, d2))

  -- Gespeicherte Classic-Route (ID mit ~2) läuft mit der Forever-Fassung weiter
  ns.cdb.route, ns.cdb.returnRoute = "A:route:24-27 Duskwood/Redridge~2", nil
  local moved = R.MigrateRouteIds()
  check("Classic-Route im Spielstand -> Forever-Fassung gleichen Namens", moved == 1
    and ns.cdb.route == "A:route:24-27 Duskwood/Redridge", tostring(ns.cdb.route))
  ns.cdb.route, ns.cdb.returnRoute = "A:dungeonquests:03. The Deadmines", "A:route:13-15 Westfall~2"
  moved = R.MigrateRouteIds()
  check("Classic-Rückweg im Spielstand -> Forever-Fassung", moved == 1 and ns.cdb.returnRoute == "A:route:13-15 Westfall",
    tostring(ns.cdb.returnRoute))
  ns.cdb.route, ns.cdb.returnRoute = "A:route:gibt es nicht~2", nil
  moved = R.MigrateRouteIds()
  check("Unbekannte Classic-Route bleibt für die automatische Wahl", moved == 0 and ns.cdb.route == "A:route:gibt es nicht~2")
  ns.cdb.returnRoute = nil
  R.Load("A:route:13-15 Westfall")
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
  ns.Update()
end

-- Schritt mit zwei Wegpunkten und zwei NPCs (Deadmines-Vorbereitung Schritt 9, Screenshot 2026-11-14):
-- jeder Wegpunkt gehört zu seinem NPC (Shoni, dann Wilder), nicht beide zum ersten
do
  local R, P = ns.Runner, ns.Progress
  local dm = R.Get("A:dungeonquests:03. The Deadmines")
  local actions = dm and P.Actions(dm.s[9], ns.State.Player()) or {}
  local gotos = {}
  for _, e in ipairs(actions) do if e.a[1] == "goto" then gotos[#gotos + 1] = e end end
  check("Wegpunkt-NPC: erster Wegpunkt gehört zu Shoni", #gotos == 2 and R.GotoNpc and R.GotoNpc(actions, gotos[1]) == "Shoni the Shilent",
    tostring(R.GotoNpc and gotos[1] and R.GotoNpc(actions, gotos[1])))
  check("Wegpunkt-NPC: zweiter Wegpunkt gehört zu Wilder", #gotos == 2 and R.GotoNpc and R.GotoNpc(actions, gotos[2]) == "Wilder Thistlenettle",
    tostring(R.GotoNpc and gotos[2] and R.GotoNpc(actions, gotos[2])))
end

-- Automatik im alten Begrüßungsfenster: Quest noch nicht im Spiel-Cache (kein Titel per ID), der Name
-- aus den Routen-Daten reicht für die Annahme
do
  local R = ns.Runner
  local onQuest, flagged, title = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted, C_QuestLog.GetTitleForQuestID
  C_QuestLog.IsOnQuest = function(q) return q == 2040 or q == 141 end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 65 or q == 132 or q == 135 end
  C_QuestLog.GetTitleForQuestID = function() return nil end
  R.StartBonus("A:dungeonquests:03. The Deadmines")
  ns.Update()
  local picked
  GetNumActiveQuests = function() return 0 end
  GetActiveTitle = function() return nil end
  GetNumAvailableQuests = function() return 2 end
  GetAvailableTitle = function(i) return i == 1 and "Collecting Memories" or "Something else" end
  SelectAvailableQuest = function(i) picked = i end
  fire("QUEST_GREETING")
  check("Automatik: Begrüßungsfenster nimmt Routen-Quest ohne Spiel-Cache an", ns.view.main == 9 and picked == 1,
    "Schritt " .. tostring(ns.view.main) .. ", gewählt " .. tostring(picked))
  check("Automatik: Entscheidung steht im Protokoll", type(ns.db.autoLog) == "table" and #ns.db.autoLog > 0
    and tostring(ns.db.autoLog[#ns.db.autoLog]):find("QUEST_GREETING", 1, true) ~= nil,
    tostring(ns.db.autoLog and ns.db.autoLog[#ns.db.autoLog]))
  R.EndBonus()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted, C_QuestLog.GetTitleForQuestID = onQuest, flagged, title
end

-- Im Greifenflug (Deadmines-Vorbereitung Schritt 10, Screenshot 2026-11-14 00:42): Pfeil und Minimap zeigen
-- nicht zurück zum Greifenmeister, der Pfeil zeigt den Flug
do
  local R = ns.Runner
  local onQuest, flagged, onTaxi = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted, UnitOnTaxi
  local pos = { playerPos[1], playerPos[2], playerPos[3] }
  C_QuestLog.IsOnQuest = function(q) return q == 141 or q == 2040 or q == 167 or q == 168 end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 65 or q == 132 or q == 135 end
  R.StartBonus("A:dungeonquests:03. The Deadmines")
  -- kurz nach dem Abflug: gut 200 Yards vom Greifenmeister (490/-8836), über Stormwind
  playerPos[1], playerPos[2], playerPos[3] = 650, -9000, 0
  -- gestartet in Stormwind (Westfall noch nicht erreicht, sonst entfiele der Schritt per zoneskip)
  local bestMap, zoneText = C_Map.GetBestMapForUnit, GetRealZoneText
  C_Map.GetBestMapForUnit = function() return 1453 end
  GetRealZoneText = function() return "Stormwind City" end
  UnitOnTaxi = function(unit) return unit == "player" end
  ns.Update()
  -- Schritt 10 (Flug) trägt "erledigt mit nächstem": Hauptschritt ist Gryan in Westfall (11), der Flug läuft mit
  local withFlight = false
  for _, si in ipairs(ns.view.with) do if si == 10 then withFlight = true end end
  check("Greifenflug: Hauptschritt Westfall, Flug läuft mit", ns.view.main == 11 and withFlight,
    tostring(ns.view.main) .. ", mit " .. table.concat(ns.view.with, ","))
  -- Nebenbei-Schritte stehen unter dem Hauptschritt, klein, unter "Unterwegs" (Bericht 2026-12-06, Uldaman:
  -- Urnen und Kraftsteine standen groß über "Sprich mit Hammertoe Grez", der Pfeil zeigte aber auf Hammertoe)
  local order, bigWith, lastMain, firstWith = {}, false, 0, nil
  for i, row in ipairs(UltimaPanel.rows or {}) do
    if row._shown ~= false and row.kind then
      order[#order + 1] = row.kind .. (row.big and "*" or "")
      if row.kind == "with" then
        firstWith = firstWith or i
        if row.big then bigWith = true end
      elseif row.kind == "main" then lastMain = i end
    end
  end
  check("Unterwegs: Hauptschritt vor den Nebenbei-Schritten, keiner davon groß", firstWith ~= nil and lastMain > 0
    and lastMain < firstWith and not bigWith, table.concat(order, " "))
  check("Unterwegs: eigene Überschrift über den Nebenbei-Schritten", UltimaPanel.withLabel ~= nil
    and UltimaPanel.withLabel._shown == true, tostring(UltimaPanel.withLabel and UltimaPanel.withLabel._text))
  -- der Reiseplaner darf im Flug keinen Weg "erst zum Greifenmeister" vorschlagen
  local target = ns.Nav.Target()
  check("Greifenflug: kein Ziel zurück zum Greifenmeister", target == nil,
    target and ("%.0f/%.0f"):format(target.x, target.y) or "keines")
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  check("Greifenflug: Pfeil zeigt den Flug statt einer Richtung", ns.Nav.onRide == true and UltimaArrow.ship._shown == true
    and not UltimaArrow.tex._shown, "onRide=" .. tostring(ns.Nav.onRide) .. ", Text " .. tostring(UltimaArrow.dist._text))
  -- gelandet: kein Flug mehr, Pfeil führt wieder (zu Gryan in Westfall)
  UnitOnTaxi = function() return false end
  ns.Update()
  check("Greifenflug: nach der Landung führt der Pfeil wieder", ns.Nav.onRide == false and ns.Nav.Target() ~= nil,
    "onRide=" .. tostring(ns.Nav.onRide))
  UnitOnTaxi = onTaxi
  C_Map.GetBestMapForUnit, GetRealZoneText = bestMap, zoneText
  R.EndBonus()
  playerPos[1], playerPos[2], playerPos[3] = pos[1], pos[2], pos[3]
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
  ns.Update()
end

-- Fast Loot: bei automatischem Plündern alle Beuteplätze sofort aufnehmen, sonst nichts anfassen
do
  local looted = {}
  GetNumLootItems = function() return 3 end
  GetLootSlotInfo = function(i) return nil, "Item " .. i, 1, nil, 1, i == 2 end -- Platz 2 gesperrt
  LootSlot = function(i) looted[#looted + 1] = i end
  GetCVarBool = function(name) return name == "autoLootDefault" end
  IsModifiedClick = function() return false end
  GetTime = GetTime or function() return 0 end
  local now = 100
  local getTime = GetTime
  GetTime = function() now = now + 1 return now end
  ns.db.fastLoot = true
  fire("LOOT_READY", true)
  check("Fast Loot: alle freien Plätze sofort aufgenommen", table.concat(looted, ",") == "3,1", table.concat(looted, ","))
  looted = {}
  fire("LOOT_READY", false)
  check("Fast Loot: ohne automatisches Plündern nichts angefasst", #looted == 0, table.concat(looted, ","))
  looted = {}
  ns.db.fastLoot = false
  fire("LOOT_READY", true)
  check("Fast Loot: abschaltbar", #looted == 0)
  ns.db.fastLoot = true
  ns.cdb.paused = true
  fire("LOOT_READY", true)
  check("Fast Loot: in der Pause nichts angefasst", #looted == 0, table.concat(looted, ","))
  ns.cdb.paused = nil
  GetTime = getTime
end

-- Erledigte Quest-Items (Wunsch Spieler 2026-12-06: Platz schaffen): nur Quest-Items mit Routenbeleg, deren Quests
-- alle abgegeben sind; eingelagert wird nur bei offener Bank, verkauft oder gelöscht nie
do
  local QI = ns.QuestItems
  local routes, cont, inst, turned = ns.routes, C_Container, C_Item.GetItemInfoInstant, C_QuestLog.IsQuestFlaggedCompleted
  ns.routes = { { id = "T:qi", s = {
    { a = { { "collect", i = 9001, q = 901 }, { "collect", i = 9002, q = 902 }, { "collect", i = 9004, q = 901 } } },
    { a = { { "use", i = 9003 }, { "collect", i = 9003, q = 903 }, { "collect", i = 9005, q = 901 }, { "collect", i = 9006, q = 901 }, { "collect", i = 9007, q = 901 } } },
  } } }
  QI.Reindex()
  local spell = C_Item.GetItemSpell
  C_Item.GetItemInfoInstant = function(i) return i, nil, nil, nil, nil, i == 9004 and 0 or 12 end
  C_Item.GetItemSpell = function(i) if i == 9007 then return "Benutzen", 1 end end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 901 or q == 903 end
  local bag = { [1] = { itemID = 9001, stackCount = 3 }, [2] = { itemID = 9002 }, [3] = { itemID = 9003 }, [4] = { itemID = 9004 },
    [5] = { itemID = 9005 }, [6] = { itemID = 9006, hasNoValue = true }, [7] = { itemID = 9007 } }
  local used = {}
  -- Slot 1 meldet questID 0 (beginnt keine Quest), Slot 5 beginnt die offene Quest 905, 9007 hat einen Benutzen-Effekt
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #bag or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and bag[s] or nil end,
    GetContainerItemQuestInfo = function(b, s)
      if b == 0 and s == 5 then return { isQuestItem = true, questID = 905 } end
      if b == 0 and s == 1 then return { isQuestItem = true, questID = 0 } end
      return {} end,
    UseContainerItem = function(b, s) used[#used + 1] = s end }
  local ids = {}
  for _, it in ipairs(QI.Scan()) do ids[#ids + 1] = it.id end
  check("Quest-Items: frei nur abgegebene mit Beleg", table.concat(ids, ",") == "9001,9006", table.concat(ids, ","))
  local enum = Enum
  Enum = { BankType = { Character = 0, Account = 2 } }
  local types, full, saved = {}, false, {}
  -- eingelagert heißt: der Slot ist danach leer; bei voller Bank bleibt alles liegen
  C_Container.UseContainerItem = function(b, s, _, bankType)
    used[#used + 1] = s; types[#types + 1] = bankType
    if not full then saved[s] = bag[s]; bag[s] = {} end
  end
  local function restore() for s, v in pairs(saved) do bag[s] = v end saved = {} end
  check("Quest-Items: ohne offene Bank wird nichts eingelagert", QI.StoreAll() == 0 and #used == 0, #used .. " benutzt")
  fire("BANKFRAME_OPENED")
  InCombatLockdown = function() return true end
  check("Quest-Items: im Kampf wird nichts eingelagert", QI.StoreAll() == 0 and #used == 0, #used .. " benutzt")
  InCombatLockdown = function() return false end
  QI.Refresh()
  local b = QI.Button()
  check("Quest-Items: Bank-Knopf zeigt die freien Quest-Items", b and b._shown and b.label._text == "Quest-Items einlagern (2)",
    b and tostring(b.label._text))
  out = {}
  local stored = QI.StoreAll()
  Run()
  local said = table.concat(out, " | ")
  check("Quest-Items: nur freie Quest-Items in die Charakterbank, andere bleiben", stored == 4
    and table.concat(used, ",") == "1,6" and types[1] == 0 and types[2] == 0
    and said:find("4 erledigte Quest%-Items in die Bank gelegt") and not said:find("voll"), table.concat(used, ",") .. " / " .. said)
  check("Quest-Items: Knopf bleibt bei offener Bank sichtbar, auch mit 0", b._shown and b.label._text == "Quest-Items einlagern (0)",
    tostring(b.label._text))
  restore()
  full, used, out = true, {}, {}
  QI.StoreAll()
  Run()
  said = table.concat(out, " | ")
  check("Quest-Items: volle Bank meldet, was in den Taschen blieb", #used == 2 and said:find("Bank ist voll: 4")
    and not said:find("in die Bank gelegt") and b._shown, said)
  -- ein Stapel passt nur zum Teil in einen Bankstapel: 2 von 3 gehen weg, 1 bleibt
  local store = C_Container.UseContainerItem
  C_Container.UseContainerItem = function(b, s) if s == 1 then bag[1] = { itemID = 9001, stackCount = 1 } end end
  out = {}
  QI.StoreAll()
  Run()
  said = table.concat(out, " | ")
  check("Quest-Items: Teilstapel zählt nur den Rest als liegen geblieben", said:find("2 erledigte Quest%-Items in die Bank gelegt")
    and said:find("Bank ist voll: 2"), said)
  bag[1] = { itemID = 9001, stackCount = 3 }
  C_Container.UseContainerItem = store
  out = {}
  QI.StoreAll() -- Bank ist offen: Einlagern und Nachzaehl-Timer werden geplant
  fire("BANKFRAME_CLOSED") -- Bank vor dem Timer geschlossen
  Run()
  said = table.concat(out, " | ")
  check("Quest-Items: Bank vor dem Timer geschlossen -> keine 'Bank ist voll'-Meldung",
    said:find("Bank ist voll") == nil, said)
  full = false
  fire("BANKFRAME_CLOSED")
  used = {}
  check("Quest-Items: nach dem Schließen der Bank nichts mehr", QI.StoreAll() == 0 and #used == 0 and not b._shown)
  local lines = {}
  local tip = { AddLine = function(_, t) lines[#lines + 1] = t end, Show = function() end }
  QI.OnBagTip(tip, 0, 1); QI.OnBagTip(tip, 0, 6); QI.OnBagTip(tip, 0, 2); QI.OnBagTip(tip, 0, 5)
  check("Quest-Items: Tooltip nur bei freien Quest-Items", #lines == 2 and lines[1]:find("nicht mehr gebraucht"),
    table.concat(lines, " | "))
  fire("BANKFRAME_OPENED")
  ns.db.questItems = false
  lines = {}
  QI.OnBagTip(tip, 0, 1); QI.Refresh()
  check("Quest-Items: abschaltbar", #lines == 0 and not b._shown)
  ns.db.questItems = true
  fire("BANKFRAME_CLOSED")
  Enum = enum
  ns.routes, C_Container, C_Item.GetItemInfoInstant, C_QuestLog.IsQuestFlaggedCompleted = routes, cont, inst, turned
  C_Item.GetItemSpell = spell
  QI.Reindex()
end

-- Dungeon-Vorbereitung endet, sobald alle Quests für den Dungeon im Questlog sind (Vorgabe Spieler
-- 2026-11-14 02:19): Dungeon und Abgabe gehören nicht mehr dazu. Spielstand Deadmines 02:13: Westfall-Kette
-- abgegeben, 2040, 214 und 166 im Log, Schritt 9 (Oh Brother, Collecting Memories) übersprungen.
-- Übersprungene Annahmen zählen nicht als gesammelt (Spieler 02:20: "die quests fehlen noch"): die
-- Vorbereitung führt zurück zu Wilder, auch wenn der Zeiger schon bei 26 steht.
do
  local R, S = ns.Runner, ns.State
  local id = "A:dungeonquests:03. The Deadmines"
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  local playerWorld = S.PlayerWorld
  local done = { [65] = true, [132] = true, [135] = true, [141] = true, [142] = true, [155] = true }
  local active = { [214] = true, [166] = true }
  C_QuestLog.IsOnQuest = function(q) return active[q] == true end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return done[q] == true end
  S.PlayerWorld = function() return 1045.29, -10508.78, 0 end -- Sentinel Hill, bei Gryan Stoutmantle
  R.Load("A:route:13-15 Westfall")
  R.StartBonus(id)
  ns.cdb.manual[id] = { [9] = true } -- der Spieler hat Schritt 9 (Oh Brother, Collecting Memories) übersprungen
  ns.Update()
  check("Dungeon-Vorbereitung: ohne Underground Assault noch nicht fertig", ns.cdb.route == id, tostring(ns.cdb.route))
  active[2040] = true -- Shoni hat Underground Assault gegeben, Oh Brother und Collecting Memories fehlen
  ns.cdb.pointer[id] = 26
  ns.Update()
  check("Dungeon-Vorbereitung: übersprungene Quests fehlen -> zurück zu Wilder (Schritt 9)", ns.cdb.route == id
    and ns.view.main == 9, tostring(ns.cdb.route) .. " Schritt " .. tostring(ns.view.main))
  local outBefore = #out
  active[167], active[168] = true, true -- jetzt hat Wilder beide Quests gegeben
  ns.Update()
  check("Dungeon-Vorbereitung: alle Quests im Log -> zurück zur Leveling-Route", ns.cdb.route == "A:route:13-15 Westfall"
    and ns.cdb.returnRoute == nil, tostring(ns.cdb.route))
  check("Dungeon-Vorbereitung: Meldung nennt den Dungeon", table.concat(out, " | ", outBefore + 1):find("The Deadmines", 1, true) ~= nil,
    table.concat(out, " | ", outBefore + 1))
  S.PlayerWorld = playerWorld
  ns.cdb.manual[id] = nil
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Wegpunkt ohne offene Arbeit (Screenshot 02:28): Underground Assault ist schon im Log, der Pfeil darf nicht
-- erst zu Shoni führen, sondern direkt zu Wilder (Oh Brother, Collecting Memories)
do
  local R, S = ns.Runner, ns.State
  local id = "A:dungeonquests:03. The Deadmines"
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  local playerWorld = S.PlayerWorld
  local done = { [65] = true, [132] = true, [135] = true }
  local active = { [141] = true, [2040] = true }
  C_QuestLog.IsOnQuest = function(q) return active[q] == true end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return done[q] == true end
  S.PlayerWorld = function() return 490.03, -8835.82, 0 end -- Greifenmeister Stormwind, weit von beiden
  R.Load("A:route:13-15 Westfall")
  R.StartBonus(id)
  ns.Update()
  local wp = R.Waypoint(ns.view)
  check("Wegpunkt: erledigter Ort (Shoni) wird übersprungen, Pfeil zu Wilder", ns.view.main == 9 and wp ~= nil
    and math.floor(wp.x) == 501, "Schritt " .. tostring(ns.view.main) .. ", Wegpunkt x " .. tostring(wp and math.floor(wp.x)))
  active[2040] = nil -- ohne Underground Assault: erst zu Shoni
  ns.Update()
  wp = R.Waypoint(ns.view)
  check("Wegpunkt: offene Arbeit bei Shoni -> Pfeil zu Shoni", wp ~= nil and math.floor(wp.x) == 634,
    "Wegpunkt x " .. tostring(wp and math.floor(wp.x)))
  S.PlayerWorld = playerWorld
  R.EndBonus()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Stand in einer Questreihe (Spieler 02:31): "The Defias Brotherhood" 142 ist im Log, die Vorgänger 65 bis 141
-- meldet das Spiel nicht als abgegeben. Die Vorbereitung beginnt beim Stand der Reihe, nicht bei Quest 65.
do
  local R, P = ns.Runner, ns.Progress
  local id = "A:dungeonquests:03. The Deadmines"
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function(q) return q == 142 end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  check("Questreihe: Vorgänger 65 gilt als erledigt, wenn 142 im Log ist", P.Done({ "accept", q = 65 }))
  check("Questreihe: fremde Quest (Underground Assault) bleibt offen", not P.Done({ "accept", q = 2040 }))
  R.Load("A:route:13-15 Westfall")
  R.StartBonus(id)
  ns.Update()
  check("Questreihe: Vorbereitung beginnt beim Stand der Reihe", ns.view.main ~= nil and ns.view.main >= 9,
    "Schritt " .. tostring(ns.view.main))
  R.EndBonus()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Pfeil: Entfernung und Zeit bis zum Ziel über alle Zwischenpunkte, nicht nur bis zum nächsten Wegpunkt
-- (Spieler 2026-11-16). Deadmines-Vorbereitung Schritt 9, du stehst am Greifenmeister, Ziel Wilder.
do
  local R = ns.Runner
  local id = "A:dungeonquests:03. The Deadmines"
  local onQuest, flagged = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsOnQuest = function(q) return q == 141 or q == 2040 end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 65 or q == 132 or q == 135 end
  local pos = { playerPos[1], playerPos[2], playerPos[3] }
  playerPos[1], playerPos[2], playerPos[3] = 490.03, -8835.82, 0
  R.Load("A:route:13-15 Westfall")
  R.StartBonus(id)
  ns.Update()
  ns.Nav.Update(ns.view)
  local target, idx, count = ns.Nav.Target()
  local remaining = ns.Nav.Remaining and ns.Nav.Remaining(playerPos[1], playerPos[2], playerPos[3])
  check("Pfeil-Zeit: Weg zum Ziel hat Zwischenpunkte", target ~= nil and (count or 0) > 2, tostring(count) .. " Punkte")
  local direct = math.sqrt((490.03 - 501.31) ^ 2 + (-8835.82 + 8468.65) ^ 2)
  check("Pfeil-Zeit: Restweg zählt alle Zwischenpunkte (länger als die Luftlinie)", remaining ~= nil and remaining > direct,
    ("%s statt %.0f Yards"):format(tostring(remaining and math.floor(remaining)), direct))
  UltimaArrow._OnUpdate(UltimaArrow, 1)
  -- erste Strecke wie der Pfeil: Abstand aus HBD (im Test fest 350 Yards), dann alle weiteren Zwischenpunkte
  local _, firstLeg = HBD:GetWorldVector(0, playerPos[1], playerPos[2], target.x, target.y)
  local total = ns.Nav.Remaining(playerPos[1], playerPos[2], playerPos[3], firstLeg)
  check("Pfeil-Zeit: Pfeil zeigt die Zeit bis zum Ziel", total ~= nil and total > firstLeg
    and UltimaArrow.time._text == ns.Clock(total / ns.RunSpeed()),
    tostring(UltimaArrow.time._text) .. " / erwartet " .. tostring(total and ns.Clock(total / ns.RunSpeed())))
  playerPos[1], playerPos[2], playerPos[3] = pos[1], pos[2], pos[3]
  R.EndBonus()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = onQuest, flagged
end

-- Audit 2026-11-16, Namensplaketten: Zielrahmen folgt dem Abschalter, Fehler im Handler laufen über ns.Guard
do
  local realExists, realTarget = UnitExists, TargetFrame
  TargetFrame = P("TargetFrame")
  TargetFrame.GetFrameLevel = function() return 1 end
  local realIsPlayer = UnitIsPlayer
  UnitIsPlayer = UnitIsPlayer or function() return false end
  local stubs = { UnitClassification = function() return "normal" end, UnitGUID = function() return nil end }
  local realStubs = {}
  for name, fn in pairs(stubs) do realStubs[name] = _G[name]; _G[name] = _G[name] or fn end
  local realDiff = GetQuestDifficultyColor
  GetQuestDifficultyColor = GetQuestDifficultyColor or function() return { r = 1, g = 1, b = 0 } end
  local outStart = #out
  UnitExists = function(u) return u == "target" or (realExists and realExists(u)) end
  ns.db.questPlates.enabled = true
  fire("PLAYER_LOGIN")
  local count = #created
  fire("PLAYER_TARGET_CHANGED")
  local widget
  for i = count + 1, #created do
    if created[i].level then widget = created[i] break end
  end
  check("Plaketten: Zielrahmen bekommt Level und Rahmen", widget ~= nil and widget._shown == true
    and widget.level._shown == true and #out == outStart, table.concat(out, " | ", outStart + 1))
  ns.db.questPlates.enabled = false
  fire("PLAYER_TARGET_CHANGED")
  check("Plaketten: abgeschaltet -> auch am Zielrahmen nichts", widget ~= nil and widget._shown == false,
    widget and tostring(widget._shown) or "kein Widget")
  ns.db.questPlates.enabled = true
  local realLevel = UnitLevel
  UnitLevel = function(u) if u == "target" then error("Testfehler Plakette") end return realLevel(u) end
  local outBefore = #out
  local ok = pcall(fire, "PLAYER_TARGET_CHANGED")
  local reported = table.concat(out, " | ", outBefore + 1):find("Testfehler Plakette", 1, true) ~= nil
  check("Plaketten: Fehler im Ereignis landet als Meldung, nicht als Absturz", ok and reported,
    "ohne Fehler " .. tostring(ok) .. ", gemeldet " .. tostring(reported))
  UnitLevel = realLevel
  UnitExists, TargetFrame, UnitIsPlayer, GetQuestDifficultyColor = realExists, realTarget, realIsPlayer, realDiff
  for name in pairs(stubs) do _G[name] = realStubs[name] end
end

-- Audit 2026-11-17, Namensplaketten: Questmarker erscheint (vorher fragte Paint eine nie gesetzte globale
-- Variable "npc" ab, QuestInfo lief nie)
do
  local saved = { UnitExists = UnitExists, TargetFrame = TargetFrame, UnitIsPlayer = UnitIsPlayer,
    UnitGUID = UnitGUID, UnitClassification = UnitClassification, GetQuestDifficultyColor = GetQuestDifficultyColor,
    Questie = Questie, QuestieLoader = QuestieLoader, IsAddOnLoaded = C_AddOns.IsAddOnLoaded, strsplit = strsplit }
  strsplit = strsplit or function(sep, str)
    local parts = {}
    for part in (str .. sep):gmatch("(.-)" .. sep) do parts[#parts + 1] = part end
    return (table.unpack or unpack)(parts)
  end
  TargetFrame = P("TargetFrame")
  TargetFrame.GetFrameLevel = function() return 1 end
  UnitIsPlayer = function() return false end
  UnitClassification = function() return "normal" end
  GetQuestDifficultyColor = function() return { r = 1, g = 1, b = 0 } end
  UnitGUID = function(u) if u == "target" then return "Creature-0-1-2-3-4711-0" end end
  UnitExists = function(u) return u == "target" end
  Questie = { icons = { slay = "icon-slay", loot = "icon-loot" }, ICON_TYPE_SLAY = 1 }
  local objective = { Update = function() end, Completed = false, Needed = 8, Collected = 3, Icon = 1 }
  QuestieLoader = { ImportModule = function() return { lookupByKey = { m_4711 = { { objective = objective } } } } end }
  C_AddOns.IsAddOnLoaded = function(name) return name == "Questie" end
  ns.QuestSource.Attach()
  ns.db.questPlates.enabled = true
  local count = #created
  fire("PLAYER_TARGET_CHANGED")
  local quest
  for _, f in ipairs(created) do
    local q = rawget(f, "level") and rawget(f, "quest")
    if q and rawget(q, "_shown") then quest = q end
  end
  check("Plaketten: Questmarker mit Fortschritt am Ziel", quest ~= nil and quest.text._text == "3/8",
    quest and tostring(quest.text._text) or "kein Questmarker sichtbar")
  UnitExists, TargetFrame, UnitIsPlayer, UnitGUID = saved.UnitExists, saved.TargetFrame, saved.UnitIsPlayer, saved.UnitGUID
  UnitClassification, GetQuestDifficultyColor = saved.UnitClassification, saved.GetQuestDifficultyColor
  Questie, QuestieLoader, C_AddOns.IsAddOnLoaded = saved.Questie, saved.QuestieLoader, saved.IsAddOnLoaded
  strsplit = saved.strsplit
  ns.QuestSource.Disable(nil)
  fire("PLAYER_TARGET_CHANGED")
  local _ = count
end

-- Audit 2026-11-17: Geist, Leiche in einer anderen Zone als der Friedhof -> Position über die Eltern-Karte
-- (vorher: keine Position, der Pfeil zeigte zum Routen-Wegpunkt statt zur Leiche)
do
  local saved = { ghost = UnitIsGhost, death = C_DeathInfo, best = C_Map.GetBestMapForUnit, info = C_Map.GetMapInfo }
  UnitIsGhost = function() return true end
  C_Map.GetBestMapForUnit = function() return 1413 end
  C_Map.GetMapInfo = function(m) return { name = "Map " .. m, parentMapID = m == 1413 and 1411 or 0 } end
  C_DeathInfo = { GetCorpseMapPosition = function(m)
    if m == 1411 then return { GetXY = function() return 0.4, 0.6 end } end
  end }
  playerPos[1], playerPos[2], playerPos[3] = 0, 0, 1
  ns.Nav.Update(ns.view)
  local target = ns.Nav.Target()
  local wx, wy = HBD:GetWorldCoordinatesFromZone(0.4, 0.6, 1411)
  check("Geist: Leiche über die Eltern-Karte gefunden", target ~= nil and target.x == wx and target.y == wy,
    target and ("%s/%s statt %s/%s"):format(tostring(target.x), tostring(target.y), wx, wy) or "kein Ziel")
  UnitIsGhost, C_DeathInfo, C_Map.GetBestMapForUnit, C_Map.GetMapInfo = saved.ghost, saved.death, saved.best, saved.info
  ns.Nav.Update(ns.view)
end

-- Audit 2026-11-17 (Bedienung): Pfeil per Befehl/Minimap geschaltet -> Knopf im Panel zeigt den Zustand;
-- /ultima reset wirkt sofort und sagt nicht mehr "nach /reload"
do
  -- seit 2026-12-04 ohne Pfeil-Knopf im Panel: Schalten per Befehl/Minimap/Optionen läuft ohne ihn fehlerfrei
  local was = ns.db.arrow.shown
  local ok1 = pcall(ns.ToggleArrow)
  local afterOne = ns.db.arrow.shown == not was
  local ok2 = pcall(ns.ToggleArrow)
  check("Pfeil-Schalter außerhalb des Panels wirkt ohne Knopf", ok1 and ok2 and afterOne and ns.db.arrow.shown == was
    and ns.panel.buttonByKey.arrow == nil, tostring(ns.db.arrow.shown))
  local outBefore = #out
  SlashCmdList.ULTIMALEVELING("reset")
  local said = table.concat(out, " | ", outBefore + 1)
  check("/ultima reset: sofort, ohne Hinweis auf /reload", said:find("/reload", 1, true) == nil
    and said:find(ns.L["Positions reset."], 1, true) ~= nil, said)
end

-- Audit 2026-11-16, Panel: Routenliste bei verstecktem Fenster, Fehler an den Fehler-Handler des Spiels
do
  local panel = ns.panel
  local wasShown = panel._shown
  if UltimaRoutePicker then UltimaRoutePicker:Hide() end
  panel._shown = false
  ns.ToggleRoutePicker()
  check("Panel: Routenliste zeigt das versteckte Fenster mit", panel._shown == true and UltimaRoutePicker ~= nil
    and UltimaRoutePicker._shown == true, "Fenster " .. tostring(panel._shown))
  UltimaRoutePicker:Hide()
  panel._shown = false
  local combat = InCombatLockdown
  InCombatLockdown = function() return true end
  ns.ToggleRoutePicker()
  check("Panel: im Kampf bei verstecktem Fenster keine unsichtbar offene Liste", UltimaRoutePicker._shown == false)
  InCombatLockdown = combat
  -- Audit 2026-11-23 (umgesetzt 2026-11-29): verstecktes Fenster zeichnet nicht, wertet die Boni aber weiter aus
  panel._shown = false
  UltimaPanel.title._text = "unverändert"
  local tilesCalls, tilesFn = 0, ns.Bonus.Tiles
  ns.Bonus.Tiles = function(...) tilesCalls = tilesCalls + 1 return tilesFn(...) end
  ns.Fire("VIEW", ns.view)
  ns.Bonus.Tiles = tilesFn
  check("Panel: versteckt kein Neuzeichnen, Boni weiter ausgewertet", UltimaPanel.title._text == "unverändert" and tilesCalls == 1,
    tostring(UltimaPanel.title._text) .. ", Boni " .. tilesCalls)
  panel._shown = true
  ns.Fire("VIEW", ns.view)
  check("Panel: sichtbar wieder gezeichnet", UltimaPanel.title._text ~= "unverändert", tostring(UltimaPanel.title._text))
  -- Audit 2026-11-17: Dungeon-Auswahl offen, Routen-Knopf -> Routenliste (vorher schloss er nur die Liste);
  -- seit 2026-11-29 ist die Dungeon-Auswahl ein eigenes Fenster: es schließt, die Routenliste öffnet
  panel._shown = true
  UltimaRoutePicker:Hide()
  ns.ToggleDungeonPicker()
  local dungeonsOpen = UltimaDungeonPicker._shown == true
  ns.ToggleRoutePicker()
  check("Panel: Routen-Knopf wechselt von der Dungeon-Auswahl zur Routenliste", dungeonsOpen
    and UltimaDungeonPicker._shown == false and UltimaRoutePicker._shown == true and UltimaRoutePicker.mode == "routes",
    tostring(UltimaRoutePicker.mode) .. ", offen " .. tostring(UltimaRoutePicker._shown))
  UltimaRoutePicker:Hide()
  panel._shown = wasShown
  local caught
  geterrorhandler = function() return function(msg) caught = msg end end
  ns.Guard("Audit", function() error("Testfehler BugSack") end)
  check("Guard: Fehler geht auch an den Fehler-Handler (BugSack)", caught ~= nil and caught:find("Testfehler BugSack", 1, true) ~= nil,
    tostring(caught))
  geterrorhandler = nil
end

-- Reise-Konzept Phase 3 (docs/KONZEPT-REISE.md 3.1): reine Reise-Schritte der Quelle (Flug, Zone, Ruhestein) sind
-- kein Pflichtschritt, wenn der Reiseplaner zum nächsten Arbeitsschritt führt. Flugpunkt lernen nur mit höchstens
-- 60 s Umweg. Ruhestein binden bleibt Arbeit.
do
  local R = ns.Runner
  local onQ, flag, taxi, taxiIds = C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted, ns.cdb.taxi, ns.cdb.taxiIds
  local pos3, routeBefore = { playerPos[1], playerPos[2], playerPos[3] }, ns.cdb.route
  C_QuestLog.IsOnQuest = function() return false end
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  ns.cdb.taxi, ns.cdb.taxiIds = { ["Southshore, Hillsbrad"] = true, ["Menethil Harbor, Wetlands"] = true },
    { [14] = true, [7] = true }
  -- a) 29-30 Ashenvale, du in Southshore: Schritte 3 (Hafen), 4 (Boot nach Darkshore) und 6 (Flug nach Stonetalon)
  --    sind nur Reise; Arbeit ist Schritt 7 (Keeper Albagorm). Der Planer führt dorthin.
  playerPos[1], playerPos[2], playerPos[3] = -515.48, -711.48, 0
  R.Load("A:route:29-30 Ashenvale")
  ns.cdb.pointer["A:route:29-30 Ashenvale"] = 3
  ns.Update()
  local main = ns.view.main
  local wp = R.Waypoint(ns.view)
  local plan = ns.Travel.Plan(wp)
  local boat = false
  for _, l in ipairs(plan or {}) do if l.icon == "boat" then boat = true end end
  check("Reise-Schritte: Boot und Flug der Quelle entfallen, Ziel ist der Arbeitsschritt 7, Plan mit Boot",
    main == 7 and boat, ("Schritt %s, Boot im Plan %s"):format(tostring(main), tostring(boat)))
  -- b) Flugpunkt lernen: weit abseits (Astranaar, Ziel neben dir in Auberdine) entfällt, nah am Weg bleibt er
  local fpRoute = { id = "T:route:fp", k = "route", n = "FP", f = "A", lo = 1, hi = 60, s = {
    { a = { { "goto", m = 1440, ci = 1, w = true, x = -289.24, y = 2827.34 }, { "fp", to = "Astranaar" } } },
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 620, y = 6420 }, { "accept", q = 999001 } } } } }
  local fpNear = { id = "T:route:fpnear", k = "route", n = "FPnear", f = "A", lo = 1, hi = 60, s = {
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 570, y = 6345 }, { "fp", to = "Auberdine" } } },
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 620, y = 6420 }, { "accept", q = 999001 } } } } }
  ns.routes[#ns.routes + 1] = fpRoute
  ns.routes[#ns.routes + 1] = fpNear
  R.Reindex()
  ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
  playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
  R.Load(fpRoute.id)
  ns.Update()
  local farMain = ns.view.main
  R.Load(fpNear.id)
  ns.Update()
  local nearMain = ns.view.main
  check("Flugpunkt lernen: großer Umweg entfällt, nah am Weg bleibt er",
    farMain == 2 and nearMain == 1, ("weit: Schritt %s, nah: Schritt %s"):format(tostring(farMain), tostring(nearMain)))
  -- c) Kein Fährweg zum Arbeitsschritt (anderer Kontinent ohne Verbindung): der Reise-Schritt der Quelle bleibt
  local noFerry = { id = "T:route:noferry", k = "route", n = "NoFerry", f = "A", lo = 1, hi = 60, s = {
    { a = { { "zone", to = "Nowhere", zm = 9999 } } },
    { a = { { "goto", m = 1439, ci = 77, w = true, x = 10, y = 10 }, { "accept", q = 999002 } } } } }
  ns.routes[#ns.routes + 1] = noFerry
  R.Reindex()
  R.Load(noFerry.id)
  ns.Update()
  check("Reise-Schritt bleibt, wenn der Planer keinen Weg zum Arbeitsschritt kennt", ns.view.main == 1,
    "Schritt " .. tostring(ns.view.main))
  for i = #ns.routes, 1, -1 do
    local id = ns.routes[i].id
    if id == fpRoute.id or id == fpNear.id or id == noFerry.id then table.remove(ns.routes, i) end
  end
  R.Reindex()
  -- d) Code-Prüfung 2026-11-23: Reise-Schritte mit Wissen, das der Planer nicht hat, bleiben
  --    50-51 Searing Gorge #43: Tunnel nach Loch Modan, Tor per Interact-Taste öffnen
  local function MainAt(routeId, pointer, x, y, ci, inMap)
    local inMapReal = ns.State.InMap
    if inMap then ns.State.InMap = function(m) return inMap[m] == true end end
    playerPos[1], playerPos[2], playerPos[3] = x, y, ci
    R.Load(routeId)
    ns.cdb.pointer[routeId] = pointer
    ns.cdb.comp = {}
    ns.Update()
    ns.State.InMap = inMapReal
    return ns.view.main
  end
  local sg
  for _, r in ipairs(ns.routes) do if r.id == "A:route:50-51 Searing Gorge" then sg = r end end
  local sgGo
  for _, a in ipairs(sg and sg.s[42] and sg.s[42].a or {}) do if a[1] == "goto" then sgGo = a end end
  local need = {}
  for _, a in ipairs(sg and sg.s[43].a or {}) do
    if a[1] == "isOnQuest" then for _, q in ipairs(a.ids) do need[q] = true end end
  end
  C_QuestLog.IsOnQuest = function(q) return need[q] == true end
  local sgMain = sg and MainAt(sg.id, 43, sgGo and sgGo.x or 0, sgGo and sgGo.y or 0, 0)
  C_QuestLog.IsOnQuest = function() return false end
  check("Reise-Schritt mit Tunnel/Tor-Hinweis bleibt (Searing Gorge #43)", sgMain == 43, "Schritt " .. tostring(sgMain))
  --    Insel Teldrassil: Reise zwischen Insel und Festland (Boot, Portal) kennt der Planer nicht
  local island = { id = "T:route:island", k = "route", n = "Island", f = "A", lo = 1, hi = 60, s = {
    { a = { { "zone", to = "Darkshore", zm = 1439 } } },
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 620, y = 6420 }, { "accept", q = 999004 } } } } }
  ns.routes[#ns.routes + 1] = island
  R.Reindex()
  local islandMain = MainAt(island.id, 1, 9900, 1800, 1, { [1438] = true })
  check("Reise-Schritt von der Insel Teldrassil aufs Festland bleibt", islandMain == 1, "Schritt " .. tostring(islandMain))
  table.remove(ns.routes)
  R.Reindex()
  --    Rut'theran (Teldrassil) -> Darnassus: nur über das Portal (21-23 Stonetalon/Ashenvale #41)
  local portal = { id = "T:route:portal", k = "route", n = "Portal", f = "A", lo = 1, hi = 60, s = {
    { a = { { "zone", to = "Darnassus", zm = 1457 } } },
    { a = { { "goto", m = 1457, ci = 1, w = true, x = 9945, y = 2500 }, { "accept", q = 999006 } } } } }
  ns.routes[#ns.routes + 1] = portal
  R.Reindex()
  local portalMain = MainAt(portal.id, 1, 8640, 840, 1, { [1438] = true })
  check("Reise-Schritt von Rut'theran nach Darnassus (Portal) bleibt", portalMain == 1, "Schritt " .. tostring(portalMain))
  table.remove(ns.routes)
  R.Reindex()
  --    Reisewissen im Text der Handlung, Ziel auf demselben Kontinent (Thunder Bluff: Aufzug hinunter)
  local lift = { id = "T:route:lift", k = "route", n = "Lift", f = "A", lo = 1, hi = 60, s = {
    { a = { { "zone", to = "Mulgore", zm = 1412, t = "Take the elevator down and exit Thunder Bluff" } } },
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 900, y = 6600 }, { "accept", q = 999007 } } } } }
  ns.routes[#ns.routes + 1] = lift
  R.Reindex()
  local liftMain = MainAt(lift.id, 1, 560, 6340, 1)
  check("Reise-Schritt mit Aufzug im Handlungstext bleibt (Ziel auf demselben Kontinent)", liftMain == 1,
    "Schritt " .. tostring(liftMain))
  table.remove(ns.routes)
  R.Reindex()
  --    Flugpunkt-Umweg mit Reittier (14 Yards/s): halber Umweg in Sekunden
  local fpMount = { id = "T:route:fpmount", k = "route", n = "FPmount", f = "A", lo = 1, hi = 60, s = {
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 560, y = 6600 }, { "fp", to = "Auberdine" } } },
    { a = { { "goto", m = 1439, ci = 1, w = true, x = 700, y = 6340 }, { "accept", q = 999005 } } } } }
  ns.routes[#ns.routes + 1] = fpMount
  R.Reindex()
  ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
  local speed = GetUnitSpeed
  GetUnitSpeed = function() return 14 end
  ns.RunSpeed()
  local mountMain = MainAt(fpMount.id, 1, 560, 6340, 1)
  GetUnitSpeed = speed
  ns.RunSpeed()
  local footMain = MainAt(fpMount.id, 1, 560, 6340, 1)
  check("Flugpunkt-Umweg rechnet mit deiner Geschwindigkeit (beritten bleibt er, zu Fuß entfällt er)",
    mountMain == 1 and footMain == 2, ("beritten Schritt %s, zu Fuß Schritt %s"):format(tostring(mountMain), tostring(footMain)))
  table.remove(ns.routes)
  R.Reindex()
  C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted, ns.cdb.taxi, ns.cdb.taxiIds = onQ, flag, taxi, taxiIds
  playerPos[1], playerPos[2], playerPos[3] = pos3[1], pos3[2], pos3[3]
  R.Load(routeBefore)
end

-- Reise-Konzept Phase 5, Code-Prüfung 2026-11-23: Pfeil auf Luftlinie. Gab es kein Netz (Grund "none"), gilt ein
-- später gefundener Weg sofort (sonst bliebe der Pfeil quer über ein Hindernis). War die Luftlinie bewusst gewählt
-- ("direct"), wechselt der Pfeil unterwegs nur zu einem fast geraden Weg (höchstens 15 % länger).
do
  local R, Nav = ns.Runner, ns.Nav
  local waypoint, find, time = R.Waypoint, ns.Paths.Find, GetTime
  local goalA = { "goto", m = 1439, x = 1000, y = 6340, w = true, ci = 1 }
  R.Waypoint = function() return goalA end
  local now = 0
  GetTime = function() return now end
  local view = { route = { id = "t", s = {} }, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 }
  -- Umweg-Weg nach Norden (etwa 1,4-mal die Luftlinie), als Punkte
  local detour = { { x = 700, y = 6450, ci = 1, w = true, r = 18 }, { x = 900, y = 6450, ci = 1, w = true, r = 18 },
    { x = 1000, y = 6340, ci = 1, w = true, r = 12, final = true } }
  local function Run(reason, gx)
    goalA = { "goto", m = 1439, x = gx, y = 6340, w = true, ci = 1 } -- eigenes Ziel je Lauf: neuer Plan
    detour[3] = { x = gx, y = 6340, ci = 1, w = true, r = 12, final = true }
    playerPos[1], playerPos[2], playerPos[3] = 560, 6340, 1
    ns.Paths.Find = function() return nil, nil, reason end
    Nav.Update({ route = { id = "x" .. reason, s = {} }, lead = {}, sticky = {}, with = {}, open = {}, waiting = 0 })
    Nav.Update(view)
    -- 70 Yards weiter (Neuberechnung "moved"), jetzt findet die Suche den Umweg
    ns.Paths.Find = function() return detour, 600 end
    playerPos[1] = 630
    now = now + 5
    local target = Nav.Target()
    return target and target.x
  end
  local afterNone = Run("none", 1000)
  local afterDirect = Run("direct", 1001)
  R.Waypoint, ns.Paths.Find, GetTime = waypoint, find, time
  check("Pfeil: Luftlinie ohne Netz -> gefundener Weg gilt; bewusste Luftlinie bleibt bei Umweg",
    afterNone == 700 and afterDirect == 1001, ("ohne Netz Ziel x=%s, bewusst x=%s"):format(tostring(afterNone),
      tostring(afterDirect)))
end

-- Laufspur (2026-11-21): Position wird je Sekunde aufgezeichnet, Flug und geschützte Werte unterbrechen
do
  local pos = { playerPos[1], playerPos[2], playerPos[3] }
  local taxi, secret = UnitOnTaxi, ns.IsSecret
  ns.db.trail = {}
  UnitOnTaxi = function() return false end
  playerPos[1], playerPos[2], playerPos[3] = 100, 100, 0
  ns.Nav.RecordTrail()
  playerPos[1] = 120
  ns.Nav.RecordTrail()
  check("Laufspur: Bewegung von 20 Yards wird ein Stück", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  UnitOnTaxi = function() return true end
  playerPos[1] = 140
  ns.Nav.RecordTrail()
  UnitOnTaxi = function() return false end
  playerPos[1] = 160
  ns.Nav.RecordTrail()
  check("Laufspur: Flug unterbricht, kein Stück über den Flug", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  ns.IsSecret = function(v) return v == false end -- im Kampf geschützt: zählt als unterbrochen
  playerPos[1] = 180
  ns.Nav.RecordTrail()
  ns.IsSecret = secret
  check("Laufspur: geschützter Wert unterbricht ohne Fehler", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  -- Schiff/Zeppelin: Position ändert sich, du selbst stehst (eigene Geschwindigkeit 0) -> keine Spur übers Wasser
  local speed = GetUnitSpeed
  GetUnitSpeed = function() return 0 end
  playerPos[1] = 200
  ns.Nav.RecordTrail()
  playerPos[1] = 220
  ns.Nav.RecordTrail()
  GetUnitSpeed = speed
  check("Laufspur: getragen (Schiff) ergibt keine Spur", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  -- Geist nach dem Tod: kein Weg (Geister laufen durch Gelände, das Lebende nicht nehmen)
  local dead = UnitIsDeadOrGhost
  UnitIsDeadOrGhost = function() return true end
  playerPos[1] = 240; ns.Nav.RecordTrail()
  playerPos[1] = 260; ns.Nav.RecordTrail()
  UnitIsDeadOrGhost = dead
  check("Laufspur: Geisterlauf ergibt keine Spur", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  -- Fall zwischen zwei Takten (Klippe hinab, länger als ein Sprung): kein Stück, sonst führte der Weg hinauf
  playerPos[1] = 280; ns.Nav.RecordTrail()
  local falling = IsFalling
  IsFalling = function() return true end
  ns.Nav.WatchFall(0.5); ns.Nav.WatchFall(0.5)
  IsFalling = function() return false end
  ns.Nav.WatchFall(0.1)
  playerPos[1] = 300; ns.Nav.RecordTrail()
  check("Laufspur: Fall zwischen zwei Takten unterbricht", ns.Paths.TrailCount(0) == 1, ns.Paths.TrailCount(0) .. " Stücke")
  -- normaler Sprung (kurz in der Luft) unterbricht nicht: nach dem Absturz setzt die Spur bei 320 neu an
  playerPos[1] = 320; ns.Nav.RecordTrail()
  IsFalling = function() return true end
  ns.Nav.WatchFall(0.4)
  IsFalling = function() return false end
  ns.Nav.WatchFall(0.1)
  playerPos[1] = 340; ns.Nav.RecordTrail()
  IsFalling = falling
  check("Laufspur: kurzer Sprung unterbricht nicht", ns.Paths.TrailCount(0) == 2, ns.Paths.TrailCount(0) .. " Stücke")
  -- schneller bewegt als du selbst läufst (Deck eines fahrenden Schiffs): kein Stück
  local time = GetTime
  local now = 100
  GetTime = function() return now end
  ns.Nav.RecordTrail()
  now = now + 1
  playerPos[1] = 370; ns.Nav.RecordTrail() -- 50 Yards in 1 s bei 7 Yards/s
  GetTime = time
  check("Laufspur: schneller als die eigene Geschwindigkeit ergibt keine Spur", ns.Paths.TrailCount(0) == 2,
    ns.Paths.TrailCount(0) .. " Stücke")
  -- Befehl: /ultima trail zeigt die Anzahl, /ultima trail reset löscht
  local outTrail = #out
  SlashCmdList.ULTIMALEVELING("trail")
  check("Laufspur: /ultima trail nennt die Anzahl", table.concat(out, " | ", outTrail + 1):find("2", 1, true) ~= nil,
    table.concat(out, " | ", outTrail + 1))
  SlashCmdList.ULTIMALEVELING("trail reset")
  check("Laufspur: /ultima trail reset löscht", ns.Paths.TrailCount(0) == 0, ns.Paths.TrailCount(0) .. " Stücke")
  UnitOnTaxi = taxi
  ns.db.trail = {}
  playerPos[1], playerPos[2], playerPos[3] = pos[1], pos[2], pos[3]
end

-- Bericht 2026-12-04: Reise zu einer Zone (Zones.lua) mit Wegpunkt-Vorrang, Ankunft und Chatbefehl
do
  local Z = ns.Zones
  local tripBefore, playerMap = ns.cdb.travelTo, ns.Travel.PlayerMap
  Z.Reset()
  local kalimdor = Z.List(1)
  check("Zonen: Kalimdor hat wählbare Zonen", #kalimdor > 0, #kalimdor .. " Zonen")
  local sorted = true
  for i = 2, #kalimdor do if kalimdor[i - 1].name > kalimdor[i].name then sorted = false end end
  check("Zonen: Liste nach Namen sortiert", sorted)
  local pick = kalimdor[1] or { m = -9, name = "-" }
  ns.Travel.PlayerMap = function() return -1 end
  check("Zonen: Start setzt das Ziel", Z.Start(pick.m) and Z.Active() == pick.m, tostring(Z.Active()))
  check("Zonen: unbekannte Zone startet nicht", Z.Start(-5) == false and Z.Active() == pick.m)
  local goal = Z.Goal()
  check("Zonen: Ziel ist ein Wegpunkt in der Zone", goal ~= nil and goal[1] == "goto" and goal.m == pick.m, tostring(goal and goal.m))
  local wp = ns.Runner.Waypoint(ns.view or {})
  check("Zonen: Reiseziel ersetzt den Routen-Wegpunkt", wp ~= nil and wp.m == pick.m, tostring(wp and wp.m))
  local outArrive = #out
  ns.Travel.PlayerMap = function() return pick.m end
  check("Zonen: Ankunft beendet die Reise", Z.Goal() == nil and Z.Active() == nil, tostring(Z.Active()))
  check("Zonen: Ankunft steht im Chat", table.concat(out, " | ", outArrive + 1):find(pick.name, 1, true) ~= nil,
    table.concat(out, " | ", outArrive + 1))
  ns.Travel.PlayerMap = function() return -1 end
  local dist = ns.State.Distance
  Z.Start(pick.m)
  ns.State.Distance = function() return 30 end
  check("Zonen: Ankunft auch über 60 Yards Nähe", Z.Goal() == nil and Z.Active() == nil, tostring(Z.Active()))
  ns.State.Distance = dist
  local m = Z.Find(pick.name:upper())
  check("Zonen: Suche per Namen ohne Groß-/Kleinschreibung", m == pick.m, tostring(m))
  check("Zonen: leere Suche findet nichts", Z.Find("") == nil)
  SlashCmdList.ULTIMALEVELING("travel " .. pick.name)
  check("Zonen: /ultima travel <Zone> startet", Z.Active() == pick.m, tostring(Z.Active()))
  SlashCmdList.ULTIMALEVELING("travel off")
  check("Zonen: /ultima travel off beendet", Z.Active() == nil, tostring(Z.Active()))
  local outUnknown = #out
  SlashCmdList.ULTIMALEVELING("travel gibtesnicht")
  check("Zonen: unbekannte Zone meldet sich", Z.Active() == nil and #out > outUnknown, tostring(out[#out]))

  -- Bericht 2026-12-04 (Reise nach Tanaris zeigte nur „Travelling to Tanaris“): ohne Plan, weil zu Fuß am
  -- schnellsten, steht trotzdem eine Etappe unter der Zielzeile
  local planFn = ns.Travel.Plan
  Z.Start(pick.m)
  ns.Travel.Plan = function() return nil end
  ns.Fire("VIEW", ns.view)
  local tp = ns.panel.travelPlan or {}
  check("Zonen: Reise ohne Plan zeigt den Weg zu Fuß", #tp == 2 and tostring(tp[2].text):find(pick.name, 1, true) ~= nil
    and tp[2].text ~= tp[1].text, tostring(tp[2] and tp[2].text))
  ns.Travel.Plan = planFn
  Z.Stop()

  -- Schiff Riverglades <-> Tanaris (Steamwheedle Port): beide Richtungen in den Fährdaten, für beide Fraktionen
  local toRg, toTan
  for _, t in ipairs(UltimaTravelData) do
    if t.kind == "boat" and t.m == 1446 and t.dest == 2548 then toRg = t end
    if t.kind == "boat" and t.m == 2548 and t.dest == 1446 then toTan = t end
  end
  check("Fähren: Schiff Tanaris -> Riverglades und zurück, beide Fraktionen",
    toRg and toTan and toRg.f == "B" and toTan.f == "B" and toTan.w and toTan.ci == 0, tostring(toTan and toTan.f))
  -- Allianz im Ödland, Ziel Tanaris: über Riverglades und das Schiff (vorher über Menethil und Theramore zu Fuß)
  local pw, taxi, taxiIds = ns.State.PlayerWorld, ns.cdb.taxi, ns.cdb.taxiIds
  ns.State.PlayerWorld = function() return -2600, -6700, 0 end
  ns.Travel.PlayerMap = function() return 1418 end
  ns.cdb.taxi, ns.cdb.taxiIds = { ["Ironforge, Dun Morogh"] = true, ["Menethil Harbor, Wetlands"] = true,
    ["Theramore, Dustwallow Marsh"] = true }, {}
  ns.Travel.knowledge = ns.Travel.knowledge + 1
  local legs = ns.Travel.Preview(Z.Target(1446)) or {}
  local viaRg = false
  for _, leg in ipairs(legs) do
    if leg.point and leg.point.m == 2548 then viaRg = true end
  end
  check("Fähren: aus dem Ödland nach Tanaris über das Schiff in Riverglades", viaRg, tostring(legs[1] and legs[1].text))
  -- Bericht 2026-12-04: zu Fuß über eine Zonengrenze zeigt der Plan den Übergang als Etappe, der Pfeil zeigt dorthin
  -- (Schimmernde Ebenen in Tausend Nadeln -> Gadgetzan, Übergang aus den Forever-Routen)
  -- Testgerüst rechnet ohne Übergangsdaten (Karten-Mock): hier der echte Übergang als fester Weltpunkt
  local walkData, getMap = UltimaWalkData, C_Map.GetBestMapForUnit
  UltimaWalkData = { { 1441, -3754.9, -6829.0, 1446, -3728.8, -6937.1, 1 } }
  ns.Travel.ResetWalk()
  ns.State.PlayerWorld = function() return -3855.7, -6233.1, 1 end
  ns.Travel.PlayerMap = function() return 1441 end
  C_Map.GetBestMapForUnit = function() return 1441 end
  ns.cdb.taxi, ns.cdb.taxiIds = {}, {}
  ns.Travel.knowledge = ns.Travel.knowledge + 1
  local walkLegs = ns.Travel.Preview({ m = 1446, x = -3738.2, y = -7224.9, w = true, ci = 1 }) or {}
  local cross = walkLegs[1]
  check("Reise: Fußweg über die Zonengrenze zeigt den Übergang nach Tanaris",
    #walkLegs == 2 and cross.kind == "goto" and cross.point.m == 1446 and cross.point.w and cross.point.ci == 1
      and cross.text == ns.F("Go to %s", ns.State.MapName(1446) or "?") and walkLegs[2].kind == "info",
    tostring(cross and cross.text) .. " / " .. #walkLegs)
  check("Reise: Pfeil zeigt auf den Übergang, nicht auf das Ziel", cross ~= nil and ns.Travel.ArrowTarget(walkLegs) == cross.point)
  -- zwei Grenzen (Brachland -> Großer Aufzug -> Tausend Nadeln -> Tanaris): beide Übergänge in Reihenfolge
  UltimaWalkData[2] = { 1413, -1848.9, -4565.4, 1441, -1835.6, -4602.0, 1 }
  ns.Travel.ResetWalk()
  ns.State.PlayerWorld = function() return -1700, -4400, 1 end
  C_Map.GetBestMapForUnit = function() return 1413 end
  local two = ns.Travel.Preview({ m = 1446, x = -3738.2, y = -7224.9, w = true, ci = 1 }) or {}
  check("Reise: zwei Zonengrenzen -> zwei Übergänge in Reihenfolge", #two == 3 and two[1].point and two[1].point.m == 1441
    and two[2].point and two[2].point.m == 1446 and two[3].kind == "info", tostring(#two))
  -- in Tanaris angekommen: kein Übergang mehr, kein Plan
  ns.State.PlayerWorld = function() return -3720, -6900, 1 end
  ns.Travel.PlayerMap = function() return 1446 end
  C_Map.GetBestMapForUnit = function() return 1446 end
  check("Reise: nach dem Übergang kein Plan mehr", ns.Travel.Preview({ m = 1446, x = -3738.2, y = -7224.9, w = true, ci = 1 }) == nil)
  UltimaWalkData, C_Map.GetBestMapForUnit = walkData, getMap
  ns.Travel.ResetWalk()
  ns.State.PlayerWorld, ns.cdb.taxi, ns.cdb.taxiIds = pw, taxi, taxiIds
  ns.Travel.knowledge = ns.Travel.knowledge + 1
  ns.Travel.PlayerMap = function() return -1 end

  -- Navi (Bericht 2026-12-04, „Kachelmenü, Reise wie ein Navi“): Kacheln je Zone mit Level, Abschnitte nach
  -- deinem Level, Vorschau im Tooltip ohne Eingriff in die Führung, Klick startet, Ziel-Karte mit Beenden
  local withLevel = 0
  for _, z in ipairs(Z.List(0)) do if z.lo and z.hi and z.lo <= z.hi then withLevel = withLevel + 1 end end
  check("Navi: Zonen der Östlichen Königreiche haben Levelbereiche", withLevel >= 10, withLevel .. " mit Level")
  check("Navi: Ziel einer bekannten Zone ist ein Wegpunkt", (Z.Target(pick.m) or {}).m == pick.m)
  check("Navi: unbekannte Zone hat kein Ziel", Z.Target(-5) == nil)
  local G = ns.NaviGroup
  check("Navi: Gruppen nach Level", G({ lo = 10, hi = 20 }, 15) == "now" and G({ lo = 17, hi = 20 }, 15) == "now"
    and G({ lo = 18, hi = 25 }, 15) == "higher" and G({ lo = 5, hi = 12 }, 15) == "lower" and G({}, 15) == "other")
  ns.Travel.flyTarget, ns.Travel.ferry = "unverändert", "unverändert"
  ns.Travel.Preview(Z.Target(pick.m))
  check("Navi: Vorschau lässt die laufende Führung unberührt",
    ns.Travel.flyTarget == "unverändert" and ns.Travel.ferry == "unverändert")
  local plan = ns.Travel.Plan
  ns.Travel.Plan = function() ns.Travel.flyTarget = "Vorschau"; error("Testfehler") end
  local okPreview = pcall(ns.Travel.Preview, Z.Target(pick.m))
  ns.Travel.Plan = plan
  check("Navi: Vorschau mit Fehler meldet ihn und stellt die Führung wieder her",
    okPreview == false and ns.Travel.flyTarget == "unverändert")
  ns.Travel.flyTarget, ns.Travel.ferry = nil, nil
  check("Navi: Level-Randwerte (bis 2 über dir passend, Ende unter dir niedriger)",
    G({ lo = 17, hi = 30 }, 15) == "now" and G({ lo = 18, hi = 30 }, 15) == "higher"
    and G({ lo = 1, hi = 15 }, 15) == "now" and G({ lo = 1, hi = 14 }, 15) == "lower")

  ns.Travel.PlayerMap = function() return -1 end
  if UltimaRoutePicker then UltimaRoutePicker:Hide() end
  ns.ToggleNavi()
  local win = UltimaNavi
  check("Navi: Fenster öffnet", win and win._shown == true)
  local tiles = {}
  for _, t in ipairs(win and win.tiles or {}) do if t._shown then tiles[#tiles + 1] = t end end
  check("Navi: eine Kachel je Zone des Kontinents", #tiles == #Z.List(win.ci), #tiles .. " Kacheln")
  local heads = {}
  for _, s in ipairs(win.sections) do if s.label._shown then heads[#heads + 1] = s.label._text end end
  check("Navi: Abschnitte beginnen mit deinem Level", heads[1] ~= nil
    and (heads[1] == ns.F("For your level (%d)", ns.State.Player().level) or heads[1] == ns.L["Higher zones"]),
    table.concat(heads, " | "))
  check("Navi: ohne Ziel keine Ziel-Karte", win.trip._shown ~= true)
  local tile = tiles[1]
  local lines = {}
  local tip = GameTooltip
  GameTooltip = setmetatable({ SetText = function(_, s) lines[#lines + 1] = s end,
    AddLine = function(_, s) lines[#lines + 1] = s end }, { __index = function() return function() end end })
  if tile then tile._OnEnter(tile) end
  GameTooltip = tip
  local all = table.concat(lines, " | ")
  check("Navi: Tooltip zeigt Weg und Klickhinweis", all:find(ns.L["Way there:"], 1, true) ~= nil
    and all:find(ns.L["Click to start the navigation."], 1, true) ~= nil, all)
  if tile then tile._OnClick(tile) end
  check("Navi: Klick startet die Reise und schließt", tile and Z.Active() == tile.data.m and win._shown ~= true,
    tostring(Z.Active()))
  ns.ToggleNavi()
  check("Navi: Ziel-Karte mit Ziel und Glutmarke auf der Kachel", win.trip._shown == true
    and win.trip.title._text == ns.F("Travelling to %s", tile.data.name) and tile.ember._shown == true,
    tostring(win.trip.title._text))
  win.trip.stop._OnClick(win.trip.stop)
  check("Navi: Beenden stoppt die Reise", Z.Active() == nil and win.trip._shown ~= true)
  local other = win.ci == 0 and 1 or 0
  for _, tab in ipairs(win.tabs) do if tab.ci == other then tab._OnClick(tab) end end
  check("Navi: Reiter wechselt den Kontinent", win.ci == other and #Z.List(other) > 0)
  ns.ToggleRoutePicker()
  check("Navi: Routenwahl schließt das Navi", win._shown ~= true)
  if UltimaRoutePicker then UltimaRoutePicker:Hide() end
  ns.ToggleNavi()
  ns.ToggleDungeonPicker()
  check("Navi: Dungeon-Auswahl schließt das Navi", win._shown ~= true and UltimaDungeonPicker._shown == true)
  UltimaDungeonPicker:Hide()
  SlashCmdList.ULTIMALEVELING("travel")
  check("Navi: /ultima travel ohne Zone öffnet das Navi", win._shown == true)
  win:Hide()
  ns.cdb.travelTo, ns.Travel.PlayerMap = tripBefore, playerMap
end

-- Nav: der Ziel-Ticker (0,25 s) laeuft nur mit Ziel; der Fall-Waechter immer (Laufspur lernt auch ohne Route)
do
    local Nav = ns.Nav
    Nav.SetActive(false)
    check("Ohne Route: kein Ziel-Ticker", Nav.TargetTickerActive() == false)
    check("Fall-Waechter laeuft auch ohne Route", type(Nav.watcher and Nav.watcher._OnUpdate) == "function")
    Nav.SetActive(true)
    check("Mit Route: Ziel-Ticker laeuft", Nav.TargetTickerActive() == true)
    Nav.SetActive(true)
    check("Doppeltes Aktivieren: weiter genau ein Ticker", Nav.TargetTickerActive() == true)
    Nav.SetActive(false)
    check("Route entfernt: Ziel-Ticker weg", Nav.TargetTickerActive() == false)
end

-- MaxLevel: unter dem Hoechstwert zuruecksetzen, auf Hoechststufe ohne Route abschalten,
-- mit offener Route Dialog zeigen, Keep hebt nur die eigene Pause auf
do
  local Max = ns.MaxLevel
  local unitLevel, maxPlayerLevel, openRoute = UnitLevel, GetMaxPlayerLevel, Max.OpenRoute
  local saved = { maxLevel = ns.cdb.maxLevel, paused = ns.cdb.paused, maxPaused = ns.cdb.maxPaused,
    welcomed = ns.cdb.welcomed, route = ns.cdb.route }
  local panelShown = ns.panel and ns.panel:IsShown()
  local function resetMax()
    ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused, ns.cdb.welcomed, ns.cdb.route =
      saved.maxLevel, saved.paused, saved.maxPaused, saved.welcomed, saved.route
    UnitLevel, GetMaxPlayerLevel, Max.OpenRoute = unitLevel, maxPlayerLevel, openRoute
    if ns.panel then if panelShown then ns.panel:Show() else ns.panel:Hide() end end
    if UltimaMaxLevel then UltimaMaxLevel:Hide() end
    if ns.ApplyPause then ns.ApplyPause() end
  end
  local function setLevel(level)
    UnitLevel = function() return level end
    GetMaxPlayerLevel = function() return 60 end
  end
  setLevel(14)
  check("MaxLevel: unter Hoechststufe AtMax falsch", Max.AtMax() == false)
  ns.cdb.maxLevel, ns.cdb.maxPaused = "off", nil
  Max.Check()
  check("MaxLevel: unter Hoechststufe setzt Check maxLevel auf nil", ns.cdb.maxLevel == nil)
  resetMax()
  setLevel(60)
  ns.cdb.route, ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused, ns.cdb.welcomed = nil, nil, nil, nil, nil
  Max.Check()
  check("MaxLevel: Stufe 60 ohne Route setzt maxLevel off und Pause",
    ns.cdb.maxLevel == "off" and ns.cdb.paused == true)
  check("MaxLevel: Stufe 60 ohne Route setzt maxPaused und welcomed",
    ns.cdb.maxPaused == true and ns.cdb.welcomed == true)
  resetMax()
  setLevel(60)
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, nil, nil
  Max.OpenRoute = function() return { n = "13-15 Testroute" } end
  if UltimaMaxLevel then UltimaMaxLevel:Hide() end
  Max.Check()
  check("MaxLevel: offene Route zeigt Dialog UltimaMaxLevel",
    UltimaMaxLevel ~= nil and UltimaMaxLevel._shown == true,
    UltimaMaxLevel and tostring(UltimaMaxLevel._shown) or "kein Dialog")
  check("MaxLevel: offener Dialog laesst maxLevel nil", ns.cdb.maxLevel == nil)
  resetMax()
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, nil, nil
  Max.TurnOff()
  Max.Keep()
  check("MaxLevel: Keep nach TurnOff setzt keep, Pause aus, maxPaused nil",
    ns.cdb.maxLevel == "keep" and ns.cdb.paused == false and ns.cdb.maxPaused == nil)
  resetMax()
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, true, nil
  Max.TurnOff()
  check("MaxLevel: TurnOff behaelt vorhandene Pause ohne maxPaused",
    ns.cdb.maxLevel == "off" and ns.cdb.paused == true and ns.cdb.maxPaused == nil)
  Max.Keep()
  check("MaxLevel: Keep behaelt vorhandene Pause", ns.cdb.maxLevel == "keep" and ns.cdb.paused == true)
  resetMax()
end

-- Speed: Schrottverkauf nur grauer Ware mit Wert, Reparatur nur bei genug Geld,
-- Zwischensequenz nur mit Einstellung und ohne Umschalt abbrechen
do
  local Speed = ns.Speed
  local container, itemInfo = C_Container, C_Item and C_Item.GetItemInfo
  local canRepair, repairCost, getMoney, repairAll = CanMerchantRepair, GetRepairAllCost, GetMoney, RepairAllItems
  local cancelCinematic, stopCinematic, shiftDown = CinematicFrame_CancelCinematic, StopCinematic, IsShiftKeyDown
  local savedDb = { skip = ns.db.skipCinematics, sell = ns.db.sellJunk, repair = ns.db.autoRepair }
  local savedPaused = ns.cdb.paused
  local function resetSpeed()
    C_Container = container
    C_Item.GetItemInfo = itemInfo
    CanMerchantRepair, GetRepairAllCost, GetMoney, RepairAllItems = canRepair, repairCost, getMoney, repairAll
    CinematicFrame_CancelCinematic, StopCinematic, IsShiftKeyDown = cancelCinematic, stopCinematic, shiftDown
    ns.db.skipCinematics, ns.db.sellJunk, ns.db.autoRepair = savedDb.skip, savedDb.sell, savedDb.repair
    ns.cdb.paused = savedPaused
  end
  local used = {}
  local junk = {
    { quality = 0, itemID = 1001, stackCount = 1 },
    { quality = 0, itemID = 1002, stackCount = 1 },
    { quality = 0, itemID = 1003, stackCount = 1, hasNoValue = true },
    { quality = 1, itemID = 1004, stackCount = 1 },
  }
  C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and #junk or 0 end,
    GetContainerItemInfo = function(bag, slot) return bag == 0 and junk[slot] or nil end,
    UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot end }
  C_Item.GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 25 end
  local sold, money = Speed.SellJunk()
  check("Speed: SellJunk verkauft nur grauen Schrott mit Wert", #used == 2 and sold == 2 and money == 50,
    table.concat(used, ","))
  resetSpeed()
  local repairs, funds = {}, 1000
  CanMerchantRepair = function() return true end
  GetRepairAllCost = function() return 500, true end
  GetMoney = function() return funds end
  RepairAllItems = function(useGuildMoney) repairs[#repairs + 1] = useGuildMoney end
  local cost = Speed.Repair()
  check("Speed: Repair einmal mit false bei genug Geld", #repairs == 1 and repairs[1] == false and cost == 500,
    #repairs .. " Aufrufe")
  repairs, funds = {}, 100
  cost = Speed.Repair()
  check("Speed: Repair ohne genug Geld kein Aufruf", #repairs == 0 and cost == 0, #repairs .. " Aufrufe")
  resetSpeed()
  local cancels, stops = 0, 0
  CinematicFrame_CancelCinematic = function() cancels = cancels + 1 end
  StopCinematic = function() stops = stops + 1 end
  ns.cdb.paused = false
  IsShiftKeyDown = function() return false end
  ns.db.skipCinematics = true
  Speed.OnCinematic()
  check("Speed: Cinematic mit Einstellung ohne Umschalt abbrechen", cancels == 1 and stops == 0, cancels .. " Aufrufe")
  cancels = 0
  IsShiftKeyDown = function() return true end
  Speed.OnCinematic()
  check("Speed: Cinematic mit Umschalt laufen lassen", cancels == 0 and stops == 0, cancels .. " Aufrufe")
  cancels = 0
  ns.db.skipCinematics = false
  IsShiftKeyDown = function() return false end
  Speed.OnCinematic()
  check("Speed: Cinematic ohne Einstellung laufen lassen", cancels == 0 and stops == 0, cancels .. " Aufrufe")
  resetSpeed()
end

-- MaxLevel/Speed Ergaenzung: Keep im Kampf, Warten ohne Questdaten, neue Stufengrenze,
-- Haendler-Reparatur per Timer, Verkaufsgrenze, gesperrte Teile, Film stoppen
do
  local Max = ns.MaxLevel
  local unitLevel, maxPlayerLevel = UnitLevel, GetMaxPlayerLevel
  local combat, togglePanel, afterTimer = InCombatLockdown, ns.TogglePanel, C_Timer.After
  local questsReady = ns.questsReady
  local saved = { maxLevel = ns.cdb.maxLevel, paused = ns.cdb.paused, maxPaused = ns.cdb.maxPaused,
    welcomed = ns.cdb.welcomed, route = ns.cdb.route }
  local panelShown = ns.panel and ns.panel:IsShown()
  local panelToggle = ns.panel and ns.panel.toggleAfterCombat
  local function resetMaxExtra()
    UnitLevel, GetMaxPlayerLevel = unitLevel, maxPlayerLevel
    InCombatLockdown, ns.TogglePanel, C_Timer.After = combat, togglePanel, afterTimer
    ns.questsReady = questsReady
    ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused, ns.cdb.welcomed, ns.cdb.route =
      saved.maxLevel, saved.paused, saved.maxPaused, saved.welcomed, saved.route
    if ns.panel then
      ns.panel.toggleAfterCombat = panelToggle
      if panelShown then ns.panel:Show() else ns.panel:Hide() end
    end
    if ns.ApplyPause then ns.ApplyPause() end
  end
  InCombatLockdown = function() return true end
  local toggles = 0
  ns.TogglePanel = function() toggles = toggles + 1 end
  if ns.panel then ns.panel:Hide(); ns.panel.toggleAfterCombat = nil end
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, false, nil
  Max.Keep()
  check("MaxLevel: Keep im Kampf ruft TogglePanel einmal, zeigt nicht direkt",
    toggles == 1 and ns.panel ~= nil and ns.panel:IsShown() == false and ns.cdb.maxLevel == "keep",
    toggles .. " Aufrufe")
  toggles = 0
  if ns.panel then ns.panel:Hide(); ns.panel.toggleAfterCombat = true end
  Max.Keep()
  check("MaxLevel: Keep im Kampf ohne Aufruf bei vorgemerktem Wechsel",
    toggles == 0 and ns.panel ~= nil and ns.panel:IsShown() == false, toggles .. " Aufrufe")
  InCombatLockdown = combat
  ns.TogglePanel = togglePanel
  UnitLevel = function() return 60 end
  GetMaxPlayerLevel = function() return 60 end
  ns.questsReady = false
  ns.cdb.route = { n = "Testroute" }
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, false, nil
  local scheduledMax = {}
  C_Timer.After = function(delay, fn) scheduledMax[#scheduledMax + 1] = { delay = delay, fn = fn } end
  Max.Check()
  C_Timer.After = afterTimer
  check("MaxLevel: Stufe 60 ohne Questdaten wartet 3 s statt TurnOff",
    ns.cdb.maxLevel == nil and ns.cdb.paused == false and #scheduledMax == 1
    and scheduledMax[1].delay == 3 and type(scheduledMax[1].fn) == "function",
    #scheduledMax .. " Timer")
  ns.questsReady = questsReady
  ns.cdb.route = nil
  ns.cdb.maxLevel, ns.cdb.paused, ns.cdb.maxPaused = nil, false, nil
  if ns.panel then ns.panel.toggleAfterCombat = nil end
  Max.TurnOff()
  check("MaxLevel: TurnOff schaltet aus und pausiert selbst",
    ns.cdb.maxLevel == "off" and ns.cdb.paused == true and ns.cdb.maxPaused == true)
  UnitLevel = function() return 60 end
  GetMaxPlayerLevel = function() return 70 end
  Max.Check()
  check("MaxLevel: Unter neuer Grenze setzt Check Pause und maxLevel zurueck",
    ns.cdb.paused == false and ns.cdb.maxLevel == nil and ns.cdb.maxPaused == nil,
    tostring(ns.cdb.maxLevel) .. "/" .. tostring(ns.cdb.paused))
  resetMaxExtra()
end

do
  local Speed = ns.Speed
  local container, itemInfo = C_Container, C_Item and C_Item.GetItemInfo
  local canRepair, repairCost, getMoney, repairAll = CanMerchantRepair, GetRepairAllCost, GetMoney, RepairAllItems
  local shiftDown, afterTimer = IsShiftKeyDown, C_Timer.After
  local movieFrame = MovieFrame
  local savedDb = { skip = ns.db.skipCinematics, sell = ns.db.sellJunk, repair = ns.db.autoRepair }
  local savedPaused = ns.cdb.paused
  local function resetSpeedExtra()
    C_Container = container
    C_Item.GetItemInfo = itemInfo
    CanMerchantRepair, GetRepairAllCost, GetMoney, RepairAllItems = canRepair, repairCost, getMoney, repairAll
    IsShiftKeyDown, C_Timer.After, MovieFrame = shiftDown, afterTimer, movieFrame
    ns.db.skipCinematics, ns.db.sellJunk, ns.db.autoRepair = savedDb.skip, savedDb.sell, savedDb.repair
    ns.cdb.paused = savedPaused
  end
  local merchantItems = {}
  local used, repairs, scheduled = {}, {}, {}
  local function clearList(list) for i = #list, 1, -1 do list[i] = nil end end
  local function clearAll() clearList(used); clearList(repairs); clearList(scheduled) end
  C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and #merchantItems or 0 end,
    GetContainerItemInfo = function(bag, slot) return bag == 0 and merchantItems[slot] or nil end,
    UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot end }
  C_Item.GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 25 end
  CanMerchantRepair = function() return true end
  GetRepairAllCost = function() return 500, true end
  GetMoney = function() return 1000 end
  RepairAllItems = function() repairs[#repairs + 1] = true end
  C_Timer.After = function(delay, fn) scheduled[#scheduled + 1] = { delay = delay, fn = fn } end
  IsShiftKeyDown = function() return false end
  ns.db.skipCinematics, ns.db.sellJunk, ns.db.autoRepair = false, true, true
  ns.cdb.paused = false
  merchantItems = { { quality = 0, itemID = 1001, stackCount = 1 } }
  clearAll()
  Speed.OnMerchant()
  check("Speed: Haendler verkauft Schrott, Reparatur erst per Timer 0.5",
    #used == 1 and #repairs == 0 and #scheduled == 1 and scheduled[1].delay == 0.5
    and type(scheduled[1].fn) == "function",
    #used .. " verkauft, " .. #scheduled .. " Timer")
  if scheduled[1] then scheduled[1].fn() end
  check("Speed: Haendler-Timer repariert genau einmal", #repairs == 1, #repairs .. " Aufrufe")
  merchantItems = {}
  clearAll()
  Speed.OnMerchant()
  check("Speed: Haendler ohne Schrott repariert sofort",
    #used == 0 and #repairs == 1 and #scheduled == 0, #repairs .. " Aufrufe")
  merchantItems = { { quality = 0, itemID = 1001, stackCount = 1 } }
  clearAll()
  IsShiftKeyDown = function() return true end
  Speed.OnMerchant()
  check("Speed: Haendler mit Umschalt verkauft und repariert nicht",
    #used == 0 and #repairs == 0 and #scheduled == 0)
  IsShiftKeyDown = function() return false end
  clearAll()
  ns.cdb.paused = true
  Speed.OnMerchant()
  check("Speed: Haendler pausiert verkauft und repariert nicht",
    #used == 0 and #repairs == 0 and #scheduled == 0)
  ns.cdb.paused = false
  merchantItems = { { quality = 0, itemID = 2000, stackCount = 1, isLocked = true } }
  for i = 2, 16 do merchantItems[i] = { quality = 0, itemID = 2000 + i, stackCount = 1 } end
  clearList(used)
  local sold = Speed.SellJunk()
  local lockedUsed = false
  for _, entry in ipairs(used) do if entry == "0:1" then lockedUsed = true end end
  check("Speed: SellJunk verkauft hoechstens 12 graue Teile", sold == 12 and #used == 12,
    sold .. " verkauft")
  check("Speed: SellJunk ueberspringt gesperrtes graues Teil", lockedUsed == false,
    table.concat(used, ","))
  local stops, hides = 0, 0
  MovieFrame = { StopMovie = function() stops = stops + 1 end,
    IsShown = function() return true end, Hide = function() hides = hides + 1 end }
  ns.db.skipCinematics = true
  Speed.OnMovie()
  check("Speed: OnMovie stoppt und versteckt Film je genau einmal",
    stops == 1 and hides == 1, stops .. "/" .. hides)
  resetSpeedExtra()
end

io.write(fails == 0 and "Alle Pruefungen OK\n" or (fails .. " Pruefungen fehlgeschlagen\n"))
os.exit(fails == 0 and 0 or 1)
