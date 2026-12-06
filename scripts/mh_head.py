"""
The game's human heads from MakeHuman (owner, Dec 6: "fix character rendering think destiny and gta"; the Meshy scans
were lumpy, their eyes painted on and their hair baked into the skin). MPFB2's CC0 base mesh shaped by MakeHuman's macro
targets (sex, age, the race mix) and face targets, with MakeHuman's CC0 system assets fitted on it the way MakeHuman fits
them (each proxy vertex a weighted three-vertex reference plus a scaled offset, from its .mhclo): eyes with a clear
cornea, eyebrows, eyelashes; a skin texture on the base mesh's own UVs.

Written in the same form as the Meshy heads (models/operators/heads/<id>.glb), so character_rig.gd takes either: one
skinned mesh on a mixamorig:Neck / Head / HeadTop_End skeleton, Y up, metres, facing +Z; the Head bone 5 cm below and
10.5 cm behind the nose tip and HeadTop_End 18 cm above it (the rig's head space, unit 1); surface 0 the skin
("FaceSkin"), then MH_Eyes, MH_Cornea, MH_Brows, MH_Lashes, which the rig keeps as they are (character_rig.gd
_head_material). Cut below the jaw where the body's neck takes over.

usage: python3 scripts/mh_head.py MPFB_DATA ASSETS heads.json OUT_DIR [id ...]
  MPFB_DATA: github.com/makehumancommunity/mpfb2 src/mpfb/data
  ASSETS:    makehuman_system_assets_cc0.zip + eyebrows01_cc0.zip (static.makehumancommunity.org), unpacked
  heads.json: { "<id>": {"sex", "race": {african, asian, caucasian}, "age": 0..1 (0.5 = 25), "skin", "eyes", "eyebrows",
               "eyelashes", "targets": {"chin/chin-width-incr": 0.4, ...}}, ... }
"""
import gzip
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

data_dir, assets, spec_path, out_dir = sys.argv[1:5]
only = sys.argv[5:]
CFG = json.load(open(spec_path))
SPECS = CFG["heads"]
TEX = 1024

# ---------------------------------------------------------------------------------------------- the base mesh
verts, uvs, faces, fuv, fgroup = [], [], [], [], []
cur = ""
for line in open(os.path.join(data_dir, "3dobjs", "base.obj")):
    if line.startswith("v "):
        verts.append([float(x) for x in line.split()[1:4]])
    elif line.startswith("vt "):
        uvs.append([float(x) for x in line.split()[1:3]])
    elif line.startswith("g "):
        cur = line.split(None, 1)[1].strip()
    elif line.startswith("f "):
        tok = [t.split("/") for t in line.split()[1:]]
        faces.append([int(t[0]) - 1 for t in tok])
        fuv.append([int(t[1]) - 1 for t in tok])
        fgroup.append(cur)
V0 = np.array(verts)
UV = np.array(uvs)
_tcache = {}


def target(rel):
    if rel in _tcache:
        return _tcache[rel]
    d = np.zeros_like(V0)
    with gzip.open(os.path.join(data_dir, "targets", rel), "rt") as fh:
        for line in fh:
            p = line.split()
            if len(p) == 4 and not line.startswith("#"):
                d[int(p[0])] = (float(p[1]), float(p[2]), float(p[3]))
    _tcache[rel] = d
    return d


def tri(x):
    if x < 0.5:
        return {"min": (0.5 - x) * 2.0, "average": 1.0 - (0.5 - x) * 2.0, "max": 0.0}
    return {"min": 0.0, "average": 1.0 - (x - 0.5) * 2.0, "max": (x - 0.5) * 2.0}


def shape(S):
    sex = S.get("sex", "male")
    V = V0.copy()
    age = float(S.get("age", 0.5))
    ages = {"young": 1.0} if age <= 0.5 else {"young": 1.0 - (age - 0.5) * 2.0, "old": (age - 0.5) * 2.0}
    race = S.get("race", {"african": 1 / 3, "asian": 1 / 3, "caucasian": 1 / 3})
    for ak, av in ages.items():
        if av <= 1e-4:
            continue
        for mk, mv in tri(float(S.get("muscle", 0.5))).items():
            for wk, wv in tri(float(S.get("weight", 0.5))).items():
                if mv * wv * av > 1e-4:
                    V += av * mv * wv * target("macrodetails/universal-%s-%s-%smuscle-%sweight.target.gz" % (sex, ak, mk, wk))
        for rk, rv in race.items():
            if rv > 0:
                V += av * rv * target("macrodetails/%s-%s-%s.target.gz" % (rk, sex, ak))
    for rel, w in S.get("targets", {}).items():
        V += float(w) * target(rel + ".target.gz")
    return V


