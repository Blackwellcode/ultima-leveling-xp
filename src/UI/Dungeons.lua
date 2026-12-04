-- Dungeon-Vorbereitung: eigenes Fenster mit einer Kachel je Dungeon. Kachel: Ladebildschirm des Dungeons aus
-- dem Spiel-Client, Name, Mindestlevel der Quests, Fortschritt (erledigt, im Questlog). Drei Abschnitte:
-- jetzt möglich, "lohnt kaum noch" (alle offenen Quests grau) und "braucht ein höheres Level", je nach
-- Mindestlevel sortiert, Erledigtes ans Ende. Klick startet die Vorbereitung.
-- Hausstil Blackwellcode: Graphit, Haarlinien, die Glutmarke nur auf der laufenden Vorbereitung.
-- Schließt bei Klick daneben, mit Escape und mit dem Tor-Knopf.
local _, ns = ...
local R, S, T = ns.Runner, ns.State, ns.Text
local C, A1 = ns.COLORS, ns.ACCENT
local TH = ns.Theme
local SZ = TH.size
local L = ns.L

local COLS, TILE_W, IMG_H, GAP, PAD = 3, 176, 88, 12, 16
local TILE_H = IMG_H + 64
local WIDTH = PAD * 2 + COLS * TILE_W + (COLS - 1) * GAP
local INNER_W = WIDTH - PAD * 2
local HEAD_H = 84
local SECTION_H = 30
local MAX_VIEW_H = 2 * SECTION_H + 3 * TILE_H + 2 * GAP -- etwa drei Kachelreihen sichtbar, der Rest scrollt
local WHEEL_STEP = 60

-------------------------------------------------------------------------------
-- Bilder: Ladebildschirme aus dem Client als Datei-ID (Community-Listfile wowdev/wow-listfile, Stand
-- 2026-11-25). Klassische Bilder 4:3, die Forever-eigenen (Camelot160, Expansion0) breit (etwa 16:9, aus den
-- Ausschnitten von ForeverDungeonJournal abgeleitet). Schlüssel ist der englische Name aus der Routen-ID,
-- damit übersetzte Routennamen nichts ändern. Fehlt ein Bild, zeichnet die Kachel eine eigene Fläche.
-------------------------------------------------------------------------------
local CLASSIC, WIDE = 4 / 3, 16 / 9
local ART = {
    ["Hall of Thanes"] = { 7963781, WIDE },          -- LoadScreen_Camelot_OldIronforge
    ["Ruins of Lordaeron"] = { 7963782, WIDE },      -- LoadScreen_Camelot_RuinsofLordaeron
    ["Excavation Site: Wetlands"] = { 7963777, WIDE }, -- LoadScreen_Camelot_Excavation
    ["City of Dalaran"] = { 7963775, WIDE },         -- LoadScreen_Camelot_Dalaran
    ["The Drowned City"] = { 7963741, WIDE },        -- Loadscreen_TheDrownedCity
    ["Krol'dok Stronghold"] = { 7963780, WIDE },     -- Loadscreen_KroldokStronghold
    ["Ragefire Chasm"] = { 131862, CLASSIC },
    ["Wailing Caverns"] = { 131882, CLASSIC },
    ["The Deadmines"] = { 131833, CLASSIC },
    ["Shadowfang Keep"] = { 131869, CLASSIC },
    ["Blackfathom Deeps"] = { 131823, CLASSIC },
    ["The Stockade"] = { 131870, CLASSIC },          -- LoadScreenStormwindStockade
    ["Gnomeregan"] = { 131841, CLASSIC },
    ["Razorfen Kraul"] = { 131865, CLASSIC },
    ["Scarlet Monastery"] = { 131852, CLASSIC },     -- LoadScreenMonastery
    ["Razorfen Downs"] = { 131864, CLASSIC },
    ["Uldaman"] = { 131876, CLASSIC },
    ["Zul'Farrak"] = { 131885, CLASSIC },
    ["Maraudon"] = { 131850, CLASSIC },
    ["Sunken Temple"] = { 131872, CLASSIC },
    ["Blackrock Depths"] = { 131824, CLASSIC },
    ["Lower Blackrock Spire"] = { 131825, CLASSIC }, -- LoadScreenBlackrockSpire
    ["Upper Blackrock Spire"] = { 131825, CLASSIC },
    ["Scholomance"] = { 131868, CLASSIC },
    ["Stratholme"] = { 131871, CLASSIC },            -- LoadScreenStrathome
    ["Dire Maul (East)"] = { 131835, CLASSIC },
    ["Dire Maul (West)"] = { 131835, CLASSIC },
    ["Dire Maul (North)"] = { 131835, CLASSIC },
}
ns.DUNGEON_ART = ART

