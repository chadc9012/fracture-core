"""World Fracture — the texture maps for the Blender cars (car_builder.py), painted in code so they are ours.

Each map is an image in textures/: normal maps (OpenGL, as glTF and Blender read them), colours, ORM (occlusion, roughness,
metal in R G B, as glTF reads them) and emission. Names on tyres, plates and badges are our own inventions.

    python3 car_textures.py            # writes every map into textures/
"""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "textures")
FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf"
FONT_PLATE = "/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Bold.ttf"
rng = np.random.default_rng(7)

# the tyres' UV across the profile (see car_builder.tyre_mesh): v from the inner bead (0) to the outer bead (1)
TYRE_V = [0.0, 0.08, 0.17, 0.25, 0.3, 0.38, 0.46, 0.54, 0.62, 0.7, 0.75, 0.82, 0.92, 1.0]


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def save(arr, name, mode="RGB"):
    os.makedirs(OUT, exist_ok=True)
    a = np.clip(arr, 0, 255).astype(np.uint8)
    im = Image.fromarray(a, mode)
    p = os.path.join(OUT, name)
    if name.endswith(".jpg"):
        im.save(p, quality=90)
    else:
        im.save(p, optimize=True)
    return p


def normal_from_height(h, strength, wrap_x=True):
    """height (0..1 floats) -> an OpenGL normal map (RGB 0..255)"""
    hx = np.roll(h, -1, 1) - np.roll(h, 1, 1) if wrap_x else np.gradient(h, axis=1) * 2
    hy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    nx = -hx * strength
    ny = hy * strength            # image rows run down; OpenGL green points up
    nz = np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([(nx / ln * 0.5 + 0.5) * 255, (ny / ln * 0.5 + 0.5) * 255, (nz / ln * 0.5 + 0.5) * 255], -1)


def noise(shape, scale, octaves=4, seed=0):
    """tiling value noise (0..1)"""
    r = np.random.default_rng(seed)
    h, w = shape
    out = np.zeros(shape)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = max(1, int(scale * 2 ** o))
        g = r.random((s, max(1, int(s * w / h))))          # square cells whatever the map's shape
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        # wrap: blend a rolled copy so the edges tile
        a = np.asarray(img, float) / 255
        out += a * amp
        tot += amp
        amp *= 0.5
    return out / tot


def text_mask(w, h, items, stretch=1.0):
    """items: [(text, font path, size, x, y, anchor)] -> a 0..1 mask; stretch widens the letters (a map whose pixels are
    narrower than they are tall, like the tyre's, would otherwise squeeze them)"""
    iw = int(w / stretch)
    im = Image.new("L", (iw, h), 0)
    d = ImageDraw.Draw(im)
    for text, fp, size, x, y, anchor in items:
        d.text((x / stretch, y), text, fill=255, font=font(fp, size), anchor=anchor)
    im = im.resize((w, h), Image.BICUBIC)
    return np.asarray(im, float) / 255

# ---------------------------------------------------------------- tyres

TYRES = {
    "street": ("STRATA", "VELO GRIP S7", "245/40 R19  98Y  XL", False),
    "muscle": ("STRATA", "VELO GRIP RS", "275/35 R20  102Y", False),
    "offroad": ("STRATA", "TERRAIN X/T", "LT315/70 R17  121Q", True),
}


