extends RefCounted
## Frost Spire dressed as an arctic research complex (the map's card on docs/reference/pvp-arena-series.png: white-clad
## research buildings with lit windows, a great satellite dish, snowy supply crates, ice tunnels, blizzards, a wall of
## snowy mountains). Realistic, CoD-grade (owner, Dec 5). Looks only: the arena's roofs, ledges and cover stay the solids;
## the lab's roof and the tunnel's ice ceiling are overhead, out of reach, nothing to stand on.

const Materials := preload("res://scripts/city/materials.gd")

## the snowfield: a snow scan with wind ridges (sastrugi), blue in the hollows, packed tracks, concrete pads dusted over,
## the frozen lake (dark clear ice with cracks and drifted edges)
const SNOW := """
shader_type spatial;
uniform sampler2D snow_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pad_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 pads[6];
uniform int pad_count = 0;
uniform vec4 tracks[6];
uniform int track_count = 0;
uniform float lake_r = 12.0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float box(vec2 p, vec4 r) { vec2 c = (r.xy + r.zw) * 0.5; vec2 hs = abs(r.zw - r.xy) * 0.5; vec2 d = abs(p - c) - hs; return max(d.x, d.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float n = vn(p * 0.07) * 0.5 + vn(p * 0.4) * 0.3 + vn(p * 2.2) * 0.2;
	// wind ridges running one way, the snow bluer in their lee
	float ridge = sin(p.x * 0.9 + p.y * 0.35 + vn(p * 0.2) * 6.0) * 0.5 + 0.5;
	vec3 sn = texture(snow_d, p / 4.0).rgb;
	vec3 col = sn * mix(vec3(0.78, 0.84, 0.95), vec3(1.0, 1.0, 1.02), ridge * 0.5 + n * 0.5);
	vec3 nm = texture(snow_n, p / 4.0).rgb;
	nm.xy += vec2(cos(p.x * 0.9 + p.y * 0.35) * 0.08, 0.0);
	float rough = 0.75;
	// packed tracks: trodden greyer, boot and tyre marks
	for (int i = 0; i < track_count; i++) {
		float d = seg(p, tracks[i].xy, tracks[i].zw) + (vn(p * 0.9) - 0.5) * 0.8;
		float t = 1.0 - smoothstep(1.0, 1.8, d);
		col = mix(col, col * vec3(0.8, 0.82, 0.86), t * 0.8);
		rough = mix(rough, 0.55, t);
	}
	// concrete pads round the buildings, swept but dusted, snow banked at the edges
	for (int i = 0; i < pad_count; i++) {
		float d = box(p, pads[i]);
		float on = 1.0 - smoothstep(-0.6, 0.2, d + (vn(p * 1.4) - 0.5) * 0.8);
		vec3 c = texture(pad_d, p / 3.0).rgb * vec3(0.78, 0.8, 0.84);
		c = mix(c, vec3(0.92, 0.94, 0.98), smoothstep(0.45, 0.8, vn(p * 0.6)) * (i < 2 ? 0.0 : 0.7));   // the first two pads are the labs' floors: indoors, clean
		col = mix(col, c, on);
		rough = mix(rough, 0.8, on);
	}
	// the frozen lake: dark, clear, glossy ice with white cracks, snow drifted onto its rim
	float r = length(p) + (vn(p * 0.3) - 0.5) * 2.5;
	float lake = 1.0 - smoothstep(lake_r - 1.5, lake_r, r);
	if (lake > 0.0) {
		vec2 cp = p * 0.5;
		// fine cracks, not contour lines: thin, broken up, only in places
		float crack = (1.0 - smoothstep(0.0, 0.012, abs(vn(cp * 1.7) - 0.5))) * smoothstep(0.55, 0.75, vn(cp * 0.6 + 11.0));
		vec3 ice = mix(vec3(0.1, 0.2, 0.28), vec3(0.32, 0.48, 0.58), vn(p * 0.25));
		ice = mix(ice, vec3(0.85, 0.92, 0.98), crack * 0.45);
		ice = mix(ice, vec3(0.9, 0.93, 0.98), smoothstep(0.55, 0.85, vn(p * 0.5 + 3.0)) * 0.5);
		col = mix(col, ice, lake);
		rough = mix(rough, 0.08, lake);
		nm = mix(nm, vec3(0.5, 0.5, 1.0), lake);
	}
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
}
"""

