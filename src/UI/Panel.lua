-- Panel im Hausstil Blackwellcode ("Rail", Theme.lua): Graphit, Haarlinien statt Karten, ein Glutakzent für "jetzt".
--   Schiene   22-px-Spalte links: ein Strich je Routenschritt, die Glutmarke steht auf dem aktuellen
--   Kopf      Routenname in Anzeigegröße, Schritt, rechts das Level als Zahl
--   XP        4-px-Balken, darunter Anteil und Rest
--   Status    vier Spalten (Boni): Bezeichnung klein, Wert als Wort; geschützte Knöpfe
--   Reise     Etappen bei Kontinentwechsel
--   Jetzt     der Schrittsatz groß, weitere Handlungen als Zeilen mit Verb-Spalte
--   Danach    Vorschau
local _, ns = ...
local R, P, T, S = ns.Runner, ns.Progress, ns.Text, ns.State
local C, A1 = ns.COLORS, ns.ACCENT
local TH = ns.Theme
local SZ = TH.size

local WIDTH = 384
local RAIL = 22                      -- Schienen-Spalte
local LEFT, RIGHT = RAIL + 14, 16    -- Innenabstand nach der Schiene und rechts
local CW = WIDTH - LEFT - RIGHT      -- Inhaltsbreite
local LEVEL_W = 70                   -- rechter Kopfblock: "Stufe 16"
local HEAD_W = CW - LEVEL_W
local VERB_W = 82                    -- Verb-Spalte der Zeilen: Symbol, dann das Verb
local STEP_ICON = 20                 -- Symbol vor dem Schrittsatz
local FIG_W = 64                     -- rechte Zahlen-Spalte (Entfernung, Zeit)
local FIXED_H = 160 -- feste Höhe des Fensters (Kopf bis Statusleiste); die sichtbare Hülle wächst getrennt
local MAX_ROWS = 8
local ITEM_ICON = 16 -- Quest-Item-Symbol in der Zeile
local HEARTHSTONE = 6948
local HEARTH_HIT = 22 -- Klickfläche des Ruhestein-Knopfs über dem Symbol
-- Symbol, über das der geschützte Ruhestein-Knopf gelegt wird (je Zeichnen neu ermittelt, erste Fundstelle gilt)
local hearthRegion
local STEP_TEXT_MAX = 80 -- Zeichen: längere Wegtexte bleiben Hinweis unter "Gehe zu <Zone>"
-- Werkzeugleiste: Schale unten, Kacheln in Gruppen (Hausstil 1.2.0)
local TRAY_H, TRAY_INSET, TRAY_PAD = 42, 6, 6
local BUTTON, BUTTON_GAP, GROUP_GAP = 30, 4, 12
local MAX_TICKS = 160

local panel, picker
local rows, legs, rules, ticks = {}, {}, {}, {}
local lastMain
local xpShown, routeShown = 0, 0

-- Farbe aus einem Token: Texte über SetTextColor, Texturen über SetVertexColor
local function Paint(region, c, a)
    if region.SetTextColor then
        region:SetTextColor(c[1], c[2], c[3], a or c[4] or 1)
    else
        region:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
    end
end