-- "A:dungeonquests:03. The Deadmines" -> "The Deadmines" (englisch, auch im übersetzten Client)
local function ArtKey(route)
    local name = route.id:match(":dungeonquests:(.+)$") or route.n
    name = name:gsub("~%d+$", "")
    return (name:gsub("^%d+%a?%.?%s+", ""))
end
ns.DungeonArtKey = ArtKey

-- Ausschnitt: senkrecht das Motiv ohne Spiel-Logo oben und ohne Ladebalken-Leiste unten (gemessen an
-- Screenshots im Spiel, 2026-11-29), waagerecht mittig so breit, dass das Seitenverhältnis der Kachel stimmt
local BAND = { [CLASSIC] = { 0.27, 0.66 }, [WIDE] = { 0.08, 0.72 } }
local function Crop(tex, aspect)
    local band = BAND[aspect] or { 0, 1 }
    local h = band[2] - band[1]
    local w = math.min(1, h * (TILE_W / IMG_H) / aspect)
    tex:SetTexCoord(0.5 - w / 2, 0.5 + w / 2, band[1], band[2])
end

-- Bild setzen. Die eigene Fläche mit Tor-Symbol liegt immer darunter: lädt der Client ein Bild nicht (ohne
-- Fehlermeldung möglich), bleibt sie sichtbar statt einer leeren Stelle. Meldet SetTexture ausdrücklich false,
-- zählt das Bild als fehlend (/ultima debug).
local artState = {} -- [Schlüssel] = "ok" | "missing" | "none" (für /ultima debug)
local function SetArt(tile, key)
    if tile.artKey == key then return end -- schon gesetzt (das Fenster zeichnet bei jeder Auswertung neu)
    tile.artKey = key
    local art = ART[key]
    local ok = false
    if art then
        ok = tile.image:SetTexture(art[1]) ~= false
        if ok then Crop(tile.image, art[2]) end
    end
    artState[key] = art and (ok and "ok" or "missing") or "none"
    tile.image:SetShown(ok)
end

