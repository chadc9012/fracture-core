#!/usr/bin/env python3
"""The interior-mapping room atlas (owner, Dec 25 17:47: "a 2D texture atlas for back walls, ceilings, floors, and side
walls" + the Destiny tech bay + "a 2D foreground overlay texture for half-drawn window blinds and curtains").

textures/interior_atlas.png, 4 columns x 5 rows of 256 px tiles:
  columns  0 apartment living room · 1 open-plan office · 2 bedroom · 3 sci-fi tech bay (the megastructures)
  rows     0 back wall · 1 side wall (u = depth into the room) · 2 floor (u = across, v = depth) · 3 ceiling · 4 overlay
RGB is the surface; textures/interior_atlas_mask.png (grey) is the EMISSION MASK on rows 0-3 (lamps, screens, LEDs, light panels: 1 = glows) and the
COVERAGE on row 4 (curtains, venetian blinds, a roller blind, the tech bay's frosted band).
Run: python3 tools/make_interior_atlas.py
"""
import math, os, random
import cairocffi as cairo
from PIL import Image

T = 256
COLS, ROWS = 4, 5
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "textures", "interior_atlas.png")
rng = random.Random(9)

rgb = cairo.ImageSurface(cairo.FORMAT_RGB24, T * COLS, T * ROWS)
emi = cairo.ImageSurface(cairo.FORMAT_RGB24, T * COLS, T * ROWS)   # the mask (white = glows / covers)
C = cairo.Context(rgb)
E = cairo.Context(emi)
E.set_source_rgb(0, 0, 0)
E.paint()

def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

def rect(x, y, w, h, col, glow=0.0, ctx=None):
    c = ctx or C
    c.set_source_rgb(*hexc(col) if isinstance(col, str) else col)
    c.rectangle(x, y, w, h)
    c.fill()
    if glow > 0:
        E.set_source_rgb(glow, glow, glow)
        E.rectangle(x, y, w, h)
        E.fill()

def rrect(x, y, w, h, r, col, glow=0.0):
    for c, g in ((C, None), (E, glow)):
        if c is E and glow <= 0:
            continue
        c.new_sub_path()
        c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
        c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
        c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
        c.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
        c.close_path()
        if c is C:
            c.set_source_rgb(*hexc(col))
        else:
            c.set_source_rgb(g, g, g)
        c.fill()

def circle(x, y, r, col, glow=0.0):
    C.set_source_rgb(*hexc(col)); C.arc(x, y, r, 0, math.tau); C.fill()
    if glow > 0:
        E.set_source_rgb(glow, glow, glow); E.arc(x, y, r, 0, math.tau); E.fill()

def grad_v(x, y, w, h, top, bot):
    g = cairo.LinearGradient(0, y, 0, y + h)
    g.add_color_stop_rgb(0, *hexc(top)); g.add_color_stop_rgb(1, *hexc(bot))
    C.set_source(g); C.rectangle(x, y, w, h); C.fill()

def tile(col, row):
    return col * T, row * T

def wall_base(ox, oy, top, bot, skirting="#3a3430"):
    grad_v(ox, oy, T, T, top, bot)
    rect(ox, oy + T - 14, T, 14, skirting)
    rect(ox, oy, T, 6, "#00000000"[:7] if False else bot)

def planks(ox, oy, base, dark, horizontal=True, n=9):
    rect(ox, oy, T, T, base)
    w = T / n
    for i in range(n):
        tone = rng.uniform(-0.06, 0.06)
        b = tuple(max(0, min(1, v + tone)) for v in hexc(base))
        if horizontal:
            rect(ox + i * w, oy, w - 1.5, T, b)
            rect(ox + i * w + w - 1.5, oy, 1.5, T, dark)
            for k in range(3):
                y = rng.uniform(0, T)
                rect(ox + i * w, oy + y, w, 1.2, dark)
        else:
            rect(ox, oy + i * w, T, w - 1.5, b)

