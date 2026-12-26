#!/usr/bin/env python3
"""Art consistency audit (review step 5, Dec 25): scans every .glb (embedded textures, triangle counts) and every loose
texture, groups them by folder and flags outliers. Read-only; it never edits an asset.   python3 tools/check_art.py [--all]"""
import json, os, struct, sys, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = (".godot", "tests", "addons")
LOW, HIGH = 512, 4096

def img_size(b):
    if b[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", b[16:24])
    if b[:2] == b"\xff\xd8":
        i = 2
        while i < len(b) - 9:
            if b[i] != 0xFF: i += 1; continue
            m = b[i + 1]
            if 0xC0 <= m <= 0xCF and m not in (0xC4, 0xC8, 0xCC):
                h, w = struct.unpack(">HH", b[i + 5:i + 9]); return w, h
            i += 2 + struct.unpack(">H", b[i + 2:i + 4])[0]
    return None

def glb(path):
    d = open(path, "rb").read()
    if d[:4] != b"glTF": return None
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    bin_off = 20 + jl + 8
    imgs = []
    for im in j.get("images", []):
        if "bufferView" in im:
            bv = j["bufferViews"][im["bufferView"]]
            o = bin_off + bv.get("byteOffset", 0)
            s = img_size(d[o:o + 64 * 1024])
            if s: imgs.append(s)
    tris = 0
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            if "indices" in p: tris += j["accessors"][p["indices"]]["count"] // 3
    return imgs, tris, len(j.get("materials", []))

by = collections.defaultdict(lambda: {"n": 0, "low": [], "high": [], "tris": []})
for dp, dn, fn in os.walk(ROOT):
    dn[:] = [x for x in dn if x not in SKIP]
    for f in fn:
        p = os.path.join(dp, f)
        rel = os.path.relpath(p, ROOT)
        grp = "/".join(rel.split("/")[:2])
        if f.endswith(".glb"):
            r = glb(p)
            if not r: continue
            imgs, tris, _ = r
            g = by[grp]; g["n"] += 1; g["tris"].append(tris)
            for w, h in imgs:
                if max(w, h) < LOW: g["low"].append((rel, w, h))
                if max(w, h) > HIGH: g["high"].append((rel, w, h))
print("%-34s %5s %9s %9s %s" % ("folder", "glb", "med tris", "max tris", "textures <%d / >%d" % (LOW, HIGH)))
for k, g in sorted(by.items()):
    t = sorted(g["tris"])
    print("%-34s %5d %9d %9d %d / %d" % (k, g["n"], t[len(t) // 2], t[-1], len(g["low"]), len(g["high"])))
low = [x for g in by.values() for x in g["low"]]
print("\n%d glb textures under %d px (the pixelated ones):" % (len(low), LOW))
for rel, w, h in sorted(low, key=lambda x: x[1] * x[2])[:int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 25]:
    print("  %4dx%-4d %s" % (w, h, rel))
