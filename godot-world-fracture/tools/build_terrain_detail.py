#!/usr/bin/env python3
"""Builds the lands' detail atlases from Poly Haven CC0 colour maps in textures/pbr/ (a 4x2 grid, one set a layer) and
prints the per-layer means for region_3d.gd (sRGB 0..1; the shaders divide them out so the regions' palettes stay).
  python3 tools/build_terrain_detail.py [size] [ground|walls]      (size per layer, default 1024; default ground)
ground -> textures/terrain_detail.jpg (terrain3d.gdshader `detail`, `detail_mean`): 0 forest floor, 1 mud and leaves,
  2 sand, 3 burned ground, 4 rocky trail, 5 dirty concrete, 6 rock (steep), 7 gravel.
walls -> textures/building_detail.jpg (building3d.gdshader `surf`, `surf_mean`): 0 concrete, 1 cracked concrete, 2 brick,
  3 plaster, 4 rusted sheet, 5 roof tiles, 6 factory wall, 7 roof concrete."""
import sys
from PIL import Image
import numpy as np
KIND = sys.argv[2] if len(sys.argv) > 2 else "ground"
SETS = {"ground": ["forest_ground_04", "brown_mud_leaves_01", "coast_sand_02", "burned_ground_01", "rocky_trail", "dirty_concrete", "rock_face_03", "gravel_concrete"],
	"walls": ["concrete_wall_008", "cracked_concrete_wall", "red_brick_03", "plastered_wall_04", "rusty_metal_sheet", "grey_roof_tiles", "factory_wall", "dirty_concrete"]}[KIND]
OUT = {"ground": "textures/terrain_detail.jpg", "walls": "textures/building_detail.jpg"}[KIND]
S = int(sys.argv[1]) if len(sys.argv) > 1 else 1024
atlas = Image.new("RGB", (S * 4, S * 2))
means = []
for k, s in enumerate(SETS):
    im = Image.open(f"textures/pbr/{s}_diff.jpg").convert("RGB").resize((S, S), Image.LANCZOS)
    atlas.paste(im, ((k % 4) * S, (k // 4) * S))
    means.append((np.asarray(im).astype(np.float32) / 255).reshape(-1, 3).mean(0))
atlas.save(OUT, quality=90)
print(", ".join("Vector3(%.3f, %.3f, %.3f)" % tuple(m) for m in means))
