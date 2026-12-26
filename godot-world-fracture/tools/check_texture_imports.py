#!/usr/bin/env python3
"""The phone's texture budget (Dec 1: the Godot APK passed GitHub's 2 GiB release limit and the godot-latest build
vanished). Every texture under models/ must import GPU-compressed (compress/mode=2, mipmaps on) and capped:

    models/characters, models/operators, models/hd   2048 (close to the camera); their normal maps 1024
    every other models/ folder                       1024 (vehicles, buildings, props, bosses, animals, foliage)

Lossless 4096 textures (the old Meshy imports' default) cost ~20 MB each in the APK and as much again in the phone's
memory; at these caps the APK went from 2.06 GB of imports to 1.48 GB with no visible change at phone resolution.

    python3 tools/check_texture_imports.py          report what breaks the budget (exit 1 if anything)
    python3 tools/check_texture_imports.py --fix    rewrite those .import files, then run godot --headless --import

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
    if PHONE:
        bad += _phone_textures(fix)
    print("texture imports: %d %s" % (bad, "fixed" if fix else "over budget"))
    return bad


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
    fix = "--fix" in sys.argv
    n = check(fix)
    sys.exit(1 if n and not fix else 0)
