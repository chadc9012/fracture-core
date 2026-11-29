"""Paints the globe's surface from the owner's planet art, with the continents spread over the planet (owner, Nov 29:
"spread out regions more continents ... so they space out on map", then of a procedural version: "i dont like how the
map looks" -> continents looked fake, "bring back my art").

The owner's board painting (public/maps/globe/veyra.jpg, exported as generated/veyra.jpgb) has all twelve continents
painted on one side of the planet, the rest filler. clean_art.py paints its name boxes and badges out (Nov 29, "fix
and clean up": moved round the globe they were cut off and soft, and doubled the markers' names); this cuts each
continent out of the cleaned painting - land only - and lays it down at its spread position from data/planet_layout.json, keeping its
shape and north-up (an azimuthal-equidistant move round the sphere, so it looks on the globe as it did). The eight
lands promoted to continents of their own are cut from unnamed painted land of the right kind (mirrored, so they do not
read as copies). Under them, an ocean in the painting's own navy and turquoise, shallows round every coast, wisps of
cloud and soft polar caps. Equirectangular 4096 x 2048 (Godot SphereMesh: u = 0.5 + lon / 360, v = 0 at the north pole).

    python3 tools/planet/bake_planet.py [art.jpg] [out.jpg]
        art defaults to generated/veyra.jpgb (bun scripts/export-godot-data.ts), out to textures/planet/veyra.jpg
"""
import io
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
W, H = 4096, 2048

# where each continent sits in the painting: (lat, lon, radius deg, kind) ; kind: land | sea (copied whole, for undersea
# Thalassia) ; the promoted lands come from unnamed painted land and are mirrored
SOURCE = {
    "frost-spire": (52, 15, 14, "land"),
    "shattered-reefs": (40, -27, 12, "land"),
    "storm-islands": (34, 50, 12, "land"),
    "crystal-badlands": (19, -40, 13, "land"),
    "nexus-city": (16, -3, 12, "land"),
    "neon-city": (8, 24, 8.5, "land"),
    "verdant-forest": (12, 55, 13.5, "land"),
    "scorched-plains": (-3, -40, 12.5, "land"),
    "wastelands": (-13, 2, 12, "land"),
    "thalassia": (-22, 52, 12, "sea"),
    "ember-peaks": (-36, -45, 13, "land"),
    "shrouded-swamps": (-45, 22, 13, "land"),
    # promoted lands: unnamed painted land of the right kind, clear of every painted name
    "goldenreach": (-17, 22, 7, "land"),
    "eldergrove": (23, 42, 7, "land"),
    "heartlands": (25, 8, 6.5, "land"),
    "frostveil": (46, 36, 6.5, "land"),
    "aurora-gate": (41, 5, 6, "land"),
    "horizon-gate": (-1, -25, 6.5, "land"),
    "skyhaven": (45, -12, 5.5, "land"),
    "azure-isles": (-9, 58, 6.5, "land"),
}
# laid down this much bigger than painted, so the continents fill the planet (the promoted lands a little less)
SCALE = 1.8
SCALE_PROMOTED = 1.7
MIRROR = {"goldenreach", "eldergrove", "heartlands", "frostveil", "aurora-gate", "horizon-gate", "skyhaven", "azure-isles"}
# the promoted lands get a nudge of colour toward their climate (gold fields, deep old forest, ice, red rock)
TINT = {"goldenreach": (1.12, 1.04, 0.78), "eldergrove": (0.85, 1.05, 0.85), "frostveil": (1.05, 1.07, 1.12),
        "aurora-gate": (0.95, 1.08, 1.06), "horizon-gate": (1.15, 0.88, 0.78)}

rng = np.random.default_rng(7)


def lattice(n):
    return rng.random((n, n, n)).astype(np.float32)


