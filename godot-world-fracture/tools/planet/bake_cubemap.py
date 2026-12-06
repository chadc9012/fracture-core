#!/usr/bin/env python3
"""Planet cube map (owner, Dec 3: the cube-sphere projection from the terrain references).
Resamples textures/planet/veyra.jpg (equirectangular, pinched at both poles) onto the six faces of a cube, so the globe
(scripts/world/cube_sphere.gd + shaders/planet_cube.gdshader) samples it by direction with no pole pinch and even texel size
everywhere. Output data/planet/veyra_cube.jpgb: a 3 x 2 grid of 1024 px faces, row 0 = +X -X +Y, row 1 = -Y +Z -Z.
The source is read exactly as Godot's SphereMesh UVs map it: u = atan2(x, z) / tau, v = acos(y) / pi (row 0 = north).
Run from godot-world-fracture/:  python3 tools/planet/bake_cubemap.py"""
import os, numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

S = 1024
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = np.asarray(Image.open(os.path.join(ROOT, "textures/planet/veyra.jpg")).convert("RGB")).astype(np.float32)
H, W, _ = src.shape

def face_dirs(f):
    c = (np.arange(S) + 0.5) / S * 2 - 1
    sc, tc = np.meshgrid(c, c)            # sc across columns, tc down rows
    one = np.ones_like(sc)
    return [(one, -tc, -sc), (-one, -tc, sc), (sc, one, tc), (sc, -one, -tc), (sc, -tc, one), (-sc, -tc, -one)][f]

out = np.zeros((2 * S, 3 * S, 3), np.uint8)
for f in range(6):
    x, y, z = face_dirs(f)
    n = np.sqrt(x * x + y * y + z * z)
    x, y, z = x / n, y / n, z / n
    u = (np.arctan2(x, z) / (2 * np.pi)) % 1.0
    v = np.arccos(np.clip(y, -1, 1)) / np.pi
    px = u * W - 0.5
    py = v * H - 0.5
    ch = [map_coordinates(src[..., k], [py, px], order=1, mode="grid-wrap") for k in range(3)]
    img = np.clip(np.stack(ch, -1), 0, 255).astype(np.uint8)
    r, c = divmod(f, 3)
    out[r * S:(r + 1) * S, c * S:(c + 1) * S] = img
os.makedirs(os.path.join(ROOT, "data", "planet"), exist_ok=True)
dst = os.path.join(ROOT, "data", "planet", "veyra_cube.jpgb")
Image.fromarray(out).save(dst, format="JPEG", quality=92)
print(dst, os.path.getsize(dst) // 1024, "KB")
