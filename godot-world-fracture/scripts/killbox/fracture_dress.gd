extends RefCounted
## Shattered Expanse dressed as the Fracture (the map's card on docs/reference/pvp-arena-series.png: floating platforms of
## shattered rock over a violet void, the Fracture Core's standing ring, shard walkways, rock chunks hanging in the sky),
## grounded in the owner's world reference 18 (lava badlands: dark fractured basalt, smoke and haze, glowing fissures),
## here glowing the Fracture's violet. Realistic, CoD-grade. Looks only: the arena's roofs and cover stay the solids; the
## platforms' edges are invisible walls (a fall is never unfair), their jagged undersides and the void are decor.

const Materials := preload("res://scripts/city/materials.gd")

## the platforms' tops: fractured dark basalt (a rock scan) under ash, violet fissures glowing through the cracks and
## pulsing, darker and dustier towards the middle, the rock breaking up at the edges
const GROUND := """
shader_type spatial;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ash_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(0.62, 0.22, 1.0);
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// cellular cracks: the distance to the nearest cell border of a jittered grid
float cracks(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(h21(i + g), h21(i + g + 17.0));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 rock = texture(rock_d, p / 4.0).rgb * vec3(0.7, 0.66, 0.72);
	vec3 ash = texture(ash_d, p / 3.0).rgb * vec3(0.62, 0.58, 0.62);
	float n = vn(p * 0.15) * 0.6 + vn(p * 0.9) * 0.4;
	vec3 col = mix(rock, ash, smoothstep(0.45, 0.7, n));
	// fissures: the big crack network and a finer one, the coordinates warped so the cells break up into real cracks
	vec2 q = p + vec2(vn(p * 0.09) - 0.5, vn(p * 0.09 + 31.0) - 0.5) * 9.0 + vec2(vn(p * 0.5) - 0.5, vn(p * 0.5 + 9.0) - 0.5) * 1.6;
	float c1 = cracks(q * 0.16);
	float c2 = cracks(q * 0.55 + 7.0);
	float fis = (1.0 - smoothstep(0.0, 0.035, c1)) * smoothstep(0.45, 0.7, vn(p * 0.05 + 3.0));
	fis = max(fis, (1.0 - smoothstep(0.0, 0.03, c2)) * 0.35 * smoothstep(0.5, 0.7, vn(p * 0.08)));
	float pulse = 0.7 + 0.3 * sin(TIME * 1.4 + p.x * 0.11 + p.y * 0.07);
	col = mix(col, vec3(0.05, 0.03, 0.06), fis);
	// a dark rim round each crack so the rock reads broken, not painted
	col *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.12, c1)) * smoothstep(0.35, 0.6, vn(p * 0.05 + 3.0));
	ALBEDO = col;
	NORMAL_MAP = texture(rock_n, p / 4.0).rgb;
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 0.9;
	EMISSION = glow * fis * 1.2 * pulse;
}
"""

## the rock of the platforms' roots, the spires and the floating chunks: the basalt scan triplanar, strata, violet light
## leaking from cracks low down
const ROCK := """
shader_type spatial;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(0.62, 0.22, 1.0);
uniform float leak = 1.0;
uniform float top = 20.0;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec3 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 col = tri(rock_d, wp / 5.0, n) * vec3(0.6, 0.56, 0.64);
	float strata = vn(vec2(wp.y * 0.6, (wp.x + wp.z) * 0.02));
	col *= 0.8 + 0.35 * strata;
	float vein = (1.0 - smoothstep(0.0, 0.025, abs(vn(vec2((wp.x + wp.z) * 0.35, wp.y * 0.25)) - 0.5))) * smoothstep(top - 2.0, top - 12.0, wp.y);
	ALBEDO = col * (1.0 - vein * 0.7);
	NORMAL_MAP = tri(rock_n, wp / 5.0, n);
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = 0.92;
	EMISSION = glow * vein * 1.4 * leak;
}
"""

