#!/usr/bin/env python3
"""The phone's texture budget (Dec 1: the Godot APK passed GitHub's 2 GiB release limit and the godot-latest build
vanished). Every texture under models/ must import GPU-compressed (compress/mode=2, mipmaps on) and capped:

    models/characters, models/operators, models/hd   2048 (close to the camera); their normal maps 1024
    every other models/ folder                       1024 (vehicles, buildings, props, bosses, animals, foliage)

Lossless 4096 textures (the old Meshy imports' default) cost ~20 MB each in the APK and as much again in the phone's
memory; at these caps the APK went from 2.06 GB of imports to 1.48 GB with no visible change at phone resolution.

    python3 tools/check_texture_imports.py          report what breaks the budget (exit 1 if anything)
    python3 tools/check_texture_imports.py --fix    rewrite those .import files, then run godot --headless --import

The world textures outside models/ (owner's texture standards, Dec 26, docs/reference/owner-code-dec26/texture_standards.md)
follow the same rules on every build: the tiling ground / bark / rock sets (textures/pbr), the water's wave normals, the
tyre and foot tracks, the interior atlas and its mask, the cloth weave — GPU-compressed, mipmaps on (92 Poly Haven sets
imported lossless with no mipmaps shimmered at a distance), normal maps flagged as normal maps, capped at 1024 (tiles)
or 2048 (atlases). The UI pictures, the property listing photos and the skies stay as they are (2D / panoramas).
Procedural noise (NoiseTexture2D) is power-of-two and seamless everywhere it tiles (checked by hand Dec 26).

    python3 tools/check_texture_imports.py --albedo report base-colour textures with crushed blacks or blown whites
                                                     (the standard's 0.04-0.82 range; a report, not a failure)

--phone (the APK builds only, on the build machine's checkout; Dec 26: the APK had grown to 2325 MB and no phone build
had been published since Dec 6): the phone's tighter caps, so the computer keeps its full-size textures —
    every model texture 1024 (the close-up characters, operators and weapons too), normal maps 512
    the Poly Haven scenery (models/ph) 512
    textures/pbr GPU-compressed (some imported lossless)
    the photographed skies (textures/hdri, textures/sky) 512 wide (a phone sky is a few hundred pixels of soft cloud)
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLOSE = ("models/characters", "models/operators", "models/hd")


def is_normal(name: str) -> bool:
    """A normal map by its file name: Meshy's "_normal", Poly Haven's "_nor_gl" / "_nor_dx" (Dec 5: the Poly Haven
    props' normal maps were missed and GPU-compressed as colour, which blocks up their relief on the phone)."""
    n = name.lower()
    return "normal" in n or "_nor_gl" in n or "_nor_dx" in n or re.search(r"_nor(\.|_)", n) is not None


PHONE = "--phone" in sys.argv


def cap_for(rel: str) -> int:
    if PHONE:
        return 512 if rel.startswith("models/ph/") or is_normal(os.path.basename(rel)) else 1024
    close = rel.startswith(CLOSE)
    normal = is_normal(os.path.basename(rel))
    if close and not normal:
        return 2048
    return 1024


def check(fix: bool) -> int:
    bad = 0
    for root, _dirs, files in os.walk(os.path.join(ROOT, "models")):
        for f in files:
            if not f.endswith(".import"):
                continue
            p = os.path.join(root, f)
            t = open(p, encoding="utf-8").read()
            if 'importer="texture"' not in t:
                continue
            rel = os.path.relpath(p, ROOT)[: -len(".import")]
            cap = cap_for(rel)
            new = t
            new = re.sub(r"compress/mode=[01]", "compress/mode=2", new)
            new = new.replace("mipmaps/generate=false", "mipmaps/generate=true")
            m = re.search(r"process/size_limit=(\d+)", new)
            if m and (int(m.group(1)) == 0 or int(m.group(1)) > cap):
                new = new.replace(m.group(0), "process/size_limit=%d" % cap)
            if is_normal(f):
                new = new.replace("compress/normal_map=0", "compress/normal_map=1")
            if new != t:
                bad += 1
                print(("fixed " if fix else "over budget ") + rel)
                if fix:
                    open(p, "w", encoding="utf-8").write(new)
    bad += _world_textures(fix)
    if PHONE:
        bad += _phone_textures(fix)
    print("texture imports: %d %s" % (bad, "fixed" if fix else "over budget"))
    return bad


WORLD = (("textures/pbr", 1024), ("textures/water", 1024), ("textures/tracks", 1024),
         ("textures/interior_atlas.png", 2048), ("textures/interior_atlas_mask.png", 2048),
         ("textures/cloth_weave_normal.png", 1024))


def _world_textures(fix: bool) -> int:
    """the world textures outside models/ (see the owner's standards above)"""
    n = 0
    for entry, cap in WORLD:
        path = os.path.join(ROOT, entry)
        if os.path.isdir(path):
            imports = [os.path.join(path, f) for f in sorted(os.listdir(path)) if f.endswith(".import")]
        else:
            imports = [path + ".import"] if os.path.exists(path + ".import") else []
        for p in imports:
            t = open(p, encoding="utf-8").read()
            if 'importer="texture"' not in t:
                continue
            rel = os.path.relpath(p, ROOT)[: -len(".import")]
            new = re.sub(r"compress/mode=[01]", "compress/mode=2", t)
            new = new.replace("mipmaps/generate=false", "mipmaps/generate=true")
            m = re.search(r"process/size_limit=(\d+)", new)
            if m and (int(m.group(1)) == 0 or int(m.group(1)) > cap) and not PHONE:
                new = new.replace(m.group(0), "process/size_limit=%d" % cap)
            if is_normal(os.path.basename(rel)):
                new = new.replace("compress/normal_map=0", "compress/normal_map=1")
            if new != t:
                n += 1
                print(("fixed " if fix else "off standard ") + rel)
                if fix:
                    open(p, "w", encoding="utf-8").write(new)
    return n


def albedo_report() -> int:
    """base-colour textures whose darkest / brightest 1% fall outside 0.04-0.82 by a wide margin (pure black or white
    painted in, or baked lighting): printed for an artist's pass, not failed"""
    import cv2
    n = 0
    for root, _dirs, files in os.walk(ROOT):
        if "/.godot" in root or "/textures/ui" in root or "/textures/sky" in root or "/textures/hdri" in root:
            continue
        for f in files:
            low = f.lower()
            if not low.endswith((".png", ".jpg", ".jpeg")) or is_normal(f):
                continue
            if not ("_diff" in low or "albedo" in low or "base" in low or "texture_0." in low or re.search(r"_0\.(jpg|png)$", low)):
                continue
            img = cv2.imread(os.path.join(root, f), cv2.IMREAD_GRAYSCALE)
            if img is None:
                continue
            img = cv2.resize(img, (256, 256), interpolation=cv2.INTER_AREA)
            # the atlas's empty space (Meshy fills unused UV space with black) is not painted surface
            px = sorted(v for v in img.flatten() if v > 3)
            if len(px) < 1000:
                continue
            p1 = float(px[len(px) // 100]) / 255.0
            p99 = float(px[len(px) * 99 // 100]) / 255.0
            if p99 > 0.97 or p1 < 0.02:
                n += 1
                print("albedo %s: 1%% %.2f  99%% %.2f" % (os.path.relpath(os.path.join(root, f), ROOT), p1, p99))
    print("albedo report: %d outside the range" % n)
    return 0


def _phone_textures(fix: bool) -> int:
    """the phone build's ground surfaces and skies (see --phone above)"""
    n = 0
    for folder, sky in (("textures/pbr", False), ("textures/hdri", True), ("textures/sky", True)):
        d = os.path.join(ROOT, folder)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if not f.endswith(".import"):
                continue
            p = os.path.join(d, f)
            t = open(p, encoding="utf-8").read()
            if 'importer="texture"' not in t:
                continue
            new = t
            if sky:
                m = re.search(r"process/size_limit=(\d+)", new)
                if m and (int(m.group(1)) == 0 or int(m.group(1)) > 512):
                    new = new.replace(m.group(0), "process/size_limit=512")
            else:
                new = re.sub(r"compress/mode=[01]", "compress/mode=2", new)
                new = new.replace("mipmaps/generate=false", "mipmaps/generate=true")
                if is_normal(f[: -len(".import")]):
                    new = new.replace("compress/normal_map=0", "compress/normal_map=1")
            if new != t:
                n += 1
                print(("fixed " if fix else "over budget ") + folder + "/" + f[: -len(".import")])
                if fix:
                    open(p, "w", encoding="utf-8").write(new)
    return n


if __name__ == "__main__":
    if "--albedo" in sys.argv:
        sys.exit(albedo_report())
    fix = "--fix" in sys.argv
    n = check(fix)
    sys.exit(1 if n and not fix else 0)
