-- Spielzustand hinter einer schmalen Schnittstelle. Engine und Tests sprechen nur mit ns.State,
-- der Offline-Test ersetzt die Funktionen durch eine Simulation.
local _, ns = ...
local S = {}
ns.State = S

local HBD = LibStub and LibStub("HereBeDragons-2.0", true)

-- Hardcore-Server? Kennt der Client die Abfrage nicht, gilt normales Reich.
local function Hardcore()
    return C_GameRules ~= nil and C_GameRules.IsHardcoreActive ~= nil and C_GameRules.IsHardcoreActive() == true
end

function S.Player()
    local _, race = UnitRace("player")
    local _, class = UnitClass("player")
    return {
        race = race, class = class, faction = UnitFactionGroup("player"),
        level = UnitLevel("player"), game = ns.GAME, sex = UnitSex("player"), locale = GetLocale(),
        hc = Hardcore(),
    }
end

function S.Level() return UnitLevel("player") end
function S.XP() return UnitXP("player"), UnitXPMax("player") end

function S.OnQuest(q)
    if C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(q) end
    return GetQuestLogIndexByID and GetQuestLogIndexByID(q) ~= 0
end
function S.TurnedIn(q) return C_QuestLog.IsQuestFlaggedCompleted(q) end
-- Quest abgabebereit? Zwei Abfragen, weil nicht jeder Client beide kennt oder gleich füllt.
function S.QuestComplete(q)
    if C_QuestLog.IsComplete and C_QuestLog.IsComplete(q) then return true end
    if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(q) then return true end
    return false
end

-- Hat die Quest noch unerledigte Ziele? Liefer- und Gesprächsquests ohne Ziele sind sofort abgebbar,
-- auch wenn das Spiel sie nicht als "fertig" markiert.
function S.HasOpenObjectives(q)
    if S.QuestComplete(q) then return false end
    local list = C_QuestLog.GetQuestObjectives(q)
    if not list or #list == 0 then return false end
    local open, unknown = false, false
    for _, obj in ipairs(list) do
        local finished = obj.finished
        local finishedIsSecret = ns.IsSecret and ns.IsSecret(finished)
        if finishedIsSecret or not finished then
            local fulfilled, required = obj.numFulfilled, obj.numRequired
            if not (ns.IsSecret and (ns.IsSecret(fulfilled) or ns.IsSecret(required)))
                and type(fulfilled) == "number" and type(required) == "number" then
                if required > 0 then
                    if fulfilled < required then open = true end
                else
                    local text = obj.text
                    if finishedIsSecret or (ns.IsSecret and ns.IsSecret(text)) or type(text) ~= "string" or text == "" then unknown = true
                    else open = true end
                end
            else
                local text = obj.text
                if finishedIsSecret or (ns.IsSecret and ns.IsSecret(text)) or type(text) ~= "string" or text == "" then unknown = true
                else open = true end
            end
        end
    end
    if unknown then
        local now = S.Now()
        if ns.questsReady == false or (now and ns.questLogAt and now - ns.questLogAt <= 10) then return nil end
        return true
    end
    return open
end

-- Ziel o einer Quest: erledigt?, Text, vorhanden, benoetigt
function S.Objective(q, o)
    local list = C_QuestLog.GetQuestObjectives(q)
    local obj = list and list[o]
    if not obj then return nil end
    return obj.finished, obj.text, obj.numFulfilled, obj.numRequired
end

function S.QuestTitle(q)
    return C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(q) or nil
end

function S.ItemCount(i)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(i) end
    return GetItemCount(i)
