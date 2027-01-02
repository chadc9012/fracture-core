#!/usr/bin/env python3
"""After tools/bake_impostor.gd: bleeds each view's leaf colour into its transparent pixels (so linear filtering and mipmaps
never pull in black) and writes the silhouette band profile (the union of all eight views) into <kind>-impostor.json, which
region_flora.gd cuts the billboard mesh to.   python3 tools/impostor_post.py conifer broadleaf birch"""
import json, os, sys
import numpy as np
from PIL import Image
try:
    from scipy import ndimage
except ImportError:
    ndimage = None
DIR = os.path.join(os.path.dirname(__file__), "..", "models", "foliage")
PAD = 0.012

def main(kind):
    png = os.path.join(DIR, f"{kind}-impostor.png")
    meta_p = os.path.join(DIR, f"{kind}-impostor.json")
    meta = json.load(open(meta_p))
    im = np.array(Image.open(png).convert("RGBA"))
    cell, bands = meta["cell"], meta["bands"]
    a = im[..., 3] > 127
    rgb = im[..., :3].astype(np.float32)
    # bleed: nearest opaque pixel's colour into the transparent ones
    if ndimage is not None:
        idx = ndimage.distance_transform_edt(~a, return_distances=False, return_indices=True)
        rgb = rgb[idx[0], idx[1]]
    else:
        filled = a.copy()
        for _ in range(24):
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                sh = np.roll(np.roll(rgb, dy, 0), dx, 1)
                shf = np.roll(np.roll(filled, dy, 0), dx, 1)
                take = (~filled) & shf
                rgb[take] = sh[take]
                filled |= take
    im[..., :3] = rgb.astype(np.uint8)
    Image.fromarray(im, "RGBA").save(png)
    # union of the views in one cell
    union = np.zeros((cell, cell), bool)
    for v in range(meta["views"]):
        cx, cy = (v % 4) * cell, (v // 4) * cell
        union |= a[cy:cy + cell, cx:cx + cell]
    prof = []
    for i in range(bands + 1):
        t = i / bands                       # 0 = top of the cell, 1 = bottom
        lo = max(0, int((t - 1.0 / bands) * cell))
        hi = min(cell, int((t + 1.0 / bands) * cell) + 1)
        cols = np.where(union[lo:hi].any(axis=0))[0]
        prof.append(None if len(cols) == 0 else [max(0.0, cols[0] / cell - PAD), min(1.0, (cols[-1] + 1) / cell + PAD)])
    meta["profile"] = prof
    json.dump(meta, open(meta_p, "w"))
    drawn = sum((r[1] - r[0]) for r in prof if r) / (bands + 1)
    print(f"{kind}: billboard covers {drawn * 100:.0f}% of its square ({100 - drawn * 100:.0f}% trimmed away)")

for k in sys.argv[1:]:
    main(k)
