-- Navi: eigenes Fenster mit einer Kachel je Zone (Bericht 2026-12-04, „Reise zu einer Zone wie ein Navi“).
-- Oben die Kontinente als Reiter, darunter das laufende Ziel mit seinen Etappen und „Navigation beenden“.
-- Kacheln nach Level gruppiert (für dein Level, höher, niedriger, ohne Levelangabe), je Kachel Name, Levelbereich
-- und Flugpunkt deiner Fraktion. Fährst du über eine Kachel, zeigt der Tooltip den Weg dorthin (Flug, Boot,
-- Zeppelin, Ruhestein) aus dem Reiseplaner, ohne die laufende Führung zu ändern (Travel.Preview).
-- Klick startet die Führung: Pfeil und Fenster leiten dich hin, bei Ankunft endet sie von selbst (Zones.lua).
-- Hausstil Blackwellcode: Graphit, Haarlinien, die Glutmarke nur auf dem laufenden Ziel.
local _, ns = ...
local S = ns.State
local C, A1 = ns.COLORS, ns.ACCENT
local TH = ns.Theme
local SZ = TH.size
local L = ns.L

local COLS, TILE_W, TILE_H, GAP, PAD = 4, 150, 78, 10, 16
local WIDTH = PAD * 2 + COLS * TILE_W + (COLS - 1) * GAP
local INNER_W = WIDTH - PAD * 2
local HEAD_H = 72      -- Titel und Untertitel
local TABS_H = 44      -- Reiter der Kontinente
local SECTION_H = 30
local LEG_H = 18       -- eine Etappe in der Ziel-Karte
local MAX_LEGS = 5
local MAX_VIEW_H = 2 * SECTION_H + 4 * TILE_H + 3 * GAP
local WHEEL_STEP = 60
local LEVEL_SLACK = 2  -- Zonen bis zu so viele Level über dir zählen noch als passend

local frame

local function Paint(region, c, a)
    if region.SetTextColor then
        region:SetTextColor(c[1], c[2], c[3], a or c[4] or 1)
    else
        region:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
    end
end

