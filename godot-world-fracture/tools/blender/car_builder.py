"""World Fracture — cars built in Blender (owner Jan 1 15:21: "Use blender to create vehicles don't like how they come out
on meshy"; picked: a street car, a muscle car and an off-roader, realistic, he judges the renders first).

Each car is built from its spec (SPECS below): a lofted body (side profile, plan, cabin), smoothed, with the wheel arches,
the panel gaps, the glass as separate panes (Glass_front, Glass_back, Glass_L0.., Glass_R0..) so the game's damage breaks
real windows, the wheels as their own nodes (Wheel_FL/FR/RL/RR, each a Tyre_* and a Rim_*) so a tyre can pop, lights
(Light_head, Light_tail, emissive), grille, mirrors, handles, plates, exhausts and a dark interior.

    python3 car_builder.py <spec> [--glb out.glb] [--render out_prefix] [--samples N]

Axes: Blender metres, z up, the nose toward -y (the glTF export turns that into +z, as the fleet's models face).
Names are ours (no real makes).
"""
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix

# ---------------------------------------------------------------- curves

def pchip(points):
    """a smooth curve through (y, v) points that never overshoots them"""
    ys = [p[0] for p in points]
    vs = [p[1] for p in points]
    n = len(ys)
    d = [(vs[i + 1] - vs[i]) / (ys[i + 1] - ys[i]) for i in range(n - 1)]
    m = [0.0] * n
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] <= 0:
            m[i] = 0.0
        else:
            w1 = 2 * (ys[i + 1] - ys[i]) + (ys[i] - ys[i - 1])
            w2 = (ys[i + 1] - ys[i]) + 2 * (ys[i] - ys[i - 1])
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(y):
        if y <= ys[0]:
            return vs[0]
        if y >= ys[-1]:
            return vs[-1]
        i = 0
        while ys[i + 1] < y:
            i += 1
        h = ys[i + 1] - ys[i]
        t = (y - ys[i]) / h
        h00 = 2 * t ** 3 - 3 * t ** 2 + 1
        h10 = t ** 3 - 2 * t ** 2 + t
        h01 = -2 * t ** 3 + 3 * t ** 2
        h11 = t ** 3 - t ** 2
        return h00 * vs[i] + h10 * h * m[i] + h01 * vs[i + 1] + h11 * h * m[i + 1]
    return f


def bump(y, c, wdt):
    return math.exp(-((y - c) / wdt) ** 2)

# ---------------------------------------------------------------- the three cars
# y: metres from the front bumper. zs: the top of the lower body (hood, beltline, deck). roof: the greenhouse top from the
# windshield base to the rear glass base. zb: the body's bottom. w: half width. wc: the cabin's half width at the roof.

SPECS = {
    # a four-door sports sedan (the quality bar's blue car on the Nexus street)
    "street": dict(
        title="Vantage S4", L=4.58, wheelbase=2.64, front_axle=0.93, tyre_r=0.325, tyre_w=0.225, sidewall=0.105,
        track_in=0.035, arch_pad=0.045, flare=0.025,
        zb=[(0, 0.33), (0.35, 0.24), (0.9, 0.25), (3.6, 0.25), (4.2, 0.27), (4.58, 0.40)],
        zs=[(0, 0.68), (0.05, 0.77), (0.25, 0.825), (0.7, 0.865), (1.25, 0.905), (1.62, 0.93), (2.4, 0.965), (3.2, 1.0),
            (3.75, 1.055), (4.25, 1.075), (4.5, 1.05), (4.58, 0.92)],
        roof=[(1.62, 0.93), (1.95, 1.18), (2.32, 1.415), (2.7, 1.445), (3.15, 1.42), (3.5, 1.28), (3.82, 1.058)],
        w=[(0, 0.64), (0.05, 0.78), (0.22, 0.855), (0.6, 0.885), (2.3, 0.895), (4.0, 0.885), (4.38, 0.85),
           (4.53, 0.78), (4.58, 0.68)],
        wc=0.655, tumble_rise=0.6, crown=0.035, boxy=0.0,
        pillars=dict(A_end=2.30, B=2.70, B_w=0.05, C=3.30, quarter=False, back=3.17),
        doors=[1.50, 2.60, 3.38], hood_end=1.60, trunk_start=3.86,
        paint=(0.012, 0.05, 0.32), metallic=0.6, paint_rough=0.28,
        rim="ten", rim_color=(0.62, 0.63, 0.65), caliper=(0.75, 0.05, 0.04),
        head="swept", tail="wrap", grille="mesh", exhaust=[(-0.5, 1), (0.5, 1)], spoiler="lip",
    ),
    # a modern two-door muscle coupe: long hood with a power bulge, short cabin set back, fastback, wide hips, ducktail
    "muscle": dict(
        title="Rift Runner RT", L=4.86, wheelbase=2.82, front_axle=0.98, tyre_r=0.345, tyre_w=0.275, sidewall=0.095,
        track_in=0.03, arch_pad=0.04, flare=0.055,
        zb=[(0, 0.30), (0.35, 0.22), (1.0, 0.24), (3.9, 0.24), (4.5, 0.27), (4.86, 0.40)],
        zs=[(0, 0.62), (0.06, 0.73), (0.3, 0.81), (0.9, 0.88), (1.6, 0.93), (2.02, 0.955), (3.0, 0.985), (3.9, 1.03),
            (4.5, 1.06), (4.78, 1.07), (4.86, 0.90)],
        roof=[(2.02, 0.955), (2.35, 1.16), (2.72, 1.33), (3.05, 1.345), (3.4, 1.31), (3.95, 1.16), (4.45, 1.06)],
        w=[(0, 0.66), (0.06, 0.82), (0.25, 0.9), (0.8, 0.935), (2.3, 0.935), (3.4, 0.95), (4.3, 0.945), (4.7, 0.9),
           (4.86, 0.76)],
        wc=0.63, tumble_rise=0.55, crown=0.03, boxy=0.15, hood_bulge=(0.55, 1.85, 0.34, 0.035),
        pillars=dict(A_end=2.70, B=None, B_w=0.0, C=3.55, quarter=True, back=3.42),
        doors=[2.05, 3.32], hood_end=2.0, trunk_start=4.42,
        paint=(0.42, 0.02, 0.025), metallic=0.5, paint_rough=0.25,
        rim="five", rim_color=(0.08, 0.08, 0.085), caliper=(0.85, 0.55, 0.05),
        head="quad", tail="bar", grille="bars", exhaust=[(-0.62, 2), (0.62, 2)], spoiler="ducktail",
    ),
    # a body-on-frame four-door off-roader: upright glass, flat roof, tall clearance, flares, bar, rack, spare, steps
    "offroad": dict(
        title="Goliath Trail 4x4", L=4.72, wheelbase=2.78, front_axle=0.86, tyre_r=0.425, tyre_w=0.30, sidewall=0.19,
        track_in=-0.04, arch_pad=0.07, flare=0.0,
        zb=[(0, 0.62), (0.3, 0.52), (0.9, 0.52), (3.7, 0.52), (4.4, 0.55), (4.72, 0.66)],
        zs=[(0, 1.00), (0.05, 1.12), (0.2, 1.19), (0.6, 1.22), (1.2, 1.25), (1.42, 1.27), (3.0, 1.30), (4.5, 1.31),
            (4.68, 1.29), (4.72, 1.2)],
        roof=[(1.42, 1.27), (1.58, 1.52), (1.78, 1.86), (2.0, 1.915), (4.2, 1.915), (4.55, 1.89), (4.64, 1.31)],
        w=[(0, 0.86), (0.06, 0.93), (0.2, 0.955), (2.3, 0.965), (4.5, 0.96), (4.66, 0.93), (4.72, 0.88)],
        wc=0.84, tumble_rise=0.3, crown=0.02, boxy=0.75,
        pillars=dict(A_end=1.80, B=2.78, B_w=0.06, C=3.70, quarter=True, D=4.40, back=4.56),
        doors=[1.50, 2.78, 3.70], hood_end=1.40, trunk_start=None, tailgate=True,
        paint=(0.045, 0.06, 0.03), metallic=0.15, paint_rough=0.42,
        rim="beadlock", rim_color=(0.05, 0.05, 0.05), caliper=(0.2, 0.2, 0.2),
        head="round", tail="vertical", grille="slots", exhaust=[(0.55, 1)], spoiler=None,
        offroad=True, head_dz=-0.17,
    ),
}

# ---------------------------------------------------------------- scene and materials

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, metal=0.0, rough=0.5, coat=0.0, emit=None, estr=0.0, alpha=1.0, trans=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    if coat:
        p.inputs["Coat Weight"].default_value = coat
        p.inputs["Coat Roughness"].default_value = 0.03
    if emit:
        p.inputs["Emission Color"].default_value = (*emit, 1)
        p.inputs["Emission Strength"].default_value = estr
    if alpha < 1.0:
        p.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            m.blend_method = "BLEND"
    if trans:
        p.inputs["Transmission Weight"].default_value = trans
    m.diffuse_color = (*color, alpha)
    return m


TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")


def tex_mat(name, color=(0.5, 0.5, 0.5), metal=0.0, rough=0.5, col=None, nrm=None, orm=None, em=None, nstr=1.0, estr=1.0,
            coat=0.0, alpha=1.0):
    """a material from the texture maps (car_textures.py): colour, normal, ORM (roughness in G, metal in B), emission —
    wired as the glTF exporter reads them, so the game gets the same maps"""
    m = mat(name, color, metal, rough, coat=coat, alpha=alpha)
    nt = m.node_tree
    p = nt.nodes.get("Principled BSDF")

    def img(fn, data):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(os.path.join(TEX, fn), check_existing=True)
        if data:
            n.image.colorspace_settings.name = "Non-Color"
        return n
    if col:
        nt.links.new(img(col, False).outputs["Color"], p.inputs["Base Color"])
    if nrm:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = nstr
        nt.links.new(img(nrm, True).outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], p.inputs["Normal"])
    if orm:
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(img(orm, True).outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], p.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], p.inputs["Metallic"])
    if em:
        nt.links.new(img(em, False).outputs["Color"], p.inputs["Emission Color"])
        p.inputs["Emission Strength"].default_value = estr
    return m


