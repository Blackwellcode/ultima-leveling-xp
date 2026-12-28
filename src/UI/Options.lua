-- Optionsfenster: Schiene, Seitenleiste mit Kategorien, rechts die Einstellungen der Kategorie in Karten.
-- Aufbau nach dem Vorbild von BlackwellUI: Einstellungen sind Daten (Liste von Einträgen), die Seite baut
-- daraus Schalter, Stufenregler ("- Wert +"), Auswahl ("< Wert >") und Knöpfe. Jede Änderung wirkt sofort
-- (ns.ApplySettings), jede Kategorie hat "Zurücksetzen". Alle Texte laufen über ns.L.
-- Öffnen: /ultima options (auch /ultima optionen, /ultima config), Rechtsklick+Umschalt auf das Minimap-Symbol.
local _, ns = ...
local L = ns.L
local C, A1 = ns.COLORS, ns.ACCENT
local TH = ns.Theme

-- Maße wie das Fenster von Gatewarden: Schiene, Seitenleiste, Kopf, Fuß
local W = { width = 760, height = 660, rail = 26, sidebar = 164, header = 72, footer = 56, pad = 20, icon = 38 }
local PAGE_WIDTH = W.width - W.rail - W.sidebar - 2 * W.pad
local PAGE_HEIGHT = W.height - W.header - W.footer
local INSET, GAP, LABEL, HEAD = 14, 10, 26, 56 -- Karteneinzug, Kartenabstand, Gruppentitel, Seitentitel
local CARD_WIDTH = PAGE_WIDTH - 2 * INSET
local ROW, ROW_HINT, ROW_BUTTON, VALUE_WIDTH = 36, 50, 44, 86
local TAB_TOP, TAB_STEP, TAB_HEIGHT = 16, 40, 34
local frame, pages, sideButtons, current = nil, {}, {}, nil

-------------------------------------------------------------------------------
-- Zugriff auf Einstellungen über Pfade ("window.scale")
-------------------------------------------------------------------------------
-- "char.<Pfad>" meint die Einstellungen dieses Charakters (ns.cdb), alles andere das Konto (ns.db)
local function Root(path)
    if path:sub(1, 5) == "char." then return ns.cdb, path:sub(6), ns.DEFAULTS.char end
    return ns.db, path, ns.DEFAULTS.account
end

local function Get(path)
    local t
    t, path = Root(path)
    for key in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        t = t[key]
    end
    return t
end

local function Set(path, value)
    local t, last
    t, path = Root(path)
    for key in path:gmatch("[^%.]+") do
        if last then
            if type(t[last]) ~= "table" then t[last] = {} end
            t = t[last]
        end
        last = key
    end
    t[last] = value
end

local function Default(path)
    local t
    _, path, t = Root(path)
    for key in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        t = t[key]
    end
    return t
end