# ------------------------------------------------------------------ 0 apartment living room
ox, oy = tile(0, 0)
wall_base(ox, oy, "#d9c7ab", "#c2ab8c")
rect(ox + 40, oy + 50, 70, 52, "#3b2f26"); rect(ox + 45, oy + 55, 60, 42, "#6c8aa3"); rect(ox + 45, oy + 80, 60, 17, "#8a7a52")
rrect(ox + 120, oy + 150, 110, 70, 12, "#5a4a63"); rrect(ox + 116, oy + 140, 118, 34, 10, "#6b5876")
rrect(ox + 126, oy + 176, 46, 18, 6, "#7d6a88"); rrect(ox + 180, oy + 176, 46, 18, 6, "#7d6a88")
rect(ox + 24, oy + 110, 4, 128, "#2a2a2a")
C.set_source_rgb(*hexc("#f4dca8")); C.move_to(ox + 8, oy + 112); C.line_to(ox + 44, oy + 112); C.line_to(ox + 36, oy + 86); C.line_to(ox + 16, oy + 86); C.close_path(); C.fill()
E.set_source_rgb(1, 1, 1); E.move_to(ox + 8, oy + 112); E.line_to(ox + 44, oy + 112); E.line_to(ox + 36, oy + 86); E.line_to(ox + 16, oy + 86); E.close_path(); E.fill()
ox, oy = tile(0, 1)
wall_base(ox, oy, "#cfbd9f", "#b9a283")
rect(ox + 60, oy + 40, 120, 200, "#4a3426")
for s in range(4):
    y = oy + 50 + s * 47
    rect(ox + 66, y + 40, 108, 5, "#2e2018")
    x = ox + 68
    while x < ox + 170:
        w = rng.uniform(6, 13); h = rng.uniform(26, 38)
        rect(x, y + 40 - h, w, h, rng.choice(["#8b2f2f", "#2f4f8b", "#c9a227", "#3d7a4a", "#d8d2c4", "#6b3d6e"]))
        x += w + 1
ox, oy = tile(0, 2); planks(ox, oy, "#8a5f3c", "#5a3a22")
rrect(ox + 60, oy + 60, 136, 120, 8, "#8d3f3a"); rrect(ox + 70, oy + 70, 116, 100, 6, "#a65a4d")
ox, oy = tile(0, 3); rect(ox, oy, T, T, "#ece6da"); circle(ox + 128, oy + 128, 30, "#fff4d8", 1.0); circle(ox + 128, oy + 128, 40, "#e0d8c8") if False else None
circle(ox + 128, oy + 128, 30, "#fff4d8", 1.0)

# ------------------------------------------------------------------ 1 open-plan office
ox, oy = tile(1, 0)
wall_base(ox, oy, "#d7dbe0", "#bcc2c9", "#55595e")
rect(ox + 70, oy + 40, 116, 64, "#f6f7f8"); rect(ox + 68, oy + 38, 120, 3, "#9aa0a6")
for i in range(5):
    rect(ox + 80 + i * 18, oy + 55 + (i % 2) * 12, 12, 3, "#2d5fb0")
for d in (0, 1):
    dx = ox + 18 + d * 122
    rect(dx, oy + 170, 100, 6, "#e8e8e8"); rect(dx + 4, oy + 176, 4, 66, "#6a6f75"); rect(dx + 92, oy + 176, 4, 66, "#6a6f75")
    rect(dx + 30, oy + 128, 46, 34, "#1b1e22"); rect(dx + 33, oy + 131, 40, 28, "#bfe0ff", 1.0)
    rect(dx + 50, oy + 162, 6, 8, "#1b1e22")
    rrect(dx + 36, oy + 186, 34, 40, 6, "#2a2d33")
ox, oy = tile(1, 1)
wall_base(ox, oy, "#d2d6db", "#b8bec5", "#55595e")
for i in range(3):
    rect(ox + 20 + i * 78, oy + 110, 64, 132, "#7d858e")
    for k in range(3):
        rect(ox + 24 + i * 78, oy + 116 + k * 42, 56, 36, "#8e969f"); rect(ox + 44 + i * 78, oy + 130 + k * 42, 16, 4, "#3a3f45")