## crystal shards: dark glassy violet, a glowing heart, bright edges
const SHARD := """
shader_type spatial;
uniform vec3 glow : source_color = vec3(0.62, 0.22, 1.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 V = normalize(VIEW);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), V), 0.0, 1.0), 2.5);
	float core = 1.0 - smoothstep(0.0, 0.8, length(lp.xz) * 2.5);
	ALBEDO = vec3(0.08, 0.04, 0.12);
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
	SPECULAR = 0.9;
	EMISSION = glow * (0.25 + fres * 1.4 + core * 0.6);
}
"""

## the Fracture Core's portal: a swirling violet membrane inside the ring
const PORTAL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 glow : source_color = vec3(0.62, 0.22, 1.0);
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float a = atan(c.y, c.x);
	float swirl = vn(vec2(a * 2.0 + r * 6.0 - TIME * 0.8, r * 3.0 - TIME * 0.4)) * 0.6 + vn(vec2(a * 5.0 - TIME, r * 9.0)) * 0.4;
	float edge = smoothstep(0.7, 1.0, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float inner = (1.0 - smoothstep(0.0, 1.0, r)) * swirl;
	ALBEDO = glow * (inner * 0.22 + edge * 0.7) * step(r, 1.0);
}
"""

## mist lying under the platforms and drifting through the gaps
const MIST := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform vec3 tint : source_color = vec3(0.3, 0.22, 0.38);
uniform float strength = 0.5;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float n = vn(uv * 5.0 + vec2(TIME * 0.02, TIME * 0.015)) * 0.6 + vn(uv * 13.0 - TIME * 0.03) * 0.4;
	float r = 1.0 - smoothstep(0.25, 0.5, length(uv - 0.5));
	ALBEDO = tint;
	ALPHA = r * smoothstep(0.35, 0.8, n) * strength;
}
"""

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

static func _tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	if ResourceLoader.exists(dir + "_diff.jpg"):
		m.set_shader_parameter(slot + "_d", load(dir + "_diff.jpg"))
	if ResourceLoader.exists(dir + "_nor.jpg"):
		m.set_shader_parameter(slot + "_n", load(dir + "_nor.jpg"))

static func _rock(top := 20.0, leak := 1.0) -> ShaderMaterial:
	var key := "rock%.1f_%.1f" % [top, leak]
	if not _cache.has(key):
		var m := _shader_mat(ROCK)
		_tex(m, "rock", "dark_rock")
		m.set_shader_parameter("top", top)
		m.set_shader_parameter("leak", leak)
		_cache[key] = m
	return _cache[key]

static func _ground() -> ShaderMaterial:
	if not _cache.has("ground"):
		var m := _shader_mat(GROUND)
		_tex(m, "rock", "dark_rock")
		if ResourceLoader.exists("res://textures/pbr/burned_ground_01_diff.jpg"):
			m.set_shader_parameter("ash_d", load("res://textures/pbr/burned_ground_01_diff.jpg"))
		elif ResourceLoader.exists("res://textures/pbr/rocky_trail_diff.jpg"):
			m.set_shader_parameter("ash_d", load("res://textures/pbr/rocky_trail_diff.jpg"))
		_cache.ground = m
	return _cache.ground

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

# ------------------------------------------------------------------------------------------- arena_view's questions

static func block_material(_roof_id: String) -> Material:
	return null   # every platform is drawn here as a floating island

static func ledge_material(_b: AABB, _concrete: Material) -> Material:
	return _cached("nothing", NOTHING)   # the platforms' edges: invisible walls

static func ramp_material() -> Material:
	return _rock(24.0, 0.0)

static func cover_overrides(_mats: Dictionary) -> void:
	pass

const DRAWN := ["rock", "shard", "pillar", "monolith", "arch"]

static func has_model(kind: String) -> bool:
	return DRAWN.has(kind)