def materials(spec, key):
    disc = "drilled" if not spec.get("offroad") else "plain"
    return dict(
        paint=tex_mat("Paint", spec["paint"], spec["metallic"], spec["paint_rough"], nrm="flake_nrm.png", nstr=0.12, coat=1.0),
        trim=mat("Trim", (0.018, 0.018, 0.02), 0.0, 0.32, coat=0.5),
        plastic=tex_mat("Plastic", (0.03, 0.03, 0.032), 0.0, 0.72, nrm="grain_nrm.png", nstr=0.6),
        chrome=mat("Chrome", (0.9, 0.9, 0.92), 1.0, 0.06),
        glass=mat("Glass", (0.006, 0.007, 0.009), 0.0, 0.015, alpha=0.86),
        frit=mat("GlassFrit", (0.008, 0.008, 0.009), 0.0, 0.12),
        rubber=tex_mat("Rubber", (0.02, 0.02, 0.02), 0.0, 0.7, col="tyre_%s_col.jpg" % key, nrm="tyre_%s_nrm.png" % key,
                       orm="tyre_%s_orm.jpg" % key, nstr=1.0),
        spare_rubber=mat("RubberPlain", (0.008, 0.008, 0.008), 0.0, 0.75),
        rim=mat("RimMetal", spec["rim_color"], 0.9, 0.2, coat=0.4),
        disc=tex_mat("Brake", (0.35, 0.35, 0.36), 1.0, 0.35, col="disc_%s_col.jpg" % disc, nrm="disc_%s_nrm.png" % disc,
                     orm="disc_%s_orm.jpg" % disc),
        caliper=mat("Caliper", spec["caliper"], 0.1, 0.35, coat=0.6),
        interior=tex_mat("Interior", (0.03, 0.028, 0.027), 0.0, 0.75, nrm="grain_nrm.png", nstr=0.8),
        leather=tex_mat("Leather", (0.05, 0.035, 0.028) if not spec.get("offroad") else (0.06, 0.05, 0.04), 0.0, 0.55,
                        nrm="grain_nrm.png", nstr=1.5),
        screen=tex_mat("Screen", (0.01, 0.01, 0.012), 0.0, 0.1, em="screen_em.jpg", estr=1.5),
        head_lens=mat("HeadLens", (0.9, 0.92, 0.95), 0.0, 0.0, alpha=0.12),
        head_inner=mat("HeadInner", (0.7, 0.71, 0.73), 1.0, 0.08),
        head_house=mat("HeadHousing", (0.02, 0.02, 0.022), 0.0, 0.35),
        drl=mat("Light_head", (1, 1, 1), 0.0, 0.2, emit=(1.0, 0.97, 0.9), estr=8.0),
        proj_glass=mat("ProjectorGlass", (0.2, 0.22, 0.25), 0.0, 0.0, alpha=0.5),
        tail=tex_mat("Light_tail", (0.35, 0.01, 0.01), 0.0, 0.08, col="tail_col.jpg", em="tail_em.jpg", nrm="tail_nrm.png",
                     estr=2.5),
        tail_lens=mat("TailLens", (0.25, 0.0, 0.0), 0.0, 0.0, alpha=0.35),
        amber=mat("Amber", (0.9, 0.35, 0.02), 0.0, 0.08, emit=(1.0, 0.4, 0.02), estr=0.6),
        plate=tex_mat("Plate", (0.85, 0.86, 0.84), 0.0, 0.4, col="plate_%s_col.jpg" % key, nrm="plate_%s_nrm.png" % key),
        badge=tex_mat("Badge", (0.8, 0.8, 0.8), 1.0, 0.1, col="badge_%s_col.jpg" % key, nrm="badge_%s_nrm.png" % key,
                      orm="badge_%s_orm.jpg" % key),
        grille=tex_mat("GrilleMesh", (0.02, 0.02, 0.02), 0.0, 0.5, col="grille_col.jpg", nrm="grille_nrm.png",
                       orm="grille_orm.jpg"),
        steel=mat("Steel", (0.25, 0.25, 0.26), 0.9, 0.35),
        wiper=mat("Wiper", (0.012, 0.012, 0.012), 0.0, 0.55),
    )


def planar_uv(ob, axes="xz", scale=None, fit=True):
    """UVs from two axes of the object's coordinates: fitted to 0..1 over its extent (a patch, a plate), or `scale` units
    per metre (tiling maps)"""
    me = ob.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uv = me.uv_layers.active.data
    ia, ib = "xyz".index(axes[0]), "xyz".index(axes[1])
    cs = [v.co for v in me.vertices]
    if not cs:
        return
    a0, a1 = min(c[ia] for c in cs), max(c[ia] for c in cs)
    b0, b1 = min(c[ib] for c in cs), max(c[ib] for c in cs)
    for poly in me.polygons:
        for li in poly.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            if scale:
                uv[li].uv = (c[ia] * scale, c[ib] * scale)
            else:
                uv[li].uv = ((c[ia] - a0) / max(a1 - a0, 1e-6), (c[ib] - b0) / max(b1 - b0, 1e-6))


def box_uv(ob, scale):
    """box-projected UVs (each face by its main axis), `scale` units per metre, for the tiling flake and grain maps"""
    me = ob.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uv = me.uv_layers.active.data
    for poly in me.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for li in poly.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv[li].uv = (c[a] * scale, c[b] * scale)


def link(obj, coll=None):
    (coll or bpy.context.scene.collection).objects.link(obj)
    return obj


def from_bmesh(name, bm, material=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    return link(ob)


def apply_mods(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(old)
    return ob


def smooth(ob, angle=None):
    for p in ob.data.polygons:
        p.use_smooth = True
    if angle is not None:
        try:
            with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
                bpy.ops.object.shade_smooth_by_angle(angle=angle)
        except Exception:
            pass


def boolean(ob, cutter, op="DIFFERENCE", fill=None):
    """fill: the material slot for the faces the cut makes (the arch's well, a panel gap's walls)"""
    n_slots = len(ob.data.materials)
    if fill is not None:
        cf = bpy.data.materials.get("CutFill") or bpy.data.materials.new("CutFill")
        cutter.data.materials.clear()
        cutter.data.materials.append(cf)
        for p in cutter.data.polygons:
            p.material_index = 0
    md = ob.modifiers.new("bool", "BOOLEAN")
    md.operation = op
    md.object = cutter
    for solver in ("EXACT", "MANIFOLD", "FAST"):
        try:
            md.solver = solver
            break
        except Exception:
            continue
    try:
        md.use_self = True
    except Exception:
        pass
    apply_mods(ob)
    if fill is not None:
        for p in ob.data.polygons:
            if p.material_index >= n_slots or (ob.data.materials[p.material_index] and ob.data.materials[p.material_index].name == "CutFill"):
                p.material_index = fill
        while len(ob.data.materials) > n_slots:
            ob.data.materials.pop()


def delete(ob):
    bpy.data.objects.remove(ob, do_unlink=True)


def join(obs, name):
    obs = [o for o in obs if o]
    if len(obs) == 1:
        obs[0].name = name
        return obs[0]
    with bpy.context.temp_override(active_object=obs[0], object=obs[0], selected_objects=obs, selected_editable_objects=obs):
        bpy.ops.object.join()
    obs[0].name = name
    return obs[0]

# ---------------------------------------------------------------- primitives

def box(name, size, at, material=None, bevel=0.0, segs=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    ob = from_bmesh(name, bm, material)
    ob.location = at
    if bevel > 0:
        md = ob.modifiers.new("bv", "BEVEL")
        md.width = bevel
        md.segments = segs
        md.limit_method = "NONE"
        apply_mods(ob)
    return ob


def cylinder(name, r, depth, at, axis="X", material=None, segs=32, r2=None, cap=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=segs, radius1=r, radius2=r if r2 is None else r2,
                          depth=depth)
    if axis == "X":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    elif axis == "Y":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"))
    ob = from_bmesh(name, bm, material)
    ob.location = at
    return ob


def tube(name, pts, r, material=None, segs=10):
    """a bent tube through points (bull bars, racks, rails)"""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = max(1, segs // 4)
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1)
    ob = link(bpy.data.objects.new(name, cu))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    delete(ob)
    ob = link(bpy.data.objects.new(name, me))
    if material:
        me.materials.clear()
        me.materials.append(material)
    smooth(ob)
    return ob


def outline_patch(name, outline, y, material, facing=-1, res=1):
    """a flat patch in the x-z plane at y from an outline [(x, z)], filled; facing -1 looks toward -y"""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for x, z in outline]
    f = bm.faces.new(vs if facing < 0 else list(reversed(vs)))
    bmesh.ops.triangulate(bm, faces=[f])
    if res:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=res, use_grid_fill=True)
    ob = from_bmesh(name, bm, material)
    planar_uv(ob, "xz")
    if facing > 0:
        # seen from behind: the map reads left to right from there
        for d in ob.data.uv_layers.active.data:
            d.uv = (1.0 - d.uv[0], d.uv[1])
    return ob


def lamp(body, name, ol, y, facing, house_mat, lens_mat, res, lens_off, skirt_mat, house_off=0.003):
    """a light unit with depth: its back (the housing, or the lit face) on the body, a clear lens standing proud over it,
    and the wall between them, so it reads as a lamp set into the car and not a sticker"""
    d = 1 if facing < 0 else -1
    house = outline_patch(name + "House", ol, y, house_mat, facing, res)
    lens = outline_patch(name + "Lens", ol, y, lens_mat, facing, res)
    wrap_onto(house, body, house_off, d)
    wrap_onto(lens, body, lens_off, d)
    hm, lm = house.data, lens.data
    cnt = {}
    for e in hm.edges:
        cnt[e.key] = 0
    for poly in hm.polygons:
        for k in poly.edge_keys:
            cnt[k] = cnt.get(k, 0) + 1
    bm = bmesh.new()
    for (a, b), n in cnt.items():
        if n != 1:
            continue
        va, vb = hm.vertices[a].co, hm.vertices[b].co
        la, lb = lm.vertices[a].co, lm.vertices[b].co
        vs = [bm.verts.new(va), bm.verts.new(vb), bm.verts.new(lb), bm.verts.new(la)]
        bm.faces.new(vs)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    skirt = from_bmesh(name + "Skirt", bm, skirt_mat)
    return [house, lens, skirt]


def surface_hit(body, x, z, facing):
    """where a line along y at (x, z) meets the body (front or back), and the surface's normal there"""
    o = Vector((x, -2.0 if facing < 0 else 10.0, z))
    dvec = Vector((0, 1 if facing < 0 else -1, 0))
    hit, loc, nrm, _ = body.ray_cast(o, dvec)
    return (loc, nrm) if hit else (None, None)


def rounded_rect(cx, cz, w, h, r, n=5):
    pts = []
    r = min(r, w / 2 - 1e-4, h / 2 - 1e-4)
    for (ox, oz, a0) in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180),
                         (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + ox + r * math.cos(a), cz + oz + r * math.sin(a)))
    return pts