rect(ox + 20, oy + 30, 220, 60, "#a9c3d6"); rect(ox + 20, oy + 58, 220, 3, "#6f8798")
ox, oy = tile(1, 2)
rect(ox, oy, T, T, "#4c5866")
for i in range(0, T, 32):
    for j in range(0, T, 32):
        rect(ox + i + 1, oy + j + 1, 30, 30, (0.29 + rng.uniform(-0.02, 0.02), 0.34 + rng.uniform(-0.02, 0.02), 0.4))
ox, oy = tile(1, 3)
rect(ox, oy, T, T, "#e4e6e8")
for i in range(0, T, 64):
    rect(ox + i, oy, 2, T, "#b8bcc0"); rect(ox, oy + i, T, 2, "#b8bcc0")
rect(ox + 66, oy + 66, 60, 124, "#f8fbff", 1.0); rect(ox + 194 - 64, oy + 66, 60, 124, "#f8fbff", 1.0)

# ------------------------------------------------------------------ 2 bedroom
ox, oy = tile(2, 0)
wall_base(ox, oy, "#8fb3ad", "#789c96", "#3e4a48")
rrect(ox + 60, oy + 130, 136, 26, 6, "#4a3628")
rect(ox + 60, oy + 156, 136, 60, "#e9e4da"); rect(ox + 60, oy + 196, 136, 22, "#b85d4a")
rrect(ox + 72, oy + 160, 40, 18, 6, "#f5f1e8"); rrect(ox + 144, oy + 160, 40, 18, 6, "#f5f1e8")
rect(ox + 206, oy + 186, 36, 46, "#5b4433"); rect(ox + 220, oy + 166, 4, 20, "#333333")
C.set_source_rgb(*hexc("#ffd9a0")); C.move_to(ox + 208, oy + 168); C.line_to(ox + 236, oy + 168); C.line_to(ox + 230, oy + 148); C.line_to(ox + 214, oy + 148); C.close_path(); C.fill()
E.set_source_rgb(1, 1, 1); E.move_to(ox + 208, oy + 168); E.line_to(ox + 236, oy + 168); E.line_to(ox + 230, oy + 148); E.line_to(ox + 214, oy + 148); E.close_path(); E.fill()
rect(ox + 96, oy + 40, 64, 80, "#2b2b2b"); rect(ox + 100, oy + 44, 56, 72, "#d4774b"); circle(ox + 128, oy + 76, 16, "#f2c14e")
rect(ox + 16, oy + 200, 28, 40, "#7a5a3a"); circle(ox + 30, oy + 186, 22, "#3f7a46"); circle(ox + 20, oy + 176, 14, "#4f9a56")
ox, oy = tile(2, 1)
wall_base(ox, oy, "#88aca6", "#739690", "#3e4a48")
rect(ox + 50, oy + 40, 150, 200, "#6d5038"); rect(ox + 124, oy + 44, 2, 192, "#3f2d1f")
circle(ox + 116, oy + 140, 3, "#c9a227"); circle(ox + 134, oy + 140, 3, "#c9a227")
ox, oy = tile(2, 2); planks(ox, oy, "#b48a5e", "#7d5c3b", True, 7)
rrect(ox + 50, oy + 90, 156, 110, 20, "#d9d3c6")
ox, oy = tile(2, 3); rect(ox, oy, T, T, "#f1eee8"); rect(ox + 126, oy + 60, 4, 50, "#444444"); circle(ox + 128, oy + 128, 22, "#fff0cc", 1.0)

# ------------------------------------------------------------------ 3 sci-fi tech bay (Destiny's white and gold, cyan light)
def panels(ox, oy, base="#eef0f2", seam="#b9c0c8"):
    rect(ox, oy, T, T, base)
    for i in range(0, T, 64):
        rect(ox + i, oy, 2, T, seam)
    C.set_source_rgb(*hexc(seam)); C.set_line_width(2)
    for i in range(-T, T, 64):
        C.move_to(ox + max(0, i), oy + max(0, -i)); C.line_to(ox + min(T, i + T), oy + min(T, T - i)) if False else None
    for i in range(0, T, 85):
        rect(ox, oy + i, T, 2, seam)
