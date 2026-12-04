#!/usr/bin/env python3
"""Bake each land's terrain detail (owner, Dec 3: the terrain pipeline from the attached references).

For every generated/maps/<id>.height.pngb (257 grid, the walking / collision surface) this
  1. upsamples the heights (bicubic) to a fine grid,
  2. runs grid hydraulic (pipe model: rain, flux, velocity, capacity, erode / deposit, transport, evaporation) and thermal
     (talus) erosion on the natural land only (urban / paved / town / water are left alone),
  3. adds the eroded detail back as a displacement that exists ONLY in a baked normal map - the mesh, the walk surface and
     every height callable stay exactly as they were,
  4. writes data/terrain/<id>.bake.pngb: RGBA 1024 px, R,G = the normal's x,z (n * 0.5 + 0.5, y rebuilt in the shader),
     B = deposit / silt (0..1), A = flow (0..1, the gullies water would take).
Run:  python3 tools/bake_terrain.py [land ...]     (from godot-world-fracture/; needs numpy, scipy, Pillow)
Deterministic (fixed seeds), so a re-bake only changes when the maps do.
"""
import json, sys, glob, os
import numpy as np
from PIL import Image
from scipy.ndimage import zoom, gaussian_filter, uniform_filter, binary_erosion, map_coordinates

OUT = 1024          # baked texture size
ERO = 513           # erosion grid
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
GEN = os.path.join(ROOT, "generated")
SKIP_COVERS = ("urban", "paved", "town", "deep", "sea", "shallow", "lake", "river", "reef", "lava", "magma")


def load_heights(land, md):
    hd = md["heights"]
    n, lo, hi = hd["n"], hd["lo"], hd["hi"]
    im = np.asarray(Image.open(os.path.join(GEN, "maps", land + ".height.pngb")).convert("RGB")).astype(np.float64)
    q = im[..., 0] * 256 + im[..., 1]
    return lo + (hi - lo) * q / 65535.0


def resample(a, n):
    return zoom(a, n / a.shape[0], order=3, mode="nearest")[:n, :n]


def natural_mask(land, n):
    styles = json.load(open(os.path.join(GEN, "styles.json")))
    covers = styles["covers"]
    dat = np.asarray(Image.open(os.path.join(GEN, "maps", land + ".data.pngb")).convert("RGB"))[..., 0]
    skip = np.zeros(256, bool)
    for i, c in enumerate(covers):
        if c in SKIP_COVERS:
            skip[i] = True
    sk = skip[dat].astype(np.float32)
    sk = zoom(sk, n / sk.shape[0], order=1)[:n, :n]
    w = 1.0 - np.clip(gaussian_filter(sk, 3.0) * 1.6, 0, 1)
    return w


def fbm(n, seed, octs=5, base=6.0):
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n))
    amp = 1.0
    tot = 0.0
    for o in range(octs):
        g = int(base * 2 ** o) + 2
        out += amp * zoom(rng.random((g, g)), n / g, order=3, mode="wrap")[:n, :n]
        tot += amp
        amp *= 0.5
    return out / tot - 0.5


def shift(a, dy, dx):
    """a sampled at (y+dy, x+dx) with clamped edges"""
    p = np.pad(a, 1, mode="edge")
    return p[1 + dy:1 + dy + a.shape[0], 1 + dx:1 + dx + a.shape[1]]