static func draw_cover(holder: Node3D, kind: String, size: Vector3, centre: Vector3) -> bool:
	var foot := centre - Vector3(0, size.y * 0.5, 0)
	var seed := absf(sin(centre.x * 12.9898 + centre.z * 78.233)) * 43758.5453
	seed -= floorf(seed)
	match kind:
		"rock":
			var p := _fit(holder, "res://models/foliage/boulder.glb", size * Vector3(1.15, 1.1, 1.15), foot, seed * TAU)
			if p == null:
				_part(holder, _box(size), _rock(), foot + Vector3(0, size.y * 0.5, 0))
				return true
			for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = _rock(foot.y + size.y, 0.0)
			return true
		"shard":
			# a cluster of crystal prisms, the tallest the cover's height, leaning out from a shared root
			var sm := _cached("shard", SHARD)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(seed * 100000.0)
			for k in 5:
				var h := size.y * (1.0 if k == 0 else rng.randf_range(0.35, 0.75))
				var r := minf(size.x, size.z) * (0.28 if k == 0 else rng.randf_range(0.12, 0.2))
				var pm := CylinderMesh.new()
				pm.top_radius = 0.0
				pm.bottom_radius = r
				pm.height = h
				pm.radial_segments = 6
				var off := Vector3(rng.randf_range(-0.35, 0.35) * size.x, 0, rng.randf_range(-0.35, 0.35) * size.z) if k > 0 else Vector3.ZERO
				var mi := _part(holder, pm, sm, foot + off + Vector3(0, h * 0.5, 0))
				mi.rotation = Vector3(off.z * 0.5, rng.randf() * TAU, -off.x * 0.5)
			var l := OmniLight3D.new()
			l.light_color = Color(0.62, 0.3, 1.0)
			l.light_energy = 0.9
			l.omni_range = 5.0
			holder.add_child(l)
			l.global_position = foot + Vector3(0, size.y * 0.5, 0)
			return true
		"pillar":
			# a basalt column: hexagonal, broken off at its top, a few stacked drums
			var drums := 3
			for i in drums:
				var cm := CylinderMesh.new()
				cm.top_radius = size.x * 0.5 * (0.92 if i == drums - 1 else 1.0)
				cm.bottom_radius = size.x * 0.5
				cm.height = size.y / drums - 0.04
				cm.radial_segments = 6
				var d := _part(holder, cm, _rock(foot.y + size.y, 0.4), foot + Vector3(0, (i + 0.5) * size.y / drums, 0))
				d.rotation = Vector3((seed - 0.5) * 0.06 * i, i * 0.15, 0)
			return true
		"monolith":
			# a dark obelisk split by a glowing violet seam
			var body := CylinderMesh.new()
			body.top_radius = size.x * 0.3
			body.bottom_radius = size.x * 0.5
			body.height = size.y
			body.radial_segments = 4
			var mo := _part(holder, body, _rock(foot.y + size.y + 14.0, 1.0), foot + Vector3(0, size.y * 0.5, 0))
			mo.rotation.y = PI * 0.25
			var seam := _part(holder, _box(Vector3(0.06, size.y * 0.9, size.z * 0.82)), _flat(Color(0.62, 0.22, 1.0), 0.3, 0.0, 2.5), foot + Vector3(0, size.y * 0.47, 0))
			seam.rotation.y = PI * 0.25
			return true
		"arch":
			# a pylon of the Fracture Core's ring: dark alloy, a glowing emitter on top
			_part(holder, _box(Vector3(size.x, size.y, size.z)), _flat(Color(0.12, 0.11, 0.14), 0.35, 0.9), foot + Vector3(0, size.y * 0.5, 0))
			_part(holder, _box(Vector3(size.x * 0.6, 0.25, size.z * 0.6)), _flat(Color(0.62, 0.22, 1.0), 0.3, 0.0, 3.0), foot + Vector3(0, size.y + 0.12, 0))
			return true
	return false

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
	_islands(arena, world)
	_core_ring(view, world)
	_mist(world)
	_spires(world)
	_chunks(world)

