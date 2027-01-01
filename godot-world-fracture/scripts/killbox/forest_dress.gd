extends RefCounted
## Verdant Ruins dressed from the owner's world reference 06 (docs/reference/world-dec6/06-jungle-ruins-glyph-monoliths.jpg)
## and the map's card on docs/reference/pvp-arena-series.png: cut stone under moss and hanging vines, a great stone arch,
## weathered monoliths carved with glyphs glowing cyan, waterfalls pouring into a misty chasm, shafts of sun through the
## canopy, a broken world in the sky (the sky orb, arena_look ORBS). Realistic, CoD-grade (owner, Dec 5). Looks only: the
## arena's roofs, ledges and cover stay the solids.

const Materials := preload("res://scripts/city/materials.gd")
const Flora := preload("res://scripts/region_flora.gd")

## cut stone: a masonry scan (triplanar), moss on what faces up and creeping up from the ground, damp dark streaks
const STONE := """
shader_type spatial;
uniform sampler2D stone_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.74, 0.73, 0.68);
uniform float tile = 2.5;
uniform float ground = 20.0;
uniform float moss = 1.0;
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
	vec3 col = tri(stone_d, wp / tile, n) * tint;
	vec3 nm = tri(stone_n, wp / tile, n);
	float nz = vn(wp.xz * 0.6 + wp.y * 0.4) * 0.6 + vn(wp.xy * 2.1 + wp.z) * 0.4;
	float up = smoothstep(0.35, 0.8, n.y);
	float foot = 1.0 - smoothstep(0.0, 1.2 + nz * 1.6, wp.y - ground);
	// moss: on top faces, up from the ground, and in drifts down the faces
	float drift = smoothstep(0.66, 0.82, vn(vec2((wp.x + wp.z) * 0.35, wp.y * 0.25))) * (1.0 - up);
	float m = clamp(max(max(up * smoothstep(0.3, 0.6, nz + 0.15), foot * smoothstep(0.35, 0.65, nz)), drift), 0.0, 1.0) * moss;
	vec3 mc = tri(moss_d, wp / 1.5, n) * vec3(0.55, 0.78, 0.36);
	col = mix(col, mc, m);
	float streak = smoothstep(0.62, 0.9, vn(vec2((wp.x + wp.z) * 1.3, wp.y * 0.08))) * (1.0 - up);
	col *= 1.0 - 0.35 * streak;
	ALBEDO = col;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), m * 0.6);
	NORMAL_MAP_DEPTH = 1.4;
	ROUGHNESS = mix(0.85, 0.95, m);
}
"""

## a monolith's face: weathered stone, glyphs cut into it glowing cyan (reference 06), a soft pulse
const GLYPH := """
shader_type spatial;
uniform sampler2D stone_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(0.1, 0.85, 1.0);
uniform float seed = 0.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.6, w, length(pa - ba * h));
}
void fragment() {
	vec3 n = normalize(ln);
	vec2 uv = abs(n.x) > abs(n.z) ? lp.zy : lp.xy;
	vec3 col = texture(stone_d, wp.xy / 2.2 + wp.z * 0.3).rgb * vec3(0.55, 0.56, 0.54);
	// glyphs: a column of carved signs on the two broad faces, each built from strokes chosen by a hash
	float g = 0.0;
	if (abs(n.y) < 0.5) {
		vec2 cell = vec2(0.0, floor(uv.y / 0.55));
		vec2 f = vec2(uv.x / 0.42, fract(uv.y / 0.55)) ;
		float k = h21(cell + seed);
		if (abs(uv.x) < 0.36 && uv.y > -1.6 && uv.y < 1.9) {
			vec2 q = vec2(uv.x / 0.3, (f.y - 0.5) * 1.6);
			g += line(q, vec2(-0.7, 0.0), vec2(0.7, 0.0), 0.12) * step(0.3, k);
			g += line(q, vec2(0.0, -0.7), vec2(0.0, 0.7), 0.12) * step(0.5, fract(k * 7.0));
			g += line(q, vec2(-0.6, -0.6), vec2(0.6, 0.6), 0.1) * step(0.6, fract(k * 13.0));
			g += line(q, vec2(-0.6, 0.6), vec2(0.6, -0.6), 0.1) * step(0.7, fract(k * 17.0));
			g += (1.0 - smoothstep(0.3, 0.38, abs(length(q) - 0.45))) * step(0.55, fract(k * 23.0));
		}
	}
	g = clamp(g, 0.0, 1.0);
	float pulse = 0.75 + 0.25 * sin(TIME * 1.3 + seed * 5.0);
	ALBEDO = mix(col, glow * 0.15, g);
	NORMAL_MAP = texture(stone_n, wp.xy / 2.2).rgb;
	ROUGHNESS = 0.9;
	EMISSION = glow * g * 0.9 * pulse;   // kept under the tonemapper's white point so the glyphs stay cyan
}
"""

