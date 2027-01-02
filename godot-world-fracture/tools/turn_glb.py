#!/usr/bin/env python3
"""Turn a .glb round its vertical axis, in place (owner, Jan 1: "the guns still need rotating"): the file's scene roots go
under one new node rotated `deg` degrees about +Y. Only the JSON chunk changes; meshes and textures are untouched.
A file already turned (its root named TurnedY) is left alone.
  python3 tools/turn_glb.py models/weapons/pulse-rifle.glb [--deg 180]
"""
import argparse, json, math, struct, sys

def main():
    p = argparse.ArgumentParser()
    p.add_argument("files", nargs="+")
    p.add_argument("--deg", type=float, default=180.0)
    a = p.parse_args()
    for f in a.files:
        data = open(f, "rb").read()
        magic, ver, length = struct.unpack_from("<4sII", data, 0)
        assert magic == b"glTF", f
        clen, ctype = struct.unpack_from("<I4s", data, 12)
        assert ctype == b"JSON"
        js = json.loads(data[20:20 + clen].decode("utf-8"))
        rest = data[20 + clen:]
        scene = js["scenes"][js.get("scene", 0)]
        nodes = js["nodes"]
        if len(scene["nodes"]) == 1 and nodes[scene["nodes"][0]].get("name") == "TurnedY":
            print("already turned", f)
            continue
        h = math.radians(a.deg) / 2
        nodes.append({"name": "TurnedY", "rotation": [0.0, math.sin(h), 0.0, math.cos(h)], "children": list(scene["nodes"])})
        scene["nodes"] = [len(nodes) - 1]
        out = json.dumps(js, separators=(",", ":")).encode("utf-8")
        out += b" " * ((4 - len(out) % 4) % 4)
        body = struct.pack("<I4s", len(out), b"JSON") + out + rest
        open(f, "wb").write(struct.pack("<4sII", b"glTF", ver, 12 + len(body)) + body)
        print("turned", f, a.deg)

if __name__ == "__main__":
    main()