-- Bericht für /ultima debug: welche Bilder gesetzt wurden (erst nach dem ersten Öffnen bekannt)
function ns.DungeonArtReport()
    local okList, missing, none = 0, {}, {}
    for key, state in pairs(artState) do
        if state == "ok" then okList = okList + 1
        elseif state == "missing" then missing[#missing + 1] = key
        else none[#none + 1] = key end
    end
    if okList == 0 and #missing == 0 and #none == 0 then return "-" end
    table.sort(missing)
    table.sort(none)
    return ("%d ok, missing: %s, no art: %s"):format(okList, #missing > 0 and table.concat(missing, ", ") or "-",
        #none > 0 and table.concat(none, ", ") or "-")
end

-------------------------------------------------------------------------------
-- Bausteine
-------------------------------------------------------------------------------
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
    if t.SetSnapToPixelGrid then
        t:SetSnapToPixelGrid(false)
        t:SetTexelSnappingBias(0)
    end
    return t
end

local function Label(parent, size, color, weight)
    return ns.Label(parent, size, color, "OVERLAY", weight)
end

local MARK_DONE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "
local MARK_LOG = "> "
local MARK_LOW = "! "
local MARK_OPEN = "- "

-- Farbe und Zeichen einer Dungeon-Quest im Tooltip (ns.DungeonQuestState für die Tests)
local function DungeonQuestState(q, player)
    if S.TurnedIn(q.q) then return C.warn, MARK_DONE end
    if S.OnQuest(q.q) then return C.ok, MARK_LOG end
    if q.a.lv and q.a.lv > player.level then return C.bad, MARK_LOW end
    return C.text, MARK_OPEN
end
ns.DungeonQuestState = DungeonQuestState

-- Tooltip einer Kachel: Level der Quests, jede Quest mit ihrem Mindestlevel, Zustand als Farbe
local function FillTooltip(tooltip, d)
    tooltip:SetText(d.name, 1, 1, 1, 1, true)
    local player = S.Player()
    if d.minLevel then
        tooltip:AddLine(ns.F("From level %d", d.minLevel), C.text2[1], C.text2[2], C.text2[3], true)
        if d.maxLevel and d.maxLevel > d.minLevel then
            tooltip:AddLine(ns.F("All quests from level %d", d.maxLevel), C.text2[1], C.text2[2], C.text2[3], true)
        end
    else
        tooltip:AddLine(L["Level unknown"], C.text2[1], C.text2[2], C.text2[3], true)
    end
    tooltip:AddLine(ns.F("%d of %d done", d.done, d.total), C.text2[1], C.text2[2], C.text2[3], true)
    if d.grey then
        tooltip:AddLine(L["Grey quests: little XP at your level."], C.text3[1], C.text3[2], C.text3[3], true)
    end
    if d.active > 0 then
        tooltip:AddLine(ns.F("%d in your quest log", d.active), C.text2[1], C.text2[2], C.text2[3], true)
    end
    tooltip:AddLine(" ")
    -- Zustand je Quest als Farbe plus Zeichen davor (Bericht 2026-12-04: Grau für erledigt war von offenen
    -- Quests kaum zu unterscheiden): gelb mit Haken erledigt, grün im Questlog, rot Level zu niedrig, weiß offen
    for _, q in ipairs(R.DungeonQuests(d.route, player)) do
        local c, mark = DungeonQuestState(q, player)
        local name = T.QuestName(q.a)
        local line = q.a.lv and ns.F("%s (level %d)", name, q.a.lv) or name
        tooltip:AddLine(mark .. line, c[1], c[2], c[3], true)
    end
    tooltip:AddLine(L["Yellow: done. Green: in your quest log. Red: your level is too low. White: still open."],
        C.text2[1], C.text2[2], C.text2[3], true)
    if d.current then
        tooltip:AddLine(L["Running now."], C.text[1], C.text[2], C.text[3], true)
    elseif d.locked then
        tooltip:AddLine(ns.F("Reach level %d to start.", d.openLevel), C.warn[1], C.warn[2], C.warn[3], true)
    else
        tooltip:AddLine(L["Click to start."], C.text[1], C.text[2], C.text[3], true)
    end
end

-- Eine Kachel: Bild oben (Glutmarke unten am Bild, wenn diese Vorbereitung läuft), darunter Name,
-- Mindestlevel links, erledigt/gesamt rechts, ein 4-px-Balken (erledigt hell, im Questlog halb)
local function NewTile(parent)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetSize(TILE_W, TILE_H)
    -- Hover-Fläche innerhalb der Kachel: der Scrollbereich schnitte einen Überstand an den Rändern ab
    tile.hover = Solid(tile, "BACKGROUND")
    tile.hover:SetPoint("TOPLEFT", 0, 0)
    tile.hover:SetPoint("BOTTOMRIGHT", 0, 0)
    Paint(tile.hover, C.card)
    tile.hover:Hide()
    tile.fallback = Solid(tile, "BORDER")
    tile.fallback:SetPoint("TOPLEFT")
    tile.fallback:SetSize(TILE_W, IMG_H)
    Paint(tile.fallback, C.card)
    tile.fallbackGlyph = tile:CreateTexture(nil, "BORDER", nil, 1)
    tile.fallbackGlyph:SetTexture(ns.TEX .. "ulx-glyph-dungeon")
    tile.fallbackGlyph:SetSize(32, 32)
    tile.fallbackGlyph:SetPoint("CENTER", tile.fallback, "CENTER")
    Paint(tile.fallbackGlyph, C.text3)
    tile.image = tile:CreateTexture(nil, "ARTWORK")
    tile.image:SetPoint("TOPLEFT")
    tile.image:SetSize(TILE_W, IMG_H)
    -- Rahmen des Bildes: Haarlinie unten trennt Bild und Text
    tile.rule = Solid(tile, "OVERLAY")
    tile.rule:SetHeight(1)
    tile.rule:SetPoint("TOPLEFT", 0, -IMG_H)
    tile.rule:SetPoint("TOPRIGHT", 0, -IMG_H)
    Paint(tile.rule, C.cardBorder)
    -- Glutmarke: die laufende Vorbereitung
    tile.ember = Solid(tile, "OVERLAY", 1)
    tile.ember:SetHeight(3)
    tile.ember:SetPoint("BOTTOMLEFT", tile.image, "BOTTOMLEFT", 0, 0)
    tile.ember:SetPoint("BOTTOMRIGHT", tile.image, "BOTTOMRIGHT", 0, 0)
    Paint(tile.ember, A1)
    tile.ember:Hide()
    tile.check = tile:CreateTexture(nil, "OVERLAY")
    tile.check:SetTexture(ns.TEX .. "ulx-glyph-check")
    tile.check:SetSize(14, 14)
    tile.check:SetPoint("TOPRIGHT", tile, "TOPRIGHT", 0, -IMG_H - 33) -- in der Zeile der Zahl, rechts davon
    Paint(tile.check, C.ok)
    tile.check:Hide()

    tile.name = Label(tile, SZ.heading, C.text, "Bold")
    tile.name:SetPoint("TOPLEFT", 0, -IMG_H - 10)
    tile.level = Label(tile, SZ.small, C.text2, "Medium")
    tile.level:SetPoint("TOPLEFT", 0, -IMG_H - 34)
    tile.count = Label(tile, SZ.small, C.text, "Bold")
    tile.count:SetJustifyH("RIGHT")
    tile.count:SetPoint("TOPRIGHT", 0, -IMG_H - 34)
    tile.track = Solid(tile, "ARTWORK")
    tile.track:SetHeight(4)
    tile.track:SetPoint("TOPLEFT", 0, -IMG_H - 54)
    tile.track:SetPoint("TOPRIGHT", 0, -IMG_H - 54)
    Paint(tile.track, C.cardBorder)
    tile.active = Solid(tile, "ARTWORK", 1)
    tile.active:SetHeight(4)
    tile.active:SetPoint("TOPLEFT", tile.track, "TOPLEFT")
    Paint(tile.active, C.text, 0.4)
    tile.fill = Solid(tile, "ARTWORK", 2)
    tile.fill:SetHeight(4)
    tile.fill:SetPoint("TOPLEFT", tile.track, "TOPLEFT")
    Paint(tile.fill, C.text)

    tile:SetScript("OnEnter", function(self)
        self.hover:Show()
        self.tipShown = true
        if not self.data then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.Guard("Dungeons", FillTooltip, GameTooltip, self.data)
        GameTooltip:Show()
    end)
    tile:SetScript("OnLeave", function(self)
        self.hover:Hide()
        self.tipShown = nil
        if GameTooltip_Hide then GameTooltip_Hide() end
    end)
    tile:SetScript("OnClick", function(self)
        local d = self.data
        if not d or d.locked then return end
        frame:Hide()
        if not d.current then
            R.StartBonus(d.route.id)
            print(ns.PREFIX .. ns.F("Dungeon quests for %s started. Your route continues afterwards.", d.name))
        end
        ns.RequestUpdate()
    end)
    return tile
end

local function Bar(tile, share, activeShare)
    tile.fill:SetWidth(math.max(1, TILE_W * share))
    tile.fill:SetShown(share > 0)
    tile.active:SetWidth(math.max(1, TILE_W * math.min(1, share + activeShare)))
    tile.active:SetShown(activeShare > 0)
end

local function RenderTile(tile, d)
    tile.data = d
    SetArt(tile, ArtKey(d.route))
    local finished = d.done >= d.total
    -- gesperrt: Bild entsättigt und abgedunkelt, Texte gedämpft; erledigt: abgedunkelt, Häkchen. Abdunkeln über
    -- die Farbe, nicht die Deckkraft: sonst schiene die Ersatzfläche darunter durch.
    if tile.image.SetDesaturated then tile.image:SetDesaturated(d.locked and true or false) end
    local shade = d.locked and 0.4 or ((finished or d.grey) and 0.6 or 1)
    tile.image:SetVertexColor(shade, shade, shade, 1)
    tile.fallbackGlyph:SetAlpha(d.locked and 0.45 or 1)
    tile.name:SetText(d.name)
    ns.Fit(tile.name, TILE_W, 11)
    Paint(tile.name, (d.locked or finished or d.grey) and C.text3 or C.text)
    -- Level: ab wann die nächste noch nicht angenommene Quest geht; ist alles angenommen, das Einstiegslevel
    local level = d.openLevel or d.minLevel
    if level then
        tile.level:SetText(ns.F("From level %d", level))
    else
        tile.level:SetText(L["Level unknown"])
    end
    tile.count:SetText(ns.F("%d/%d", d.done, d.total))
    local countW = ns.TextWidth(tile.count) + 8
    ns.Fit(tile.level, TILE_W - countW - (finished and 18 or 0), 10)
    Paint(tile.level, d.locked and C.warn or C.text2)
    tile.count:ClearAllPoints()
    tile.count:SetPoint("TOPRIGHT", tile, "TOPRIGHT", finished and -18 or 0, -IMG_H - 34)
    tile.check:SetShown(finished)
    Bar(tile, d.total > 0 and d.done / d.total or 0, d.total > 0 and d.active / d.total or 0)
    tile.ember:SetShown(d.current and true or false)
    -- Maus steht auf der Kachel: Tooltip mit dem neuen Stand füllen (statt ihn zu schließen)
    if tile.tipShown and GameTooltip:IsOwned(tile) then
        GameTooltip:ClearLines()
        ns.Guard("Dungeons", FillTooltip, GameTooltip, d)
        GameTooltip:Show()
    end
end

-------------------------------------------------------------------------------
-- Inhalt: Abschnitte und Kacheln, scrollbar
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

-- Erledigte Dungeons (alle Quests abgegeben) ans Ende ihres Abschnitts, sonst nach Level
local function SortByLevel(a, b)
    local fa, fb = a.done >= a.total, b.done >= b.total
    if fa ~= fb then return fb end
    local la, lb = a.openLevel or a.minLevel or 999, b.openLevel or b.minLevel or 999
    if la ~= lb then return la < lb end
    if a.order ~= b.order then return a.order < b.order end
    return a.name < b.name
end

local function UpdateThumb()
    local scroll = frame.scroll
    local viewH, contentH = frame.viewH or 0, frame.contentH or 0
    local max = math.max(0, contentH - viewH)
    frame.thumbTrack:SetShown(max > 0)
    frame.thumb:SetShown(max > 0)
    if max <= 0 then return end
    local offset = scroll:GetVerticalScroll() or 0
    local thumbH = math.max(24, viewH * viewH / contentH)
    local y = (viewH - thumbH) * (offset / max)
    frame.thumb:SetHeight(thumbH)
    frame.thumb:ClearAllPoints()
    frame.thumb:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -HEAD_H - y)
end

local function ScrollBy(delta)
    local scroll = frame.scroll
    local max = math.max(0, (frame.contentH or 0) - (frame.viewH or 0))
    local offset = (scroll:GetVerticalScroll() or 0) - delta * WHEEL_STEP
    scroll:SetVerticalScroll(math.max(0, math.min(max, offset)))
    UpdateThumb()
end

-- force: immer neu zeichnen (Öffnen). Sonst nur, wenn sich etwas Sichtbares geändert hat: Level, laufende
-- Route, Rückweg, je Dungeon erledigt/im Log/gesperrt. Das Fenster bekommt jede Auswertung (etwa 1/s).
local function Render(force)
    local player = S.Player()
    local current = ns.cdb and ns.cdb.route
    local list = R.DungeonList(player)
    local parts = { player.level, tostring(current), tostring(ns.cdb and ns.cdb.returnRoute), ns.LANG }
    for _, d in ipairs(list) do
        parts[#parts + 1] = d.route.id .. ":" .. d.done .. ":" .. d.active .. ":" .. tostring(d.locked) .. ":" .. tostring(d.grey)
    end
    local signature = table.concat(parts, "|")
    if not force and signature == frame.signature then return end
    frame.signature = signature
    local now, grey, later = {}, {}, {}
    for _, d in ipairs(list) do
        d.current = current == d.route.id
        if d.locked then later[#later + 1] = d
        elseif d.grey then grey[#grey + 1] = d
        else now[#now + 1] = d end
    end
    table.sort(now, SortByLevel)
    table.sort(grey, SortByLevel)
    table.sort(later, SortByLevel)

    -- Kopf: Rückweg, wenn gerade eine Zusatz-Route läuft
    local route = current and R.Get(current)
    local back = ns.cdb and ns.cdb.returnRoute and R.Get(ns.cdb.returnRoute)
    if R.IsBonus(route) and back then
        frame.back:SetLabel(ns.F("Back to %s", R.DisplayName(back)))
        frame.back:Show()
        ns.Fit(frame.title, INNER_W - frame.back:GetWidth() - 12, 14)
    else
        frame.back:Hide()
        ns.Fit(frame.title, INNER_W, 14)
    end

    frame.empty:SetShown(#list == 0)

    local y, used, sectionCount = 0, 0, 0
    local function Place(group, title)
        if #group == 0 then return end
        sectionCount = sectionCount + 1
        Section(sectionCount, y, title)
        y = y - SECTION_H
        for i, d in ipairs(group) do
            used = used + 1
            local tile = frame.tiles[used]
            if not tile then
                tile = NewTile(frame.content)
                frame.tiles[used] = tile
            end
            local col = (i - 1) % COLS
            local row = math.floor((i - 1) / COLS)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", frame.content, "TOPLEFT", col * (TILE_W + GAP), y - row * (TILE_H + GAP))
            RenderTile(tile, d)
            tile:Show()
        end
        local rows = math.ceil(#group / COLS)
        y = y - rows * TILE_H - (rows - 1) * GAP - GAP
    end
    Place(now, ns.F("Available at level %d", player.level))
    Place(grey, ns.F("Hardly worth it at level %d", player.level))
    Place(later, L["Needs a higher level"])
    -- übrige Kacheln und Abschnitte aus dem Vorrat ausblenden (die genutzten bleiben ohne Flackern stehen)
    for i = used + 1, #frame.tiles do frame.tiles[i]:Hide() end
    for i = sectionCount + 1, #frame.sections do
        frame.sections[i].label:Hide()
        frame.sections[i].rule:Hide()
    end

    local contentH = math.max(-y, 40)
    frame.contentH = contentH
    -- sichtbarer Teil: höchstens drei Reihen und nie höher als der Bildschirm (kleine Auflösung, große Skalierung)
    local maxView = MAX_VIEW_H
    local screenH = UIParent:GetHeight()
    if screenH then
        local units = screenH * (UIParent:GetEffectiveScale() or 1) / (frame:GetEffectiveScale() or 1)
        maxView = math.max(TILE_H, math.min(maxView, units - HEAD_H - PAD - 4 * PAD))
    end
    frame.viewH = math.min(contentH, maxView)
    frame.content:SetSize(INNER_W, contentH)
    frame.scroll:SetSize(INNER_W, frame.viewH)
    frame:SetSize(WIDTH, HEAD_H + frame.viewH + PAD)
    frame.thumbTrack:SetHeight(frame.viewH)
    ScrollBy(0)
end

-------------------------------------------------------------------------------
-- Fenster
-------------------------------------------------------------------------------
local function Build()
    frame = CreateFrame("Frame", "UltimaDungeonPicker", UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    ns.Round(frame, "shadow", 24, { 0, 0, 0, 0.6 }, "BACKGROUND", -1, 14)
    ns.Round(frame, "round", TH.radius.panel, C.panel, "BACKGROUND")
    local edge = Solid(frame, "BORDER")
    edge:SetHeight(1)
    edge:SetPoint("TOPLEFT", TH.radius.panel, -1)
    edge:SetPoint("TOPRIGHT", -TH.radius.panel, -1)
    Paint(edge, TH.color.neutral, 0.06)

    frame.title = Label(frame, SZ.figure, C.text, "Bold")
    frame.title:SetPoint("TOPLEFT", PAD, -14)
    frame.title:SetText(L["Prepare a dungeon"])
    frame.sub = Label(frame, SZ.small, C.text2, "Medium")
    frame.sub:SetPoint("TOPLEFT", PAD, -48)
    frame.sub:SetText(L["Collect every quest for one dungeon, then back to your route."])
    frame.back = ns.TextButton(frame, "", "secondary", "return")
    frame.back:SetPoint("TOPRIGHT", -PAD, -14)
    frame.back:SetScript("OnClick", function()
        frame:Hide()
        R.EndBonus()
        ns.RequestUpdate()
    end)
    frame.back:Hide()
    ns.Fit(frame.title, INNER_W, 14)
    ns.Fit(frame.sub, INNER_W, 10)

    frame.scroll = CreateFrame("ScrollFrame", nil, frame)
    frame.scroll:SetPoint("TOPLEFT", PAD, -HEAD_H)
    frame.content = CreateFrame("Frame", nil, frame.scroll)
    frame.scroll:SetScrollChild(frame.content)
    frame.scroll:EnableMouseWheel(true)
    frame.scroll:SetScript("OnMouseWheel", function(_, delta) ScrollBy(delta) end)
    frame.thumbTrack = Solid(frame, "BORDER")
    frame.thumbTrack:SetWidth(1)
    frame.thumbTrack:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -HEAD_H)
    Paint(frame.thumbTrack, C.cardBorder)
    frame.thumb = Solid(frame, "ARTWORK")
    frame.thumb:SetWidth(3)
    Paint(frame.thumb, C.text3)

    frame.empty = Label(frame.content, SZ.body, C.text2, "Medium")
    frame.empty:SetPoint("TOPLEFT", 0, -8)
    frame.empty:SetText(L["No dungeon quests for your faction."])
    ns.Fit(frame.empty, INNER_W, 10)
    frame.empty:Hide()

    frame.tiles, frame.sections = {}, {}
    ns.CloseOnClickOutside(frame, function()
        return { ns.panel and ns.panel.buttonByKey and ns.panel.buttonByKey.dungeon }
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "UltimaDungeonPicker") end -- Escape schließt
    frame.Render = function(force) ns.Guard("Dungeons", Render, force) end
end

-- Neben das Ultima-Fenster, auf die Seite mit mehr Platz, oben bündig mit ihm. Reicht der Platz nach unten
-- nicht (Fenster in der unteren Bildschirmhälfte), rückt die Auswahl nach oben, bis sie ganz zu sehen ist.
-- Ohne sichtbares Fenster in die Bildschirmmitte.
local MARGIN = 8
local function Place()
    frame:SetScale(ns.db and ns.db.window and ns.db.window.scale or 1)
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

function ns.ToggleDungeonPicker()
    if not frame then Build() end
    if frame:IsShown() then frame:Hide() return end
    if ns.HideRoutePicker then ns.HideRoutePicker() end
    if ns.HideNavi then ns.HideNavi() end
    frame:SetScale(ns.db and ns.db.window and ns.db.window.scale or 1)
    frame.Render(true) -- erst die Größe, dann die Lage (sie hängt von der Höhe ab)
    Place()
    frame:Show()
end

function ns.HideDungeonPicker()
    if frame then frame:Hide() end
end

-- Offenes Fenster folgt dem Spielstand (Quest angenommen, Level aufgestiegen)
ns.On("VIEW", function()
    if frame and frame:IsShown() then frame.Render() end
end)
