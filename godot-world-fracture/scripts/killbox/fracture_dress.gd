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
	// the old world's paving (the card's dark stone slabs): staggered flagstones, each its own shade, worn joints, raw
	// rock breaking up through them where the noise is high
	vec2 sp = p / vec2(2.4, 1.6);
	sp.x += floor(sp.y) * 0.5;
	vec2 cell = floor(sp);
	vec2 fr = fract(sp);
	float joint = min(min(fr.x, 1.0 - fr.x) * 2.4, min(fr.y, 1.0 - fr.y) * 1.6);
	float paved = 1.0 - smoothstep(0.42, 0.62, vn(p * 0.07 + 11.0));
	float slab = smoothstep(0.03, 0.09, joint);
	vec3 stone = texture(rock_d, p / 6.0 + h21(cell) * 3.0).rgb * vec3(0.5, 0.47, 0.54) * (0.75 + 0.45 * h21(cell + 5.0));
	stone = mix(stone, ash * 0.9, 0.35 * vn(p * 1.3));
	col = mix(col, mix(stone * 0.35, stone, slab), paved);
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
	// the joints read as cut: a normal tipped into each groove
	vec3 nm = texture(rock_n, p / 4.0).rgb;
	vec2 gx = vec2(fr.x < 0.5 ? 1.0 : -1.0, fr.y < 0.5 ? 1.0 : -1.0) * (1.0 - slab) * paved;
	nm.xy = clamp(nm.xy + gx * 0.35, 0.0, 1.0);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.6;
	// polished slabs catch the violet light, raw rock and ash stay dull
	ROUGHNESS = mix(0.92, 0.62 + 0.2 * vn(p * 0.6), paved * slab);
	AO = mix(0.55, 1.0, slab * paved + (1.0 - paved)) * (1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.12, c1)));
	AO_LIGHT_AFFECT = 0.5;
	SPECULAR = 0.5;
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
uniform float floor_y = 20.0;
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
	// contact shadow: rock darkens toward where it meets a floor (platforms at 20 m), and in its crevices
	float contact = mix(0.45, 1.0, smoothstep(floor_y, floor_y + 1.4, wp.y)) * step(floor_y - 0.5, wp.y) + (1.0 - step(floor_y - 0.5, wp.y));
	float crevice = mix(0.6, 1.0, smoothstep(0.2, 0.75, tri(rock_d, wp / 5.0, n).g * 1.6));
	AO = contact * crevice;
	AO_LIGHT_AFFECT = 0.6;
	ALBEDO = col * (1.0 - vein * 0.7) * mix(0.75, 1.0, contact);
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
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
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

## a column of light standing up out of an energy well into the sky: bright at the foot, fading up, flickering bands
const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 glow : source_color = vec3(0.7, 0.35, 1.0);
uniform float strength = 1.0;
uniform float half_height = 45.0;
varying float up;
void vertex() { up = clamp((VERTEX.y + half_height) / (2.0 * half_height), 0.0, 1.0); }
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float bands = 0.8 + 0.2 * sin(up * 60.0 - TIME * 3.0);
	ALBEDO = glow * (0.25 + 1.2 * pow(face, 3.0)) * bands * pow(1.0 - up, 1.4) * 1.6 * strength;
}
"""

## the glow of an energy well lying on the ground: a bright ring and a soft pool, pulsing
const WELL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 glow : source_color = vec3(0.7, 0.3, 1.0);
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float pulse = 0.8 + 0.2 * sin(TIME * 2.0);
	float ring = exp(-pow((r - 0.55) * 14.0, 2.0));
	float pool = (1.0 - smoothstep(0.0, 1.0, r)) * 0.45;
	float ripple = 0.5 + 0.5 * sin(r * 30.0 - TIME * 4.0);
	ALBEDO = glow * (ring * 1.4 + pool * (0.6 + 0.4 * ripple)) * pulse * step(r, 1.0);
}
"""

## a lightning bolt: hot white core, violet halo
const BOLT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float flash = 0.0;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	vec3 c = mix(vec3(1.0, 0.92, 1.0), vec3(0.6, 0.25, 1.0), smoothstep(0.0, 0.5, x)) * (1.0 - smoothstep(0.4, 1.0, x));
	ALBEDO = c * 3.0 * flash;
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
	return _ground()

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
	_effects(view, world)
	_ruins(world)