def value_noise(x, y, z, grid, freq):
    n = grid.shape[0]
    fx, fy, fz = (x + 1.5) * freq, (y + 1.5) * freq, (z + 1.5) * freq
    ix, iy, iz = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64), np.floor(fz).astype(np.int64)
    tx, ty, tz = fx - ix, fy - iy, fz - iz
    tx, ty, tz = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty), tz * tz * (3 - 2 * tz)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (tx if dx else 1 - tx) * (ty if dy else 1 - ty) * (tz if dz else 1 - tz)
                out = out + grid[(ix + dx) % n, (iy + dy) % n, (iz + dz) % n] * w
    return out


def fbm(x, y, z, octaves, base, grids):
    total, amp, norm = 0, 1.0, 0
    for o in range(octaves):
        total = total + value_noise(x, y, z, grids[o], base * (2 ** o)) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def sample(img, lat, lon):
    """bilinear sample of an equirectangular image at lat / lon (degrees, arrays)"""
    h, w, _ = img.shape
    u = ((lon + 180.0) / 360.0) * w - 0.5
    v = ((90.0 - lat) / 180.0) * h - 0.5
    u0 = np.floor(u).astype(np.int64)
    v0 = np.clip(np.floor(v).astype(np.int64), 0, h - 2)
    fu = (u - u0)[..., None]
    fv = np.clip(v - v0, 0, 1)[..., None]
    u0 %= w
    u1 = (u0 + 1) % w
    a = img[v0, u0] * (1 - fu) + img[v0, u1] * fu
    b = img[v0 + 1, u0] * (1 - fu) + img[v0 + 1, u1] * fu
    return a * (1 - fv) + b * fv


