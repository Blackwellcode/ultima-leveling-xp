-- Ultima Leveling XP: Kern. Namensraum, gespeicherte Daten, Ereignisbus.
-- Alle Module teilen den Namensraum "ns" (local addonName, ns = ...).
local addonName, ns = ...

ns.NAME = addonName
local projectId, mainlineId = _G.WOW_PROJECT_ID, _G.WOW_PROJECT_MAINLINE
ns.GAME = (projectId and mainlineId and projectId == mainlineId) and "RETAIL" or "FOREVER"
ns.RETAIL = ns.GAME == "RETAIL"
ns.TITLE = "Ultima Leveling XP" -- Produktname, wird nicht übersetzt
ns.PREFIX = "|cff40d0ffUltima:|r "
ns.WARN = "|cffff5a4eUltima:|r "

local DEFAULTS = {
    account = {
        -- window.point und arrow.point entstehen beim Verschieben; ohne sie gilt die Ausgangslage
        window = { collapsed = false, autoScale = true, scale = 1, alpha = 1, combatAlpha = 0.6, locked = false },
        arrow = { shown = true, scale = 1 },
        minimap = { hide = false },
        questPlates = { enabled = true, border = true, dangerDiff = 5, eliteDangerDiff = 3 },
        routeKind = "route",   -- route, dungeonroute
        predecessorFirst = true, -- unfertige Vorgänger-Route zuerst wählen
        dungeonSteps = false,  -- Schritte zeigen, die in einen Dungeon führen (alle Dungeons)
        dungeons = {},         -- einzelne Dungeons (Kürzel -> true), zusätzlich zu dungeonSteps
        hints = true,          -- Hinweistexte unter den Handlungen zeigen
        hintCount = 3,         -- so viele Hinweise je Schritt
        showNext = true,       -- Vorschau auf den nächsten Schritt
        questInfo = true,      -- Kurzbeschreibung je Quest (Questziel-Text des Spiels)
        autoQuest = true,      -- Quests der Route automatisch annehmen und abgeben (Umschalt setzt aus)
        autoTrain = true,      -- beim Lehrer die verlangten Zauber kaufen
        autoFly = true,        -- beim Flugmeister das Ziel wählen
        skipCinematics = true, -- Retail: Zwischensequenzen überspringen (src/Speed.lua, Umschalt lässt sie laufen)
        sellJunk = true,       -- Retail: Schrott beim Händler verkaufen
        autoRepair = true,     -- Retail: beim Händler aus eigenem Gold reparieren
        fastLoot = true,       -- bei automatischem Plündern alles sofort aufnehmen (src/Loot.lua)
        questItems = true,     -- erledigte Quest-Items markieren, an der Bank einlagern (src/QuestItems.lua)
        travel = { flights = true, minSaving = 90 }, -- Reiseplaner: Flug/Ruhestein ab so vielen Sekunden Ersparnis
        tiles = { shown = true },
        announce = true,       -- verlorene Boni und Gefahren in der Bildschirmmitte melden
        dangerWarn = true, dangerGap = 3, groupWarn = true,
        pins = { world = true, minimap = true, dots = 8 },
        buttons = { item = true, target = true },
        talents = { overlay = true, remind = true }, -- Leveling-Talente im Talentfenster, Erinnerung an freie Punkte
        trail = {},            -- eigene Laufspuren je Kontinent (src/Engine/Paths.lua), ergänzen das Wegnetz
        lang = "auto",         -- Oberflächen-Sprache: "auto" = Client-Sprache, sonst Code wie "deDE"
        auraIds = {},          -- im Spiel gelernte Zauber-IDs der Forever-Buffs (Schlüssel -> spellId)
        campItems = {},        -- im Spiel gelernte Lagerfeuer-Items (itemID -> true)
    },
    char = {
        -- route (aktive Routen-ID) und returnRoute entstehen bei der Routenwahl;
        -- talentBuild (Index des gewählten Leveling-Builds) bei eigener Wahl im Talentfenster, sonst automatisch
        paused = false,        -- Pause-Knopf: keine Automatik, kein Pfeil, keine Kartenpunkte, keine Schrittzeilen
        manual = {},           -- [routeId] = { [stepIndex] = true } von Hand abgehakt
        pointer = {},          -- [routeId] = Index des aktuellen Haupt-Schritts (läuft nur vorwaerts)
        marks = {},            -- [routeId] = { [stepIndex .. ":" .. actionIndex] = true } Ereignis-Marken
        ver = {},              -- [routeId] = Fingerabdruck der Route, zu dem die Schrittnummern gehören
        comp = {},             -- [routeId] = { stepIndex, ... } Begleiter vor dem Zeiger (Vorlauf, Dauer, "mit")
        open = {},             -- [routeId] = { [stepIndex] = questId } zurückgestellte Abgaben
        carry = {},            -- { { r = routeId, si, q } }: zurückgestellte Abgaben früherer Routen
        back = {},             -- [routeId] = stepIndex: per "Zurück" gewählter Haupt-Schritt (bis Überspringen)
        unavail = {},          -- [questId] = true: beim Questgeber nicht im Angebot (bis zum nächsten Level)
        taxi = {},             -- [Name] = true: bekannte Flugpunkte (Name in Client-Sprache, Rückfall)
        taxiIds = {},          -- [Knoten-ID] = true: bekannte Flugpunkte, sprachunabhängig
        taxiNames = {},        -- [Knoten-ID] = Name in Client-Sprache (beim Flugmeister gesehen)
        professions = { firstaid = true, cooking = true, fishing = true }, -- Berufe entlang der Route (false = überspringen)
        -- welcomed (Willkommensfenster gesehen) entsteht beim Schließen des Fensters
    },
}

