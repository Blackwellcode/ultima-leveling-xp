-- Helfer rund um den aktuellen Schritt:
--   Ziel-Knopf   geschützter Knopf, der den NPC oder Gegner des Schritts anvisiert (/targetexact)
--   Lehrer       kauft beim Lehrer genau die Zauber, die der Schritt verlangt
--   Flugmeister  merkt sich bekannte Flugpunkte und wählt das Flugziel des Schritts
-- Lehrer und Flug gehören zur Automatik (/ultima quests schaltet sie ab, Umschalt setzt sie aus).
local _, ns = ...
local R, P, S = ns.Runner, ns.Progress, ns.State

-- Offene Handlungen einer Art in den angezeigten Schritten
-- Offene Handlungen mit diesem Kürzel in den angezeigten Schritten. Mit where: Liste von
-- { a = Handlung, route = Routen-ID, si = Schritt, ai = Index }, um genau diese Handlung zu markieren.
local function PendingOf(tag, where)
    local list = {}
    local view = ns.view
    if not (view and view.route) then return list end
    local player = S.Player()
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Pending(ref.route.s[ref.si], player, ref.route.id, ref.si)) do
            if entry.a[1] == tag then
                list[#list + 1] = where and { a = entry.a, route = ref.route.id, si = ref.si, ai = entry.i } or entry.a
            end
        end
    end
    return list
end

-------------------------------------------------------------------------------
-- Ziel-Knopf
-------------------------------------------------------------------------------
local button, shownMacro, wantedMacro, wantedNames

-- Namen zum Anvisieren: Ansprechpartner, sonst Gegner des Haupt-Schritts (höchstens 3), in Client-Sprache
local function StepNames(view)
    if not (view and view.route) then return nil end
    local player = S.Player()
    local names, seen = {}, {}
    for _, ref in ipairs(R.Shown(view, false)) do
        for _, entry in ipairs(P.Actions(ref.route.s[ref.si], player)) do
            local a = entry.a
            if (a[1] == "target" or a[1] == "mob" or a[1] == "unitscan") and a.names then
                for _, n in ipairs(a.names) do
                    local name = ns.NPC(n)
                    if not seen[name] and #names < 3 then
                        seen[name] = true
                        names[#names + 1] = name
                    end
                end
            end
        end
    end
    return #names > 0 and names or nil
end

local function ApplyTarget()
    if not button or InCombatLockdown() then return end -- im Kampf gesperrt, wird danach nachgeholt
    if wantedMacro == shownMacro then return end
    shownMacro = wantedMacro
    if shownMacro then
        button:SetAttribute("type", "macro")
        button:SetAttribute("macrotext", shownMacro)
        button.names = wantedNames
        button:Show()
    else
        button:SetAttribute("type", nil)
        button:SetAttribute("macrotext", nil)
        button:Hide()
    end
end

local function BuildTarget()
    if not ns.panel then return end
    button = CreateFrame("Button", "UltimaTargetButton", ns.panel, "SecureActionButtonTemplate")
    button:SetSize(40, 40)
    button:SetPoint("TOPRIGHT", ns.panel, "TOPLEFT", -8, -62) -- unter dem Item-Knopf
    button:RegisterForClicks("AnyUp", "AnyDown")
    ns.Round(button, "round", ns.Theme.radius.control, ns.COLORS.panel, "BACKGROUND")
    ns.Round(button, "ring", ns.Theme.radius.control, ns.COLORS.cardBorder, "BORDER")
    button.icon = ns.Icon(button, 28)
    button.icon:SetPoint("CENTER")
    button.icon:SetTexture("Interface/Icons/Ability_Hunter_SniperShot")
    button:SetScript("OnEnter", function(self)
        if not self.names then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(ns.F("Target: %s", table.concat(self.names, ", ")), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:Hide()
    button:RegisterEvent("PLAYER_REGEN_ENABLED")
    button:SetScript("OnEvent", function() ns.Guard("Target", ApplyTarget) end)
end

ns.On("READY", BuildTarget)
ns.On("VIEW", function(view)
    wantedNames = ns.db.buttons.target and not ns.Paused() and StepNames(view) or nil
    if wantedNames then
        local lines = { "/cleartarget" }
        for _, n in ipairs(wantedNames) do lines[#lines + 1] = "/targetexact " .. n end
        wantedMacro = table.concat(lines, "\n")
    else
        wantedMacro = nil
    end
    ns.Guard("Target", ApplyTarget)
end)

-------------------------------------------------------------------------------
-- Lehrer: verlangte Zauber kaufen
-------------------------------------------------------------------------------
local TRAINER_RETRY, TRAINER_TRIES = 0.5, 6
local trainerOpen = false

-- Zeile der Lehrerliste: Name, Rang, Zustand. Der Client liefert je nach Stand (Name, Rang, Zustand) oder
-- (Name, Zustand, Symbol, Stufe, Rang); das Symbol ist eine Zahl.
local function TrainerRow(i)
    local name, second, third, _, fifth = GetTrainerServiceInfo(i)
    if type(third) == "number" then return name, fifth or "", second end
    return name, second or "", third
end

-- Passt die Lehrerzeile zum verlangten Rang? Gleicher Text oder eine Zahl bis zum verlangten Rang (fehlende
-- niedrigere Ränge zuerst), nie ein höherer. Nennt eine Seite keine Zahl (Berufe), nur die einzige Zeile dieses Namens.
local function RankFits(row, want, only)
    if row == want then return true end
    local have, limit = tonumber(row:match("%d+")), tonumber(want:match("%d+"))
    if have and limit then return have <= limit end
    return only
end

-- Kauft höchstens den verlangten Rang. Rang noch nicht geladen: nichts kaufen, kurz darauf erneut versuchen.
local function OnTrainer(try)
    if ns.RETAIL then return end
    if not (GetNumTrainerServices and GetTrainerServiceInfo and BuyTrainerService) then return end
    if not trainerOpen or not ns.db.autoTrain or IsShiftKeyDown() or ns.Paused() then return end
    local wanted, missing = {}, false
    -- Pflicht-Lernen (train) und Lernen als Bedingung (trainskip, ".train ID,1"): diese ist keine Pflicht und steht
    -- deshalb nicht unter den offenen Handlungen; gekauft wird sie trotzdem, solange der Zauber fehlt
    local list = PendingOf("train")
    local view, player = ns.view, S.Player()
    for _, ref in ipairs(view and view.route and R.Shown(view, false) or {}) do
        for _, entry in ipairs(P.Actions(ref.route.s[ref.si], player)) do
            if entry.a[1] == "trainskip" and not P.Done(entry.a) then list[#list + 1] = entry.a end
        end
    end
    for _, a in ipairs(list) do
        -- fl mit Bit 2: "überspringen, wenn NICHT bekannt", also kein Kaufauftrag
        if a.sp and (a.fl or 0) % 4 < 2 then
            local name, rank = S.SpellName(a.sp), S.SpellRank(a.sp)
            if name and rank then
                wanted[name] = wanted[name] or {}
                table.insert(wanted[name], rank)
            else
                missing = true
            end
        end
    end
    if next(wanted) then
        local rows, count = {}, {}
        for i = 1, GetNumTrainerServices() do
            local name, rank, category = TrainerRow(i)
            if name and category == "available" then
                rows[#rows + 1] = { i = i, name = name, rank = rank }
                count[name] = (count[name] or 0) + 1
            end
        end
        -- von hinten nach vorn: beim Kauf rutschen die Einträge darunter nach
        for k = #rows, 1, -1 do
            local row = rows[k]
            for _, rank in ipairs(wanted[row.name] or {}) do
                if RankFits(row.rank, rank, count[row.name] == 1) then
                    BuyTrainerService(row.i)
                    break
                end
            end
        end
    end
    if missing and (try or 1) < TRAINER_TRIES then
        C_Timer.After(TRAINER_RETRY, function() ns.Guard("Assist Lehrer", OnTrainer, (try or 1) + 1) end)
    end
end

-------------------------------------------------------------------------------
-- Flugmeister: bekannte Flugpunkte merken, Flugziel des Schritts wählen
-------------------------------------------------------------------------------
local function Contains(haystack, needle)
    return haystack and needle and haystack:lower():find(needle:lower(), 1, true) ~= nil
end

-- Knoten-IDs je Platz auf der Flugkarte. Die IDs sind in jeder Client-Sprache gleich und passen zu
-- den Flugdaten; fehlt die Abfrage im Client, bleibt es beim Namen.
local function SlotIds()
    local ids = {}
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and C_Map and C_Map.GetBestMapForUnit) then return ids end
    local map = C_Map.GetBestMapForUnit("player")
    for _, node in ipairs(map and C_TaxiMap.GetAllTaxiNodes(map) or {}) do
        if node.slotIndex and node.nodeID then ids[node.slotIndex] = node.nodeID end
    end
    return ids
end

-- Flugpunkte der eigenen Fraktion, deren englischer Name den gesuchten Text enthält: { [Knoten-ID] = true }
local function NodesNamed(text)
    local set = {}
    for id, node in pairs(ns.Travel.Flights()) do
        if Contains(node.n, text) then set[id] = true end
    end
    return set
end

local function OnTaxi()
    if not (NumTaxiNodes and TaxiNodeName and TaxiNodeGetType) then return end
    local ids = SlotIds()
    local reachable = {}
    local learned = false -- neue Flugpunkte auf der Karte (der Plan davor kannte sie noch nicht)
    for i = 1, NumTaxiNodes() do
        local name, kind = TaxiNodeName(i), TaxiNodeGetType(i)
        if name and (kind == "CURRENT" or kind == "REACHABLE") then
            if not ns.cdb.taxi[name] then learned = true end
            ns.cdb.taxi[name] = true
            if ids[i] then
                if not ns.cdb.taxiIds[ids[i]] then learned = true end
                ns.cdb.taxiIds[ids[i]] = true
                ns.cdb.taxiNames[ids[i]] = name -- Name in Client-Sprache (Ruhestein-Ort, Travel.lua)
            end
            if kind == "REACHABLE" then reachable[#reachable + 1] = { i = i, name = name, id = ids[i] } end
        end
    end
    ns.Travel.knowledge = ns.Travel.knowledge + 1 -- gemerkte Reisepläne sind damit überholt
    -- Flug-Schritt, dessen Ziel du nicht kennst: die Karte zeigt alle bekannten Punkte dieses Kontinents.
    -- Liegt ein Zielknoten hier, liefert die Karte IDs und ist keiner davon erreichbar, geht der Flug nicht:
    -- Schritt gilt als erledigt (Marke), die Route führt zum nächsten Ziel, der Reiseplaner sucht den Weg.
    -- Nur mit vollständigem Beleg: jede bekannte Position der Karte hat eine ID.
    local onMap, complete, names = {}, next(ids) ~= nil, {}
    for i = 1, NumTaxiNodes() do
        local kind = TaxiNodeGetType(i)
        if kind == "CURRENT" or kind == "REACHABLE" then
            if ids[i] then onMap[ids[i]] = true else complete = false end
            names[#names + 1] = TaxiNodeName(i)
        end
    end
    local skipped = false
    if complete then
        local _, _, pci = S.PlayerWorld()
        local flights = ns.Travel.Flights()
        for _, e in ipairs(PendingOf("fly", true)) do
            local here, known = false, false
            for id in pairs(NodesNamed(e.a.to)) do
                if flights[id] and flights[id].ci == pci then here = true end
                if onMap[id] then known = true end
            end
            for _, n in ipairs(names) do if Contains(n, e.a.to) then known = true end end
            if here and not known then
                P.SetMark(e.route, e.si, e.ai)
                print(ns.PREFIX .. ns.F("No flight to %s known: on to the next step.", e.a.to))
                skipped = true
            end
        end
    end
    -- Neue Flugpunkte oder entfallener Flug: sofort neu auswerten, damit der Reiseplaner den bekannten
    -- Flugpunkt wählt, über den du am schnellsten ankommst (Travel.flyTarget), solange die Karte offen ist
    if (learned or skipped) and ns.Update then ns.Update() else ns.RequestUpdate() end
    if not (ns.db.autoFly and not IsShiftKeyDown() and not ns.Paused() and TakeTaxiNode) then return end
    -- Flugziel aus dem Reiseplaner (Flug spart Laufweg), sonst das Ziel eines fly-Schritts der Route
    local planned, plannedId = ns.Travel.flyTarget, ns.Travel.flyTargetId
    if planned then
        for _, node in ipairs(reachable) do
            if (node.id and node.id == plannedId) or node.name == planned then
                print(ns.PREFIX .. ns.F("Fly to %s", node.name))
                TakeTaxiNode(node.i)
                return
            end
        end
    end
    for _, a in ipairs(PendingOf("fly")) do
        local wanted = NodesNamed(a.to)
        for _, node in ipairs(reachable) do
            if (node.id and wanted[node.id]) or Contains(node.name, a.to) then
                print(ns.PREFIX .. ns.F("Fly to %s", node.name))
                TakeTaxiNode(node.i)
                return
            end
        end
    end
end

-- Kennt der Charakter einen Flugpunkt, dessen Name den gesuchten enthält? (für fp-Schritte)
function ns.KnowsTaxi(name)
    for id in pairs(NodesNamed(name)) do
        if ns.cdb.taxiIds[id] then return true end
    end
    for known in pairs(ns.cdb.taxi) do
        if Contains(known, name) then return true end
    end
    return false
end

-- Kennt der Charakter diesen Flugpunkt der Flugdaten? Erst über die ID, dann über den Namen.
function ns.KnowsNode(id, node)
    return ns.cdb.taxiIds[id] == true or ns.cdb.taxi[node.n] == true
end

ns.On("READY", function()
    -- TakeTaxiNode ist die Blizzard-Funktion des Flugmeisters; der Post-Hook liest nur das gewählte Ziel.
    if hooksecurefunc and TakeTaxiNode and TaxiNodeName then
        hooksecurefunc("TakeTaxiNode", function(slot)
            local ids = SlotIds()
            ns.flightTarget = { id = ids[slot], name = TaxiNodeName(slot) }
        end)
    end
    local frame = CreateFrame("Frame")
    local handlers = { TRAINER_SHOW = function() trainerOpen = true; OnTrainer() end,
        TRAINER_CLOSED = function() trainerOpen = false end,
        TAXIMAP_OPENED = OnTaxi }
    for event in pairs(handlers) do
        local ok = pcall(frame.RegisterEvent, frame, event)
        if not ok then
            ns.missingEvents = ns.missingEvents or {}
            ns.missingEvents[#ns.missingEvents + 1] = event
        end
    end
    frame:SetScript("OnEvent", function(_, event)
        local handler = handlers[event]
        if handler then ns.Guard("Assist " .. event, handler) end
    end)
end)
