-- Navigationspfeil im Hausstil: runde Graphitscheibe mit der Pfeilspitze im Akzent, darunter die Entfernung
-- als Zahl und die Laufzeit klein. Bei Kontinentwechsel führt er zum Hafen (ns.Travel), auf der Überfahrt
-- zeigt er das Schiff. Verschiebbar mit der Maus.
-- Steht "Ruhestein benutzen" an (Schritt am Ziel oder Reiseplan), zeigt die Scheibe den Ruhestein als Knopf: ein
-- Klick benutzt ihn. Der Knopf ist geschützt (SecureActionButton); damit gilt auch der Pfeil im Kampf als geschützt:
-- Zeigen, Verstecken, Größe und Verschieben warten bis nach dem Kampf.
local _, ns = ...
local S = ns.State
local HBD = LibStub and LibStub("HereBeDragons-2.0", true)

local arrow
local HEARTHSTONE = 6948
-- je Auswertung (VIEW): offene Ruhestein-Handlung, Ruhestein in den Taschen, Text der Aufforderung
local hearthStep, hearthOwned, hearthText = false, false, nil
local pendingApply, pendingReset = false, false

local Clock, Meters = ns.Clock, ns.Meters

local function SetLabel(self, text, sub)
    -- läuft bis zu 33-mal je Sekunde: nur bei geändertem Text neu setzen und messen
    if self.labelText == text and self.labelSub == sub then return end
    self.labelText, self.labelSub = text, sub
    self.dist:SetText(text or "")
    self.time:SetText(sub or "")
    self.pill:SetWidth(math.max(self.dist:GetStringWidth(), self.time:GetStringWidth()) + 16)
    self.pill:SetHeight((sub and sub ~= "") and 48 or 34)
    self.pill:SetShown(text ~= nil and text ~= "")
end

-- Scheibe nur zeigen, wenn sie etwas zeigt: ohne Ziel keine leere Scheibe mitten im Bild
local function SetDial(self, shown)
    if self.dialShown == shown then return end
    self.dialShown = shown
    self.dial:SetShown(shown)
    self.ring:SetShown(shown)
end

-- Ruhestein-Knopf gewünscht: Reiseplan wartet auf den Ruhestein, oder der Schritt sagt "Ruhestein benutzen" und
-- es gibt keinen Wegpunkt mehr davor
local function WantHearth(target)
    if not hearthOwned then return false end
    if ns.Nav.onRide then return ns.Nav.rideIcon == "home" and not ns.Nav.flyTo end
    return hearthStep and target == nil
end

-- Sichtbarkeit ändert sich nur außerhalb des Kampfes. Im Kampf blendet der Sichtbarkeitstreiber des Spiels die Hülle
-- samt Knopf aus (kein Klick ins Leere, der Ruhestein wirkt im Kampf ohnehin nicht); die Scheibe zeigt dann wieder
-- Pfeil, Schiff oder Häkchen. Rückgabe: Knopf ist sichtbar und gilt
local function ApplyHearth(self, want)
    local b = self.hearth
    local combat = InCombatLockdown()
    if b:IsShown() ~= want and not combat then b:SetShown(want) end
    b.active = want and b:IsShown() and not combat
    return b.active
end

-- Ziehen beenden (nur ein begonnenes, nur außerhalb des Kampfes: der Pfeil ist geschützt)
local function StopDrag(self)
    if not self.moving then return end
    self.moving = nil
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    ns.db.arrow.point = { point, relPoint, x, y }
end

local function UpdateHearthCooldown(b)
    local start, duration = S.Cooldown("item", HEARTHSTONE, true)
    if start and duration and duration > 0 then
        b.cd:SetCooldown(start, duration)
    elseif b.cd.Clear then
        b.cd:Clear()
    end
end

