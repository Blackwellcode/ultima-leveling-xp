-- Erledigte Quest-Items: Items der Klasse "Quest", die eine Route für eine Quest sammeln lässt, deren Quests alle
-- schon abgegeben sind. Sie zeigen in der Tasche einen Hinweis im Tooltip, an der Bank legt ein Knopf sie in die
-- Charakterbank. Verkauft oder gelöscht wird nie etwas, andere Items fasst der Knopf nicht an.
-- Beleg statt Vermutung: zählt nur, was die Routendaten einer Quest zuordnen ("collect" mit Quest). Sammelt eine
-- Route dasselbe Item auch ohne Quest (Benutzen, Anzahl halten), bleibt es. Abschaltbar: ns.db.questItems.
local _, ns = ...

local QI = {}
ns.QuestItems = QI

local QUEST_CLASS = 12 -- Item-Klasse "Quest" (Enum.ItemClass.Questitem)
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

-- Item-ID -> { quests = { q = true }, keep = bool } aus allen geladenen Routen; einmal je Routenstand
local index, indexedFor
local function Index()
    if index and indexedFor == ns.routes then return index end
    index, indexedFor = {}, ns.routes
    for _, r in ipairs(ns.routes or {}) do
        for _, s in ipairs(r.s or {}) do
            for _, a in ipairs(s.a or {}) do
                local tag, id = a[1], a.i
                if id and (tag == "collect" or tag == "use" or tag == "itemcount") then
                    local e = index[id]
                    if not e then e = { quests = {}, keep = false } index[id] = e end
                    if tag == "collect" and a.q then e.quests[a.q] = true else e.keep = true end
                end
            end
        end
    end
    return index
end

function QI.Reindex() index, indexedFor = nil, nil end

-- Wird das Item noch gebraucht? Nur Quest-Items mit Routenbeleg, deren Quests alle abgegeben sind, sind frei.
-- starter: Quest, die das Item beginnt (Taschen-Info des Spiels); solange sie offen ist, bleibt es.
function QI.Free(id, starter)
    if not id then return false end
    local classID = C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(id))
    if classID ~= QUEST_CLASS then return false end
    -- Items mit Benutzen-Effekt bleiben: sie koennen noch etwas ausloesen, das die Routendaten nicht kennen
    local getSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    if getSpell and getSpell(id) then return false end
    -- questID 0 heisst: das Item beginnt keine Quest
    if starter and starter > 0 and not ns.State.TurnedIn(starter) then return false end
    local e = Index()[id]
    if not e or e.keep or next(e.quests) == nil then return false end
    for q in pairs(e.quests) do
        if not ns.State.TurnedIn(q) or ns.State.OnQuest(q) then return false end
    end
    return true
end