end
-- Besitz für Anzahl-Bedingungen (".itemcount"), wie itemcount der Quelle: Taschen; liegt nichts in den Taschen,
-- zählen ein nutzbares Spielzeug und ein ausgerüsteter Gegenstand je 1 (Zauberstab angelegt, Prüfer 2026-11-29)
local LAST_EQUIPPED = 19
function S.ItemOwned(i)
    local count = S.ItemCount(i) or 0
    if count > 0 then return count end
    if PlayerHasToy and C_ToyBox and C_ToyBox.IsToyUsable and PlayerHasToy(i) and C_ToyBox.IsToyUsable(i) then
        count = count + 1
    end
    if GetInventoryItemID then
        for slot = 1, INVSLOT_LAST_EQUIPPED or LAST_EQUIPPED do
            if GetInventoryItemID("player", slot) == i then return count + 1 end
        end
    end
    return count
end

-- Zeit und Geld für Bedingungen der Engine; geschützt (im Kampf) nil, dann trifft keine Bedingung zu
function S.Now() return GetTime and GetTime() or nil end
function S.Money()
    local money = GetMoney and GetMoney()
    if money == nil or (ns.IsSecret and ns.IsSecret(money)) then return nil end
    return money
end

function S.ItemName(i)
    if C_Item and C_Item.GetItemNameByID then return C_Item.GetItemNameByID(i) end
    return (GetItemInfo(i))
end
function S.KnowsSpell(sp)
    local known = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsSpellKnown
    return (known and known(sp)) or (IsPlayerSpell and IsPlayerSpell(sp)) or false
end
function S.SpellName(sp)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(sp) end
    return (GetSpellInfo(sp))
end

-- Rang-Text eines Zaubers ("Rank 2", "" ohne Rang); nil, solange der Client ihn noch nicht geladen hat
function S.SpellRank(sp)
    local get = C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext
    local text = get and get(sp) or ""
    if (text == "" or not S.SpellName(sp)) and C_Spell and C_Spell.IsSpellDataCached and not C_Spell.IsSpellDataCached(sp) then
        if C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(sp) end
        return nil
    end
    return text
end

function S.ZoneText() return GetRealZoneText() or "" end
function S.SubzoneText() return GetSubZoneText() or "" end
function S.AreaName(area) return C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) or nil end
function S.MapName(m)
    local info = m and C_Map.GetMapInfo(m)
    return info and info.name or nil
end

-- Berufsstufen. Die Namen der Berufe in Client-Sprache kommen über einen Zauber des Berufs, die Stufen aus
-- der Fertigkeitsliste.
local PROFESSION_SPELL = {
    alchemy = 2259, blacksmithing = 2018, enchanting = 7411, engineering = 4036, herbalism = 2383,
    leatherworking = 2108, mining = 2656, skinning = 8613, tailoring = 3908, cooking = 2550,
    firstaid = 3273, fishing = 7620, lockpicking = 1804, poisons = 2842,
}
local RIDING = { { 33388, 75 }, { 33391, 150 }, { 34090, 225 }, { 34091, 300 } }

-- Aktuelle Stufe eines Berufs; -1, wenn nicht erlernt; nil, wenn der Client keine Fertigkeitsliste kennt
function S.SkillLevel(name)
    if name == "riding" then
        local level = -1
        for _, r in ipairs(RIDING) do
            if IsPlayerSpell and IsPlayerSpell(r[1]) and r[2] > level then level = r[2] end
        end
        return level
    end
    local spell = PROFESSION_SPELL[name]
    local localized = spell and S.SpellName(spell)
    if ns.RETAIL then
        local getProfessions, getProfessionInfo = _G.GetProfessions, _G.GetProfessionInfo
        if getProfessions and getProfessionInfo and localized then
            local wanted = localized:lower()
            local p1, p2, s1, s2, s3 = getProfessions()
            for _, index in ipairs({ p1 or 0, p2 or 0, s1 or 0, s2 or 0, s3 or 0 }) do
                if type(index) == "number" and index ~= 0 then
                    local profName, _, rank = getProfessionInfo(index)
                    if type(profName) == "string" and profName:lower() == wanted then return rank or 0 end
                end
            end
            return -1
        end
    end
    local getLine = C_SkillInfo and C_SkillInfo.GetSkillLineInfo or GetSkillLineInfo
    local getCount = C_SkillInfo and C_SkillInfo.GetNumSkillLines or GetNumSkillLines
    if not (localized and getLine and getCount) then return nil end
    for i = 1, getCount() do
        local skillName, _, _, rank = getLine(i)
        if type(skillName) == "table" then skillName, rank = skillName.name, skillName.rank end
        if skillName == localized then return rank end
    end
    return -1
