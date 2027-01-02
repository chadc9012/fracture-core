"""
Rock kit for the Killbox's Shattered Expanse (owner, Jan 1 2027: "how do we get map to look more like reference image",
then "start"). The map card (docs/reference/pvp-arena-series.png) has huge jagged cathedral spires, cliffs with sharp
faceted faces and floating islands with broken rock hanging beneath; code-built shapes read as smooth blobs. Each piece
here is sculpted by displacing a dense mesh with large noise and cracked Voronoi, then collapsed (decimate) into big flat
facets and flat-shaded, so edges stay sharp like fractured basalt (world reference 18).

  cd godot-world-fracture/models/fracture && blender -b -P ../../../scripts/build-fracture-rocks.py

Writes spire-a/b/c.glb (spires about 1 unit wide at the foot and 2-4 tall, base at y 0),
underside-a/b.glb (an island's hanging root: a flat 1 x 1 top at y 0, hanging ~1 unit down; the game scales it to a
platform) and chunk-a/b/c.glb (floating boulders about 1 unit across, centred). One plain material each: the game paints
them with its own rock shader (fracture_dress.gd), the geometry carries the faceting.
"""
import math
import os
import random

import bmesh
import bpy


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def rock_mat():
    m = bpy.data.materials.new("Rock")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.08, 0.07, 0.09, 1)
    b.inputs["Roughness"].default_value = 0.92
    return m


def tex(kind, size, seed, **kw):
    t = bpy.data.textures.new(f"{kind}{seed}", kind)
    t.noise_scale = size
    for k, v in kw.items():
        setattr(t, k, v)
    return t


def sculpt(ob, seed, big=1.0, crack=0.35, size=1.0, faces=900):
    """displace with broad noise then cracked voronoi, collapse to big facets, flat shade"""
    random.seed(seed)
    # Blender's procedural textures have no seed: shift the mesh through the noise field instead, then back
    off = (seed * 3.71, seed * 1.37, seed * 2.13)
    for v in ob.data.vertices:
        v.co.x += off[0]; v.co.y += off[1]; v.co.z += off[2]
    m1 = ob.modifiers.new("Big", "DISPLACE")
    m1.texture = tex("CLOUDS", 0.9 * size, seed, noise_depth=2)
    m1.strength = big
    m1.mid_level = 0.5
    m2 = ob.modifiers.new("Crack", "DISPLACE")
    t = tex("VORONOI", 0.35 * size, seed + 1)
    t.distance_metric = "DISTANCE"
    t.color_mode = "INTENSITY"
    m2.texture = t
    m2.strength = crack
    m2.mid_level = 0.6
    dec = ob.modifiers.new("Facets", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    total = len(ob.data.polygons)
    dec.ratio = min(1.0, faces / max(total, 1))
    bpy.context.view_layer.objects.active = ob
    for mod in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    for v in ob.data.vertices:
        v.co.x -= off[0]; v.co.y -= off[1]; v.co.z -= off[2]
    for p in ob.data.polygons:
        p.use_smooth = False


def _finish(ob):
    for p in ob.data.polygons:
        p.use_smooth = False
    ob.data.materials.clear()
    ob.data.materials.append(rock_mat())


def _loft(name, rings_pts, cap_top=None, cap_bot=None):
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in row] for row in rings_pts]
    n = len(rows[0])
    for i in range(len(rows) - 1):
        for k in range(n):
            bm.faces.new((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k]))
    if cap_top is not None:
        t = bm.verts.new(cap_top)
        for k in range(n):
            bm.faces.new((rows[-1][k], rows[-1][(k + 1) % n], t))
    if cap_bot is not None:
        b = bm.verts.new(cap_bot)
        for k in range(n):
            bm.faces.new((rows[0][(k + 1) % n], rows[0][k], b))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def spire(name, height, seed, lean=0.0, twist=0.0):
    """a cathedral spire like the card's: few sides so the faces are big fractured planes, each ring jittered on its own
    (no two courses alike), narrowing and wandering up to a split crown, with shards breaking off the flanks.
    Unit footprint (about 1 wide at the foot), `height` in footprints; the game scales it."""
    reset()
    random.seed(seed)
    segs = 8
    rings = 14
    rows = []
    cx = cz = 0.0
    prev = [1.0] * segs
    for i in range(rings):
        t = i / (rings - 1)
        r = 0.5 * (1.0 - t) ** 0.8 * (1.15 if i == 0 else 1.0) + 0.03
        y = height * (t + (random.uniform(-0.02, 0.02) if 0 < i < rings - 1 else 0))
        jit = [0.55 * prev[k] + 0.45 * random.uniform(0.6, 1.3) for k in range(segs)]
        prev = jit
        rot = twist * t
        row = []
        for k in range(segs):
            a = 2 * math.pi * k / segs + rot
            row.append((cx + math.cos(a) * r * jit[k], cz + math.sin(a) * r * jit[k], y + random.uniform(-0.03, 0.03) * height / rings))
        rows.append(row)
        cx += lean * 0.03 + random.uniform(-0.03, 0.03)
        cz += random.uniform(-0.03, 0.03)
    ob = _loft(name, rows, cap_top=(cx + 0.02, cz - 0.02, height * 1.08), cap_bot=(0, 0, 0))
    parts = [ob]
    # shards breaking off the flanks and the crown
    for j in range(4):
        t = random.uniform(0.25, 0.85) if j < 3 else 0.95
        r = 0.5 * (1.0 - t) ** 0.8
        a = random.random() * 6.283
        bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=max(0.05, r * 0.45), depth=height * random.uniform(0.15, 0.28),
                                        location=(math.cos(a) * r * 0.7, math.sin(a) * r * 0.7, height * t))
        c = bpy.context.active_object
        tilt = random.uniform(0.25, 0.55) if j < 3 else random.uniform(0.1, 0.3)
        c.rotation_euler = (math.sin(a) * -tilt, math.cos(a) * tilt, random.random() * 6)
        parts.append(c)
    for o in bpy.context.scene.objects:
        o.select_set(o in parts)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    ob = bpy.context.active_object
    _finish(ob)
    return ob