local function SlotFree(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    local id = info and info.itemID
    if not id then return nil end
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    if quest and quest.isActive then return nil end
    if not QI.Free(id, quest and quest.questID) then return nil end
    return info
end


-- Freie Items in den Taschen: { bag, slot, id, count, locked = bool }
function QI.Scan()
    local list = {}
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = SlotFree(bag, slot)
            if info then
                list[#list + 1] = { bag = bag, slot = slot, id = info.itemID, count = info.stackCount or 1,
                    locked = info.isLocked and true or false }
            end
        end
    end
    return list
end

-------------------------------------------------------------------------------
-- Tooltip in der Tasche
-------------------------------------------------------------------------------
local function OnBagTip(tip, bag, slot)
    if not (ns.db and ns.db.questItems) then return end
    if bag < 0 or bag > LAST_BAG then return end -- nur Taschen, nicht schon Eingelagertes
    if not SlotFree(bag, slot) then return end
    local c = ns.Theme.color.muted
    tip:AddLine(ns.L["Ultima: quest done, no longer needed"], c[1], c[2], c[3], true)
    tip:Show()
end

-------------------------------------------------------------------------------
-- Bank: ein Knopf legt alle freien Quest-Items in die Charakterbank, andere Items bleiben unberührt
-------------------------------------------------------------------------------
local button
local bankOpen = false
local panelHooked = false

local function Movable()
    local list = {}
    for _, it in ipairs(QI.Scan()) do
        if not it.locked then list[#list + 1] = it end
    end
    return list
end

-- Der Knopf sitzt über dem Ultima-Fenster (seit 2026-12-06: immer dort, sobald die Bank offen ist); ist es
-- ausgeblendet, über dem Bankfenster (EllesmereUIBags ersetzt das Blizzard-Fenster durch sein eigenes)
local function Anchor()
    if ns.panel and ns.panel:IsShown() then return ns.panel end
    local eui = _G.EUI_BankFrame
    if eui and eui:IsShown() then return eui end
    if BankFrame and BankFrame:IsVisible() then return BankFrame end
    return nil
end

local function Refresh()
    if not button then return end
    if not (bankOpen and ns.db and ns.db.questItems) then button:Hide() return end
    local n = #Movable()
    button:ClearAllPoints()
    local anchor = Anchor()
    if anchor then
        button:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 6)
    else
        button:SetPoint("TOP", UIParent, "TOP", 0, -120)
    end
    button:SetLabel(ns.F("Bank quest items (%d)", n))
    -- auch bei 0 sichtbar, damit du weißt, dass es ihn gibt; dann gedämpft
    button:SetAlpha(n > 0 and 1 or 0.5)
    button:Show()
end

-- Nur bei offener Bank und außerhalb des Kampfes: sonst würde UseContainerItem das Item benutzen statt einlagern.
-- Charakterbank ausdrücklich, weil die Kriegsmeuten-Bank seelengebundene Quest-Items ablehnt.
function QI.StoreAll()
    if not bankOpen then return 0 end
    if InCombatLockdown and InCombatLockdown() then return 0 end
    local bankType = Enum and Enum.BankType and Enum.BankType.Character
    local tried, count = {}, 0
    for _, it in ipairs(Movable()) do
        C_Container.UseContainerItem(it.bag, it.slot, nil, bankType)
        tried[#tried + 1], count = it, count + it.count
    end
    -- Das Einlagern meldet keinen Fehler zurück (volle Bank, abgelehnt): erst nach dem Taschen-Update nachzählen,
    -- was wirklich weg ist, damit die Meldung stimmt
    if #tried > 0 then
        C_Timer.After(1, function()
            ns.Guard("Quest items", function()
                local moved, left = 0, 0
                for _, it in ipairs(tried) do
                    local info = C_Container.GetContainerItemInfo(it.bag, it.slot)
                    -- ein Stapel kann auch nur zum Teil in einen Bankstapel gepasst haben: nur der Rest liegt noch da
                    local rest = info and info.itemID == it.id and math.min(info.stackCount or 1, it.count) or 0
                    left, moved = left + rest, moved + it.count - rest
                end
                if moved > 0 then print(ns.PREFIX .. ns.F("Stored %d finished quest items in the bank.", moved)) end
                if left > 0 and bankOpen then print(ns.PREFIX .. ns.F("Bank is full: %d quest items stayed in your bags.", left)) end -- Bank beim Feuern schon geschlossen: keine Bank-voll-Meldung
                Refresh()
            end)
        end)
    end
    return count
end

-- für die Tests
QI.OnBagTip, QI.Refresh = OnBagTip, Refresh
function QI.Button() return button end

local function Build()
    if button then return end
    button = ns.TextButton(UIParent, "", "secondary")
    button:SetHeight(24)
    button:SetFrameStrata("HIGH")
    button:SetScript("OnClick", function()
        ns.Guard("Quest items", QI.StoreAll)
        C_Timer.After(0.5, function() ns.Guard("Quest items", Refresh) end)
    end)
    button:Hide()
    -- Zeigen/Verstecken des Panels ankert den Knopf neu (Bank offen); nur einmal registrieren
    if ns.panel and not panelHooked then
        ns.panel:HookScript("OnShow", Refresh)
        ns.panel:HookScript("OnHide", Refresh)
        panelHooked = true
    end
end

ns.On("READY", function()
    if GameTooltip and hooksecurefunc then
        hooksecurefunc(GameTooltip, "SetBagItem", function(tip, bag, slot) ns.Guard("Quest items", OnBagTip, tip, bag, slot) end)
    end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("BANKFRAME_OPENED")
    frame:RegisterEvent("BANKFRAME_CLOSED")
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:SetScript("OnEvent", function(_, event)
        if event == "BANKFRAME_OPENED" then
            bankOpen = true
            Build()
            -- das Bankfenster der Taschen-Addons baut sich erst nach dem Ereignis auf
            C_Timer.After(0.2, function() ns.Guard("Quest items", Refresh) end)
        elseif event == "BANKFRAME_CLOSED" then
            bankOpen = false
        end
        ns.Guard("Quest items", Refresh)
    end)
end)