-------------------------------------------------------------------------------
-- Kategorien und Einstellungen (Reihenfolge = Anzeige)
--   toggle: path                    step: path, min, max, step, fmt ("pct", "x", "n", "s")
--   cycle: path, values = { { Wert, Text-Schlüssel }, ... }       button: fn       header / note: nur Text
-------------------------------------------------------------------------------
local function LanguageValues()
    local list = { { "auto", "Automatic (client language)" } }
    for _, code in ipairs(ns.LANGUAGES) do
        if not ns.CJK[code] or ns.CJK[ns.ClientLocale()] then list[#list + 1] = { code, code, raw = true } end
    end
    return list
end

local CATEGORIES = {
    { key = "general", label = "General", options = {
        { type = "header", label = "Window" },
        { type = "toggle", path = "window.autoScale", label = "Scale automatically",
          hint = "Fits the size to your resolution and UI scale." },
        { type = "step", path = "window.scale", label = "Window scale", min = 0.5, max = 2, step = 0.05, fmt = "x",
          manual = "window.autoScale" },
        { type = "step", path = "window.alpha", label = "Window opacity", min = 0.3, max = 1, step = 0.05, fmt = "pct" },
        { type = "step", path = "window.combatAlpha", label = "Opacity in combat", min = 0.2, max = 1, step = 0.05, fmt = "pct" },
        { type = "toggle", path = "window.locked", label = "Lock position" },
        { type = "toggle", path = "minimap.hide", label = "Minimap button", invert = true },
        { type = "button", label = "Reset positions", fn = function()
            ns.db.window.point, ns.db.arrow.point = nil, nil
            ns.ApplySettings(true)
        end },
        { type = "header", label = "Language" },
        { type = "cycle", path = "lang", label = "Interface language", values = LanguageValues, chosen = "langChosen",
          -- Fenster tragen ihre Texte vom Aufbau: vollständig erst nach /reload, das sagt die Chatzeile
          after = function() print(ns.PREFIX .. ns.F("Language: %s. Takes full effect after /reload.", ns.LANG)) end },
        { type = "note", label = "Route hints and NPC names follow your client language; untranslated parts stay English." },
        { type = "button", label = "Show the welcome window again", fn = function() ns.ShowWelcome() end },
    } },
    { key = "route", label = "Route", options = {
        { type = "header", label = "Route choice" },
        { type = "cycle", path = "routeKind", label = "Route type",
          values = { { "route", "Quest routes" }, { "dungeonroute", "Routes with dungeons" } },
          -- wie im Willkommensfenster und in der Routenliste: die Route sofort neu wählen
          after = function() ns.Runner.AutoSelect(true); ns.RequestUpdate() end },
        { type = "toggle", path = "predecessorFirst", label = "Finish the previous route first",
          hint = "Avoids being sent to enemies far above your level." },
        { type = "toggle", path = "dungeonSteps", label = "Show dungeon steps",
          hint = "Steps that send you into a dungeon." },
        { type = "button", label = "Choose the best route now", fn = function()
            ns.Runner.AutoSelect(true)
            ns.RequestUpdate()
        end },
        { type = "header", label = "Step display" },
        { type = "toggle", path = "hints", label = "Show hints" },
        { type = "step", path = "hintCount", label = "Hints per step", min = 1, max = 3, step = 1, fmt = "n" },
        { type = "toggle", path = "showNext", label = "Show the next step" },
        { type = "toggle", path = "questInfo", label = "Show what to do for each quest",
          hint = "Short goal text from your quest log below the quest's line." },
    } },
    { key = "auto", label = "Automation", options = {
        { type = "note", label = "Hold Shift to pause all automation for one interaction." },
        { type = "toggle", path = "autoQuest", label = "Accept and turn in route quests",
          hint = "Never chooses between several rewards for you." },
        { type = "toggle", path = "autoTrain", label = "Buy the spells a step asks for" },
        { type = "toggle", path = "autoFly", label = "Pick the flight destination" },
        { type = "toggle", path = "fastLoot", label = "Loot instantly",
          hint = "With auto loot on, everything is picked up at once." },
        { type = "toggle", path = "questItems", label = "Mark finished quest items",
          hint = "Note in the bag tooltip and a button at the bank that stores them. Nothing is sold or destroyed." },
        { type = "header", label = "Travel planner" },
        { type = "toggle", path = "travel.flights", label = "Suggest flights and Hearthstone" },
        { type = "step", path = "travel.minSaving", label = "Only if it saves at least", min = 30, max = 300, step = 30, fmt = "s" },
    } },
    { key = "bonus", label = "Warnings", options = {
        { type = "toggle", path = "tiles.shown", label = "Show the bonus tiles",
          hint = "Rested, food buff, sleeping bag and camp." },
        { type = "toggle", path = "announce", label = "Announce lost bonuses on screen" },
        { type = "header", label = "Warnings" },
        { type = "toggle", path = "dangerWarn", label = "Warn about dangerous enemies" },
        { type = "step", path = "dangerGap", label = "Dangerous from this many levels above you", min = 2, max = 6, step = 1, fmt = "n" },
        { type = "toggle", path = "groupWarn", label = "Warn about high-level group members" },
        { type = "header", label = "Nameplates" },
        { type = "toggle", path = "questPlates.enabled", label = "Quest and level markers on nameplates" },
        { type = "toggle", path = "questPlates.border", label = "Level border" },
        { type = "step", path = "questPlates.dangerDiff", label = "Highlight from this many levels above you", min = 2, max = 8, step = 1, fmt = "n" },
        { type = "step", path = "questPlates.eliteDangerDiff", label = "For elites from", min = 1, max = 8, step = 1, fmt = "n" },
    } },
    { key = "nav", label = "Arrow and map", options = {
        { type = "header", label = "Arrow" },
        { type = "toggle", path = "arrow.shown", label = "Show the arrow" },
        { type = "step", path = "arrow.scale", label = "Arrow scale", min = 0.5, max = 2, step = 0.05, fmt = "x" },
        { type = "header", label = "Map" },
        { type = "toggle", path = "pins.world", label = "Markers on the world map" },
        { type = "toggle", path = "pins.minimap", label = "Markers on the minimap" },
        { type = "step", path = "pins.dots", label = "Path points on the minimap", min = 0, max = 12, step = 1, fmt = "n" },
        { type = "header", label = "Buttons" },
        { type = "toggle", path = "buttons.item", label = "Quest item button" },
        { type = "toggle", path = "buttons.target", label = "Target button" },
    } },
    { key = "talents", label = "Talents", options = {
        { type = "toggle", path = "talents.overlay", label = "Show leveling talents in the talent window" },
        { type = "toggle", path = "talents.remind", label = "Remind me of free talent points" },
        { type = "note", label = "Choose the build with the arrows next to the talent window." },
        { type = "header", label = "Professions along the route" },
        { type = "note", label = "Off: Ultima leaves out trainer visits and skill-up steps and takes the route as if you never learned the profession." },
        { type = "toggle", path = "char.professions.firstaid", label = "First Aid" },
        { type = "toggle", path = "char.professions.cooking", label = "Cooking" },
        { type = "toggle", path = "char.professions.fishing", label = "Fishing" },
    } },
}
-- Retail: kein Talent-Overlay und keine Forever-Berufe (Erste Hilfe) in den Routen, die Seite entfällt
if ns.RETAIL then
    for i = #CATEGORIES, 1, -1 do
        if CATEGORIES[i].key == "talents" then table.remove(CATEGORIES, i) end
    end
    -- Lehrer kaufen auf Retail nichts mehr: der Schalter entfällt
    for _, cat in ipairs(CATEGORIES) do
        for i = #cat.options, 1, -1 do
            if cat.options[i].path == "autoTrain" then table.remove(cat.options, i) end
        end
    end
    CATEGORIES[#CATEGORIES + 1] = { key = "speed", label = "Full speed", options = {
        { type = "toggle", path = "skipCinematics", label = "Skip cutscenes" },
        { type = "toggle", path = "sellJunk", label = "Sell junk at merchants" },
        { type = "toggle", path = "autoRepair", label = "Repair at merchants" },
        { type = "note", label = "Hold Shift to watch a cutscene or to keep the merchant untouched." },
    } }