## the research buildings' walls: profiled white cladding (a metal sheet scan), a concrete plinth, a band of windows lit
## warm from inside, snow lodged along the top and drifted against the foot
const CLAD := """
shader_type spatial;
uniform sampler2D clad_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clad_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.86, 0.88, 0.9);
uniform float ground = 20.0;
uniform float windows = 1.0;
uniform float top = 26.0;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	float u = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	float y = wp.y - ground;
	vec2 uv = vec2(u, wp.y) / 3.0;
	// the scan's shading only (it is a red sheet), painted the station's white
	float lum = dot(texture(clad_d, uv).rgb, vec3(0.3, 0.55, 0.15));
	vec3 col = tint * (0.55 + 0.9 * lum);
	vec3 nm = texture(clad_n, uv).rgb;
	float rough = 0.55;
	float metal = 0.3;
	vec3 em = vec3(0.0);
	// the plinth
	if (y < 0.7) {
		col = texture(base_d, uv * 1.5).rgb * vec3(0.6, 0.6, 0.62);
		metal = 0.0;
		rough = 0.9;
	}
	// a band of windows every 3 m, lit warm or dark, mullions between
	if (windows > 0.5 && abs(n.y) < 0.5) {
		float cell = floor(u / 3.0);
		float fx = fract(u / 3.0);
		float win = step(0.12, fx) * step(fx, 0.88) * step(1.3, y) * step(y, 2.6);
		float frame = step(0.09, fx) * step(fx, 0.91) * step(1.22, y) * step(y, 2.68) * (1.0 - win);
		float lit = step(0.35, h21(vec2(cell, floor(wp.x * 0.01 + wp.z * 0.013))));
		vec3 warm = vec3(1.0, 0.82, 0.58) * (0.6 + 0.4 * h21(vec2(cell, 3.0)));
		// daytime glass: dark, the cold sky sliding across it, a few rooms with their lights on
		vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
		float fres = 0.15 + 0.85 * pow(1.0 - abs(dot(V, n)), 3.0);
		col = mix(col, vec3(0.03, 0.04, 0.05), win);
		col = mix(col, vec3(0.2, 0.21, 0.23), frame);
		em += (vec3(0.42, 0.52, 0.62) * fres * 0.35 + warm * step(0.8, h21(vec2(cell, 9.0))) * 0.35) * win;
		rough = mix(rough, 0.05, win);
	}
	// snow lodged along the top, and drifted up the foot
	float lodge = smoothstep(top - 0.35, top - 0.05, wp.y) + smoothstep(0.6, 0.9, n.y);
	float drift = 1.0 - smoothstep(0.0, 0.5 + h21(vec2(floor(u * 0.5), 1.0)) * 0.5, y);
	col = mix(col, vec3(0.92, 0.95, 1.0), clamp(max(lodge, drift), 0.0, 1.0));
	ALBEDO = col;
	NORMAL_MAP = nm;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = em;
}
"""

## the tunnel's ice: blue-white, glassy, cracked, light coming through it
const ICE := """
shader_type spatial;
uniform vec3 deep : source_color = vec3(0.3, 0.55, 0.7);
uniform vec3 pale : source_color = vec3(0.82, 0.92, 0.98);
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = vec2(wp.x + wp.z, wp.y);
	float n = vn(p * 0.5) * 0.6 + vn(p * 2.0) * 0.4;
	float crack = 1.0 - smoothstep(0.0, 0.04, abs(vn(p * 0.8 + 5.0) - 0.5));
	vec3 col = mix(deep, pale, n);
	col = mix(col, vec3(1.0), crack * 0.5);
	ALBEDO = col * 0.7;
	ROUGHNESS = 0.12 + 0.2 * n;
	SPECULAR = 0.8;
	EMISSION = col * 0.18;   // daylight glowing through the ice
}
"""

## the mountains: snow on everything gentle, bare dark rock on the steep faces, the snow line wandering
const MOUNTAIN := """
shader_type spatial;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 rock = texture(rock_d, wp.xz / 40.0 + wp.y / 60.0).rgb * vec3(0.42, 0.43, 0.46);
	vec3 snow = texture(snow_d, wp.xz / 30.0).rgb * vec3(0.95, 0.97, 1.02);
	float slope = n.y + (vn(wp.xz * 0.02) - 0.5) * 0.25 + (vn(wp.xz * 0.15) - 0.5) * 0.1;
	float s = smoothstep(0.55, 0.7, slope);
	ALBEDO = mix(rock, snow, s);
	ROUGHNESS = mix(0.9, 0.7, s);
}
"""

