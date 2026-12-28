-- Masterwork 1.0.0 · house: blackwellcode 1.2.0 (family look with Gatewarden and Stormflag) · signature: the route rail with the blue step
-- critique: pending the in-game screenshot review
-- waive R3 · blue accent #40D0FF · chosen by the owner for the whole addon family (Gatewarden, Stormflag, Ultima)
-- waive R9 · UI/Dungeons.lua centre anchor · only when the Ultima window is hidden; otherwise the dungeon picker opens beside it
-- Alle Farben, Schriften, Größen und Medienpfade des Addons stehen hier. Frame-Code nennt nur Tokens.
local addonName, ns = ...
local T = {}
ns.Theme = T

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\media\\"

local function hex(h, a)
    return { tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255,
        tonumber(string.sub(h, 5, 6), 16) / 255, a or 1 }
end

T.color = {
    surface = hex("16171A", 0.97),
    surface2 = hex("1F2126", 1),
    plateEdge = hex("111111", 1), -- Plakettenrahmen wie EllesmereUI für Einheiten ohne Levelfarbe
    iconTint = hex("FFFFFF", 1), -- Spielsymbole ungefärbt zeigen
    ink = hex("ECEBE6", 1),
    ink2 = hex("C9C8C2", 1),
    muted = hex("9B9EA6", 1),
    rule = hex("2C2F36", 1),
    accent = hex("40D0FF", 1),
    accentHover = hex("7ADFFF", 1),
    accentPress = hex("2BA6D0", 1),
    accentInk = hex("16171A", 1),
    good = hex("8FD18A", 1),
    warn = hex("FFC24A", 1),
    bad = hex("FF5A4E", 1),
    -- Knöpfe als sichtbare Kacheln (Familienstil wie Gatewarden): Ruhe, darüber, gedrückt
    control = hex("31343C", 1),
    controlHover = hex("3D414B", 1),
    controlPress = hex("121316", 1),
    -- Texturen ohne Einfärbung (eigene Farben eines Bildes) und Lichtkanten
    neutral = hex("FFFFFF", 1),
}

T.font = {
    display = MEDIA .. "BarlowCondensed-SemiBold.ttf",
    body = MEDIA .. "Barlow-Medium.ttf",
    numbers = MEDIA .. "BarlowCondensed-SemiBold.ttf",
}

T.size = { display = 22, heading = 16, body = 15, small = 13, figure = 26, step = 4, title = 26, page = 20, value = 18 }
T.radius = { panel = 4, control = 3 }
T.alpha = { panel = 0.97, combat = 0.6 }
T.motion = { fast = 0.15, base = 0.25, slow = 0.35 }

T.media = MEDIA