## the forest floor: leaf litter and soil, grass in the sunnier spots, mud near the water, dirt paths worn through it,
## flagstone floors (the temples, round the footbridge); holes where the stream and the chasm are
const FLOOR := """
shader_type spatial;
uniform sampler2D litter_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flag_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flag_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 floors[6];
uniform int floor_count = 0;
uniform vec4 paths[8];
uniform int path_count = 0;
uniform float stream_half = 3.0;
uniform float chasm_x = -52.5;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float box(vec2 p, vec4 r) { vec2 c = (r.xy + r.zw) * 0.5; vec2 hs = abs(r.zw - r.xy) * 0.5; vec2 d = abs(p - c) - hs; return max(d.x, d.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	if (abs(p.y) < stream_half && p.x > chasm_x) { discard; }
	if (p.x < chasm_x && p.x > chasm_x - 44.0 + sin(p.y * 0.07) * 6.0) { discard; }
	float n = vn(p * 0.09) * 0.55 + vn(p * 0.45) * 0.3 + vn(p * 1.9) * 0.15;
	vec3 litter = texture(litter_d, p / 3.0).rgb;
	vec3 nm = texture(litter_n, p / 3.0).rgb;
	float grass = smoothstep(0.55, 0.75, vn(p * 0.05 + 7.0) * 0.7 + vn(p * 0.6) * 0.3);
	vec3 col = mix(litter * vec3(0.9, 0.88, 0.8), litter * vec3(0.55, 0.85, 0.35) + vec3(0.02, 0.05, 0.0), grass);
	float bank = (1.0 - smoothstep(stream_half, stream_half + 2.5 + n * 1.5, abs(p.y))) * step(chasm_x, p.x);
	col = mix(col, texture(mud_d, p / 2.5).rgb * 0.75, bank);
	nm = mix(nm, texture(mud_n, p / 2.5).rgb, bank);
	float rough = mix(0.92, 0.55, bank);
	for (int i = 0; i < path_count; i++) {
		float d = seg(p, paths[i].xy, paths[i].zw) + (vn(p * 0.8) - 0.5) * 0.9;
		col = mix(col, texture(path_d, p / 2.0).rgb * vec3(0.72, 0.64, 0.54), (1.0 - smoothstep(0.9, 1.6, d)) * 0.85);
	}
	for (int i = 0; i < floor_count; i++) {
		float d = box(p, floors[i]) + (vn(p * 1.3) - 0.5) * 1.2;
		if (d < 0.0) {
			vec3 f = texture(flag_d, p / 2.5).rgb * vec3(0.72, 0.7, 0.64);
			f = mix(f, f * vec3(0.6, 0.8, 0.45), smoothstep(0.5, 0.8, vn(p * 0.7 + 3.0)) * 0.6);
			float k = smoothstep(0.0, -0.6, d);
			col = mix(col, f, k);
			nm = mix(nm, texture(flag_n, p / 2.5).rgb, k);
			rough = 0.85;
		}
	}
	ALBEDO = col * (0.86 + 0.28 * n);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = rough;
}
"""