-- Haarlinie: eine Textur ohne Einrasten ins Pixelraster, damit 1 px bei jeder Skalierung 1 px bleibt
local function Hairline(parent, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:SetTexture(ns.WHITE)
    if t.SetSnapToPixelGrid then
        t:SetSnapToPixelGrid(false)
        t:SetTexelSnappingBias(0)
    end
    Paint(t, C.cardBorder)
    return t
end

local function Label(parent, size, color, weight)
    return ns.Label(parent, size, color, "OVERLAY", weight)
end

-------------------------------------------------------------------------------
-- Glyphen für Zeilen ohne Verb (Ziele wie "Murlocs getötet 3/8"), einfarbig gedämpft
-------------------------------------------------------------------------------
local GLYPH = {
    accept = "accept", turnin = "turnin", abandon = "kill", complete = "kill", mob = "kill", unitscan = "kill",
    collect = "collect", vendor = "collect", target = "talk", ["goto"] = "goto", zone = "ship", subzone = "goto",
    fly = "fly", fp = "fly", hs = "home", home = "home", train = "train", trainer = "train", xp = "xp",
    use = "use", equip = "use", boat = "ship", zeppelin = "ship", tram = "ship", xpskip = "xp", group = "help", trainskip = "train",
    aura = "goto", auraskip = "goto", bankdeposit = "collect", bankwithdraw = "collect",
}

-- Verb und Objekt aus dem übersetzten Text trennen: "Annehmen: X" -> "Annehmen", "X".
-- Gilt für Vorlagen mit dem Verb vorn ("Go to %s") und hinten (koreanisch "%s 수락").
local VERB_KEYS = { "Accept: %s", "Turn in: %s", "Collect: %s", "Train: %s", "Abandon: %s", "Use: %s",
    "Enemies: %s", "Talk to: %s", "Get the flight path: %s", "Go to %s", "Fly to %s", "Travel to %s" }
-- Leerzeichen und Doppelpunkte am Ende entfernen, ohne UTF-8-Mehrbyte-Zeichen zu zerlegen:
-- [%s:：]+ als Muster trifft einzelne Bytes und schneidet Mehrbyte-Zeichen entzwei. Deshalb am
-- Ende wiederholend Leerzeichen, ASCII-Doppelpunkt und die volle Byte-Folge des breiten
-- Doppelpunkts tilgen, bis sich nichts mehr ändert.
local function Trim(s)
    s = s:gsub("^%s+", "")
    repeat
        local vor = s
        s = s:gsub("%s+$", ""):gsub(":$", "")
        if s:sub(-3) == "：" then s = s:sub(1, -4) end
    until s == vor
    return s
end
-- Bank-Zeilen ("Bank: einlagern X"): "Bank" in die Verb-Spalte, der Rest ist der Text. Sonst stünde die lange
-- Item-Liste ohne Verb eingerückt da (Bericht 2026-12-06).
local BANK_KEYS = { "Bank: deposit %s", "Bank: withdraw %s" }
local function SplitBank(text)
    for _, key in ipairs(BANK_KEYS) do
        local prefix = ns.L[key]:match("^(.-)%%s") or ""
        -- Doppelpunkt ASCII oder chinesisch breit ("银行：存放 %s")
        local verb, rest = prefix:match("^(.-):%s*(.*)$")
        if not verb then verb, rest = prefix:match("^(.-)：%s*(.*)$") end
        if verb and verb ~= "" and text:sub(1, #prefix) == prefix then
            local object = Trim(rest)
            return Trim(verb), (object ~= "" and (object .. " ") or "") .. text:sub(#prefix + 1)
        end
    end
    return nil
end

local function SplitVerb(text)
    if not text then return nil, text end
    local bank, rest = SplitBank(text)
    if bank then return bank, rest end
    for _, key in ipairs(VERB_KEYS) do
        local prefix, suffix = ns.L[key]:match("^(.-)%%s(.*)$")
        if prefix and prefix ~= "" and text:sub(1, #prefix) == prefix then
            return Trim(prefix), text:sub(#prefix + 1)
        elseif prefix == "" and suffix and suffix ~= "" and #text > #suffix and text:sub(-#suffix) == suffix then
            return Trim(suffix), text:sub(1, #text - #suffix)
        end
    end
    return nil, text
end
ns.PanelSplitVerb = SplitVerb -- für die Tests
ns.Trim = Trim -- für die Tests

local Clock, Meters = ns.Clock, ns.Meters

local function Speed() return ns.RunSpeed() end -- im Kampf geschuetzt, siehe Kit

-- Farbcodes aus den Tokens: Ziel (Person, Ort) im Akzent, Gegner in "bad", Stockwerk in "warn"
local HEX_ACCENT, HEX_BAD, HEX_WARN = ns.Hex(A1), ns.Hex(C.bad), ns.Hex(C.warn)
local HEX_INK = ns.Hex(C.text)
local function Colored(hex, text) return "|cff" .. hex .. text .. "|r" end

-- Vergleichstext ohne Farb- und Symbolcodes, Satzzeichen und Groß/klein: "Fly to Loch Modan" unter
-- "Fly to | Loch Modan" ist dieselbe Aussage und braucht keine eigene Zeile
local function Plain(s)
    if not s then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("[%p%s]+", " ")
    return s:lower():gsub("^ ", ""):gsub(" $", "")
end

-- Hinweis unter dem Schritt: höchstens TIP_LINES Zeilen, der ganze Text im Tooltip
local TIP_LINES = 2

-- Weich gleitender Wert (für Balken und die Glutmarke)
local function Approach(current, target, dt)
    local k = math.min(1, dt * 10)
    return current + (target - current) * k
end

-------------------------------------------------------------------------------
-- Schiene: ein Strich je Schritt (bei langen Routen je Block), erledigte gedämpft hell, die Glutmarke
-- auf dem aktuellen Schritt. Über die Höhe der Hülle verteilt.
-------------------------------------------------------------------------------
local RAIL_TOP, RAIL_BOTTOM = 14, 14

local function MarkY(fraction)
    local h = (panel.bodyH or FIXED_H) - RAIL_TOP - RAIL_BOTTOM
    return -RAIL_TOP - fraction * h
end

local function RenderRail(total, at)
    local body = panel.body
    local h = (panel.bodyH or FIXED_H) - RAIL_TOP - RAIL_BOTTOM
    local count = 0
    local block = 1
    if total and total > 1 then
        block = math.max(1, math.ceil(total / MAX_TICKS), math.ceil(total / math.max(2, math.floor(h / 2))))
        count = math.ceil(total / block)
    end
    for i = 1, count do
        local t = ticks[i]
        if not t then
            t = Hairline(body, "BORDER")
            t:SetSize(7, 1)
            ticks[i] = t
        end
        local first = (i - 1) * block + 1
        local y = count > 1 and (-RAIL_TOP - (i - 1) / (count - 1) * h) or -RAIL_TOP
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", body, "TOPLEFT", 8, y)
        Paint(t, (at and first < at) and C.text3 or C.cardBorder)
        t:Show()
    end
    for i = count + 1, #ticks do ticks[i]:Hide() end
    panel.mark:SetShown(count > 0)
end

local function PlaceMark()
    panel.mark:ClearAllPoints()
    panel.mark:SetPoint("LEFT", panel.body, "TOPLEFT", 4, MarkY(routeShown))
end

-- Balken und Glutmarke gleiten weich zum Ziel. Sind beide angekommen, hängt sich der Handler ab;
-- RenderHeader hängt ihn bei jedem neuen Ziel wieder an (sonst liefe er jedes Bild weiter).
local SETTLED = 0.001
local function Slide(_, dt)
    local w = panel.xp:GetWidth()
    if not (w and w > 0 and panel.xpTarget) then return end
    local xpTarget, routeTarget = panel.xpTarget, panel.routeTarget or 0
    xpShown = Approach(xpShown, xpTarget, dt)
    routeShown = Approach(routeShown, routeTarget, dt)
    local settled = math.abs(xpTarget - xpShown) < SETTLED and math.abs(routeTarget - routeShown) < SETTLED
    if settled then xpShown, routeShown = xpTarget, routeTarget end
    panel.xpFill:SetWidth(math.max(1, w * xpShown))
    panel.rest:SetWidth(math.max(1, w * (panel.restTarget or 0)))
    panel.rest:SetShown((panel.restTarget or 0) > xpTarget + 0.005)
    PlaceMark()
    if settled then
        panel:SetScript("OnUpdate", nil)
        panel.sliding = false
    end
end

local function StartSlide()
    if panel and not panel.sliding then
        panel.sliding = true
        panel:SetScript("OnUpdate", Slide)
    end
end

-- Haarlinien zwischen den Abschnitten, aus einem Vorrat
local ruleCount = 0
local function Rule(y)
    ruleCount = ruleCount + 1
    local r = rules[ruleCount]
    if not r then
        r = Hairline(panel, "BORDER")
        r:SetHeight(1)
        rules[ruleCount] = r
    end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", panel, "TOPLEFT", LEFT, y)
    r:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -RIGHT, y)
    r:Show()
end

-- Die Knöpfe der Werkzeugleiste, in dieser Reihenfolge und Gruppe. Eine Liste für Panel und
-- Willkommensfenster (dort mit Symbol, Name und Zweck erklärt): key, Gruppe, Glyphe, Name, Zweck.
ns.PANEL_BUTTONS = {
    { key = "back", group = "step", glyph = "left", name = "One step back", desc = "Go back to the previous step." },
    { key = "skip", group = "step", glyph = "right", name = "Skip step", desc = "Mark the current step as done and move on." },
    { key = "pause", group = "step", glyph = "pause", name = "Pause guide", desc = "No automation, arrow or map pins until you resume. Your progress still counts." },
    { key = "route", group = "route", glyph = "list", name = "Choose route", desc = "Pick another route, or let Ultima choose one for your level." },
    { key = "dungeon", group = "route", glyph = "dungeon", name = "Prepare a dungeon", desc = "Collect every quest for one dungeon, then back to your route." },
    { key = "navi", group = "route", glyph = "goto", name = "Travel to a zone", desc = "Navigation to any zone, with flights, boats and zeppelins of your faction." },
    { key = "options", group = "tools", glyph = "settings", name = "Options", desc = "All settings, sorted by topic." },
    { key = "fold", group = "view", glyph = "minus", name = "Expand or collapse steps", desc = "Show only the header, or all steps." },
}

-------------------------------------------------------------------------------
-- Zeilen: der Schrittsatz (erste offene Handlung) groß; weitere Handlungen als Verb-Spalte plus Objekt
-------------------------------------------------------------------------------
local function GetRow(i)
    if rows[i] then return rows[i] end
    local row = CreateFrame("Button", nil, panel.hero)
    row:RegisterForClicks("RightButtonUp")
    row.hl = row:CreateTexture(nil, "BACKGROUND")
    row.hl:SetTexture(ns.WHITE)
    row.hl:SetPoint("TOPLEFT", -6, 4)
    row.hl:SetPoint("BOTTOMRIGHT", 6, -4)
    Paint(row.hl, C.card)
    row.hl:Hide()
    row.sep = Hairline(row, "BORDER")
    row.sep:SetHeight(1)
    row.sep:SetPoint("BOTTOMLEFT", row, "TOPLEFT", 0, 4)
    row.sep:SetPoint("BOTTOMRIGHT", row, "TOPRIGHT", 0, 4)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("TOPLEFT", 0, -1)
    row.verb = Label(row, SZ.small, C.text3, "Medium")
    row.verb:SetPoint("TOPLEFT", 18, -2)
    row.text = Label(row, SZ.body, C.text, "Medium")
    row.text:SetWordWrap(true)
    row.dist = Label(row, SZ.display, C.text, "Bold")
    row.dist:SetJustifyH("RIGHT")
    row.dist:SetPoint("TOPRIGHT", 0, 0)
    row.time = Label(row, SZ.small, C.text3, "Medium")
    row.time:SetJustifyH("RIGHT")
    row.time:SetPoint("TOPRIGHT", row.dist, "BOTTOMRIGHT", 0, -2)
    row.track = Hairline(row, "BORDER")
    row.track:SetHeight(4)
    row.fill = row:CreateTexture(nil, "ARTWORK")
    row.fill:SetTexture(ns.WHITE)
    row.fill:SetHeight(4)
    row.fill:SetPoint("TOPLEFT", row.track, "TOPLEFT")
    Paint(row.fill, C.text)
    row.count = Label(row, SZ.small, C.text3, "Bold")
    row.hint = Label(row, SZ.small, C.text2, "Medium")
    row.hint:SetWordWrap(true)
    -- Kurzbeschreibung der Quest (Questziel-Text des Spiels)
    row.goal = Label(row, SZ.small, C.text3, "Medium")
    row.goal:SetWordWrap(true)
    -- Quest-Item der Zeile: Symbol mit Tooltip; Umschalt-Klick verlinkt, Strg-Klick probiert an (Spiel-Standard)
    row.item = CreateFrame("Button", nil, row)
    row.item:SetSize(ITEM_ICON, ITEM_ICON)
    row.item:RegisterForClicks("LeftButtonUp")
    row.item.icon = row.item:CreateTexture(nil, "ARTWORK")
    row.item.icon:SetAllPoints()
    row.item:SetScript("OnEnter", function(self)
        if not self.itemId then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetItemByID(self.itemId)
        GameTooltip:Show()
    end)
    row.item:SetScript("OnLeave", GameTooltip_Hide)
    row.item:SetScript("OnClick", function(self)
        if not self.itemId then return end
        -- nur ein echter Link geht an das Spiel (Umschalt: Chat, Strg: Anprobe); noch nicht geladen: anfordern
        local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local link = info and select(2, info(self.itemId))
        if type(link) == "string" and link:find("|H", 1, true) then
            if HandleModifiedItemClick then HandleModifiedItemClick(link) end
        elseif C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(self.itemId)
        end
    end)
    row.item:Hide()
    row:SetScript("OnClick", function(self)
        if self.si then R.Skip(self.si) ns.RequestUpdate() end
    end)
    row:SetScript("OnEnter", function(self)
        self.hl:Show()
        if not self.full then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.full, 1, 1, 1, 1, true)
        -- nur Zeilen eines Schritts dieser Route lassen sich überspringen (Nachholen, Mitgenommenes nicht)
        if self.si then GameTooltip:AddLine(ns.L["Right-click: skip step"], C.text3[1], C.text3[2], C.text3[3]) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.hl:Hide()
        GameTooltip_Hide()
    end)
    rows[i] = row
    return row
end

-- Ziel, Abgabe oder Sammeln für eine Quest, die du weder im Log hast noch abgegeben hast UND die diese Route für dich
-- nie annimmt: für dich ohne Bedeutung (Klassenquest einer anderen Klasse in einem allgemeinen Schritt, Quest der
-- Gegenfraktion). Keine Zeile, sonst stünde z. B. beim Paladin grau "Call of Fire" (Schamane). Quests, die die Route
-- später oder im selben Schritt annimmt (Vorschau, Vorab-Sammeln), bleiben sichtbar. Erst ab geladenem Questlog.
local FOREIGN = { complete = true, turnin = true, collect = true }
local function Foreign(a, route)
    return FOREIGN[a[1]] == true and a.q ~= nil and ns.questsReady ~= false
        and not S.OnQuest(a.q) and not S.TurnedIn(a.q)
        and not (route and R.AcceptsQuest(route, a.q, S.Player()))
end

-- Ruhestein klingt ab (eigene Abklingzeit, der Knopf benutzt genau ihn)
local function HearthCooling()
    local start, duration = S.Cooldown("item", HEARTHSTONE, true)
    return start ~= nil and duration ~= nil and duration > 0 and start + duration > GetTime()
end

local function FillRow(row, index, ref, entry, y, waypoint, width)
    local a, si = entry.a, ref.si
    local text, have, need, hint = T.Action(a)
    if entry.text then text = entry.text end
    -- "Accept X" unter "Annehmen: X" wiederholt nur den Titel: weglassen
    if a[1] == "accept" or a[1] == "turnin" or entry.noHint then hint = nil end
    -- von der Automatik ausgenommen (PvP, Eskorte): sagen, dass du selbst klicken musst
    if a.na and ns.db.autoQuest then hint = ns.L["By hand: the automation leaves this quest to you."] end
    if hint and Plain(hint) == Plain(text) then hint = nil end
    local done
    if a[1] == "goto" then
        done = P.Done(a)
    else
        done = P.BLOCKING[a[1]] and P.Done(a, { routeId = ref.route.id, si = si, ai = entry.i })
    end
    if ref.kind == "catchup" and P.BLOCKING[a[1]] then
        hint = ns.F("Catch up from %s", ref.route.n or "") .. (hint and (". " .. hint) or "")
    elseif ref.kind == "open" and P.BLOCKING[a[1]] then
        hint = ns.L["Postponed, ready to turn in"] .. (hint and (". " .. hint) or "")
    end
    -- Überspringen per Klick nur für Schritte der aktiven Route
    row.si = ref.route == (ns.view and ns.view.route) and si or nil
    row.full = text
    row.sep:SetShown(index > 1)

    -- Entfernung und Laufzeit rechts als Zahlen, nur für den Wegpunkt, zu dem der Pfeil führt
    local figure = false
    row.dist:Hide()
    row.time:Hide()
    row.waypoint = nil
    if waypoint == a and not done then
        local d = S.Distance(a)
        if d then
            row.dist:SetText(Meters(d))
            ns.Fit(row.dist, FIG_W, 14) -- "12.5 km" passt sonst nicht in die Zahlenspalte
            row.time:SetText(Clock(d / Speed()))
            row.dist:Show()
            row.time:Show()
            row.waypoint = true
            figure = true
        end
    end
    local textRight = figure and FIG_W or 0

    -- Der Schrittsatz: groß in der Anzeigeschrift, ohne Verb-Spalte. Erledigtes tritt zurück.
    local step = entry.first and not done
    row.kind, row.big = ref.kind, step and true or false
    local x
    -- Symbol der Handlung (Annehmen, Abgeben, Töten, Sammeln, Reisen ...) vor jeder Zeile
    row.icon:SetTexture(ns.TEX .. "ulx-glyph-" .. (GLYPH[a[1]] or "goto"))
    row.icon:ClearAllPoints()
    if step then
        row.verb:Hide()
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("TOPLEFT", 0, -3)
        Paint(row.icon, C.text)
        row.icon:Show()
        x = STEP_ICON + 4
        if row.styleKey ~= "step" then
            row.styleKey = "step"
            ns.Restyle(row.text, "Bold", SZ.display)
        end
        row.text:SetText(text or "")
    else
        if row.styleKey ~= "row" then
            row.styleKey = "row"
            ns.Restyle(row.text, "Medium", SZ.body)
        end
        local verb, object = SplitVerb(text)
        x = VERB_W
        row.icon:SetSize(12, 12)
        row.icon:SetPoint("TOPLEFT", 0, -3)
        Paint(row.icon, done and C.text3 or C.text2)
        row.icon:Show()
        if verb then
            row.verb:SetText(verb)
            ns.Fit(row.verb, VERB_W - 24, 9)
            row.verb:Show()
            row.text:SetText(object or "")
        else
            row.verb:Hide()
            row.text:SetText(text or "")
        end
    end
    -- Quest-Item (Sammeln, Benutzen, Anlegen): Symbol vor dem Text
    local itemId = a.i and (a[1] == "collect" or a[1] == "use" or a[1] == "equip") and a.i or nil
    -- "Ruhestein benutzen": Ruhestein-Symbol, darüber liegt der Knopf, der ihn benutzt (PlaceHearth)
    local hearth = a[1] == "hs" and not done and S.ItemCount(HEARTHSTONE) > 0
    if hearth then itemId = HEARTHSTONE end
    if itemId then
        -- Symbol steht schon im Text ("Use the |T133056:0|t[Sacred Mallet]"): nicht doppelt zeigen; nur das erste
        -- Symbol (das des Items), weitere Symbole im Text bleiben
        row.text:SetText(((row.text:GetText() or ""):gsub("|T.-|t%s?", "", 1)))
        row.item.itemId = itemId
        row.item.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemId))
            or (GetItemIcon and GetItemIcon(itemId)) or "Interface/Icons/INV_Misc_QuestionMark")
        row.item.icon:SetDesaturated((done or (hearth and HearthCooling())) and true or false)
        row.item:ClearAllPoints()
        row.item:SetPoint("TOPLEFT", row, "TOPLEFT", x, 0)
        row.item:Show()
        if hearth then hearthRegion = hearthRegion or row.item end
        x = x + ITEM_ICON + 4
    else
        row.item.itemId = nil
        row.item:Hide()
    end
    local textW = width - x - textRight
    row.text:ClearAllPoints()
    row.text:SetPoint("TOPLEFT", row, "TOPLEFT", x, 0)
    row.text:SetWidth(textW)
    Paint(row.text, done and C.text3 or C.text)
    local below = -(row.text:GetStringHeight() + 6)

    -- Zielbalken: 4 px Spur in der Linienfarbe, Füllung hell, Zähler als Zahl rechts
    if need and need > 0 and not done then
        local trackW = textW - 40
        row.track:ClearAllPoints()
        row.track:SetPoint("TOPLEFT", row.text, "TOPLEFT", 0, below - 2)
        row.track:SetWidth(trackW)
        row.fill:SetWidth(math.max(1, trackW * math.min(1, (have or 0) / need)))
        row.count:ClearAllPoints()
        row.count:SetPoint("LEFT", row.track, "RIGHT", 8, 0)
        row.count:SetText(("%d/%d"):format(have or 0, need))
        row.track:Show()
        row.fill:Show()
        row.count:Show()
        below = below - 14
    else
        row.track:Hide()
        row.fill:Hide()
        row.count:Hide()
    end

    local always = ref.kind == "catchup" or ref.kind == "open"
    if hint and (ns.db.hints or always) and not done then
        row.hint:ClearAllPoints()
        row.hint:SetPoint("TOPLEFT", row.text, "TOPLEFT", 0, below)
        row.hint:SetWidth(textW)
        row.hint:SetText(hint)
        row.hint:Show()
        below = below - row.hint:GetStringHeight() - 4
    else
        row.hint:Hide()
    end
    -- Kurzbeschreibung: einmal je Quest (Render setzt entry.goal), unter dem Hinweis
    if entry.goal and not done then
        row.goal:ClearAllPoints()
        row.goal:SetPoint("TOPLEFT", row.text, "TOPLEFT", 0, below)
        row.goal:SetWidth(textW)
        row.goal:SetText(entry.goal)
        row.goal:Show()
        below = below - row.goal:GetStringHeight() - 4
    else
        row.goal:Hide()
    end

    local height = math.max(figure and 40 or 16, -below)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", panel.hero, "TOPLEFT", 0, y)
    row:SetSize(width, height)
    row:Show()
    return height
end

-------------------------------------------------------------------------------
-- Ein Ziel, ein Block: die Etappe, zu der der Pfeil gerade führt, steht groß (mit Entfernung und Zeit
-- rechts wie eine Routenzeile); die übrigen Etappen klein darunter als Kette. Erledigte Etappen fallen weg.
-------------------------------------------------------------------------------
local function LegGlyph(leg)
    if leg.kind == "ride" then
        return leg.icon == "fly" and "fly" or leg.icon == "home" and "home" or "ship"
    end
    return "goto"
end

-- Ruhestein-Etappe: Ruhestein-Symbol, darüber legt PlaceHearth den Knopf, der ihn benutzt
local function SetLegMark(mark, glyph, color, size)
    if glyph == "home" and S.ItemCount(HEARTHSTONE) > 0 then
        mark:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(HEARTHSTONE))
            or (GetItemIcon and GetItemIcon(HEARTHSTONE)) or "Interface/Icons/INV_Misc_Rune_01")
        mark:SetSize(ITEM_ICON, ITEM_ICON)
        local tint = ns.Theme.color.iconTint
        mark:SetVertexColor(tint[1], tint[2], tint[3])
        mark:SetDesaturated(HearthCooling() and true or false)
        hearthRegion = hearthRegion or mark
    else
        mark:SetTexture(ns.TEX .. "ulx-glyph-" .. glyph)
        mark:SetSize(size, size)
        mark:SetDesaturated(false)
        Paint(mark, color)
    end