static var _clad_cache: ShaderMaterial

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

static func _tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	if ResourceLoader.exists(dir + "_diff.jpg"):
		m.set_shader_parameter(slot + "_d", load(dir + "_diff.jpg"))
	if ResourceLoader.exists(dir + "_nor.jpg"):
		m.set_shader_parameter(slot + "_n", load(dir + "_nor.jpg"))

static func _clad(windows := true, top := 26.0) -> ShaderMaterial:
	var m := _shader_mat(CLAD)
	_tex(m, "clad", "box_profile_metal_sheet")
	if ResourceLoader.exists("res://textures/pbr/concrete_wall_008_diff.jpg"):
		m.set_shader_parameter("base_d", load("res://textures/pbr/concrete_wall_008_diff.jpg"))
	m.set_shader_parameter("windows", 1.0 if windows else 0.0)
	m.set_shader_parameter("top", top)
	return m

static func _snowcap() -> StandardMaterial3D:
	return _flat(Color(0.93, 0.96, 1.0), 0.7)

# ------------------------------------------------------------------------------------------- arena_view's questions

static func block_material(roof_id: String) -> Material:
	return null   # the snowfield is drawn by the snow shader; raised floors stand on walls

static func ledge_material(b: AABB, concrete: Material) -> Material:
	var x := absf(b.position.x + b.size.x * 0.5)
	if x > 43.0 and x < 51.0:
		return _shader_mat(ICE)   # the Ice Tunnel's walls
	if b.size.y < 2.0:
		return _flat(Color(0.22, 0.24, 0.26), 0.4, 0.8)   # the deck's rail
	if b.position.y + b.size.y < 25.0:
		return _clad(false, b.position.y + b.size.y)   # the deck's skirt: cladding, no windows
	if _clad_cache == null:
		_clad_cache = _clad(true, 26.0)
	return _clad_cache

static func ramp_material() -> Material:
	return Materials.pbr("metal_plate", Color(0.62, 0.64, 0.68), 1.5, 0.6, 0.7) if Materials.has("metal_plate") else _flat(Color(0.3, 0.3, 0.32), 0.5, 0.8)

static func cover_overrides(mats: Dictionary) -> void:
	# containers in faded research-station orange, barriers cast concrete
	mats.container = load("res://scripts/killbox/arena_look.gd").ribbed(Color(0.62, 0.3, 0.14))

const MODELS := {
	"crate": "res://models/military/ammo-crates.glb",
	"tank": "res://models/military/fuel-tank.glb",
	"barrier": "res://models/ph/concrete_road_barrier/concrete_road_barrier_1k.gltf",
	"rock": "res://models/foliage/boulder.glb",
}
const DRAWN := ["crate", "tank", "barrier", "rock", "console", "pillar", "dish"]

static func has_model(kind: String) -> bool:
	return DRAWN.has(kind)

