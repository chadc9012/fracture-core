extends RefCounted
## VERTEX-PAINTED GROUND (owner's Dec 29 steps): subdivided slabs for sidewalks / courtyards whose vertex colours are painted
## by rule, drawn with shaders/layered_ground.gdshader: RED = dirt (built up along the walls and kerbs, broken by noise),
## GREEN = puddles (the low spots, only on a wet slab). Vertex spacing ~1 m so the blend has something to interpolate.
const Layered := preload("res://shaders/layered_ground.gdshader")
const PBR := "res://textures/pbr/%s_%s.jpg"

## the colour painted at slab-local (x, z) of a slab of `size`: edge distance and noise decide dirt, noise decides puddles
static func paint_at(x: float, z: float, size: Vector2, noise: FastNoiseLite, wet: bool, edge_m := 1.4) -> Color:
	var dx := minf(x + size.x * 0.5, size.x * 0.5 - x)
	var dz := minf(z + size.y * 0.5, size.y * 0.5 - z)
	var edge := 1.0 - clampf(minf(dx, dz) / edge_m, 0.0, 1.0)
	var n := noise.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
	var dirt := clampf(edge * 0.9 + (n - 0.5) * 0.5, 0.0, 1.0)
	var pud := 0.0
	if wet:
		pud = smoothstep(0.56, 0.66, noise.get_noise_2d(x * 0.9 + 40.0, z * 0.9) * 0.5 + 0.5)
	return Color(dirt, pud, 0.0, 1.0)

## a flat, upward-facing grid of cells `cell` m wide, painted; centred on the origin at height y
static func slab(size: Vector2, y := 0.0, cell := 1.0, seed := 1, wet := false) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.18
	noise.fractal_octaves = 3
	var nx := maxi(1, int(ceil(size.x / cell)))
	var nz := maxi(1, int(ceil(size.y / cell)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in nz:
		for xi in nx:
			var x0 := -size.x * 0.5 + size.x * float(xi) / nx
			var x1 := -size.x * 0.5 + size.x * float(xi + 1) / nx
			var z0 := -size.y * 0.5 + size.y * float(zi) / nz
			var z1 := -size.y * 0.5 + size.y * float(zi + 1) / nz
			for q in [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z1), Vector2(x1, z0)]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(q.x, q.y))
				st.set_color(paint_at(q.x, q.y, size, noise, wet))
				st.add_vertex(Vector3(q.x, y, q.y))
	st.generate_tangents()
	return st.commit()

static var _mats := {}
## the layered material over two Poly Haven sets (base surface + the dirt on it); packed ARM = the guide's ORM, its red doubles as height
static func material(base: String, dirt: String, uv_base := 0.25, uv_dirt := 0.35) -> ShaderMaterial:
	var key := base + "|" + dirt
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = Layered
	for pair in [["base", base], ["dirt", dirt]]:
		var set_key: String = pair[1]
		var pre: String = pair[0]
		if ResourceLoader.exists(PBR % [set_key, "diff"]):
			m.set_shader_parameter(pre + "_albedo", load(PBR % [set_key, "diff"]))
			m.set_shader_parameter(pre + "_tint", Color(1, 1, 1, 1))
		if ResourceLoader.exists(PBR % [set_key, "arm"]):
			var arm: Texture2D = load(PBR % [set_key, "arm"])
			m.set_shader_parameter(pre + "_orm", arm)
			m.set_shader_parameter(pre + "_height", arm)
		if ResourceLoader.exists(PBR % [set_key, "nor"]):
			m.set_shader_parameter(pre + "_normal", load(PBR % [set_key, "nor"]))
	m.set_shader_parameter("base_uv_scale", uv_base)
	m.set_shader_parameter("dirt_uv_scale", uv_dirt)
	_mats[key] = m
	return m

## a painted slab as a node: `size` (x, z), top at y, wet puddles on or off
static func build(parent: Node3D, pos: Vector3, size: Vector2, base: String, dirt: String, seed := 1, wet := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = slab(size, 0.0, 1.0, seed, wet)
	mi.material_override = material(base, dirt)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