end

local function GetLeg(i)
    if legs[i] then return legs[i] end
    local leg = CreateFrame("Frame", nil, panel.travel)
    leg:SetHeight(20)
    leg.mark = leg:CreateTexture(nil, "ARTWORK")
    leg.mark:SetPoint("TOPLEFT", 2, -1)
    leg.text = Label(leg, SZ.small, C.text2, "Medium")
    leg.text:SetPoint("TOPLEFT", leg, "TOPLEFT", STEP_ICON + 4, 0)
    legs[i] = leg
    return leg
end

-- Die große Zeile des Blocks (einmal angelegt): Symbol, Satz, Unterzeile, Entfernung und Zeit
local function GetLegNow()
    if panel.legNow then return panel.legNow end
    local f = CreateFrame("Frame", nil, panel.travel)
    f.mark = f:CreateTexture(nil, "ARTWORK")
    f.mark:SetPoint("TOPLEFT", 0, -3)
    f.text = Label(f, SZ.display, C.text, "Bold")
    f.text:SetWordWrap(true)
    f.text:SetPoint("TOPLEFT", STEP_ICON + 4, 0)
    f.sub = Label(f, SZ.small, C.text2, "Medium")
    f.sub:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -3)
    f.dist = Label(f, SZ.display, C.text, "Bold")
    f.dist:SetJustifyH("RIGHT")
    f.dist:SetPoint("TOPRIGHT", 0, 0)
    f.time = Label(f, SZ.small, C.text3, "Medium")
    f.time:SetJustifyH("RIGHT")
    f.time:SetPoint("TOPRIGHT", f.dist, "BOTTOMRIGHT", 0, -2)
    panel.legNow = f
    return f
end