local function Update(self, elapsed)
    self.t = (self.t or 0) + elapsed
    if self.t < 0.03 then return end
    self.t = 0
    SetDial(self, true)
    -- Ziel kommt aus der Navigation: Zwischenpunkte des Wegnetzes, Hafen oder Routen-Wegpunkt
    local target = ns.Nav.Target()
    if ApplyHearth(self, WantHearth(target)) then
        self.tex:Hide()
        self.check:Hide()
        self.ship:Hide()
        SetLabel(self, hearthText or ns.L["Use your Hearthstone"])
        return
    end
    if ns.Nav.onRide then
        self.tex:Hide()
        self.check:Hide()
        local icon = ns.Nav.rideIcon
        local glyph = (icon == "fly" or icon == "home") and icon or "ship"
        if self.rideGlyph ~= glyph then
            self.rideGlyph = glyph
            self.ship:SetTexture(ns.TEX .. "ulx-glyph-" .. glyph)
        end
        self.ship:Show()
        -- schon in der Luft: das Flugziel nennen ("Flug nach Westfall"), sonst die Aufforderung
        local text
        if ns.Nav.flyTo then
            text = ns.F("Fly to %s", ns.Nav.flyTo)
        elseif icon == "fly" then
            text = ns.L["Take the flight"]
        else
            text = icon == "home" and ns.L["Use your Hearthstone"] or ns.L["Crossing"]
        end
        SetLabel(self, text)
        return
    end
    self.ship:Hide()
    if not target and ns.view and ns.Nav.atGoal then
        -- Alle Wegpunkte erreicht, jetzt die Handlungen vor Ort (Quest abgeben, annehmen, ...)
        self.tex:Hide()
        -- Ziel über oder unter dir: Doppelpfeil nach oben oder unten statt Häkchen, mit Ansage
        local view = ns.view
        local step = view.catchup and view.catchup.route.s[view.catchup.si] or view.route.s[view.main]
        local floor = step and step.fl
        local glyph = floor and "xp" or "check"
        if self.goalGlyph ~= glyph then
            self.goalGlyph = glyph
            self.check:SetTexture(ns.TEX .. "ulx-glyph-" .. glyph)
        end
        self.check:SetRotation(floor == "down" and math.pi or 0)
        local c = floor and ns.COLORS.warn or ns.COLORS.ok
        self.check:SetVertexColor(c[1], c[2], c[3])
        self.check:Show()
        SetLabel(self, floor == "up" and ns.L["Upstairs"] or floor == "down" and ns.L["Downstairs"] or ns.L["At your destination"])
        return
    end
    self.check:Hide()
    if not target or not HBD then
        self.tex:Hide()
        SetLabel(self, nil)
        SetDial(self, false)
        return
    end
    local tx, ty, tci = S.WorldPoint(target)
    local px, py, pci = S.PlayerWorld() -- prüft x, y und Kontinent auf Schutz (nil = geschützt)
    local facing = GetPlayerFacing()
    if ns.IsSecret(facing) then facing = nil end -- geschuetzt: Pfeil kurz ausblenden
    if not (tx and px and facing) or pci ~= tci then
        self.tex:Hide()
        SetLabel(self, nil)
        SetDial(self, false)
        return
    end
    local angle, dist = HBD:GetWorldVector(pci, px, py, tx, ty)
    if not angle then return end
    self.tex:Show()
    self.tex:SetRotation(angle - facing)
    local radius = target.r and target.r > 0 and target.r or 10
    local near = dist <= radius
    local c = near and ns.COLORS.ok or ns.ACCENT
    self.tex:SetVertexColor(c[1], c[2], c[3])
    -- Entfernung und Zeit bis zum Ziel über alle Zwischenpunkte; Richtung und Farbe gelten dem nächsten Punkt
    local total = ns.Nav.Remaining(px, py, pci, dist) or dist
    SetLabel(self, Meters(total), Clock(total / ns.RunSpeed()))
end

local function BuildHearth()
    -- Hülle mit Sichtbarkeitstreiber: im Kampf versteckt das Spiel sie selbst (geschützt erlaubt)
    local holder = CreateFrame("Frame", nil, arrow)
    holder:SetAllPoints(arrow)
    if RegisterStateDriver then RegisterStateDriver(holder, "visibility", "[combat] hide; show") end
    arrow.hearthHolder = holder
    local b = CreateFrame("Button", "UltimaHearthButton", holder, "SecureActionButtonTemplate")
    b:SetSize(44, 44)
    b:SetPoint("CENTER")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    b:SetAttribute("item", "item:" .. HEARTHSTONE)
    b.icon = ns.Icon(b, 40)
    b.icon:SetPoint("CENTER")
    b.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(HEARTHSTONE))
        or "Interface/Icons/INV_Misc_Rune_01")
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b:SetScript("OnEnter", function(self)
        if not self.active then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(HEARTHSTONE)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:Hide()
    b:RegisterEvent("BAG_UPDATE_COOLDOWN")
    -- nach dem Kampf nachholen, was im Kampf am geschützten Pfeil nicht geändert werden durfte
    b:RegisterEvent("PLAYER_REGEN_ENABLED")
    -- Kampfbeginn mitten im Ziehen: jetzt noch beenden, einen Moment später ist der Pfeil gesperrt (wie das Fenster)
    b:RegisterEvent("PLAYER_REGEN_DISABLED")
    b:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" then
            ns.Guard("Arrow", StopDrag, arrow)
        elseif event == "PLAYER_REGEN_ENABLED" then
            if pendingApply then ns.Guard("Arrow", ns.ApplyArrow, pendingReset) end
        else
            ns.Guard("Arrow", UpdateHearthCooldown, self)
        end
    end)
    arrow.hearth = b
end

