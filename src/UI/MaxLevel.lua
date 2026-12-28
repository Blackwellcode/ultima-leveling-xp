-- Max-Level: Ein Charakter auf Höchststufe braucht Ultima nicht mehr. Läuft noch eine unfertige Route,
-- fragt Ultima einmal, ob du sie fertig machen willst; sonst (oder bei Nein) schaltet es sich für diesen
-- Charakter ab: Fenster zu, Pause an, kein Willkommensfenster. Öffnest du das Fenster später selbst
-- (Minimap-Knopf, /ultima), läuft Ultima wieder.
-- Gespeichert je Charakter: ns.cdb.maxLevel = nil (nicht gefragt) | "keep" (weitermachen) | "off" (aus),
-- ns.cdb.maxPaused = true, wenn Ultima die Pause selbst gesetzt hat.
local _, ns = ...
local L = ns.L
local C, A1 = ns.COLORS, ns.ACCENT
local TH = ns.Theme
local SZ = TH.size

local Max = {}
ns.MaxLevel = Max

local WIDTH = 420
local dialog

function Max.AtMax()
    local level = UnitLevel("player")
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel()
    return type(level) == "number" and type(cap) == "number" and cap > 0 and level >= cap
end

-- Unfertige Route dieses Charakters (Tabelle) oder nil
function Max.OpenRoute()
    if not (ns.cdb and ns.cdb.route and ns.Runner) then return nil end
    local view = ns.Runner.Evaluate()
    if view.route and not view.finished then return view.route end
    return nil
end

local function HidePanel()
    if not (ns.panel and ns.panel:IsShown()) then return end
    if InCombatLockdown() then
        local wait = CreateFrame("Frame")
        wait:RegisterEvent("PLAYER_REGEN_ENABLED")
        wait:SetScript("OnEvent", function(self)
            self:UnregisterAllEvents()
            if ns.cdb.maxLevel == "off" and ns.panel then ns.panel:Hide() end
        end)
        return
    end
    ns.panel:Hide()
end

function Max.TurnOff()
    ns.cdb.maxLevel = "off"
    ns.cdb.welcomed = true
    if not ns.cdb.paused then
        ns.cdb.paused = true
        ns.cdb.maxPaused = true
    end
    if ns.ApplyPause then ns.ApplyPause() end
    HidePanel()
    if ns.RequestUpdate then ns.RequestUpdate() end
end

function Max.Keep()
    ns.cdb.maxLevel = "keep"
    if ns.cdb.maxPaused then
        ns.cdb.paused = false
        ns.cdb.maxPaused = nil
    end
    if ns.ApplyPause then ns.ApplyPause() end
    if ns.panel and not ns.panel:IsShown() then
        if not InCombatLockdown() then
            ns.panel:Show()
        elseif not ns.panel.toggleAfterCombat and ns.TogglePanel then
            ns.TogglePanel() -- im Kampf: nach dem Kampf zeigen
        end
    end
    if ns.RequestUpdate then ns.RequestUpdate() end
end

