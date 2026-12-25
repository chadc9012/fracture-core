"""Blender (bpy) pipeline for the interactive world's loose props (owner, Dec 25: "Let's start using blender for our 3D
models"; "kick a can, move boxes if light enough"). Builds each prop as a proper Blender model — bevelled edges, smooth
shading, UVs unwrapped, a PBR material (base colour, roughness, metallic) — and exports one .glb per prop into
models/props/, origin at the bottom centre, metres, +Y up (glTF), so the game drops them on the ground as they are.

    blender-venv/bin/python tools/blender/make_props.py [out_dir]   (bpy 5.x as a Python module: pip install bpy, Python 3.11)

The props and their real-world masses (scripts/world/loose_props.gd reads the same names) are listed in PROPS.
No vehicles here — ever (the owner's rule).
"""
import math
import os
import sys

import bpy

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "models", "props")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, base, rough=0.6, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*base, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


def finish(obj, mat, bevel=0.0, segments=2):
    """bevel, smooth by angle, unwrap, give the material, put the origin at the bottom centre"""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if bevel > 0.0:
        b = obj.modifiers.new("bevel", "BEVEL")
        b.width = bevel
        b.segments = segments
        b.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier="bevel")
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    # origin at the bottom centre
    zs = [v.co.z for v in obj.data.vertices]
    lo = min(zs)
    for v in obj.data.vertices:
        v.co.z -= lo
    obj.location = (0, 0, 0)