## each platform as a floating island: its top in the fissured basalt, a rim of broken rock, and a jagged root of rock
## hanging beneath it; raised floors are solid rock masses standing on their platform
static func _islands(arena: RefCounted, world: Node3D) -> void:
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
			var cliff := MeshInstance3D.new()
			cliff.mesh = _cliff(Vector3(x0, 20.0, z0), Vector3(x1, top, z1), k)
			cliff.material_override = _rock(top, 0.6)
			world.add_child(cliff)
			_rim(world, x0, x1, z0, z1, top, k)
			_rubble(world, x0, x1, z0, z1, top, k)
			continue
		# the root: the Blender underside (a flat top on the platform, broken cliff faces hanging to a point), stretched
		# to the platform; a procedural cone if the kit is missing
		var narrow := minf(w, d)
		var depth := narrow * 0.9 + 6.0 if narrow > 8.0 else 3.5 + narrow * 0.4
		var under := _kit("underside-a" if k % 2 == 0 else "underside-b")
		if under == null:
			continue
		var rmi := MeshInstance3D.new()
		rmi.mesh = under
		rmi.material_override = _rock(top, 1.0)
		world.add_child(rmi)
		rmi.position = Vector3(c.x, top - 0.05, c.z)
		rmi.rotation.y = PI if k % 3 == 0 else 0.0
		rmi.scale = Vector3(w * 1.04, depth / 1.2, d * 1.04)
		_rim(world, x0, x1, z0, z1, top, k)
		_rubble(world, x0, x1, z0, z1, top, k)

