-- Eigene Anzeigetexte je Handlung in der Oberflächen-Sprache (ns.L), mit Namen aus dem Spiel.
-- Hinweistexte aus den Daten tragen Marken wie {enemy:Name}; Render() faerbt sie ein.
-- NPC-Namen aus den Daten sind englisch; ns.npcNames (Sprach-Addon) übersetzt sie in die Client-Sprache.
local _, ns = ...
local T = {}
ns.Text = T
local S = ns.State
local L = ns.L

-- NPC-Name in der Sprache des Clients (so wie er im Spiel über dem Kopf steht)
function ns.NPC(name)
    return ns.npcNames and ns.npcNames[name] or name
end

-- Hausstil: Namen (Person, Quest, Gegenstand, Objekt) in einer Hervorhebung, der hellen Schrift (ink) vor dem
-- gedämpften Hinweistext; eigene Farben nur für Zustände (Gegner, Warnung). Der Glutakzent bleibt dem Ziel.
local NAME = "ecebe6"
local MARK_COLOR = {
    enemy = "ff5f4a", friendly = NAME, loot = NAME, pick = NAME, buy = NAME,
    warn = "facc15", quest = NAME, item = NAME,
}

-- {kind:Inhalt} -> farbiger Text, unbekannte Arten in Hinweisfarbe.
function T.Render(s)
    if not s then return nil end
    s = s:gsub("{(%l+):(.-)}", function(kind, inner)
        -- Personen-Marken tragen englische NPC-Namen, teils mit "::ID" am Ende
        if kind == "friendly" or kind == "enemy" then inner = ns.NPC((inner:gsub("::%d+$", ""))) end
        return "|cff" .. (MARK_COLOR[kind] or NAME) .. inner .. "|r"
    end)
    return s
end

-- Questname ohne Farbe: Titel aus dem Spiel, sonst aus dem englischen Datentext ("Accept X", "Turn in X"),
-- sonst "Quest <ID>"
function T.QuestName(a)
    local title = S.QuestTitle(a.q)
    -- Titel noch nicht im Cache: Name aus dem englischen Datentext (im übersetzten Client in tEn, Live.lua)
    local text = a.tEn or a.t
    if not title and text then
        local stripped, n = text:gsub("^Accept%s+", ""):gsub("^Turn%s+in%s+", "")
        if stripped ~= text or n > 0 then title = stripped end
    end
    return title or ns.F("Quest %s", tostring(a.q))
end

-- Kurzbeschreibung je Quest: Questziel-Text des Spiels, eine Zeile Leerraum zusammengezogen, höchstens GOAL_MAX
-- Zeichen (an einer Wortgrenze, sonst nach Zeichen, UTF-8-sicher). Je Quest einmal gelesen und gemerkt.
local GOAL_MAX = 160
local GOAL_RETRY = 10 -- Sekunden: kein Text (noch nicht geladen) -> erst dann neu lesen
local goals, misses, selected = {}, {}, {}
function T.ResetGoals() goals, misses, selected = {}, {}, {} end
function T.QuestGoal(q)
    if not q then return nil end
    if goals[q] then return goals[q] end
    local now = S.Now() or 0
    if misses[q] and now - misses[q] < GOAL_RETRY then return nil end
    -- die Auswahl im Questlog (ältere Abfrage) höchstens einmal je Quest umstellen
    local raw = S.QuestGoalText(q, selected[q])
    selected[q] = true
    if not raw then
        misses[q] = now
        return nil
    end
    local text = raw:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    local chars = {}
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
    if #chars > GOAL_MAX then
        local cut = GOAL_MAX
        for i = GOAL_MAX, math.floor(GOAL_MAX * 0.6), -1 do
            if chars[i] == " " then cut = i - 1 break end
        end
        text = table.concat(chars, "", 1, cut):gsub("[%s,;:%.]+$", "") .. "…"
    end
    goals[q] = text
    return text
end

local function Quest(a)
    return "|cff" .. MARK_COLOR.quest .. T.QuestName(a) .. "|r"
end

local function Names(list)
    if not list or #list == 0 then return "" end
    local out = {}
    for i, n in ipairs(list) do out[i] = ns.NPC(n) end
    return "|cff" .. MARK_COLOR.enemy .. table.concat(out, ", ") .. "|r"
end

local function Place(a)
    local name = S.MapName(a.m) or a.z
    if a.w or not a.x then return name or L["Waypoint"] end
    return ("%s %.0f, %.0f"):format(name or "", a.x, a.y)
end

-- Zielort einer Reise-Handlung: Kartenname aus der ID (Client-Sprache), sonst der Name aus den Daten
local function Destination(a)
    return (a.zm and S.MapName(a.zm)) or a.to or "?"
end

local function ItemLabel(i)
    return S.ItemName(i) or ns.F("Item %s", tostring(i))
end

-- Bank-Schritte: die Daten tragen nur die Item-IDs ("5233,5234,5996"); Namen aus dem Spiel, noch nicht geladene
-- Items werden angefordert (GET_ITEM_INFO_RECEIVED zeichnet neu) und bis dahin als "Item <ID>" genannt
-- Einlagern: nur Items nennen, die du gerade in den Taschen hast (Bericht 2026-12-06: 25 Namen, die meisten gar nicht
-- dabei); hast du keines davon, bleibt die ganze Liste stehen. Serien wie "Buch - Seite 1", "Buch - Seite 4" werden
-- zu "Buch - Seite 1, 4" zusammengefasst, sprachunabhängig über den gemeinsamen Namen vor der Zahl.
local function Held(i)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not count then return nil end
    return (count(i) or 0) > 0
end