end
ns.OPTION_CATEGORIES = CATEGORIES

local function Format(opt, value)
    if opt.fmt == "pct" then return ("%d %%"):format(math.floor(value * 100 + 0.5)) end
    if opt.fmt == "x" then return ("%.2f"):format(value) end
    if opt.fmt == "s" then return ("%d s"):format(value) end
    return tostring(value)
end

-------------------------------------------------------------------------------
-- Bausteine. Familienstil wie Gatewarden und Stormflag: links die Schiene mit blauer Kante, daneben die
-- Seitenleiste mit der blauen Pille der offenen Seite, rechts Karten mit Zeilen (Schalter, "- Wert +").
-------------------------------------------------------------------------------
local function Tint(region, c)
    if region.SetTextColor then region:SetTextColor(c[1], c[2], c[3], c[4] or 1) else region:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
end

-- Knöpfe aus dem gemeinsamen Baukasten (Kit.lua)
local function GlyphButton(parent, glyph, onClick, size)
    local b = ns.IconButton(parent, glyph, size or 26)
    b:SetScript("OnClick", onClick)
    return b
end

local function TextButton(parent, text, onClick)
    local b = ns.TextButton(parent, text, "secondary")
    b:SetScript("OnClick", onClick)
    return b
end

-- Schalter: an = blaue Spur mit dunklem Knopf, aus = Kachelfarbe mit gedämpftem Knopf
local function Switch(parent, onClick)
    local s = CreateFrame("Button", nil, parent)
    s:SetSize(44, 24)
    s.track = ns.Round(s, "circle", 12, TH.color.control, "BACKGROUND")
    s.knob = s:CreateTexture(nil, "ARTWORK")
    s.knob:SetTexture(ns.TEX .. "ulx-circle")
    s.knob:SetSize(18, 18)
    local on, over = false, false
    local function Refresh()
        local track = on and (over and TH.color.accentHover or A1) or (over and TH.color.controlHover or TH.color.control)
        s.track:SetColor(track[1], track[2], track[3], 1)
        Tint(s.knob, on and TH.color.accentInk or (over and C.text or C.text3))
    end
    s:SetScript("OnEnter", function() over = true; Refresh() end)
    s:SetScript("OnLeave", function() over = false; Refresh() end)
    s:SetScript("OnClick", onClick)
    function s:SetOn(value)
        on = value and true or false
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        Refresh()
    end
    return s
