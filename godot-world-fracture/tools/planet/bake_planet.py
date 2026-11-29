"""Paints the globe's surface from data/planet_layout.json (owner, Nov 29: "the map has empty spaces spread out regions
more continents ... make map look more like destiny and gta together").

The old globe was the owner's board painting with the continents' names lettered into it, all on one side of the planet.
This paints Veyra from the layout instead: a land mass round every continent (archipelagos for the island lands, a reef
shelf for undersea Thalassia), coloured by its climate (cities, forests, farmland, ice, desert, crystal, lava, swamp,
storm rock), relief shading, shallow-to-deep oceans, polar caps and a thin veil of cloud. No lettering: the game draws
the names. Deterministic (fixed seeds), equirectangular 4096 x 2048 for Godot's SphereMesh (u = 0.5 + lon / 360,
v = 0 at the north pole; longitude 0 faces -Z, east is -X - scripts/data.gd lat_lon_to_vec).

    python3 tools/planet/bake_planet.py [out.jpg]      (default textures/planet/veyra.jpg; numpy + Pillow)
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
W, H = 4096, 2048

# continent -> (biome, size in degrees, shape) ; shape: land | islands | reef | floating
KIND = {
    "nexus-city": ("city", 15, "land"), "neon-city": ("neon", 13, "land"), "verdant-forest": ("forest", 15, "land"),
    "thalassia": ("reef", 13, "reef"), "frost-spire": ("polar", 15, "land"), "scorched-plains": ("desert", 15, "land"),
    "wastelands": ("dust", 16, "land"), "crystal-badlands": ("crystal", 13, "land"), "storm-islands": ("storm", 12, "islands"),
    "shattered-reefs": ("isles", 12, "islands"), "ember-peaks": ("lava", 14, "land"), "shrouded-swamps": ("swamp", 14, "land"),
    "goldenreach": ("plains", 13, "land"), "eldergrove": ("oldwood", 13, "land"), "heartlands": ("city", 13, "land"),
    "frostveil": ("ice", 15, "land"), "aurora-gate": ("polar", 12, "land"), "horizon-gate": ("canyon", 13, "land"),
    "skyhaven": ("isles", 9, "floating"), "azure-isles": ("tropic", 11, "islands"),
}
# biome -> (lowland, upland, accent) RGB 0..1
PAL = {
    "city": ((0.30, 0.42, 0.24), (0.40, 0.44, 0.32), (0.58, 0.58, 0.56)),
    "neon": ((0.22, 0.30, 0.22), (0.32, 0.34, 0.30), (0.52, 0.48, 0.58)),
    "forest": ((0.16, 0.34, 0.16), (0.24, 0.40, 0.20), (0.34, 0.48, 0.26)),
    "oldwood": ((0.10, 0.26, 0.14), (0.18, 0.32, 0.18), (0.30, 0.40, 0.24)),
    "plains": ((0.62, 0.56, 0.28), (0.48, 0.52, 0.26), (0.74, 0.64, 0.34)),
    "polar": ((0.84, 0.88, 0.92), (0.94, 0.96, 0.98), (0.70, 0.78, 0.86)),
    "ice": ((0.88, 0.92, 0.96), (0.97, 0.98, 1.00), (0.74, 0.84, 0.92)),
    "desert": ((0.78, 0.62, 0.36), (0.70, 0.50, 0.28), (0.86, 0.72, 0.46)),
    "dust": ((0.66, 0.54, 0.38), (0.56, 0.44, 0.30), (0.76, 0.64, 0.46)),
    "canyon": ((0.70, 0.38, 0.22), (0.56, 0.28, 0.18), (0.82, 0.52, 0.32)),
    "crystal": ((0.36, 0.30, 0.44), (0.46, 0.38, 0.58), (0.70, 0.52, 0.95)),
    "lava": ((0.16, 0.12, 0.11), (0.26, 0.20, 0.18), (1.00, 0.36, 0.10)),
    "swamp": ((0.22, 0.28, 0.14), (0.28, 0.32, 0.18), (0.36, 0.40, 0.22)),
    "storm": ((0.26, 0.32, 0.28), (0.40, 0.42, 0.40), (0.52, 0.54, 0.54)),
    "isles": ((0.30, 0.44, 0.24), (0.52, 0.50, 0.38), (0.84, 0.78, 0.58)),
    "tropic": ((0.22, 0.50, 0.24), (0.36, 0.52, 0.28), (0.92, 0.86, 0.64)),
    "reef": ((0.30, 0.46, 0.28), (0.44, 0.50, 0.34), (0.86, 0.80, 0.60)),
}

rng = np.random.default_rng(7)


def lattice(n):
    return rng.random((n, n, n)).astype(np.float32)


def value_noise(x, y, z, grid, freq):
    """trilinear value noise on a periodic 3D lattice (x, y, z in -1..1)"""
    n = grid.shape[0]
    fx, fy, fz = (x + 1.5) * freq, (y + 1.5) * freq, (z + 1.5) * freq
    ix, iy, iz = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64), np.floor(fz).astype(np.int64)
    tx, ty, tz = fx - ix, fy - iy, fz - iz
    tx, ty, tz = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty), tz * tz * (3 - 2 * tz)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                v = grid[(ix + dx) % n, (iy + dy) % n, (iz + dz) % n]
                w = (tx if dx else 1 - tx) * (ty if dy else 1 - ty) * (tz if dz else 1 - tz)
                out = out + v * w
    return out


def fbm(x, y, z, octaves, base, seed_grids):
    total, amp, norm = 0, 1.0, 0
    for o in range(octaves):
        total = total + value_noise(x, y, z, seed_grids[o], base * (2 ** o)) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "textures/planet/veyra.jpg")
    lay = json.load(open(os.path.join(ROOT, "data/planet_layout.json")))
    pos = lay["positions"]
    lon = (np.arange(W, dtype=np.float32) + 0.5) / W * 360.0 - 180.0
    lat = 90.0 - (np.arange(H, dtype=np.float32) + 0.5) / H * 180.0
    LON, LAT = np.meshgrid(np.radians(lon), np.radians(lat))
    # unit vectors (any consistent frame: the noise only needs to be seamless)
    X = np.cos(LAT) * np.sin(LON)
    Y = np.sin(LAT)
    Z = np.cos(LAT) * np.cos(LON)
    grids = [lattice(64) for _ in range(8)]
    warp = fbm(X, Y, Z, 4, 2.0, grids[:4]) - 0.5
    detail = fbm(X * 1.3, Y * 1.3, Z * 1.3, 6, 6.0, grids[2:8])
    fine = fbm(Y, Z, X, 4, 24.0, grids[4:8])
    land = np.full((H, W), -1.0, np.float32)
    owner = np.full((H, W), -1, np.int32)
    ids = list(pos.keys())
    lobe_rng = np.random.default_rng(11)
    for k, cid in enumerate(ids):
        biome, size, shape = KIND.get(cid, ("forest", 12, "land"))
        # three lobes round the centre (an irregular outline, not a disc); the distance is to the nearest lobe, scaled
        d = None
        for j in range(3):
            la0, lo0 = pos[cid]
            if j:
                a = lobe_rng.uniform(0, 2 * math.pi)
                r = lobe_rng.uniform(0.35, 0.7) * size
                la0 = la0 + math.sin(a) * r
                lo0 = lo0 + math.cos(a) * r / max(math.cos(math.radians(la0)), 0.3)
            la, lo = math.radians(la0), math.radians(lo0)
            cx, cy, cz = math.cos(la) * math.sin(lo), math.sin(la), math.cos(la) * math.cos(lo)
            dj = np.degrees(np.arccos(np.clip(X * cx + Y * cy + Z * cz, -1, 1))) * (1.0 if j == 0 else lobe_rng.uniform(1.15, 1.5))
            d = dj if d is None else np.minimum(d, dj)
        dd = d + warp * size * 2.2
        if shape == "land":
            f = 1.0 - dd / size + (detail - 0.5) * 0.9
        elif shape == "islands":
            f = 1.0 - dd / size + (fine - 0.5) * 2.6 + (detail - 0.5) * 0.8 - 0.25
        elif shape == "floating":
            f = 1.0 - dd / size + (fine - 0.5) * 2.4 - 0.35
        else:  # reef: a wide shallow shelf with a few islets
            f = (1.0 - dd / size) * 0.55 + (fine - 0.5) * 1.6 - 0.32
        take = f > land
        land = np.where(take, f, land)
        owner = np.where(take, k, owner)
    is_land = land > 0.0
    # height for relief: the land field plus detail
    hgt = np.clip(land, 0, 1.5) * 0.6 + detail * 0.8 + fine * 0.25
    # hillshade from the height's slope (light from the north-west), lon step scaled by cos(lat)
    gy, gx = np.gradient(hgt)
    gx = gx / np.maximum(np.cos(LAT), 0.15)
    shade = np.clip(1.0 + (-gx * 0.7 + gy * 0.7) * 38.0, 0.55, 1.35)
    img = np.zeros((H, W, 3), np.float32)
    # oceans: shallow turquoise at the coast to deep navy offshore
    depth = np.clip(-land, 0, 1.2)
    shallow = np.array([0.10, 0.42, 0.50])
    mid = np.array([0.04, 0.20, 0.36])
    deep = np.array([0.02, 0.07, 0.17])
    t1 = np.clip(depth / 0.18, 0, 1)[..., None]
    t2 = np.clip((depth - 0.18) / 0.6, 0, 1)[..., None]
    sea = shallow * (1 - t1) + mid * t1
    sea = sea * (1 - t2) + deep * t2
    sea = sea * (0.92 + (fine[..., None] - 0.5) * 0.18)
    img = np.where(is_land[..., None], 0, sea)
    # land by biome
    for k, cid in enumerate(ids):
        biome = KIND.get(cid, ("forest",))[0]
        lo_c, hi_c, acc = (np.array(c) for c in PAL[biome])
        m = is_land & (owner == k)
        if not m.any():
            continue
        h = np.clip((hgt - 0.35) * 1.6, 0, 1)[..., None]
        col = lo_c * (1 - h) + hi_c * h
        if biome in ("city", "neon"):
            # districts: grey grids in patches
            urb = (fine > 0.58) & (detail > 0.5) & (land > 0.25)
            col = np.where(urb[..., None], acc * (0.85 + (fine[..., None] - 0.5)), col)
        elif biome == "plains":
            patch = np.sin(X * 900) * np.sin(Z * 900) > 0
            col = np.where(patch[..., None], col * 1.06, col * 0.92)
        elif biome in ("crystal", "lava"):
            vein = np.abs(fine - 0.5) < (0.018 if biome == "lava" else 0.012)
            col = np.where(vein[..., None], acc, col)
        elif biome in ("isles", "tropic", "reef"):
            beach = land < 0.12
            col = np.where(beach[..., None], acc, col)
        col = col * (0.9 + (detail[..., None] - 0.5) * 0.35)
        img = np.where(m[..., None], col * shade[..., None], img)
    # snow on the high ground of the cold lands only, and the polar caps
    cold = np.isin(owner, [k for k, cid in enumerate(ids) if KIND.get(cid, ("",))[0] in ("polar", "ice", "storm")])
    snowy = is_land & cold & (hgt > 0.9)
    img = np.where(snowy[..., None], img * 0.3 + np.array([0.92, 0.94, 0.96]) * 0.7, img)
    alat = np.abs(np.degrees(LAT))
    cap = np.clip((alat - 78 + (detail - 0.5) * 10) / 4, 0, 1)[..., None]
    img = img * (1 - cap) + np.array([0.93, 0.95, 0.98]) * cap
    # a thin veil of cloud swirls (the atmosphere shell adds the haze)
    cl = fbm(X * 1.7 + 3, Y * 1.7, Z * 1.7 - 2, 5, 3.0, grids[1:6])
    cl = np.clip((cl - 0.56) * 3.2, 0, 1) * 0.42
    img = img * (1 - cl[..., None]) + np.array([0.95, 0.97, 1.0]) * cl[..., None]
    img = np.clip(img, 0, 1)
    # lon 0 is the image centre (u = 0.5 + lon / 360) and east runs to the right of the painting
    os.makedirs(os.path.dirname(out), exist_ok=True)
    Image.fromarray((img * 255).astype(np.uint8)).save(out, quality=88, optimize=True)
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