def underside(name, seed):
    """an island's hanging root: a flat 1 x 1 top, broken cliff faces (big planes) falling in steps to a jagged point"""
    reset()
    random.seed(seed)
    segs = 14
    rows = []
    levels = [(0.0, 1.0), (-0.1, 0.97), (-0.22, 0.86), (-0.32, 0.8), (-0.45, 0.66), (-0.55, 0.58), (-0.68, 0.44), (-0.8, 0.3), (-0.92, 0.17)]
    for li, (y, s) in enumerate(levels):
        row = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            c, sn = math.cos(a), math.sin(a)
            sq = max(abs(c), abs(sn))
            rr = (0.5 / sq) if li == 0 else (0.5 / sq) * 0.55 + 0.5 * 0.45
            j = 1.0 if li == 0 else random.uniform(0.7, 1.2)
            yy = y if li == 0 else y + random.uniform(-0.05, 0.05)
            row.append((c * rr * s * j, sn * rr * s * j, yy))
        rows.append(row)
    rows = [[(x, z, y) for (x, z, y) in row] for row in rows]
    ob = _loft(name, rows, cap_bot=(0.04, -0.03, -1.2), cap_top=(0, 0, 0))
    _finish(ob)
    return ob


def chunk(name, seed):
    reset()
    random.seed(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.5)
    ob = bpy.context.active_object
    ob.name = name
    for v in ob.data.vertices:
        f = random.uniform(0.7, 1.15)
        v.co *= f
        v.co.z *= 0.75
    _finish(ob)
    return ob


def export(path):
    for o in bpy.context.scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, use_selection=False,
                              export_materials="EXPORT")


if __name__ == "__main__":
    out = os.getcwd()
    for name, h, seed, lean, twist in [("spire-a", 3.0, 3, 0.2, 0.6), ("spire-b", 2.2, 11, -0.4, -1.1), ("spire-c", 4.0, 23, 0.1, 1.6)]:
        spire(name, h, seed, lean, twist)
        export(os.path.join(out, name + ".glb"))
    for name, seed in [("underside-a", 5), ("underside-b", 17)]:
        underside(name, seed)
        export(os.path.join(out, name + ".glb"))
    for name, seed in [("chunk-a", 7), ("chunk-b", 8), ("chunk-c", 9)]:
        chunk(name, seed)
        export(os.path.join(out, name + ".glb"))
    print("rock kit written to", out)
