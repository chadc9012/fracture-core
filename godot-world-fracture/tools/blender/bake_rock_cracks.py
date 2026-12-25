"""Blender (bpy) bake of the rocks' cracks (owner, Dec 25: "Normal mapping cut cracks into boulders and rocks",
"Roughness map", "Ambient occlusion darkens every gap", "Let's start using blender for our 3D models").

Blender's own procedural nodes draw a seamless crack field — 4D Voronoi edges (the fracture network: a few deep
joints, finer cracks between) plus musgrave-style noise for the chipped faces — on a torus, so the square repeats with
no seam. It is baked (Cycles, EMIT) to a 16-bit height map, then turned into:

    textures/pbr/rock_cracks_nor.png   tangent-space normal map (OpenGL, +Y up, what Godot reads)
    textures/pbr/rock_cracks_orm.png   R = occlusion (dark down in the cracks), G = roughness (cracks and dust rougher)

    blender-venv/bin/python tools/blender/bake_rock_cracks.py [size]
"""
import math
import os
import sys

import bpy
import numpy as np

SIZE = int(sys.argv[1]) if len(sys.argv) > 1 else 1024
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "textures", "pbr")


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    bpy.ops.mesh.primitive_plane_add(size=2.0)
    plane = bpy.context.active_object
    m = bpy.data.materials.new("cracks")
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    N = nt.nodes.new
    L = nt.links.new
    out = N("ShaderNodeOutputMaterial")
    emit = N("ShaderNodeEmission")
    L(emit.outputs[0], out.inputs[0])
    tc = N("ShaderNodeTexCoord")
    # the square's UV wrapped onto a torus in 4D: (cos u, sin u, cos v, sin v) — any noise read there tiles exactly
    sep = N("ShaderNodeSeparateXYZ")
    L(tc.outputs["UV"], sep.inputs[0])

    def trig(src, fn):
        mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 2.0 * math.pi
        L(src, mul.inputs[0])
        t = N("ShaderNodeMath"); t.operation = fn
        L(mul.outputs[0], t.inputs[0])
        return t.outputs[0]

    cu, su = trig(sep.outputs["X"], "COSINE"), trig(sep.outputs["X"], "SINE")
    cv, sv = trig(sep.outputs["Y"], "COSINE"), trig(sep.outputs["Y"], "SINE")
    xyz = N("ShaderNodeCombineXYZ")
    L(cu, xyz.inputs[0]); L(su, xyz.inputs[1]); L(cv, xyz.inputs[2])
    # a domain warp, so the joints wander like real fractures instead of tracing tidy cells
    wn = N("ShaderNodeTexNoise"); wn.noise_dimensions = "4D"
    wn.inputs["Scale"].default_value = 1.3; wn.inputs["Detail"].default_value = 3.0
    L(xyz.outputs[0], wn.inputs["Vector"]); L(sv, wn.inputs["W"])
    off = N("ShaderNodeVectorMath"); off.operation = "SUBTRACT"
    L(wn.outputs["Color"], off.inputs[0]); off.inputs[1].default_value = (0.5, 0.5, 0.5)
    warp = N("ShaderNodeVectorMath"); warp.operation = "MULTIPLY_ADD"
    L(off.outputs[0], warp.inputs[0]); warp.inputs[1].default_value = (0.55, 0.55, 0.55)
    L(xyz.outputs[0], warp.inputs[2])
    xyz = warp

    def voronoi(scale, rnd=1.0):
        v = N("ShaderNodeTexVoronoi")
        v.voronoi_dimensions = "4D"
        v.feature = "DISTANCE_TO_EDGE"
        v.inputs["Scale"].default_value = scale
        v.inputs["Randomness"].default_value = rnd
        L(xyz.outputs[0], v.inputs["Vector"])
        L(sv, v.inputs["W"])
        return v.outputs["Distance"]

    def noise(scale, detail):
        n = N("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = 0.62
        L(xyz.outputs[0], n.inputs["Vector"])
        L(sv, n.inputs["W"])
        return n.outputs["Fac"]

    def ramp(src, a, b):
        # smoothstep-ish: a crack is the thin band near a cell edge
        mr = N("ShaderNodeMapRange")
        mr.interpolation_type = "SMOOTHSTEP"
        mr.inputs["From Min"].default_value = a
        mr.inputs["From Max"].default_value = b
        L(src, mr.inputs["Value"])
        return mr.outputs["Result"]

    big = ramp(voronoi(0.9, 1.0), 0.0, 0.035)     # the deep joints (0 in the crack, 1 on the face)
    fine = ramp(voronoi(2.6, 1.0), 0.0, 0.018)    # the finer cracks between them...
    patch = ramp(noise(1.8, 2.0), 0.48, 0.62)     # ...only in patches, not a paving of cells
    inv = N("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
    L(fine, inv.inputs[1])
    cut = N("ShaderNodeMath"); cut.operation = "MULTIPLY"
    L(inv.outputs[0], cut.inputs[0]); L(patch, cut.inputs[1])
    fine2 = N("ShaderNodeMath"); fine2.operation = "SUBTRACT"; fine2.inputs[0].default_value = 1.0
    L(cut.outputs[0], fine2.inputs[1])
    chips = noise(5.0, 10.0)                      # the chipped, pitted faces
    mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"
    L(big, mul.inputs[0]); L(fine2.outputs[0], mul.inputs[1])
    fine_w = N("ShaderNodeMix"); fine_w.data_type = "FLOAT"; fine_w.inputs[0].default_value = 0.6
    L(big, fine_w.inputs[2]); L(mul.outputs[0], fine_w.inputs[3])
    face = N("ShaderNodeMath"); face.operation = "MULTIPLY_ADD"
    L(chips, face.inputs[0]); face.inputs[1].default_value = 0.6
    L(fine_w.outputs[0], face.inputs[2])
    L(face.outputs[0], emit.inputs["Color"])
    img = bpy.data.images.new("height", SIZE, SIZE, float_buffer=True)
    tex = N("ShaderNodeTexImage")
    tex.image = img
    nt.nodes.active = tex
    plane.data.materials.append(m)
    plane.select_set(True)
    bpy.context.view_layer.objects.active = plane
    bpy.ops.object.bake(type="EMIT", margin=0)
    h = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE, SIZE, 4)[..., 0]
    return np.flipud(h)


def blur(a, r):
    # a wrapping box blur (the map tiles, so its edges see the far side)
    for ax in (0, 1):
        acc = np.zeros_like(a)
        for k in range(-r, r + 1):
            acc += np.roll(a, k, axis=ax)
        a = acc / (2 * r + 1)
    return a


def save_png(path, rgb):
    # bpy saves through an image datablock — no extra Python packages
    hgt, wid = rgb.shape[:2]
    im = bpy.data.images.new(os.path.basename(path), wid, hgt, alpha=False)
    px = np.ones((hgt, wid, 4), np.float32)
    px[..., :3] = np.flipud(rgb)
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()


def main():
    h = build()
    h = (h - h.min()) / max(1e-6, h.max() - h.min())
    # normals from the wrapped gradient (strength: cracks a few mm deep across a ~2 m tile)
    s = 6.0
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * s
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * s
    n = np.dstack([-dx, dy, np.ones_like(h) / (SIZE / 512.0)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    nor = n * 0.5 + 0.5
    # occlusion: how far below its neighbourhood a texel sits (the cracks, the pits)
    cav = np.clip((blur(h, 6) - h) * 6.0, 0.0, 1.0)
    occ = 1.0 - 0.75 * cav
    rough = np.clip(0.78 + 0.2 * cav + 0.06 * (1.0 - h), 0.0, 1.0)
    orm = np.dstack([occ, rough, np.zeros_like(h)])
    os.makedirs(OUT, exist_ok=True)
    save_png(os.path.abspath(os.path.join(OUT, "rock_cracks_nor.png")), nor)
    save_png(os.path.abspath(os.path.join(OUT, "rock_cracks_orm.png")), orm)
    print("baked", SIZE, "->", os.path.abspath(OUT))


main()