def mhclo(path, V):
    """MakeHuman's proxy fitting; positions in base-mesh space and the proxy .obj's polygons and UVs"""
    folder = os.path.dirname(path)
    refs, scales, obj, mat = [], {}, None, None
    in_verts = False
    for line in open(path):
        p = line.split()
        if not p or line.startswith("#"):
            continue
        if p[0] == "verts":
            in_verts = True
            continue
        if in_verts and p[0].lstrip("-").isdigit():
            refs.append(p)
            continue
        if p[0] == "delete_verts":
            in_verts = False
        if p[0] in ("x_scale", "y_scale", "z_scale"):
            scales[p[0][0]] = (int(p[1]), int(p[2]), float(p[3]))
        elif p[0] == "obj_file":
            obj = os.path.join(folder, p[1])
        elif p[0] == "material":
            mat = os.path.join(folder, p[1])

    def sc(axis, k):
        if axis not in scales:
            return 1.0
        a, b, den = scales[axis]
        return abs(V[a][k] - V[b][k]) / den

    s = np.array([sc("x", 0), sc("y", 1), sc("z", 2)])
    pos = []
    for r in refs:
        if len(r) == 1:
            pos.append(V[int(r[0])])
        else:
            i = [int(x) for x in r[:3]]
            w = np.array([float(x) for x in r[3:6]])
            o = np.array([float(x) for x in r[6:9]]) if len(r) >= 9 else np.zeros(3)
            pos.append(w[0] * V[i[0]] + w[1] * V[i[1]] + w[2] * V[i[2]] + o * s)
    pt, pf, pfu, nv = [], [], [], 0
    for line in open(obj):
        if line.startswith("v "):
            nv += 1
        elif line.startswith("vt "):
            pt.append([float(x) for x in line.split()[1:3]])
        elif line.startswith("f "):
            tok = [t.split("/") for t in line.split()[1:]]
            pf.append([int(t[0]) - 1 for t in tok])
            pfu.append([int(t[1]) - 1 for t in tok])
    assert nv == len(pos), "%s: %d obj verts, %d refs" % (path, nv, len(pos))
    return np.array(pos), np.array(pt), pf, pfu, mat


def mhmat_texture(mat_path, key="diffuseTexture"):
    if not mat_path or not os.path.exists(mat_path):
        return None
    for line in open(mat_path):
        p = line.split(None, 1)
        if len(p) == 2 and p[0] == key:
            t = p[1].strip()
            for cand in (os.path.join(os.path.dirname(mat_path), t), os.path.join(os.path.dirname(mat_path), os.path.basename(t))):
                if os.path.exists(cand):
                    return cand
    return None


# ---------------------------------------------------------------------------------------------- the GLB writer