ox, oy = tile(3, 0)
panels(ox, oy)
rect(ox, oy + 120, T, 3, "#c9a24a")
for i in range(3):
    rect(ox + 22 + i * 78, oy + 34, 58, 72, "#0b1a22"); rect(ox + 25 + i * 78, oy + 37, 52, 66, "#22d9ff", 1.0)
    for k in range(5):
        rect(ox + 30 + i * 78, oy + 46 + k * 11, rng.uniform(16, 40), 3, "#e9fdff", 1.0)
for r in range(3):
    x = ox + 30 + r * 72
    rect(x, oy + 140, 50, 104, "#1a2028")
    for k in range(9):
        rect(x + 6, oy + 148 + k * 10, 38, 3, "#40f0ff" if (k + r) % 3 else "#ffd27a", 1.0)
rect(ox, oy + T - 10, T, 4, "#40e0ff", 1.0)
ox, oy = tile(3, 1)
panels(ox, oy)
rect(ox, oy + 120, T, 3, "#c9a24a")
rect(ox + 40, oy + 40, 176, 70, "#0d1b24"); rect(ox + 44, oy + 44, 168, 62, "#1fb6e0", 0.9)
for k in range(4):
    rect(ox + 54, oy + 54 + k * 12, rng.uniform(60, 140), 4, "#e9fdff", 1.0)
rect(ox + 30, oy + 140, 196, 100, "#dfe3e7"); rect(ox + 30, oy + 186, 196, 3, "#40e0ff", 1.0)
ox, oy = tile(3, 2)
rect(ox, oy, T, T, "#2a3038")
for i in range(0, T, 64):
    rect(ox + i, oy, 2, T, "#1a1e24"); rect(ox, oy + i, T, 2, "#1a1e24")
rect(ox + 20, oy, 4, T, "#40e0ff", 1.0); rect(ox + T - 24, oy, 4, T, "#40e0ff", 1.0)
ox, oy = tile(3, 3)
panels(ox, oy, "#f2f4f6")
for i in range(3):
    rect(ox + 30 + i * 80, oy + 20, 16, 216, "#f4ffff", 1.0)

# ------------------------------------------------------------------ 4 overlays (alpha = coverage)
ox, oy = tile(0, 4)        # fabric curtains drawn to the sides
for side in (0, 1):
    for k in range(8):
        x = ox + (k * 9 if side == 0 else T - 72 + k * 9)
        tone = 0.55 + 0.12 * math.sin(k * 1.3)
        rect(x, oy, 9, T, (0.62 * tone + 0.2, 0.32 * tone + 0.1, 0.28 * tone + 0.1), 1.0)
rect(ox, oy, T, 10, "#3a2a20", 1.0)
ox, oy = tile(1, 4)        # venetian blinds, slats with gaps
for k in range(0, T, 12):
    rect(ox, oy + k, T, 8, "#d8dadc", 1.0)
ox, oy = tile(2, 4)        # a roller blind (the shader slides it down by a hash)
rect(ox, oy, T, T, "#efe6d2", 1.0); rect(ox, oy + T - 8, T, 8, "#9a8a70", 1.0)
ox, oy = tile(3, 4)        # the tech bay's frosted band with a gold line
for y in range(0, 90):
    a = 0.75 * (1 - y / 90.0)
    rect(ox, oy + y, T, 1, (0.85, 0.92, 0.95), a)
rect(ox, oy + 88, T, 3, "#c9a24a", 1.0)

rgb.flush(); emi.flush()
def to_img(s):
    return Image.frombuffer("RGBA", (s.get_width(), s.get_height()), bytes(s.get_data()), "raw", "BGRA", 0, 1)
a = to_img(rgb).convert("RGB")
m = to_img(emi).convert("L")
os.makedirs(os.path.dirname(OUT), exist_ok=True)
a.save(OUT)
m.save(OUT.replace(".png", "_mask.png"))
print("wrote", os.path.normpath(OUT), a.size, "and the mask")