def ellipse(cx, cz, rx, rz, n=24):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cz + rz * math.sin(2 * math.pi * i / n)) for i in range(n)]


def wrap_onto(ob, target, offset, direction):
    """project a patch onto the body along +y (direction=1) or -y (-1), sitting `offset` proud of it"""
    md = ob.modifiers.new("sw", "SHRINKWRAP")
    md.target = target
    md.wrap_method = "PROJECT"
    md.use_project_y = True
    md.use_negative_direction = True
    md.use_positive_direction = True
    md.offset = offset
    md.wrap_mode = "OUTSIDE_SURFACE"
    apply_mods(ob)
    return ob


def wrap_side(ob, target, offset):
    md = ob.modifiers.new("sw", "SHRINKWRAP")
    md.target = target
    md.wrap_method = "PROJECT"
    md.use_project_x = True
    md.use_negative_direction = True
    md.use_positive_direction = True
    md.offset = offset
    md.wrap_mode = "OUTSIDE_SURFACE"
    apply_mods(ob)
    return ob

# ---------------------------------------------------------------- the body

class Body:
    def __init__(self, s):
        self.s = s
        self.L = s["L"]
        self.zb = pchip(s["zb"])
        self.zs0 = pchip(s["zs"])
        self.roof = pchip(s["roof"])
        self.r0, self.r1 = s["roof"][0][0], s["roof"][-1][0]
        self.w0 = pchip(s["w"])
        self.axles = [s["front_axle"], s["front_axle"] + s["wheelbase"]]

    def w(self, y):
        f = self.s["flare"]
        return self.w0(y) + f * (bump(y, self.axles[0], 0.5) + 1.15 * bump(y, self.axles[1], 0.55))

    def zs(self, y):
        return self.zs0(y)

    def zr(self, y):
        if self.r0 < y < self.r1:
            return max(self.zs(y), self.roof(y))
        return self.zs(y)

    def side_x(self, y, z):
        """the body's half width at height z (the side, below the belt)"""
        half = self.section(y)[:8]
        for (x0, z0), (x1, z1) in zip(half, half[1:]):
            if z0 <= z <= z1 and z1 > z0:
                return x0 + (x1 - x0) * (z - z0) / (z1 - z0)
        return half[-1][0] if z > half[-1][1] else half[0][0]

    def section(self, y):
        """right half of the cross-section, bottom centre to top centre: [(x, z)]"""
        s = self.s
        zb, zs, zr, w = self.zb(y), self.zs(y), self.zr(y), self.w(y)
        h = max(0.0, zr - zs)
        wc = min(s["wc"], w * 0.93)
        bx = s["boxy"]
        crown = s["crown"]
        hb = s.get("hood_bulge")
        side = zs - zb
        pts = [
            (0.0, zb),
            (w * 0.55, zb),
            (w * (0.88 + 0.08 * bx), zb + 0.005),
            (w * (0.975 + 0.02 * bx), zb + side * (0.16 - 0.08 * bx)),
            (w, zb + side * 0.42),
            (w * 0.998, zb + side * 0.74),
            (w * (0.975 + 0.02 * bx), zs - side * (0.05 - 0.03 * bx)),
            (w * (0.93 + 0.05 * bx), zs),
        ]
        belt_x = w * (0.93 + 0.05 * bx)
        # the greenhouse: from the belt, the side glass leans in to wc (tumblehome), then the roof
        gh = [(0.02, 0.03), (0.35 * s["tumble_rise"] + 0.15, 0.5), (1.0 - 0.06 * (1 - bx), 0.93 + 0.05 * bx),
              (0.86 + 0.1 * bx, 1.0), (0.5, 1.0), (0.0, 1.0)]
        for i, (fx, fz) in enumerate(gh):
            if i < 3:
                x = belt_x + (wc - belt_x) * [0.08, 0.55, 1.0][i]
            else:
                x = wc * fx
            z = zs + h * fz
            k = max(0.0, 1.0 - (x / max(w, 1e-3)) ** 2)
            if h < 0.02:
                # hood / deck: the crown across; the muscle car's power bulge
                x = belt_x * [0.86, 0.7, 0.55, 0.38, 0.2, 0.0][i]
                k = max(0.0, 1.0 - (x / max(w, 1e-3)) ** 2)
                z = zs + crown * k * (1.5 + bx * -0.8)
                if hb and hb[0] < y < hb[1]:
                    a = math.sin(math.pi * (y - hb[0]) / (hb[1] - hb[0])) ** 0.5
                    z += hb[3] * a * max(0.0, 1.0 - (x / hb[2]) ** 4)
            else:
                z += crown * k * (0.6 if i >= 3 else 0.0)
            pts.append((x, z))
        return pts

    def stations(self):
        L = self.L
        n = 120
        ys = [L * (0.5 - 0.5 * math.cos(math.pi * i / n)) for i in range(n + 1)]
        p = self.s["pillars"]
        need = [self.r0 + 0.003, self.r1 - 0.003, p["A_end"], p["C"], p["back"], self.side_start()]
        if p.get("B"):
            need += [p["B"] - p["B_w"], p["B"] + p["B_w"]]
        if p.get("quarter"):
            need += [p["C"] + 0.09, self.quarter_end()]
        for y in need:
            k = min(range(1, len(ys) - 1), key=lambda i: abs(ys[i] - y))
            ys[k] = y
        return sorted(set(round(y, 5) for y in ys))

    def side_start(self):
        p = self.s["pillars"]
        return self.r0 + 0.32 * (p["A_end"] - self.r0)

    def quarter_end(self):
        p = self.s["pillars"]
        return p.get("D", p["back"] - 0.12)

    # face classes: material (0 paint, 1 glass, 2 trim, 3 plastic) and the pane
    PANES = {"front": 1, "back": 2, "L0": 3, "L1": 4, "L2": 5, "R0": 6, "R1": 7, "R2": 8}

    def classify(self, ym, hl, hh, right):
        p = self.s["pillars"]
        if hh <= 2:
            return 3, 0
        gh = self.r0 < ym < self.r1 and self.zr(ym) - self.zs(ym) > 0.03
        if not gh:
            return 0, 0
        side = "R" if right else "L"
        if hl == 7:
            return 2, 0                                   # the window's rubber seal along the belt
        if hl in (8, 9):
            if ym < self.side_start():
                return 2, 0                               # the little fixed triangle
            if p.get("B") and p["B"] - p["B_w"] <= ym <= p["B"] + p["B_w"]:
                return 2, 0                               # B pillar, gloss black
            if ym < (p["B"] - p["B_w"] if p.get("B") else p["C"]):
                return 1, self.PANES[side + "0"]
            if p.get("B") and ym < p["C"]:
                return 1, self.PANES[side + "1"]
            if p.get("quarter") and p["C"] + 0.09 <= ym < self.quarter_end():
                return 1, self.PANES[side + "2"]
            return 0, 0
        if hl >= 11:
            if ym < p["A_end"]:
                return 1, self.PANES["front"]
            if ym > p["back"]:
                return 1, self.PANES["back"]
        return 0, 0

    def build(self):
        ys = self.stations()
        bm = bmesh.new()
        pane_l = bm.faces.layers.int.new("pane")
        crease = bm.edges.layers.float.new("crease_edge")
        rings = []
        half_n = None
        for y in ys:
            half = self.section(y)
            half_n = len(half)
            loop = half + [(-x, z) for (x, z) in reversed(half[1:-1])]
            rings.append([bm.verts.new((x, y, z)) for x, z in loop])
        m = len(rings[0])
        top = half_n - 1

        def hidx(q):
            q %= m
            return q if q <= top else m - q
        for ri, (a, b) in enumerate(zip(rings, rings[1:])):
            ym = (ys[ri] + ys[ri + 1]) / 2
            for i in range(m):
                j = (i + 1) % m
                f = bm.faces.new((a[i], a[j], b[j], b[i]))
                h0, h1 = hidx(i), hidx(j)
                mi, pn = self.classify(ym, min(h0, h1), max(h0, h1), i < top)
                f.material_index = mi
                f[pane_l] = pn
        # the ends: inset rings then a fan, so the nose and tail are flat with rounded edges
        for ring, sign in ((rings[0], -1), (rings[-1], 1)):
            c = Vector((0, 0, 0))
            for v in ring:
                c += v.co
            c /= len(ring)
            prev = ring
            for (sc, dy) in ((0.9, 0.018), (0.55, 0.026)):
                nr = [bm.verts.new((c + (v.co - c) * sc) + Vector((0, sign * dy, 0))) for v in ring]
                for i in range(m):
                    j = (i + 1) % m
                    q = (prev[i], prev[j], nr[j], nr[i])
                    bm.faces.new(q if sign > 0 else tuple(reversed(q)))
                prev = nr
            cv = bm.verts.new(c + Vector((0, sign * 0.03, 0)))
            for i in range(m):
                j = (i + 1) % m
                t = (prev[i], prev[j], cv)
                bm.faces.new(t if sign > 0 else tuple(reversed(t)))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for e in bm.edges:
            if len(e.link_faces) != 2:
                continue
            f0, f1 = e.link_faces
            if f0.material_index != f1.material_index:
                e[crease] = 0.75
        for ring in rings:
            for q in range(m):
                h = hidx(q)
                v0, v1 = ring[q], ring[(q + 1) % m]
        # lines along the car: the character line (5) and the belt (7), half-sharp
        for q in range(m):
            if hidx(q) in (5, 7) and q != top:
                for a, b in zip(rings, rings[1:]):
                    e = bm.edges.get((a[q], b[q]))
                    if e:
                        e[crease] = max(e[crease], 0.55 if hidx(q) == 7 else 0.4)
        for ring in (rings[0], rings[-1]):
            for q in range(m):
                e = bm.edges.get((ring[q], ring[(q + 1) % m]))
                if e:
                    e[crease] = 0.45
        ob = from_bmesh("Body", bm)
        for k in ("Paint", "Glass", "Trim", "Plastic"):
            ob.data.materials.append(bpy.data.materials[k])
        md = ob.modifiers.new("sub", "SUBSURF")
        md.levels = 2
        md.render_levels = 2
        apply_mods(ob)
        smooth(ob)
        return ob