local function Solid(parent, layer, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(ns.WHITE)
    return t
end

local function Label(parent, size, color, weight)
    return ns.Label(parent, size, color, "OVERLAY", weight)
end

local function Glyph(parent, name, size, color)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(ns.TEX .. "ulx-glyph-" .. name)
    t:SetSize(size, size)
    Paint(t, color)
    return t
end

local LEG_GLYPH = { fly = "fly", home = "home", ["goto"] = "goto", boat = "ship", zeppelin = "ship", ship = "ship" }

-- Zeile einer Etappe als Text (Tooltip und Ziel-Karte)
local function LegText(leg)
    return leg.sub and (leg.text .. " (" .. leg.sub .. ")") or leg.text
end

-- Gruppe einer Zone nach deinem Level: "now", "higher", "lower" oder "other" (ohne Levelangabe)
local function Group(z, level)
    if not z.lo then return "other" end
    if z.lo > level + LEVEL_SLACK then return "higher" end
    if z.hi < level then return "lower" end
    return "now"
end
ns.NaviGroup = Group

local function LevelText(z)
    if not z.lo then return L["Level unknown"] end
    if z.lo == z.hi then return ns.F("Level %d", z.lo) end
    return ns.F("Level %d-%d", z.lo, z.hi)
end

-- Weg zu einer Zone als Etappen (Vorschau), nil wenn du zu Fuß hinkommst oder kein Ziel bekannt ist
local function PreviewLegs(m)
    local goal = ns.Zones.Target(m)
    if not goal then return nil end
    return ns.Travel.Preview(goal)
end

local function FillTooltip(tooltip, z)
    tooltip:SetText(z.name, 1, 1, 1, 1, true)
    tooltip:AddLine(LevelText(z), C.text2[1], C.text2[2], C.text2[3], true)
    if z.fp then
        tooltip:AddLine(ns.F("Flight point: %s", z.fp), C.text2[1], C.text2[2], C.text2[3], true)
    else
        tooltip:AddLine(L["No flight point of your faction"], C.text3[1], C.text3[2], C.text3[3], true)
    end
    tooltip:AddLine(" ")
    if z.here then
        tooltip:AddLine(L["You are here."], C.ok[1], C.ok[2], C.ok[3], true)
        return
    end
    tooltip:AddLine(L["Way there:"], C.text[1], C.text[2], C.text[3], true)
    local legs = PreviewLegs(z.m)
    if legs and #legs > 0 then
        for i, leg in ipairs(legs) do
            tooltip:AddLine(i .. ". " .. LegText(leg), C.text2[1], C.text2[2], C.text2[3], true)
        end
    else
        tooltip:AddLine(L["On foot, no flight or ship saves time."], C.text2[1], C.text2[2], C.text2[3], true)
    end
    tooltip:AddLine(" ")
    if z.current then
        tooltip:AddLine(L["Current destination."], A1[1], A1[2], A1[3], true)
    else
        tooltip:AddLine(L["Click to start the navigation."], C.text[1], C.text[2], C.text[3], true)
    end
end

-------------------------------------------------------------------------------
-- Kacheln
-------------------------------------------------------------------------------
local function NewTile(parent)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetSize(TILE_W, TILE_H)
    tile.bg = ns.Round(tile, "round", TH.radius.control, C.card, "BACKGROUND")
    tile.ring = ns.Round(tile, "ring", TH.radius.control, C.cardBorder, "BORDER")
    tile.name = Label(tile, SZ.heading, C.text, "Bold")
    tile.name:SetPoint("TOPLEFT", 10, -10)
    tile.level = Label(tile, SZ.small, C.text2, "Medium")
    tile.level:SetPoint("TOPLEFT", 10, -32)
    tile.flyGlyph = Glyph(tile, "fly", 12, C.text3)
    tile.flyGlyph:SetPoint("TOPLEFT", 10, -52)
    tile.fp = Label(tile, SZ.small, C.text3, "Medium")
    tile.fp:SetPoint("TOPLEFT", 26, -51)
    tile.here = Glyph(tile, "goto", 14, C.ok)
    tile.here:SetPoint("TOPRIGHT", -8, -10)
    -- Glutmarke: das laufende Ziel
    tile.ember = Solid(tile, "OVERLAY", 1)
    tile.ember:SetHeight(3)
    tile.ember:SetPoint("BOTTOMLEFT", 6, 1)
    tile.ember:SetPoint("BOTTOMRIGHT", -6, 1)
    Paint(tile.ember, A1)

    tile.hover = Solid(tile, "BORDER", 1)
    tile.hover:SetPoint("TOPLEFT", 1, -1)
    tile.hover:SetPoint("BOTTOMRIGHT", -1, 1)
    Paint(tile.hover, C.text, 0.06)
    tile.hover:Hide()

    tile:SetScript("OnEnter", function(self)
        self.hover:Show()
        if not self.data then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.Guard("Navi", FillTooltip, GameTooltip, self.data)
        GameTooltip:Show()
    end)
    tile:SetScript("OnLeave", function(self)
        self.hover:Hide()
        if GameTooltip_Hide then GameTooltip_Hide() end
    end)
    tile:SetScript("OnClick", function(self)
        local z = self.data
        if not z or z.here then return end
        if ns.Zones.Start(z.m) then
            print(ns.PREFIX .. ns.F("Travelling to %s", z.name))
        end
        frame:Hide()
        ns.RequestUpdate()
    end)
    return tile
end

local function RenderTile(tile, z)
    tile.data = z
    tile.name:SetText(z.name)
    ns.Fit(tile.name, TILE_W - 20 - (z.here and 18 or 0), 10)
    Paint(tile.name, z.group == "lower" and C.text3 or C.text)
    tile.level:SetText(LevelText(z))
    ns.Fit(tile.level, TILE_W - 20, 9)
    Paint(tile.level, z.group == "higher" and C.warn or (z.group == "now" and C.ok or C.text2))
    tile.fp:SetText(z.fp or L["No flight point"])
    ns.Fit(tile.fp, TILE_W - 36, 9)
    tile.flyGlyph:SetAlpha(z.fp and 1 or 0.35)
    tile.here:SetShown(z.here and true or false)
    tile.ember:SetShown(z.current and true or false)
end

-------------------------------------------------------------------------------
-- Inhalt
-------------------------------------------------------------------------------
local function Section(index, y, text)
    local s = frame.sections[index]
    if not s then
        s = {}
        s.label = Label(frame.content, SZ.small, C.text3, "Medium")
        s.rule = Solid(frame.content, "BORDER")
        s.rule:SetHeight(1)
        Paint(s.rule, C.cardBorder)
        frame.sections[index] = s
    end
    s.label:ClearAllPoints()
    s.label:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, y - 6)
    s.label:SetText(text)
    ns.Fit(s.label, INNER_W, 10)
    s.rule:ClearAllPoints()
    s.rule:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, y - SECTION_H + 6)
    s.rule:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", 0, y - SECTION_H + 6)
    s.label:Show()
    s.rule:Show()
end