end

local function Hairline(parent, vertical)
    local t = parent:CreateTexture(nil, "BORDER")
    t:SetTexture(ns.WHITE)
    if vertical then t:SetWidth(1) else t:SetHeight(1) end
    Tint(t, C.cardBorder)
    return t
end

local function Changed(opt)
    if opt.chosen then ns.db[opt.chosen] = Get(opt.path) ~= "auto" or nil end
    if opt.manual then Set(opt.manual, false) end -- von Hand gestellt: Automatik aus
    ns.ApplySettings()
    if opt.after then opt.after() end
    if current then current:Refresh() end
end

local function SetRowHeight(row, height)
    row:SetHeight(height)
    row.rowHeight = height
end

-- Eine Zeile in einer Karte. Liefert die Zeile; row.Refresh liest den Wert neu.
local function BuildRow(card, opt, width)
    local row = CreateFrame("Frame", nil, card)
    row:SetWidth(width)
    row.opt = opt
    local label = opt.raw and opt.label or L[opt.label]
    function row:Refresh() end
    if opt.type == "note" then
        row.text = ns.Label(row, TH.size.small, C.text3, "OVERLAY", "Light")
        row.text:SetPoint("TOPLEFT", 0, -10)
        row.text:SetWidth(width)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(true)
        row.text:SetText(label)
        local h = row.text.GetStringHeight and row.text:GetStringHeight() or 0
        SetRowHeight(row, math.max(ROW, math.ceil((tonumber(h) or 0) + 20)))
        return row
    end
    if opt.type == "button" then
        SetRowHeight(row, ROW_BUTTON)
        row.button = TextButton(row, label, function()
            opt.fn()
            if current then current:Refresh() end
        end)
        row.button:SetPoint("LEFT", 0, 0)
        return row
    end
    SetRowHeight(row, opt.hint and ROW_HINT or ROW)
    row.text = ns.Label(row, TH.size.body, C.text, "OVERLAY", "Medium")
    row.text:SetPoint("TOPLEFT", 0, opt.hint and -9 or -10)
    row.text:SetText(label)
    local textWidth = width - (opt.type == "toggle" and 60 or 170)
    ns.Fit(row.text, textWidth, 10)
    if opt.hint then
        row.hint = ns.Label(row, TH.size.small, C.text3, "OVERLAY", "Light")
        row.hint:SetPoint("TOPLEFT", 0, -28)
        row.hint:SetText(L[opt.hint])
        ns.Fit(row.hint, textWidth, 9)
    end
    if opt.type == "toggle" then
        local sw = Switch(row, function()
            local on = Get(opt.path) and true or false
            if opt.invert then on = not on end
            on = not on
            if opt.invert then Set(opt.path, not on) else Set(opt.path, on) end
            Changed(opt)
        end)
        sw:SetPoint("RIGHT", 0, 0)
        row.switch = sw
        function row:Refresh()
            local on = Get(opt.path) and true or false
            if opt.invert then on = not on end
            sw:SetOn(on)
        end
        return row
    end
    -- step: "- Wert +" mit blauer Zahl; cycle: "< Wert >" mit Text
    local step = opt.type == "step"
    local value = step and ns.Label(row, TH.size.value, A1, "OVERLAY", "Bold") or ns.Label(row, TH.size.body, C.text, "OVERLAY", "Medium")
    value:SetJustifyH("CENTER")
    local function Move(dir)
        if step then
            local v = (Get(opt.path) or opt.min) + dir * opt.step
            v = math.floor(v / opt.step + 0.5) * opt.step
            if v < opt.min then v = opt.min elseif v > opt.max then v = opt.max end
            Set(opt.path, v)
        else
            local values = type(opt.values) == "function" and opt.values() or opt.values
            local index = 1
            for i, entry in ipairs(values) do if entry[1] == Get(opt.path) then index = i end end
            index = index + dir
            if index < 1 then index = #values elseif index > #values then index = 1 end
            Set(opt.path, values[index][1])
        end
        Changed(opt)
    end
    local right = GlyphButton(row, step and "plus" or "right", function() Move(1) end)
    right:SetPoint("RIGHT", 0, 0)
    local left = GlyphButton(row, step and "minus" or "left", function() Move(-1) end)
    left:SetPoint("RIGHT", right, "LEFT", -VALUE_WIDTH - 8, 0)
    value:SetPoint("LEFT", left, "RIGHT", 4, 0)
    value:SetPoint("RIGHT", right, "LEFT", -4, 0)
    row.left, row.right, row.value = left, right, value
    function row:Refresh()
        if step then
            value:SetText(Format(opt, Get(opt.path) or opt.min))
        else
            local values = type(opt.values) == "function" and opt.values() or opt.values
            local text = tostring(Get(opt.path))
            for _, entry in ipairs(values) do
                if entry[1] == Get(opt.path) then text = entry.raw and entry[2] or L[entry[2]] end
            end
            value:SetText(text)
        end
        ns.Fit(value, VALUE_WIDTH, 9)
    end
    return row