# ---------------------------------------------------------------- wheels

def tyre_mesh(name, r, w, side_h, tread, offroad, material):
    segs = 128 if not offroad else 96
    r_in = r - side_h
    # profile across the width (x) with radius; j index used for the tread pattern
    prof = [(-w * 0.44, r_in), (-w * 0.5, r_in + side_h * 0.35), (-w * 0.5, r_in + side_h * 0.7),
            (-w * 0.47, r - side_h * 0.08), (-w * 0.40, r - 0.004), (-w * 0.24, r), (-w * 0.08, r), (w * 0.08, r),
            (w * 0.24, r), (w * 0.40, r - 0.004), (w * 0.47, r - side_h * 0.08), (w * 0.5, r_in + side_h * 0.7),
            (w * 0.5, r_in + side_h * 0.35), (w * 0.44, r_in)]
    tread_j = [4, 5, 6, 7, 8, 9]
    bm = bmesh.new()
    rings = []
    for k in range(segs):
        a = 2 * math.pi * k / segs
        ring = []
        for j, (x, rad) in enumerate(prof):
            rr = rad
            if j in tread_j:
                blk = (k // 2 + (j - 4) // 2) % 2 if not offroad else (k // 3 + (1 if j in (4, 9) else 0)) % 2
                groove = (j in (6, 7) and k % 2 == 0) if not offroad else False
                if blk == 1 or groove:
                    rr -= tread
            if offroad and j in (3, 10) and (k // 3) % 2 == 0:
                rr += 0.012        # shoulder lugs
            ring.append(bm.verts.new((x, rr * math.cos(a), rr * math.sin(a))))
        rings.append(ring)
    uvl = bm.loops.layers.uv.new("UVMap")
    tv = [0.0, 0.08, 0.17, 0.25, 0.3, 0.38, 0.46, 0.54, 0.62, 0.7, 0.75, 0.82, 0.92, 1.0]      # car_textures.TYRE_V
    for k in range(segs):
        a, b = rings[k], rings[(k + 1) % segs]
        for j in range(len(prof) - 1):
            f = bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
            u0, u1 = k / segs, (k + 1) / segs
            for loop, uv in zip(f.loops, ((u0, tv[j]), (u1, tv[j]), (u1, tv[j + 1]), (u0, tv[j + 1]))):
                loop[uvl].uv = uv
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = from_bmesh(name, bm, material)
    smooth(ob, math.radians(35))
    return ob


def rim_mesh(name, spec, M, r_rim, w):
    style = spec["rim"]
    parts = []
    out = w * 0.40          # the face of the rim, toward +x (outboard)
    # barrel (dark, inside) and the lip
    barrel = cylinder(name + "_barrel", r_rim - 0.006, w * 0.86, (0, 0, 0), "X", M["steel"], 48, cap=False)
    parts.append(barrel)
    lip = tyre_lip(name + "_lip", r_rim, out, M["rim"] if style != "beadlock" else M["steel"])
    parts.append(lip)
    hub = cylinder(name + "_hub", 0.085, 0.05, (out - 0.045, 0, 0), "X", M["rim"], 32)
    parts.append(hub)
    cap = cylinder(name + "_cap", 0.045, 0.03, (out - 0.008, 0, 0), "X", M["chrome"] if style != "beadlock" else M["trim"], 24)
    parts.append(cap)
    for i in range(5 if style != "beadlock" else 6):
        a = 2 * math.pi * i / (5 if style != "beadlock" else 6)
        parts.append(cylinder(name + "_lug%d" % i, 0.011, 0.03, (out - 0.02, 0.058 * math.cos(a), 0.058 * math.sin(a)), "X",
                              M["chrome"], 8))
    if style == "ten":
        n, sw, twin = 10, 0.026, False
    elif style == "five":
        n, sw, twin = 5, 0.05, True
    else:
        n, sw, twin = 6, 0.07, False
    for i in range(n):
        a = 2 * math.pi * i / n
        offs = [(-0.2, sw * 0.55), (0.2, sw * 0.55)] if twin else [(0.0, sw)]
        for da, ww in offs:
            sp = spoke(name + "_sp%d" % i, r_rim, out, ww, style == "beadlock")
            sp.rotation_euler = (a + da / 2.5, 0, 0)
            parts.append(sp)
            sp.data.materials.append(M["rim"])
    if style == "beadlock":
        ring = tyre_lip(name + "_bead", r_rim + 0.012, out + 0.012, M["rim"], thick=0.03)
        parts.append(ring)
        for i in range(16):
            a = 2 * math.pi * i / 16
            parts.append(cylinder(name + "_bolt%d" % i, 0.008, 0.02, (out + 0.03, (r_rim + 0.01) * math.cos(a),
                                                                       (r_rim + 0.01) * math.sin(a)), "X", M["chrome"], 6))
    disc = cylinder(name + "_disc", r_rim * 0.8, 0.028, (-w * 0.05, 0, 0), "X", M["disc"], 64)
    planar_uv(disc, "yz")
    parts.append(disc)
    for p in parts:
        bpy.context.view_layer.update()
    for p in parts:
        if p.rotation_euler.x:
            p.data.transform(p.matrix_basis)
            p.matrix_basis = Matrix.Identity(4)
        elif p.location.length:
            p.data.transform(Matrix.Translation(p.location))
            p.location = (0, 0, 0)
    ob = join(parts, name)
    smooth(ob, math.radians(40))
    return ob


def tyre_lip(name, r, x, material, thick=0.018):
    bm = bmesh.new()
    segs = 64
    prof = [(x - 0.03, r - 0.004), (x, r - 0.006), (x + 0.004, r + thick * 0.4), (x - 0.005, r + thick), (x - 0.03, r + thick)]
    rings = []
    for k in range(segs):
        a = 2 * math.pi * k / segs
        rings.append([bm.verts.new((px, pr * math.cos(a), pr * math.sin(a))) for px, pr in prof])
    for k in range(segs):
        a, b = rings[k], rings[(k + 1) % segs]
        for j in range(len(prof) - 1):
            bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return from_bmesh(name, bm, material)


def spoke(name, r_rim, out, width, flat):
    """one spoke from the hub out to the lip, dished (its outer end further out), as a tapered box"""
    bm = bmesh.new()
    r0, r1 = 0.07, r_rim - 0.004
    d = 0.018 if not flat else 0.012
    x0, x1 = out - 0.05, out - (0.004 if not flat else 0.03)
    w0, w1 = width * 1.15, width * (0.75 if not flat else 1.3)
    vs = []
    for (r, x, ww) in ((r0, x0, w0), (r1, x1, w1)):
        for (dx, dy) in ((d, -ww / 2), (d, ww / 2), (-d, ww / 2), (-d, -ww / 2)):
            vs.append(bm.verts.new((x + dx, dy, r)))
    q = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    for f in q:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = from_bmesh(name, bm)
    md = ob.modifiers.new("bv", "BEVEL")
    md.width = 0.006
    md.segments = 2
    apply_mods(ob)
    return ob


def wheels(body, B, M, s):
    r, w = s["tyre_r"], s["tyre_w"]
    r_rim = r - s["sidewall"]
    made = {}
    proto_t = tyre_mesh("TyreProto", r, w, s["sidewall"], 0.012 if not s.get("offroad") else 0.03, s.get("offroad"), M["rubber"])
    proto_r = rim_mesh("RimProto", s, M, r_rim, w)
    for key, ay in (("F", B.axles[0]), ("R", B.axles[1])):
        for side, sx in (("L", -1), ("R", 1)):
            x = sx * (B.w(ay) - w / 2 - s["track_in"])
            e = link(bpy.data.objects.new("Wheel_%s%s" % (key, side), None))
            e.empty_display_size = r
            e.location = (x, ay, r)
            for proto, nm in ((proto_t, "Tyre"), (proto_r, "Rim")):
                o = link(bpy.data.objects.new("%s_%s%s" % (nm, key, side), proto.data.copy()))
                o.parent = e
                if sx < 0:
                    o.rotation_euler = (0, 0, math.pi)
            # the caliper does not turn with the wheel: it hangs on the car, over the disc toward the rear
            th = math.radians(55)
            d = r_rim * 0.64
            cal = box("Caliper_%s%s" % (key, side), (0.055, 0.07, 0.15), (0, 0, 0), M["caliper"], bevel=0.015)
            cal.data.transform(Matrix.Rotation(-th, 4, "X"))
            cal.location = (x - sx * w * 0.12, ay + d * math.sin(th), r + d * math.cos(th))
            made[key + side] = e
    delete(proto_t)
    delete(proto_r)
    return made

# ---------------------------------------------------------------- arches, seams, glass, trim

def cut_arches(body, B, M, s):
    r = s["tyre_r"] + s["arch_pad"]
    cutters = []
    liners = []
    for ay in B.axles:
        for sx in (-1, 1):
            wx = B.w(ay)
            depth = 0.55 if not s.get("offroad") else 0.62
            c = cylinder("ArchCut", r, depth, (sx * (wx - depth / 2 + 0.2), ay, s["tyre_r"]), "X", None, 64)
            cutters.append(c)
            # the dark wheel-well behind the tyre: the upper half of a drum, facing in
            bm = bmesh.new()
            segs = 72
            x_in, x_out = sx * (wx - depth + 0.2), sx * (wx - 0.16)
            rows = []
            for k in range(segs + 1):
                a = math.pi * (-0.12 + 1.24 * k / segs)
                yy, zz = ay + r * 0.98 * math.cos(a), s["tyre_r"] + r * 0.98 * math.sin(a)
                xo = sx * (B.side_x(yy, zz) - 0.035)
                rows.append((bm.verts.new((x_in, yy, zz)), bm.verts.new((xo, yy, zz))))
            for (a0, a1), (b0, b1) in zip(rows, rows[1:]):
                f = bm.faces.new((a0, b0, b1, a1))
            cen = bm.verts.new((x_in, ay, s["tyre_r"] - r * 0.2))
            for (a0, _), (b0, _) in zip(rows, rows[1:]):
                bm.faces.new((a0, cen, b0))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            for f in bm.faces:
                c0 = f.calc_center_median()
                # normals toward the wheel's axis / outward, so the liner is seen from the arch
                axis_pt = Vector((c0.x, ay, s["tyre_r"]))
                if f.normal.dot(axis_pt - c0) < 0 and abs(f.normal.x) < 0.9:
                    f.normal_flip()
                if abs(f.normal.x) >= 0.9 and f.normal.x * sx < 0:
                    f.normal_flip()
            liners.append(from_bmesh("Well", bm, M["plastic"]))
    cut = join(cutters, "ArchCutters")
    boolean(body, cut, fill=3)
    delete(cut)
    return join(liners, "WheelWells")


def cut_seams(body, B, s):
    """the panel gaps: thin slots through the skin (the dark interior shows through as a line)"""
    g = 0.0045
    cs = []
    for y in s["doors"]:
        zs = B.zs(y)
        zb = B.zb(y)
        for sx in (-1, 1):
            w = B.w(y)
            c = box("Seam", (0.25, g, zs - zb - 0.09), (sx * (w + 0.02), y, (zs + zb) / 2 + 0.03), None)
            c.rotation_euler = (math.radians(-4 if y < B.axles[1] else 4), 0, 0)
            cs.append(c)
    # the doors' bottom edge along the sill
    d0, d1 = s["doors"][0], s["doors"][-1]
    for sx in (-1, 1):
        ym = (d0 + d1) / 2
        c = box("Seam", (0.25, d1 - d0, g), (sx * (B.w(ym) + 0.02), ym, B.zb(ym) + 0.075), None)
        cs.append(c)
    # hood
    he = s["hood_end"]
    for sx in (-1, 1):
        c = box("Seam", (g, he - 0.12, 0.3), (sx * B.w(he / 2) * 0.86, he / 2 + 0.04, B.zs(he / 2)), None)
        cs.append(c)
    cs.append(box("Seam", (B.w(he) * 1.72, g, 0.25), (0, he - 0.03, B.zs(he)), None))
    ts = s.get("trunk_start")
    if ts:
        te = B.L - 0.1
        for sx in (-1, 1):
            c = box("Seam", (g, te - ts, 0.3), (sx * B.w(ts) * 0.84, (ts + te) / 2, B.zs((ts + te) / 2)), None)
            cs.append(c)
        cs.append(box("Seam", (B.w(ts) * 1.68, g, 0.25), (0, ts, B.zs(ts)), None))
    if s.get("tailgate"):
        y = B.L - 0.06
        for sx in (-1, 1):
            cs.append(box("Seam", (g, 0.3, B.zs(y) - B.zb(y) - 0.1), (sx * B.w(y) * 0.86, y, (B.zs(y) + B.zb(y)) / 2 + 0.02), None))
    # the bumpers' top lines, front and back, wrapping round the corners
    L = B.L
    zr_ = B.zb(L - 0.1) + (0.36 if not s.get("offroad") else 0.3)
    cs.append(box("Seam", (B.w(L - 0.3) * 2 + 0.3, 0.55, g), (0, L - 0.2, zr_), None))
    zf_ = B.zs(0.25) - 0.1 + s.get("head_dz", 0.0) - 0.085
    cs.append(box("Seam", (B.w(0.2) * 2 + 0.3, 0.5, g), (0, 0.13, zf_), None))
    # the fuel door: a thin ring cut through the skin above the right rear wheel
    yf = s["pillars"]["C"] + 0.2
    zf = B.zs(yf) - 0.14
    xf = B.side_x(yf, zf)
    bm = bmesh.new()
    ro, ri, segs = 0.085, 0.081, 40
    rings = []
    for x in (xf - 0.06, xf + 0.06):
        for r in (ro, ri):
            rings.append([bm.verts.new((x, yf + r * math.cos(2 * math.pi * k / segs), zf + r * math.sin(2 * math.pi * k / segs)))
                          for k in range(segs)])
    o0, i0, o1, i1 = rings
    for k in range(segs):
        j = (k + 1) % segs
        bm.faces.new((o0[k], o0[j], o1[j], o1[k]))
        bm.faces.new((i0[j], i0[k], i1[k], i1[j]))
        bm.faces.new((o0[j], o0[k], i0[k], i0[j]))
        bm.faces.new((o1[k], o1[j], i1[j], i1[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    cs.append(from_bmesh("FuelCut", bm))
    for c in cs:
        bpy.context.view_layer.update()
        c.data.transform(c.matrix_basis)
        c.matrix_basis = Matrix.Identity(4)
    cut = join(cs, "SeamCut")
    boolean(body, cut, fill=2)
    delete(cut)


def split_glass(body, B, M, s):
    """the windows become their own panes (by the pane each face was built with)"""
    me = body.data
    names = {v: k for k, v in Body.PANES.items()}
    att = me.attributes.get("pane")
    out = []
    for code, pane in sorted(names.items()):
        bm = bmesh.new()
        bm.from_mesh(me)
        lay = bm.faces.layers.int.get("pane")
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not (f.material_index == 1 and f[lay] == code)], context="FACES")
        if not bm.faces:
            bm.free()
            continue
        # a touch in from the body, as glass sits in its frame
        bm.normal_update()
        for v in bm.verts:
            v.co -= v.normal * 0.006
        # the black dotted border round the fixed glass (front and back): the faces on the pane's edge
        frit = set()
        if pane in ("front", "back"):
            edge_v = {v for e in bm.edges if len(e.link_faces) == 1 for v in e.verts}
            for f in bm.faces:
                if any(v in edge_v for v in f.verts):
                    frit.add(f.index)
        bm.faces.index_update()
        frit_idx = [f.index for f in bm.faces if f.index in frit]
        g = from_bmesh("Glass_" + pane, bm)
        g.data.materials.clear()
        g.data.materials.append(M["glass"])
        g.data.materials.append(M["frit"])
        fs = set(frit_idx)
        for p_ in g.data.polygons:
            p_.material_index = 1 if p_.index in fs else 0
        smooth(g)
        out.append(g)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 1], context="FACES")
    bm.to_mesh(me)
    bm.free()
    return out


def interior(body, B, M, s):
    """the inside seen through the glass: a dark shell, seats, the dash, the wheel"""
    parts = []
    # the shell pushed 3 cm in and turned inside out, so it is seen only from inside
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.normal_update()
    for v in bm.verts:
        v.co -= v.normal * 0.03
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    inner = from_bmesh("InteriorShell", bm, M["interior"])
    for p in inner.data.polygons:
        p.material_index = 0
    parts.append(inner)
    a = s["pillars"]["A_end"]
    wc = s["wc"]
    Lm = M["leather"]
    seat_rows = [a + 0.55] + ([a + 1.3] if s["pillars"].get("B") else [a + 1.2])
    for i, y in enumerate(seat_rows):
        zf = B.zb(y) + 0.1
        top = B.zr(y + 0.3) - 0.14            # the headrest stays under the headliner
        for sx in ((-1, 1) if i == 0 else (0,)):
            wdt = 0.5 if i == 0 else wc * 1.5
            x = sx * wc * 0.5
            zc = zf + 0.22
            parts.append(box("Seat", (wdt, 0.48, 0.11), (x, y, zc), Lm, 0.035, 3))
            back_h = max(0.2, top - 0.2 - zc)
            back = box("SeatBack", (wdt, 0.11, back_h), (x, y + 0.27, zc + back_h / 2 + 0.02), Lm, 0.04, 3)
            back.rotation_euler = (math.radians(-12), 0, 0)
            parts.append(back)
            if i == 0:
                for bx in (-1, 1):
                    parts.append(box("Bolster", (0.07, 0.44, 0.09), (x + bx * (wdt / 2 - 0.03), y, zc + 0.06), Lm, 0.03, 3))
                    bb = box("BackBolster", (0.07, 0.12, back_h * 0.8), (x + bx * (wdt / 2 - 0.03), y + 0.25, zc + back_h * 0.45), Lm, 0.03, 3)
                    bb.rotation_euler = (math.radians(-12), 0, 0)
                    parts.append(bb)
            parts.append(box("Headrest", (0.24 if i == 0 else wdt * 0.8, 0.09, 0.15), (x, y + 0.34, top - 0.08), Lm, 0.035, 3))
    zd = B.zs(a) - 0.02
    parts.append(box("Dash", (wc * 2.1, 0.45, 0.2), (0, a + 0.05, zd), M["interior"], 0.05, 3))
    parts.append(box("DashPad", (wc * 2.0, 0.3, 0.05), (0, a - 0.02, zd + 0.11), Lm, 0.02))
    parts.append(box("Console", (0.22, 0.9, 0.18), (0, a + 0.65, B.zb(a + 0.6) + 0.35), M["interior"], 0.03))
    # the cluster behind the wheel and the centre screen
    cl = box("Cluster", (0.3, 0.012, 0.11), (wc * 0.5, a + 0.2, zd + 0.1), M["screen"], 0.004)
    cl.rotation_euler = (math.radians(-15), 0, 0)
    parts.append(cl)
    sc_ = box("CentreScreen", (0.26, 0.012, 0.15), (0, a + 0.12, zd + 0.19), M["screen"], 0.004)
    sc_.rotation_euler = (math.radians(-12), 0, 0)
    parts.append(sc_)
    # the wheel: rim, three spokes, hub
    wx, wy, wz = wc * 0.5, a + 0.36, zd + 0.06
    ring = tube("WheelRim", [(wx + 0.17 * math.cos(t), wy, wz + 0.17 * math.sin(t)) for t in
                             [2 * math.pi * k / 32 for k in range(33)]], 0.016, Lm)
    parts.append(ring)
    parts.append(cylinder("WheelHub", 0.06, 0.05, (wx, wy + 0.01, wz), "Y", M["interior"], 24))
    for t in (0, math.pi, -math.pi / 2):
        parts.append(tube("Spoke", [(wx, wy + 0.01, wz), (wx + 0.16 * math.cos(t), wy, wz + 0.16 * math.sin(t))], 0.012, M["interior"]))
    col_ = tube("Column", [(wx, wy + 0.03, wz), (wx, wy - 0.25, wz - 0.12)], 0.03, M["interior"])
    parts.append(col_)
    wheel_parts = parts[-6:]
    piv = Vector((wx, wy, wz))
    for o in wheel_parts:
        o.data.transform(o.matrix_basis)
        o.matrix_basis = Matrix.Identity(4)
        o.data.transform(Matrix.Translation(piv) @ Matrix.Rotation(math.radians(-22), 4, "X") @ Matrix.Translation(-piv))
    for p in parts:
        bpy.context.view_layer.update()
        p.data.transform(p.matrix_basis)
        p.matrix_basis = Matrix.Identity(4)
    return join(parts, "Interior")

# ---------------------------------------------------------------- lights, grille, details

def front_details(body, B, M, s):
    out = []
    zs0 = B.zs(0.25)
    w = B.w(0.2)
    head = s["head"]
    hz = zs0 - 0.1 + s.get("head_dz", 0.0)
    for sx in (-1, 1):
        rv = (-1 if sx > 0 else 1)
        if head == "swept":
            ol = [(sx * w * 0.93, hz + 0.035), (sx * w * 0.76, hz + 0.08), (sx * w * 0.5, hz + 0.072), (sx * w * 0.36, hz + 0.02),
                  (sx * w * 0.4, hz - 0.035), (sx * w * 0.68, hz - 0.052), (sx * w * 0.92, hz - 0.035)]
            drl_ol = [(sx * w * 0.9, hz - 0.026), (sx * w * 0.68, hz - 0.04), (sx * w * 0.45, hz - 0.024),
                      (sx * w * 0.44, hz - 0.01), (sx * w * 0.68, hz - 0.026), (sx * w * 0.9, hz - 0.013)]
            projs = [(sx * w * 0.6, hz + 0.028, 0.034), (sx * w * 0.8, hz + 0.028, 0.03)]
        elif head == "quad":
            ol = rounded_rect(sx * w * 0.66, hz + 0.01, w * 0.5, 0.11, 0.03)
            drl_ol = None
            projs = [(sx * w * 0.52, hz + 0.01, 0.042), (sx * w * 0.79, hz + 0.01, 0.042)]
        else:  # round
            ol = ellipse(sx * w * 0.56, hz - 0.02, 0.092, 0.092, 28)
            drl_ol = None
            projs = [(sx * w * 0.56, hz - 0.02, 0.05)]
        if sx > 0:
            ol = list(reversed(ol))
        out += lamp(body, "Head", ol, -0.3, -1, M["head_house"], M["head_lens"], 3, 0.034, M["head_house"])
        inner = outline_patch("HeadInner", [(x * 0.97 + (sum(p_[0] for p_ in ol) / len(ol)) * 0.03, z) for x, z in ol], -0.3,
                              M["head_inner"], res=3)
        wrap_onto(inner, body, 0.006, 1)
        out.append(inner)
        for (px, pz, pr) in projs:
            loc, nrm = surface_hit(body, px, pz, -1)
            if loc is None:
                continue
            bowl = cylinder("Bowl", pr, 0.03, (0, 0, 0), "Y", M["head_inner"], 32, r2=pr * 0.55)
            bowl.data.transform(Matrix.Translation(loc + Vector((0, -0.012, 0))))
            dome = cylinder("Projector", pr * 0.78, 0.014, (0, 0, 0), "Y", M["proj_glass"], 32, r2=pr * 0.6)
            dome.data.transform(Matrix.Translation(loc + Vector((0, -0.024, 0))))
            ring_ = cylinder("ProjRing", pr * 0.9, 0.006, (0, 0, 0), "Y", M["drl"], 32)
            ring_.data.transform(Matrix.Translation(loc + Vector((0, -0.018, 0))))
            out += [bowl, dome, ring_]
        if drl_ol:
            drl = outline_patch("DRL", drl_ol[::rv], -0.3, M["drl"], res=2)
            wrap_onto(drl, body, 0.012, 1)
            out.append(drl)
        # the amber side marker
        am = outline_patch("Amber", rounded_rect(0, 0, 0.06, 0.025, 0.01), 0, M["amber"])
        am.rotation_euler = (0, 0, math.pi / 2 * sx)
        am.location = (sx * (B.w(0.5) + 0.06), 0.5, hz - 0.06)
        bpy.context.view_layer.update()
        am.data.transform(am.matrix_basis)
        am.matrix_basis = Matrix.Identity(4)
        wrap_side(am, body, 0.004)
        out.append(am)
    # grille and intake
    g = s["grille"]
    gz = hz - 0.03
    gw = w * (0.62 if g != "slots" else 0.8)
    grille = outline_patch("Grille", rounded_rect(0, gz, gw * (1.35 if g == "bars" else 1.0), 0.15 if g != "slots" else 0.26, 0.04),
                           -0.3, M["grille"] if g != "slots" else M["trim"], res=2)
    wrap_onto(grille, body, 0.003, 1)
    out.append(grille)
    bars = []
    if g == "mesh":
        bars.append(outline_patch("GrilleBar", rounded_rect(0, gz + 0.0, gw * 0.96, 0.012, 0.005), -0.3, M["chrome"], res=1))
    elif g == "bars":
        for j in range(2):
            bars.append(outline_patch("GrilleBar", rounded_rect(0, gz - 0.03 + j * 0.06, gw * 1.25, 0.01, 0.004), -0.3, M["trim"], res=1))
    else:
        for i in range(7):
            bars.append(outline_patch("GrilleSlot", rounded_rect(-gw * 0.42 + i * gw * 0.14, gz, 0.035, 0.2, 0.012), -0.3, M["paint"], res=1))
    for b_ in bars:
        wrap_onto(b_, body, 0.0065, 1)
    if bars:
        out.append(join(bars, "GrilleBars"))
    out.append(badge_patch(body, M, 0.0, gz + (0.1 if g != "slots" else 0.0), -1, 0.075 if g != "slots" else 0.09,
                           0.009 if g != "slots" else 0.012))
    lz = B.zb(0.1) + 0.1
    intake = outline_patch("Intake", rounded_rect(0, lz, w * 1.1, 0.09, 0.03), -0.3, M["grille"], res=2)
    wrap_onto(intake, body, 0.003, 1)
    out.append(intake)
    plate = outline_patch("PlateF", rounded_rect(0, lz + 0.1, 0.5, 0.12, 0.01), -0.3, M["plate"], res=1)
    if s.get("offroad"):
        plate.data.transform(Matrix.Translation((0, 0, -0.02)))
    wrap_onto(plate, body, 0.012, 1)
    out.append(plate)
    if s.get("offroad"):
        # steel bull bar and skid plate
        y0 = -0.13
        z0 = B.zb(0.0) - 0.05
        hz2 = hz + 0.05
        bw = w * 0.95
        out.append(tube("BullBar", [(-bw, y0 + 0.1, z0), (-bw, y0, hz2 - 0.1), (-bw * 0.8, y0 - 0.02, hz2), (bw * 0.8, y0 - 0.02, hz2),
                                    (bw, y0, hz2 - 0.1), (bw, y0 + 0.1, z0)], 0.03, M["trim"]))
        out.append(tube("BullBar2", [(-bw * 0.35, y0 + 0.02, z0 + 0.05), (-bw * 0.35, y0 - 0.02, hz2), ], 0.025, M["trim"]))
        out.append(tube("BullBar3", [(bw * 0.35, y0 + 0.02, z0 + 0.05), (bw * 0.35, y0 - 0.02, hz2)], 0.025, M["trim"]))
        out.append(tube("BullBar4", [(-bw, y0 + 0.04, z0 + 0.2), (bw, y0 + 0.04, z0 + 0.2)], 0.028, M["trim"]))
        out.append(box("Skid", (w * 1.4, 0.7, 0.012), (0, 0.35, B.zb(0.4) - 0.06), M["steel"], 0.004))
        for sx in (-1, 1):
            out.append(tube("Hook", [(sx * w * 0.5, y0 + 0.05, z0 + 0.06), (sx * w * 0.5, y0 - 0.03, z0 + 0.06),
                                     (sx * w * 0.5, y0 - 0.03, z0 + 0.12)], 0.013, M["caliper"]))
    return out


def rear_details(body, B, M, s):
    out = []
    L = B.L
    y = L + 0.3
    zt = B.zs(L - 0.25) - 0.1
    w = B.w(L - 0.2)
    tail = s["tail"]
    for sx in (-1, 1):
        rv = (-1 if sx < 0 else 1)
        if tail == "wrap":
            ol = [(sx * w * 0.99, zt + 0.07), (sx * w * 0.5, zt + 0.08), (sx * w * 0.36, zt + 0.045), (sx * w * 0.38, zt - 0.02),
                  (sx * w * 0.6, zt - 0.05), (sx * w * 0.99, zt - 0.045)]
        elif tail == "bar":
            ol = [(sx * w * 0.97, zt + 0.045), (sx * 0.02, zt + 0.045), (sx * 0.02, zt - 0.03), (sx * w * 0.97, zt - 0.035)]
        else:
            ol = rounded_rect(sx * w * 0.8, zt - 0.12, 0.12, 0.34, 0.02)
        if sx < 0:
            ol = list(reversed(ol))
        parts_ = lamp(body, "Tail", ol, y, 1, M["tail"], M["tail_lens"], 3, 0.02, M["tail_lens"], house_off=0.004)
        parts_[0].name = "Light_tail"
        out += parts_
    pz = B.zb(L - 0.1) + 0.2 if not s.get("offroad") else B.zb(L - 0.1) + 0.12
    out.append(badge_patch(body, M, 0.0, pz + 0.15 if not s.get("offroad") else zt + 0.06, 1, 0.07, 0.006))
    plate = outline_patch("PlateR", rounded_rect(0, pz, 0.5, 0.12, 0.01), y, M["plate"], facing=1, res=1)
    wrap_onto(plate, body, 0.006, -1)
    out.append(plate)
    diff = outline_patch("Diffuser", rounded_rect(0, B.zb(L - 0.1) + 0.06, w * 1.3, 0.1, 0.03), y, M["trim"], facing=1, res=2)
    wrap_onto(diff, body, 0.003, -1)
    out.append(diff)
    for (x, n) in s["exhaust"]:
        for k in range(n):
            xx = x + (k - (n - 1) / 2) * 0.11 * (1 if x > 0 else -1)
            out.append(cylinder("Exhaust", 0.042, 0.18, (xx, L - 0.02, B.zb(L - 0.1) + 0.04), "Y", M["chrome"], 24, cap=False))
            out.append(cylinder("ExhaustIn", 0.034, 0.04, (xx, L - 0.05, B.zb(L - 0.1) + 0.04), "Y", M["trim"], 24))
    sp = s.get("spoiler")
    if sp == "lip":
        ts = s["trunk_start"]
        ye = L - 0.06
        out.append(box("Spoiler", (w * 1.4, 0.06, 0.02), (0, ye - 0.02, B.zs(ye) + 0.012), M["paint"], 0.008))
    elif sp == "ducktail":
        ye = L - 0.05
        sp_ob = box("Spoiler", (w * 1.6, 0.12, 0.035), (0, ye - 0.05, B.zs(ye) + 0.02), M["paint"], 0.012)
        sp_ob.rotation_euler = (math.radians(-10), 0, 0)
        out.append(sp_ob)
    if s.get("offroad"):
        # the spare on the tailgate, a ladder, the rear bar
        r = s["tyre_r"]
        sp_t = tyre_mesh("Spare", r * 0.98, s["tyre_w"] * 0.95, s["sidewall"], 0.03, True, M["rubber"])
        sp_t.rotation_euler = (0, 0, math.pi / 2)
        sp_t.location = (0.12, L + s["tyre_w"] * 0.5 + 0.02, B.zb(L) + 0.55)
        out.append(sp_t)
        hubc = cylinder("SpareHub", r - s["sidewall"] - 0.01, 0.05, (0.12, L + s["tyre_w"] * 0.5 + 0.1, B.zb(L) + 0.55), "Y",
                        M["trim"], 32)
        out.append(hubc)
        out.append(box("RearBar", (w * 2.0, 0.16, 0.14), (0, L + 0.03, B.zb(L) + 0.02), M["steel"], 0.02))
    return out


def side_details(body, B, M, s):
    out = []
    a = s["pillars"]["A_end"]
    for sx in (-1, 1):
        # mirrors on the door, just aft of the A pillar's foot
        ym = B.r0 + 0.2
        zm = B.zs(ym) + 0.1
        xm = B.w(ym) * 0.92
        arm = box("MirrorArm", (0.12, 0.05, 0.03), (sx * (xm + 0.05), ym, zm - 0.04), M["trim"], 0.01)
        shell = box("Mirror", (0.2, 0.09, 0.12), (sx * (xm + 0.15), ym + 0.02, zm), M["paint"], 0.035, 3)
        glassm = box("MirrorGlass", (0.17, 0.01, 0.09), (sx * (xm + 0.15), ym + 0.068, zm), M["chrome"], 0.005)
        ind = box("MirrorIndicator", (0.12, 0.012, 0.018), (sx * (xm + 0.17), ym - 0.026, zm - 0.03), M["amber"], 0.004)
        out += [arm, shell, glassm, ind]
        # handles
        doors = s["doors"]
        for d0, d1 in zip(doors, doors[1:]):
            yh = d1 - 0.22
            zh = B.zs(yh) - 0.1
            hd = box("Handle", (0.03, 0.15, 0.028), (sx * (B.w(yh) + 0.02), yh, zh), M["chrome"] if not s.get("offroad") else M["trim"], 0.01)
            wrap_side(hd, body, 0.006)
            out.append(hd)
        if s.get("offroad"):
            # black flares over the arches, steps, the roof rack, a snorkel
            for ay in B.axles:
                out.append(flare(B, s, ay, sx, M["plastic"]))
            y0, y1 = s["doors"][0] + 0.05, s["doors"][-1] - 0.05
            zz = B.zb((y0 + y1) / 2) - 0.08
            out.append(box("Step", (0.2, y1 - y0, 0.04), (sx * (B.w(y0) - 0.02), (y0 + y1) / 2, zz), M["steel"], 0.01))
            if sx > 0:
                ys = B.r0 + 0.15
                top = B.zr(2.0) + 0.02
                xs = B.w(ys) + 0.08
                out.append(tube("Snorkel", [(xs, ys + 0.08, B.zs(ys) - 0.25), (xs, ys + 0.08, B.zs(ys) + 0.1),
                                            (xs - 0.03, ys + 0.04, top - 0.2), (xs - 0.05, ys + 0.02, top + 0.05)], 0.045, M["plastic"]))
                out.append(box("SnorkelHead", (0.12, 0.16, 0.1), (xs - 0.05, ys - 0.02, top + 0.08), M["plastic"], 0.02))
    out += wipers(B, M, s)
    if not s.get("offroad"):
        # the shark-fin aerial at the back of the roof
        yf = s["pillars"]["back"] - 0.12
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=1.0)
        bmesh.ops.scale(bm, vec=(0.032, 0.11, 0.06), verts=bm.verts)
        for v in bm.verts:
            if v.co.y > 0:
                v.co.z *= 1.0 - v.co.y / 0.11 * 0.6        # swept back
        fin = from_bmesh("Aerial", bm, M["paint"])
        fin.data.transform(Matrix.Translation((0, yf, B.zr(yf) + s["crown"] * 0.6 - 0.01)))
        smooth(fin)
        out.append(fin)
    else:
        w0 = B.w(0.5)
        out.append(tube("Whip", [(w0 * 0.86, 0.55, B.zs(0.55) + 0.01), (w0 * 0.86, 0.6, B.zs(0.55) + 1.0)], 0.003, M["trim"]))
    if s.get("offroad"):
        r0, r1 = B.axles[0] + 0.55, B.L - 0.35
        top = B.zr(2.6)
        wc = s["wc"] * 0.92
        rails = []
        for sx in (-1, 1):
            rails.append(tube("Rail", [(sx * wc, r0, top + 0.02), (sx * wc, r0 + 0.08, top + 0.1), (sx * wc, r1 - 0.08, top + 0.1),
                                       (sx * wc, r1, top + 0.02)], 0.02, M["trim"]))
        for k in range(6):
            yy = r0 + 0.1 + k * (r1 - r0 - 0.2) / 5
            rails.append(tube("Cross", [(-wc, yy, top + 0.1), (wc, yy, top + 0.1)], 0.016, M["trim"]))
        out.append(join(rails, "RoofRack"))
        # an LED bar across the rack's front: reflector cups behind a clear lens
        lb_y = r0 - 0.02
        lb_z = top + 0.16
        out.append(box("LightBar", (wc * 1.7, 0.09, 0.09), (0, lb_y + 0.03, lb_z), M["trim"], 0.015))
        for k in range(14):
            x = -wc * 0.78 + k * wc * 1.56 / 13
            out.append(cylinder("BarCup", 0.03, 0.02, (x, lb_y - 0.02, lb_z), "Y", M["head_inner"], 20, r2=0.018))
            out.append(cylinder("BarLed", 0.008, 0.004, (x, lb_y - 0.031, lb_z), "Y", M["drl"], 12))
        out.append(box("BarLens", (wc * 1.66, 0.006, 0.075), (0, lb_y - 0.036, lb_z), M["head_lens"], 0.003))
        for sx in (-1, 1):
            out.append(tube("BarMount", [(sx * wc * 0.8, lb_y + 0.03, lb_z - 0.04), (sx * wc, r0 + 0.02, top + 0.1)], 0.012, M["trim"]))
    return out


