#!/usr/bin/env python3
"""Builds textures/terrain_detail.jpg, the lands' ground-detail atlas (terrain3d.gdshader `detail`): a 4x2 grid of
Poly Haven CC0 colour maps from textures/pbr/, one per ground layer, and prints the per-layer means for region_3d.gd
`detail_mean` (sRGB 0..1, the shader divides them out so the regions' palettes stay).
  python3 tools/build_terrain_detail.py [size]      (size per layer, default 1024)
Layers: 0 forest floor, 1 mud and leaves, 2 sand, 3 burned ground, 4 rocky trail, 5 dirty concrete, 6 rock (steep), 7 gravel."""
import sys
from PIL import Image
import numpy as np
SETS = ["forest_ground_04", "brown_mud_leaves_01", "coast_sand_02", "burned_ground_01", "rocky_trail", "dirty_concrete", "rock_face_03", "gravel_concrete"]
S = int(sys.argv[1]) if len(sys.argv) > 1 else 1024
atlas = Image.new("RGB", (S * 4, S * 2))
means = []
for k, s in enumerate(SETS):
    im = Image.open(f"textures/pbr/{s}_diff.jpg").convert("RGB").resize((S, S), Image.LANCZOS)
    atlas.paste(im, ((k % 4) * S, (k // 4) * S))
    means.append((np.asarray(im).astype(np.float32) / 255).reshape(-1, 3).mean(0))
atlas.save("textures/terrain_detail.jpg", quality=90)
print(", ".join("Vector3(%.3f, %.3f, %.3f)" % tuple(m) for m in means))
