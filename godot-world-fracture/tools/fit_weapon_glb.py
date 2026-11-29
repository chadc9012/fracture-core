"""Fits a Meshy weapon GLB to the game's hand-held convention, the one models/weapons/rifle.glb follows:
the barrel (or blade) points down Blender +Y (glTF -Z), up is +Z, and the origin sits where the hand holds it, in metres.

    blender -b -P tools/fit_weapon_glb.py -- <in.glb> <out.glb> <kind> <length_m> [flip] [grip=<fraction>]

kind  gun    — the grip is the lowest-hanging part; the origin goes at the grip's centre along the barrel axis, 45 % up
               the body; the muzzle is the end farther from the grip
      axe    — the head is the end with more mass; the hand holds the haft 12 % in from the other end
      spear  — the blade is the thinner end; the hand holds 38 % in from the butt
      sword  — the blade is the longer side of the widest point (the guard); the hand holds just below the guard
length the model's real length along the barrel / haft, metres
flip   turns it end for end when the automatic pick of the front got it wrong (check with scripts/render-glb.py)
grip=F (gun) puts the hand F of the length in from the butt instead of at the lowest-hanging part, for a gun whose
       lowest part is not its grip (a bipod under the barrel pulls the automatic pick forward)

Meshy's image-to-3D output comes as one mesh at about unit size, lying along whichever horizontal axis the picture
showed it along. Materials and textures are kept as they are.
"""
import sys

import bpy
from mathutils import Matrix, Vector

argv = [a for a in sys.argv[1:] if a != "--"]
argv = argv[argv.index(next(a for a in argv if a.endswith(".glb"))):]
src, dst, kind, length = argv[0], argv[1], argv[2], float(argv[3])
flip = "flip" in argv[4:]
grip_at = next((float(a.split("=")[1]) for a in argv[4:] if a.startswith("grip=")), None)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
# bake every transform into the vertices so the mesh data is in world space, then parent nothing
for o in bpy.context.scene.objects:
    o.select_set(o.type == "MESH")
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.context.scene.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o)

pts = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
size = hi - lo
# the long axis lies in the ground plane (X or Y in Blender): turn it onto +Y
rot = Matrix.Identity(4)
if size.x > size.y:
    rot = Matrix.Rotation(-1.5707963, 4, "Z")   # +X → +Y
pts = [rot @ p for p in pts]
for o in meshes:
    o.data.transform(rot)

def bounds(ps):
    return (Vector((min(p.x for p in ps), min(p.y for p in ps), min(p.z for p in ps))),
            Vector((max(p.x for p in ps), max(p.y for p in ps), max(p.z for p in ps))))

lo, hi = bounds(pts)
L = hi.y - lo.y
H = hi.z - lo.z
mid = (lo.y + hi.y) * 0.5

def mass_at(y0, y1):
    return sum(1 for p in pts if y0 <= p.y < y1)

if kind == "gun":
    low = [p for p in pts if p.z < lo.z + 0.3 * H]
    grip_y = sum(p.y for p in low) / max(1, len(low))
    front = 1.0 if (hi.y - grip_y) > (grip_y - lo.y) else -1.0
    hold = Vector((sum(p.x for p in low) / max(1, len(low)), grip_y, lo.z + 0.45 * H))
elif kind == "axe":
    front = 1.0 if mass_at(mid, hi.y) > mass_at(lo.y, mid) else -1.0
    end = lo.y if front > 0 else hi.y
    hold = Vector(((lo.x + hi.x) * 0.5, end + front * 0.12 * L, (lo.z + hi.z) * 0.5))
elif kind == "spear":
    # the blade end is the thinner one: compare the width of the outer tenth at each end
    def width(y0, y1):
        ps = [p for p in pts if y0 <= p.y < y1]
        return (max(p.z for p in ps) - min(p.z for p in ps)) if ps else 0.0
    front = 1.0 if width(hi.y - 0.1 * L, hi.y + 1) > width(lo.y - 1, lo.y + 0.1 * L) else -1.0
    end = lo.y if front > 0 else hi.y
    hold = Vector(((lo.x + hi.x) * 0.5, end + front * 0.38 * L, (lo.z + hi.z) * 0.5))
else:  # sword
    widest_y, widest_w = mid, -1.0
    for i in range(40):
        y0 = lo.y + L * i / 40.0
        ps = [p for p in pts if y0 <= p.y < y0 + L / 40.0]
        if ps:
            w = max(p.z for p in ps) - min(p.z for p in ps)
            if w > widest_w:
                widest_w, widest_y = w, y0
    front = 1.0 if (hi.y - widest_y) > (widest_y - lo.y) else -1.0
    hold = Vector(((lo.x + hi.x) * 0.5, widest_y - front * 0.06 * L, (lo.z + hi.z) * 0.5))
if flip:
    front = -front
if kind == "gun" and grip_at is not None:
    butt = lo.y if front > 0 else hi.y
    hold = Vector(((lo.x + hi.x) * 0.5, butt + front * grip_at * L, hold.z))

scale = length / L
xf = Matrix.Scale(scale, 4) @ Matrix.Translation(-hold)
if front < 0:
    xf = Matrix.Rotation(3.14159265, 4, "Z") @ xf
for o in meshes:
    o.data.transform(xf)
    o.data.update()
# one object, named for the file
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
bpy.context.view_layer.objects.active.name = dst.split("/")[-1].replace(".glb", "")
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_yup=True, export_apply=True)
lo, hi = bounds([xf @ p for p in pts])
print("FIT", dst, "length", round(length, 3), "front", front, "bounds", [round(c, 3) for c in lo], [round(c, 3) for c in hi])