## the stream: clear and shallow, the sky in it at a glance, ripples moving west to the falls, foam at the banks
const WATER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 deep : source_color = vec3(0.07, 0.13, 0.12);
uniform vec3 sky : source_color = vec3(0.55, 0.66, 0.76);
uniform float half_w = 3.0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec2 flow = vec2(-TIME * 1.1, 0.0);
	float r1 = vn(p * vec2(0.6, 1.4) - flow * 0.6);
	float r2 = vn(p * vec2(1.7, 3.1) - flow * 1.3 + 5.0);
	vec3 N = normalize(vec3((r1 - 0.5) * 0.35, 1.0, (r2 - 0.5) * 0.35));
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 5.0);
	float edge = smoothstep(half_w - 0.6, half_w, abs(p.y));
	float lip = smoothstep(-44.0, -51.5, p.x);   // faster and whiter towards the falls
	float foam = clamp(smoothstep(0.62, 0.8, r1 * 0.6 + r2 * 0.4) * 0.5 + edge * smoothstep(0.4, 0.7, r2) + lip * 0.6 * r2, 0.0, 1.0);
	vec3 col = mix(deep, sky, fres);
	ALBEDO = mix(col, vec3(0.86, 0.9, 0.88), foam * 0.7);
	ALPHA = clamp(0.35 + fres * 0.55 + foam * 0.5, 0.0, 0.95);
	ROUGHNESS = mix(0.04, 0.6, foam);
	SPECULAR = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
"""

## falling water: streaks pouring down, a white churn lower down where it breaks into mist
const FALL := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform float fade_low = 0.75;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float s = vn(vec2(uv.x * 30.0, uv.y * 3.0 - TIME * 2.6)) * 0.6 + vn(vec2(uv.x * 70.0, uv.y * 8.0 - TIME * 4.0)) * 0.4;
	vec3 c = mix(vec3(0.62, 0.7, 0.72), vec3(0.95, 0.97, 0.97), smoothstep(0.35, 0.8, s));
	float a = clamp(0.5 + 0.45 * s, 0.0, 0.92) * smoothstep(0.0, 0.1, uv.x) * smoothstep(1.0, 0.9, uv.x);
	a *= 1.0 - smoothstep(fade_low, 1.0, uv.y) * 0.85;   // dissolving into the mist below
	ALBEDO = c * 0.95;
	ALPHA = a;
}
"""

## mist rising off the falls and hanging in the chasm: soft noise cards
const MIST := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform float strength = 0.5;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float n = vn(uv * 4.0 + vec2(TIME * 0.05, -TIME * 0.08)) * 0.6 + vn(uv * 9.0 - TIME * 0.1) * 0.4;
	float r = 1.0 - smoothstep(0.2, 0.5, length(uv - 0.5));
	ALBEDO = vec3(0.86, 0.9, 0.9);
	ALPHA = r * n * strength;
}
"""

## hanging vines: strands of leaves down a face, cut out, swaying a little
const VINE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seed = 0.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	float sway = sin(TIME * 1.1 + VERTEX.x * 0.7 + seed) * 0.06 * (1.0 - UV.y);
	VERTEX.z += sway;
}
void fragment() {
	vec2 uv = UV;
	float strands = 11.0;
	float i = floor(uv.x * strands);
	float fx = fract(uv.x * strands) - 0.5;
	float len = 0.35 + 0.65 * h21(vec2(i, seed));       // how far down this strand hangs
	float wob = sin(uv.y * 9.0 + i) * 0.12;
	float leaf = 1.0 - smoothstep(0.12, 0.34, abs(fx + wob) - 0.08 * sin(uv.y * 60.0 + i * 3.0));
	float a = leaf * step(uv.y, len) * step(0.25, h21(vec2(i, seed + 1.0)));
	if (a < 0.5) { discard; }
	vec3 c = texture(leaf_d, uv * vec2(3.0, 6.0)).rgb * vec3(0.45, 0.72, 0.3);
	ALBEDO = c * (0.7 + 0.3 * h21(vec2(i, floor(uv.y * 30.0))));
	ROUGHNESS = 0.8;
}
"""

static var _stone_cache: ShaderMaterial

static func _shader_mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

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

static func _set_tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	if ResourceLoader.exists(dir + "_diff.jpg"):
		m.set_shader_parameter(slot + "_d", load(dir + "_diff.jpg"))
	if ResourceLoader.exists(dir + "_nor.jpg"):
		m.set_shader_parameter(slot + "_n", load(dir + "_nor.jpg"))