end

-- Steht der Spieler in Karte m oder in einer ihrer Unterkarten? Sprachunabhaengig über uiMapIDs.
function S.InMap(m)
    if not m then return false end
    local cur = C_Map.GetBestMapForUnit("player")
    local guard = 0
    while cur and cur > 0 and guard < 10 do
        if cur == m then return true end
        local info = C_Map.GetMapInfo(cur)
        cur = info and info.parentMapID
        guard = guard + 1
    end
    return false
end

-- Questziel-Text aus dem Questlog ("Bring 8 Gnoll Paws to ..."), Client-Sprache; nil, wenn die Quest nicht im Log
-- ist oder der Client keinen Text liefert. Gibt es eine Auswahl im Questlog, wird über sie gelesen: ein älterer
-- Client, der den Index überhört, lieferte sonst den Text der gerade gewählten Quest (Release-Prüfung 2026-12-04).
-- Die vorige Auswahl wird danach wiederhergestellt (noSelect: die Auswahl nicht anfassen). Ohne Auswahl-API: Index.
function S.QuestGoalText(q, noSelect)
    if not S.OnQuest(q) then return nil end
    local index = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q)
        or (GetQuestLogIndexByID and GetQuestLogIndexByID(q))
    if not index or index == 0 or not GetQuestLogQuestText then return nil end
    local goal
    if SelectQuestLogEntry and GetQuestLogSelection then
        local previous = GetQuestLogSelection()
        if previous == index then
            _, goal = GetQuestLogQuestText()
        elseif not noSelect then
            SelectQuestLogEntry(index)
            _, goal = GetQuestLogQuestText()
            if previous then SelectQuestLogEntry(previous) end
        end
    else
        _, goal = GetQuestLogQuestText(index)
    end
    if type(goal) ~= "string" or (ns.IsSecret and ns.IsSecret(goal)) or goal == "" then return nil end
    return goal
end

-- Ort, an den der Ruhestein gebunden ist (Client-Sprache); nil, wenn unbekannt oder geschützt
function S.BindLocation()
    local place = GetBindLocation and GetBindLocation()
    if place == nil or (ns.IsSecret and ns.IsSecret(place)) or place == "" then return nil end
    return place
end

-- Ist der Ruhestein an Gebiet area gebunden? GetBindLocation und GetAreaInfo liefern beide Client-Sprache.
function S.BoundTo(area)
    local name = area and S.AreaName(area)
    return name ~= nil and GetBindLocation() == name
end

-- Ist der Ruhestein an den Ort mit diesem Namen gebunden? Name aus der Route (englisch); greift im
-- englischen Client, andere Sprachen erkennen den Schritt am Ereignis HEARTHSTONE_BOUND.
function S.BoundToName(place)
    return place ~= nil and GetBindLocation ~= nil and GetBindLocation() == place
end

-- Zielpunkt einer goto-Handlung in Weltkoordinaten: x, y, Kontinent
function S.WorldPoint(a)
    if not HBD or not a.x or not a.y then return nil end
    if a.w then return a.x, a.y, a.ci end
    if not a.m then return nil end
    return HBD:GetWorldCoordinatesFromZone(a.x / 100, a.y / 100, a.m)
end

-- Prozent-Koordinaten der Classic-Routen auf Karten, die WoW Forever umgebaut hat (Mulgore, Östliche
-- Pestländer, Rotkammgebirge, Sturmwind): sie stimmen dort nicht (Audit 2026-11-23, K6: 1082 von 1137
-- Ausreißern der Classic-Routen auf diesen vier Karten). Solche Punkte gehen nicht ins Wegnetz und nicht ins
-- Nachholen. Die Quest-Routen der Classic-Fassung sind seit 2026-11-29 entfernt; übrig sind Survival/Mage.
local CLASSIC_MISFIT_MAPS = { [1412] = true, [1423] = true, [1433] = true, [1453] = true }
function S.ClassicMisfit(route, a)
    return route ~= nil and route.era == true and a ~= nil and not a.w and CLASSIC_MISFIT_MAPS[a.m] == true