static func draw_cover(holder: Node3D, kind: String, size: Vector3, centre: Vector3) -> bool:
	var foot := centre - Vector3(0, size.y * 0.5, 0)
	var seed := absf(sin(centre.x * 12.9898 + centre.z * 78.233)) * 43758.5453
	seed -= floorf(seed)
	match kind:
		"crate", "tank", "barrier":
			var path: String = MODELS[kind]
			if not ResourceLoader.exists(path):
				return false
			var long_x := size.x >= size.z
			if _fit(holder, path, size, foot, 0.0 if long_x else PI * 0.5) == null:
				return false
			# snow lying on a crate's lid (the barrier and the tank shed it)
			if kind == "crate":
				_part(holder, _box_mesh(Vector3(size.x * 0.85, 0.08, size.z * 0.85)), _snowcap(), foot + Vector3(0, size.y + 0.02, 0))
			return true
		"rock":
			# a drift over a boulder: the rock's shape, snow-white
			var p := _fit(holder, MODELS.rock, size * Vector3(1.2, 1.1, 1.2), foot, seed * TAU)
			if p == null:
				return false
			var snow := _shader_mat(MOUNTAIN)
			_tex(snow, "rock", "dark_rock")
			_tex(snow, "snow", "snow_02")
			for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = snow
			return true
		"console":
			# a lab bench: a steel desk, two monitors lit blue-white, a keyboard
			var desk := Materials.pbr("metal_plate", Color(0.75, 0.77, 0.8), 1.0, 0.5, 0.7) if Materials.has("metal_plate") else _flat(Color(0.5, 0.52, 0.55), 0.5, 0.7)
			_part(holder, _box_mesh(Vector3(size.x, 0.08, size.z)), desk, foot + Vector3(0, size.y - 0.04, 0))
			_part(holder, _box_mesh(Vector3(size.x * 0.96, size.y - 0.1, size.z * 0.9)), _flat(Color(0.35, 0.37, 0.4), 0.6, 0.4), foot + Vector3(0, (size.y - 0.1) * 0.5, 0))
			var along_x := size.x >= size.z
			for k in 2:
				var off := (k - 0.5) * 0.7
				var at := foot + Vector3(off if along_x else 0.0, size.y + 0.3, 0.0 if along_x else off)
				var scr := _part(holder, _box_mesh(Vector3(0.55, 0.36, 0.04) if along_x else Vector3(0.04, 0.36, 0.55)), _flat(Color(0.2, 0.42, 0.62), 0.2, 0.0, 0.9), at)
				scr.rotation.y = seed * 0.6 - 0.3
			return true
		"pillar":
			# the comms mast: a steel lattice tower, guy-wire anchors, red lamps, snow on its base
			var steel := _flat(Color(0.75, 0.2, 0.15), 0.5, 0.6)
			var h := size.y + 11.0
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var leg := _part(holder, _box_mesh(Vector3(0.12, h, 0.12)), steel, foot + Vector3(c.x * size.x * 0.4, h * 0.5, c.y * size.z * 0.4))
				leg.rotation = Vector3(-c.y * 0.02, 0, c.x * 0.02)
			var k2 := 0
			while k2 * 1.6 < h:
				_part(holder, _box_mesh(Vector3(size.x * 0.82, 0.08, 0.08)), steel, foot + Vector3(0, k2 * 1.6, size.z * 0.4))
				_part(holder, _box_mesh(Vector3(0.08, 0.08, size.z * 0.82)), steel, foot + Vector3(size.x * 0.4, k2 * 1.6, 0))
				k2 += 1
			_part(holder, _box_mesh(Vector3(size.x * 1.4, 0.5, size.z * 1.4)), Materials.pbr("concrete_wall_008", Color(0.7, 0.7, 0.72), 2.0) if Materials.has("concrete_wall_008") else _flat(Color(0.6, 0.6, 0.62)), foot + Vector3(0, 0.25, 0))
			for y in [h * 0.5, h]:
				_part(holder, _box_mesh(Vector3(0.25, 0.25, 0.25)), _flat(Color(1.0, 0.1, 0.05), 0.4, 0.0, 6.0), foot + Vector3(0, y + 0.2, 0))
			return true
		"dish":
			_dish(holder, foot, size)
			return true
	return false