local function BankItems(raw, deposit)
    local ids = {}
    for id in tostring(raw or ""):gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
    if #ids == 0 then return nil end
    if deposit then
        local held = {}
        for _, i in ipairs(ids) do if Held(i) then held[#held + 1] = i end end
        if #held > 0 then ids = held end
    end
    local groups, order = {}, {}
    for _, i in ipairs(ids) do
        local name = S.ItemName(i)
        if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(i) end
        local head, num
        -- Platzhalter "Item 1234" (noch nicht geladen) nie zu einer Serie zusammenfassen
        if name then head, num = name:match("^(.-%s)(%d+)$") else name = ns.F("Item %s", tostring(i)) end
        local key = head or name
        if not groups[key] then groups[key] = { nums = {} } order[#order + 1] = key end
        if head then groups[key].nums[#groups[key].nums + 1] = num end
    end
    local names = {}
    for _, key in ipairs(order) do
        local nums = groups[key].nums
        local label = #nums > 0 and (key .. table.concat(nums, ", ")) or key
        names[#names + 1] = "|cff" .. MARK_COLOR.item .. label .. "|r"
    end
    return table.concat(names, "; ")
end

-- Haupttext, Fortschritt (vorhanden, benoetigt) und Hinweis.
function T.Action(a)
    local tag = a[1]
    local hint = a.t and T.Render(a.t)
    if tag == "accept" then return ns.F("Accept: %s", Quest(a)), nil, nil, hint end
    if tag == "turnin" then return ns.F("Turn in: %s", Quest(a)), nil, nil, hint end
    if tag == "complete" then
        local _, text, have, need = S.Objective(a.q, a.o or 1)
        if text and text ~= "" then return text, have, need, hint end
        return hint or ns.F("Objective %d: %s", a.o or 1, Quest(a)), nil, nil, nil
    end
    if tag == "collect" then
        return ns.F("Collect: %s", "|cff" .. MARK_COLOR.item .. ItemLabel(a.i) .. "|r"), S.ItemCount(a.i), a.n, nil
    end
    if tag == "goto" then return ns.F("Go to %s", Place(a)), nil, nil, hint end
    if tag == "xp" then
        if a.away then return ns.F("Level %d until %d XP are left", a.lvl - 1, a.away), nil, nil, hint end
        if a.pct then return ns.F("Level %d at %d %%", a.lvl, math.floor(a.pct * 100)), nil, nil, hint end
        return ns.F("Reach level %d", a.lvl or 0), nil, nil, hint
    end
    if tag == "train" or tag == "trainskip" then
        return ns.F("Train: %s", S.SpellName(a.sp) or ns.F("Spell %s", tostring(a.sp))), nil, nil, hint
    end
    if tag == "hs" then
        local bound = S.BindLocation()
        if bound then return ns.F("Use your Hearthstone (to %s)", bound), nil, nil, hint end
        return L["Use your Hearthstone"], nil, nil, hint
    end
    if tag == "home" then
        -- Ort in Client-Sprache aus der Gebiets-ID, sonst der Name aus den Daten (englisch)
        local place = (a.area and S.AreaName(a.area)) or (a.parea and S.AreaName(a.parea)) or a.place
        if place then return ns.F("Bind your Hearthstone in %s", place), nil, nil, hint end
        return L["Bind your Hearthstone here"], nil, nil, hint
    end
    if tag == "fly" then return ns.F("Fly to %s", a.to or "?"), nil, nil, hint end
    if tag == "fp" then return ns.F("Get the flight path: %s", a.to or "?"), nil, nil, hint end
    if tag == "zone" then return ns.F("Travel to %s", Destination(a)), nil, nil, hint end
    if tag == "subzone" then return ns.F("Travel to %s", S.AreaName(a.area) or "?"), nil, nil, hint end
    if tag == "abandon" then return ns.F("Abandon: %s", Quest(a)), nil, nil, hint end
    if tag == "bankdeposit" or tag == "bankwithdraw" then
        local items = BankItems(a.raw, tag == "bankdeposit")
        if not items then return hint, nil, nil, nil end
        if tag == "bankdeposit" then return ns.F("Bank: deposit %s", items), nil, nil, nil end
        return ns.F("Bank: withdraw %s", items), nil, nil, nil
    end
    if tag == "vendor" then return hint or L["Vendor: empty your bags"], nil, nil, nil end
    if tag == "trainer" then return hint or L["Visit your class trainer"], nil, nil, nil end
    if tag == "use" or tag == "equip" then return hint or ns.F("Use: %s", ItemLabel(a.i)), nil, nil, nil end
    if tag == "mob" or tag == "unitscan" then return ns.F("Enemies: %s", Names(a.names)), nil, nil, hint end
    if tag == "target" then return ns.F("Talk to: %s", Names(a.names)), nil, nil, hint end
    if tag == "group" then return hint or L["Group step: optional. Skip it with > when you play alone."], nil, nil, nil end
    if tag == "aura" or tag == "auraskip" then
        local name = S.SpellName(a.id) or ns.F("Spell %s", tostring(a.id))
        if a.rev then return hint or ns.F("Without aura: %s", name), nil, nil, nil end
        return hint or ns.F("Aura: %s", name), nil, nil, nil
    end
    if tag == "reputation" or tag == "reputationskip" then
        if hint then return hint, nil, nil, nil end
        local fname = S.FactionName(a.fac) or ns.F("Faction %s", tostring(a.fac))
        local ST = { [1] = "Hated", [2] = "Hostile", [3] = "Unfriendly", [4] = "Neutral", [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }
        local stand = ST[a.stand] or tostring(a.stand)
        return ns.F("Reputation: %s (%s)", fname, stand), nil, nil, nil
    end
    return hint, nil, nil, nil
end
