extends RefCounted
## Azure Isles dressed as an island resort round a yacht marina, from the owner's world references
## (docs/reference/world-dec6): 15 tropical cove (white sand, leaning palms, dark boulders in clear turquoise shallows,
## jungle hills behind), 11 marina (wooden piers on pilings, moored boats, a promenade with café umbrellas and palms),
## 16/17 the shore water (turquoise to deep blue by depth, foam, sun glitter). The sea and the beach are the owner's own
## shaders (coast_water.gd: ocean_shoreline_water / beach_shoreline_terrain). Realistic, CoD-grade. Looks only: the
## arena's roofs, ledges and cover stay the solids.

const Materials := preload("res://scripts/city/materials.gd")
const CoastWater := preload("res://scripts/world/coast_water.gd")
const Flora := preload("res://scripts/region_flora.gd")

const WATER_Y := 19.82
const SEABED_Y := 12.0
const BASIN_Y := 15.0

## the promenade and quays: pale stone pavers in a running bond, a darker border course, planting beds of grass round the
## resort; holes where the water and the beach are (those are drawn under it)
const PAVING := """
shader_type spatial;
uniform sampler2D pave_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 holes[10];
uniform int hole_count = 0;
uniform vec4 lawns[4];
uniform int lawn_count = 0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float box(vec2 p, vec4 r) { vec2 c = (r.xy + r.zw) * 0.5; vec2 hs = abs(r.zw - r.xy) * 0.5; vec2 d = abs(p - c) - hs; return max(d.x, d.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	for (int i = 0; i < hole_count; i++) { if (box(p, holes[i]) < 0.0) { discard; } }
	vec3 col = texture(pave_d, p / 3.0).rgb * vec3(1.0, 0.97, 0.92);
	vec3 nm = texture(pave_n, p / 3.0).rgb;
	float n = vn(p * 0.2);
	col *= 0.92 + 0.14 * n;
	float rough = 0.7;
	for (int i = 0; i < lawn_count; i++) {
		float d = box(p, lawns[i]);
		if (d < 0.0) {
			vec3 g = texture(grass_d, p / 2.5).rgb * vec3(0.8, 1.0, 0.7);
			col = mix(vec3(0.55, 0.53, 0.5), g, smoothstep(-0.05, -0.3, d));
			rough = 0.9;
		}
	}
	ALBEDO = col;
	NORMAL_MAP = nm;
	ROUGHNESS = rough;
}
"""

## white rendered walls (the resort): smooth stucco, a shadow line at each floor, tall windows of blue-green glass
const STUCCO := """
shader_type spatial;
uniform sampler2D st_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float windows = 1.0;
uniform float ground = 20.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	float u = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	float y = wp.y - ground;
	float lum = dot(texture(st_d, vec2(u, wp.y) / 3.0).rgb, vec3(0.33));
	vec3 col = vec3(0.93, 0.91, 0.87) * (0.82 + 0.3 * lum);
	float rough = 0.85;
	float metal = 0.0;
	vec3 em = vec3(0.0);
	if (windows > 0.5 && abs(n.y) < 0.5) {
		float fx = fract(u / 3.2);
		float win = step(0.15, fx) * step(fx, 0.85) * step(0.9, y) * step(y, 4.6);
		float frame = step(0.12, fx) * step(fx, 0.88) * step(0.82, y) * step(y, 4.68) * (1.0 - win);
		vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
		float fres = 0.2 + 0.8 * pow(1.0 - abs(dot(V, n)), 3.0);
		col = mix(col, vec3(0.05, 0.12, 0.13), win);
		col = mix(col, vec3(0.75, 0.74, 0.72), frame);
		em += vec3(0.5, 0.7, 0.8) * fres * 0.3 * win;
		rough = mix(rough, 0.05, win);
		metal = win * 0.5;
	}
	col *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.35, y));   // a little splash grime at the foot
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = em;
}
"""

## a balustrade along the quays and the terrace: a stone plinth, turned balusters with light between them, a top rail
const BALUSTRADE := """
shader_type spatial;
uniform float rail_top = 21.1;
uniform float base = 20.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	float u = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	float h = (wp.y - base) / max(rail_top - base, 0.1);
	bool plinth = h < 0.16;
	bool rail = h > 0.84;
	float fx = fract(u / 0.32);
	float bw = 0.18 + 0.12 * sin(h * 3.14159 * 2.0 + 1.2);
	bool baluster = abs(fx - 0.5) < bw;
	if (abs(n.y) < 0.5 && !(plinth || rail || baluster)) { discard; }
	ALBEDO = vec3(0.92, 0.9, 0.85);
	ROUGHNESS = 0.6;
}
"""