end

-- Abklingzeit eines Gegenstands oder Zaubers: Start, Dauer (Sekunden, GetTime-Zeit). nil, wenn unbekannt oder im
-- Kampf geschützt (dann trifft keine Bedingung zu).
-- raw: nur die eigene Abklingzeit (Knopf benutzt genau diesen Gegenstand), ohne den Schamanen-Ausgleich unten
function S.Cooldown(ctype, id, raw)
    if not id then return nil end
    local start, duration
    if ctype == "item" then
        local fn = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
        if fn then start, duration = fn(id) end
    elseif ctype == "spell" then
        if C_Spell and C_Spell.GetSpellCooldown then
            local info = C_Spell.GetSpellCooldown(id)
            if type(info) == "table" and not (ns.IsSecret and ns.IsSecret(info)) then start, duration = info.startTime, info.duration end
        elseif GetSpellCooldown then
            start, duration = GetSpellCooldown(id)
        end
    end
    if ns.IsSecret and (ns.IsSecret(start) or ns.IsSecret(duration)) then return nil end
    if type(start) ~= "number" or type(duration) ~= "number" then return nil end
    -- Ruhestein (6948) beim Schamanen mit Astralem Rückruf (556): das frühere Ende zählt, wie in der Quelle
    if not raw and ctype == "item" and id == 6948 and IsPlayerSpell and IsPlayerSpell(556) then
        local s2, d2 = S.Cooldown("spell", 556)
        if s2 and s2 + d2 < start + duration then start, duration = s2, d2 end
    end
    return start, duration
end

-- Hat der Ort eine Karte? In Dungeons ohne Karte liefert der Client keine (für subzoneskip mit Flag 2).
function S.HasMap()
    return C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil and C_Map.GetBestMapForUnit("player") ~= nil
end

-- Grau-Grenze des Clients: eine Quest ist grau (kaum Erfahrung), wenn dein Level mehr als diesen Abstand über
-- ihrem Level liegt. Forever: C_QuestLog.GetTrivialRange (so liest es auch Questie), sonst die klassische
-- Abfrage. Ohne beide nil: dann markiert Ultima nichts als grau.
function S.QuestGreenRange()
    local fn = (C_QuestLog and C_QuestLog.GetTrivialRange) or GetQuestGreenRange
    if not fn then return nil end
    local ok, range = pcall(fn)
    if ok and type(range) == "number" and not (ns.IsSecret and ns.IsSecret(range)) then return range end
    return nil
end

-- Entfernung in Yards; nil, wenn der Punkt auf einem anderen Kontinent liegt.
function S.Distance(a)
    if not HBD then return nil end
    local tx, ty, tci = S.WorldPoint(a)
    if not tx then return nil end
    local px, py, pci = S.PlayerWorld() -- prüft auf geschützte Werte
    if not px or pci ~= tci then return nil end
    return HBD:GetWorldDistance(pci, px, py, tx, ty)
end

-- Spielerposition in Weltkoordinaten: x, y, Kontinent
function S.PlayerWorld()
    if not HBD then return nil end
    local x, y, ci = HBD:GetPlayerWorldPosition()
    if ns.IsSecret and (ns.IsSecret(x) or ns.IsSecret(y) or ns.IsSecret(ci)) then return nil end -- geschützt: Position unbekannt
    return x, y, ci
end

-- Kontinent einer Zone (uiMapID) über ihren Mittelpunkt
function S.ZoneContinent(m)
    if not HBD or not m then return nil end
    local _, _, ci = HBD:GetWorldCoordinatesFromZone(0.5, 0.5, m)
    return ci
end