## each platform as a floating island: its top in the fissured basalt, a rim of broken rock, and a jagged root of rock
## hanging beneath it; raised floors are solid rock masses standing on their platform
static func _islands(arena: RefCounted, world: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 18
	noise.frequency = 0.08
	var k := 0
	for r in arena.def.roofs:
		k += 1
		var x0 := float(r.x0)
		var x1 := float(r.x1)
		var z0 := float(r.z0)
		var z1 := float(r.z1)
		var top := float(r.top)
		var w := x1 - x0
		var d := z1 - z0
		var c := Vector3((x0 + x1) * 0.5, top, (z0 + z1) * 0.5)
		# the top
		var q := PlaneMesh.new()
		q.size = Vector2(w, d)
		var tmi := MeshInstance3D.new()
		tmi.mesh = q
		tmi.material_override = _ground()
		tmi.position = c + Vector3(0, 0.02 + k * 0.001, 0)
		world.add_child(tmi)
		if top > 21.0:
			# a raised floor: a rock mass from the platform up
			_part(world, _box(Vector3(w, top - 20.0, d)), _rock(top, 0.0), Vector3(c.x, (top + 20.0) * 0.5, c.z))
			continue
		# the root: rings of the outline shrinking downward, pushed about by noise, closing to a point
		var narrow := minf(w, d)
		var depth := narrow * 0.9 + 6.0 if narrow > 8.0 else 3.5 + narrow * 0.4
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 7
		var segs := 28
		var pts: Array = []
		for i in rings:
			var t := float(i) / (rings - 1)
			var scale := lerpf(1.0, 0.08, pow(t, 0.8))
			var y := top - 0.1 - depth * t
			var row: Array = []
			for j in segs:
				var a := TAU * float(j) / segs
				# a point on the rectangle's outline at angle a
				var dx := cos(a)
				var dz := sin(a)
				var m := minf(w * 0.5 / maxf(absf(dx), 0.001), d * 0.5 / maxf(absf(dz), 0.001))
				var px := dx * m * scale
				var pz := dz * m * scale
				var jag := noise.get_noise_3d(c.x + px, y * 0.6, c.z + pz) * (1.6 + narrow * 0.08) * (0.3 if i == 0 else 1.0)
				row.append(Vector3(c.x + px + dx * jag, y + (0.0 if i == 0 else jag * 0.6), c.z + pz + dz * jag))
			pts.append(row)
		for i in rings - 1:
			for j in segs:
				var j2 := (j + 1) % segs
				for v in [pts[i][j], pts[i][j2], pts[i + 1][j], pts[i][j2], pts[i + 1][j2], pts[i + 1][j]]:
					st.add_vertex(v)
		st.generate_normals()
		var rmi := MeshInstance3D.new()
		rmi.mesh = st.commit()
		rmi.material_override = _rock(top, 1.0)
		world.add_child(rmi)

## the Fracture Core's ring: a great ring of dark alloy hanging over the core between its pylons, its rim lit violet, a
## swirling membrane inside it, light falling on the platform
static func _core_ring(view: Node, world: Node3D) -> void:
	var c := Vector3(0, 33.0, 0)
	var tor := TorusMesh.new()
	tor.inner_radius = 10.6
	tor.outer_radius = 12.2
	tor.rings = 64
	tor.ring_segments = 14
	var ring := MeshInstance3D.new()
	ring.mesh = tor
	ring.material_override = _flat(Color(0.14, 0.13, 0.16), 0.3, 0.9)
	ring.rotation.x = PI * 0.5
	ring.position = c
	world.add_child(ring)
	var rim := TorusMesh.new()
	rim.inner_radius = 10.4
	rim.outer_radius = 10.75
	rim.rings = 64
	rim.ring_segments = 8
	var rm := MeshInstance3D.new()
	rm.mesh = rim
	rm.material_override = _flat(Color(0.62, 0.22, 1.0), 0.3, 0.0, 3.0)
	rm.rotation.x = PI * 0.5
	rm.position = c
	world.add_child(rm)
	view.signs.append(rm)
	var q := QuadMesh.new()
	q.size = Vector2(21.0, 21.0)
	var portal := MeshInstance3D.new()
	portal.mesh = q
	portal.material_override = _cached("portal", PORTAL)
	portal.position = c
	world.add_child(portal)
	view.signs.append(portal)
	var l := OmniLight3D.new()
	l.light_color = Color(0.65, 0.3, 1.0)
	l.light_energy = 2.5
	l.omni_range = 30.0
	l.position = c
	world.add_child(l)
	# a slow turn
	var spin := ring.create_tween().set_loops()
	spin.tween_property(ring, "rotation:y", TAU, 60.0).from(0.0)

## violet mist lying in the void under the platforms
static func _mist(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for i in 26:
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(50.0, 110.0), rng.randf_range(50.0, 110.0))
		var mi := MeshInstance3D.new()
		mi.mesh = q
		var m := _shader_mat(MIST)
		m.set_shader_parameter("strength", rng.randf_range(0.35, 0.65))
		mi.material_override = m
		mi.rotation.x = -PI * 0.5
		mi.position = Vector3(rng.randf_range(-120.0, 120.0), rng.randf_range(2.0, 12.0), rng.randf_range(-110.0, 110.0))
		world.add_child(mi)

## basalt spires rising out of the mist all round (reference 18's twisted rock columns), some broken off and floating
static func _spires(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1818
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.12
	for i in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(95.0, 420.0)
		var base := Vector3(cos(a) * r * 1.2, -20.0, sin(a) * r)
		var h := rng.randf_range(50.0, 130.0) * (1.0 + r / 600.0)
		var w := rng.randf_range(6.0, 16.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 10
		var segs := 9
		var pts: Array = []
		var twist := rng.randf_range(-1.2, 1.2)
		for k in rings:
			var t := float(k) / (rings - 1)
			var rad := w * (1.0 - t * 0.7) * (0.8 + 0.4 * noise.get_noise_1d(t * 20.0 + i))
			var row: Array = []
			for j in segs:
				var aa := TAU * float(j) / segs + twist * t
				row.append(base + Vector3(cos(aa) * rad + sin(t * 4.0 + i) * w * 0.3, h * t, sin(aa) * rad))
			pts.append(row)
		for k in rings - 1:
			for j in segs:
				var j2 := (j + 1) % segs
				for v in [pts[k][j], pts[k][j2], pts[k + 1][j], pts[k][j2], pts[k + 1][j2], pts[k + 1][j]]:
					st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _rock(-20.0 + h, 0.6)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)

## chunks of rock hanging in the sky and drifting, turning slowly (the card's floating debris)
static func _chunks(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(70.0, 300.0)
		var p := Vector3(cos(a) * r, rng.randf_range(30.0, 110.0), sin(a) * r)
		var s := rng.randf_range(3.0, 16.0)
		var sm := SphereMesh.new()
		sm.radius = s
		sm.height = s * 1.4
		sm.radial_segments = 7
		sm.rings = 4
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = _rock(p.y + s, 0.8)
		mi.position = p
		mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		mi.scale = Vector3(1.0, rng.randf_range(0.5, 0.9), rng.randf_range(0.7, 1.2))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "position:y", p.y + rng.randf_range(2.0, 6.0), rng.randf_range(6.0, 12.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mi, "position:y", p.y, rng.randf_range(6.0, 12.0)).set_trans(Tween.TRANS_SINE)

## the shard walls that rise when reality shifts: dark crystal (arena_view asks for this on the Fracture)
static func shard_material() -> Material:
	return _cached("shard", SHARD)