## nothing: the invisible edge of the playable area out on the piers and in the sea (CoD's water boundary)
const NOTHING := """
shader_type spatial;
render_mode unshaded;
void fragment() { discard; }
"""

static var _cache: Dictionary = {}

static func _shader_mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

static func _cached(key: String, code: String) -> ShaderMaterial:
	if not _cache.has(key):
		_cache[key] = _shader_mat(code)
	return _cache[key]

static func _flat(c: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func _pbr(set: String, tint: Color, tile := 2.0, rough := 1.0, metal := 0.0) -> Material:
	return Materials.pbr(set, tint, tile, rough, metal) if Materials.has(set) else _flat(tint, rough, metal)

static func _tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	if ResourceLoader.exists(dir + "_diff.jpg"):
		m.set_shader_parameter(slot + "_d", load(dir + "_diff.jpg"))
	if ResourceLoader.exists(dir + "_nor.jpg"):
		m.set_shader_parameter(slot + "_n", load(dir + "_nor.jpg"))

static func _stucco(windows: bool) -> ShaderMaterial:
	var key := "stucco%s" % windows
	if not _cache.has(key):
		var m := _shader_mat(STUCCO)
		_tex(m, "st", "white_stucco")
		m.set_shader_parameter("windows", 1.0 if windows else 0.0)
		_cache[key] = m
	return _cache[key]

# ------------------------------------------------------------------------------------------- arena_view's questions

static func block_material(_roof_id: String) -> Material:
	return null   # the ground, the quays and the piers are drawn by this dressing

static func ledge_material(b: AABB, _concrete: Material) -> Material:
	var cx := b.position.x + b.size.x * 0.5
	var cz := b.position.z + b.size.z * 0.5
	var top := b.position.y + b.size.y
	if b.size.y < 1.8:
		# a parapet: invisible out on the piers and at the sea's edge, a balustrade along the quays and the terrace
		if (absf(cx) < 16.0 and absf(cz) < 10.5) or absf(cx) > 47.5:
			return _cached("nothing", NOTHING)
		var key := "bal%.1f" % top
		if not _cache.has(key):
			var m := _shader_mat(BALUSTRADE)
			m.set_shader_parameter("rail_top", top)
			m.set_shader_parameter("base", b.position.y)
			_cache[key] = m
		return _cache[key]
	# the lobby has windows; the terrace block is plain render
	return _stucco(top > 25.0)

static func ramp_material() -> Material:
	return _pbr("marble_01", Color(0.92, 0.9, 0.86), 2.0)

static func cover_overrides(_mats: Dictionary) -> void:
	pass

const DRAWN := ["palm", "lounger", "bar", "planter", "wall", "crate", "console", "rock"]

static func has_model(kind: String) -> bool:
	return DRAWN.has(kind)

static func draw_cover(holder: Node3D, kind: String, size: Vector3, centre: Vector3) -> bool:
	var foot := centre - Vector3(0, size.y * 0.5, 0)
	var seed := absf(sin(centre.x * 12.9898 + centre.z * 78.233)) * 43758.5453
	seed -= floorf(seed)
	match kind:
		"palm":
			var p := _fit(holder, "res://models/city/palm.glb", Vector3(60.0, size.y * 1.35, 60.0), foot, seed * TAU)
			if p == null:
				return false
			p.rotation = Vector3((seed - 0.5) * 0.25, seed * TAU, (0.5 - seed) * 0.2)   # leaning, as in the cove
			return true
		"lounger":
			# a sun lounger (or the lobby's sofa): white frame, a cushion, a towel; an umbrella over the beach ones
			var frame := _flat(Color(0.9, 0.9, 0.88), 0.4, 0.2)
			var cushion := _pbr("fabric_pattern_07", Color(0.95, 0.92, 0.85), 1.0)
			var along_x := size.x >= size.z
			_part(holder, _box(size * Vector3(1.0, 0.5, 1.0)), frame, foot + Vector3(0, size.y * 0.25, 0))
			_part(holder, _box(Vector3(size.x * 0.92, size.y * 0.35, size.z * 0.92)), cushion, foot + Vector3(0, size.y * 0.65, 0))
			var back := _part(holder, _box(Vector3(size.x * 0.92, 0.5, 0.1) if along_x else Vector3(0.1, 0.5, size.z * 0.92)), cushion, foot + (Vector3(0, size.y + 0.2, -size.z * 0.4) if along_x else Vector3(0, size.y + 0.2, size.z * 0.4)))
			back.rotation = Vector3(-0.5, 0, 0) if along_x else Vector3(0, 0, 0)
			if size.y < 0.7:
				_umbrella(holder, foot + Vector3(0.9 if along_x else 0.0, 0, 0 if along_x else 0.9), seed)
			return true
		"bar":
			# a beach bar: a timber counter with a bottle shelf, under a thatched canopy on four posts
			var wood := _pbr("brown_planks_03", Color(0.85, 0.75, 0.62), 1.5)
			_part(holder, _box(size), wood, foot + Vector3(0, size.y * 0.5, 0))
			_part(holder, _box(Vector3(size.x + 0.3, 0.08, size.z + 0.3)), _pbr("wood_floor_deck", Color(0.9, 0.82, 0.7), 1.0), foot + Vector3(0, size.y + 0.04, 0))
			for k in 5:
				_part(holder, _box(Vector3(0.09, 0.3, 0.09)), _flat(Color(0.15 + 0.15 * k, 0.5, 0.35 - 0.05 * k), 0.15, 0.0, 0.2), foot + Vector3((k - 2) * 0.35, size.y + 0.23, 0))
			var thatch := _pbr("forest_ground_04", Color(1.15, 0.95, 0.6), 1.0)
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_part(holder, _box(Vector3(0.14, 2.9, 0.14)), wood, foot + Vector3(c.x * (size.x * 0.5 + 0.4), 1.45, c.y * (size.z * 0.5 + 0.4)))
			var roof := CylinderMesh.new()
			roof.top_radius = 0.05
			roof.bottom_radius = maxf(size.x, size.z) * 0.85
			roof.height = 1.3
			roof.radial_segments = 4
			var r := _part(holder, roof, thatch, foot + Vector3(0, 3.5, 0))
			r.rotation.y = PI * 0.25
			r.scale = Vector3(1.0, 1.0, size.z / maxf(size.x, 0.01) + 0.4)
			return true
		"planter":
			# a stone planter with a clipped shrub
			_part(holder, _box(size), _pbr("marble_01", Color(0.85, 0.83, 0.78), 1.5), foot + Vector3(0, size.y * 0.5, 0))
			var shrub := SphereMesh.new()
			shrub.radius = minf(size.x, size.z) * 0.55
			shrub.height = shrub.radius * 1.4
			var sh := _part(holder, shrub, _pbr("leafy_grass", Color(0.6, 0.85, 0.45), 0.6), foot + Vector3(0, size.y + shrub.height * 0.35, 0))
			sh.scale = Vector3(size.x / minf(size.x, size.z), 1.0, size.z / minf(size.x, size.z)) * 0.95
			return true
		"wall":
			# a clipped hedge on a low stone curb
			_part(holder, _box(Vector3(size.x, 0.3, size.z)), _pbr("marble_01", Color(0.85, 0.83, 0.78), 1.5), foot + Vector3(0, 0.15, 0))
			_part(holder, _box(Vector3(size.x * 0.98, size.y - 0.3, size.z * 0.9)), _pbr("leafy_grass", Color(0.5, 0.78, 0.38), 0.5), foot + Vector3(0, 0.3 + (size.y - 0.3) * 0.5, 0))
			return true
		"crate":
			# dock gear: a timber crate with a coil of rope on it
			_part(holder, _box(size), _pbr("wood_planks_dirt", Color(0.9, 0.82, 0.7), 1.0), foot + Vector3(0, size.y * 0.5, 0))
			var coil := TorusMesh.new()
			coil.inner_radius = 0.18
			coil.outer_radius = 0.34
			_part(holder, coil, _flat(Color(0.78, 0.7, 0.52), 0.9), foot + Vector3(0, size.y + 0.08, 0))
			return true
		"console":
			# the reception desk: a marble top on a timber front, a lamp, a screen
			_part(holder, _box(Vector3(size.x, size.y - 0.08, size.z)), _pbr("brown_planks_03", Color(0.7, 0.55, 0.4), 1.0), foot + Vector3(0, (size.y - 0.08) * 0.5, 0))
			_part(holder, _box(Vector3(size.x + 0.1, 0.08, size.z + 0.1)), _pbr("marble_01", Color(0.95, 0.93, 0.9), 1.0), foot + Vector3(0, size.y - 0.04, 0))
			_part(holder, _box(Vector3(0.5, 0.32, 0.04)), _flat(Color(0.2, 0.35, 0.45), 0.2, 0.0, 0.6), foot + Vector3(-size.x * 0.25, size.y + 0.2, 0))
			return true
		"rock":
			# a dark granite boulder, smoothed by the sea (reference 15)
			var rp := _fit(holder, "res://models/foliage/boulder.glb", size * Vector3(1.2, 1.15, 1.2), foot - Vector3(0, 0.15, 0), seed * TAU)
			if rp == null:
				return false
			var dark := _pbr("dark_rock", Color(0.5, 0.5, 0.52), 1.5, 0.6)
			for mi: MeshInstance3D in rp.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = dark
			return true
	return false

static func _umbrella(holder: Node3D, at: Vector3, seed: float) -> void:
	_part(holder, _box(Vector3(0.05, 2.4, 0.05)), _flat(Color(0.9, 0.9, 0.88), 0.4), at + Vector3(0, 1.2, 0))
	var can := CylinderMesh.new()
	can.top_radius = 0.05
	can.bottom_radius = 1.3
	can.height = 0.45
	can.radial_segments = 12
	var cols := [Color(0.95, 0.93, 0.86), Color(0.1, 0.45, 0.6), Color(0.92, 0.55, 0.3)]
	_part(holder, can, _flat(cols[int(seed * 3.0) % 3], 0.8), at + Vector3(0, 2.45, 0))

static func _box(s: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = s
	return bm

static func _part(holder: Node3D, mesh: Mesh, m: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	holder.add_child(mi)
	mi.global_position = at
	return mi

static func _fit(holder: Node3D, path: String, size: Vector3, at: Vector3, yaw: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var model := ps.instantiate() as Node3D
	var pivot := Node3D.new()
	holder.add_child(pivot)
	pivot.add_child(model)
	var bb := _aabb(model)
	var s := minf(size.y / maxf(bb.size.y, 0.01), minf(size.x / maxf(bb.size.x, 0.01), size.z / maxf(bb.size.z, 0.01)) * 1.15)
	model.scale = Vector3.ONE * s
	model.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s)
	pivot.global_position = at
	pivot.rotation.y = yaw
	return pivot

static func _aabb(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var up := mi.get_parent()
		while up != n and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var a: AABB = xf * mi.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return bb

# ------------------------------------------------------------------------------------------- the dressing

static func build(view: Node) -> void:
	var arena: RefCounted = view.arena
	var world: Node3D = view.world
	var y0 := 20.0
	_sea(world)
	_beaches(world, y0)
	_paving(world, y0)
	_quay_faces(arena, world, y0)
	_piers(arena, world, y0)
	_resort(view, world, y0)
	_boats(world)
	_promenade(world, y0)
	_islands(world)

## the owner's sea over a seabed: deep out past the edges, the marina basin 5 m down, so his shader's depth fade turns the
## shallows turquoise and the basin and the open sea deep blue
static func _sea(world: Node3D) -> void:
	var bed := _pbr("coast_sand_02", Color(0.82, 0.78, 0.68), 6.0)
	_part(world, _box(Vector3(2400, 0.2, 2400)), bed, Vector3(0, SEABED_Y, 0))
	_part(world, _box(Vector3(40, 0.2, 20)), bed, Vector3(0, BASIN_Y, 0))
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	pm.subdivide_width = 120
	pm.subdivide_depth = 120
	water.mesh = pm
	water.material_override = CoastWater.material()
	water.position = Vector3(0, WATER_Y, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(water)

## the beaches on the owner's beach shader: flat dry sand on the land, a step down into the shallows (walkable, calf
## deep), then the seabed falling away to the deep; the heights key his wet/dry bands to the sea's level
static func _beaches(world: Node3D, y0: float) -> void:
	# warm sand, a touch darker than paper white so it holds detail in the midday sun
	var sand := CoastWater.sand_material(WATER_Y, Color(0.78, 0.71, 0.58))
	sand.set_shader_parameter("uv_scale", 0.5)
	sand.set_shader_parameter("wet_band_height", 0.32)
	sand.set_shader_parameter("dry_sand_height", 40.0)
	for s: float in [1.0, -1.0]:
		# the beach from the promenade's edge (x -26) to the sea, and the shallows out to the edge, and the shelf beyond
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var xs := [-26.0, -47.6, -48.4, -55.0, -60.0, -80.0, -130.0]
		var ys := [y0, y0, y0 - 0.5, y0 - 0.5, y0 - 1.6, y0 - 5.0, SEABED_Y]
		var z0 := -10.0
		var z1 := 46.0
		var zs := 24
		for i in xs.size() - 1:
			for k in zs:
				var za := lerpf(z0, z1, float(k) / zs)
				var zb := lerpf(z0, z1, float(k + 1) / zs)
				var a := Vector3(xs[i], ys[i], za)
				var b := Vector3(xs[i + 1], ys[i + 1], za)
				var c := Vector3(xs[i], ys[i], zb)
				var d := Vector3(xs[i + 1], ys[i + 1], zb)
				for v in [a, c, b, b, c, d]:
					st.add_vertex(Vector3(v.x * s, v.y, v.z * s))
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = sand
		world.add_child(mi)

## the paving over the rest of the land, with the beaches, the shallows and the water cut out; lawns round the resort
static func _paving(world: Node3D, y0: float) -> void:
	var m := _shader_mat(PAVING)
	_tex(m, "pave", "interlocking_concrete_pavers")
	if ResourceLoader.exists("res://textures/pbr/leafy_grass_diff.jpg"):
		m.set_shader_parameter("grass_d", load("res://textures/pbr/leafy_grass_diff.jpg"))
	var holes: Array = [Vector4(-200, -10, -26, 46), Vector4(26, -46, 200, 10), Vector4(-20, -10, 20, 10), Vector4(56, -1000, 2000, 1000), Vector4(-2000, -1000, -56, 1000)]
	while holes.size() < 10:
		holes.append(Vector4(0, 0, 0, 0))
	m.set_shader_parameter("holes", PackedVector4Array(holes))
	m.set_shader_parameter("hole_count", 5)
	m.set_shader_parameter("lawns", PackedVector4Array([Vector4(44, 14, 56, 30), Vector4(-56, -30, -44, -14), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	m.set_shader_parameter("lawn_count", 2)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(112, 92)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(0, y0 + 0.02, 0)
	world.add_child(mi)

## quay walls: wherever walkable land meets deep water (the basin, the open sea past the quays) a dressed stone face runs
## from the paving down into the water, with a granite coping
static func _quay_faces(arena: RefCounted, world: Node3D, y0: float) -> void:
	var stone := _pbr("rock_wall_08", Color(0.8, 0.78, 0.72), 2.0)
	var coping := _pbr("marble_01", Color(0.85, 0.83, 0.8), 1.5)
	for r in arena.def.roofs:
		var id := String(r.id)
		if not (id.begins_with("shore") or id.begins_with("quay")):
			continue
		var x0 := float(r.x0)
		var x1 := float(r.x1)
		var z0 := float(r.z0)
		var z1 := float(r.z1)
		var edges := [[Vector2(x0, z0), Vector2(x1, z0), Vector2(0, -1)], [Vector2(x0, z1), Vector2(x1, z1), Vector2(0, 1)], [Vector2(x0, z0), Vector2(x0, z1), Vector2(-1, 0)], [Vector2(x1, z0), Vector2(x1, z1), Vector2(1, 0)]]
		for e: Array in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var out: Vector2 = e[2]
			var len := a.distance_to(b)
			var steps := int(len)
			var run_start := -1
			for i in steps + 1:
				var p := a.lerp(b, (i + 0.5) / float(steps)) + out * 0.6
				var wet: bool = i < steps and arena.surface_at(p.x, p.y) == -INF
				if wet and run_start < 0:
					run_start = i
				if (not wet or i == steps) and run_start >= 0:
					var pa := a.lerp(b, float(run_start) / steps)
					var pb := a.lerp(b, float(i) / steps)
					var mid := (pa + pb) * 0.5 + out * 0.3
					var l := pa.distance_to(pb)
					var sz := Vector3(l, y0 - SEABED_Y + 0.2, 0.6) if out.y != 0.0 else Vector3(0.6, y0 - SEABED_Y + 0.2, l)
					_part(world, _box(sz), stone, Vector3(mid.x, (y0 + SEABED_Y) * 0.5, mid.y))
					var cs := Vector3(l, 0.18, 0.75) if out.y != 0.0 else Vector3(0.75, 0.18, l)
					_part(world, _box(cs), coping, Vector3(mid.x + out.x * 0.05, y0 + 0.08, mid.y + out.y * 0.05))
					run_start = -1

## the piers: timber decking on joists, round pilings every 3 m down to the basin floor, cleats, a rope rail on posts
static func _piers(arena: RefCounted, world: Node3D, y0: float) -> void:
	var deck := _pbr("wood_floor_deck", Color(0.82, 0.72, 0.6), 1.5)
	var pile := _pbr("bark_willow_02", Color(0.55, 0.5, 0.45), 1.0)
	var rope := _flat(Color(0.82, 0.74, 0.55), 0.9)
	for r in arena.def.roofs:
		var id := String(r.id)
		if not (id.begins_with("pier") or id.begins_with("finger")):
			continue
		var x0 := float(r.x0)
		var x1 := float(r.x1)
		var z0 := float(r.z0)
		var z1 := float(r.z1)
		var c := Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5)
		var w := x1 - x0
		var d := z1 - z0
		_part(world, _box(Vector3(w, 0.25, d)), deck, c + Vector3(0, -0.1, 0))
		_part(world, _box(Vector3(w - 0.2, 0.3, d)), _flat(Color(0.3, 0.26, 0.2), 0.9), c + Vector3(0, -0.4, 0))
		var along_z := d >= w
		var len := d if along_z else w
		var n := int(len / 3.0)
		for i in n + 1:
			var t := float(i) / n - 0.5
			for side: float in [-1.0, 1.0]:
				var p := c + (Vector3(side * (w * 0.5 - 0.1), 0, t * len) if along_z else Vector3(t * len, 0, side * (d * 0.5 - 0.1)))
				var cm := CylinderMesh.new()
				cm.top_radius = 0.16
				cm.bottom_radius = 0.18
				cm.height = y0 + 1.0 - BASIN_Y
				cm.radial_segments = 10
				_part(world, cm, pile, Vector3(p.x, (y0 + 1.0 + BASIN_Y) * 0.5, p.z))
		# a rope rail along each long side, sagging between the pile tops
		for side2: float in [-1.0, 1.0]:
			var rp := c + (Vector3(side2 * (w * 0.5 - 0.1), 0.85, 0) if along_z else Vector3(0, 0.85, side2 * (d * 0.5 - 0.1)))
			_part(world, _box(Vector3(0.05, 0.05, len) if along_z else Vector3(len, 0.05, 0.05)), rope, rp)

## the Resort: the lobby's flat roof with a deep overhang and its ceiling lights, the terrace's timber deck and the pool
## (turquoise water over blue tile, a stone coping), glass balustrade lamps
static func _resort(view: Node, world: Node3D, y0: float) -> void:
	for s: float in [1.0, -1.0]:
		var lc := Vector3(21.0 * s, 0, 25.0 * s)
		_part(world, _box(Vector3(16.5, 0.5, 16.5)), _stucco(false), lc + Vector3(0, y0 + 6.25, 0))
		_part(world, _box(Vector3(13.6, 0.05, 13.6)), _flat(Color(0.92, 0.9, 0.86), 0.7), lc + Vector3(0, y0 + 5.97, 0))
		for k in 3:
			var strip := _part(world, _box(Vector3(0.3, 0.04, 10.0)), _flat(Color(1.0, 0.92, 0.78), 0.3, 0.0, 2.5), lc + Vector3((k - 1) * 4.0, y0 + 5.92, 0))
			view.signs.append(strip)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.92, 0.8)
		l.light_energy = 1.2
		l.omni_range = 12.0
		l.position = lc + Vector3(0, y0 + 5.0, 0)
		world.add_child(l)
		# the terrace deck round the pool
		var tc := Vector3(35.0 * s, 24.0, 23.0 * s)
		var deck := _pbr("wood_floor_deck", Color(0.9, 0.8, 0.68), 1.5)
		for piece in [[Vector3(0, 0, -6) , Vector3(14, 0.06, 6)], [Vector3(0, 0, 7), Vector3(14, 0.06, 4)], [Vector3(-5, 0, 1), Vector3(4, 0.06, 8)], [Vector3(6, 0, 1), Vector3(2, 0.06, 8)]]:
			var off: Vector3 = piece[0]
			_part(world, _box(piece[1]), deck, tc + Vector3(off.x * s, 0.03, off.z * s))
		# the pool: blue tile under turquoise water, a stone coping round it
		var pc := Vector3(36.0 * s, 23.5, 24.0 * s)
		_part(world, _box(Vector3(8, 0.05, 8)), _pbr("floor_tiles_06", Color(0.55, 0.8, 0.95), 1.0), pc + Vector3(0, -0.02, 0))
		var pw := _flat(Color(0.2, 0.72, 0.82), 0.05, 0.0)
		pw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pw.albedo_color.a = 0.6
		pw.emission_enabled = true
		pw.emission = Color(0.1, 0.45, 0.55)
		pw.emission_energy_multiplier = 0.3
		_part(world, _box(Vector3(8, 0.02, 8)), pw, pc + Vector3(0, 0.36, 0))
		for e in [Vector3(0, 0, -4.1), Vector3(0, 0, 4.1), Vector3(-4.1, 0, 0), Vector3(4.1, 0, 0)]:
			var sz := Vector3(8.4, 0.1, 0.25) if e.x == 0.0 else Vector3(0.25, 0.1, 8.4)
			_part(world, _box(sz), _pbr("marble_01", Color(0.92, 0.9, 0.86), 1.0), pc + e + Vector3(0, 0.52, 0))

## boats moored in the slips between the finger piers: a motor yacht and two sailboats built for this map in Blender
## (scripts/build-boats.py; waterline 0.7 m above the keel), and a harbour launch from the fleet; buoys where no boat lies
static func _boats(world: Node3D) -> void:
	var spots := [["res://models/marine/motor-yacht.glb", Vector3(-7.75, 0, 1.0), PI, 0.7], ["res://models/marine/sailboat.glb", Vector3(14.7, 0, 4.0), PI, 0.7], ["res://models/marine/sailboat.glb", Vector3(-17.0, 0, 4.2), 0.0, 0.7], ["res://models/fleet/scrap-patrol-boat.glb", Vector3(5.5, 0, 5.5), PI, 0.45]]
	for s: float in [1.0, -1.0]:
		for sp: Array in spots:
			var path: String = sp[0]
			if not ResourceLoader.exists(path):
				continue
			var ps := load(path) as PackedScene
			if ps == null:
				continue
			var holder := Node3D.new()
			world.add_child(holder)
			holder.add_child(ps.instantiate())
			var p: Vector3 = sp[1]
			holder.position = Vector3(p.x * s, WATER_Y - float(sp[3]), p.z * s)
			holder.rotation.y = float(sp[2]) + (PI if s < 0.0 else 0.0)
		for bz in [Vector3(11.0, 0, 8.5), Vector3(-14.5, 0, -2.0)]:
			var sm := SphereMesh.new()
			sm.radius = 0.35
			sm.height = 0.7
			_part(world, sm, _flat(Color(0.95, 0.95, 0.92), 0.4), Vector3(bz.x * s, WATER_Y + 0.1, bz.z * s))

## the promenade: lamps, café tables under umbrellas by the lobby, palms along the quays (decor only)
static func _promenade(world: Node3D, y0: float) -> void:
	var post := _flat(Color(0.2, 0.22, 0.24), 0.4, 0.8)
	var table := _flat(Color(0.92, 0.92, 0.9), 0.4, 0.3)
	for s: float in [1.0, -1.0]:
		for x in [-18.0, -6.0, 6.0, 24.0, 40.0]:
			var p := Vector3(x * s, y0, 11.6 * s)
			_part(world, _box(Vector3(0.12, 4.0, 0.12)), post, p + Vector3(0, 2.0, 0))
			_part(world, _box(Vector3(0.35, 0.25, 0.35)), _flat(Color(1.0, 0.92, 0.75), 0.3, 0.0, 1.5), p + Vector3(0, 4.05, 0))
		for t in [Vector3(8.5, 0, 24.0), Vector3(8.5, 0, 29.5)]:
			var tp := Vector3(t.x * s, y0, t.z * s)
			_part(world, _box(Vector3(0.9, 0.05, 0.9)), table, tp + Vector3(0, 0.74, 0))
			_part(world, _box(Vector3(0.08, 0.74, 0.08)), post, tp + Vector3(0, 0.37, 0))
			var h := Node3D.new()
			world.add_child(h)
			_umbrella(h, tp, 0.4)

## islands on the horizon: jungle-green hills with rock flanks, one with a natural sea arch (the map card)
static func _islands(world: Node3D) -> void:
	var sand := CoastWater.sand_material(WATER_Y, Color(0.97, 0.93, 0.84))
	sand.set_shader_parameter("wet_band_height", 0.6)
	sand.set_shader_parameter("dry_sand_height", 1.5)
	sand.set_shader_parameter("grass_blend_range", 2.0)
	sand.set_shader_parameter("slope_rock_threshold", 0.45)
	sand.set_shader_parameter("grass_albedo", Color(0.12, 0.26, 0.1))
	sand.set_shader_parameter("rock_albedo", Color(0.26, 0.27, 0.24))
	var noise := FastNoiseLite.new()
	noise.seed = 15
	noise.frequency = 0.012
	var jungle: Array = []
	var isles := [[Vector3(-420, 0, 160), 180.0, 120.0], [Vector3(-380, 0, -260), 120.0, 80.0], [Vector3(360, 0, -320), 200.0, 140.0], [Vector3(460, 0, 220), 140.0, 90.0], [Vector3(60, 0, 520), 160.0, 110.0], [Vector3(-60, 0, -540), 150.0, 100.0]]
	for isle: Array in isles:
		var c: Vector3 = isle[0]
		var r := float(isle[1])
		var hmax := float(isle[2])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 18
		var segs := 48
		var pts: Array = []
		for i in rings + 1:
			var t := float(i) / rings
			var row: Array = []
			for j in segs:
				var a := TAU * float(j) / segs
				var rr := r * t * (0.8 + 0.4 * noise.get_noise_2d(cos(a) * 60.0 + c.x, sin(a) * 60.0 + c.z))
				var x := c.x + cos(a) * rr
				var z := c.z + sin(a) * rr
				var h := hmax * pow(1.0 - t, 1.6) * (0.75 + 0.5 * (noise.get_noise_2d(x, z) * 0.5 + 0.5))
				row.append(Vector3(x, WATER_Y - 3.0 + h, z))
			pts.append(row)
		for i in rings:
			for j in segs:
				var j2 := (j + 1) % segs
				for v in [pts[i][j], pts[i + 1][j], pts[i][j2], pts[i][j2], pts[i + 1][j], pts[i + 1][j2]]:
					st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = sand
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		# jungle: the forest's leaf-card trees packed over everything above the beach (reference 15's green hills)
		for i in range(2, rings - 1):
			for j in segs:
				var v: Vector3 = pts[i][j]
				if v.y < WATER_Y + 4.0:
					continue
				for k in 2:
					var jit := Vector3(noise.get_noise_2d(v.x * 7.0 + k, v.z) * 14.0, 0, noise.get_noise_2d(v.z * 7.0, v.x + k) * 14.0)
					var h := 14.0 + 8.0 * (noise.get_noise_2d(v.x * 3.0, v.z * 3.0 + k) * 0.5 + 0.5)
					jungle.append(Transform3D(Basis(Vector3.UP, float(i * 7 + j + k)).scaled(Vector3.ONE * (h / 16.0)), v + jit - Vector3(0, 1.5, 0)))
	var lods := Flora.tree_lods("broadleaf", 16.0)
	if not lods.is_empty() and not jungle.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lods[1][0]
		mm.instance_count = jungle.size()
		for i in jungle.size():
			mm.set_instance_transform(i, jungle[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mmi)
	# the sea arch off the first island
	var rock := _pbr("dark_rock", Color(0.55, 0.55, 0.52), 8.0, 0.9)
	var ac := Vector3(-300, WATER_Y, 120)
	for s: float in [-1.0, 1.0]:
		_part(world, _box(Vector3(18, 60, 22)), rock, ac + Vector3(0, 27, s * 26))
	var span := _part(world, _box(Vector3(18, 16, 76)), rock, ac + Vector3(0, 62, 0))
	span.rotation.x = 0.03