## the great satellite dish on its pedestal: a concrete plinth, a steel yoke, the parabolic reflector tilted at the sky,
## its ribs behind, the feed horn on three struts, snow caught in the bowl
static func _dish(holder: Node3D, foot: Vector3, size: Vector3) -> void:
	var white := Materials.pbr("metal_plate_02", Color(0.92, 0.93, 0.95), 3.0, 0.5, 0.4) if Materials.has("metal_plate_02") else _flat(Color(0.88, 0.9, 0.92), 0.45, 0.4)
	var steel := _flat(Color(0.32, 0.34, 0.37), 0.45, 0.8)
	_part(holder, _box_mesh(Vector3(size.x, size.y, size.z)), Materials.pbr("concrete_wall_008", Color(0.75, 0.75, 0.78), 2.0) if Materials.has("concrete_wall_008") else _flat(Color(0.6, 0.6, 0.62)), foot + Vector3(0, size.y * 0.5, 0))
	var yoke_top := foot + Vector3(0, size.y + 3.0, 0)
	for s: float in [-1.0, 1.0]:
		_part(holder, _box_mesh(Vector3(0.35, 3.0, 0.6)), steel, foot + Vector3(s * 1.1, size.y + 1.5, 0))
	var pivot := Node3D.new()
	holder.add_child(pivot)
	pivot.global_position = yoke_top
	pivot.rotation = Vector3(-0.75, 2.4, 0)
	# the bowl: a flattened sphere cap turned to face up and out
	var bowl := SphereMesh.new()
	bowl.radius = 6.5
	bowl.height = 3.2
	bowl.is_hemisphere = true
	bowl.radial_segments = 48
	bowl.rings = 12
	var b := MeshInstance3D.new()
	b.mesh = bowl
	b.material_override = white
	pivot.add_child(b)
	b.rotation.x = PI
	b.position = Vector3(0, 3.2, 0)
	var rim := TorusMesh.new()
	rim.inner_radius = 6.3
	rim.outer_radius = 6.7
	rim.rings = 48
	var r := MeshInstance3D.new()
	r.mesh = rim
	r.material_override = white
	pivot.add_child(r)
	r.position = Vector3(0, 3.2, 0)
	# ribs behind the bowl (kept inside its silhouette)
	for k in 0:
		var a := k * TAU / 8.0
		var rib := MeshInstance3D.new()
		rib.mesh = _box_mesh(Vector3(0.15, 0.3, 6.2))
		rib.material_override = steel
		pivot.add_child(rib)
		rib.position = Vector3(cos(a) * 3.0, 1.6, sin(a) * 3.0)
		rib.rotation = Vector3(0.45, -a + PI * 0.5, 0)
	# the feed horn on three struts
	var horn := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.25
	hm.bottom_radius = 0.45
	hm.height = 1.2
	horn.mesh = hm
	horn.material_override = steel
	pivot.add_child(horn)
	horn.position = Vector3(0, 8.0, 0)
	for k in 3:
		var a2 := k * TAU / 3.0
		var st := MeshInstance3D.new()
		st.mesh = _box_mesh(Vector3(0.08, 6.0, 0.08))
		st.material_override = steel
		pivot.add_child(st)
		st.position = Vector3(cos(a2) * 2.6, 5.4, sin(a2) * 2.6)
		st.rotation = Vector3(sin(a2) * 0.42, 0, -cos(a2) * 0.42)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.2
	cm.bottom_radius = 2.2
	cm.height = 0.3
	cap.mesh = cm
	cap.material_override = _snowcap()
	pivot.add_child(cap)
	cap.position = Vector3(0, 0.7, 0)

static func _box_mesh(s: Vector3) -> BoxMesh:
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
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var model := ps.instantiate() as Node3D
	var pivot := Node3D.new()
	holder.add_child(pivot)
	pivot.add_child(model)
	var bb := _aabb(model)
	var turned := absf(sin(yaw)) > 0.5
	var sx := size.z if turned else size.x
	var sz := size.x if turned else size.z
	var s := minf(size.y / maxf(bb.size.y, 0.01), minf(sx / maxf(bb.size.x, 0.01), sz / maxf(bb.size.z, 0.01)) * 1.1)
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
	var world: Node3D = view.world
	var y0 := 20.0
	_ground(world, y0)
	_lab_roof(view, world, y0)
	_tunnel_ceiling(world, y0)
	_deck_top(world, y0)
	_mountains(world, y0)
	_outbuildings(view, world, y0)
	_snowfall(world, y0)

