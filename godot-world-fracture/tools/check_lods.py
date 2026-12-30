#!/usr/bin/env python3
"""Read-only LOD audit: how every .glb is covered at distance.
  engine = the .import has meshes/generate_lods=true (Godot's own; OFF on purpose for many: it tore the buildings, AGENTS.md)
  made   = a sibling <name>-lod.glb exists (tools/make_lod.py, drawn beyond 70 m by street_slice.prop())
  none   = neither: a candidate for tools/make_lod.py when it is a heavy prop that appears many times
Prints counts per folder and the heaviest uncovered files. Changes nothing."""
import os, collections
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
rows = []
for d, _, fs in os.walk(root):
    if "/.godot" in d:
        continue
    for f in fs:
        if f.endswith(".glb") and not f.endswith("-lod.glb"):
            p = os.path.join(d, f)
            imp = p + ".import"
            eng = os.path.exists(imp) and "meshes/generate_lods=true" in open(imp, errors="ignore").read()
            made = os.path.exists(p[:-4] + "-lod.glb")
            rows.append((os.path.relpath(d, root), f, os.path.getsize(p), eng, made))
by = collections.defaultdict(lambda: [0, 0, 0, 0])
for d, f, sz, eng, made in rows:
    k = by[d]
    k[0] += 1
    k[1] += eng
    k[2] += made
    k[3] += (not eng and not made)
print("%-34s %5s %7s %6s %6s" % ("folder", "glb", "engine", "made", "none"))
for d, k in sorted(by.items(), key=lambda kv: -kv[1][3])[:18]:
    print("%-34s %5d %7d %6d %6d" % (d, *k))
tot = [sum(k[i] for k in by.values()) for i in range(4)]
print("%-34s %5d %7d %6d %6d" % ("TOTAL", *tot))
print("\nheaviest with no LOD at all (>1.5 MB):")
for d, f, sz, eng, made in sorted(rows, key=lambda r: -r[2])[:400]:
    if not eng and not made and sz > 1.5e6:
        print("  %5.1f MB  %s/%s" % (sz / 1e6, d, f))