end

-- Seite: Titel, darunter Karten. Eine Überschrift ("header") beendet die Karte und steht über der nächsten.
local function BuildPage(category)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", W.rail + W.sidebar + W.pad, -W.header)
    page:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
    page.limit = PAGE_HEIGHT - 8 -- kein Scrollen: alle Karten müssen hineinpassen (Test)
    local heading = ns.Label(page, TH.size.page, C.text, "OVERLAY", "Bold")
    heading:SetPoint("TOPLEFT", 0, -18)
    heading:SetText(L[category.label])
    ns.Fit(heading, PAGE_WIDTH, 14)
    page.rows = {}
    local y, card, height = HEAD, nil, 0
    local function Close()
        if not card then return end
        card:SetSize(PAGE_WIDTH, height)
        y = y + height + GAP
        card = nil
    end
    for _, opt in ipairs(category.options) do
        if opt.type == "header" then
            Close()
            local text = ns.Label(page, TH.size.heading, C.text2, "OVERLAY", "Bold")
            text:SetPoint("TOPLEFT", 2, -(y + 2))
            text:SetText(opt.raw and opt.label or L[opt.label])
            ns.Fit(text, PAGE_WIDTH, 11)
            y = y + LABEL
        else
            if not card then
                card = CreateFrame("Frame", nil, page)
                card:SetPoint("TOPLEFT", 0, -y)
                ns.Round(card, "round", TH.radius.panel, C.card, "BACKGROUND")
                height = 0
            end
            local row = BuildRow(card, opt, CARD_WIDTH)
            row:SetPoint("TOPLEFT", INSET, -height)
            if height > 0 then
                local rule = Hairline(card)
                rule:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
                rule:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
            end
            height = height + row.rowHeight
            page.rows[#page.rows + 1] = row
        end
    end
    Close()
    page.used = y - GAP
    function page:Refresh()
        for _, row in ipairs(self.rows) do row:Refresh() end
    end
    page:Hide()
    return page
end

-- Schiene: blaue Kante, ein Strich je Seite auf Höhe ihres Reiters, die Marke zeigt die offene Seite
local function BuildRail()
    local rail = CreateFrame("Frame", nil, frame)
    rail:SetPoint("TOPLEFT")
    rail:SetPoint("BOTTOMLEFT")
    rail:SetWidth(W.rail)
    local rule = Hairline(rail, true)
    rule:SetPoint("TOPRIGHT")
    rule:SetPoint("BOTTOMRIGHT")
    local edge = rail:CreateTexture(nil, "ARTWORK")
    edge:SetTexture(ns.WHITE)
    edge:SetWidth(3)
    edge:SetPoint("TOPLEFT", 0, -TH.radius.panel)
    edge:SetPoint("BOTTOMLEFT", 0, TH.radius.panel)
    Tint(edge, A1)
    rail.ticks = {}
    for i, category in ipairs(CATEGORIES) do
        local tick = rail:CreateTexture(nil, "ARTWORK")
        tick:SetTexture(ns.WHITE)
        tick:SetSize(9, 1)
        tick:SetPoint("CENTER", rail, "TOPLEFT", W.rail / 2 + 1, -(W.header + TAB_TOP + (i - 1) * TAB_STEP + TAB_HEIGHT / 2))
        Tint(tick, TH.color.control)
        rail.ticks[category.key] = tick
    end
    rail.mark = rail:CreateTexture(nil, "OVERLAY")
    rail.mark:SetTexture(ns.WHITE)
    rail.mark:SetSize(17, 3)
    Tint(rail.mark, A1)
    function rail:Mark(key)
        self.mark:ClearAllPoints()
        self.mark:SetPoint("CENTER", self.ticks[key], "CENTER", 0, 0)
    end
    return rail
end

local function Select(key)
    for _, category in ipairs(CATEGORIES) do
        local page, tab = pages[category.key], sideButtons[category.key]
        local on = category.key == key
        page:SetShown(on)
        tab.bg:SetShown(on)
        Tint(tab.text, on and TH.color.accentInk or C.text2)
        if on then
            current = page
            current.category = category
            page:Refresh()
        end
    end
    frame.rail:Mark(key)
    ns.db.optionsPage = key
end

-- Einstellungen einer Kategorie auf die Vorgaben zurücksetzen
local function ResetCategory(category)
    local after = {}
    for _, opt in ipairs(category.options) do
        if opt.path then
            local value = Default(opt.path)
            local changed = false
            if type(value) ~= "table" then
                changed = Get(opt.path) ~= value
                Set(opt.path, value)
            end
            if opt.chosen then ns.db[opt.chosen] = nil end
            -- Folgeaktion nur, wenn sich der Wert wirklich ändert: sonst wählte "Seite zurücksetzen" jedes Mal
            -- die Route neu (Audit 2026-11-23)
            if opt.after and changed then after[#after + 1] = opt.after end
        end
    end
    ns.ApplySettings()
    for _, fn in ipairs(after) do fn() end
end

local function Build()
    frame = CreateFrame("Frame", "UltimaOptions", UIParent)
    frame:SetSize(W.width, W.height)
    frame:SetPoint("CENTER", 0, 20)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns.Round(frame, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -2, 14)
    ns.Round(frame, "round", TH.radius.panel, C.panel, "BACKGROUND", 0)
    ns.Round(frame, "ring", TH.radius.panel, C.cardBorder, "BORDER")
    if UISpecialFrames then table.insert(UISpecialFrames, "UltimaOptions") end -- Escape schließt

    frame.rail = BuildRail()

    -- Kopf: Zeichen, Name in Blau, rechts die Stufe des Charakters und Schließen
    local left = W.rail + W.pad
    local logo = frame:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ns.TEX .. "ulx_logo-64")
    logo:SetSize(W.icon, W.icon)
    logo:SetPoint("TOPLEFT", left - 6, -(W.header - W.icon) / 2)
    local title = ns.Label(frame, TH.size.title, A1, "OVERLAY", "Bold")
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    title:SetText(ns.TITLE)
    local close = GlyphButton(frame, "kill", function() frame:Hide() end, 32)
    close:SetTip(L["Close"])
    close:SetPoint("TOPRIGHT", -W.pad, -(W.header - 32) / 2)
    local figure = ns.Label(frame, TH.size.figure, A1, "OVERLAY", "Bold")
    figure:SetPoint("RIGHT", close, "LEFT", -18, 0)
    local caption = ns.Label(frame, TH.size.small, C.text2, "OVERLAY", "Medium")
    caption:SetPoint("RIGHT", figure, "LEFT", -10, 0)
    caption:SetText(L["Level"])
    function frame:RefreshLevel()
        local level = UnitLevel and UnitLevel("player")
        figure:SetText(type(level) == "number" and level > 0 and tostring(level) or "?")
    end
    ns.Fit(title, W.width - left - W.icon - 200, 16)
    local headRule = Hairline(frame)
    headRule:SetPoint("TOPLEFT", W.rail, -W.header)
    headRule:SetPoint("TOPRIGHT", 0, -W.header)
    local sideRule = Hairline(frame, true)
    sideRule:SetPoint("TOPLEFT", W.rail + W.sidebar, -W.header)
    sideRule:SetPoint("BOTTOMLEFT", W.rail + W.sidebar, 0)

    -- Seitenleiste: die offene Seite als blaue Pille
    for i, category in ipairs(CATEGORIES) do
        local tab = CreateFrame("Button", nil, frame)
        tab:SetSize(W.sidebar - 20, TAB_HEIGHT)
        tab:SetPoint("TOPLEFT", W.rail + 10, -W.header - TAB_TOP - (i - 1) * TAB_STEP)
        tab.bg = ns.Round(tab, "round", TH.radius.control, A1, "BACKGROUND")
        tab.bg:SetShown(false)
        tab.text = ns.Label(tab, TH.size.body, C.text2, "OVERLAY", "Medium")
        tab.text:SetPoint("LEFT", 12, 0)
        tab.text:SetText(L[category.label])
        ns.Fit(tab.text, W.sidebar - 44, 10)
        tab:SetScript("OnEnter", function() if current ~= pages[category.key] then Tint(tab.text, A1) end end)
        tab:SetScript("OnLeave", function() if current ~= pages[category.key] then Tint(tab.text, C.text2) end end)
        tab:SetScript("OnClick", function() Select(category.key) end)
        sideButtons[category.key] = tab
        pages[category.key] = BuildPage(category)
    end
    frame.pages = pages

    -- Fußzeile: Version unter der Seitenleiste, rechts "Seite zurücksetzen"
    local reset = TextButton(frame, L["Reset this page"], function()
        if current and current.category then
            ResetCategory(current.category)
            current:Refresh()
        end
    end)
    reset:SetPoint("BOTTOMRIGHT", -W.pad, 14)
    local version = ns.Label(frame, TH.size.small, C.text3, "OVERLAY", "Light")
    version:SetPoint("BOTTOMLEFT", left, 22)
    local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    version:SetText("v" .. tostring(getMeta and getMeta(ns.NAME, "Version") or "?"))
    ns.Fit(version, W.sidebar - 2 * W.pad, 9)
    frame.fade = ns.FadeIn(frame)
    frame:Hide()
end

function ns.ToggleOptions()
    if not frame then Build() end
    if frame:IsShown() then
        frame:Hide()
        return
    end
    frame:RefreshLevel()
    frame:Show()
    if frame.fade then frame.fade() end
    Select(pages[ns.db.optionsPage] and ns.db.optionsPage or CATEGORIES[1].key)
end