local function ByLevel(a, b)
    local la, lb = a.lo or 999, b.lo or 999
    if la ~= lb then return la < lb end
    return a.name < b.name
end

local function UpdateThumb()
    local viewH, contentH = frame.viewH or 0, frame.contentH or 0
    local max = math.max(0, contentH - viewH)
    frame.thumbTrack:SetShown(max > 0)
    frame.thumb:SetShown(max > 0)
    if max <= 0 then return end
    local offset = frame.scroll:GetVerticalScroll() or 0
    local thumbH = math.max(24, viewH * viewH / contentH)
    frame.thumb:SetHeight(thumbH)
    frame.thumb:ClearAllPoints()
    frame.thumb:SetPoint("TOPRIGHT", frame.scroll, "TOPRIGHT", 10, -(viewH - thumbH) * (offset / max))
end

local function ScrollBy(delta)
    local max = math.max(0, (frame.contentH or 0) - (frame.viewH or 0))
    local offset = (frame.scroll:GetVerticalScroll() or 0) - delta * WHEEL_STEP
    frame.scroll:SetVerticalScroll(math.max(0, math.min(max, offset)))
    UpdateThumb()
end

-- Ziel-Karte: laufendes Ziel mit seinen Etappen, Höhe nach Anzahl der Etappen; ohne Ziel 0
local function RenderTrip(y)
    local trip = ns.Zones.Active()
    local card = frame.trip
    if not trip then
        card:Hide()
        return y
    end
    local legs = PreviewLegs(trip) or {}
    card.title:SetText(ns.F("Travelling to %s", ns.Zones.Name(trip)))
    ns.Fit(card.title, INNER_W - card.stop:GetWidth() - 36, 10)
    local shown = math.min(#legs, MAX_LEGS)
    for i = 1, MAX_LEGS do
        local line = card.legs[i]
        local leg = legs[i]
        if i <= shown then
            line.glyph:SetTexture(ns.TEX .. "ulx-glyph-" .. (LEG_GLYPH[leg.icon] or "goto"))
            Paint(line.glyph, leg.done and C.text3 or C.text2)
            line.text:SetText(LegText(leg))
            Paint(line.text, leg.done and C.text3 or C.text2)
            ns.Fit(line.text, INNER_W - 44, 9)
            line.glyph:Show()
            line.text:Show()
        else
            line.glyph:Hide()
            line.text:Hide()
        end
    end
    card.walk:SetShown(shown == 0)
    local h = 44 + math.max(1, shown) * LEG_H + 10
    card:SetHeight(h)
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, y)
    card:Show()
    return y - h - GAP
end