static func _ground(world: Node3D, y0: float) -> void:
	var m := _shader_mat(SNOW)
	_tex(m, "snow", "snow_02")
	if ResourceLoader.exists("res://textures/pbr/concrete_floor_worn_001_diff.jpg"):
		m.set_shader_parameter("pad_d", load("res://textures/pbr/concrete_floor_worn_001_diff.jpg"))
	# pads: inside both labs (their floors), round both deck foots
	m.set_shader_parameter("pads", PackedVector4Array([Vector4(-42, 12, -18, 30), Vector4(18, -30, 42, -12), Vector4(16, 14, 38, 40), Vector4(-38, -40, -16, -14), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	m.set_shader_parameter("pad_count", 4)
	m.set_shader_parameter("tracks", PackedVector4Array([Vector4(-32, 42, -24, 12), Vector4(32, -42, 24, -12), Vector4(0, 42, 0, 13), Vector4(0, -42, 0, -13), Vector4(32, 40, 47, 30), Vector4(-32, -40, -47, -30)]))
	m.set_shader_parameter("track_count", 6)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(0, y0 + 0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

## the labs' roofs: a slab on the walls with snow on top, inside a ceiling of panels with strip lights, ducts, a few lamps
static func _lab_roof(view: Node, world: Node3D, y0: float) -> void:
	for s: float in [1.0, -1.0]:
		var x0 := -42.0 * s
		var x1 := -18.0 * s
		var z0 := 12.0 * s
		var z1 := 30.0 * s
		var cx := (x0 + x1) * 0.5
		var cz := (z0 + z1) * 0.5
		var w := absf(x1 - x0) + 0.8
		var d := absf(z1 - z0) + 0.8
		_part(world, _box_mesh(Vector3(w, 0.5, d)), _clad(false, 27.0), Vector3(cx, y0 + 6.25, cz))
		_part(world, _box_mesh(Vector3(w + 0.2, 0.4, d + 0.2)), _snowcap(), Vector3(cx, y0 + 6.7, cz))
		# the ceiling, strip lights, ducts
		_part(world, _box_mesh(Vector3(w - 1.0, 0.05, d - 1.0)), _flat(Color(0.82, 0.84, 0.86), 0.7), Vector3(cx, y0 + 5.95, cz))
		var k := 0
		var x := minf(x0, x1) + 2.0
		while x < maxf(x0, x1) - 1.0:
			var strip := _part(world, _box_mesh(Vector3(0.25, 0.04, d - 3.0)), _flat(Color(0.92, 0.96, 1.0), 0.3, 0.0, 3.0), Vector3(x, y0 + 5.9, cz))
			view.signs.append(strip)
			x += 4.0
			k += 1
		_part(world, _box_mesh(Vector3(w - 2.0, 0.5, 0.6)), _flat(Color(0.6, 0.62, 0.65), 0.4, 0.8), Vector3(cx, y0 + 5.5, cz + (d * 0.3 if s > 0 else -d * 0.3)))
		for lx: float in [x0 * 0.75 + x1 * 0.25, x0 * 0.25 + x1 * 0.75]:
			var l := OmniLight3D.new()
			l.light_color = Color(0.92, 0.96, 1.0)
			l.light_energy = 1.4
			l.omni_range = 12.0
			l.position = Vector3(lx, y0 + 5.0, cz)
			world.add_child(l)

## the Ice Tunnel's ceiling: a vault of ice over the corridor, icicles hanging
static func _tunnel_ceiling(world: Node3D, y0: float) -> void:
	var ice := _shader_mat(ICE)
	for s: float in [1.0, -1.0]:
		var cx := 47.0 * s
		var cz := 16.0 * s
		var cyl := CylinderMesh.new()
		cyl.top_radius = 3.4
		cyl.bottom_radius = 3.4
		cyl.height = 28.0
		cyl.radial_segments = 20
		var vault := MeshInstance3D.new()
		vault.mesh = cyl
		vault.material_override = ice
		vault.rotation.x = PI * 0.5
		vault.position = Vector3(cx, y0 + 4.0, cz)
		vault.scale = Vector3(1.0, 1.0, 0.55)
		world.add_child(vault)
		_part(world, _box_mesh(Vector3(7.2, 1.2, 28.4)), _snowcap(), Vector3(cx, y0 + 5.9, cz))
		var rng := RandomNumberGenerator.new()
		rng.seed = 44
		for i in 40:
			var ic := CylinderMesh.new()
			ic.top_radius = rng.randf_range(0.05, 0.14)
			ic.bottom_radius = 0.0
			ic.height = rng.randf_range(0.3, 1.2)
			ic.radial_segments = 5
			var mi := MeshInstance3D.new()
			mi.mesh = ic
			mi.material_override = ice
			mi.position = Vector3(cx + rng.randf_range(-2.6, 2.6), y0 + 3.9 - ic.height * 0.5, cz + rng.randf_range(-13.5, 13.5))
			world.add_child(mi)

## the Dish Deck's top: grating walk with snow drifted in the corners
static func _deck_top(world: Node3D, y0: float) -> void:
	for s: float in [1.0, -1.0]:
		_part(world, _box_mesh(Vector3(18.0, 0.06, 14.0)), Materials.pbr("metal_plate", Color(0.62, 0.64, 0.68), 1.2, 0.6, 0.7) if Materials.has("metal_plate") else _flat(Color(0.3, 0.3, 0.32), 0.5, 0.8), Vector3(27.0 * s, 24.53, 23.0 * s))
		for c in [Vector2(18.8, 16.8), Vector2(35.2, 16.8), Vector2(18.8, 29.2)]:
			_part(world, _box_mesh(Vector3(1.6, 0.12, 1.6)), _snowcap(), Vector3(c.x * s, 24.6, c.y * s))

## a ring of real mountains: a heightfield annulus of ridged noise round the complex, snow on the gentle slopes and bare
## rock on the steep, one great spire peak to the north (the map's name)
static func _mountains(world: Node3D, y0: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4421
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 5
	noise.frequency = 0.0018
	var rings := 46
	var segs := 180
	var r0 := 150.0
	var r1 := 1500.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in rings:
		var t := float(i) / (rings - 1)
		var r := lerpf(r0, r1, t * t)
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / segs
			var x := cos(a) * r
			var z := sin(a) * r
			var env := smoothstep(r0, r0 + 220.0, r) * (1.0 - smoothstep(1100.0, r1, r) * 0.5)
			var h := (noise.get_noise_2d(x, z) * 0.5 + 0.5) * 330.0 * env
			# the spire: one great horn to the north
			var dn := Vector2(x, z).distance_to(Vector2(40, 520))
			h += 420.0 * exp(-dn * dn / (2.0 * 90.0 * 90.0))
			row.append(Vector3(x, y0 - 2.0 + h, z))
		pts.append(row)
	for i in rings - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var a0: Vector3 = pts[i][j]
			var a1: Vector3 = pts[i][j2]
			var b0: Vector3 = pts[i + 1][j]
			var b1: Vector3 = pts[i + 1][j2]
			st.add_vertex(a0)
			st.add_vertex(b0)
			st.add_vertex(a1)
			st.add_vertex(a1)
			st.add_vertex(b0)
			st.add_vertex(b1)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := _shader_mat(MOUNTAIN)
	_tex(m, "rock", "cliff_side")
	_tex(m, "snow", "snow_02")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

## the rest of the station past the edges: clad huts with lit windows and snow roofs, radomes, antenna masts, fuel tanks
static func _outbuildings(view: Node, world: Node3D, y0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var huts := [Vector3(-70, 0, 20), Vector3(-74, 0, -14), Vector3(70, 0, 36), Vector3(-40, 0, 62), Vector3(24, 0, 64), Vector3(66, 0, -30), Vector3(40, 0, -62), Vector3(-20, 0, -64)]
	for h: Vector3 in huts:
		var w := rng.randf_range(10.0, 18.0)
		var d := rng.randf_range(7.0, 11.0)
		var ht := rng.randf_range(4.0, 7.5)
		var c := h + Vector3(0, y0, 0)
		_part(world, _box_mesh(Vector3(w, ht, d)), _clad(true, y0 + ht), c + Vector3(0, ht * 0.5, 0))
		_part(world, _box_mesh(Vector3(w + 0.6, 0.5, d + 0.6)), _snowcap(), c + Vector3(0, ht + 0.25, 0))
	# radomes
	var white := Materials.pbr("metal_plate_02", Color(0.94, 0.95, 0.97), 6.0, 0.5, 0.3) if Materials.has("metal_plate_02") else _flat(Color(0.9, 0.92, 0.94), 0.5, 0.3)
	for p in [Vector3(-86, y0, 52), Vector3(92, y0, -46)]:
		_part(world, _box_mesh(Vector3(12, 6, 12)), _clad(false, y0 + 6.0), p + Vector3(0, 3, 0))
		var sm := SphereMesh.new()
		sm.radius = 8.0
		sm.height = 16.0
		sm.radial_segments = 32
		_part(world, sm, white, p + Vector3(0, 11.5, 0))
	# antenna masts with red lamps
	for p2 in [Vector3(-60, y0, 44), Vector3(58, y0, -50), Vector3(84, y0, 10)]:
		_part(world, _box_mesh(Vector3(0.5, 30, 0.5)), _flat(Color(0.75, 0.2, 0.15), 0.5, 0.6), p2 + Vector3(0, 15, 0))
		var lamp := _part(world, _box_mesh(Vector3(0.5, 0.5, 0.5)), _flat(Color(1.0, 0.1, 0.05), 0.4, 0.0, 6.0), p2 + Vector3(0, 30.3, 0))
		view.signs.append(lamp)

## snow falling through the whole fight, lightly (the blizzard event thickens the fog, not this)
static func _snowfall(world: Node3D, y0: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 2500
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(70, 1, 60)
	p.direction = Vector3(0.25, -1, 0.1)
	p.spread = 12.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -0.4, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	p.position = Vector3(0, y0 + 22.0, 0)
	world.add_child(p)
