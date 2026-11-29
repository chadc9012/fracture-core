"""Original graffiti for the black market alley and the race routes (owner, Nov 29: "Jetset radio style").

Bubble-letter pieces drawn here from open fonts (Poppins Bold, OFL; Noto Sans CJK Black, OFL): letters set at jaunty angles,
a gradient fill, a fat black outline, a lighter inner edge, a 3D drop, highlight dabs and paint drips, on a transparent
background. The words and crew names are this game's own. Writes RGBA PNGs to textures/graffiti/ (1024x512).

  python3 -I tools/make_graffiti.py
"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "textures", "graffiti")
FONTS = ["/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc", "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"]
W, H = 1024, 512

# (file, word, fill top, fill bottom, outline, drop, seed)
PIECES = [
    ("rusty", "RUSTY", (255, 70, 60), (255, 200, 40), (20, 10, 16), (110, 20, 30), 1),
    ("no-questions", "NO QUESTIONS", (255, 220, 30), (255, 110, 20), (16, 10, 20), (90, 40, 10), 2),
    ("neon-rats", "NEON RATS", (60, 255, 150), (20, 160, 255), (12, 10, 26), (20, 50, 110), 3),
    ("grind-kings", "GRIND KINGS", (255, 70, 180), (140, 70, 255), (14, 8, 22), (70, 20, 90), 4),
    ("fracture", "FRACTURE", (90, 230, 255), (255, 255, 255), (10, 12, 26), (20, 60, 110), 5),
    ("rush", "RUSH!", (180, 255, 40), (40, 200, 90), (10, 18, 10), (30, 80, 20), 6),
    ("outlaw", "OUTLAW", (255, 140, 30), (255, 60, 90), (18, 8, 10), (110, 30, 20), 7),
    ("zap", "ZAP", (255, 250, 90), (255, 160, 0), (20, 14, 6), (110, 70, 0), 8),
]


def font(size, i=0):
    try:
        return ImageFont.truetype(FONTS[i % len(FONTS)], size)
    except OSError:
        return ImageFont.truetype(FONTS[1], size)


def gradient(w, h, top, bot):
    g = Image.new("RGBA", (w, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[k] * (1 - t) + bot[k] * t) for k in range(3)) + (255,)
        for x in range(w):
            px[x, y] = c
    return g


def letters_mask(word, rnd, fi):
    """the word as a mask: each letter rotated a little, bumped up or down, squeezed together so they overlap"""
    n = max(1, len(word.replace(" ", "")))
    size = int(min(360, 1500 / max(3.2, len(word) * 0.95)))
    f = font(size, fi)
    mask = Image.new("L", (W, H), 0)
    x = 70
    total = sum((f.getbbox(ch)[2] - f.getbbox(ch)[0]) * 0.86 if ch != " " else size * 0.35 for ch in word)
    scale = min(1.0, (W - 140) / max(1, total))
    if scale < 1.0:
        size = int(size * scale)
        f = font(size, fi)
    total = sum((f.getbbox(ch)[2] - f.getbbox(ch)[0]) * 0.86 if ch != " " else size * 0.35 for ch in word)
    x = (W - total) / 2
    base = H * 0.5
    for i, ch in enumerate(word):
        if ch == " ":
            x += size * 0.35
            continue
        bb = f.getbbox(ch)
        cw, chh = bb[2] - bb[0], bb[3] - bb[1]
        tile = Image.new("L", (int(cw * 1.6) + 40, int(chh * 1.6) + 40), 0)
        ImageDraw.Draw(tile).text((20 - bb[0] + cw * 0.3, 20 - bb[1] + chh * 0.3), ch, font=f, fill=255)
        tile = tile.rotate(rnd.uniform(-14, 14), resample=Image.BICUBIC, expand=False)
        dy = rnd.uniform(-0.09, 0.09) * size + math.sin(i * 1.3) * size * 0.05
        mask.paste(255, (int(x - cw * 0.3 - 20), int(base - chh * 0.8 - 20 + dy)), tile)
        x += cw * 0.86
    return mask


def grow(mask, px):
    return mask.filter(ImageFilter.MaxFilter(px * 2 + 1)) if px > 0 else mask


def piece(name, word, top, bot, ink, drop, seed):
    rnd = random.Random(seed)
    letters = letters_mask(word, rnd, seed)
    # bubble the letters: round them off
    soft = letters.filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 110 else 0)
    outline = grow(soft, 13)
    drop_m = ImageChops.offset(outline, 16, 18)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # the 3D drop, then the black outline over it
    img.paste(Image.new("RGBA", (W, H), drop + (255,)), (0, 0), drop_m)
    img.paste(Image.new("RGBA", (W, H), ink + (255,)), (0, 0), outline)
    # a thin bright edge inside the outline
    edge = grow(soft, 4)
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 255)), (0, 0), edge)
    # the gradient fill
    img.paste(gradient(W, H, top, bot), (0, 0), soft)
    # fill texture: diagonal sprayed stripes, a lighter band and spatter, inside the letters only
    stripes = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(stripes)
    for k in range(-H, W, 46):
        sd.line([(k, H), (k + H, 0)], fill=60, width=12)
    stripes = ImageChops.multiply(stripes, soft)
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 255)), (0, 0), stripes)
    # highlight dabs (white ovals on the upper left of the letters)
    hl = Image.new("L", (W, H), 0)
    hd = ImageDraw.Draw(hl)
    bbox = soft.getbbox() or (0, 0, W, H)
    for _ in range(14):
        x = rnd.uniform(bbox[0], bbox[2])
        y = rnd.uniform(bbox[1], bbox[1] + (bbox[3] - bbox[1]) * 0.45)
        hd.ellipse([x - 16, y - 6, x + 16, y + 6], fill=230)
    hl = ImageChops.multiply(hl, soft.filter(ImageFilter.MinFilter(15)))
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 255)), (0, 0), hl)
    # drips from the bottom of the letters, in the outline's colour then the fill's
    dr = ImageDraw.Draw(img)
    cols = [x for x in range(bbox[0] + 10, bbox[2] - 10, 3) if soft.getpixel((x, min(H - 1, bbox[3] - 6))) > 0]
    for _ in range(9):
        if not cols:
            break
        x = rnd.choice(cols)
        y = bbox[3] - 8
        while y < H - 2 and soft.getpixel((x, y)) > 0:
            y += 1
        L = rnd.uniform(30, 110)
        wdt = rnd.uniform(7, 13)
        dr.rounded_rectangle([x - wdt / 2 - 5, y - 10, x + wdt / 2 + 5, y + L + 5], radius=8, fill=ink + (255,))
        dr.rounded_rectangle([x - wdt / 2, y - 14, x + wdt / 2, y + L], radius=6, fill=bot + (255,))
    # stars and sparkles round the piece
    for _ in range(4):
        cx, cy = rnd.uniform(40, W - 40), rnd.choice([rnd.uniform(20, bbox[1] - 10 if bbox[1] > 40 else 40), rnd.uniform(min(H - 40, bbox[3] + 10), H - 20)])
        r = rnd.uniform(14, 30)
        pts = []
        for k in range(10):
            a = math.pi / 2 + k * math.pi / 5
            rr = r if k % 2 == 0 else r * 0.42
            pts.append((cx + math.cos(a) * rr, cy - math.sin(a) * rr))
        dr.polygon(pts, fill=ink + (255,))
        pts2 = [((p[0] - cx) * 0.7 + cx, (p[1] - cy) * 0.7 + cy) for p in pts]
        dr.polygon(pts2, fill=(255, 255, 255, 255))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".png")
    img.save(path, optimize=True)
    return path


if __name__ == "__main__":
    only = sys.argv[1:]
    for p in PIECES:
        if not only or p[0] in only:
            print(piece(*p))