local function Render()
    local player = S.Player()
    local trip = ns.Zones.Active()
    local here = ns.Travel.PlayerMap and ns.Travel.PlayerMap()
    frame.ci = frame.ci or ns.Zones.PlayerContinent() or ns.Zones.CONTINENTS[1]
    for _, tab in ipairs(frame.tabs) do
        local on = tab.ci == frame.ci
        tab.ember:SetShown(on)
        Paint(tab.label, on and C.text or C.text3)
    end

    local y = RenderTrip(-HEAD_H - TABS_H)
    frame.scroll:ClearAllPoints()
    frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, y)

    local groups = { now = {}, higher = {}, lower = {}, other = {} }
    for _, z in ipairs(ns.Zones.List(frame.ci)) do
        z.group = Group(z, player.level)
        z.here = here == z.m
        z.current = trip == z.m
        local list = groups[z.group]
        list[#list + 1] = z
    end
    for _, list in pairs(groups) do table.sort(list, ByLevel) end

    local cy, used, sectionCount = 0, 0, 0
    local function Place(list, title)
        if #list == 0 then return end
        sectionCount = sectionCount + 1
        Section(sectionCount, cy, title)
        cy = cy - SECTION_H
        for i, z in ipairs(list) do
            used = used + 1
            local tile = frame.tiles[used]
            if not tile then
                tile = NewTile(frame.content)
                frame.tiles[used] = tile
            end
            local col = (i - 1) % COLS
            local row = math.floor((i - 1) / COLS)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", frame.content, "TOPLEFT", col * (TILE_W + GAP), cy - row * (TILE_H + GAP))
            RenderTile(tile, z)
            tile:Show()
        end
        local rows = math.ceil(#list / COLS)
        cy = cy - rows * TILE_H - (rows - 1) * GAP - GAP
    end
    Place(groups.now, ns.F("For your level (%d)", player.level))
    Place(groups.higher, L["Higher zones"])
    Place(groups.lower, L["Lower zones"])
    Place(groups.other, L["Cities and other places"])
    for i = used + 1, #frame.tiles do frame.tiles[i]:Hide() end
    for i = sectionCount + 1, #frame.sections do
        frame.sections[i].label:Hide()
        frame.sections[i].rule:Hide()
    end
    frame.empty:SetShown(used == 0)

    local contentH = math.max(-cy, 40)
    frame.contentH = contentH
    local maxView = MAX_VIEW_H
    local screenH = UIParent:GetHeight()
    if screenH then
        local units = screenH * (UIParent:GetEffectiveScale() or 1) / (frame:GetEffectiveScale() or 1)
        maxView = math.max(TILE_H, math.min(maxView, units + y - 2 * PAD))
    end
    frame.viewH = math.min(contentH, maxView)
    frame.content:SetSize(INNER_W, contentH)
    frame.scroll:SetSize(INNER_W, frame.viewH)
    frame:SetSize(WIDTH, -y + frame.viewH + PAD)
    frame.thumbTrack:ClearAllPoints()
    frame.thumbTrack:SetPoint("TOPRIGHT", frame.scroll, "TOPRIGHT", 9, 0)
    frame.thumbTrack:SetHeight(frame.viewH)
    ScrollBy(0)
end

-------------------------------------------------------------------------------
-- Fenster
-------------------------------------------------------------------------------
local function BuildTrip()
    local card = CreateFrame("Frame", nil, frame)
    card:SetWidth(INNER_W)
    ns.Round(card, "round", TH.radius.control, C.card, "BACKGROUND")
    ns.Round(card, "ring", TH.radius.control, C.cardBorder, "BORDER")
    local ember = Solid(card, "OVERLAY")
    ember:SetWidth(3)
    ember:SetPoint("TOPLEFT", 0, -8)
    ember:SetPoint("BOTTOMLEFT", 0, 8)
    Paint(ember, A1)
    card.title = Label(card, SZ.heading, C.text, "Bold")
    card.title:SetPoint("TOPLEFT", 14, -14)
    card.stop = ns.TextButton(card, L["End navigation"], "secondary")
    card.stop:SetPoint("TOPRIGHT", -8, -6)
    card.stop:SetScript("OnClick", function()
        ns.Zones.Stop()
        print(ns.PREFIX .. L["Zone travel stopped."])
        ns.RequestUpdate()
        frame.Render()
    end)
    card.legs = {}
    for i = 1, MAX_LEGS do
        local line = {}
        line.glyph = Glyph(card, "goto", 12, C.text2)
        line.glyph:SetPoint("TOPLEFT", 14, -44 - (i - 1) * LEG_H)
        line.text = Label(card, SZ.small, C.text2, "Medium")
        line.text:SetPoint("TOPLEFT", 32, -43 - (i - 1) * LEG_H)
        card.legs[i] = line
    end
    card.walk = Label(card, SZ.small, C.text2, "Medium")
    card.walk:SetPoint("TOPLEFT", 14, -43)
    card.walk:SetText(L["On foot, no flight or ship saves time."])
    card:Hide()
    return card
end

local function Build()
    frame = CreateFrame("Frame", "UltimaNavi", UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    ns.Round(frame, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -1, 14)
    ns.Round(frame, "round", TH.radius.panel, C.panel, "BACKGROUND")

    frame.title = Label(frame, SZ.figure, C.text, "Bold")
    frame.title:SetPoint("TOPLEFT", PAD, -14)
    frame.title:SetText(L["Navigation"])
    frame.sub = Label(frame, SZ.small, C.text2, "Medium")
    frame.sub:SetPoint("TOPLEFT", PAD, -46)
    frame.sub:SetText(L["Pick a destination. Arrow and window guide you there, with flights, boats and zeppelins."])
    ns.Fit(frame.title, INNER_W, 14)
    ns.Fit(frame.sub, INNER_W, 10)

    -- Reiter je Kontinent: Name, darunter die Glutmarke beim gewählten
    frame.tabs = {}
    local x = PAD
    for _, ci in ipairs(ns.Zones.CONTINENTS) do
        local tab = CreateFrame("Button", nil, frame)
        tab.ci = ci
        tab.label = Label(tab, SZ.heading, C.text3, "Bold")
        tab.label:SetPoint("LEFT", 0, 2)
        tab.label:SetText(ns.Zones.ContinentName(ci))
        local w = ns.TextWidth(tab.label) + 4
        tab:SetSize(w, 30)
        tab:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -HEAD_H)
        tab.ember = Solid(tab, "OVERLAY")
        tab.ember:SetHeight(3)
        tab.ember:SetPoint("BOTTOMLEFT", 0, 0)
        tab.ember:SetPoint("BOTTOMRIGHT", 0, 0)
        Paint(tab.ember, A1)
        tab:SetScript("OnClick", function(self)
            frame.ci = self.ci
            frame.scroll:SetVerticalScroll(0)
            frame.Render()
        end)
        frame.tabs[#frame.tabs + 1] = tab
        x = x + w + 24
    end
    local rule = Solid(frame, "BORDER")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", PAD, -HEAD_H - 30)
    rule:SetPoint("TOPRIGHT", -PAD, -HEAD_H - 30)
    Paint(rule, C.cardBorder)

    frame.trip = BuildTrip()

    frame.scroll = CreateFrame("ScrollFrame", nil, frame)
    frame.content = CreateFrame("Frame", nil, frame.scroll)
    frame.scroll:SetScrollChild(frame.content)
    frame.scroll:EnableMouseWheel(true)
    frame.scroll:SetScript("OnMouseWheel", function(_, delta) ScrollBy(delta) end)
    frame.thumbTrack = Solid(frame, "BORDER")
    frame.thumbTrack:SetWidth(1)
    Paint(frame.thumbTrack, C.cardBorder)
    frame.thumb = Solid(frame, "ARTWORK")
    frame.thumb:SetWidth(3)
    Paint(frame.thumb, C.text3)

    frame.empty = Label(frame.content, SZ.body, C.text2, "Medium")
    frame.empty:SetPoint("TOPLEFT", 0, -8)
    frame.empty:SetText(L["No destinations known on this continent yet."])
    ns.Fit(frame.empty, INNER_W, 10)
    frame.empty:Hide()

    frame.tiles, frame.sections = {}, {}
    ns.CloseOnClickOutside(frame, function()
        return { ns.panel and ns.panel.buttonByKey and ns.panel.buttonByKey.navi }
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "UltimaNavi") end -- Escape schließt
    frame.Render = function()
        ns.Guard("Navi", Render)
        if ns.NaviRendered then ns.NaviRendered() end -- jeder Aufbau zählt für die Drosselung im VIEW-Handler
    end
end

-- Neben das Ultima-Fenster auf die Seite mit mehr Platz, nach oben verschoben, falls es unten nicht passt;
-- ohne sichtbares Fenster in die Bildschirmmitte (wie die Dungeon-Auswahl)
local MARGIN = 8
local function Place()
    frame:ClearAllPoints()
    local panel = ns.panel
    local x = panel and panel:IsShown() and panel.GetCenter and panel:GetCenter()
    local top = panel and panel.GetTop and panel:GetTop()
    if not (x and top) then
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        return
    end
    local pScale, fScale = panel:GetEffectiveScale() or 1, frame:GetEffectiveScale() or 1
    local screenW = (UIParent:GetWidth() or 0) * (UIParent:GetEffectiveScale() or 1)
    local screenH = (UIParent:GetHeight() or 0) * (UIParent:GetEffectiveScale() or 1)
    local topPx = top * pScale
    local heightPx = (frame:GetHeight() or 0) * fScale
    local shift = 0
    if topPx - heightPx < MARGIN then shift = MARGIN - (topPx - heightPx) end
    if topPx + shift > screenH - MARGIN then shift = math.max(0, screenH - MARGIN - topPx) end
    local y = shift / fScale
    if x * pScale > screenW / 2 then
        frame:SetPoint("TOPRIGHT", panel, "TOPLEFT", -12, y)
    else
        frame:SetPoint("TOPLEFT", panel, "TOPRIGHT", 12, y)
    end
end

function ns.ToggleNavi()
    if not frame then Build() end
    if frame:IsShown() then frame:Hide() return end
    if ns.HideRoutePicker then ns.HideRoutePicker() end
    if ns.HideDungeonPicker then ns.HideDungeonPicker() end
    frame:SetScale(ns.db and ns.db.window and ns.db.window.scale or 1)
    frame.ci = nil -- beim Öffnen der Kontinent, auf dem du bist
    frame.Render()
    Place()
    frame:Show()
end

function ns.HideNavi()
    if frame then frame:Hide() end
end

ns.NaviFrame = function() return frame end

-- Offenes Fenster folgt dem Spielstand (Ziel erreicht, Zone gewechselt, Level aufgestiegen); höchstens alle 2 s,
-- der Reiseplan für die Ziel-Karte ist eine Suche über das Flugnetz
local lastRender = 0
ns.On("VIEW", function()
    if not (frame and frame:IsShown()) then return end
    local now = S.Now()
    if now and now - lastRender < 2 then return end
    frame.Render()
end)
ns.NaviRendered = function() lastRender = S.Now() or 0 end