def tyre(key):
    brand, model, size, offroad = TYRES[key]
    W, H = 4096, 512
    v = np.linspace(1, 0, H)[:, None] * np.ones((1, W))         # row -> v (top of the image is v=1)
    u = np.ones((H, 1)) * np.linspace(0, 1, W)[None, :]
    hgt = np.zeros((H, W))
    # rubber grain
    grain = noise((H, W), 64, 3, 11)
    hgt += (grain - 0.5) * 0.04
    # the sidewall's fine rings by the rim and the shoulder
    side = (v > 0.72) | (v < 0.28)
    ring = 0.5 + 0.5 * np.sin(v * 900)
    rim_band = ((v > 0.93) | (v < 0.07))
    hgt += np.where(rim_band, ring * 0.12, 0)
    # the lettering on the outer sidewall (v 0.83..0.91), twice around; a smaller line under it
    y0 = int((1 - 0.905) * H)
    y1 = int((1 - 0.835) * H)
    band_h = y1 - y0
    items = []
    for k in range(2):
        cx = W * (0.25 + 0.5 * k)
        items.append((brand, FONT_B, int(band_h * 0.95), cx - W * 0.1, (y0 + y1) / 2, "mm"))
        items.append((model, FONT_B, int(band_h * 0.8), cx + W * 0.07, (y0 + y1) / 2, "mm"))
        items.append((size, FONT_B, int(band_h * 0.55), cx + W * 0.24, (y0 + y1) / 2, "mm"))
        items.append(("DOT 2026  TUBELESS  RADIAL", FONT_B, int(band_h * 0.35), cx - W * 0.19, (y0 + y1) / 2 - band_h * 0.05, "mm"))
    letters = text_mask(W, H, items, stretch=1.8)
    # turned half round in its band, so the letters stand with their tops to the tread and read clockwise, as on a tyre
    letters[y0:y1] = letters[y0:y1][::-1, ::-1].copy()
    letters = np.asarray(Image.fromarray((letters * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), float) / 255
    hgt += letters * 0.5
    # tread: sipes (thin cuts) across every block, and a centre rib groove line
    tread = (v > 0.3) & (v < 0.7)
    blocks = 64 if not offroad else 32
    sip = np.abs(((u * blocks * (3 if not offroad else 2)) % 1.0) - 0.5) < (0.03 if not offroad else 0.02)
    zig = np.sin(v * 160) * 0.004
    sip2 = np.abs((((u + zig) * blocks * 3) % 1.0) - 0.5) < 0.03
    hgt -= np.where(tread & (sip2 if not offroad else sip), 0.35, 0)
    # wear: the tread a touch smoother
    nrm = normal_from_height(hgt, 24.0)
    # colour: rubber, letters a shade lighter (dusty), off-road tyres carry dried dirt in the tread and shoulders
    base = 20 + (grain - 0.5) * 10
    col = np.stack([base, base, base], -1)
    col += letters[..., None] * 18
    rough = 0.72 + letters * 0.12 + np.where(tread, -0.08, 0) + (grain - 0.5) * 0.08
    if offroad:
        dirt = noise((H, W), 24, 4, 5)
        mask = np.clip((dirt - 0.45) * 3, 0, 1) * np.where(tread, 1.0, np.where((v > 0.7) & (v < 0.8), 0.6, 0.15))
        mud = np.array([92, 74, 54])
        col = col * (1 - mask[..., None] * 0.85) + mud * mask[..., None] * 0.85
        rough = rough + mask * 0.15
    orm = np.stack([np.full((H, W), 255.0), np.clip(rough, 0, 1) * 255, np.zeros((H, W))], -1)
    save(col, "tyre_%s_col.jpg" % key)
    save(nrm, "tyre_%s_nrm.png" % key)
    save(orm, "tyre_%s_orm.jpg" % key)

# ---------------------------------------------------------------- brake disc

def disc(drilled):
    S = 1024
    y, x = np.mgrid[0:S, 0:S]
    cx = cy = (S - 1) / 2
    r = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / (S / 2)
    a = np.arctan2(y - cy, x - cx)
    hgt = np.zeros((S, S))
    # the swept ring: concentric grinding marks; the hat (middle) darker and cast
    sweep = (r > 0.55) & (r < 0.98)
    grind = noise((S, S), 256, 2, 3)
    rings = 0.5 + 0.5 * np.sin(r * 700 + grind * 3)
    hgt += np.where(sweep, rings * 0.04, 0)
    col = np.zeros((S, S, 3))
    metal = 120 + (rings - 0.5) * 30
    col[:] = np.stack([metal, metal, metal * 1.02], -1)
    hat = r < 0.55
    col[hat] = np.array([70, 68, 66])
    # rust on the edge and the hat's rim
    rust = noise((S, S), 32, 4, 9)
    edge = np.clip((r - 0.95) * 30, 0, 1) + np.where(hat, 0.35, 0) * np.clip(rust - 0.4, 0, 1) * 2
    col = col * (1 - edge[..., None] * 0.6) + np.array([110, 62, 36]) * edge[..., None] * 0.6
    holes = np.zeros((S, S), bool)
    if drilled:
        for ring_r, n, off in ((0.66, 24, 0.0), (0.76, 24, 0.5), (0.86, 24, 0.0)):
            for k in range(n):
                t = 2 * math.pi * (k + off) / n + ring_r * 2.2
                hx, hy = cx + ring_r * S / 2 * math.cos(t), cy + ring_r * S / 2 * math.sin(t)
                holes |= (x - hx) ** 2 + (y - hy) ** 2 < (0.022 * S) ** 2
        # curved slots between
        for k in range(6):
            t0 = 2 * math.pi * k / 6
            for s in np.linspace(0, 1, 60):
                rr = 0.6 + 0.34 * s
                t = t0 + s * 0.5
                hx, hy = cx + rr * S / 2 * math.cos(t), cy + rr * S / 2 * math.sin(t)
                holes |= (x - hx) ** 2 + (y - hy) ** 2 < (0.007 * S) ** 2
    hgt -= holes * 0.6
    col[holes] = np.array([18, 18, 18])
    outside = r > 1.0
    col[outside] = np.array([40, 40, 40])
    nrm = normal_from_height(hgt, 12.0, wrap_x=False)
    orm = np.stack([np.full((S, S), 255.0), np.where(hat, 0.75, 0.38) * 255, np.where(hat, 0.6, 1.0) * 255], -1)
    k = "drilled" if drilled else "plain"
    save(col, "disc_%s_col.jpg" % k)
    save(nrm, "disc_%s_nrm.png" % k)
    save(orm, "disc_%s_orm.jpg" % k)

# ---------------------------------------------------------------- grille honeycomb

def honeycomb():
    W, H = 1024, 512
    y, x = np.mgrid[0:H, 0:W].astype(float)
    s = 26.0                                 # cell pitch in pixels
    # hex grid distance
    q = x / (s * 1.5)
    col_i = np.floor(q)
    yy = y / (s * math.sqrt(3)) - (col_i % 2) * 0.5
    row_i = np.floor(yy)
    cxp = (col_i + 0.5) * s * 1.5
    cyp = (row_i + 0.5 + (col_i % 2) * 0.5) * s * math.sqrt(3)
    dx = np.abs(x - cxp)
    dy = np.abs(y - cyp)
    d = np.maximum(dx * 0.866 + dy * 0.5, dy)
    wall = np.clip((d - s * 0.62) / 3.0, 0, 1)
    hgt = wall
    nrm = normal_from_height(hgt, 6.0)
    col = np.where(wall[..., None] > 0.5, np.array([26, 26, 28]), np.array([6, 6, 7]))
    orm = np.stack([255 - (1 - wall) * 140, np.full((H, W), 0.5 * 255), np.zeros((H, W))], -1)
    save(col, "grille_col.jpg")
    save(nrm, "grille_nrm.png")
    save(orm, "grille_orm.jpg")

# ---------------------------------------------------------------- tail lights (LED bars, a white reversing cell)

def tail():
    W, H = 1024, 256
    y, x = np.mgrid[0:H, 0:W].astype(float)
    col = np.zeros((H, W, 3))
    col[:] = np.array([90, 4, 4])
    em = np.zeros((H, W, 3))
    bars = (np.abs(((y / H * 7) % 1.0) - 0.5) < 0.16) & (x > W * 0.08)
    em[bars] = np.array([255, 20, 12])
    rev = (x < W * 0.3) & (x > W * 0.12) & (np.abs(y - H * 0.5) < H * 0.18)
    col[rev] = np.array([200, 200, 200])
    em[rev] = np.array([40, 40, 40])
    # the lens's optics: fine vertical flutes
    flutes = 0.5 + 0.5 * np.sin(x * 0.9)
    nrm = normal_from_height(flutes * 0.15, 4.0)
    save(col, "tail_col.jpg")
    save(em, "tail_em.jpg")
    save(nrm, "tail_nrm.png")

# ---------------------------------------------------------------- number plates

PLATES = {"street": "NXS·4S27", "muscle": "RFT·8808", "offroad": "TRL·4X4"}


def plate(key):
    W, H = 1024, 256
    im = Image.new("RGB", (W, H), (236, 238, 235))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((6, 6, W - 7, H - 7), radius=22, outline=(30, 40, 90), width=8)
    d.text((W / 2, 38), "NEXUS", fill=(150, 20, 30), font=font(FONT_B, 34), anchor="mm")
    d.text((W / 2, H / 2 + 18), PLATES[key], fill=(25, 35, 80), font=font(FONT_PLATE, 150), anchor="mm")
    d.text((W / 2, H - 28), "THE FRACTURED STATE", fill=(60, 60, 60), font=font(FONT_B, 22), anchor="mm")
    for bx in (W * 0.2, W * 0.8):
        d.ellipse((bx - 10, 20, bx + 10, 40), fill=(170, 170, 170))
    a = np.asarray(im, float)
    # grime at the edges
    g = noise((H, W), 16, 3, 21)
    yy, xx = np.mgrid[0:H, 0:W]
    e = np.minimum(np.minimum(xx, W - xx) / W, np.minimum(yy, H - yy) / H)
    dirt = np.clip(0.08 - e, 0, 1) * 6 * g
    a = a * (1 - dirt[..., None] * 0.5)
    save(a, "plate_%s_col.jpg" % key)
    txt = np.asarray(im.convert("L"), float) / 255
    nrm = normal_from_height(1 - txt, 3.0, wrap_x=False)   # pressed letters
    save(nrm, "plate_%s_nrm.png" % key)

# ---------------------------------------------------------------- badges (our own marques)

BADGES = {"street": "V", "muscle": "R", "offroad": "G"}


def badge(key):
    """a shield crest with the marque's letter (chrome on dark enamel)"""
    S = 512
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    shield = [(S * 0.1, S * 0.08), (S * 0.9, S * 0.08), (S * 0.9, S * 0.5), (S * 0.5, S * 0.95), (S * 0.1, S * 0.5)]
    inner = [(S * 0.17, S * 0.14), (S * 0.83, S * 0.14), (S * 0.83, S * 0.48), (S * 0.5, S * 0.86), (S * 0.17, S * 0.48)]
    d.polygon(shield, fill=255)
    d.polygon(inner, fill=90)
    d.line([(S * 0.17, S * 0.3), (S * 0.83, S * 0.3)], fill=255, width=10)
    d.text((S / 2, S * 0.52), BADGES[key], fill=255, font=font(FONT_B, 230), anchor="mm")
    h = np.asarray(im.filter(ImageFilter.GaussianBlur(2)), float) / 255
    nrm = normal_from_height(h, 10.0, wrap_x=False)
    chrome = h > 0.6
    col = np.where(chrome[..., None], np.array([230, 230, 235]), np.array([120, 14, 20]))
    col[h < 0.05] = np.array([0, 0, 0])
    orm = np.stack([np.full((S, S), 255.0), np.where(chrome, 0.08, 0.3) * 255, np.where(chrome, 1.0, 0.0) * 255], -1)
    save(col, "badge_%s_col.jpg" % key)
    save(nrm, "badge_%s_nrm.png" % key)
    save(orm, "badge_%s_orm.jpg" % key)
    # the badge's outline, for cutting its mesh
    return shield


# ---------------------------------------------------------------- small tiling maps

def flake():
    S = 512
    r = np.random.default_rng(3)
    nx = r.normal(0, 0.35, (S, S))
    ny = r.normal(0, 0.35, (S, S))
    # flakes are small plates: hold each value over a 2x2 cell
    nx = np.kron(nx[::2, ::2], np.ones((2, 2)))
    ny = np.kron(ny[::2, ::2], np.ones((2, 2)))
    nz = np.ones((S, S))
    ln = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    save(np.stack([(nx / ln * 0.5 + 0.5) * 255, (ny / ln * 0.5 + 0.5) * 255, (nz / ln * 0.5 + 0.5) * 255], -1), "flake_nrm.png")


def grain():
    S = 512
    h = noise((S, S), 64, 4, 17)
    save(normal_from_height(h, 5.0), "grain_nrm.png")


def screen():
    W, H = 512, 256
    im = Image.new("RGB", (W, H), (4, 8, 14))
    d = ImageDraw.Draw(im)
    for cx in (W * 0.25, W * 0.75):
        d.arc((cx - 90, 40, cx + 90, 220), 140, 400, fill=(60, 170, 255), width=6)
        d.arc((cx - 90, 40, cx + 90, 220), 140, 260 if cx < W / 2 else 300, fill=(255, 255, 255), width=6)
    d.text((W * 0.25, 135), "88", fill=(230, 240, 255), font=font(FONT_B, 48), anchor="mm")
    d.text((W * 0.75, 135), "3.2", fill=(230, 240, 255), font=font(FONT_B, 40), anchor="mm")
    d.text((W * 0.5, 230), "D   ·   NEXUS 4°C", fill=(120, 180, 230), font=font(FONT_B, 20), anchor="mm")
    save(np.asarray(im, float), "screen_em.jpg")


def all_maps():
    for k in TYRES:
        tyre(k)
        plate(k)
        badge(k)
    disc(True)
    disc(False)
    honeycomb()
    tail()
    flake()
    grain()
    screen()


if __name__ == "__main__":
    all_maps()
    print("\n".join(sorted(os.listdir(OUT))))
