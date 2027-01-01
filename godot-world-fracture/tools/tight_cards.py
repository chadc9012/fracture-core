#!/usr/bin/env python3
"""Trims a tree's leaf cards to their silhouette (owner, Jan 1 2027: the optimisation reel "GTA6 trees are fake" -- a card
that is 75-82% transparent still pays for every empty pixel; cut the quad down to the leaf shape and the overdraw goes).
Reads models/foliage/<kind>-cards.glb (quads, from tools/tree_cards.py) and its atlas, and rewrites the GLB with each quad
replaced by a band strip that follows the alpha: BANDS rows, each as wide as the opaque pixels in it (plus PAD), same UVs
and normals, so the look is unchanged and the empty corners are simply not drawn.
   python3 tools/tight_cards.py conifer broadleaf birch      (idempotent: a GLB already trimmed is left alone)
"""
import json, struct, sys, os
import numpy as np
from PIL import Image

BANDS = 14
PAD = 0.012   # fraction of the card, so the alpha-scissor edge is never clipped by the mesh
DIR = os.path.join(os.path.dirname(__file__), "..", "models", "foliage")


def read_glb(path):
    b = open(path, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    binl = struct.unpack("<I", b[20 + jl:24 + jl])[0]
    return j, b[28 + jl:28 + jl + binl]


def accessor(j, bin_, i, dt, n):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bin_, dt, a["count"] * n, o).reshape(a["count"], n).copy()


def write_glb(path, j, bin_):
    while len(bin_) % 4:
        bin_ += b"\0"
    j["buffers"] = [{"byteLength": len(bin_)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bin_
    open(path, "wb").write(out)


def trim(kind):
    src = os.path.join(DIR, f"{kind}-cards.glb")
    atlas_png = os.path.join(DIR, f"{kind}-cards_{kind}-cards-atlas.png")
    j, bin_ = read_glb(src)
    p = j["meshes"][0]["primitives"][0]
    at = p["attributes"]
    pos = accessor(j, bin_, at["POSITION"], "<f4", 3)
    nor = accessor(j, bin_, at["NORMAL"], "<f4", 3)
    uv = accessor(j, bin_, at["TEXCOORD_0"], "<f4", 2)
    if len(pos) != 16:
        print(f"{kind}: {len(pos)} vertices, already trimmed")
        return
    alpha = np.array(Image.open(atlas_png).convert("RGBA"))[..., 3] > 127
    H, W = alpha.shape
    P, N, U, T = [], [], [], []
    opaque = area = 0.0
    for q in range(0, 16, 4):
        v0, v1, v2, v3 = range(q, q + 4)
        u0, u1 = uv[[v0, v1, v2, v3], 0].min(), uv[[v0, v1, v2, v3], 0].max()
        w0, w1 = uv[[v0, v1, v2, v3], 1].min(), uv[[v0, v1, v2, v3], 1].max()
        cell = alpha[int(w0 * H):int(np.ceil(w1 * H)), int(u0 * W):int(np.ceil(u1 * W))]
        # (s, t) in the quad: s along v0->v1, t along v0->v3; the cell's columns / rows follow the uv of those edges
        du = uv[v1] - uv[v0]
        dv = uv[v3] - uv[v0]
        ch, cw = cell.shape
        def mask_at(s, t):
            uvp = uv[v0] + s * du + t * dv
            x = int(np.clip((uvp[0] - u0) / max(u1 - u0, 1e-6) * cw, 0, cw - 1))
            y = int(np.clip((uvp[1] - w0) / max(w1 - w0, 1e-6) * ch, 0, ch - 1))
            return cell[y, x]
        # sample the mask on a fine grid in (s, t)
        G = 160
        ss = (np.arange(G) + 0.5) / G
        tt = (np.arange(G) + 0.5) / G
        grid = np.array([[mask_at(s, t) for s in ss] for t in tt])
        opaque += grid.mean()
        area += 1.0
        rows = []
        for i in range(BANDS + 1):
            t = i / BANDS
            lo = max(0, int((t - 1.0 / BANDS) * G))
            hi = min(G, int((t + 1.0 / BANDS) * G) + 1)
            cols = np.where(grid[lo:hi].any(axis=0))[0]
            if len(cols) == 0:
                rows.append(None)
            else:
                rows.append((max(0.0, cols[0] / G - PAD), min(1.0, (cols[-1] + 1) / G + PAD)))
        base = len(P)
        idx = {}
        for i, r in enumerate(rows):
            if r is None:
                continue
            t = i / BANDS
            for side, s in (("l", r[0]), ("r", r[1])):
                idx[(i, side)] = len(P)
                P.append(pos[v0] + s * (pos[v1] - pos[v0]) + t * (pos[v3] - pos[v0]))
                N.append(nor[v0])
                U.append(uv[v0] + s * du + t * dv)
        for i in range(BANDS):
            if (i, "l") in idx and (i + 1, "l") in idx:
                a, b, c, d = idx[(i, "l")], idx[(i, "r")], idx[(i + 1, "r")], idx[(i + 1, "l")]
                T += [a, b, c, a, c, d]
    P, N, U = np.array(P, "<f4"), np.array(N, "<f4"), np.array(U, "<f4")
    T = np.array(T, "<u2")
    chunks = [P.tobytes(), N.tobytes(), U.tobytes(), T.tobytes()]
    bufbytes, views, offs = b"", [], 0
    # the embedded atlas PNG (an image's bufferView) keeps its bytes, moved after the new geometry
    geo_views = {a["bufferView"] for a in j["accessors"]}
    keep = [(i, v) for i, v in enumerate(j["bufferViews"]) if i not in geo_views]
    remap = {}
    for c in chunks:
        views.append({"buffer": 0, "byteOffset": offs, "byteLength": len(c), "target": 34963 if len(views) == 3 else 34962})
        bufbytes += c
        offs += len(c)
    for i, v in keep:
        while len(bufbytes) % 4:
            bufbytes += b"\0"
        offs = len(bufbytes)
        data = bin_[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        remap[i] = len(views)
        views.append({"buffer": 0, "byteOffset": offs, "byteLength": len(data)})
        bufbytes += data
    for im in j.get("images", []):
        if "bufferView" in im:
            im["bufferView"] = remap[im["bufferView"]]
    j["bufferViews"] = views
    lo, hi = P.min(0).tolist(), P.max(0).tolist()
    j["accessors"] = [
        {"bufferView": 0, "componentType": 5126, "count": len(P), "type": "VEC3", "min": lo, "max": hi},
        {"bufferView": 1, "componentType": 5126, "count": len(N), "type": "VEC3"},
        {"bufferView": 2, "componentType": 5126, "count": len(U), "type": "VEC2"},
        {"bufferView": 3, "componentType": 5123, "count": len(T), "type": "SCALAR"},
    ]
    p["attributes"] = {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}
    p["indices"] = 3
    write_glb(src, j, bufbytes)
    print(f"{kind}: quads 8 tris -> {len(T) // 3} tris; the quads were {100 - 100 * opaque / area:.0f}% empty "
          f"(the trimmed strips cover the silhouette with margin)")


if __name__ == "__main__":
    for k in sys.argv[1:]:
        trim(k)
