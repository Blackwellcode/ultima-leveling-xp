#!/usr/bin/env python3
"""Generate listing images.

Creates, offline with Pillow and 2x supersampling:
  docs/listing/icon-400.png  (400x400)
  docs/listing/route.png     (1600x900)
  docs/listing/clients.png   (1600x900)
  docs/listing/options.png   (1600x900)
  docs/listing/maxlevel.png  (1600x900)

Sources used verbatim:
  * Logo polygon shape: logo() / chevron() in tools/make-art.js, recolored
    (round disc 16171A, main shape ECEBE6, accent mark 40D0FF).
  * Forever route (route.png main window): data/Routes_A.lua route
    n="1-9 Zephras Isle" and its first three steps: quests "Coming of Age",
    "Harmony in Balance", "Infestation Investigation" with NPCs Ailee
    Farheart, Rorian the Dayseeker, Elatrell Featherlight in the same entry.
  * Retail route (route.png second card, maxlevel.png dialog):
    data/retail/Routes_A.lua route n="The Waking Shores" and its quests
    "Adventuring in the Dragon Isles", "The Waking Shores", "Excuse the
    Mess" (targets Sendrax and Ambassador Fastrasz in the same file).
  * Options texts (options.png): the CATEGORIES present in both clients in
    src/UI/Options.lua (General, Route, Automation, Warnings, Arrow and
    map). Talents is Forever-only and Full speed is Retail-only there
    (ns.RETAIL block in the same file), so neither is shown.
  * Client features (clients.png): Forever leveling talents
    (data/Talents.lua line 1; src/Engine/Talents.lua returns no builds on
    Retail; src/UI/Options.lua Talents category), bonus tiles
    (src/UI/Bonus.lua Forever tiles; Options.lua Warnings hint) and
    autoTrain (removed on Retail in Options.lua); Retail Full speed
    (src/Speed.lua: skip cinematics, sell junk, repair) and the War Mode
    hint (src/Speed.lua WarMode; src/UI/Welcome.lua experience bonus).
  * Max-level dialog (maxlevel.png): src/UI/MaxLevel.lua.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SS = 2  # supersampling factor per axis

BASE = Path(__file__).resolve().parent
ROOT = BASE.parent
FONT_DIR = ROOT / "assets" / "fonts"
DOCS = ROOT / "docs" / "listing"
DOCS.mkdir(parents=True, exist_ok=True)

CONDENSED = "BarlowCondensed-SemiBold.ttf"
MEDIUM = "Barlow-Medium.ttf"

# Colors (final image px count, RGB)
BG_TOP = (17, 18, 21)
BG_BOT = (11, 12, 14)          # gradient passes through 0F1012 = (15, 16, 18)
PANEL = (22, 23, 26)           # 16171A
PANEL2 = (29, 31, 36)          # 1D1F24 card / active row
CONTROL = (32, 35, 41)         # 202329 buttons / steppers
HAIR = (44, 47, 54)            # 2C2F36 hairlines
ACCENT = (64, 208, 255)        # 40D0FF
LIGHT = (236, 235, 230)        # ECEBE6
TEXT2 = (201, 200, 194)        # C9C8C2
MUTED = (155, 158, 166)        # 9B9EA6
DARK = (22, 23, 26)            # 16171A text on accent
BTNDARK = (49, 52, 60)         # 31343C button fill
TRACKOFF = (38, 41, 46)        # switch track off
SHADOW = (5, 6, 7, 255)

GALLERY_W, GALLERY_H = 1600, 900


# ---------------------------------------------------------------------------
# Basic helpers (all coordinates in final-image units, scaled by SS here)
# ---------------------------------------------------------------------------

def load_font(name: str, size_final: float) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT_DIR / name), max(1, int(round(size_final * SS))))


def text_w(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont) -> float:
    """Width of text in final-image units."""
    return draw.textlength(text, font=font) / SS


def fit_font(draw, text, name, size, max_w_final):
    """Shrink the font until the single-line text fits max_w_final (measured)."""
    font = load_font(name, size)
    while size > 12 and text_w(draw, text, font) > max_w_final:
        size -= 2
        font = load_font(name, size)
    return font


def fit_font_multi(draw, lines, name, size, max_w_final):
    """Largest size <= size at which every line fits (measured)."""
    font = load_font(name, size)
    while size > 12 and any(text_w(draw, ln, font) > max_w_final for ln in lines):
        size -= 2
        font = load_font(name, size)
    return font, size


def wrap_lines(draw, text, font, max_w_final):
    """Word-wrap text so that every line fits max_w_final (measured)."""
    lines, cur = [], ""
    for word in text.split():
        trial = word if not cur else cur + " " + word
        if text_w(draw, trial, font) <= max_w_final:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def draw_text(draw, x, y, text, font, fill, anchor="la"):
    draw.text((x * SS, y * SS), text, font=font, fill=fill, anchor=anchor)


def rrect(draw, box, radius, fill=None, outline=None, width=1):
    x0, y0, x1, y1 = box
    draw.rounded_rectangle(
        [x0 * SS, y0 * SS, x1 * SS, y1 * SS],
        radius=radius * SS,
        fill=fill,
        outline=outline,
        width=int(round(width * SS)) if outline else 1,
    )


def hline(draw, x0, x1, y, color, width=1):
    draw.line([(x0 * SS, y * SS), (x1 * SS, y * SS)], fill=color, width=int(round(width * SS)))


def vline(draw, x, y0, y1, color, width=1):
    draw.line([(x * SS, y0 * SS), (x * SS, y1 * SS)], fill=color, width=int(round(width * SS)))


def poly(draw, pts_final, fill=None, outline=None, width=1):
    pts = [(x * SS, y * SS) for x, y in pts_final]
    draw.polygon(pts, fill=fill, outline=outline, width=int(round(width * SS)) if outline else 1)


# ---------------------------------------------------------------------------
# Drawn glyphs (no unicode arrows/checks as text)
# ---------------------------------------------------------------------------

def draw_logo(draw, cx, cy, size):
    """Round disc 16171A with the chevron polygons from make-art.js logo().

    Base coordinates are the 128-unit space of logo() in tools/make-art.js:
    chevron(dy) = [[30,76+dy],[64,42+dy],[98,76+dy],[98,94+dy],[64,60+dy],[30,94+dy]]
    Upper chevron (dy=-14) is the accent mark in 40D0FF, lower chevron
    (dy=16) is the main shape in ECEBE6.
    """
    r = size / 2.0
    ring_w = SS * 2 if size >= 100 else SS
    draw.ellipse(
        [(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS],
        fill=PANEL,
        outline=HAIR,
        width=ring_w,
    )

    def chevron(dy, fill):
        base = [[30, 76 + dy], [64, 42 + dy], [98, 76 + dy],
                [98, 94 + dy], [64, 60 + dy], [30, 94 + dy]]
        pts = [(cx + (px - 64) * size / 128.0, cy + (py - 64) * size / 128.0) for px, py in base]
        poly(draw, pts, fill=fill)

    chevron(-14, ACCENT)
    chevron(16, LIGHT)


def draw_arrow(draw, cx, cy, size, fill=ACCENT, outline=True):
    """Navigation arrow polygon from make-art.js arrow(): [[64,10],[108,104],[64,82],[20,104]]."""
    base = [[64, 10], [108, 104], [64, 82], [20, 104]]

    def mapped(factor):
        return [(cx + (px - 64) * factor * size / 128.0,
                 cy + (py - 57) * factor * size / 128.0) for px, py in base]

    if outline:
        poly(draw, mapped(1.14), fill=(6, 7, 8))
    poly(draw, mapped(1.0), fill=fill)


def draw_diamond(draw, cx, cy, r, fill=None, outline=None, width=2):
    pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    poly(draw, pts, fill=fill, outline=outline, width=width)


def draw_check(draw, cx, cy, r, color, width=3):
    pts = [(cx - 0.55 * r, cy + 0.05 * r), (cx - 0.15 * r, cy + 0.45 * r), (cx + 0.60 * r, cy - 0.40 * r)]
    draw.line([(x * SS, y * SS) for x, y in pts], fill=color, width=int(round(width * SS)))


def draw_switch(draw, x, y, w=64, h=34, on=True):
    """On = light (accent) track with dark knob; off = dark track, muted knob."""
    track = ACCENT if on else TRACKOFF
    rrect(draw, (x, y, x + w, y + h), h / 2.0, fill=track)
    d = h - 8
    kx = x + w - d - 4 if on else x + 4
    draw.ellipse([kx * SS, (y + 4) * SS, (kx + d) * SS, (y + 4 + d) * SS],
                 fill=DARK if on else MUTED)


def draw_stepper(draw, x, y, w, h, value):
    """Minus / value / plus control; minus and plus are drawn lines."""
    btn = 44
    font = load_font(MEDIUM, 24)
    for bx, is_plus in ((x, False), (x + w - btn, True)):
        rrect(draw, (bx, y, bx + btn, y + h), 4, fill=CONTROL, outline=HAIR)
        cx, cy = bx + btn / 2.0, y + h / 2.0
        hline(draw, cx - 9, cx + 9, cy, TEXT2, width= float(2.5))
        if is_plus:
            vline(draw, cx, cy - 9, cy + 9, TEXT2, width=2.5)
    val_x0, val_x1 = x + btn, x + w - btn
    font = fit_font(draw, value, MEDIUM, 24, (val_x1 - val_x0) - 8)
    draw_text(draw, (val_x0 + val_x1) / 2.0, y + h / 2.0, value, font, ACCENT, anchor="mm")


def panel(draw, box, rail=True, tick_count=0, active_tick=0, tick_ys=None):
    """Window panel: fill 16171A, hairline border 2C2F36, radius 4, narrow
    left rail with accent edge and accent tick mark for the active entry."""
    x0, y0, x1, y1 = box
    rrect(draw, (x0 + 10, y0 + 14, x1 + 10, y1 + 14), 4, fill=SHADOW)
    rrect(draw, box, 4, fill=PANEL, outline=HAIR, width=1)
    # accent edge on the left (inset so the rounded corners stay clean)
    draw.rectangle([x0 * SS, (y0 + 14) * SS, (x0 + 3) * SS, (y1 - 14) * SS], fill=ACCENT)
    if rail:
        rail_x = x0 + 28
        vline(draw, rail_x, y0 + 6, y1 - 6, HAIR)
        ys = tick_ys if tick_ys is not None else [y0 + 110 + i * 56 for i in range(tick_count)]
        for i, ty in enumerate(ys):
            if i == active_tick:
                rrect(draw, (x0 + 5, ty - 3, x0 + 23, ty + 3), 2, fill=ACCENT)
            else:
                hline(draw, x0 + 10, x0 + 19, ty, MUTED)


# ---------------------------------------------------------------------------
# Gallery base: gradient background, headline/subline left, symbol bottom-left
# ---------------------------------------------------------------------------

def gradient_image():
    w, h = GALLERY_W * SS, GALLERY_H * SS
    col = Image.new("RGB", (1, h))
    px = col.load()
    for yy in range(h):
        t = yy / max(1, h - 1)
        px[0, yy] = tuple(int(round(BG_TOP[k] + (BG_BOT[k] - BG_TOP[k]) * t)) for k in range(3))
    return col.resize((w, h), Image.BILINEAR).convert("RGBA")


def gallery_base(headline_lines, subline):
    img = gradient_image()
    # soft accent glow behind the window area on the right
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gx, gy, gr = 1080 * SS, 450 * SS, 560 * SS
    gd.ellipse([gx - gr, gy - gr * 3 // 4, gx + gr, gy + gr * 3 // 4], fill=(64, 208, 255, 24))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(90)))
    draw = ImageDraw.Draw(img)

    x = 92
    head_font, head_size = fit_font_multi(draw, headline_lines, CONDENSED, 86, 505)
    y = 238
    for ln in headline_lines:
        draw_text(draw, x, y, ln, head_font, LIGHT)
        y += head_size * 1.02
    sub_font = load_font(MEDIUM, 30)
    y += 30
    for ln in wrap_lines(draw, subline, sub_font, 500):
        draw_text(draw, x, y, ln, sub_font, TEXT2)
        y += 41

    # bottom-left: 32 px symbol + name in 9B9EA6
    draw_logo(draw, x + 16, 824, 32)
    draw_text(draw, x + 48, 824, "Ultima Leveling XP", load_font(MEDIUM, 24), MUTED, anchor="lm")
    return img, draw


def finish(img, path):
    out = img.resize((GALLERY_W, GALLERY_H), Image.LANCZOS).convert("RGB")
    out.save(path)


def window_header(draw, inner_x, right, y_top, text):
    font = fit_font(draw, text, CONDENSED, 46, right - inner_x - 40)
    draw_text(draw, inner_x, y_top, text, font, LIGHT)
    hline(draw, inner_x, right, y_top + 58, HAIR)
    return y_top + 58


# ---------------------------------------------------------------------------
# icon-400.png
# ---------------------------------------------------------------------------

def make_icon():
    img = Image.new("RGBA", (400 * SS, 400 * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw_logo(draw, 200, 200, 384)
    img.resize((400, 400), Image.LANCZOS).save(DOCS / "icon-400.png")


# ---------------------------------------------------------------------------
# route.png - main window: data/Routes_A.lua route n="1-9 Zephras Isle"
# (first three steps); second card: data/retail/Routes_A.lua route
# n="The Waking Shores" (quests/targets in the same route entry)
# ---------------------------------------------------------------------------

def make_route():
    img, draw = gallery_base(
        ("Leveling 1-60", "and 1-90"),
        "WoW Forever and Retail, step by step with arrow, map markers and quest automation.",
    )
    box = (652, 118, 1512, 496)
    rows_y0 = box[1] + 100
    tick_ys = [rows_y0 + 34 + i * 78 for i in range(3)]
    panel(draw, box, rail=True, tick_count=3, active_tick=1, tick_ys=tick_ys)
    inner_x, right = box[0] + 28 + 34, box[2] - 36
    y = window_header(draw, inner_x, right, box[1] + 26, "1-9 Zephras Isle") + 16

    steps = [
        ("done", "Coming of Age", "Ailee Farheart"),
        ("active", "Harmony in Balance", "Rorian the Dayseeker"),
        ("pending", "Infestation Investigation", "Elatrell Featherlight"),
    ]
    row_h, gap = 68, 10
    title_font = load_font(MEDIUM, 28)
    sub_font = load_font(MEDIUM, 22)
    for state, title, sub in steps:
        if state == "active":
            rrect(draw, (inner_x, y, right, y + row_h), 4, fill=PANEL2, outline=HAIR)
        cy = y + row_h / 2.0
        icon_x = inner_x + 36
        if state == "done":
            draw.ellipse([(icon_x - 20) * SS, (cy - 20) * SS, (icon_x + 20) * SS, (cy + 20) * SS],
                         outline=ACCENT, width=SS * 2)
            draw_check(draw, icon_x, cy, 12, ACCENT)
        elif state == "active":
            draw_diamond(draw, icon_x, cy, 17, fill=ACCENT)
            draw.ellipse([(icon_x - 5) * SS, (cy - 5) * SS, (icon_x + 5) * SS, (cy + 5) * SS], fill=DARK)
        else:
            draw_diamond(draw, icon_x, cy, 15, fill=PANEL, outline=MUTED, width=2)
        title_x = inner_x + 80
        max_w = right - title_x - (110 if state == "active" else 36)
        tf = fit_font(draw, title, MEDIUM, 28, max_w)
        tcol = LIGHT if state == "active" else TEXT2
        draw_text(draw, title_x, y + 10, title, tf, tcol)
        draw_text(draw, title_x, y + 42, sub, sub_font, MUTED)
        if state == "active":
            draw_arrow(draw, right - 46, cy, 42)
        y += row_h + gap

    hline(draw, inner_x, right, y + 4, HAIR)
    # progress bar (no numbers)
    bar_y = y + 16
    rrect(draw, (inner_x, bar_y, right, bar_y + 12), 6, fill=HAIR)
    rrect(draw, (inner_x, bar_y, inner_x + (right - inner_x) * 0.42, bar_y + 12), 6, fill=ACCENT)

    # Smaller second card: the Retail route from data/retail/Routes_A.lua
    box2 = (652, 516, 1512, 782)
    rows2_y0 = box2[1] + 96
    tick2_ys = [rows2_y0 + 22 + i * 52 for i in range(3)]
    panel(draw, box2, rail=True, tick_count=3, active_tick=1, tick_ys=tick2_ys)
    inner2, right2 = box2[0] + 28 + 34, box2[2] - 36
    y2 = window_header(draw, inner2, right2, box2[1] + 24, "Retail: The Waking Shores") + 14
    retail_steps = [
        ("done", "Adventuring in the Dragon Isles · Sendrax"),
        ("active", "The Waking Shores · Sendrax"),
        ("pending", "Excuse the Mess · Ambassador Fastrasz"),
    ]
    row2_h, gap2 = 44, 8
    for state, label in retail_steps:
        if state == "active":
            rrect(draw, (inner2, y2, right2, y2 + row2_h), 4, fill=PANEL2, outline=HAIR)
        cy = y2 + row2_h / 2.0
        icon_x = inner2 + 24
        if state == "done":
            draw.ellipse([(icon_x - 14) * SS, (cy - 14) * SS, (icon_x + 14) * SS, (cy + 14) * SS],
                         outline=ACCENT, width=SS * 2)
            draw_check(draw, icon_x, cy, 8, ACCENT, width=2)
        elif state == "active":
            draw_diamond(draw, icon_x, cy, 12, fill=ACCENT)
            draw.ellipse([(icon_x - 4) * SS, (cy - 4) * SS, (icon_x + 4) * SS, (cy + 4) * SS], fill=DARK)
        else:
            draw_diamond(draw, icon_x, cy, 11, fill=PANEL, outline=MUTED, width=2)
        lf = fit_font(draw, label, MEDIUM, 24, right2 - (inner2 + 56) - 16)
        draw_text(draw, inner2 + 56, cy, label, lf, LIGHT if state == "active" else TEXT2, anchor="lm")
        y2 += row2_h + gap2

    finish(img, DOCS / "route.png")


# ---------------------------------------------------------------------------
# clients.png - Forever features (Talents category, bonus tiles hint and
# autoTrain in src/UI/Options.lua; data/Talents.lua) and Retail features
# (Full speed category in src/UI/Options.lua, src/Speed.lua, War Mode hint
# in src/UI/Welcome.lua)
# ---------------------------------------------------------------------------

def make_clients():
    img, draw = gallery_base(
        ("Two clients,", "one addon"),
        "The same addon adapts to WoW Forever and Retail.",
    )
    cards = [
        ("WoW Forever · 1-60", [
            "Leveling talents in the talent window",
            "Reminders for free talent points",
            "Bonus tiles for rested, food, sleeping bag and camp",
            "Buy the spells a step asks for",
        ]),
        ("Retail · 1-90", [
            "Skip cutscenes",
            "Sell junk at merchants",
            "Repair at merchants",
            "War Mode status and experience hint",
        ]),
    ]
    boxes = [(652, 118, 1070, 782), (1094, 118, 1512, 782)]
    feat_font = load_font(MEDIUM, 24)
    line_h, block_gap = 33, 26
    for box, (title, features) in zip(boxes, cards):
        inner_x, right = box[0] + 28 + 34, box[2] - 28
        text_x = inner_x + 32
        blocks = [wrap_lines(draw, f, feat_font, right - text_x) for f in features]
        start_y = box[1] + 30 + 58 + 28
        block_ys, cy = [], start_y
        for lines in blocks:
            block_ys.append(cy)
            cy += len(lines) * line_h + block_gap
        tick_ys = [by + len(lines) * line_h / 2.0 for by, lines in zip(block_ys, blocks)]
        panel(draw, box, rail=True, tick_count=len(features), active_tick=0, tick_ys=tick_ys)
        window_header(draw, inner_x, right, box[1] + 30, title)
        for by, lines in zip(block_ys, blocks):
            draw_diamond(draw, inner_x + 10, by + line_h / 2.0, 9, fill=ACCENT)
            ly = by
            for ln in lines:
                draw_text(draw, text_x, ly, ln, feat_font, TEXT2)
                ly += line_h

    finish(img, DOCS / "clients.png")


# ---------------------------------------------------------------------------
# options.png - categories present in both clients, labels verbatim from
# CATEGORIES in src/UI/Options.lua (Talents and Full speed omitted)
# ---------------------------------------------------------------------------

def make_options():
    img, draw = gallery_base(
        ("Everything", "in one place"),
        "Options with a side rail, a page list and cards.",
    )
    box = (638, 96, 1532, 804)
    side_w = 196
    sidebar_x1 = box[0] + 28 + side_w
    categories = ["General", "Route", "Automation", "Warnings", "Arrow and map"]
    item_h, item_gap, items_y0 = 46, 6, box[1] + 40
    tick_ys = [items_y0 + i * (item_h + item_gap) + item_h / 2.0 for i in range(len(categories))]
    panel(draw, box, rail=True, tick_count=len(categories), active_tick=0, tick_ys=tick_ys)
    vline(draw, sidebar_x1, box[1] + 6, box[3] - 6, HAIR)

    for i, cat in enumerate(categories):
        iy = items_y0 + i * (item_h + item_gap)
        px0, px1 = box[0] + 28 + 12, sidebar_x1 - 12
        active = i == 0
        if active:
            rrect(draw, (px0, iy, px1, iy + item_h - 6), 4, fill=ACCENT)
        lf = fit_font(draw, cat, MEDIUM, 24, (px1 - px0) - 32)
        draw_text(draw, px0 + 16, iy + (item_h - 6) / 2.0, cat, lf,
                  DARK if active else TEXT2, anchor="lm")

    page_x, page_r = sidebar_x1 + 34, box[2] - 34
    draw_text(draw, page_x, box[1] + 36, "General",
              fit_font(draw, "General", CONDENSED, 44, page_r - page_x), LIGHT)
    draw_text(draw, page_x, box[1] + 106, "Window", load_font(MEDIUM, 24), TEXT2)

    # (label, kind, value/on, hint, row height) - General page of CATEGORIES
    opts = [
        ("Scale automatically", "toggle", True, "Fits the size to your resolution and UI scale.", 86),
        ("Window scale", "step", "1.00", None, 66),
        ("Window opacity", "step", "100 %", None, 66),
        ("Opacity in combat", "step", "100 %", None, 66),
        ("Lock position", "toggle", False, None, 66),
        ("Minimap button", "toggle", True, None, 66),
    ]
    card_y = box[1] + 142
    card_b = card_y + sum(o[4] for o in opts)
    rrect(draw, (page_x, card_y, page_r, card_b), 4, fill=PANEL2, outline=HAIR)
    ry = card_y
    for label, kind, val, hint, rh in opts:
        if ry > card_y:
            hline(draw, page_x + 16, page_r - 16, ry, HAIR)
        label_x = page_x + 28
        ctrl_w = 62 if kind == "toggle" else 176
        max_lab = (page_r - 24 - ctrl_w - 16) - label_x
        lf = fit_font(draw, label, MEDIUM, 26, max_lab)
        label_y = ry + 15 if hint else ry + rh / 2.0
        anchor = "la" if hint else "lm"
        draw_text(draw, label_x, label_y, label, lf, LIGHT, anchor=anchor)
        if hint:
            hf = fit_font(draw, hint, MEDIUM, 21, max_lab)
            draw_text(draw, label_x, ry + 50, hint, hf, MUTED)
        if kind == "toggle":
            draw_switch(draw, page_r - 24 - ctrl_w, ry + rh / 2.0 - 16.5, 62, 33, on=bool(val))
        else:
            draw_stepper(draw, page_r - 24 - ctrl_w, ry + rh / 2.0 - 22, ctrl_w, 44, str(val))
        ry += rh

    # "Reset positions" button below the card (General page of CATEGORIES)
    btn_font = load_font(MEDIUM, 23)
    btn_w = text_w(draw, "Reset positions", btn_font) + 52
    btn_y = card_b + 26
    rrect(draw, (page_x, btn_y, page_x + btn_w, btn_y + 48), 4, fill=CONTROL, outline=HAIR)
    draw_text(draw, page_x + btn_w / 2.0, btn_y + 24, "Reset positions", btn_font, TEXT2, anchor="mm")

    finish(img, DOCS / "options.png")


# ---------------------------------------------------------------------------
# maxlevel.png - dialog after src/UI/MaxLevel.lua
# Route name from data/retail/Routes_A.lua: n="The Waking Shores"
# ---------------------------------------------------------------------------

def wrap_rich(draw, segments, font, max_w_final):
    tokens = []
    for text, color in segments:
        for word in text.split(" "):
            if word:
                tokens.append((word, color))
    space_w = text_w(draw, " ", font)
    lines, cur, cur_w = [], [], 0.0
    for word, color in tokens:
        ww = text_w(draw, word, font)
        add = ww if not cur else space_w + ww
        if cur and cur_w + add > max_w_final:
            lines.append(cur)
            cur, cur_w = [(word, color)], ww
        else:
            cur.append((word, color))
            cur_w += add
    if cur:
        lines.append(cur)
    return lines


def draw_rich(draw, x, y, lines, font, line_h):
    space_w = text_w(draw, " ", font)
    for line in lines:
        cx = x
        for word, color in line:
            draw_text(draw, cx, y, word, font, color)
            cx += text_w(draw, word, font) + space_w
        y += line_h
    return y


def make_maxlevel():
    img, draw = gallery_base(
        ("Done at max", "level"),
        "On WoW Forever (1-60) and Retail (1-90): Ultima steps aside at the level cap, unless a route is still open.",
    )
    route_name = "The Waking Shores"
    body_segments = [
        ("Your route ", TEXT2),
        (route_name, LIGHT),
        (" is not finished yet. Keep Ultima running to finish it?", TEXT2),
    ]
    note = "Turned off: the minimap button or /ultima brings Ultima back."

    dlg_w = 800
    box_x = 682
    avail = dlg_w - 56
    body_font = load_font(MEDIUM, 25)
    note_font = load_font(MEDIUM, 22)
    body_lines = wrap_rich(draw, body_segments, body_font, avail)
    note_lines = wrap_lines(draw, note, note_font, avail)

    title_h, body_lh, note_lh, btn_h = 44, 36, 32, 52
    box_h = 32 + title_h + 16 + len(body_lines) * body_lh + 14 + len(note_lines) * note_lh + 30 + btn_h + 30
    box_y = int((GALLERY_H - box_h) / 2)
    box = (box_x, box_y, box_x + dlg_w, box_y + box_h)
    panel(draw, box, rail=False)

    # accent mark left of the title (MaxLevel.lua)
    draw.rectangle([(box_x + 16) * SS, (box_y + 24) * SS, (box_x + 19) * SS, (box_y + 46) * SS], fill=ACCENT)
    title_font = fit_font(draw, "Max level reached", CONDENSED, 40, avail)
    draw_text(draw, box_x + 28, box_y + 22, "Max level reached", title_font, LIGHT)

    body_y = box_y + 32 + title_h + 16
    end_y = draw_rich(draw, box_x + 28, body_y, body_lines, body_font, body_lh)

    ty = end_y + 14
    for ln in note_lines:
        draw_text(draw, box_x + 28, ty, ln, note_font, MUTED)
        ty += note_lh

    btn_font = load_font(MEDIUM, 24)
    btn_y = box_y + box_h - 30 - btn_h
    off_w = text_w(draw, "Turn off", btn_font) + 52
    fin_w = text_w(draw, "Finish the route", btn_font) + 52
    fin_r = box_x + dlg_w - 28
    fin_x = fin_r - fin_w
    off_r = fin_x - 14
    off_x = off_r - off_w
    rrect(draw, (off_x, btn_y, off_r, btn_y + btn_h), 4, fill=BTNDARK)
    draw_text(draw, (off_x + off_r) / 2.0, btn_y + btn_h / 2.0, "Turn off", btn_font, LIGHT, anchor="mm")
    rrect(draw, (fin_x, btn_y, fin_r, btn_y + btn_h), 4, fill=ACCENT)
    draw_text(draw, (fin_x + fin_r) / 2.0, btn_y + btn_h / 2.0, "Finish the route", btn_font, DARK, anchor="mm")

    finish(img, DOCS / "maxlevel.png")


def main():
    make_icon()
    make_route()
    make_clients()
    make_options()
    make_maxlevel()
    print("Listing images generated in", DOCS)


if __name__ == "__main__":
    main()