local function Build()
    dialog = CreateFrame("Frame", "UltimaMaxLevel", UIParent)
    dialog:SetSize(WIDTH, 170)
    dialog:SetPoint("CENTER", 0, 120)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetClampedToScreen(true)
    dialog:SetMovable(true)
    dialog:EnableMouse(true)
    dialog:RegisterForDrag("LeftButton")
    dialog:SetScript("OnDragStart", dialog.StartMoving)
    dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
    ns.Round(dialog, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -2, 14)
    ns.Round(dialog, "round", TH.radius.panel, C.panel, "BACKGROUND", 0)
    ns.Round(dialog, "ring", TH.radius.panel, C.cardBorder, "BORDER")

    local mark = dialog:CreateTexture(nil, "OVERLAY")
    mark:SetTexture(ns.WHITE)
    mark:SetSize(3, 22)
    mark:SetPoint("TOPLEFT", 16, -20)
    mark:SetVertexColor(A1[1], A1[2], A1[3], A1[4] or 1)

    dialog.title = ns.Label(dialog, SZ.heading, C.text, "OVERLAY", "Bold")
    dialog.title:SetPoint("TOPLEFT", 28, -20)
    dialog.title:SetText(L["Max level reached"])
    ns.Fit(dialog.title, WIDTH - 56, 11)

    dialog.body = ns.Label(dialog, SZ.body, C.text2, "OVERLAY", "Medium")
    dialog.body:SetPoint("TOPLEFT", 28, -52)
    dialog.body:SetWidth(WIDTH - 56)
    dialog.body:SetWordWrap(true)

    dialog.note = ns.Label(dialog, SZ.small, C.text3, "OVERLAY", "Medium")
    dialog.note:SetPoint("TOPLEFT", dialog.body, "BOTTOMLEFT", 0, -8)
    dialog.note:SetWidth(WIDTH - 56)
    dialog.note:SetWordWrap(true)
    dialog.note:SetText(L["Turned off: the minimap button or /ultima brings Ultima back."])

    local keep = ns.TextButton(dialog, L["Finish the route"], "primary", "right", true)
    keep:SetPoint("BOTTOMRIGHT", -20, 14)
    keep:SetScript("OnClick", function()
        dialog:Hide()
        ns.Guard("MaxLevel", Max.Keep)
    end)
    local off = ns.TextButton(dialog, L["Turn off"], "secondary", nil, true)
    off:SetPoint("RIGHT", keep, "LEFT", -10, 0)
    off:SetScript("OnClick", function()
        dialog:Hide()
        ns.Guard("MaxLevel", Max.TurnOff)
    end)
    dialog.fade = ns.FadeIn and ns.FadeIn(dialog, TH.motion.base)
    dialog:Hide()
end

function Max.Ask(route)
    if not dialog then Build() end
    local name = ns.Runner.DisplayName and ns.Runner.DisplayName(route) or route.n
    dialog.body:SetText(ns.F("Your route %s is not finished yet. Keep Ultima running to finish it?", "|cffffffff" .. tostring(name) .. "|r"))
    dialog:SetHeight(math.max(170, 120 + dialog.body:GetStringHeight() + dialog.note:GetStringHeight()))
    dialog:Show()
    dialog:Raise()
    if dialog.fade then dialog.fade() end
end

-- Entscheidung nach dem Laden der Questdaten (kurz nach dem Betreten der Welt) oder beim Levelaufstieg
local waits = 0
function Max.Check()
    if not ns.cdb then return end
    if not Max.AtMax() then
        -- Stufe unter dem Höchstwert (neue Erweiterung hebt die Grenze): wieder normal leveln
        if ns.cdb.maxLevel == "off" then Max.Keep() end
        ns.cdb.maxLevel = nil
        return
    end
    if ns.cdb.maxLevel == "keep" then return end
    if ns.cdb.maxLevel == "off" then return Max.TurnOff() end
    -- Routen- oder Questdaten noch nicht bereit: nicht vorschnell abschalten, später erneut prüfen
    if ns.cdb.route and (not ns.routes or ns.questsReady == false) and waits < 20 then
        waits = waits + 1
        C_Timer.After(3, function() ns.Guard("MaxLevel", Max.Check) end)
        return
    end
    local route = Max.OpenRoute()
    if route then
        HidePanel()
        Max.Ask(route)
    else
        Max.TurnOff()
    end
end

ns.On("READY", function()
    if not ns.cdb then return end
    if Max.AtMax() and ns.cdb.maxLevel ~= "keep" then
        -- sofort: kein Willkommensfenster und kein aufblitzendes Fenster, bis entschieden ist
        ns.cdb.welcomed = true
        HidePanel()
    end
    -- Fenster selbst geöffnet, obwohl Ultima aus ist: wieder einschalten
    if ns.panel then
        ns.panel:HookScript("OnShow", function()
            if ns.cdb.maxLevel == "off" then ns.Guard("MaxLevel", Max.Keep) end
        end)
    end
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_LEVEL_UP")
    events:SetScript("OnEvent", function(_, event)
        if event ~= "PLAYER_LEVEL_UP" then return end
        -- UnitLevel zieht erst nach dem Ereignis nach
        C_Timer.After(1, function() ns.Guard("MaxLevel", Max.Check) end)
    end)
    C_Timer.After(3, function() ns.Guard("MaxLevel", Max.Check) end)
end)