def wipers(B, M, s):
    """two wiper arms parked along the foot of the windscreen, each with its blade"""
    out = []
    y0 = B.r0 + (0.07 if not s.get("offroad") else 0.03)
    wc = s["wc"]
    for px, length in ((-wc * 0.62, wc * 0.95), (wc * 0.12, wc * 0.82)):
        pts, blade = [], []
        for k in range(9):
            t = k / 8
            x = px + length * t
            y = y0 + 0.08 * t
            z = B.zr(y) + 0.014
            pts.append((x, y, z))
            yb = y + 0.02
            blade.append((x + 0.03, yb, B.zr(yb) + 0.02))
        out.append(tube("WiperArm", pts, 0.006, M["wiper"]))
        out.append(tube("WiperBlade", blade[1:], 0.007, M["wiper"]))
        out.append(cylinder("WiperPivot", 0.018, 0.03, pts[0], "Z", M["wiper"], 16))
    return out


def badge_patch(body, M, cx, cz, facing, size, off):
    """the marque's shield (car_textures.badge) on the nose or the tail"""
    S = 512.0
    shield = [(S * 0.1, S * 0.08), (S * 0.9, S * 0.08), (S * 0.9, S * 0.5), (S * 0.5, S * 0.95), (S * 0.1, S * 0.5)]
    # finer outline: the shield's sides as many points so the patch follows the curve
    pts = []
    for (a0, b0), (a1, b1) in zip(shield, shield[1:] + shield[:1]):
        for k in range(6):
            t = k / 6
            pts.append((a0 + (a1 - a0) * t, b0 + (b1 - b0) * t))
    ol = [(cx + (px / S - 0.5) * size, cz - (py / S - 0.5) * size) for px, py in pts]
    if facing < 0:
        ol = list(reversed(ol))
    y = -0.3 if facing < 0 else 10.0
    ob = outline_patch("Badge", ol, y, M["badge"], facing=facing, res=2)
    # the map's shield fills 0.1..0.9 across and 0.05..0.92 up
    for d in ob.data.uv_layers.active.data:
        d.uv = (0.1 + 0.8 * d.uv[0], 0.05 + 0.87 * d.uv[1])
    wrap_onto(ob, body, off, 1 if facing < 0 else -1)
    return ob