def main():
    # the owner's painting with its lettering painted out (clean_art.py; made on the spot when missing)
    art_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "generated/veyra_clean.png")
    if not os.path.exists(art_path):
        sys.path.insert(0, HERE)
        import clean_art
        sys.argv = [sys.argv[0]]
        clean_art.main()
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "textures/planet/veyra.jpg")
    art = np.asarray(Image.open(io.BytesIO(open(art_path, "rb").read())).convert("RGB"), np.float32) / 255.0
    lay = json.load(open(os.path.join(ROOT, "data/planet_layout.json")))
    pos = lay["positions"]
    lon = (np.arange(W, dtype=np.float32) + 0.5) / W * 360.0 - 180.0
    lat = 90.0 - (np.arange(H, dtype=np.float32) + 0.5) / H * 180.0
    LON, LAT = np.meshgrid(lon, lat)
    la, lo = np.radians(LAT), np.radians(LON)
    X, Y, Z = np.cos(la) * np.sin(lo), np.sin(la), np.cos(la) * np.cos(lo)
    grids = [lattice(64) for _ in range(8)]
    fine = fbm(X, Y, Z, 5, 5.0, grids[:5])
    wisp = fbm(X * 1.7 + 3, Y * 1.7, Z * 1.7 - 2, 5, 2.6, grids[2:7])

    # ---- the ocean, in the painting's own colours: the median of the painted sea (lon -60..90), darker and lighter
    pa = art[int(art.shape[0] * 0.15):int(art.shape[0] * 0.85), int(art.shape[1] * 0.34):int(art.shape[1] * 0.75)].reshape(-1, 3)
    sea_px = pa[(pa[:, 2] - np.maximum(pa[:, 0], pa[:, 1]) > 0.12) & (pa[:, 0] < 0.25)]
    sea_c = np.median(sea_px, axis=0) if len(sea_px) > 100 else np.array([0.05, 0.17, 0.38])
    deep = sea_c * 0.78
    mid = sea_c * 1.12
    img = deep + (mid - deep) * np.clip((fine - 0.35) * 2.2, 0, 1)[..., None]

    land_alpha = np.zeros((H, W), np.float32)
    layer = np.zeros((H, W, 3), np.float32)
    for cid, (slat, slon, rad, kind) in SOURCE.items():
        if cid not in pos:
            continue
        dlat, dlon = pos[cid]
        # angular distance and bearing of every output pixel from the new centre
        p1, l1 = math.radians(dlat), math.radians(dlon)
        cosd = np.sin(p1) * np.sin(la) + np.cos(p1) * np.cos(la) * np.cos(lo - l1)
        d = np.arccos(np.clip(cosd, -1, 1))
        k = SCALE_PROMOTED if cid in MIRROR else SCALE
        reach = math.radians((rad + (0 if cid in MIRROR else 1.5)) * k)
        m = d < reach
        if not m.any():
            continue
        dd = d[m] / k   # the distance from the centre in the painting
        brg = np.arctan2(np.sin(lo[m] - l1) * np.cos(la[m]), np.cos(p1) * np.sin(la[m]) - np.sin(p1) * np.cos(la[m]) * np.cos(lo[m] - l1))
        if cid in MIRROR:
            brg = -brg
        # the same distance and bearing from the centre in the painting
        p2, l2 = math.radians(slat), math.radians(slon)
        sp = np.arcsin(np.sin(p2) * np.cos(dd) + np.cos(p2) * np.sin(dd) * np.cos(brg))
        sl = l2 + np.arctan2(np.sin(brg) * np.sin(dd) * np.cos(p2), np.cos(dd) - np.sin(p2) * np.sin(sp))
        col = sample(art, np.degrees(sp), np.degrees(sl))
        if cid in TINT:
            col = np.clip(col * np.array(TINT[cid]), 0, 1)
        # land in the painting is anything that is not ocean blue; undersea Thalassia comes whole
        r, g, b = col[:, 0], col[:, 1], col[:, 2]
        # ocean in the painting: blue over green and red, and little red against the blue (purple crystal keeps its red)
        sea = np.clip((b - np.maximum(g, r) - 0.02) * 10.0, 0, 1) * np.clip((0.62 - r / np.maximum(b, 0.02)) * 4.0, 0, 1)
        landness = 1.0 - sea if kind == "land" else np.ones_like(r)
        bright = (r + g + b) / 3
        landness = np.maximum(landness, np.clip((bright - 0.7) * 5, 0, 1))  # snow and ice are land
        # a coast, not a disc: the painting's land runs on into its neighbours, so the cut wanders well inside the reach
        # with two scales of noise and fades over a short band
        rag = (fine[m] - 0.5) * 0.9 + (wisp[m] - 0.5) * 0.5
        edge = np.clip((reach * (0.8 + rag) - d[m]) / (reach * 0.12), 0, 1)
        a = landness * edge
        cur = land_alpha[m]
        take = a > cur
        lay_m = layer[m]
        lay_m[take] = col[take]
        layer[m] = lay_m
        land_alpha[m] = np.where(take, a, cur)

    # shallows: turquoise halo round every coast (a blurred, widened land mask)
    mask_img = Image.fromarray((land_alpha * 255).astype(np.uint8))
    halo = np.asarray(mask_img.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(14)), np.float32) / 255.0
    shallow = np.array([0.10, 0.52, 0.70])
    img = img + (shallow - img) * (np.clip(halo * 1.2, 0, 1) * 0.75)[..., None]
    soft = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(1.6)), np.float32)[..., None] / 255.0
    img = img * (1 - soft) + layer * soft
    # wisps of cloud and soft polar caps, as the painting has them
    cl = np.clip((wisp - 0.58) * 3.0, 0, 1) * 0.38
    img = img * (1 - cl[..., None]) + np.array([0.92, 0.95, 1.0]) * cl[..., None]
    cap = np.clip((np.abs(LAT) - 76 + (fine - 0.5) * 8) / 6, 0, 1)[..., None] * 0.85
    img = img * (1 - cap) + np.array([0.90, 0.93, 0.97]) * cap
    img = np.clip(img, 0, 1)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    # the painting is laid down larger than it was painted: a light unsharp mask brings its detail back
    final = Image.fromarray((img * 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(radius=2.2, percent=70, threshold=2))
    final.save(out, quality=90, optimize=True)
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