## a raised floor's walls as broken rock faces: each side a grid of facets pushed out by noise (never in, so the wall
## stays outside the solid), flat at the top edge where you step off, ledges of strata every metre or so
static func _cliff(lo: Vector3, hi: Vector3, seed: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 500 + seed
	noise.frequency = 0.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := hi.y - lo.y
	var rows := maxi(2, int(ceil(h / 0.9)))
	# four sides: origin corner, along vector, outward normal
	var sides := [
		[Vector3(lo.x, 0, hi.z), Vector3(hi.x - lo.x, 0, 0), Vector3(0, 0, 1)],
		[Vector3(hi.x, 0, lo.z), Vector3(lo.x - hi.x, 0, 0), Vector3(0, 0, -1)],
		[Vector3(lo.x, 0, lo.z), Vector3(0, 0, hi.z - lo.z), Vector3(-1, 0, 0)],
		[Vector3(hi.x, 0, hi.z), Vector3(0, 0, lo.z - hi.z), Vector3(1, 0, 0)],
	]
	for sd in sides:
		var o: Vector3 = sd[0]
		var along: Vector3 = sd[1]
		var out: Vector3 = sd[2]
		var cols := maxi(2, int(ceil(along.length() / 0.9)))
		var g: Array = []
		for r in rows + 1:
			var t := float(r) / rows
			var y := lerpf(lo.y - 0.3, hi.y, t)
			var row: Array = []
			for cidx in cols + 1:
				var u := float(cidx) / cols
				var p := o + along * u + Vector3(0, y, 0)
				var push := 0.0
				if r < rows and cidx > 0 and cidx < cols:
					push = (noise.get_noise_3d(p.x, p.y * 1.6, p.z) * 0.5 + 0.5) * 0.55
					# strata: a ledge every so often
					push += 0.18 if fposmod(y * 0.55 + seed * 0.3, 1.0) > 0.5 else 0.0
				elif r < rows:
					push = 0.15
				row.append(p + out * push + Vector3(0, (noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.12 if r > 0 and r < rows else 0.0), 0))
			g.append(row)
		for r in rows:
			for cidx in cols:
				var a: Vector3 = g[r][cidx]
				var b: Vector3 = g[r][cidx + 1]
				var cc: Vector3 = g[r + 1][cidx + 1]
				var dd: Vector3 = g[r + 1][cidx]
				var tri := [a, b, cc, a, cc, dd]
				# wind each face outward
				if (b - a).cross(dd - a).dot(out) < 0.0:
					tri = [a, cc, b, a, dd, cc]
				for v in tri:
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## a platform's edge broken up: slabs of rock fallen against it just below the lip, so the outline reads shattered,
## never above the floor where you walk
static func _rim(world: Node3D, x0: float, x1: float, z0: float, z1: float, top: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _kit("chunk-a")
	if mm.mesh == null:
		return
	var xs: Array = []
	var per := 1.6
	for edge in 4:
		var length := (x1 - x0) if edge < 2 else (z1 - z0)
		var n := int(length / per)
		for i in n:
			var u := (float(i) + rng.randf_range(0.2, 0.8)) / n
			var s := rng.randf_range(0.9, 2.0)
			var p: Vector3
			match edge:
				0: p = Vector3(lerpf(x0, x1, u), 0, z0 - s * 0.18)
				1: p = Vector3(lerpf(x0, x1, u), 0, z1 + s * 0.18)
				2: p = Vector3(x0 - s * 0.18, 0, lerpf(z0, z1, u))
				_: p = Vector3(x1 + s * 0.18, 0, lerpf(z0, z1, u))
			p.y = top - s * 0.45 - 0.06
			var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(s, s * 0.8, s))
			xs.append(Transform3D(b, p))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _rock(top, 0.5)
	world.add_child(mi)

## loose stones and grit on a floor, too small to stand on or trip over (under 25 cm)
static func _rubble(world: Node3D, x0: float, x1: float, z0: float, z1: float, top: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1300 + seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _kit("chunk-b")
	if mm.mesh == null:
		return
	var n := int((x1 - x0) * (z1 - z0) / 7.0)
	var xs: Array = []
	for i in n:
		# in clusters toward the edges, where the rock breaks
		var p := Vector3(rng.randf_range(x0 + 0.3, x1 - 0.3), top, rng.randf_range(z0 + 0.3, z1 - 0.3))
		var edge := minf(minf(p.x - x0, x1 - p.x), minf(p.z - z0, z1 - p.z))
		if edge > 3.0 and rng.randf() < 0.65:
			continue
		var s := rng.randf_range(0.12, 0.45)
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(s, s * 0.5, s))
		xs.append(Transform3D(b, p + Vector3(0, s * 0.12, 0)))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _rock(top + 30.0, 0.0)
	world.add_child(mi)

## a piece of the rock kit (scripts/build-fracture-rocks.py, models/fracture/): its mesh, loaded once
static var _kit_cache := {}
static func _kit(name: String) -> Mesh:
	if _kit_cache.has(name):
		return _kit_cache[name]
	var mesh: Mesh = null
	var path := "res://models/fracture/%s.glb" % name
	if ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps != null:
			var n := ps.instantiate()
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				mesh = mi.mesh
				break
			n.free()
	_kit_cache[name] = mesh
	return mesh

## the Fracture Core's ring: a great ring of dark alloy hanging over the core between its pylons, its rim lit violet, a
## swirling membrane inside it, light falling on the platform
static func _core_ring(view: Node, world: Node3D) -> void:
	# as on the card: a great ring standing over the core, higher than the platforms' heads, its rim lit, rings of light
	# turning inside it round a swirling heart, and light falling on the core
	var c := Vector3(0, 41.0, 0)
	var holder := Node3D.new()
	holder.position = c
	world.add_child(holder)
	var tor := TorusMesh.new()
	tor.inner_radius = 15.2
	tor.outer_radius = 17.6
	tor.rings = 96
	tor.ring_segments = 16
	var ring := MeshInstance3D.new()
	ring.mesh = tor
	ring.material_override = _flat(Color(0.13, 0.12, 0.15), 0.3, 0.9)
	ring.rotation.x = PI * 0.5
	holder.add_child(ring)
	# blocks of alloy set round the ring, like the card's segmented frame
	for i in 16:
		var a := TAU * i / 16.0
		var seg := MeshInstance3D.new()
		seg.mesh = _box(Vector3(2.0, 3.4, 3.2))
		seg.material_override = _flat(Color(0.1, 0.09, 0.12), 0.35, 0.85)
		seg.position = Vector3(cos(a) * 16.4, sin(a) * 16.4, 0)
		seg.rotation.z = a
		holder.add_child(seg)
	for spec in [[14.9, 15.3, 3.0], [11.6, 11.9, 2.2], [7.8, 8.05, 2.0]]:
		var rim := TorusMesh.new()
		rim.inner_radius = spec[0]
		rim.outer_radius = spec[1]
		rim.rings = 96
		rim.ring_segments = 8
		var rm := MeshInstance3D.new()
		rm.mesh = rim
		rm.material_override = _flat(Color(0.7, 0.32, 1.0), 0.3, 0.0, spec[2])
		rm.rotation.x = PI * 0.5
		holder.add_child(rm)
		view.signs.append(rm)
		if spec[0] < 14.0:
			# the inner rings tilt and turn
			var piv := Node3D.new()
			holder.add_child(piv)
			rm.reparent(piv, false)
			# a slow rocking of each inner ring about its own axis
			var sway := 0.22 if spec[0] > 10.0 else -0.3
			var tw := piv.create_tween().set_loops()
			tw.tween_property(piv, "rotation:x", sway, 5.0 if spec[0] > 10.0 else 3.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(piv, "rotation:x", -sway, 5.0 if spec[0] > 10.0 else 3.6).set_trans(Tween.TRANS_SINE)
	var q := QuadMesh.new()
	q.size = Vector2(31.0, 31.0)
	var portal := MeshInstance3D.new()
	portal.mesh = q
	portal.material_override = _cached("portal", PORTAL)
	holder.add_child(portal)
	view.signs.append(portal)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.35, 1.0)
	l.light_energy = 3.0
	l.omni_range = 40.0
	holder.add_child(l)
	# the ring's slow turn
	var spin := holder.create_tween().set_loops()
	spin.tween_property(holder, "rotation:y", TAU, 90.0).from(0.0)

## the card's effects: columns of light out of energy wells at the zones and out in the void, lightning in the clouds,
## embers rising through the arena
static func _effects(view: Node, world: Node3D) -> void:
	var arena: RefCounted = view.arena
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var wells: Array = []
	for z in arena.def.get("zones", []):
		var top: float = arena.surface_at(float(z.dx), float(z.dz))
		if top != -INF:
			wells.append([Vector3(float(z.dx), top, float(z.dz)), String(z.id) != "B"])
	for i in 7:
		var a := rng.randf() * TAU
		var r := rng.randf_range(80.0, 220.0)
		wells.append([Vector3(cos(a) * r, rng.randf_range(-10.0, 15.0), sin(a) * r), true])
	for w in wells:
		var at: Vector3 = w[0]
		var disc := QuadMesh.new()
		disc.size = Vector2(9.0, 9.0)
		var dm := MeshInstance3D.new()
		dm.mesh = disc
		dm.material_override = _cached("well", WELL)
		dm.rotation.x = -PI * 0.5
		dm.position = at + Vector3(0, 0.08, 0)
		world.add_child(dm)
		view.signs.append(dm)
		if w[1]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.4
			cyl.bottom_radius = 1.1
			cyl.height = 90.0
			cyl.cap_top = false
			cyl.cap_bottom = false
			cyl.radial_segments = 16
			var bm := MeshInstance3D.new()
			bm.mesh = cyl
			var m := _shader_mat(BEAM)
			m.set_shader_parameter("strength", 0.9 if at.y > 18.0 else 0.6)
			bm.material_override = m
			bm.position = at + Vector3(0, 45.0, 0)
			world.add_child(bm)
			view.signs.append(bm)
		var ol := OmniLight3D.new()
		ol.light_color = Color(0.72, 0.35, 1.0)
		ol.light_energy = 2.0
		ol.omni_range = 12.0
		ol.position = at + Vector3(0, 1.5, 0)
		world.add_child(ol)
	# lightning among the clouds and down onto the far spires
	for i in 6:
		var a := rng.randf_range(-2.6, -0.5) if i < 4 else rng.randf() * TAU
		var r := rng.randf_range(140.0, 320.0)
		var from := Vector3(cos(a) * r, rng.randf_range(150.0, 210.0), sin(a) * r)
		var to := from + Vector3(rng.randf_range(-40.0, 40.0), -rng.randf_range(90.0, 160.0), rng.randf_range(-20.0, 20.0))
		var bolt := _bolt(from, to, rng)
		world.add_child(bolt)
		var m := bolt.material_override as ShaderMaterial
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.8, 0.6, 1.0)
		fl.omni_range = 260.0
		fl.light_energy = 0.0
		fl.position = (from + to) * 0.5
		world.add_child(fl)
		var tw := bolt.create_tween().set_loops()
		tw.tween_interval(0.5 if i == 0 else rng.randf_range(2.0, 7.0))
		for f in [1.0, 0.0, 0.8, 0.3, 0.0]:
			tw.tween_callback(func() -> void:
				m.set_shader_parameter("flash", f)
				fl.light_energy = f * 1.6)
			tw.tween_interval(0.06)
		tw.tween_interval(rng.randf_range(3.0, 9.0))
	# embers: violet sparks rising through the arena
	var em := CPUParticles3D.new()
	em.amount = 500
	em.lifetime = 9.0
	em.preprocess = 9.0
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	em.emission_box_extents = Vector3(70.0, 8.0, 60.0)
	em.position = Vector3(0, 14.0, 0)
	em.direction = Vector3.UP
	em.spread = 25.0
	em.gravity = Vector3(0.3, 0.6, 0.0)
	em.initial_velocity_min = 0.6
	em.initial_velocity_max = 2.2
	em.scale_amount_min = 0.5
	em.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.08, 0.08)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.albedo_color = Color(1.0, 0.55, 1.0)
	pm.disable_fog = true
	pm.vertex_color_use_as_albedo = true
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	pm.albedo_texture = dot
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = pm
	em.mesh = qm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 1.0, 0.0))
	ramp.add_point(0.15, Color(0.9, 0.5, 1.0, 1.0))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.5, 0.2, 1.0, 0.0))
	em.color_ramp = ramp
	world.add_child(em)