-- Abstand zweier Weltpunkte desselben Kontinents in Yards
function S.WorldDistance(ci, ax, ay, bx, by)
    if not HBD then return nil end
    return HBD:GetWorldDistance(ci, ax, ay, bx, by)
end

-- Ruf bei einer Fraktion: standingID (1-8), earnedValue, bottomValue, topValue oder nil, wenn unbekannt.
-- Wie in der Quelle: GetFactionInfoByID (Classic) oder C_Reputation.GetFactionDataByID (modern).
function S.Reputation(factionID)
    if not factionID then return nil end
    local secret = ns.IsSecret
    if GetFactionInfoByID then
        local _, _, standing, bottomValue, topValue, earnedValue = GetFactionInfoByID(factionID)
        if secret and (secret(standing) or secret(earnedValue) or secret(bottomValue) or secret(topValue)) then
            return nil
        end
        if type(standing) == "number" then return standing, earnedValue, bottomValue, topValue end
    end
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local d = C_Reputation.GetFactionDataByID(factionID)
        if type(d) == "table" then
            local standing = d.reaction or d.standingID
            local bottomValue = d.currentReactionThreshold or d.bottomValue
            local topValue = d.nextReactionThreshold or d.topValue
            local earnedValue = d.currentStanding or d.earnedValue
            if secret and (secret(standing) or secret(earnedValue) or secret(bottomValue) or secret(topValue)) then
                return nil
            end
            if type(standing) == "number" then return standing, earnedValue, bottomValue, topValue end
        end
    end
    return nil
end

function S.FactionName(factionID)
    if not factionID then return nil end
    if GetFactionInfoByID then
        local name = GetFactionInfoByID(factionID)
        if type(name) == "string" and name ~= "" then return name end
    end
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local d = C_Reputation.GetFactionDataByID(factionID)
        if type(d) == "table" and type(d.name) == "string" and d.name ~= "" then return d.name end
    end
    return nil
end

-- Aura auf unit (Standard Spieler): vorhanden? Liefert true/false, oder nil bei geheimen/geschützten Werten.
-- id: Spell-ID der Aura. duration/stacks: optionale Schwelle (wie aura der Quelle).
function S.Aura(id, unit, duration, stacks)
    if not id then return nil end
    unit = unit or "player"
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return nil end
    local now = (type(GetTime) == "function") and GetTime() or 0
    local key = tostring(unit) .. ":" .. tostring(id) .. ":" .. tostring(duration or 0) .. ":" .. tostring(stacks or 0)
    S._auraCache = S._auraCache or {}
    for cacheKey, entry in pairs(S._auraCache) do
        if type(entry) ~= "table" or type(entry.t) ~= "number" or (now - entry.t) >= 0.5 then
            S._auraCache[cacheKey] = nil
        end
    end
    local cached = S._auraCache[key]
    if cached and (now - cached.t) < 0.5 then return cached.v end
    local function match(spellId, count, dur, expirationTime)
        local secret = ns.IsSecret
        if secret and secret(spellId) then return true, nil end
        if spellId ~= id then return false, false end
        if secret and (secret(count) or secret(dur) or secret(expirationTime)) then
            return true, nil
        end
        local remaining = (type(expirationTime) == "number" and type(GetTime) == "function") and (expirationTime - GetTime()) or 0
        local permanent = (dur == 0 and expirationTime == 0)
        local okDur = not duration or duration <= 0 or remaining > duration or permanent
        local okStacks = not stacks or (type(count) == "number" and count >= stacks)
        return true, (okDur and okStacks)
    end
    local function scanAuraApi(filter)
        if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false, false end
        for i = 1, 40 do
            local a = C_UnitAuras.GetAuraDataByIndex(unit, i, filter)
            if not a then break end
            local found, ok = match(a.spellId, a.applications or a.charges, a.duration, a.expirationTime)
            if found then return true, ok end
        end
        return false, false
    end
    local function scanLegacy(fn)
        if not fn then return false, false end
        for i = 1, 40 do
            local name, _, count, _, dur, expirationTime, _, _, _, spellId = fn(unit, i)
            if not name and not spellId then break end
            local found, ok = match(spellId, count, dur, expirationTime)
            if found then return true, ok end
        end
        return false, false
    end
    local function scan(filter, legacy)
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local found, ok = scanAuraApi(filter)
            if found then return ok end
            return false
        end
        local found, ok = scanLegacy(legacy)
        if found then return ok end
        return false
    end
    local b = scan("HELPFUL", UnitBuff)
    local result
    if b == nil then
        result = nil
    elseif b == true then
        result = true
    else
        local d = scan("HARMFUL", UnitDebuff)
        result = d
    end
    S._auraCache[key] = { t = now, v = result }
    return result