-- plan: Etappen; header (optional): Kopfzeile statt "JETZT" (Reise zu einer Zone).
-- Liefert neues y und, ob eine Etappe offen ist (dann führt der Pfeil zu ihr, nicht zur Routenzeile).
local function RenderTravel(plan, y, width, header)
    -- offene Etappen; die Schlussetappe "Weiter zum Ziel in X" nennt ohne Zonenreise nur, was die
    -- Routenzeilen darunter ohnehin zeigen: weglassen
    local open = {}
    for i, leg in ipairs(plan or {}) do
        local final = i == #plan and leg.kind == "info" and i > 1
        if not leg.done and not (final and not header) then open[#open + 1] = leg end
    end
    if #open == 0 then
        panel.travel:Hide()
        return y, false
    end
    Rule(y)
    y = y - 10
    panel.travel:ClearAllPoints()
    panel.travel:SetPoint("TOPLEFT", LEFT, y)
    panel.travel:SetWidth(width)
    panel.travelLabel:ClearAllPoints()
    panel.travelLabel:SetPoint("TOPLEFT", 0, 0)
    panel.travelLabel:SetText(header or ns.L["NOW"])
    ns.Fit(panel.travelLabel, width, 9)

    -- groß: die aktuelle Etappe
    local now, leg = GetLegNow(), open[1]
    SetLegMark(now.mark, LegGlyph(leg), C.text, 16)
    local d = leg.kind == "goto" and leg.point and S.Distance(leg.point)
    local textRight = 0
    if d then
        now.dist:SetText(Meters(d))
        ns.Fit(now.dist, FIG_W, 14)
        now.time:SetText(Clock(d / Speed()))
        now.dist:Show()
        now.time:Show()
        textRight = FIG_W
    else
        now.dist:Hide()
        now.time:Hide()
    end
    now.text:SetWidth(width - STEP_ICON - 4 - textRight)
    now.text:SetText(leg.text or "")
    now.sub:SetWidth(width - STEP_ICON - 4 - textRight)
    now.sub:SetText(leg.sub or "")
    now.sub:SetShown(leg.sub ~= nil and leg.sub ~= "")
    local nowH = now.text:GetStringHeight() + (now.sub:IsShown() and (now.sub:GetStringHeight() + 3) or 0)
    nowH = math.max(d and 40 or 20, nowH)
    now:ClearAllPoints()
    now:SetPoint("TOPLEFT", panel.travel, "TOPLEFT", 0, -20)
    now:SetSize(width, nowH)
    now:Show()
    local inner = -20 - nowH - 8

    -- klein: die Etappen danach
    for i = 2, #open do
        local row = GetLeg(i - 1)
        SetLegMark(row.mark, LegGlyph(open[i]), C.text3, 12)
        row.text:SetText(open[i].text or "")
        ns.Fit(row.text, width - STEP_ICON - 4, 9)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", panel.travel, "TOPLEFT", 0, inner)
        row:SetWidth(width)
        row:Show()
        inner = inner - 20
    end
    for i = #open, #legs do legs[i]:Hide() end
    panel.travel:SetHeight(-inner)
    panel.travel:Show()
    return y - (-inner) - 4, true
end

-------------------------------------------------------------------------------
-- Statusleiste: vier feste Spalten unter der XP-Leiste. Sie sind geschuetzte Knoepfe
-- (SecureActionButton), damit ein Klick Essen essen, den Schlafsack auslegen oder ein Lagerfeuer
-- aufstellen darf. Position und Attribute aendern sich nie im Kampf.
-------------------------------------------------------------------------------
local TILE_Y, TILE_H, TILE_GAP = -108, 44, 8
local tiles = {}

local function StartSleepingBag()
    local id = ns.SLEEPING_BAG_ROUTE[UnitFactionGroup("player")]
    if not (id and R.Get(id)) then
        print(ns.WARN .. ns.L["Sleeping bag route not found for this faction."])
        return
    end
    -- Neu einsteigen: alter Zeiger weg, der Questlog bestimmt den Schritt (sonst sofort "fertig")
    R.StartBonus(id)
    print(ns.PREFIX .. ns.L["Sleeping bag quest chain started. Your route continues afterwards."])
    ns.RequestUpdate()
end

local function BuildTiles()
    local width = (CW - 3 * TILE_GAP) / 4
    for i = 1, 4 do
        local t = CreateFrame("Button", "UltimaBonusTile" .. i, panel, "SecureActionButtonTemplate")
        t:SetSize(width, TILE_H)
        t:SetPoint("TOPLEFT", panel, "TOPLEFT", LEFT + (i - 1) * (width + TILE_GAP), TILE_Y)
        t:RegisterForClicks("AnyUp", "AnyDown")
        t.bg = ns.Round(t, "round", TH.radius.control, C.card, "BACKGROUND")
        t.bg:SetShown(false)
        t.title = Label(t, SZ.small, C.text3, "Medium")
        t.title:SetPoint("TOPLEFT", 0, -4)
        t.status = Label(t, SZ.heading, C.text, "Bold")
        t.icon = ns.Icon(t, 16)
        t.icon:SetPoint("TOPLEFT", t.title, "BOTTOMLEFT", 0, -4)
        t.status:SetPoint("LEFT", t.icon, "RIGHT", 5, 0)
        t.innerW = width - 4
        t.valueW = width - 4 - 21
        -- Der Knopf meldet Drücken und Loslassen; gestartet wird nur beim Loslassen (sonst doppelt)
        t:SetScript("PostClick", function(self, _, down)
            if self.routeAction and not down then StartSleepingBag() end
        end)
        t:SetScript("OnEnter", function(self)
            self.bg:SetShown(true)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(self.tipText or "", 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        t:SetScript("OnLeave", function(self)
            self.bg:SetShown(false)
            GameTooltip_Hide()
        end)
        tiles[i] = t
    end
end

-- Deckkraft des Fensters: Einstellung, im Kampf der Kampf-Wert (SetAlpha ist auch im Kampf erlaubt)
function ns.ApplyPanelAlpha()
    if not panel then return end
    local w = ns.db.window
    -- vor dem ersten Kampf-Ereignis (z. B. /reload im Kampf) den Zustand vom Spiel holen
    if panel.inCombat == nil then panel.inCombat = InCombatLockdown() and true or false end
    panel:SetAlpha(panel.inCombat and math.min(w.alpha, w.combatAlpha) or w.alpha)
end

-- Nur Inhalte aendern; Attribute nur ausserhalb des Kampfes.
local function RenderTiles()
    local list, alerts = ns.Bonus.Tiles()
    local combat = InCombatLockdown()
    -- Spalten ein- oder ausblenden (Einstellung tiles.shown); geschützte Knöpfe nur außerhalb des Kampfes
    if not combat then
        for _, t in ipairs(tiles) do
            if t:IsShown() ~= ns.db.tiles.shown then t:SetShown(ns.db.tiles.shown) end
        end
    end
    local titles, statuses = {}, {}
    for i, data in ipairs(list) do
        local t = tiles[i]
        local idle = data.state == "off" and not data.action
        t.title:SetText(data.title)
        ns.Fit(t.title, t.innerW, 9)
        local action = data.action
        -- Ein Wert, der Handeln verlangt, steht im Akzent und ist ein Wort ("Jetzt essen"), nie ein Punkt
        if action then
            t.status:SetText(data.actionText or data.status)
            Paint(t.status, A1)
        else
            t.status:SetText(data.status)
            if idle then Paint(t.status, C.text3)
            elseif data.state == "ok" then Paint(t.status, C.text)
            else Paint(t.status, ns.Bonus.COLORS[data.state] or C.text) end
        end
        ns.Fit(t.status, t.valueW, 9)
        -- Symbol des Bonus (Spiel-Icon); ohne Wirkung gedämpft
        t.icon:SetTexture(data.icon)
        t.icon:SetDesaturated(idle and true or false)
        t.icon:SetAlpha(idle and 0.5 or 1)
        t.tipText = data.tip
        titles[#titles + 1], statuses[#statuses + 1] = t.title, t.status
        t.routeAction = action and action.type == "route" or nil
        if not combat then
            local item = action and action.type == "item" and ("item:" .. action.item) or nil
            if t:GetAttribute("item") ~= item then
                t:SetAttribute("type", item and "item" or nil)
                t:SetAttribute("item", item)
            end
        end
    end
    -- alle vier Spalten in derselben Schriftgröße (die kleinste nötige), sonst wirkt die Reihe unruhig
    ns.FitSame(titles)
    ns.FitSame(statuses)
    return alerts
end

-------------------------------------------------------------------------------
-- Inhalt
-------------------------------------------------------------------------------
local function NextMain(view, player)
    if not view.main then return nil end
    for si = view.main + 1, math.min(#view.route.s, view.main + 40) do
        local s = view.route.s[si]
        if P.Applies(s, player) then
            for _, e in ipairs(P.Actions(s, player)) do
                if P.BLOCKING[e.a[1]] then return si end
            end
        end
    end
end

local function RenderHeader(view)
    local route = view.route
    panel.title:SetText(route and R.DisplayName(route) or ns.L["No route"])
    ns.Fit(panel.title, HEAD_W, 15)
    local level = S.Level()
    panel.levelText:SetText(tostring(level))
    if route then
        local total = #route.s
        local at = view.main or total
        local sub = route.k == "dungeonquests" and ns.F("Dungeon quests, step %d of %d", at, total)
            or ns.F("Step %d of %d", at, total)
        local parked = (view.waiting or 0) + #(view.open or {}) + #(view.carried or {})
        if parked > 0 then sub = sub .. ", " .. ns.F("%d postponed", parked) end
        panel.sub:SetText(sub)
        ns.Fit(panel.sub, HEAD_W, 9)
        panel.routeTarget = total > 1 and (at - 1) / (total - 1) or 0
        panel.railTotal, panel.railAt = total, at
    else
        -- leerer Zustand mit Grund: Routen-Daten fehlen, laden noch, oder keine Route gewählt
        local hint
        if ns.routeError then
            hint = ns.F("Route data not loaded: %s", ns.routeError)
        elseif not ns.routes or not ns.questsReady then
            hint = ns.L["Loading quest data ..."]
        else
            hint = ns.L["Route button: picks one for your level"]
        end
        panel.sub:SetText(hint)
        ns.Fit(panel.sub, HEAD_W, 9)
        panel.routeTarget = 0
        panel.railTotal, panel.railAt = nil, nil
    end
    local xp, max = S.XP()
    local rested = GetXPExhaustion() or 0
    if max > 0 then
        panel.xpTarget = xp / max
        panel.restTarget = math.min(xp + rested, max) / max
        local now = GetTime()
        local rate, remaining = ns.XPRate.Rate(now, xp, max)
        local pct = math.floor(xp / max * 100)
        if rate then
            -- Rate und Restzeit erst nach 2 Min Messung (State.lua XPRate), nie geschätzt
            panel.xpLeft:SetText(ns.F("%d %%, %s · %s", pct, ns.XPRate.Text(rate), ns.F("%d min", math.ceil(remaining / 60))))
        else
            local missing = max - xp
            panel.xpLeft:SetText(ns.F("%d %%, %s XP to go", pct,
                BreakUpLargeNumbers and BreakUpLargeNumbers(missing) or tostring(missing)))
        end
        panel.xpRight:SetText(rested > 0 and ns.F("Rested %d %%", math.floor(rested / max * 100 + 0.5)) or "")
    else
        panel.xpTarget, panel.restTarget = 1, 1
        panel.xpLeft:SetText(ns.L["Max level"])
        panel.xpRight:SetText("")
    end
    StartSlide()
    -- Eine Zeile, zwei Texte: rechts "Erholt" höchstens die halbe Breite, links der Rest mit 10 px Abstand
    ns.Fit(panel.xpRight, CW / 2, 9) -- rechtsbündig, Anker rechts: die Feldbreite stört nicht
    local rightW = (panel.xpRight:GetText() or "") ~= "" and math.min(CW / 2, ns.TextWidth(panel.xpRight)) + 10 or 0
    ns.Fit(panel.xpLeft, CW - rightW, 9)
end

-- Mitte eines Bereichs in Koordinaten des Fensters (Abstand von dessen linker oberer Ecke), sonst nil
local function HearthOffset(region)
    if not (region and region:IsVisible()) then return nil end
    local cx, cy = region:GetCenter()
    local left, top = panel:GetLeft(), panel:GetTop()
    if not (cx and cy and left and top) then return nil end
    local f = region:GetEffectiveScale() / panel:GetEffectiveScale()
    return math.floor(cx * f - left + 0.5), math.floor(cy * f - top + 0.5)
end

-- Geschützter Ruhestein-Knopf über dem Ruhestein-Symbol (Zeile "Ruhestein benutzen" oder Reiseetappe). Er hängt am
-- Fenster, nicht an der Zeile: sonst würden die Zeilen selbst geschützt und ließen sich im Kampf nicht neu ordnen.
-- Lage und Sichtbarkeit ändern sich nur außerhalb des Kampfes. Im Kampf versteckt der Sichtbarkeitstreiber des Spiels
-- seine Hülle: kein Klickbereich über einer inzwischen anderen Zeile; nach dem Kampf wird er neu gesetzt.
local function PlaceHearth()
    local b = panel and panel.hearth
    if not b or InCombatLockdown() then return end
    local x, y = HearthOffset(hearthRegion)
    if x then
        if b.x ~= x or b.y ~= y or not b:IsShown() then
            b:ClearAllPoints()
            b:SetPoint("CENTER", panel, "TOPLEFT", x, y)
            b.x, b.y = x, y
            b:Show()
        end
    elseif b:IsShown() then
        b:Hide()
        b.x, b.y = nil, nil
    end
end

local function BuildHearth()
    local holder = CreateFrame("Frame", nil, panel)
    holder:SetAllPoints(panel)
    holder:SetFrameLevel(panel:GetFrameLevel() + 20) -- über den Zeilen
    if RegisterStateDriver then RegisterStateDriver(holder, "visibility", "[combat] hide; show") end
    local b = CreateFrame("Button", "UltimaHearthRowButton", holder, "SecureActionButtonTemplate")
    b:SetSize(HEARTH_HIT, HEARTH_HIT)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    b:SetAttribute("item", "item:" .. HEARTHSTONE)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetItemByID(HEARTHSTONE)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:Hide()
    b:RegisterEvent("PLAYER_REGEN_ENABLED")
    b:SetScript("OnEvent", function() ns.Guard("Panel", PlaceHearth) end)
    panel.hearth = b
end

local function Render(view)
    if not panel then return end
    view = view or ns.view or {}
    ruleCount = 0
    hearthRegion = nil
    RenderHeader(view)
    local route = view.route
    local width = CW
    local alerts = RenderTiles()
    -- tatsächlicher Zustand der Kacheln: im Kampf wechseln sie nicht (geschützt), das Layout folgt ihnen
    local tilesShown = ns.db.tiles.shown
    if tiles[1] then tilesShown = tiles[1]:IsShown() end
    local y = tilesShown and (TILE_Y - TILE_H - 8) or (TILE_Y + 2)
    -- Warnungen (Gruppe, Dungeon) als Zeile unter der Statusleiste; "alles in Ordnung" braucht keine Zeile
    local warn = {}
    for _, a in ipairs(alerts) do if a.state ~= "ok" then warn[#warn + 1] = a end end
    alerts = warn
    if #alerts > 0 then
        local parts = {}
        for _, a in ipairs(alerts) do
            parts[#parts + 1] = Colored(ns.Hex(ns.Bonus.COLORS[a.state] or C.text2), a.text)
        end
        panel.alert:ClearAllPoints()
        panel.alert:SetPoint("TOPLEFT", LEFT, y)
        panel.alert:SetText(table.concat(parts, "    "))
        ns.Fit(panel.alert, CW, 9)
        panel.alert:Show()
        y = y - 20
    else
        panel.alert:Hide()
    end
    local collapsed = ns.db.window.collapsed
    local count = 0
    panel.hero:Hide()
    panel.nextLabel:Hide()
    panel.nextText:Hide()
    panel.tip:Hide()

    local paused = ns.Paused()
    if route and not collapsed and not paused then
        local player = S.Player()
        local waypoint = R.Waypoint(view)
        local plan = ns.Travel.Plan(waypoint)
        -- Reise zu einer Zone: Zeile mit dem Ziel vor den Etappen (beenden über die Routenwahl oder /ultima reise aus)
        local trip = ns.Zones.Active()
        local header
        if trip then
            header = ns.F("Travelling to %s", ns.Zones.Name(trip))
            local tripLegs = { { kind = "info", text = header } }
            for _, leg in ipairs(plan or {}) do tripLegs[#tripLegs + 1] = leg end
            -- ohne Plan (zu Fuß am schnellsten): trotzdem sagen, wie es weitergeht, statt nur die Zielzeile
            if not plan then
                tripLegs[2] = { kind = "info", icon = "goto",
                    text = ns.F("Continue to your destination in %s", ns.Zones.Name(trip)) }
            end
            plan = tripLegs
        end
        panel.travelPlan = plan
        -- die Kopfzeile der Zonenreise steht als Bezeichnung über dem Block, nicht als eigene Etappe
        local travelling
        y, travelling = RenderTravel(trip and { select(2, unpack(plan)) } or plan, y, width, header)
        -- Etappe offen: der Pfeil führt zu ihr, die Routenzeilen sind das spätere Ziel (klein, ohne Zahlen)
        local rowWaypoint = not travelling and waypoint or nil

        -- Zonenreise: die Route ruht bis zur Ankunft, eine Zeile sagt das statt eines zweiten Ziels
        if trip then
            panel.tip:ClearAllPoints()
            panel.tip:SetPoint("TOPLEFT", LEFT, y - 2)
            panel.tip:SetText(ns.L["Your route continues after you arrive."])
            panel.tip:Show()
            y = y - panel.tip:GetStringHeight() - 12
        end

        -- Jetzt: Schrittsatz und Handlungen (unter einer offenen Etappe ohne eigene Bezeichnung)
        if not travelling then
            Rule(y)
            y = y - 10
        end
        panel.heroLabel:SetShown(not travelling)
        panel.heroLabel:ClearAllPoints()
        panel.heroLabel:SetPoint("TOPLEFT", 0, 0)
        local inner = travelling and 0 or -22
        local firstOpen = travelling -- unter einer Etappe kein zweiter großer Satz
        local goalShown = {}
        -- Nebenbei-Schritte (erledigt mit einem späteren Schritt) ans Ende: oben steht, wohin der Pfeil führt
        local refs, along = {}, {}
        for _, ref in ipairs(trip and {} or R.Shown(view)) do
            if ref.kind == "with" then along[#along + 1] = ref else refs[#refs + 1] = ref end
        end
        local firstAlong = #refs + 1
        for _, ref in ipairs(along) do refs[#refs + 1] = ref end
        panel.withLabel:Hide()
        local labelDue = false -- Überschrift vor der ersten gezeigten Zeile eines Nebenbei-Schritts
        for refIndex, ref in ipairs(refs) do
            if refIndex == firstAlong and firstAlong > 1 then labelDue = true end
            -- Wegpunkt und Ansprechpartner gehören zusammen: "Gehe zu <NPC>" statt "Gehe zu <Zone>" plus
            -- einer eigenen Zeile "Ansprechen". Das spart eine Zeile und sagt, wen du suchst.
            local actions = P.Actions(ref.route.s[ref.si], player)
            local npc, hasGoto
            -- kein NPC: anklickbares Objekt aus den Hinweisen ("{pick:Beached Sea Turtle}") als Ziel nennen
            local object
            for _, h in ipairs(P.Hints(ref.route.s[ref.si], player)) do
                object = object or h:match("{pick:(.-)}")
            end
            -- Ein Schritt, eine Wegzeile: Rundgänge haben mehrere Wegpunkte, gezeigt wird nur der aktuelle
            -- (der, zu dem der Pfeil führt), sonst der erste offene. Ebenso eine Gegner-Zeile für alle Namen.
            local shownGoto, firstMob
            local mobs = {}
            for _, entry in ipairs(actions) do
                local a = entry.a
                if a[1] == "target" and a.names and not npc then npc = a.names[1] end
                if a[1] == "goto" then
                    hasGoto = true
                    if a == waypoint then
                        shownGoto = entry
                    elseif not shownGoto and not P.Done(a) then
                        shownGoto = entry
                    end
                end
                if (a[1] == "mob" or a[1] == "unitscan") and a.names then
                    firstMob = firstMob or entry
                    for _, n in ipairs(a.names) do mobs[#mobs + 1] = ns.NPC(n) end
                end
            end
            if hasGoto and not shownGoto then
                for _, entry in ipairs(actions) do if entry.a[1] == "goto" then shownGoto = entry end end
            end
            -- Wegtext statt "Gehe zu <Zone>": der eigene Text der Wegzeile, sonst der des nächsten späteren
            -- Wegpunkts im Schritt ("Run up here for a shortcut" beschreibt die ganze Wegfolge). Sonst stünde
            -- die Zone da, obwohl du schon dort bist (Abkürzung Ashenvale, 2026-11-23). Für alle Abschnitte
            -- des Schritts gleich. Nur schlichte, kurze Texte: Warnungen und lange Anweisungen ({warn:...},
            -- Logout-Skip) gelten oft erst am späteren Ort und bleiben Hinweis wie bisher.
            local stepText
            -- Hinweise aus: der Text der Anleitung erscheint auch nicht als Zeile (wie vorher "Gehe zu <Zone>")
            if shownGoto and ns.db.hints then
                local after = false
                for _, entry in ipairs(actions) do
                    if entry == shownGoto then after = true end
                    if after and not stepText and entry.a[1] == "goto" and entry.a.t then stepText = entry.a.t end
                end
                -- reine Ziffern/Satzzeichen (Datenfehler "1" in Zephras Isle) sagen nichts: Zone bleibt
                if stepText and (stepText:find("{", 1, true) or stepText:find("|", 1, true)
                    or stepText:find("^[%d%s%p]*$") or #stepText:gsub("[\128-\191]", "") > STEP_TEXT_MAX) then
                    stepText = nil
                end
            end
            if firstMob and #mobs > 1 then
                firstMob.text = ns.F("Enemies: %s", Colored(HEX_BAD, table.concat(mobs, ", ")))
            end
            for _, entry in ipairs(actions) do
                local text = T.Action(entry.a)
                if entry.a[1] == "goto" and entry ~= shownGoto then text = nil end
                if (entry.a[1] == "mob" or entry.a[1] == "unitscan") and entry ~= firstMob then text = nil end
                -- Abbrechen einer Quest, die nicht (mehr) im Log ist: nichts zu tun, keine Zeile
                if entry.a[1] == "abandon" and P.Done(entry.a) then text = nil end
                if Foreign(entry.a, ref.route) then text = nil end
                if not npc and not object and mobs[1] and entry == shownGoto and not entry.a.t then
                    -- Jagdgebiet: sagen, wen du dort suchst, statt nur die Zone zu nennen
                    entry.text = ns.F("Go to %s", Colored(HEX_BAD, mobs[1]))
                end
                if npc and hasGoto then
                    if entry.a[1] == "target" then
                        text = nil
                    elseif entry.a[1] == "goto" and not entry.a.t then
                        -- der NPC dieses Wegpunkts, nicht der erste des Schritts (zwei NPCs, zwei Orte)
                        entry.text = ns.F("Go to %s", Colored(entry.a == rowWaypoint and HEX_ACCENT or HEX_INK,
                            ns.NPC(R.GotoNpc(actions, entry) or npc)))
                    end
                elseif object and entry.a[1] == "goto" and not entry.a.t then
                    entry.text = ns.F("Go to %s", Colored(entry.a == rowWaypoint and HEX_ACCENT or HEX_INK, object))
                elseif stepText and entry == shownGoto and not mobs[1] and not object then
                    -- NPC hat Vorrang (Zweig davor), ebenso Objekt und Jagdgebiet
                    entry.text = stepText
                    entry.noHint = true -- eigener Text steht schon in der Zeile, nicht noch einmal darunter
                end
                -- Stockwerk ansagen: die Koordinate stimmt, aber das Ziel liegt über oder unter dir
                local floor = ref.route.s[ref.si].fl
                if floor and entry.a[1] == "goto" and text then
                    entry.text = (entry.text or text) .. "  " .. Colored(HEX_WARN, floor == "up" and ns.L["Upstairs"] or ns.L["Downstairs"])
                end
                -- Kurzbeschreibung unter der ersten Zeile einer angenommenen Quest (einmal je Quest und Fenster)
                local q = entry.a.q
                if text and q and ns.db.questInfo and not goalShown[q]
                    and (entry.a[1] == "complete" or entry.a[1] == "turnin" or entry.a[1] == "collect")
                    and S.OnQuest(q) and not P.Done(entry.a, { routeId = ref.route.id, si = ref.si, ai = entry.i }) then
                    entry.goal = T.QuestGoal(q)
                    if entry.goal then goalShown[q] = true end
                end
                if text and count < MAX_ROWS then
                    count = count + 1
                    if labelDue then
                        labelDue = false
                        panel.withLabel:ClearAllPoints()
                        panel.withLabel:SetPoint("TOPLEFT", 0, inner - 2)
                        panel.withLabel:Show()
                        inner = inner - 22
                    end
                    if not firstOpen and ref.kind ~= "with" and (P.BLOCKING[entry.a[1]] or entry.a[1] == "goto")
                        and not P.Done(entry.a, { routeId = ref.route.id, si = ref.si, ai = entry.i }) then
                        firstOpen = true
                        entry.first = true
                    end
                    inner = inner - FillRow(GetRow(count), count, ref, entry, inner, rowWaypoint, width) - 10
                end
            end
        end
        panel.hero:ClearAllPoints()
        panel.hero:SetPoint("TOPLEFT", LEFT, y)
        panel.hero:SetSize(width, -inner)
        panel.hero:Show()
        if view.main ~= lastMain then
            lastMain = view.main
            panel.heroFade()
        end
        y = y - (-inner) - 4

        -- Tipp des Schritts, an dem du gerade arbeitest (beim Nachholen der Nachhol-Schritt)
        local main = view.catchup and view.catchup.route.s[view.catchup.si] or (view.main and route.s[view.main])
        -- Am Ziel, aber Annahme oder Abgabe noch offen: der NPC ist vielleicht gerade nicht da
        -- (Eskorte unterwegs, getötet). Das sagt Ultima dazu, statt dich ratlos stehen zu lassen.
        local absent
        local mainFloor = main and main.fl
        if mainFloor and R.AtGoal(view) then
            absent = Colored(HEX_WARN, mainFloor == "up" and ns.L["The target is on a floor above you."] or ns.L["The target is on a floor below you."])
        elseif view.main and not view.catchup and R.AtGoal(view) then
            for _, entry in ipairs(P.Pending(route.s[view.main], player, route.id, view.main)) do
                if entry.a[1] == "accept" or entry.a[1] == "turnin" then
                    absent = Colored(HEX_WARN, ns.L["Nobody here? The NPC may be away or dead. Wait for the respawn or skip with >."])
                end
            end
        end
        -- Alle Hinweise des Schritts (höchstens hintCount), nicht nur der erste: "Klicke das Objekt an" steht
        -- oft erst an zweiter Stelle. Hinweise mit einem anklickbaren Objekt zuerst.
        local tipText
        local mainHints = (main and not trip) and P.Hints(main, S.Player()) or {}
        if #mainHints > 0 and ns.db.hints then
            local first, rest = {}, {}
            for _, h in ipairs(mainHints) do
                if h:find("{pick:", 1, true) then first[#first + 1] = h else rest[#rest + 1] = h end
            end
            for _, h in ipairs(rest) do first[#first + 1] = h end
            local lines = {}
            for i = 1, math.min(ns.db.hintCount, #first) do lines[i] = T.Render(first[i]) end
            if #lines > 0 then tipText = table.concat(lines, "\n") end
        end
        if trip then absent = nil end
        if absent then tipText = (tipText and (tipText .. "\n") or "") .. absent end
        panel.tipHit:Hide()
        if tipText then
            panel.tip:ClearAllPoints()
            panel.tip:SetPoint("TOPLEFT", LEFT, y)
            panel.tip:SetText(tipText)
            panel.tip:Show()
            -- gekürzt: der ganze Text beim Darüberfahren
            panel.tipHit.full = tipText
            panel.tipHit:ClearAllPoints()
            panel.tipHit:SetPoint("TOPLEFT", panel.tip, "TOPLEFT")
            panel.tipHit:SetSize(CW, panel.tip:GetStringHeight())
            panel.tipHit:SetShown(panel.tip.IsTruncated and panel.tip:IsTruncated() or false)
            y = y - panel.tip:GetStringHeight() - 12
        end

        local nextSi = ns.db.showNext and not trip and NextMain(view, player) or nil
        if nextSi then
            local lines = {}
            for _, e in ipairs(P.Actions(route.s[nextSi], player)) do
                local text = T.Action(e.a)
                -- Abbrechen einer Quest, die nicht im Log ist: auch in der Vorschau keine Zeile
                if e.a[1] == "abandon" and P.Done(e.a) then text = nil end
                if Foreign(e.a, route) then text = nil end
                if text and P.BLOCKING[e.a[1]] and #lines < 2 then lines[#lines + 1] = text end
            end
            if #lines > 0 then
                Rule(y)
                y = y - 10
                panel.nextLabel:ClearAllPoints()
                panel.nextLabel:SetPoint("TOPLEFT", LEFT, y)
                panel.nextLabel:Show()
                panel.nextText:ClearAllPoints()
                panel.nextText:SetPoint("TOPLEFT", LEFT, y - 18)
                panel.nextText:SetText(table.concat(lines, "\n"))
                panel.nextText:Show()
                y = y - 24 - panel.nextText:GetStringHeight()
            end
        end
    else
        panel.travel:Hide()
        panel.tipHit:Hide()
        -- Pause: eine Zeile statt der Schritte, Fortsetzen über denselben Knopf
        if paused and not collapsed then
            panel.tip:ClearAllPoints()
            panel.tip:SetPoint("TOPLEFT", LEFT, y - 2)
            panel.tip:SetText(ns.L["Paused. No automation, arrow or map pins until you resume."])
            panel.tip:Show()
            y = y - panel.tip:GetStringHeight() - 12
        end
    end
    for i = count + 1, #rows do rows[i]:Hide() end
    for i = ruleCount + 1, #rules do rules[i]:Hide() end

    y = y - 6
    panel.buttons:ClearAllPoints()
    panel.buttons:SetPoint("TOPLEFT", panel, "TOPLEFT", LEFT - TRAY_INSET, y)
    -- nur die Hülle wächst, siehe Build; die Schiene verteilt sich über die neue Höhe
    panel.bodyH = -y + TRAY_H + TRAY_INSET
    panel.body:SetHeight(panel.bodyH)
    RenderRail(panel.railTotal, panel.railAt)
    PlaceMark()
    PlaceHearth()
end

-- Verstecktes Fenster: nicht zeichnen (sonst jede Sekunde Hunderte Frame-Aufrufe, Audit 2026-11-23), aber die
-- Boni weiter auswerten, damit die Meldungen "Bonus verloren" kommen. Beim Zeigen zeichnet es neu (Build).
ns.On("VIEW", function(view)
    if panel and not panel:IsShown() then
        ns.Guard("Panel", ns.Bonus.Tiles)
        return
    end
    ns.Guard("Panel", Render, view)
end)

-------------------------------------------------------------------------------
-- Routenwahl: eigenes Fenster neben dem Ultima-Fenster, aufgebaut wie Dungeon-Vorbereitung und Navi (Kopf,
-- Abschnitt, Zeilen). Schließt bei Klick daneben und mit Escape.
--   Eintrag: text, right (Zahl rechts), current (gewählt), muted (erledigt), fn (Klick), keep (Liste bleibt
--   offen), tip (Tooltip füllen), gap (Abstand danach), section (Abschnittsüberschrift davor)
-------------------------------------------------------------------------------
local PICK_PAD, PICK_HEAD, PICK_ROW, PICK_SECTION = 16, 72, 28, 30
local function ShowList(anchor, entries)
    if not picker then
        picker = CreateFrame("Frame", "UltimaRoutePicker", panel)
        picker:SetFrameStrata("DIALOG")
        picker:SetClampedToScreen(true) -- nie über den Bildschirmrand
        picker:EnableMouse(true)
        ns.Round(picker, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -1, 14)
        ns.Round(picker, "round", TH.radius.panel, C.panel, "BACKGROUND")
        local edge = picker:CreateTexture(nil, "BORDER")
        edge:SetTexture(ns.WHITE)
        edge:SetHeight(1)
        edge:SetPoint("TOPLEFT", TH.radius.panel, -1)
        edge:SetPoint("TOPRIGHT", -TH.radius.panel, -1)
        Paint(edge, TH.color.neutral, 0.06)
        -- Kopf wie Dungeon-Vorbereitung und Navi: Titel, darunter in einem Satz, was das Fenster tut
        picker.title = Label(picker, SZ.figure, C.text, "Bold")
        picker.title:SetPoint("TOPLEFT", PICK_PAD, -14)
        picker.title:SetText(ns.L["Choose route"])
        ns.Fit(picker.title, WIDTH - 2 * PICK_PAD, 14)
        picker.sub = Label(picker, SZ.small, C.text2, "Medium")
        picker.sub:SetPoint("TOPLEFT", PICK_PAD, -48)
        picker.sub:SetText(ns.L["Pick another route, or let Ultima choose one for your level."])
        ns.Fit(picker.sub, WIDTH - 2 * PICK_PAD, 10)
        picker.buttons, picker.sections = {}, {}
        ns.CloseOnClickOutside(picker, function() return ns.Where.Inside("route") end)
        ns.Where.Attach(picker, "route") -- zuletzt benutztes Fenster (Mittelklick Minimap)
        if UISpecialFrames then table.insert(UISpecialFrames, "UltimaRoutePicker") end -- Escape schließt
    end
    for _, b in ipairs(picker.buttons) do b:Hide() end
    for _, s in ipairs(picker.sections) do s.label:Hide() s.rule:Hide() end
    local rowW = WIDTH - 2 * PICK_PAD
    local y, sectionCount = -PICK_HEAD, 0
    for i, entry in ipairs(entries) do
        if entry.section then
            sectionCount = sectionCount + 1
            local s = picker.sections[sectionCount]
            if not s then
                s = { label = Label(picker, SZ.small, C.text3, "Medium"), rule = Hairline(picker, "BORDER") }
                s.rule:SetHeight(1)
                picker.sections[sectionCount] = s
            end
            s.label:SetText(entry.section)
            ns.Fit(s.label, rowW, 10)
            s.label:ClearAllPoints()
            s.label:SetPoint("TOPLEFT", PICK_PAD, y - 8)
            s.rule:ClearAllPoints()
            s.rule:SetPoint("TOPLEFT", PICK_PAD, y - PICK_SECTION + 6)
            s.rule:SetPoint("TOPRIGHT", -PICK_PAD, y - PICK_SECTION + 6)
            s.label:Show()
            s.rule:Show()
            y = y - PICK_SECTION
        end
        local b = picker.buttons[i]
        if not b then
            b = CreateFrame("Button", nil, picker)
            b:SetSize(rowW, PICK_ROW - 2)
            b.hl = ns.Round(b, "round", TH.radius.control, C.card, "BACKGROUND")
            b.hl:SetShown(false)
            -- Glutmarke links: die laufende Route (Akzent nur für "jetzt")
            b.ember = b:CreateTexture(nil, "ARTWORK")
            b.ember:SetTexture(ns.WHITE)
            b.ember:SetSize(3, 14)
            b.ember:SetPoint("LEFT", 0, 0)
            Paint(b.ember, A1)
            b.ember:Hide()
            b.label = Label(b, SZ.body, C.text2, "Medium")
            b.label:SetPoint("LEFT", 10, 0)
            b.right = Label(b, SZ.small, C.text3, "Bold")
            b.right:SetPoint("RIGHT", -10, 0)
            b.right:SetJustifyH("RIGHT")
            b:SetScript("OnEnter", function(self)
                self.hl:SetShown(true)
                if self.tip then
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    self.tip(GameTooltip)
                    GameTooltip:Show()
                end
            end)
            b:SetScript("OnLeave", function(self)
                self.hl:SetShown(self.isCurrent and true or false)
                GameTooltip_Hide()
            end)
            picker.buttons[i] = b
        end
        b.isCurrent = entry.current
        b.tip = entry.tip
        b.hl:SetShown(entry.current and true or false)
        b.ember:SetShown(entry.current and true or false)
        Paint(b.label, entry.current and C.text or (entry.muted and C.text3 or C.text2))
        b.label:SetText(entry.text)
        b.right:SetText(entry.right or "")
        local rightW = entry.right and (ns.TextWidth(b.right) + 16) or 0
        ns.Fit(b.label, rowW - 20 - rightW, 10)
        b:SetScript("OnClick", function()
            if not entry.keep then picker:Hide() end
            entry.fn()
            ns.RequestUpdate()
        end)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", PICK_PAD, y)
        b:Show()
        y = y - PICK_ROW
        if entry.gap then y = y - 8 end
    end
    picker:SetSize(WIDTH, -y + PICK_PAD - 4)
    picker.anchor = anchor
    ns.Where.PlaceBeside(picker)
    picker:Show()
    ns.Where.Opened("route")
end

local function TogglePicker(anchor)
    if picker and picker:IsShown() then picker:Hide() return end
    -- Routenwahl, Dungeon-Auswahl und Navi schließen einander: immer nur eines ist offen
    if ns.HideDungeonPicker then ns.HideDungeonPicker() end
    if ns.HideNavi then ns.HideNavi() end
    local player = S.Player()
    local entries = {}
    local route = ns.cdb.route and R.Get(ns.cdb.route)
    local back = ns.cdb.returnRoute and R.Get(ns.cdb.returnRoute)
    if R.IsBonus(route) and back then
        entries[#entries + 1] = { text = ns.F("Back to %s", R.DisplayName(back)), fn = function() R.EndBonus() end }
    end
    local trip = ns.Zones.Active()
    if trip then
        entries[#entries + 1] = { text = ns.F("Stop travel to %s", ns.Zones.Name(trip)), fn = function() ns.Zones.Stop() end }
    end
    entries[#entries + 1] = { text = ns.L["Automatic for your level"], fn = function() R.AutoSelect(true) end }
    entries[#entries + 1] = { text = (ns.db.routeKind == "dungeonroute" and ns.L["Dungeon routes: on"] or ns.L["Dungeon routes: off"]),
        gap = true,
        fn = function()
            ns.db.routeKind = ns.db.routeKind == "dungeonroute" and "route" or "dungeonroute"
            R.AutoSelect(true)
        end }
    -- nur Routen des gewählten Typs (Schalter "Dungeon-Routen" darüber, Optionen, Willkommensfenster): sonst
    -- stünde jede Route zweimal da, einmal ohne und einmal mit Dungeons. Kein Etikett je Zeile: der Schalter
    -- darüber sagt schon, welche Art gelistet ist
    local current = ns.cdb.route
    local kind = ns.db.routeKind == "dungeonroute" and "dungeonroute" or "route"
    local section = ns.F("Available at level %d", player.level)
    for _, r in ipairs(R.Candidates(player, kind)) do
        if r.hi >= player.level - 1 and r.lo <= player.level + 3 then
            entries[#entries + 1] = { text = r.n, current = current == r.id, section = section,
                fn = function() R.Load(r.id, true) end }
            section = nil
        end
    end
    ShowList(anchor, entries)
    picker.mode = "routes"
end
-- Die Listen hängen am Fenster: ist es versteckt, erst zeigen (im Kampf geht das nicht, dann keine Liste,
-- sonst wäre sie unsichtbar "offen")
local function PanelReady()
    if not panel then return false end
    if panel:IsShown() then return true end
    if InCombatLockdown() then return false end
    panel:Show()
    return true
end
-- Pause-Knopf: Symbol und Tooltip folgen dem Zustand, Pfeil und Panel zeichnen neu
function ns.ApplyPause()
    local b = panel and panel.buttonByKey and panel.buttonByKey.pause
    if b then
        local paused = ns.Paused()
        b:SetGlyph(paused and "play" or "pause")
        if b.SetActive then b:SetActive(paused) end
        b:SetTip(paused and ns.L["Resume guide"] or ns.L["Pause guide"],
            ns.L["No automation, arrow or map pins until you resume. Your progress still counts."])
    end
    if ns.ApplyArrow then ns.ApplyArrow() end
end

function ns.TogglePause()
    if not ns.cdb then return end
    ns.cdb.paused = not ns.cdb.paused
    ns.ApplyPause()
    ns.RequestUpdate()
end

ns.ToggleRoutePicker = function() if PanelReady() then TogglePicker(panel.listButton) end end
ns.HideRoutePicker = function() if picker then picker:Hide() end end

-------------------------------------------------------------------------------
-- Aufbau
-------------------------------------------------------------------------------
local function Build()
    panel = CreateFrame("Frame", "UltimaPanel", UIParent)
    panel:SetWidth(WIDTH)
    panel:SetScale(ns.db.window.scale or 1)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    -- Das Fenster selbst hat eine feste Größe: an ihm hängen die geschützten Spalten der Statusleiste, und
    -- ein Rahmen, an dem geschützte Knöpfe verankert sind, darf im Kampf weder Größe noch Lage ändern
    -- (ADDON_ACTION_BLOCKED bei SetHeight). Fläche und Schiene liegen deshalb auf einer eigenen Hülle,
    -- die frei mit dem Inhalt wächst.
    panel:SetHeight(FIXED_H)
    panel:SetFrameLevel(5)
    local body = CreateFrame("Frame", nil, panel)
    body:SetPoint("TOPLEFT")
    body:SetPoint("TOPRIGHT")
    body:SetHeight(FIXED_H)
    body:SetFrameLevel(4) -- unter dem Fenster, damit die Hülle keine Texte verdeckt
    panel.body = body
    panel.bodyH = FIXED_H
    ns.Round(body, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -2, 14)
    ns.Round(body, "round", TH.radius.panel, C.panel, "BACKGROUND", 0)
    -- Lichtkante oben (1 px, Weiß 6 %) statt Rahmen
    local edge = body:CreateTexture(nil, "BORDER")
    edge:SetTexture(ns.WHITE)
    edge:SetHeight(1)
    edge:SetPoint("TOPLEFT", TH.radius.panel, -1)
    edge:SetPoint("TOPRIGHT", -TH.radius.panel, -1)
    Paint(edge, TH.color.neutral, 0.06)
    -- Schiene: Haarlinie rechts der 22-px-Spalte, Striche und Glutmarke entstehen in RenderRail
    local railLine = Hairline(body, "BORDER")
    railLine:SetWidth(1)
    railLine:SetPoint("TOPLEFT", RAIL, 0)
    railLine:SetPoint("BOTTOMLEFT", RAIL, 0)
    panel.mark = body:CreateTexture(nil, "OVERLAY")
    panel.mark:SetTexture(ns.WHITE)
    panel.mark:SetSize(15, 3)
    Paint(panel.mark, A1)
    body:EnableMouse(true)
    body:RegisterForDrag("LeftButton")
    body:SetScript("OnDragStart", function()
        if not InCombatLockdown() and not ns.db.window.locked then
            panel.dragging = true
            panel:StartMoving()
        end
    end)
    -- Loslassen beendet nur ein Ziehen, das auch begonnen hat. Im Kampf ist das Fenster gesperrt:
    -- ein dort begonnener Ziehversuch darf nichts anfassen (ADDON_ACTION_BLOCKED StopMovingOrSizing).
    panel.StopDrag = function()
        if not panel.dragging then return end
        panel.dragging = nil
        panel:StopMovingOrSizing()
        local point, _, relPoint, x, y = panel:GetPoint()
        ns.db.window.point = { point, relPoint, x, y }
    end
    body:SetScript("OnDragStop", function()
        if not InCombatLockdown() then panel.StopDrag() end
    end)
    local p = ns.db.window.point
    if p then panel:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else panel:SetPoint("TOPRIGHT", UIParent, "RIGHT", -60, 280) end
    panel:SetMovable(true) -- gezogen wird an der Hülle (body), im Kampf und bei gesperrter Lage nicht

    -- Kopf: Routenname in Zahlengröße, darunter der Schritt; rechts "Stufe" klein und das Level als Zahl
    panel.title = Label(panel, SZ.figure, C.text, "Bold")
    panel.title:SetPoint("TOPLEFT", LEFT, -12)
    panel.title:SetWordWrap(false)
    panel.sub = Label(panel, SZ.small, C.text2, "Medium")
    panel.sub:SetPoint("TOPLEFT", LEFT, -46)
    panel.levelText = Label(panel, SZ.figure, C.text, "Bold")
    panel.levelText:SetJustifyH("RIGHT")
    panel.levelText:SetPoint("TOPRIGHT", -RIGHT, -12)
    panel.levelLabel = Label(panel, SZ.small, C.text3, "Medium")
    panel.levelLabel:SetJustifyH("RIGHT")
    panel.levelLabel:SetPoint("TOPRIGHT", -RIGHT, -46)
    panel.levelLabel:SetText(ns.L["Level"])

    -- XP: 4-px-Balken, Spur in der Linienfarbe, Füllung hell, Erholt in der Farbe des Spiels
    panel.xp = Hairline(panel, "BORDER")
    panel.xp:SetHeight(4)
    panel.xp:SetPoint("TOPLEFT", LEFT, -70)
    panel.xp:SetPoint("TOPRIGHT", -RIGHT, -70)
    panel.rest = panel:CreateTexture(nil, "ARTWORK", nil, 1)
    panel.rest:SetTexture(ns.WHITE)
    panel.rest:SetHeight(4)
    panel.rest:SetPoint("TOPLEFT", panel.xp, "TOPLEFT")
    Paint(panel.rest, C.rest, 0.5)
    panel.xpFill = panel:CreateTexture(nil, "ARTWORK", nil, 2)
    panel.xpFill:SetTexture(ns.WHITE)
    panel.xpFill:SetHeight(4)
    panel.xpFill:SetPoint("TOPLEFT", panel.xp, "TOPLEFT")
    Paint(panel.xpFill, C.text)
    panel.xpLeft = Label(panel, SZ.small, C.text2, "Medium")
    panel.xpLeft:SetPoint("TOPLEFT", panel.xp, "BOTTOMLEFT", 0, -6)
    panel.xpRight = Label(panel, SZ.small, C.text2, "Medium")
    panel.xpRight:SetPoint("TOPRIGHT", panel.xp, "BOTTOMRIGHT", 0, -6)
    panel.xpRight:SetJustifyH("RIGHT")
    -- Haarlinie über der Statusleiste
    local statusRule = Hairline(panel, "BORDER")
    statusRule:SetHeight(1)
    statusRule:SetPoint("TOPLEFT", LEFT, TILE_Y + 8)
    statusRule:SetPoint("TOPRIGHT", -RIGHT, TILE_Y + 8)

    -- Reise
    panel.travel = CreateFrame("Frame", nil, panel)
    panel.travelLabel = Label(panel.travel, SZ.small, C.text3, "Medium")
    panel.travelLabel:SetText(ns.L["TRAVEL"])
    panel.travel:Hide()

    -- Jetzt: ohne Karte, die Haarlinie darüber trennt
    panel.hero = CreateFrame("Frame", nil, panel)
    panel.heroLabel = Label(panel.hero, SZ.small, C.text3, "Medium")
    panel.heroLabel:SetText(ns.L["NOW"])
    -- Überschrift der Nebenbei-Schritte ("erledigt mit"): unter dem Hauptschritt, gedämpft wie "Jetzt"
    panel.withLabel = Label(panel.hero, SZ.small, C.text3, "Medium")
    panel.withLabel:SetText(ns.L["ALONG THE WAY"])
    panel.withLabel:Hide()
    panel.rows = rows
    panel.heroFade = ns.FadeIn(panel.hero, TH.motion.base)

    panel.tip = Label(panel, SZ.small, C.text2, "Medium")
    panel.tip:SetWidth(CW)
    panel.tip:SetWordWrap(true)
    if panel.tip.SetMaxLines then panel.tip:SetMaxLines(TIP_LINES) end
    panel.tipHit = CreateFrame("Frame", nil, panel)
    panel.tipHit:EnableMouse(true)
    panel.tipHit:SetScript("OnEnter", function(self)
        if not self.full then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.full, C.text2[1], C.text2[2], C.text2[3], 1, true)
        GameTooltip:Show()
    end)
    panel.tipHit:SetScript("OnLeave", GameTooltip_Hide)
    panel.tipHit:Hide()
    panel.alert = Label(panel, SZ.small, C.text2, "Medium")
    panel.alert:Hide()
    BuildTiles()
    BuildHearth()
    panel.nextLabel = Label(panel, SZ.small, C.text3, "Medium")
    panel.nextLabel:SetText(ns.L["NEXT"])
    panel.nextText = Label(panel, SZ.body, C.text2, "Medium")
    panel.nextText:SetWidth(CW)
    panel.nextText:SetWordWrap(true)

    -- Werkzeugleiste unten (Knöpfe als Kacheln, siehe ns.PANEL_BUTTONS)
    -- Werkzeugleiste: eine Schale unten im Fenster, die Knöpfe als Kacheln in Gruppen nach Zweck
    panel.buttons = CreateFrame("Frame", nil, panel)
    panel.buttons:SetSize(CW + 2 * TRAY_INSET, TRAY_H)
    ns.Round(panel.buttons, "round", TH.radius.panel, C.card, "BACKGROUND")
    -- In der Pause ist die Schrittliste ausgeblendet: Zurück und Überspringen träfen einen unsichtbaren Schritt
    local function PausedNotice()
        if not ns.Paused() then return false end
        print(ns.PREFIX .. ns.L["Paused. No automation, arrow or map pins until you resume."])
        return true
    end
    local actions = {
        back = function() if ns.view and not PausedNotice() then R.Back(ns.view) ns.RequestUpdate() end end,
        skip = function()
            local view = ns.view
            if not (view and view.main) or PausedNotice() then return end
            -- Nachholen läuft: die wartende Abgabe zurückstellen statt sie zu überspringen (Audit 2026-11-23)
            if view.catchup and view.catchup.q then R.Postpone(view.main, view.catchup.q) else R.Skip(view.main) end
            ns.RequestUpdate()
        end,
        route = function(self) TogglePicker(self) end,
        dungeon = function() ns.ToggleDungeonPicker() end,
        navi = function() ns.ToggleNavi() end,
        options = function() ns.ToggleOptions() end,
        pause = function() ns.TogglePause() end,
        fold = function(self)
            ns.db.window.collapsed = not ns.db.window.collapsed
            self:SetGlyph(ns.db.window.collapsed and "plus" or "minus")
            ns.Guard("Panel", Render)
        end,
    }
    panel.buttonByKey = {}
    local x, lastGroup = TRAY_PAD, nil
    for _, spec in ipairs(ns.PANEL_BUTTONS) do
        local b = ns.IconButton(panel.buttons, spec.glyph, BUTTON)
        b:SetTip(ns.L[spec.name], ns.L[spec.desc])
        b:SetScript("OnClick", actions[spec.key])
        b:ClearAllPoints()
        if spec.group == "view" then
            -- Einklappen gehört zur Ansicht: ganz rechts, abgesetzt
            b:SetPoint("RIGHT", panel.buttons, "RIGHT", -TRAY_PAD, 0)
        else
            if lastGroup and lastGroup ~= spec.group then x = x + GROUP_GAP - BUTTON_GAP end
            b:SetPoint("LEFT", panel.buttons, "LEFT", x, 0)
            x = x + BUTTON + BUTTON_GAP
            lastGroup = spec.group
        end
        panel.buttonByKey[spec.key] = b
    end
    panel.listButton = panel.buttonByKey.route
    panel.buttonByKey.fold:SetGlyph(ns.db.window.collapsed and "plus" or "minus")
    ns.ApplyPause()

    -- Kampf: abdunkeln; Schiene und Zahlen bleiben ruhig stehen
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    -- XP-Gewinne messen die XP-Rate für die XP-Zeile
    panel:RegisterEvent("PLAYER_XP_UPDATE")
    panel:RegisterEvent("PLAYER_LEVEL_UP")
    panel:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_XP_UPDATE" or event == "PLAYER_LEVEL_UP" then
            local xp, max = S.XP()
            ns.XPRate.Update(GetTime(), xp, max, S.Level())
            ns.RequestUpdate()
            return
        end
        panel.inCombat = event == "PLAYER_REGEN_DISABLED"
        -- im Kampf verlangtes Ein-/Ausblenden jetzt nachholen
        if not panel.inCombat and panel.toggleAfterCombat then
            panel.toggleAfterCombat = false
            panel:SetShown(not panel:IsShown())
        end
        -- Kampfbeginn mitten im Ziehen: jetzt noch beenden, einen Moment später ist das Fenster gesperrt
        if panel.inCombat then panel.StopDrag() end
        ns.ApplyPanelAlpha()
    end)

    -- Balken und Glutmarke gleiten weich (Slide, hängt sich nach Ankunft ab); der Inhalt wird bei jeder
    -- Auswertung (VIEW) neu gezeichnet
    StartSlide()
    ns.panel = panel
    -- nach dem Verstecken zeigt das Fenster gleich den aktuellen Stand (versteckt zeichnet es nicht)
    panel:HookScript("OnShow", function() ns.Guard("Panel", Render) end)
    Render()
end

ns.On("READY", Build)
-- Routen-Daten nicht geladen: kein VIEW folgt, darum den leeren Zustand mit Grund neu zeichnen
ns.On("ROUTE_ERROR", function() if panel then ns.Guard("Panel", Render) end end)

function ns.TogglePanel()
    if not panel then return end
    if InCombatLockdown() then
        -- zweimal im Kampf gedrückt hebt sich auf
        panel.toggleAfterCombat = not panel.toggleAfterCombat
        if panel.toggleAfterCombat then
            print(ns.PREFIX .. ns.L["The window will be shown or hidden after combat."])
        else
            print(ns.PREFIX .. ns.L["Window change after combat cancelled."])
        end
        return
    end
    panel.toggleAfterCombat = false
    panel:SetShown(not panel:IsShown())
end