## the card's height: islands hanging at different heights round the arena, out of reach, each carrying a ruin of the
## old world (broken basalt columns, a standing arch, a snapped lintel) with light in its cracks
static func _ruins(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var stone := _rock(60.0, 0.9)
	for i in 10:
		var a := TAU * i / 10.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(62.0, 92.0)
		var top := rng.randf_range(24.0, 48.0)
		var c := Vector3(cos(a) * r * 1.15, top, sin(a) * r)
		var w := rng.randf_range(9.0, 16.0)
		var d := rng.randf_range(8.0, 14.0)
		var under := _kit("underside-a" if i % 2 == 0 else "underside-b")
		if under == null:
			return
		var isl := Node3D.new()
		isl.position = c
		isl.rotation.y = rng.randf() * TAU
		world.add_child(isl)
		var um := MeshInstance3D.new()
		um.mesh = under
		um.material_override = _rock(top, 1.0)
		um.scale = Vector3(w, (w + d) * 0.45, d)
		isl.add_child(um)
		var q := PlaneMesh.new()
		q.size = Vector2(w * 0.96, d * 0.96)
		var tm := MeshInstance3D.new()
		tm.mesh = q
		tm.material_override = _ground()
		tm.position.y = 0.03
		isl.add_child(tm)
		# broken columns in a row, one or two joined by a lintel
		var n := rng.randi_range(2, 4)
		var hs: Array = []
		for k in n:
			var h := rng.randf_range(5.0, 16.0)
			hs.append(h)
			var col := CylinderMesh.new()
			col.top_radius = rng.randf_range(0.8, 1.1)
			col.bottom_radius = col.top_radius * 1.15
			col.height = h
			col.radial_segments = 6
			var cm := MeshInstance3D.new()
			cm.mesh = col
			cm.material_override = stone
			cm.position = Vector3(lerpf(-w * 0.35, w * 0.35, float(k) / maxf(n - 1, 1)), h * 0.5, rng.randf_range(-1.0, 1.0))
			cm.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
			isl.add_child(cm)
		if n >= 2 and rng.randf() < 0.7:
			var h := minf(hs[0], hs[1])
			var x0 := -w * 0.35
			var x1 := lerpf(-w * 0.35, w * 0.35, 1.0 / maxf(n - 1, 1))
			var lm := MeshInstance3D.new()
			lm.mesh = _box(Vector3(x1 - x0 + 3.0, 1.4, 2.2))
			lm.material_override = stone
			lm.position = Vector3((x0 + x1) * 0.5, h + 0.5, 0)
			lm.rotation.z = rng.randf_range(-0.12, 0.12)
			isl.add_child(lm)
		# rubble on the top
		for k in 3:
			var rm := MeshInstance3D.new()
			rm.mesh = _kit(["chunk-a", "chunk-b", "chunk-c"][k])
			rm.material_override = stone
			rm.scale = Vector3.ONE * rng.randf_range(1.2, 2.6)
			rm.position = Vector3(rng.randf_range(-w, w) * 0.4, 0.4, rng.randf_range(-d, d) * 0.4)
			rm.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
			isl.add_child(rm)
		var bob := isl.create_tween().set_loops()
		bob.tween_property(isl, "position:y", top + rng.randf_range(0.8, 1.8), rng.randf_range(7.0, 11.0)).set_trans(Tween.TRANS_SINE)
		bob.tween_property(isl, "position:y", top, rng.randf_range(7.0, 11.0)).set_trans(Tween.TRANS_SINE)

## a forked bolt as a ribbon of quads facing the arena
static func _bolt(from: Vector3, to: Vector3, rng: RandomNumberGenerator) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = [from]
	var n := 14
	for i in range(1, n):
		var t := float(i) / n
		pts.append(from.lerp(to, t) + Vector3(rng.randf_range(-7.0, 7.0), rng.randf_range(-2.0, 2.0), rng.randf_range(-3.0, 3.0)))
	pts.append(to)
	var strands: Array = [[pts, 2.2]]
	# a fork or two
	for f in 2:
		var k := rng.randi_range(3, n - 5)
		var fork: Array = [pts[k]]
		var dir: Vector3 = (to - from).normalized().rotated(Vector3.FORWARD, rng.randf_range(-0.7, 0.7))
		for j in 5:
			fork.append(fork[-1] + dir * rng.randf_range(8.0, 14.0) + Vector3(rng.randf_range(-4.0, 4.0), 0, 0))
		strands.append([fork, 1.2])
	for sd in strands:
		var line: Array = sd[0]
		var wdt: float = sd[1]
		for i in line.size() - 1:
			var p0: Vector3 = line[i]
			var p1: Vector3 = line[i + 1]
			var side := (p1 - p0).cross(Vector3(p0.x, 0, p0.z).normalized()).normalized() * wdt
			for v in [[p0 - side, 0.0], [p0 + side, 1.0], [p1 + side, 1.0], [p0 - side, 0.0], [p1 + side, 1.0], [p1 - side, 0.0]]:
				st.set_uv(Vector2(v[1], 0))
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _shader_mat(BOLT)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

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

## basalt spires rising out of the mist all round (reference 18's fractured rock columns; the card's cathedral spires),
## a nearer ring of great ones just past the platforms and a far field behind; the faceted Blender spires
static func _spires(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1818
	var kinds := ["spire-a", "spire-b", "spire-c"]
	var heights := [3.0, 2.2, 4.0]
	for i in 70:
		var near := i < 12
		var a := rng.randf() * TAU
		if i >= 46:
			# the crowd of spires standing behind the core on the card, north and south of the arena
			a = (PI * 1.5 if i % 2 == 0 else PI * 0.5) + rng.randf_range(-0.55, 0.55)
		var r := rng.randf_range(70.0, 110.0) if near else rng.randf_range(120.0, 430.0)
		var base := Vector3(cos(a) * r * 1.2, -24.0, sin(a) * r)
		var h := (rng.randf_range(70.0, 120.0) if near else rng.randf_range(60.0, 150.0)) * (1.0 + r / 700.0)
		var w := rng.randf_range(12.0, 24.0) if near else rng.randf_range(10.0, 28.0)
		var v := rng.randi() % 3
		var mesh := _kit(kinds[v])
		if mesh == null:
			return
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _rock(base.y + h * 0.35, 0.7)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.position = base
		mi.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * TAU, rng.randf_range(-0.06, 0.06))
		mi.scale = Vector3(w, h / heights[v], w * rng.randf_range(0.8, 1.2))

## chunks of rock hanging in the sky and drifting, turning slowly (the card's floating debris)
static func _chunks(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(70.0, 300.0)
		var p := Vector3(cos(a) * r, rng.randf_range(30.0, 110.0), sin(a) * r)
		var s := rng.randf_range(3.0, 16.0)
		var mi := MeshInstance3D.new()
		mi.mesh = _kit(["chunk-a", "chunk-b", "chunk-c"][i % 3])
		if mi.mesh == null:
			return
		mi.material_override = _rock(p.y + s, 0.8)
		mi.position = p
		mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		mi.scale = Vector3(1.0, rng.randf_range(0.6, 1.0), rng.randf_range(0.7, 1.2)) * s * 2.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "position:y", p.y + rng.randf_range(2.0, 6.0), rng.randf_range(6.0, 12.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mi, "position:y", p.y, rng.randf_range(6.0, 12.0)).set_trans(Tween.TRANS_SINE)

## the shard walls that rise when reality shifts: dark crystal (arena_view asks for this on the Fracture)
static func shard_material() -> Material:
	return _cached("shard", SHARD)