def hydraulic(h0, cell, drops, seed, weight):
    """Particle hydraulic erosion (Beyer / Lague style) run as batches of droplets in numpy: each drop rolls downhill with
    inertia, picks up silt up to its capacity (speed x water x drop in height), lays it down where it slows. Cuts dendritic
    gullies and lays fans. Heights are worked in cell units. Returns (height m, silt, flow)."""
    n = h0.shape[0]
    h = (h0 / cell).copy()
    dep = np.zeros(n * n)
    flow = np.zeros(n * n)
    rng = np.random.default_rng(seed)
    inertia, cap_k, min_slope, ero_k, dep_k, evap, grav = 0.12, 5.0, 0.02, 0.18, 0.28, 0.02, 4.0
    R = 2
    off = [(dy, dx, np.exp(-(dy * dy + dx * dx) / 2.2)) for dy in range(-R, R + 1) for dx in range(-R, R + 1)]
    wsum = sum(o[2] for o in off)
    ok = np.argwhere(weight > 0.5)
    if len(ok) == 0:                      # all water / city: nothing for rain to cut
        return h0.copy(), dep.reshape(n, n), flow.reshape(n, n)
    batch = 20000
    for bi in range(max(1, drops // batch)):
        pick = ok[rng.integers(0, len(ok), batch)]
        y = pick[:, 0] + rng.random(batch)
        x = pick[:, 1] + rng.random(batch)
        dy = np.zeros(batch); dx = np.zeros(batch)
        vel = np.ones(batch); water = np.ones(batch); sed = np.zeros(batch)
        alive = np.ones(batch, bool)
        for step in range(34):
            iy = np.clip(y.astype(int), 0, n - 2); ix = np.clip(x.astype(int), 0, n - 2)
            fy = y - iy; fx = x - ix
            i00 = iy * n + ix
            hf = h.ravel()
            h00, h10, h01, h11 = hf[i00], hf[i00 + n], hf[i00 + 1], hf[i00 + n + 1]
            gy = (h10 - h00) * (1 - fx) + (h11 - h01) * fx
            gx = (h01 - h00) * (1 - fy) + (h11 - h10) * fy
            hold = h00 * (1 - fy) * (1 - fx) + h10 * fy * (1 - fx) + h01 * (1 - fy) * fx + h11 * fy * fx
            dy = dy * inertia - gy * (1 - inertia)
            dx = dx * inertia - gx * (1 - inertia)
            ln = np.hypot(dy, dx)
            alive &= ln > 1e-6
            ln = np.maximum(ln, 1e-9)
            dy /= ln; dx /= ln
            ny, nx = y + dy, x + dx
            alive &= (ny >= 1) & (ny < n - 2) & (nx >= 1) & (nx < n - 2)
            if not alive.any():
                break
            ny = np.clip(ny, 1, n - 3); nx = np.clip(nx, 1, n - 3)
            jy = ny.astype(int); jx = nx.astype(int); gy2 = ny - jy; gx2 = nx - jx
            j00 = jy * n + jx
            hnew = hf[j00] * (1 - gy2) * (1 - gx2) + hf[j00 + n] * gy2 * (1 - gx2) + hf[j00 + 1] * (1 - gy2) * gx2 + hf[j00 + n + 1] * gy2 * gx2
            dh = np.clip(hnew - hold, -3.0, 3.0)   # a sheer step (a wall of the map's data) must not launch the drop
            cap = np.maximum(-dh, min_slope) * vel * water * cap_k
            drop_it = (sed > cap) | (dh > 0)
            amt = np.where(drop_it, np.where(dh > 0, np.minimum(dh, sed), (sed - cap) * dep_k),
                           np.minimum(np.minimum((cap - sed) * ero_k, np.maximum(-dh, 0)), 0.25))
            amt = np.where(alive, amt, 0.0)
            # deposit: bilinear on the cell the drop leaves; erode: a soft brush round it
            dmask = drop_it & alive
            da = np.where(dmask, amt, 0.0)
            for (cy, cx, wt) in ((0, 0, (1 - fy) * (1 - fx)), (1, 0, fy * (1 - fx)), (0, 1, (1 - fy) * fx), (1, 1, fy * fx)):
                idx = (iy + cy) * n + ix + cx
                h += np.bincount(idx, weights=da * wt, minlength=n * n).reshape(n, n)
                dep += np.bincount(idx, weights=da * wt, minlength=n * n)
            ea = np.where(~drop_it & alive, amt, 0.0)
            for (oy, ox, wt) in off:
                yy2 = np.clip(iy + oy, 0, n - 1); xx2 = np.clip(ix + ox, 0, n - 1)
                h -= np.bincount(yy2 * n + xx2, weights=ea * wt / wsum, minlength=n * n).reshape(n, n)
            flow += np.bincount(i00, weights=np.where(alive, water * np.minimum(vel, 3.0), 0.0), minlength=n * n)
            sed = np.where(drop_it, sed - amt, sed + amt)
            vel = np.minimum(np.sqrt(np.maximum(vel * vel - dh * grav, 0.0)), 4.0)
            water *= (1 - evap)
            y, x = ny, nx
    return h * cell, dep.reshape(n, n), flow.reshape(n, n)


def thermal(h, cell, iters, talus_deg=38.0):
    t = np.tan(np.radians(talus_deg)) * cell
    h = h.copy()
    for _ in range(iters):
        delta = np.zeros_like(h)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nb = shift(h, dy, dx)
            diff = h - nb
            m = np.maximum(diff - t, 0) * 0.25
            delta -= m
            delta += shift(m, -dy, -dx)
        h += delta * 0.5
    return h


def bake(land):
    md = json.load(open(os.path.join(GEN, "maps", land + ".json")))
    span = float(md["bounds"]["span"])
    h257 = load_heights(land, md)
    seed = sum(ord(c) * (i + 1) for i, c in enumerate(land))
    he = resample(h257, ERO)
    cell_e = span / (ERO - 1)
    w_e = natural_mask(land, ERO)
    rng_amp = float(np.ptp(h257))
    # rock roughness: a little fractal relief where the ground is steep, then the water works it
    gx, gy = np.gradient(he, cell_e)
    slope = np.clip(np.hypot(gx, gy), 0, 2.0)
    rough = fbm(ERO, seed, 6, 8.0) * (0.25 + 1.6 * slope) * 1.2
    start = he
    h1, dep, flow = hydraulic(start, cell_e, 300000, seed, w_e)
    h2 = thermal(h1, cell_e, 12)
    # the eroded field is trusted only where the land is natural and stays within a few metres of the real ground
    d = h2 - he
    hp = d - gaussian_filter(d, 18.0)          # the mesh already has the shape: keep only what is finer than ~20 cells
    detail = 1.2 * np.tanh(hp / 1.2) * w_e     # soft-limited, so deep gullies keep their round bottoms
    fine = zoom(he + detail, (OUT + 1) / ERO, order=3, mode="nearest")[:OUT + 1, :OUT + 1]
    fine += zoom(rough * w_e, (OUT + 1) / ERO, order=1)[:OUT + 1, :OUT + 1] * 0.35
    fine += fbm(OUT + 1, seed + 9, 3, 90.0) * 0.06 * zoom(w_e, (OUT + 1) / ERO, order=1)[:OUT + 1, :OUT + 1]
    cell = span / OUT
    gx = (np.roll(fine, -1, 1) - np.roll(fine, 1, 1)) / (2 * cell)
    gz = (np.roll(fine, -1, 0) - np.roll(fine, 1, 0)) / (2 * cell)
    nx, ny, nz = -gx, np.ones_like(gx), -gz
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx, nz = nx / ln, nz / ln
    sl = lambda a: a[:OUT, :OUT]
    z = lambda a: zoom(a, (OUT) / a.shape[0], order=1)[:OUT, :OUT]
    dep_n = np.clip(z(gaussian_filter(dep, 1.0)) / (np.percentile(dep, 99.5) + 1e-9), 0, 1)
    flo_n = np.clip(z(gaussian_filter(flow, 1.0)) / (np.percentile(flow, 99.5) + 1e-9), 0, 1)
    rgba = np.stack([sl(nx) * 0.5 + 0.5, sl(nz) * 0.5 + 0.5, dep_n, flo_n], -1)
    img = Image.fromarray((np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    out = os.path.join(ROOT, "data", "terrain", land + ".bake.pngb")
    img.save(out, format="PNG", optimize=True)
    return out, os.path.getsize(out), float(np.abs(detail).max())


if __name__ == "__main__":
    lands = sys.argv[1:] or [os.path.basename(p)[:-5] for p in sorted(glob.glob(os.path.join(GEN, "maps", "*.json"))) if not p.endswith("index.json")]
    for l in lands:
        o, sz, mx = bake(l)
        print(l, o, "%.0f KB" % (sz / 1024), "detail max %.2f m" % mx, flush=True)