static func stone(tint := Color(0.74, 0.73, 0.68), moss := 1.0) -> ShaderMaterial:
	var m := _shader_mat(STONE)
	_set_tex(m, "stone", "rock_wall_08")
	if ResourceLoader.exists("res://textures/pbr/forest_ground_04_diff.jpg"):
		m.set_shader_parameter("moss_d", load("res://textures/pbr/forest_ground_04_diff.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("moss", moss)
	return m

static func _stone() -> ShaderMaterial:
	if _stone_cache == null:
		_stone_cache = stone()
	return _stone_cache

static func _vine_mat(seed: float) -> ShaderMaterial:
	var m := _shader_mat(VINE)
	if ResourceLoader.exists("res://textures/pbr/forest_ground_04_diff.jpg"):
		m.set_shader_parameter("leaf_d", load("res://textures/pbr/forest_ground_04_diff.jpg"))
	m.set_shader_parameter("seed", seed)
	return m

# ------------------------------------------------------------------------------------------- arena_view's questions

static func block_material(roof_id: String) -> Material:
	for g in ["glade", "stream", "footbridge"]:
		if roof_id.begins_with(g):
			return null
	return _stone()

static func ledge_material(_b: AABB, _concrete: Material) -> Material:
	return _stone()

static func ramp_material() -> Material:
	return _stone()

static func cover_overrides(mats: Dictionary) -> void:
	mats.pillar = _stone()
	mats.wall = _stone()

const DRAWN := ["tree", "rock", "log", "arch", "monolith", "pillar"]

static func has_model(kind: String) -> bool:
	return DRAWN.has(kind)

static func draw_cover(holder: Node3D, kind: String, size: Vector3, centre: Vector3) -> bool:
	var foot := centre - Vector3(0, size.y * 0.5, 0)
	var seed := absf(sin(centre.x * 12.9898 + centre.z * 78.233)) * 43758.5453
	seed -= floorf(seed)
	match kind:
		"tree":
			var lods := Flora.tree_lods("broadleaf", size.y * 2.0)
			if lods.is_empty():
				return false
			var mi := MeshInstance3D.new()
			mi.mesh = lods[0][0]
			holder.add_child(mi)
			mi.global_position = foot
			mi.rotation.y = seed * TAU
			return true
		"rock":
			if not ResourceLoader.exists("res://models/foliage/boulder.glb"):
				return false
			return _fit(holder, "res://models/foliage/boulder.glb", size * Vector3(1.15, 1.1, 1.15), foot, seed * TAU) != null
		"log":
			var bark := Materials.pbr("bark_willow_02", Color(0.75, 0.72, 0.66), 1.5) if Materials.has("bark_willow_02") else _flat(Color(0.3, 0.24, 0.18))
			var along_x := size.x >= size.z
			var r := minf(size.y, minf(size.x, size.z)) * 0.55
			var cm := CylinderMesh.new()
			cm.top_radius = r * 0.9
			cm.bottom_radius = r
			cm.height = maxf(size.x, size.z)
			cm.radial_segments = 14
			var lg := _part(holder, cm, bark, foot + Vector3(0, r, 0))
			lg.rotation = Vector3(0, 0, PI * 0.5) if along_x else Vector3(PI * 0.5, 0, 0)
			var mm := BoxMesh.new()
			mm.size = Vector3(cm.height * 0.85, 0.08, r * 1.1) if along_x else Vector3(r * 1.1, 0.08, cm.height * 0.85)
			_part(holder, mm, Materials.pbr("forest_ground_04", Color(0.6, 0.8, 0.4), 1.0) if Materials.has("forest_ground_04") else _flat(Color(0.2, 0.3, 0.1)), foot + Vector3(0, r * 1.92, 0))
			return true
		"arch":
			# one pier of a great arch: squared stone blocks in courses, a moulded cap; the span between the two piers
			# is drawn by _arches (it is overhead, nothing to stand on)
			var st := _stone()
			var courses := int(size.y / 0.9)
			for i in courses:
				var bm := BoxMesh.new()
				var inset := 0.0 if i % 2 == 0 else 0.06
				bm.size = Vector3(size.x - inset, size.y / courses - 0.02, size.z - inset)
				_part(holder, bm, st, foot + Vector3(0, (i + 0.5) * size.y / courses, 0))
			var cap := BoxMesh.new()
			cap.size = Vector3(size.x + 0.4, 0.4, size.z + 0.4)
			_part(holder, cap, st, foot + Vector3(0, size.y - 0.2, 0))
			return true
		"monolith":
			# a weathered standing stone, taller than it is wide, tapering, glyphs glowing down its broad faces
			var gm := _shader_mat(GLYPH)
			_set_tex(gm, "stone", "rock_wall_08")
			gm.set_shader_parameter("seed", seed * 10.0)
			var pm := PrismMesh.new()
			pm.left_to_right = 0.5
			var body := CylinderMesh.new()
			body.top_radius = size.x * 0.32
			body.bottom_radius = size.x * 0.5
			body.height = size.y
			body.radial_segments = 4
			var mo := _part(holder, body, gm, foot + Vector3(0, size.y * 0.5, 0))
			mo.rotation.y = PI * 0.25
			var tip := CylinderMesh.new()
			tip.top_radius = 0.02
			tip.bottom_radius = size.x * 0.32
			tip.height = size.x * 0.6
			tip.radial_segments = 4
			var tp := _part(holder, tip, _stone(), foot + Vector3(0, size.y + size.x * 0.3, 0))
			tp.rotation.y = PI * 0.25
			var light := OmniLight3D.new()
			light.light_color = Color(0.3, 0.9, 1.0)
			light.light_energy = 0.8
			light.omni_range = 5.0
			holder.add_child(light)
			light.global_position = foot + Vector3(0, size.y * 0.5, 0)
			return true
		"pillar":
			var st2 := _stone()
			var base := BoxMesh.new()
			base.size = Vector3(size.x * 1.25, 0.4, size.z * 1.25)
			_part(holder, base, st2, foot + Vector3(0, 0.2, 0))
			var drums := maxi(1, int((size.y - 0.4) / 0.9))
			for i in drums:
				var dm := CylinderMesh.new()
				dm.top_radius = size.x * 0.46
				dm.bottom_radius = size.x * 0.48
				dm.height = (size.y - 0.4) / drums - 0.03
				dm.radial_segments = 16
				var d := _part(holder, dm, st2, foot + Vector3(0, 0.4 + (i + 0.5) * (size.y - 0.4) / drums, 0))
				d.rotation.y = i * 0.7
			return true
	return false

static func _part(holder: Node3D, mesh: Mesh, m: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	holder.add_child(mi)
	mi.global_position = at
	return mi

static func _fit(holder: Node3D, path: String, size: Vector3, at: Vector3, yaw: float) -> Node3D:
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var model := ps.instantiate() as Node3D
	var pivot := Node3D.new()
	holder.add_child(pivot)
	pivot.add_child(model)
	var bb := _aabb(model)
	var k := Vector3(size.x / maxf(bb.size.x, 0.01), size.y / maxf(bb.size.y, 0.01), size.z / maxf(bb.size.z, 0.01))
	var s := minf(k.y, minf(k.x, k.z) * 1.15)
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
	_ground(world, y0)
	_stream(world, y0)
	_chasm(world, y0)
	_arches(arena, world, y0)
	_vines(arena, world, y0)
	_forest(world, y0)
	_sun_shafts(world, y0)

static func _box(world: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	world.add_child(mi)
	return mi

static func _ground(world: Node3D, y0: float) -> void:
	var m := _shader_mat(FLOOR)
	_set_tex(m, "litter", "forest_ground_04")
	_set_tex(m, "mud", "brown_mud_leaves_01")
	_set_tex(m, "flag", "rock_wall_08")
	if ResourceLoader.exists("res://textures/pbr/rocky_trail_diff.jpg"):
		m.set_shader_parameter("path_d", load("res://textures/pbr/rocky_trail_diff.jpg"))
	m.set_shader_parameter("floors", PackedVector4Array([Vector4(12, 14, 32, 32), Vector4(-32, -32, -12, -14), Vector4(-10, 3, 10, 16), Vector4(-10, -16, 10, -3), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	m.set_shader_parameter("floor_count", 4)
	var half := [Vector4(0, 42, 0, 16), Vector4(-16, 41, -30, 10), Vector4(-30, 10, -20, 4), Vector4(16, 33, 21, 22)]
	var all: Array = []
	for q: Vector4 in half:
		all.append(q)
		all.append(Vector4(-q.x, -q.y, -q.z, -q.w))
	m.set_shader_parameter("paths", PackedVector4Array(all))
	m.set_shader_parameter("path_count", all.size())
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(0, y0 + 0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

static func _stream(world: Node3D, y0: float) -> void:
	var bed := Materials.pbr("gravel_concrete", Color(0.55, 0.52, 0.45), 1.5) if Materials.has("gravel_concrete") else _flat(Color(0.3, 0.28, 0.24))
	_box(world, Vector3(700, 0.2, 6.0), Vector3(300, y0 - 0.58, 0), bed).position.x = 350.0 - 52.0
	var bank := Materials.pbr("brown_mud_leaves_01", Color(0.6, 0.55, 0.45), 2.0) if Materials.has("brown_mud_leaves_01") else _flat(Color(0.25, 0.2, 0.14))
	for s: float in [1.0, -1.0]:
		var bk := _box(world, Vector3(700, 0.6, 0.9), Vector3(350.0 - 52.0, y0 - 0.28, s * 3.1), bank)
		bk.rotation.x = s * -0.55
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(700, 6.4)
	water.mesh = wm
	water.material_override = _shader_mat(WATER)
	water.position = Vector3(350.0 - 52.0, y0 - 0.18, 0)
	world.add_child(water)
	if ResourceLoader.exists("res://models/foliage/rocks.glb"):
		for x in [-44.0, -31.0, -17.0, 11.0, 23.0, 38.0]:
			var h := Node3D.new()
			world.add_child(h)
			_fit(h, "res://models/foliage/rocks.glb", Vector3(1.6, 0.5, 1.2), Vector3(x, y0 - 0.5, fmod(absf(x) * 0.37, 3.0) - 1.5), x)

## the chasm off the west edge (reference 06): sheer mossy cliffs dropping into mist, the stream pouring over the lip,
## more falls off the far cliff, monoliths standing on the far side and pinnacles of rock rising out of the gorge
static func _chasm(world: Node3D, y0: float) -> void:
	# natural rock, not masonry: the canyon's strata shader in grey-green stone (a cut-stone scan read as a brick wall)
	var cliff := load("res://scripts/killbox/canyon_dress.gd").sandstone(0.0, 1.4) as ShaderMaterial
	cliff.set_shader_parameter("band_a", Color(0.24, 0.25, 0.22))
	cliff.set_shader_parameter("band_b", Color(0.3, 0.31, 0.27))
	cliff.set_shader_parameter("band_c", Color(0.2, 0.22, 0.19))
	# the near cliff face under the map's west edge, and the far cliff with its plateau
	_box(world, Vector3(4, 90, 600), Vector3(-54.5, y0 - 45.0, 0), cliff)
	_box(world, Vector3(40, 110, 600), Vector3(-118, y0 - 45.0, 0), cliff)
	# pinnacles in the gorge
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in 9:
		var z := rng.randf_range(-120.0, 120.0)
		var x := rng.randf_range(-92.0, -64.0)
		var h := rng.randf_range(40.0, 75.0)
		var w := rng.randf_range(5.0, 11.0)
		_box(world, Vector3(w, h, w * rng.randf_range(0.7, 1.2)), Vector3(x, y0 - 60.0 + h * 0.5, z), cliff).rotation.y = rng.randf() * TAU
	# the falls: the stream over the lip, and three off the far cliff
	var falls := [[Vector3(-56.8, y0 - 17.5, 0), Vector2(6.0, 36.0), PI * 0.5], [Vector3(-97.8, y0 - 6.0, -34), Vector2(9.0, 50.0), -PI * 0.5], [Vector3(-97.8, y0 - 10.0, 22), Vector2(6.0, 44.0), -PI * 0.5], [Vector3(-97.8, y0 - 4.0, 70), Vector2(12.0, 54.0), -PI * 0.5]]
	for f: Array in falls:
		var q := QuadMesh.new()
		q.size = f[1]
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = _shader_mat(FALL)
		mi.position = f[0]
		mi.rotation.y = f[2]
		world.add_child(mi)
	# mist hanging in the gorge and boiling off the falls' feet
	for j in 14:
		var mq := QuadMesh.new()
		mq.size = Vector2(rng.randf_range(30.0, 60.0), rng.randf_range(14.0, 26.0))
		var mm := MeshInstance3D.new()
		mm.mesh = mq
		var mat := _shader_mat(MIST)
		mat.set_shader_parameter("strength", rng.randf_range(0.35, 0.6))
		mm.material_override = mat
		mm.position = Vector3(rng.randf_range(-95.0, -60.0), y0 - rng.randf_range(18.0, 34.0), rng.randf_range(-110.0, 110.0))
		mm.rotation.y = PI * 0.5 + rng.randf_range(-0.4, 0.4)
		world.add_child(mm)
	# the far plateau: monoliths with glowing glyphs and a broken arch against the sky
	for k in 5:
		var holder := Node3D.new()
		world.add_child(holder)
		var h2 := rng.randf_range(12.0, 24.0)
		draw_cover(holder, "monolith", Vector3(h2 * 0.28, h2, h2 * 0.28), Vector3(-108.0 + rng.randf_range(-6.0, 6.0), y0 + 10.0 + h2 * 0.5, -60.0 + k * 30.0))
	var arch_h := Node3D.new()
	world.add_child(arch_h)
	_arch_span(arch_h, Vector3(-110, y0 + 10.0, 8), 18.0, 22.0, 3.0, true)

## the great arch over the courtyard approach: a semicircle of voussoirs spanning the two piers, a keystone, moss, vines
static func _arches(arena: RefCounted, world: Node3D, y0: float) -> void:
	var piers: Array = []
	for c in arena.def.cover:
		if String(c.kind) == "arch":
			piers.append(c)
	var used := {}
	for i in piers.size():
		for j in range(i + 1, piers.size()):
			if used.has(i) or used.has(j):
				continue
			var a = piers[i]
			var b = piers[j]
			if absf(float(a.z) - float(b.z)) < 0.5 and absf(float(a.x) - float(b.x)) < 16.0:
				used[i] = true
				used[j] = true
				var top: float = arena.surface_at(float(a.x), float(a.z)) + float(a.h)
				var holder := Node3D.new()
				world.add_child(holder)
				var mid := Vector3((float(a.x) + float(b.x)) * 0.5, top, float(a.z))
				_arch_span(holder, mid, absf(float(a.x) - float(b.x)), 0.0, float(a.d), false)

## a stone arch: voussoirs round a half circle of span `span` springing at `at` (its centre on the springing line); a
## free-standing arch (`piers`) also gets its two piers `pier_h` tall under it
static func _arch_span(holder: Node3D, at: Vector3, span: float, pier_h: float, depth: float, piers: bool) -> void:
	var st := _stone()
	var r := span * 0.5
	var thick := maxf(1.0, span * 0.1)
	var base := at
	if piers:
		for s: float in [-1.0, 1.0]:
			var pm := BoxMesh.new()
			pm.size = Vector3(thick * 1.3, pier_h, depth)
			_part(holder, pm, st, at + Vector3(s * r, pier_h * 0.5, 0))
		base = at + Vector3(0, pier_h, 0)
	var n := 13
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var am := (a0 + a1) * 0.5
		var seg_len := 2.0 * (r + thick * 0.5) * sin(PI / n * 0.5) + 0.04
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_len, thick, depth)
		var pos := base + Vector3(cos(am) * (r + thick * 0.5), sin(am) * (r + thick * 0.5), 0)
		var v := _part(holder, bm, st, pos)
		v.rotation.z = am - PI * 0.5
	# spandrels squared off above the ring, and the keystone
	var sp := BoxMesh.new()
	sp.size = Vector3(span + thick * 2.0, thick * 0.9, depth * 1.05)
	_part(holder, sp, st, base + Vector3(0, r + thick * 1.35, 0))
	var key := BoxMesh.new()
	key.size = Vector3(thick * 0.8, thick * 1.5, depth * 1.12)
	_part(holder, key, st, base + Vector3(0, r + thick * 0.6, 0))
	# vines hanging off the span
	for k in 3:
		var q := QuadMesh.new()
		q.size = Vector2(span * 0.3, r * 0.9 + 1.5)
		var vm := MeshInstance3D.new()
		vm.mesh = q
		vm.material_override = _vine_mat(float(k) * 3.1 + at.x)
		holder.add_child(vm)
		vm.global_position = base + Vector3((k - 1) * span * 0.32, r + thick * 0.4 - q.size.y * 0.5, depth * 0.52 * (1.0 if k % 2 == 0 else -1.0))

## vines down the tall stone faces (the temple walls, the Waterfall Path's face), a curtain every few metres
static func _vines(arena: RefCounted, world: Node3D, y0: float) -> void:
	var k := 0
	for l in arena.def.ledges:
		var h := float(l.top) - float(l.base)
		if h < 3.5:
			continue
		var a := Vector3(float(l.ax), 0, float(l.az))
		var b := Vector3(float(l.bx), 0, float(l.bz))
		var len := a.distance_to(b)
		var along := (b - a).normalized()
		var nrm := Vector3(-along.z, 0, along.x)
		var n := int(len / 5.0)
		for i in n:
			k += 1
			if k % 3 == 2:
				continue
			for side: float in [1.0, -1.0]:
				var q := QuadMesh.new()
				q.size = Vector2(2.4, h * 0.8)
				var vm := MeshInstance3D.new()
				vm.mesh = q
				vm.material_override = _vine_mat(float(k) * 1.7 + side)
				world.add_child(vm)
				var p := a.lerp(b, (i + 0.5) / n) + nrm * side * 0.2 + Vector3(0, float(l.top) - q.size.y * 0.5, 0)
				vm.global_transform = Transform3D(Basis(Vector3.UP, atan2(nrm.x * side, nrm.z * side)), p)

## dense forest all round past the ruin's edge (not over the chasm): full trees in the first rows, leaf cards beyond
static func _forest(world: Node3D, y0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	var kinds := ["broadleaf", "broadleaf", "birch", "conifer"]
	var near: Dictionary = {}
	var far: Dictionary = {}
	for k: String in kinds:
		near[k] = []
		far[k] = []
	for i in 900:
		var x := rng.randf_range(-260.0, 260.0)
		var z := rng.randf_range(-260.0, 260.0)
		var d := maxf(absf(x) - 56.0, absf(z) - 48.0)
		if d < 1.5:
			continue
		if x < -52.0 and x > -100.0:
			continue   # the chasm
		if absf(z) < 6.0 and x > 50.0 and x < 75.0:
			continue
		var kind: String = kinds[rng.randi() % kinds.size()]
		var h := rng.randf_range(14.0, 24.0)
		var y := y0 + (10.0 if x < -98.0 else 0.0)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * (h / 18.0)), Vector3(x, y, z))
		if d < 30.0:
			(near[kind] as Array).append(xf)
		else:
			(far[kind] as Array).append(xf)
	for k2: String in kinds:
		var lods := Flora.tree_lods(k2, 18.0)
		if lods.is_empty():
			continue
		_mm(world, lods[0][0], near[k2])
		_mm(world, lods[1][0], far[k2])
	# the far plateau's top: a second ground out there, 10 m up
	var top := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 600)
	top.mesh = pm
	top.material_override = Materials.pbr("forest_ground_04", Color(0.7, 0.8, 0.6), 4.0) if Materials.has("forest_ground_04") else _flat(Color(0.2, 0.25, 0.12))
	top.position = Vector3(-98.0 - 200.0, y0 + 10.0, 0)
	world.add_child(top)

static func _mm(world: Node3D, mesh: Mesh, xfs: Array) -> void:
	if xfs.is_empty() or mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	world.add_child(mi)

static func _sun_shafts(world: Node3D, y0: float) -> void:
	var Look := load("res://scripts/killbox/arena_look.gd")
	for p in [Vector3(-26, y0, 18), Vector3(8, y0, 24), Vector3(26, y0, -18), Vector3(-8, y0, -24), Vector3(-60, y0 - 20.0, 0), Vector3(-75, y0 - 20.0, 40)]:
		Look._beam(world, p, 40.0, 2.5, 6.0, Color(1.0, 0.92, 0.72), 0.06, Vector3(-0.3, 0, 0.2), false)