class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "world-fracture mh_head.py"}, "buffers": [], "bufferViews": [],
                  "accessors": [], "images": [], "textures": [], "samplers": [{"magFilter": 9729, "minFilter": 9987}],
                  "materials": [], "meshes": [], "nodes": [], "skins": [], "scenes": [{"nodes": [0]}], "scene": 0}

    def view(self, data, target=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)}
        if target:
            v["target"] = target
        self.bin += data
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def acc(self, arr, ctype, typ, target=None, minmax=False):
        arr = np.ascontiguousarray(arr)
        a = {"bufferView": self.view(arr.tobytes(), target), "componentType": ctype, "count": len(arr), "type": typ}
        if minmax:
            a["min"] = arr.min(0).tolist()
            a["max"] = arr.max(0).tolist()
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def image(self, path, alpha, mask=False):
        im = Image.open(path).convert("RGBA" if alpha else "RGB")
        if mask:
            # a strand mask the rig tints with the hair colour: grey, the strands' own light and shade kept
            a = np.array(im).astype(np.float32)
            lum = a[..., :3].mean(-1, keepdims=True)
            hi = max(1.0, float(np.percentile(lum[a[..., 3] > 128], 95))) if (a[..., 3] > 128).any() else 255.0
            a[..., :3] = 255.0 * np.clip(0.45 + 0.55 * lum / hi, 0.0, 1.0)
            im = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
        if max(im.size) > TEX:
            im = im.resize((TEX, TEX * im.size[1] // im.size[0]), Image.LANCZOS)
        buf = io.BytesIO()
        if alpha:
            im.save(buf, "PNG", optimize=True)
            mime = "image/png"
        else:
            im.save(buf, "JPEG", quality=88)
            mime = "image/jpeg"
        self.j["images"].append({"bufferView": self.view(bytes(buf.getvalue())), "mimeType": mime})
        self.j["textures"].append({"source": len(self.j["images"]) - 1, "sampler": 0})
        return len(self.j["textures"]) - 1

    def material(self, name, tex=None, alpha=None, color=(1, 1, 1, 1), rough=0.55, double=False, mask=False):
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": list(color), "metallicFactor": 0.0, "roughnessFactor": rough},
             "doubleSided": double}
        if tex:
            m["pbrMetallicRoughness"]["baseColorTexture"] = {"index": self.image(tex, alpha is not None, mask)}
        if alpha == "MASK":
            m["alphaMode"] = "MASK"
            m["alphaCutoff"] = 0.35
        elif alpha == "BLEND":
            m["alphaMode"] = "BLEND"
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def write(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * ((4 - len(js) % 4) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(self.bin)))
            f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            f.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))


def split(pos, uv, polys, polyuv):
    """one vertex per (position, uv) pair; polygons fanned into triangles"""
    key, outv, outuv, tris, src = {}, [], [], [], []
    for f, fu in zip(polys, polyuv):
        ids = []
        for vi, ti in zip(f, fu):
            k = (vi, ti)
            if k not in key:
                key[k] = len(outv)
                outv.append(pos[vi])
                outuv.append(uv[ti])
                src.append(vi)
            ids.append(key[k])
        for t in range(1, len(ids) - 1):
            tris.append([ids[0], ids[t], ids[t + 1]])
    split.src = np.array(src, dtype=np.int64)     # each output vertex's source index, for the blend shapes
    return np.array(outv, dtype=np.float64), np.array(outuv, dtype=np.float64), np.array(tris, dtype=np.uint32)


def normals(v, t):
    n = np.zeros_like(v)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    for k in range(3):
        np.add.at(n, t[:, k], fn)
    # welded by position, so the UV seams don't show
    key = {}
    for i, p in enumerate(np.round(v * 20000).astype(np.int64)):
        key.setdefault(tuple(p), []).append(i)
    for ids in key.values():
        if len(ids) > 1:
            n[ids] = n[ids].sum(0)
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    return n / np.maximum(ln, 1e-9)