ns.DEFAULTS = DEFAULTS

local function Fill(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            Fill(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

-------------------------------------------------------------------------------
-- Ereignisbus: Module koppeln sich über Namen, nicht über direkte Aufrufe.
-------------------------------------------------------------------------------
local listeners = {}
function ns.On(name, fn)
    listeners[name] = listeners[name] or {}
    table.insert(listeners[name], fn)
end
-- Jeder Listener läuft geschützt: ein Fehler in einem Modul bricht die übrigen Listener nicht ab. Er
-- erscheint einmal je Meldung im Chat und geht an den Fehler-Handler (BugSack), statt still zu verschwinden.
local busReported = {}
local function ReportListenerError(name, err)
    local text = tostring(err)
    local key = name .. text
    if busReported[key] then return end
    busReported[key] = true
    print(ns.WARN .. name .. ": " .. text)
    local handler = geterrorhandler and geterrorhandler()
    if handler then pcall(handler, text) end
end

function ns.Fire(name, ...)
    local list = listeners[name]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then ReportListenerError(name, err) end
    end
end

-------------------------------------------------------------------------------
-- Gespeicherte Daten
-------------------------------------------------------------------------------
-- Pause (Knopf in der Leiste): der Fortschritt zählt weiter (Quests im Log), aber Ultima handelt und zeigt
-- nichts, bis du fortsetzt
function ns.Paused()
    return ns.cdb ~= nil and ns.cdb.paused == true
end

function ns.InitDB(account, char)
    -- Oberflächen-Sprache folgt dem Client, bis du mit /ultima sprache selbst wählst (langChosen).
    -- So wird auch ein früher automatisch gesetztes "deDE" wieder zur Client-Sprache.
    if not account.langChosen then account.lang = "auto" end
    Fill(account, DEFAULTS.account)
    Fill(char, DEFAULTS.char)
    ns.db, ns.cdb = account, char
    if ns.ApplyLanguage then ns.ApplyLanguage() end
end

if CreateFrame then
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, name)
        if name ~= addonName then return end
        self:UnregisterEvent("ADDON_LOADED")
        UltimaAccountDB = UltimaAccountDB or {}
        UltimaCharDB = UltimaCharDB or {}
        ns.InitDB(UltimaAccountDB, UltimaCharDB)
        ns.Fire("READY")
    end)
end
