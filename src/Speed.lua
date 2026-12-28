-- Volles Tempo (nur Retail): Zwischensequenzen überspringen, Schrott beim Händler verkaufen, beim Händler
-- reparieren. Umschalt gedrückt halten lässt eine Sequenz laufen bzw. den Händler unberührt.
-- Schalter: ns.db.skipCinematics, ns.db.sellJunk, ns.db.autoRepair.
local _, ns = ...

local Speed = {}
ns.Speed = Speed

local POOR = Enum and Enum.ItemQuality and Enum.ItemQuality.Poor or 0
local SELL_MAX = 12 -- je Händlerbesuch: so viele bleiben im Rückkauf erreichbar
local BAGS_LAST = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)

local function Active(key)
    return ns.db ~= nil and ns.db[key] == true and not ns.Paused() and not IsShiftKeyDown()
end

-- Zwischensequenz im Spiel (Kamerafahrt) abbrechen; das Spiel lässt nur abbrechbare abbrechen
function Speed.OnCinematic()
    if not Active("skipCinematics") then return end
    if CinematicFrame_CancelCinematic then
        CinematicFrame_CancelCinematic()
    elseif StopCinematic then
        StopCinematic()
    end
end

-- Vorgerenderter Film
function Speed.OnMovie()
    if not Active("skipCinematics") then return end
    if MovieFrame and MovieFrame.StopMovie then
        MovieFrame:StopMovie()
        if MovieFrame.IsShown and MovieFrame:IsShown() then MovieFrame:Hide() end
    elseif GameMovieFinished then
        GameMovieFinished()
    end
end

-- Graue Gegenstände mit Verkaufswert verkaufen. Liefert Anzahl und Erlös in Kupfer.
function Speed.SellJunk()
    if not (C_Container and C_Container.GetContainerNumSlots) then return 0, 0 end
    local sold, money = 0, 0
    for bag = 0, BAGS_LAST do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == POOR and not info.hasNoValue and not info.isLocked then
                local price = info.itemID and C_Item and C_Item.GetItemInfo and select(11, C_Item.GetItemInfo(info.itemID))
                C_Container.UseContainerItem(bag, slot)
                sold = sold + 1
                money = money + (tonumber(price) or 0) * (info.stackCount or 1)
                if sold >= SELL_MAX then return sold, money end
            end
        end
    end
    return sold, money
end

-- Alles reparieren, aus eigenem Gold. Liefert die Kosten oder 0.
function Speed.Repair()
    if not (CanMerchantRepair and CanMerchantRepair()) then return 0 end
    local cost, needed = GetRepairAllCost()
    if not needed or not cost or cost <= 0 or GetMoney() < cost then return 0 end
    RepairAllItems(false)
    return cost
end

local function Coins(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    return tostring(copper)
end

local function RepairNow()
    if not Active("autoRepair") then return end
    local cost = Speed.Repair()
    if cost > 0 then print(ns.PREFIX .. ns.F("Repaired for %s.", Coins(cost))) end
end

-- Erst Schrott verkaufen, dann reparieren: der Erlös kommt verzögert an und kann die Reparatur bezahlen
function Speed.OnMerchant()
    local sold = 0
    if Active("sellJunk") then
        local money
        sold, money = Speed.SellJunk()
        if sold > 0 then print(ns.PREFIX .. ns.F("Sold %d junk items for %s.", sold, Coins(money))) end
    end
    if sold > 0 then
        C_Timer.After(0.5, function() ns.Guard("Speed repair", RepairNow) end)
    else
        RepairNow()
    end
end

-- Kriegsmodus: an, Bonus in Prozent (nil, wenn das Spiel es nicht meldet)
function Speed.WarMode()
    if not (C_PvP and C_PvP.IsWarModeDesired) then return nil, nil end
    local on = C_PvP.IsWarModeDesired() and true or false
    local bonus = C_PvP.GetWarModeRewardBonus and C_PvP.GetWarModeRewardBonus() or nil
    return on, bonus
end

ns.On("READY", function()
    if not ns.RETAIL then return end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("CINEMATIC_START")
    frame:RegisterEvent("PLAY_MOVIE")
    frame:RegisterEvent("MERCHANT_SHOW")
    frame:SetScript("OnEvent", function(_, event)
        if event == "CINEMATIC_START" then
            ns.Guard("Speed cinematic", Speed.OnCinematic)
        elseif event == "PLAY_MOVIE" then
            ns.Guard("Speed movie", Speed.OnMovie)
        elseif event == "MERCHANT_SHOW" then
            ns.Guard("Speed merchant", Speed.OnMerchant)
        end
    end)
end)