# The creator's face sliders as blend shapes made of MakeHuman's own face targets (owner, Dec 6, "use what im posting":
# his guides drive the face with blend shapes on the base head — jaw_wide / jaw_narrow, nose_prominent / nose_refined,
# brow_heavy / brow_soft — set with set_blend_shape_value). One pair per slider in data/character.json "morphs": the
# slider's + side drives "<a>", its - side "<b>" (character_rig.gd _mh_blend).
SHAPES = {
    "width": ("head_wide", {"head/head-scale-horiz-incr": 0.5}, "head_narrow", {"head/head-scale-horiz-decr": 0.5}),
    "jaw": ("jaw_wide", {"chin/chin-bones-incr": 1.0, "chin/chin-width-incr": 0.4}, "jaw_narrow", {"chin/chin-bones-decr": 1.0, "chin/chin-width-decr": 0.4}),
    "chin": ("chin_prominent", {"chin/chin-prominent-incr": 1.0, "chin/chin-height-incr": 0.3}, "chin_receding", {"chin/chin-prominent-decr": 1.0}),
    "cheeks": ("cheeks_full", {"cheek/l-cheek-volume-incr": 0.8, "cheek/r-cheek-volume-incr": 0.8, "cheek/l-cheek-bones-incr": 0.5, "cheek/r-cheek-bones-incr": 0.5},
               "cheeks_hollow", {"cheek/l-cheek-volume-decr": 0.8, "cheek/r-cheek-volume-decr": 0.8}),
    "nose": ("nose_prominent", {"nose/nose-scale-depth-incr": 0.7, "nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.3},
             "nose_refined", {"nose/nose-scale-depth-decr": 0.6, "nose/nose-volume-decr": 0.5}),
    "noseWidth": ("nose_wide", {"nose/nose-scale-horiz-incr": 0.7, "nose/nose-nostrils-width-incr": 0.6}, "nose_narrow", {"nose/nose-scale-horiz-decr": 0.7, "nose/nose-nostrils-width-decr": 0.5}),
    "brow": ("brow_heavy", {"eyebrows/eyebrows-trans-forward": 1.0, "eyebrows/eyebrows-trans-down": 0.4, "forehead/forehead-nubian-incr": 0.4},
             "brow_soft", {"eyebrows/eyebrows-trans-backward": 0.8, "eyebrows/eyebrows-trans-up": 0.3}),
    "eyes": ("eyes_large", {"eyes/l-eye-scale-incr": 0.6, "eyes/r-eye-scale-incr": 0.6}, "eyes_small", {"eyes/l-eye-scale-decr": 0.6, "eyes/r-eye-scale-decr": 0.6}),
    "forehead": ("forehead_tall", {"forehead/forehead-scale-vert-incr": 0.8}, "forehead_short", {"forehead/forehead-scale-vert-decr": 0.8}),
    "lips": ("lips_full", {"mouth/mouth-upperlip-volume-incr": 0.8, "mouth/mouth-lowerlip-volume-incr": 0.8}, "lips_thin", {"mouth/mouth-upperlip-volume-decr": 0.7, "mouth/mouth-lowerlip-volume-decr": 0.7}),
}


def shape_list():
    out = []
    for slider, (a, ta, b, tb) in SHAPES.items():
        out.append((a, ta))
        out.append((b, tb))
    return out


def build(hid, S):
    V = shape(S)
    P = V * 0.1                       # decimetres to metres
    H = frame(P)
    # the Neck bone where the game's bodies have it relative to their Head bone (6.8 cm under, 0.7 cm behind: measured on
    # the operator skeleton), so the neck the head now carries down into the collar rides the body's Neck bone with no
    # stretch (owner, Dec 6: the jagged neck cut and the collar tube clipping the jaw; his guide: "extend the neck cleanly
    # into a torso/suit mesh")
    N = H + np.array([0.0, -0.068, -0.007])
    T = H + np.array([0.0, 0.18, 0.0])
    cut = N[1] - 0.035

    g = Glb()
    prims = []
    VS = [(name, V + sum(w * target(rel + ".target.gz") for rel, w in ts.items())) for name, ts in shape_list()]

    def prim(pos, uv, polys, polyuv, mat, morphs):
        v, t, tris = split(pos, uv, polys, polyuv)
        if len(tris) == 0:
            return
        srci = split.src
        n = normals(v, tris)
        targets = []
        for mp in morphs:
            mv = mp[srci]
            targets.append({"POSITION": g.acc((mv - v).astype(np.float32), 5126, "VEC3", 34962, True)})
        t = t.copy()
        t[:, 1] = 1.0 - t[:, 1]           # OBJ's v runs up, glTF's down
        # the Head bone carries everything above the jaw, the Neck bone the neck's foot, a smooth blend down the throat
        wn = np.clip((H[1] - 0.02 - v[:, 1]) / max(0.02, (H[1] - 0.02) - (N[1] + 0.015)), 0.0, 1.0)
        joints = np.zeros((len(v), 4), np.uint8)
        joints[:, 1] = 1
        w = np.zeros((len(v), 4), np.float32)
        w[:, 0] = 1.0 - wn
        w[:, 1] = wn
        prims.append({"attributes": {
            "POSITION": g.acc(v.astype(np.float32), 5126, "VEC3", 34962, True),
            "NORMAL": g.acc(n.astype(np.float32), 5126, "VEC3", 34962),
            "TEXCOORD_0": g.acc(t.astype(np.float32), 5126, "VEC2", 34962),
            "JOINTS_0": g.acc(joints, 5121, "VEC4", 34962),
            "WEIGHTS_0": g.acc(w, 5126, "VEC4", 34962)},
            "indices": g.acc(tris.reshape(-1), 5125, "SCALAR", 34963), "material": mat, "targets": targets})

    # the skin: the body's faces above the cut
    skin_dir = os.path.join(assets, "skins", S["skin"])
    skin_mat = [os.path.join(skin_dir, f) for f in os.listdir(skin_dir) if f.endswith(".mhmat")][0]
    # kept by the polygon's middle, the points below the line lifted onto it: a straight edge, not a comb of whole quads
    # the head and the neck down to its foot: below the jaw only what lies within the neck's own column (not the
    # shoulders' slope)
    def keep(f):
        c = P[f].mean(0)
        if c[1] <= cut:
            return False
        return c[1] > H[1] - 0.045 or (abs(c[0]) < 0.068 and abs(c[2] - N[2]) < 0.075)
    body = [(f, fu) for f, fu, gr in zip(faces, fuv, fgroup) if gr == "body" and keep(f)]
    PS = P.copy()
    PS[:, 1] = np.maximum(PS[:, 1], cut)
    # the skin texture is the whole body's, and the head's pieces lie in three corners of it: kept at full size (2048), and
    # everything off the head painted the face's own median skin, so the skin brightness the rig measures over the whole
    # texture (character_rig.gd _measured_lum, _sample_skin) is the face's and not the arms' and legs'
    from PIL import ImageDraw, ImageFilter
    src = Image.open(mhmat_texture(skin_mat)).convert("RGB")
    w, h = src.size
    mask = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(mask)
    for b in body:
        dr.polygon([(UV[t][0] * w, (1 - UV[t][1]) * h) for t in b[1]], fill=255)
    mask = mask.filter(ImageFilter.MaxFilter(9))
    a = np.array(src)
    m = np.array(mask) > 0
    px = a[m].astype(np.float32)
    lum = px @ np.array([0.3, 0.59, 0.11])
    med = px[(lum > np.percentile(lum, 40)) & (lum < np.percentile(lum, 80))].mean(0)
    a[~m] = med.astype(np.uint8)
    tmp = os.path.join(out_dir, "_%s_skin.png" % hid)
    Image.fromarray(a).save(tmp)
    global TEX
    TEX = 2048
    skin_m = []
    for _, Vs in VS:
        Q = Vs * 0.1
        Q[:, 1] = np.maximum(Q[:, 1], cut)
        skin_m.append(Q)
    prim(PS, UV, [b[0] for b in body], [b[1] for b in body], g.material("FaceSkin", tmp, rough=0.66), skin_m)
    TEX = 1024
    os.remove(tmp)

    # the eyes and the clear cornea over them (the cornea's UVs sit in the texture's bottom-right corner)
    eclo = os.path.join(assets, "eyes", "high-poly", "high-poly.mhclo")
    pos, puv, pf, pfu, _ = mhclo(eclo, V)
    em = [mhclo(eclo, Vs)[0] * 0.1 for _, Vs in VS]
    corn = [all(puv[t][0] > 0.8 and puv[t][1] < 0.2 for t in fu) for fu in pfu]
    eye_tex = mhmat_texture(os.path.join(assets, "eyes", "materials", S.get("eyes", "brown") + ".mhmat"))
    prim(pos * 0.1, puv, [f for f, c in zip(pf, corn) if not c], [f for f, c in zip(pfu, corn) if not c],
         g.material("MH_Eyes", eye_tex, rough=0.3), em)
    prim(pos * 0.1, puv, [f for f, c in zip(pf, corn) if c], [f for f, c in zip(pfu, corn) if c],
         g.material("MH_Cornea", None, "BLEND", (1, 1, 1, 0.05), rough=0.03), em)
    for part, name in (("eyebrows", S.get("eyebrows", "eyebrow001")), ("eyelashes", S.get("eyelashes", "eyelashes01"))):
        clo = os.path.join(assets, part, name, name + ".mhclo")
        pos, puv, pf, pfu, mat = mhclo(clo, V)
        pm = [mhclo(clo, Vs)[0] * 0.1 for _, Vs in VS]
        mname = "MH_Brows" if part == "eyebrows" else "MH_Lashes"
        prim(pos * 0.1, puv, pf, pfu, g.material(mname, mhmat_texture(mat), "MASK", rough=0.75, double=True, mask=part == "eyebrows"), pm)

    # the skeleton: Armature > Neck > Head > HeadTop_End, translations only; the skinned mesh beside it
    j = g.j
    j["meshes"].append({"name": hid, "primitives": prims, "weights": [0.0] * len(VS),
                        "extras": {"targetNames": [n for n, _ in VS]}})
    j["nodes"] = [
        {"name": "Armature", "children": [1, 4]},
        {"name": "mixamorig:Neck", "translation": N.tolist(), "children": [2]},
        {"name": "mixamorig:Head", "translation": (H - N).tolist(), "children": [3]},
        {"name": "mixamorig:HeadTop_End", "translation": (T - H).tolist()},
        {"name": "FaceHead", "mesh": 0, "skin": 0},
    ]
    ibm = []
    for p in (H, N):
        m = np.eye(4, dtype=np.float32)
        m[:3, 3] = -p
        ibm.append(m.T.reshape(-1))       # column-major
    j["skins"] = [{"joints": [2, 1], "skeleton": 1, "inverseBindMatrices": g.acc(np.array(ibm, np.float32), 5126, "MAT4")}]
    out = os.path.join(out_dir, hid + ".glb")
    g.write(out)
    print("wrote", out, os.path.getsize(out) // 1024, "KB", [j["accessors"][p["indices"]]["count"] // 3 for p in prims])


def frame(P):
    """the rig's head space: the Head bone 5 cm below and 10.5 cm behind the nose tip (the most forward point on the
    face's middle line)"""
    bv = np.array(sorted({v for f, g in zip(faces, fgroup) if g == "body" for v in f}))
    mid = bv[(np.abs(P[bv, 0]) < 0.004) & (P[bv, 1] > P[:, 1].max() - 0.2)]
    tip = P[mid[np.argmax(P[mid, 2])]]
    return tip - np.array([0.0, 0.05, 0.105])


def build_hair(style):
    """one MakeHuman hairstyle fitted to every head: a GLB with one mesh per head id, in that head's head space (the Head
    bone at the origin, metres), not skinned; the rig hangs it on the head's hair holder (character_rig.gd _mh_hair). The
    texture is made a light grey strand mask, so the rig's hair colour tints it."""
    folder = os.path.join(assets, "hair", style)
    clo = os.path.join(folder, style + ".mhclo")
    g = Glb()
    mat = None
    for hid, S in SPECS.items():
        V = shape(S)
        H = frame(V * 0.1)
        pos, puv, pf, pfu, mm = mhclo(clo, V)
        if mat is None:
            mat = g.material("MH_Hair", mhmat_texture(mm), "MASK", rough=0.5, double=True, mask=True)
            nrm = mhmat_texture(mm, "normalmapTexture")
            if nrm:
                g.j["materials"][mat]["normalTexture"] = {"index": g.image(nrm, False)}
        v, t, tris = split(pos * 0.1 - H, puv, pf, pfu)
        n = normals(v, tris)
        t = t.copy()
        t[:, 1] = 1.0 - t[:, 1]
        g.j["meshes"].append({"name": hid, "primitives": [{"attributes": {
            "POSITION": g.acc(v.astype(np.float32), 5126, "VEC3", 34962, True),
            "NORMAL": g.acc(n.astype(np.float32), 5126, "VEC3", 34962),
            "TEXCOORD_0": g.acc(t.astype(np.float32), 5126, "VEC2", 34962)},
            "indices": g.acc(tris.reshape(-1), 5125, "SCALAR", 34963), "material": mat}]})
        g.j["nodes"].append({"name": hid, "mesh": len(g.j["meshes"]) - 1})
    g.j["nodes"].insert(0, {"name": style, "children": list(range(1, len(g.j["nodes"]) + 1))})
    os.makedirs(os.path.join(out_dir, "hair"), exist_ok=True)
    out = os.path.join(out_dir, "hair", style + ".glb")
    g.write(out)
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


for hid, S in SPECS.items():
    if not only or hid in only:
        build(hid, S)
for style in CFG.get("hair", []):
    if not only or style in only:
        build_hair(style)