def flare(B, s, ay, sx, material):
    r = s["tyre_r"] + s["arch_pad"] + 0.02
    bm = bmesh.new()
    segs = 28
    rows = []
    x = B.w(ay)
    for k in range(segs + 1):
        a = math.pi * (0.02 + 0.96 * k / segs)
        yy, zz = ay + math.cos(a), s["tyre_r"] + math.sin(a)
        ring = []
        for (dx, dr) in ((-0.02, -0.005), (0.06, 0.0), (0.075, 0.05), (0.03, 0.1), (-0.02, 0.11)):
            rr = r + dr
            ring.append(bm.verts.new((sx * (x + dx), ay + rr * math.cos(a), s["tyre_r"] + rr * math.sin(a))))
        rows.append(ring)
    for a_, b_ in zip(rows, rows[1:]):
        for j in range(4):
            q = (a_[j], b_[j], b_[j + 1], a_[j + 1])
            bm.faces.new(q if sx > 0 else tuple(reversed(q)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = from_bmesh("Flare", bm, material)
    smooth(ob)
    return ob

# ---------------------------------------------------------------- assemble

def build(key):
    s = SPECS[key]
    reset()
    M = materials(s, key)
    B = Body(s)
    body = B.build()
    wells = cut_arches(body, B, M, s)
    cut_seams(body, B, s)
    glass = split_glass(body, B, M, s)
    smooth(body, math.radians(38))
    box_uv(body, 4.0)

    inside = interior(body, B, M, s)
    ws = wheels(body, B, M, s)
    parts = front_details(body, B, M, s) + rear_details(body, B, M, s) + side_details(body, B, M, s)
    # one node per car; the lights keep their own names (Light_head / Light_tail materials) for the game
    root = link(bpy.data.objects.new("Car_" + key, None))
    heads = [o for o in parts if o.data and any(m and m.name == "Light_head" for m in o.data.materials)]
    tails = [o for o in parts if o.name.startswith("Light_tail")]
    rest = [o for o in parts if o not in heads and o not in tails]
    hd = join(heads, "Light_head") if heads else None
    tl = join(tails, "Light_tail") if tails else None
    for o in rest:
        if o.data and not o.data.uv_layers:
            box_uv(o, 4.0)
    trim = join(rest, "Details")
    box_uv(wells, 4.0)
    if not inside.data.uv_layers:
        box_uv(inside, 6.0)
    for o in [body, wells, inside, trim, hd, tl] + glass:
        if o:
            o.parent = root
    for e in ws.values():
        e.parent = root
    for o in bpy.data.objects:
        if o.name.startswith("Caliper_"):
            o.parent = root
    # centre the car on its wheelbase, on the ground (the game's models are centred)
    cy = B.L / 2
    root.location = (0, -cy, 0)
    bpy.context.view_layer.update()
    return root, B


def export_glb(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True,
                              export_lights=False, export_cameras=False)

# ---------------------------------------------------------------- render (for the owner to judge)

HDRI = {"street": ("san_giuseppe_bridge_2k.hdr", 200, "asphalt"), "muscle": ("venice_sunset_1k.hdr", 60, "asphalt"),
        "offroad": ("quarry_01_1k.hdr", 250, "dirt")}


def ground_mat(kind):
    """the ground under the car, for the renders only: asphalt (grains, wear, a little oil) or packed dirt"""
    m = bpy.data.materials.new("Ground_" + kind)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes.get("Principled BSDF")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    fine = nt.nodes.new("ShaderNodeTexNoise")
    fine.inputs["Scale"].default_value = 900 if kind == "asphalt" else 300
    fine.inputs["Detail"].default_value = 6
    big = nt.nodes.new("ShaderNodeTexNoise")
    big.inputs["Scale"].default_value = 0.35
    big.inputs["Detail"].default_value = 3
    for n in (fine, big):
        nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    if kind == "asphalt":
        ramp.color_ramp.elements[0].color = (0.035, 0.035, 0.037, 1)
        ramp.color_ramp.elements[1].color = (0.14, 0.14, 0.145, 1)
    else:
        ramp.color_ramp.elements[0].color = (0.16, 0.12, 0.085, 1)
        ramp.color_ramp.elements[1].color = (0.36, 0.29, 0.21, 1)
    nt.links.new(fine.outputs["Fac"], ramp.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    nt.links.new(big.outputs["Fac"], mix.inputs[0])
    nt.links.new(ramp.outputs["Color"], mix.inputs[6])
    mix.inputs[7].default_value = (0.75, 0.75, 0.75, 1)
    nt.links.new(mix.outputs[2], p.inputs["Base Color"])
    rr = nt.nodes.new("ShaderNodeMapRange")
    rr.inputs[3].default_value = 0.55 if kind == "asphalt" else 0.8
    rr.inputs[4].default_value = 0.85 if kind == "asphalt" else 0.98
    nt.links.new(big.outputs["Fac"], rr.inputs[0])
    nt.links.new(rr.outputs[0], p.inputs["Roughness"])
    bmp = nt.nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = 0.35 if kind == "asphalt" else 0.6
    bmp.inputs["Distance"].default_value = 0.004
    nt.links.new(fine.outputs["Fac"], bmp.inputs["Height"])
    nt.links.new(bmp.outputs["Normal"], p.inputs["Normal"])
    return m


def stage(B, key):
    sc = bpy.context.scene
    world = bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    fn, rot, ground = HDRI[key]
    env = nt.nodes.new("ShaderNodeTexEnvironment")
    env.image = bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hdri", fn))
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value = (0, 0, math.radians(rot))
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], env.inputs["Vector"])
    nt.links.new(env.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.0
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=120)
    g = from_bmesh("Ground", bm, ground_mat(ground))
    return sc


def camera(name, loc, target, lens=55):
    cam = link(bpy.data.objects.new(name, bpy.data.cameras.new(name)))
    cam.data.lens = lens
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return cam


def render(prefix, B, samples, key):
    sc = stage(B, key)
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    try:
        sc.cycles.use_denoising = True
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = RES
    sc.render.film_transparent = False
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Medium High Contrast"
        sc.view_settings.exposure = EXPOSURE
    except Exception:
        pass
    top = max(v for _, v in B.s["roof"])
    h = 0.6 * top / 1.44
    k = max(1.0, top / 1.5) * 1.4          # a 70 mm lens stands further back; a tall truck further still
    only = ONLY
    shots = [("front34", (-5.0 * k, -5.9 * k, 1.0 * k), (0, -0.25, h)), ("rear34", (4.8 * k, 5.8 * k, 1.2 * k), (0, 0.25, h)),
             ("side", (-8.3 * k, 0.3, 0.75 * k), (0, 0, h))]
    for nm, loc, tgt in shots:
        if only and nm not in only:
            continue
        cam = camera(nm, loc, tgt, 70)
        cam.data.dof.use_dof = True
        cam.data.dof.focus_distance = (Vector(loc) - Vector(tgt)).length
        cam.data.dof.aperture_fstop = 4.0
        sc.camera = cam
        sc.render.filepath = "%s_%s.png" % (prefix, nm)
        bpy.ops.render.render(write_still=True)


RES = (1600, 900)
ONLY = []
EXPOSURE = 0.0

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if "--res" in argv:
        RES = tuple(int(v) for v in argv[argv.index("--res") + 1].split("x"))
    if "--only" in argv:
        ONLY = argv[argv.index("--only") + 1].split(",")
    key = argv[0]
    root, B = build(key)
    if "--glb" in argv:
        export_glb(argv[argv.index("--glb") + 1])
    if "--blend" in argv:
        bpy.ops.wm.save_as_mainfile(filepath=argv[argv.index("--blend") + 1])
    if "--render" in argv:
        samples = int(argv[argv.index("--samples") + 1]) if "--samples" in argv else 96
        if "--exposure" in argv:
            EXPOSURE = float(argv[argv.index("--exposure") + 1])
        render(argv[argv.index("--render") + 1], B, samples, key)
    print("built", key, SPECS[key]["title"])
