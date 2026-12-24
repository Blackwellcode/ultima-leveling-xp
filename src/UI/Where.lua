-- Ziel-Fenster: Routenwahl (Panel.lua), Dungeon-Vorbereitung (Dungeons.lua) und Navi (Navi.lua) haben je einen
-- eigenen Knopf in der Leiste und sind eigene Fenster mit demselben Aufbau: Kopf mit Titel und Untertitel,
-- Platz neben dem Ultima-Fenster, Klick daneben und Escape schließen, immer nur eines ist offen.
-- Hier liegt, was die drei teilen: die Lage neben dem Panel und das zuletzt benutzte Fenster für den Mittelklick
-- auf das Minimap-Symbol.
local _, ns = ...

local W = {}
ns.Where = W

local KINDS = {
    { key = "route", open = function() ns.ToggleRoutePicker() end, hide = function() ns.HideRoutePicker() end },
    { key = "dungeon", open = function() ns.ToggleDungeonPicker() end, hide = function() ns.HideDungeonPicker() end },
    { key = "zone", open = function() ns.ToggleNavi() end, hide = function() ns.HideNavi() end },
}
-- Leistenknopf je Fenster: Klicks darauf zählen für "Schließen bei Klick daneben" als drinnen, sonst schlösse
-- der Klick das Fenster und der Knopf öffnete es gleich wieder
local BUTTON = { route = "route", dungeon = "dungeon", zone = "navi" }

local hosts = {} -- key -> Fenster
local MARGIN = 8

local function Remember(key)
    if ns.db and ns.db.window then ns.db.window.whereTab = key end
end

-- Neben das Ultima-Fenster, auf die Seite mit mehr Platz, oben bündig mit ihm. Reicht der Platz nach unten
-- nicht (Fenster in der unteren Bildschirmhälfte), rückt es nach oben, bis es ganz zu sehen ist. Ohne
-- sichtbares Ultima-Fenster in die Bildschirmmitte. Erst die Größe setzen, dann platzieren.
function W.PlaceBeside(frame)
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

-- Liste für ns.CloseOnClickOutside: eigener Leistenknopf und Minimap-Symbol (ipairs endet am ersten nil,
-- fehlende Frames darum als false)
function W.Inside(key)
    local by = ns.panel and ns.panel.buttonByKey
    return { by and by[BUTTON[key]] or false, ns.MinimapButton and ns.MinimapButton() or false }
end

-- Ein Fenster öffnen und die anderen schließen. Öffnet es nicht (Routenwahl im Kampf bei verstecktem Panel),
-- bleibt alles, wie es war.
function W.Open(key)
    local host = hosts[key]
    if not (host and host:IsShown()) then
        for _, kind in ipairs(KINDS) do
            if kind.key == key then kind.open() end
        end
    end
    host = hosts[key]
    if not (host and host:IsShown()) then return end
    for _, kind in ipairs(KINDS) do
        local other = hosts[kind.key]
        if kind.key ~= key and other and other:IsShown() then kind.hide() end
    end
    Remember(key)
end

function W.IsOpen()
    for _, host in pairs(hosts) do
        if host:IsShown() then return true end
    end
    return false
end

-- Mittelklick auf das Minimap-Symbol: offen -> schließen, sonst das zuletzt benutzte Fenster
function W.Toggle()
    if W.IsOpen() then
        for _, kind in ipairs(KINDS) do kind.hide() end
        return
    end
    local last = ns.db and ns.db.window and ns.db.window.whereTab
    local valid = false
    for _, kind in ipairs(KINDS) do if kind.key == last then valid = true end end
    W.Open(valid and last or "route")
end

-- Fenster melden sich beim Aufbau an
function W.Attach(host, key)
    hosts[key] = host
end

-- Jedes Fenster meldet sein Öffnen; gemerkt wird, welches zuletzt offen war
function W.Opened(key)
    Remember(key)
end
