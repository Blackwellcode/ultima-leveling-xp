-- Reise zu einer Zone (Bericht 2026-12-04): du wählst eine Zone, Pfeil und Reiseplaner führen dich hin, mit Flug,
-- Boot oder Zeppelin deiner Fraktion (Travel.lua plant wie für einen Routen-Wegpunkt). Solange die Reise läuft,
-- ersetzt ihr Ziel den Wegpunkt der Route (R.Waypoint); bei Ankunft in der Zone endet sie von selbst.
-- Ziel in der Zone: ein Flugpunkt deiner Fraktion, sonst der Routen-Wegpunkt nahe der Mitte aller Wegpunkte dort
-- (ein erreichbarer Ort, die Kartenmitte läge oft in einem See oder Berg).
local _, ns = ...
local Z = {}
ns.Zones = Z
local S = ns.State

local CONTINENTS = { 0, 1 }               -- Östliche Königreiche, Kalimdor (Instanz-IDs)
local CONTINENT_MAP = ns.RETAIL and { [0] = 13, [1] = 12 } or { [0] = 1415, [1] = 1414 }
local NOT_ZONE = ns.RETAIL and { [947] = true, [946] = true, [13] = true, [12] = true }
    or { [947] = true, [1414] = true, [1415] = true }
local ARRIVE_RADIUS = 60                  -- Yards um das Ziel: angekommen, auch wenn die Karte noch die Nachbarzone meldet
local LEVEL_SHARE = 0.2                   -- Anteil der Wegpunkte einer Route in einer Zone, damit ihr Level zählt

local zones -- [m] = { m, ci, x, y, fp = Flugpunkt-Name oder nil, lo, hi = Levelbereich oder nil }

local function FactionLetter()
    return UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and "A" or "H"
end

function Z.Reset() zones = nil end

-- Zonen mit Ziel für deine Fraktion, einmal je Sitzung berechnet
local function Build()
    zones = {}
    local letter = FactionLetter()
    -- Flugpunkte deiner Fraktion je Zone (kleinste ID zuerst: feste Wahl bei zweien in einer Zone)
    local flights = (ns.Travel and ns.Travel.Flights and ns.Travel.Flights()) or {}
    local ids = {}
    for id in pairs(flights) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local node = flights[id]
        if node.m and not NOT_ZONE[node.m] and not zones[node.m] and node.x and node.ci then
            zones[node.m] = { m = node.m, ci = node.ci, x = node.x, y = node.y, fp = node.n }
        end
    end
    -- Zonen ohne Flugpunkt: Wegpunkte der Routen deiner Fraktion sammeln
    local points = {}
    for _, r in ipairs(ns.routes or {}) do
        if (r.f == letter or r.f == "B") and not r.era then
            for _, s in ipairs(r.s) do
                for _, a in ipairs(s.a) do
                    if a[1] == "goto" and a.m and not zones[a.m] and not NOT_ZONE[a.m] then
                        local x, y, ci = S.WorldPoint(a)
                        if x and ci then
                            local list = points[a.m] or {}
                            points[a.m] = list
                            list[#list + 1] = { x = x, y = y, ci = ci }
                        end
                    end
                end
            end
        end
    end
    for m, list in pairs(points) do
        local sx, sy = 0, 0
        for _, p in ipairs(list) do sx, sy = sx + p.x, sy + p.y end
        local cx, cy = sx / #list, sy / #list
        local best, bestD
        for _, p in ipairs(list) do
            local d = (p.x - cx) ^ 2 + (p.y - cy) ^ 2
            if not bestD or d < bestD then best, bestD = p, d end
        end
        zones[m] = { m = m, ci = best.ci, x = best.x, y = best.y }
    end
    -- Levelbereich je Zone: Routen, die mindestens LEVEL_SHARE ihrer Wegpunkte dort haben (Durchreise und
    -- Hauptstädte zählen so nicht), von ihrem niedrigsten bis zum höchsten Level
    for _, r in ipairs(ns.routes or {}) do
        if (r.f == letter or r.f == "B") and not r.era and r.lo and r.hi then
            local count, total = {}, 0
            for _, s in ipairs(r.s) do
                for _, a in ipairs(s.a) do
                    if a[1] == "goto" and a.m then
                        count[a.m] = (count[a.m] or 0) + 1
                        total = total + 1
                    end
                end
            end
            for m, n in pairs(count) do
                local z = zones[m]
                if z and n / total >= LEVEL_SHARE then
                    z.lo = math.min(z.lo or r.lo, r.lo)
                    z.hi = math.max(z.hi or r.hi, r.hi)
                end
            end
        end
    end
end

function Z.Name(m)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
    return info and info.name or tostring(m)
end

function Z.ContinentName(ci)
    return Z.Name(CONTINENT_MAP[ci])
end

Z.CONTINENTS = CONTINENTS

-- Zonen eines Kontinents, nach Namen sortiert: Liste von { m, name, fp, lo, hi }
function Z.List(ci)
    if not zones then Build() end
    local list = {}
    for m, z in pairs(zones) do
        if z.ci == ci then list[#list + 1] = { m = m, name = Z.Name(m), fp = z.fp, lo = z.lo, hi = z.hi } end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- Reise starten; liefert true, wenn die Zone ein Ziel hat
function Z.Start(m)
    if not zones then Build() end
    if not zones[m] then return false end
    ns.cdb.travelTo = m
    return true
end

function Z.Stop() ns.cdb.travelTo = nil end

function Z.Active() return ns.cdb and ns.cdb.travelTo or nil end

-- Zielpunkt einer Zone als Wegpunkt (ohne die Reise zu starten; Vorschau im Navi), nil ohne Ziel
function Z.Target(m)
    if not zones then Build() end
    local z = zones[m]
    if not z then return nil end
    return { "goto", w = true, ci = z.ci, x = z.x, y = z.y, m = m, r = ARRIVE_RADIUS }
end

-- Kontinent, auf dem du gerade bist (0 oder 1), nil anderswo
function Z.PlayerContinent()
    local _, _, ci = S.PlayerWorld()
    for _, c in ipairs(CONTINENTS) do if c == ci then return c end end
    return nil
end

-- Ziel der laufenden Reise als Wegpunkt, nil ohne Reise. Bei Ankunft endet die Reise (Chatzeile).
function Z.Goal()
    local m = Z.Active()
    if not m then return nil end
    if not zones then Build() end
    local goal = Z.Target(m)
    if not goal then
        Z.Stop()
        return nil
    end
    local here = ns.Travel.PlayerMap and ns.Travel.PlayerMap()
    local d = S.Distance(goal)
    if here == m or (d and d <= ARRIVE_RADIUS) then
        Z.Stop()
        print(ns.PREFIX .. ns.F("Arrived in %s.", Z.Name(m)))
        return nil
    end
    return goal
end

-- Suche per Namen (Chatbefehl): Teilwort genügt, Groß-/Kleinschreibung egal. Liefert m oder nil und Treffer.
function Z.Find(text)
    text = (text or ""):lower()
    if text == "" then return nil, {} end
    local hits = {}
    for _, ci in ipairs(CONTINENTS) do
        for _, z in ipairs(Z.List(ci)) do
            local name = z.name:lower()
            if name == text then return z.m, { z } end
            if name:find(text, 1, true) then hits[#hits + 1] = z end
        end
    end
    if #hits == 1 then return hits[1].m, hits end
    return nil, hits
end

ns.On("ROUTES_LOADED", function() Z.Reset() end)