local function Build()
    arrow = CreateFrame("Frame", "UltimaArrow", UIParent)
    arrow:SetSize(74, 74)
    local p = ns.db.arrow.point
    if p then arrow:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else arrow:SetPoint("TOP", UIParent, "TOP", 0, -140) end
    arrow:SetMovable(true)
    arrow:EnableMouse(true)
    arrow:RegisterForDrag("LeftButton")
    arrow:SetClampedToScreen(true)
    -- im Kampf nicht verschieben: der Ruhestein-Knopf macht den Pfeil zum geschützten Rahmen
    arrow:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        self.moving = true
        self:StartMoving()
    end)
    arrow:SetScript("OnDragStop", function(self)
        if not InCombatLockdown() then StopDrag(self) end
    end)
    -- Scheibe 74 px in der Fläche des Hauses, Rand in der Linienfarbe
    arrow.dial = ns.Round(arrow, "circle", 37, ns.COLORS.panel, "BACKGROUND")
    arrow.ring = ns.Round(arrow, "ring", 37, ns.COLORS.cardBorder, "BORDER")
    arrow.tex = arrow:CreateTexture(nil, "ARTWORK")
    arrow.tex:SetTexture(ns.TEX .. "ulx_navigation_arrow-1")
    arrow.tex:SetSize(44, 44)
    arrow.tex:SetPoint("CENTER")
    arrow.ship = arrow:CreateTexture(nil, "ARTWORK")
    arrow.ship:SetTexture(ns.TEX .. "ulx-glyph-ship")
    arrow.ship:SetSize(34, 34)
    arrow.ship:SetPoint("CENTER")
    arrow.ship:SetVertexColor(ns.COLORS.text[1], ns.COLORS.text[2], ns.COLORS.text[3])
    arrow.ship:Hide()
    arrow.check = arrow:CreateTexture(nil, "ARTWORK")
    arrow.check:SetTexture(ns.TEX .. "ulx-glyph-check")
    arrow.check:SetSize(30, 30)
    arrow.check:SetPoint("CENTER")
    arrow.check:SetVertexColor(ns.COLORS.ok[1], ns.COLORS.ok[2], ns.COLORS.ok[3])
    arrow.check:Hide()
    arrow.pill = CreateFrame("Frame", nil, arrow)
    arrow.pill:SetHeight(48)
    arrow.pill:SetPoint("TOP", arrow, "BOTTOM", 0, -6)
    ns.Round(arrow.pill, "round", ns.Theme.radius.control, ns.COLORS.panel, "BACKGROUND")
    arrow.dist = ns.Label(arrow.pill, ns.Theme.size.figure, ns.COLORS.text, "OVERLAY", "Bold")
    arrow.dist:SetPoint("TOP", 0, -4)
    arrow.dist:SetJustifyH("CENTER")
    arrow.time = ns.Label(arrow.pill, ns.Theme.size.small, ns.COLORS.text3, "OVERLAY", "Medium")
    arrow.time:SetPoint("TOP", arrow.dist, "BOTTOM", 0, -1)
    arrow.time:SetJustifyH("CENTER")
    arrow.labelText = false -- erster SetLabel-Aufruf setzt immer (auch "kein Text": Pille ausblenden)
    BuildHearth()
    arrow:SetScript("OnUpdate", function(self, elapsed) ns.Guard("Arrow", Update, self, elapsed) end)
    arrow:SetShown(ns.db.arrow.shown and not ns.Paused())
end

ns.On("READY", Build)
ns.On("VIEW", function(view)
    hearthStep = ns.Runner.OpenHearth(view)
    hearthOwned = S.ItemCount(HEARTHSTONE) > 0
    local bound = S.BindLocation()
    hearthText = bound and ns.F("Use your Hearthstone (to %s)", bound) or nil
    if arrow and arrow.hearth then UpdateHearthCooldown(arrow.hearth) end
    -- einmal je Auswertung neu messen: nach Schriftwechsel stimmt die Pillenbreite sonst nicht
    if arrow then arrow.labelText = false end
end)

-- Größe (eigene Stufe mal automatischer Maßstab), Sichtbarkeit und bei Bedarf die Ausgangslage
function ns.ApplyArrow(resetPosition)
    if not arrow then return end
    local db = ns.db
    -- Knopf im Panel mitziehen: der Pfeil lässt sich auch per Befehl, Minimap und Optionen schalten
    local button = ns.panel and ns.panel.buttonByKey and ns.panel.buttonByKey.arrow
    if button and button.SetActive then button:SetActive(db.arrow.shown) end
    -- geschützt (Ruhestein-Knopf): im Kampf merken, nach dem Kampf anwenden
    if InCombatLockdown() then
        pendingApply = true
        pendingReset = pendingReset or (resetPosition and true or false)
        -- Pause im Kampf: Show/Hide wartet, durchsichtig geht sofort
        if ns.Paused() then arrow:SetAlpha(0) end
        return
    end
    resetPosition = resetPosition or pendingReset
    pendingApply, pendingReset = false, false
    arrow:SetScale(db.arrow.scale * (db.window.autoScale and db.window.scale or 1))
    arrow:SetAlpha(1)
    arrow:SetShown(db.arrow.shown and not ns.Paused())
    if resetPosition then
        arrow:ClearAllPoints()
        arrow:SetPoint("TOP", UIParent, "TOP", 0, -140)
    end
end

function ns.ToggleArrow()
    ns.db.arrow.shown = not ns.db.arrow.shown
    ns.ApplyArrow()
end