def weathered(obj, paint, rust=0.45, size=1024, name="worn"):
    """the owner's "Roughness map / Splits chrome from rust" (Dec 25): paint over steel, worn through to bright bare
    metal in streaks and chipped into orange-brown rust in patches and drips. Drawn with Blender's procedural nodes,
    then baked (Cycles) into a colour map and a roughness/metal map so the .glb carries it into the game — chrome
    reads smooth and metallic (roughness ~0.25, metal 1), rust rough and dead (roughness ~0.9, metal 0), paint between."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 2
    m = bpy.data.materials.new(name + "_proc")
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    bsdf = nt.nodes.get("Principled BSDF")
    out = nt.nodes.get("Material Output")
    tc = N("ShaderNodeTexCoord")
    mp = N("ShaderNodeMapping")
    L(tc.outputs["Object"], mp.inputs["Vector"])
    mp.inputs["Scale"].default_value = (9.0, 9.0, 3.2)   # stretched up: rust runs down in drips

    def nz(scale, detail, src):
        n = N("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = 0.65
        L(src, n.inputs["Vector"])
        return n.outputs["Fac"]

    def band(src, a, b):
        r = N("ShaderNodeMapRange")
        r.interpolation_type = "SMOOTHSTEP"
        r.inputs["From Min"].default_value = a
        r.inputs["From Max"].default_value = b
        L(src, r.inputs["Value"])
        return r.outputs["Result"]

    rust_m = band(nz(1.0, 8.0, mp.outputs["Vector"]), 0.62 - rust * 0.2, 0.66 - rust * 0.2)
    wear_m = band(nz(6.0, 12.0, tc.outputs["Object"]), 0.6, 0.63)    # fine chips worn to bare metal

    def mix3(fac, a, b):
        x = N("ShaderNodeMix")
        x.data_type = "RGBA"
        L(fac, x.inputs[0])
        if isinstance(a, tuple):
            x.inputs[6].default_value = (*a, 1.0)
        else:
            L(a, x.inputs[6])
        if isinstance(b, tuple):
            x.inputs[7].default_value = (*b, 1.0)
        else:
            L(b, x.inputs[7])
        return x.outputs[2]

    def mixf(fac, a, b):
        x = N("ShaderNodeMix")
        x.data_type = "FLOAT"
        L(fac, x.inputs[0])
        if isinstance(a, float):
            x.inputs[2].default_value = a
        else:
            L(a, x.inputs[2])
        if isinstance(b, float):
            x.inputs[3].default_value = b
        else:
            L(b, x.inputs[3])
        return x.outputs[0]

    col = mix3(wear_m, paint, (0.62, 0.62, 0.6))
    col = mix3(rust_m, col, (0.11, 0.035, 0.012))   # linear: a deep brown-orange rust
    rgh = mixf(rust_m, mixf(wear_m, 0.5, 0.24), 0.92)
    met = mixf(rust_m, mixf(wear_m, 0.35, 1.0), 0.0)
    L(col, bsdf.inputs["Base Color"])
    L(rgh, bsdf.inputs["Roughness"])
    L(met, bsdf.inputs["Metallic"])
    obj.data.materials.clear()
    obj.data.materials.append(m)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    def bake(kind, value=None):
        img = bpy.data.images.new(name + "_" + kind, size, size)
        t = N("ShaderNodeTexImage")
        t.image = img
        nt.nodes.active = t
        if value is not None:   # metallic has no bake pass: show it as emission for one bake
            em = N("ShaderNodeEmission")
            L(value, em.inputs["Color"])
            L(em.outputs[0], out.inputs["Surface"])
            bpy.ops.object.bake(type="EMIT", margin=8)
            L(bsdf.outputs[0], out.inputs["Surface"])
        elif kind == "col":
            bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=8)
        else:
            bpy.ops.object.bake(type="ROUGHNESS", margin=8)
        return img

    c_img = bake("col", col)   # as emission: a diffuse-colour bake reads black wherever the metal is bare
    r_img = bake("rough")
    m_img = bake("metal", met)
    # one glTF metallic-roughness map: G roughness, B metal
    import numpy as np
    rp = np.array(r_img.pixels[:], np.float32).reshape(-1, 4)
    mpx = np.array(m_img.pixels[:], np.float32).reshape(-1, 4)
    orm = np.ones_like(rp)
    orm[:, 1] = rp[:, 0]
    orm[:, 2] = mpx[:, 0]
    o_img = bpy.data.images.new(name + "_orm", size, size)
    o_img.colorspace_settings.name = "Non-Color"
    o_img.pixels.foreach_set(orm.ravel())
    o_img.pack()
    c_img.pack()
    # the baked material the .glb exports
    fm = bpy.data.materials.new(name)
    fm.use_nodes = True
    ft = fm.node_tree
    fb = ft.nodes.get("Principled BSDF")
    ct = ft.nodes.new("ShaderNodeTexImage")
    ct.image = c_img
    ft.links.new(ct.outputs["Color"], fb.inputs["Base Color"])
    ot = ft.nodes.new("ShaderNodeTexImage")
    ot.image = o_img
    sp = ft.nodes.new("ShaderNodeSeparateColor")
    ft.links.new(ot.outputs["Color"], sp.inputs[0])
    ft.links.new(sp.outputs["Green"], fb.inputs["Roughness"])
    ft.links.new(sp.outputs["Blue"], fb.inputs["Metallic"])
    obj.data.materials.clear()
    obj.data.materials.append(fm)


def export(name):
    path = os.path.abspath(os.path.join(OUT, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True)
    return path


def soda_can():
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.033, depth=0.122)
    o = bpy.context.object
    # the neck: the top ring pulled in a little
    for v in o.data.vertices:
        if v.co.z > 0.05:
            v.co.x *= 0.82
            v.co.y *= 0.82
    finish(o, material("can_red", (0.72, 0.06, 0.05), rough=0.3, metal=0.85), bevel=0.004)
    weathered(o, (0.72, 0.06, 0.05), rust=0.15, size=512, name="can_worn")


def cardboard_box():
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.object
    o.scale = (0.45, 0.35, 0.32)
    bpy.ops.object.transform_apply(scale=True)
    finish(o, material("cardboard", (0.55, 0.4, 0.24), rough=0.9), bevel=0.008)


def wooden_crate():
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.object
    o.scale = (0.7, 0.7, 0.7)
    bpy.ops.object.transform_apply(scale=True)
    # slats: an inset on each face, pushed in
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.inset(thickness=0.07, depth=-0.025, use_individual=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    finish(o, material("crate_wood", (0.45, 0.3, 0.17), rough=0.85), bevel=0.01)


def bottle():
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.035, depth=0.28)
    o = bpy.context.object
    for v in o.data.vertices:
        if v.co.z > 0.03:
            k = 0.35 if v.co.z > 0.1 else 1.0
            v.co.x *= k
            v.co.y *= k
    finish(o, material("bottle_glass", (0.1, 0.32, 0.12), rough=0.08, metal=0.0), bevel=0.004)


def traffic_cone():
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=0.17, radius2=0.025, depth=0.7)
    o = bpy.context.object
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    base = bpy.context.object
    base.scale = (0.38, 0.38, 0.03)
    base.location = (0, 0, -0.35)
    bpy.ops.object.transform_apply(scale=True, location=True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()
    finish(o, material("cone_orange", (0.95, 0.32, 0.04), rough=0.55), bevel=0.005)


def steel_drum():
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=0.29, depth=0.88)
    o = bpy.context.object
    # two rolling hoops
    for v in o.data.vertices:
        pass
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.loopcut_slide(MESH_OT_loopcut={"number_cuts": 4, "edge_index": 1})
    bpy.ops.object.mode_set(mode="OBJECT")
    for v in o.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.2 and abs(abs(v.co.z) - 0.15) < 0.04:
            v.co.x *= 1.03
            v.co.y *= 1.03
    finish(o, material("drum_blue_rust", (0.12, 0.25, 0.42), rough=0.55, metal=0.7), bevel=0.006)
    weathered(o, (0.12, 0.25, 0.42), rust=0.35, size=1024, name="drum_worn")


def trash_bag():
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.3)
    o = bpy.context.object
    for v in o.data.vertices:
        v.co.z *= 0.8 if v.co.z < 0 else 1.1
        n = math.sin(v.co.x * 23.0) * math.cos(v.co.y * 19.0) * 0.025
        v.co.x += n
        v.co.y -= n
    finish(o, material("bag_black", (0.03, 0.03, 0.035), rough=0.35), bevel=0.0)


PROPS = {
    "soda_can": soda_can,
    "cardboard_box": cardboard_box,
    "wooden_crate": wooden_crate,
    "bottle": bottle,
    "traffic_cone": traffic_cone,
    "steel_drum": steel_drum,
    "trash_bag": trash_bag,
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, build in PROPS.items():
        reset()
        build()
        print("wrote", export(name))