end

-------------------------------------------------------------------------------
-- XP pro Stunde und Restzeit bis zum Levelaufstieg.
--   now wird injiziert (im Spiel GetTime, in Tests eine Uhrzeit).
--   Genutzt über PLAYER_XP_UPDATE / PLAYER_LEVEL_UP, gleitendes Fenster 15 Min.
--   Beim Levelwechsel zählt UnitXPMax vor dem Wechsel, sodass die Rate über
--   die Levelgrenze hinweg stimmt. Unter 2 Min Messzeit oder kein Fortschritt
--   liefert nil (das Panel zeigt stattdessen den Platzhalter "–").
-------------------------------------------------------------------------------
local XPRate = {}
ns.XPRate = XPRate

local WINDOW = 15 * 60        -- Sekunden: gleitendes Messfenster
local MIN_ELAPSED = 2 * 60    -- Sekunden: darunter gibt es keine Rate

local base, lastLevel, lastMax = 0, nil, 0 -- kumulierte Max-XP abgeschlossener Level, letztes Level, dessen Max-XP
local samples = {}            -- { t = Zeitpunkt, x = kumulierte XP }, aufsteigend nach t

function XPRate.Reset()
    base, lastLevel, lastMax = 0, nil, 0
    samples = {}
end

-- Neuer XP-Stand (PLAYER_XP_UPDATE) oder Levelaufstieg (PLAYER_LEVEL_UP).
function XPRate.Update(now, xp, xpMax, level)
    xp, xpMax, level = xp or 0, xpMax or 0, level or 0
    if lastLevel == nil then
        lastLevel, lastMax = level, xpMax
    elseif level ~= lastLevel then
        -- Levelwechsel: die Max-XP des abgeschlossenen Levels als Meilenstein verrechnen,
        -- dann beginnt das neue Level bei Null.
        base = base + lastMax
        lastLevel, lastMax = level, xpMax
    end
    samples[#samples + 1] = { t = now, x = base + xp }
    -- Proben, die außerhalb des 15-Minuten-Fensters liegen, verwerfen
    while #samples > 0 and samples[1].t < now - WINDOW do
        table.remove(samples, 1)
    end
end

-- Liefert Rate (XP/h) und die verbleibenden Sekunden oder nil, nil.
function XPRate.Rate(now, xp, xpMax)
    xp, xpMax = xp or 0, xpMax or 0
    if xpMax <= 0 or xp >= xpMax then return nil, nil end
    -- Älteste Probe im Fenster (zur Abfragezeit, nicht nur beim letzten Update: ohne neue XP altert sie heraus)
    local oldest
    for _, sm in ipairs(samples) do
        if sm.t >= now - WINDOW then oldest = sm break end
    end
    if not oldest then return nil, nil end
    local elapsed = now - oldest.t
    if elapsed < MIN_ELAPSED then return nil, nil end
    local gained = (base + xp) - oldest.x
    if gained <= 0 then return nil, nil end
    local rate = gained / elapsed * 3600
    local remaining = (xpMax - xp) / rate * 3600
    return rate, remaining
end

function XPRate.Text(rate)
    if rate >= 1000 then
        return ns.F("%s k XP/h", (("%.1f"):format(rate / 1000)))
    end
    return ns.F("%d XP/h", math.floor(rate))
end
