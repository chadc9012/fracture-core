extends RefCounted
## Solara Canyon dressed as a desert refinery outpost in a red-rock canyon (the map's card on
## docs/reference/pvp-arena-series.png: mesas of layered sandstone, a steel bridge over the gorge, pipelines, refinery
## towers, a giant ring gate down the canyon). Everything here is looks only; the arena's roofs, ledges and cover are
## the solids. Built when the look's scene has "canyon": true:
##  - the mesas' faces are layered sandstone (a real rock scan under strata bands, desert varnish streaks, darker at the
##    foot); the culvert dams and the bridge are not rock (block_material says which roof is what)
##  - the mesa tops are sand and wind-packed rock with concrete pads under the buildings and the spawns, dirt tracks, oil
##    stains; the canyon and the Underground cuts stay open (the ground shader cuts its holes out)
##  - the mesas run on past the map's edge so the canyon reads to the horizon; buttes and spires stand round it
##  - a steel truss bridge, pipelines along both canyon walls, refinery columns and a flare stack past the spawns, the ring
##    gate standing in the canyon far to the west

const Materials := preload("res://scripts/city/materials.gd")

## layered sandstone: a rock scan (triplanar) under horizontal strata that wander a little, varnish streaks running down,
## a dark band of shade and talus at the foot
const SANDSTONE := """
shader_type spatial;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rock_on = 0.0;
uniform vec3 band_a : source_color = vec3(0.72, 0.4, 0.22);
uniform vec3 band_b : source_color = vec3(0.86, 0.58, 0.34);
uniform vec3 band_c : source_color = vec3(0.58, 0.3, 0.18);
uniform float foot = 0.0;
uniform float scale = 1.0;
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
	float h = wp.y / scale;
	float along = (wp.x + wp.z) / scale;
	// strata: bands a metre or two thick, wandering with the rock
	float s = h + vn(vec2(along * 0.05, 3.0)) * 3.0 + vn(vec2(along * 0.4, 9.0)) * 0.4;
	float b = fract(s / 2.6);
	float pick = h21(vec2(floor(s / 2.6), 1.0));
	vec3 col = pick < 0.4 ? band_a : (pick < 0.75 ? band_b : band_c);
	col *= 0.86 + 0.22 * smoothstep(0.0, 0.12, b) * (1.0 - smoothstep(0.85, 1.0, b));
	// a thin pale layer and a ledge shadow in some bands
	col = mix(col, vec3(0.92, 0.82, 0.66), step(0.93, b) * step(0.6, pick) * 0.6);
	vec3 nm = vec3(0.5, 0.5, 1.0);
	if (rock_on > 0.5) {
		vec3 t = tri(rock_d, wp / 7.0, n) / vec3(0.5, 0.45, 0.4);
		col *= mix(vec3(1.0), clamp(t, 0.45, 1.6), 0.55);
		nm = tri(rock_n, wp / 7.0, n);
	}
	// desert varnish: dark streaks running down from the rim
	float streak = smoothstep(0.62, 0.9, vn(vec2(along * 0.9, h * 0.05))) * (1.0 - step(0.7, abs(n.y)));
	col = mix(col, col * vec3(0.45, 0.36, 0.32), streak * 0.55);
	// the foot: shade and fallen rock
	col *= mix(0.72, 1.0, smoothstep(foot, foot + 5.0, wp.y));
	// a top face (a ledge or the cap) is sand-dusted
	col = mix(col, vec3(0.84, 0.66, 0.45), smoothstep(0.7, 0.95, n.y) * 0.65);
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.4;
	ROUGHNESS = 0.92;
}
"""

## the mesa tops: sand and packed rock, concrete pads under the buildings and spawns, dirt tracks, oil stains; holes (the
## canyon, the Underground cuts) are cut out so the shader can lie over everything at one height
const SAND := """
shader_type spatial;
uniform sampler2D sand_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pad_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pad_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 pads[8];
uniform int pad_count = 0;
uniform vec4 holes[6];
uniform int hole_count = 0;
uniform vec4 tracks[4];      // x0, z0, x1, z1 of a dirt track, 3 m wide
uniform int track_count = 0;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float box(vec2 p, vec4 r) { vec2 c = (r.xy + r.zw) * 0.5; vec2 hs = abs(r.zw - r.xy) * 0.5; vec2 d = abs(p - c) - hs; return max(d.x, d.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void fragment() {
	vec2 p = wp.xz;
	for (int i = 0; i < hole_count; i++) {
		if (box(p, holes[i]) < 0.0) { discard; }
	}
	float n = vn(p * 0.08) * 0.6 + vn(p * 0.5) * 0.3 + vn(p * 2.0) * 0.1;
	// sand drifted over a rock pavement
	vec3 sand = texture(sand_d, p / 4.0).rgb * vec3(1.02, 0.86, 0.68);
	vec3 rock = texture(rock_d, p / 3.0).rgb * vec3(0.95, 0.72, 0.52);
	float rockiness = smoothstep(0.45, 0.7, n);
	vec3 col = mix(sand, rock, rockiness);
	vec3 nm = mix(texture(sand_n, p / 4.0).rgb, texture(rock_n, p / 3.0).rgb, rockiness);
	float rough = 0.95;
	// dirt tracks: compacted, darker, tyre ruts
	for (int i = 0; i < track_count; i++) {
		float d = seg(p, tracks[i].xy, tracks[i].zw);
		float t = 1.0 - smoothstep(1.2, 1.9, d + (vn(p * 0.7) - 0.5) * 0.6);
		float rut = (1.0 - smoothstep(0.05, 0.22, abs(abs(d) - 0.75))) * t;
		col = mix(col, col * vec3(0.78, 0.7, 0.62), t * 0.7);
		col *= 1.0 - 0.18 * rut;
	}
	// concrete pads, edged with a kerb line, stained
	for (int i = 0; i < pad_count; i++) {
		float d = box(p, pads[i]);
		if (d < 0.0) {
			vec3 c = texture(pad_d, p / 3.0).rgb * vec3(0.95, 0.88, 0.78);
			vec2 j = abs(fract(p / 4.0) - 0.5);
			float joint = step(0.485, max(j.x, j.y));
			c *= 1.0 - 0.3 * joint;
			c = mix(c, c * 0.45, smoothstep(0.62, 0.8, vn(p * 0.35 + 17.0)) * 0.6);   // oil and soot
			float edge = smoothstep(-0.4, -0.1, d);
			col = mix(c, col, edge * 0.35 * vn(p * 3.0));
			nm = texture(pad_n, p / 3.0).rgb;
			rough = 0.85;
		} else {
			// sand banked against the pad
			col = mix(col, sand * 1.05, (1.0 - smoothstep(0.0, 1.5, d)) * 0.5);
		}
	}
	ALBEDO = col;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = rough;
}
"""

const HEAT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.6, 0.2);
varying float vy;
void vertex() { vy = VERTEX.y; }
void fragment() {
	float flick = 0.75 + 0.25 * sin(TIME * 13.0 + vy * 3.0) * sin(TIME * 7.3);
	float a = smoothstep(0.5, -0.5, vy) * flick;
	ALBEDO = mix(col, vec3(1.0, 0.95, 0.7), smoothstep(0.0, -0.5, vy)) * a * 2.5;
}
"""

static var _rock_cache: ShaderMaterial

static func _shader_mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

static func sandstone(foot := 0.0, scale := 1.0) -> ShaderMaterial:
	var m := _shader_mat(SANDSTONE)
	# a natural rock scan (rocky_trail), not a built stone wall: a masonry scan read as brick on a cliff
	if Materials.has("rocky_trail"):
		m.set_shader_parameter("rock_d", load("res://textures/pbr/rocky_trail_diff.jpg"))
		m.set_shader_parameter("rock_n", load("res://textures/pbr/rocky_trail_nor.jpg"))
		m.set_shader_parameter("rock_on", 1.0)
	m.set_shader_parameter("foot", foot)
	m.set_shader_parameter("scale", scale)
	return m

static func _flat(c: Color, rough := 0.7, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

## what a roof's block (the arena's floor drawn down to the canyon bed) is made of: rock for the mesas, cast concrete
## for the culvert dams, nothing for the bridge (its truss is drawn by build)
static func block_material(roof_id: String) -> Material:
	if roof_id.begins_with("bridge"):
		return null
	if roof_id.begins_with("culvert"):
		return Materials.pbr("concrete_wall_008", Color(0.78, 0.68, 0.56), 4.0) if Materials.has("concrete_wall_008") else _flat(Color(0.6, 0.55, 0.48))
	if _rock_cache == null:
		_rock_cache = sandstone(0.0)
	return _rock_cache

static func build(view: Node) -> void:
	var arena: RefCounted = view.arena
	var world: Node3D = view.world
	var y0 := 20.0
	_ground(arena, world, y0)
	_mesa_runs(world, y0)
	_bridge(view, arena, world)
	_pipelines(world)
	_industry(view, world, y0)
	_shed_frames(arena, world)
	_outpost(world)

static func _tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	if ResourceLoader.exists(dir + "_diff.jpg"):
		m.set_shader_parameter(slot + "_d", load(dir + "_diff.jpg"))
	if ResourceLoader.exists(dir + "_nor.jpg"):
		m.set_shader_parameter(slot + "_n", load(dir + "_nor.jpg"))

## the sand over both mesas and on past the map's edge, with the canyon and the Underground cuts left open
static func _ground(arena: RefCounted, world: Node3D, y0: float) -> void:
	var m := _shader_mat(SAND)
	_tex(m, "sand", "coast_sand_01")
	_tex(m, "rock", "rocky_trail")
	_tex(m, "pad", "concrete_floor_worn_001")
	# pads: under the refineries, the command decks, both spawn yards
	var pads: Array = [Vector4(-36, 16, -12, 36), Vector4(14, 14, 36, 30), Vector4(-56, 38, 56, 46)]
	for i in 3:
		var q: Vector4 = pads[i]
		pads.append(Vector4(-q.z, -q.w, -q.x, -q.y))
	pads.resize(8)
	for i in range(6, 8):
		pads[i] = Vector4(0, 0, 0, 0)
	m.set_shader_parameter("pads", PackedVector4Array(pads))
	m.set_shader_parameter("pad_count", 6)
	# holes: the Underground cuts on both sides, and the canyon itself
	var holes: Array = [Vector4(-44, 4, -38, 16), Vector4(38, -16, 44, -4), Vector4(-44, -16, -38, -4), Vector4(38, 4, 44, 16), Vector4(-2000, -4, 2000, 4), Vector4(0, 0, 0, 0)]
	m.set_shader_parameter("holes", PackedVector4Array(holes))
	m.set_shader_parameter("hole_count", 5)
	m.set_shader_parameter("tracks", PackedVector4Array([Vector4(0, 40, 0, 6), Vector4(-41, 38, -41, 18), Vector4(0, -40, 0, -6), Vector4(41, -38, 41, -18)]))
	m.set_shader_parameter("track_count", 4)
	for side: float in [1.0, -1.0]:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(900, 300)
		pm.subdivide_width = 0
		mi.mesh = pm
		mi.material_override = m
		mi.position = Vector3(0, y0 + 0.02, side * (4.0 + 150.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)

## the mesas run on past the map's edge on both sides of the canyon, so the gorge reads out to the horizon; their far
## ends break up into steps
static func _mesa_runs(world: Node3D, y0: float) -> void:
	var rock := sandstone(0.0)
	for s: float in [1.0, -1.0]:
		for e: float in [1.0, -1.0]:
			# beyond the map's x edge, along the canyon (the map's own blocks stop at x ±56)
			_box(world, Vector3(340, y0, 46 - 4), Vector3(e * (56 + 170), y0 * 0.5, s * (4 + 21)), rock)
		# behind each spawn: the mesa goes on, then drops away in ledges
		_box(world, Vector3(900, y0, 200), Vector3(0, y0 * 0.5, s * (46 + 100)), rock)
		_box(world, Vector3(900, y0 + 14, 120), Vector3(0, (y0 + 14) * 0.5, s * (246 + 60)), rock)

static func _box(world: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	world.add_child(mi)
	return mi

## the Canyon Bridge: a steel deck on two deep side trusses with diagonal webs, cross-girders underneath, warning paint
## on the kerbs, a lamp at each corner
static func _bridge(view: Node, arena: RefCounted, world: Node3D) -> void:
	for r in arena.def.roofs:
		if not String(r.id).begins_with("bridge"):
			continue
		var x0 := float(r.x0)
		var x1 := float(r.x1)
		var z0 := float(r.z0) - 1.5
		var z1 := float(r.z1) + 1.5
		var top := float(r.top)
		var steel := Materials.pbr("painted_metal_shutter", Color(0.75, 0.42, 0.2), 2.0, 0.8, 0.6) if Materials.has("painted_metal_shutter") else _flat(Color(0.6, 0.32, 0.16), 0.6, 0.6)
		var deck := Materials.pbr("metal_plate", Color(0.9, 0.9, 0.95), 1.2, 1.0, 0.8) if Materials.has("metal_plate") else _flat(Color(0.35, 0.35, 0.37), 0.5, 0.7)
		_box(world, Vector3(x1 - x0, 0.3, z1 - z0), Vector3((x0 + x1) * 0.5, top - 0.15, (z0 + z1) * 0.5), deck)
		var depth := 3.2
		for x: float in [x0 - 0.2, x1 + 0.2]:
			# top and bottom chords, verticals, diagonals
			_box(world, Vector3(0.4, 0.4, z1 - z0), Vector3(x, top + 1.2, (z0 + z1) * 0.5), steel)
			_box(world, Vector3(0.5, 0.5, z1 - z0), Vector3(x, top - depth, (z0 + z1) * 0.5), steel)
			var n := 5
			for i in n + 1:
				var z := lerpf(z0, z1, float(i) / n)
				_box(world, Vector3(0.35, depth + 1.2, 0.35), Vector3(x, top - depth * 0.5 + 0.6, z), steel)
				if i < n:
					var za := lerpf(z0, z1, float(i) / n)
					var zb := lerpf(z0, z1, float(i + 1) / n)
					var dg := _box(world, Vector3(0.25, Vector2(zb - za, depth + 1.2).length(), 0.25), Vector3(x, top - depth * 0.5 + 0.6, (za + zb) * 0.5), steel)
					dg.rotation.x = atan2(zb - za, depth + 1.2) * (1.0 if i % 2 == 0 else -1.0)
		for i in 6:
			var z2 := lerpf(z0, z1, (i + 0.5) / 6.0)
			_box(world, Vector3(x1 - x0 + 0.4, 0.45, 0.3), Vector3((x0 + x1) * 0.5, top - 0.6, z2), steel)
			_box(world, Vector3(x1 - x0 + 0.4, 0.3, 0.3), Vector3((x0 + x1) * 0.5, top - depth, z2), steel)
		var stripe := _flat(Color(0.95, 0.75, 0.1), 0.6)
		for x2: float in [x0 + 0.15, x1 - 0.15]:
			_box(world, Vector3(0.3, 0.06, z1 - z0), Vector3(x2, top + 0.03, (z0 + z1) * 0.5), stripe)
		# abutments: concrete seats on each rim under the truss ends
		var abut := Materials.pbr("concrete_wall_008", Color(0.75, 0.66, 0.55), 4.0) if Materials.has("concrete_wall_008") else _flat(Color(0.6, 0.55, 0.5))
		for z3: float in [z0 - 0.6, z1 + 0.6]:
			_box(world, Vector3(x1 - x0 + 2.0, 4.0, 1.4), Vector3((x0 + x1) * 0.5, top - 2.2, z3), abut)
		for corner in [Vector3(x0 - 0.2, 0, z0), Vector3(x1 + 0.2, 0, z0), Vector3(x0 - 0.2, 0, z1), Vector3(x1 + 0.2, 0, z1)]:
			_box(world, Vector3(0.14, 3.2, 0.14), Vector3(corner.x, top + 1.6, corner.z), _flat(Color(0.2, 0.2, 0.22), 0.4, 0.8))
			var lamp := _box(world, Vector3(0.5, 0.18, 0.3), Vector3(corner.x, top + 3.2, corner.z), _flat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 3.0))
			view.signs.append(lamp)

## pipelines on both canyon walls: three runs of pipe on brackets under each rim, a valve wheel now and then
static func _pipelines(world: Node3D) -> void:
	var pipe_m := Materials.pbr("rusty_metal_02", Color(0.85, 0.75, 0.65), 2.0, 0.9, 0.6) if Materials.has("rusty_metal_02") else _flat(Color(0.45, 0.35, 0.28), 0.6, 0.5)
	var bright := _flat(Color(0.82, 0.8, 0.76), 0.35, 0.8)
	for s: float in [1.0, -1.0]:
		for k in 3:
			var r: float = [0.55, 0.4, 0.3][k]
			var y := 17.6 - k * 1.25
			var z := s * (4.0 + 0.55 + r)
			# three runs per wall, broken where the Underground culverts pass (|x| 37..45)
			for run: Vector2 in [Vector2(-350, -45.5), Vector2(-36.5, 36.5), Vector2(45.5, 350)]:
				var cm := CylinderMesh.new()
				cm.top_radius = r
				cm.bottom_radius = r
				cm.height = run.y - run.x
				cm.radial_segments = 14
				var mi := MeshInstance3D.new()
				mi.mesh = cm
				mi.material_override = pipe_m if k != 1 else bright
				mi.rotation.z = PI * 0.5
				mi.position = Vector3((run.x + run.y) * 0.5, y, z)
				world.add_child(mi)
				# a flange where a run ends at a culvert
				for end: float in [run.x, run.y]:
					if absf(end) < 50.0:
						_box(world, Vector3(0.3, r * 2.6, r * 2.6), Vector3(end, y, z), bright)
		# brackets every 6 m, and the culvert gaps left clear
		var x := -340.0
		while x < 340.0:
			if absf(absf(x) - 41.0) > 4.0 and absf(x) > 5.0:
				_box(world, Vector3(0.25, 3.2, 1.5), Vector3(x, 16.4, s * 4.75), _flat(Color(0.3, 0.3, 0.32), 0.6, 0.7))
			x += 6.0

## the refinery past each spawn: fractionating columns with ladders and platforms, storage tanks, a pipe rack and a flare
## stack burning off gas; a solar tower and the ring gate standing in the canyon far to the west
static func _industry(view: Node, world: Node3D, y0: float) -> void:
	var white := Materials.pbr("metal_plate_02", Color(0.92, 0.9, 0.86), 3.0, 0.7, 0.5) if Materials.has("metal_plate_02") else _flat(Color(0.82, 0.8, 0.76), 0.5, 0.5)
	var rust := Materials.pbr("rusty_metal_sheet", Color(0.9, 0.8, 0.7), 3.0) if Materials.has("rusty_metal_sheet") else _flat(Color(0.5, 0.35, 0.25), 0.7, 0.4)
	var dark := _flat(Color(0.16, 0.16, 0.17), 0.5, 0.8)
	for s: float in [1.0, -1.0]:
		var base := Vector3(0, y0, s * 66.0)
		var cols := [Vector3(-26, 0, 0), Vector3(-14, 0, 6), Vector3(10, 0, -2), Vector3(24, 0, 8)]
		for i in cols.size():
			var c: Vector3 = base + (cols[i] as Vector3) * Vector3(s, 1, s)
			var h := 26.0 + i * 7.0
			var cm := CylinderMesh.new()
			cm.top_radius = 2.2 - i * 0.2
			cm.bottom_radius = 2.4 - i * 0.2
			cm.height = h
			cm.radial_segments = 18
			var mi := MeshInstance3D.new()
			mi.mesh = cm
			mi.material_override = white
			mi.position = c + Vector3(0, h * 0.5, 0)
			world.add_child(mi)
			for k in int(h / 7.0):
				var ring := MeshInstance3D.new()
				var rm := CylinderMesh.new()
				rm.top_radius = cm.top_radius + 1.1
				rm.bottom_radius = rm.top_radius
				rm.height = 0.2
				rm.radial_segments = 18
				ring.mesh = rm
				ring.material_override = dark
				ring.position = c + Vector3(0, 6.0 + k * 7.0, 0)
				world.add_child(ring)
			_box(world, Vector3(0.6, h, 0.2), c + Vector3(cm.bottom_radius + 0.3, h * 0.5, 0), dark)
		# storage tanks
		for j in 3:
			var tp := base + Vector3(s * (-42.0 + j * 15.0), 0, s * 24.0)
			var tm := CylinderMesh.new()
			tm.top_radius = 6.5
			tm.bottom_radius = 6.5
			tm.height = 9.0
			tm.radial_segments = 28
			var tmi := MeshInstance3D.new()
			tmi.mesh = tm
			tmi.material_override = white if j != 1 else rust
			tmi.position = tp + Vector3(0, 4.5, 0)
			world.add_child(tmi)
		# a pipe rack running along behind the spawn yard
		for x in range(-50, 51, 8):
			_box(world, Vector3(0.4, 7.0, 0.4), base + Vector3(float(x), 3.5, s * -14.0), dark)
		for k2 in 3:
			var pm := CylinderMesh.new()
			pm.top_radius = 0.45
			pm.bottom_radius = 0.45
			pm.height = 104.0
			pm.radial_segments = 12
			var pmi := MeshInstance3D.new()
			pmi.mesh = pm
			pmi.material_override = rust if k2 == 1 else white
			pmi.rotation.z = PI * 0.5
			pmi.position = base + Vector3(0, 7.4 + 0.0 * k2, s * (-14.0 + (k2 - 1) * 1.1))
			world.add_child(pmi)
		# the flare stack and its flame
		var fp := base + Vector3(s * 40.0, 0, s * 8.0)
		var sm := CylinderMesh.new()
		sm.top_radius = 0.8
		sm.bottom_radius = 1.4
		sm.height = 52.0
		var smi := MeshInstance3D.new()
		smi.mesh = sm
		smi.material_override = rust
		smi.position = fp + Vector3(0, 26.0, 0)
		world.add_child(smi)
		var flame := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.2
		fm.bottom_radius = 1.4
		fm.height = 7.0
		flame.mesh = fm
		flame.material_override = _shader_mat(HEAT)
		flame.position = fp + Vector3(0, 55.5, 0)
		world.add_child(flame)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.6, 0.25)
		fl.light_energy = 3.0
		fl.omni_range = 40.0
		fl.position = fp + Vector3(0, 56.0, 0)
		world.add_child(fl)
	# the ring gate in the canyon far down to the west: a ring of dark alloy on two piers, its rim lit
	var gate := Vector3(-330, 0, 0)
	var ring_m := _flat(Color(0.25, 0.24, 0.26), 0.35, 0.9)
	var tor := TorusMesh.new()
	tor.inner_radius = 46.0
	tor.outer_radius = 56.0
	tor.rings = 48
	tor.ring_segments = 12
	var gi := MeshInstance3D.new()
	gi.mesh = tor
	gi.material_override = ring_m
	gi.rotation = Vector3(0, 0, PI * 0.5)
	gi.position = gate + Vector3(0, 58, 0)
	world.add_child(gi)
	var glow := TorusMesh.new()
	glow.inner_radius = 45.2
	glow.outer_radius = 46.4
	glow.rings = 48
	glow.ring_segments = 6
	var gl := MeshInstance3D.new()
	gl.mesh = glow
	gl.material_override = _flat(Color(1.0, 0.7, 0.35), 0.3, 0.0, 2.5)
	gl.rotation = gi.rotation
	gl.position = gi.position
	world.add_child(gl)
	view.signs.append(gl)
	for s2: float in [1.0, -1.0]:
		_box(world, Vector3(14, 22, 12), gate + Vector3(0, 11, s2 * 40.0), sandstone(0.0))

## the outpost's sheds (walls 5 m and up) get their frame: a steel column every 6 m on the face, a cap flashing along the
## top, and roof trusses spanning the refineries high over the catwalk (open between them, as the format needs)
static func _shed_frames(arena: RefCounted, world: Node3D) -> void:
	var steel := _flat(Color(0.2, 0.2, 0.21), 0.5, 0.8)
	var orange := Materials.pbr("painted_metal_shutter", Color(0.8, 0.45, 0.2), 2.0, 0.8, 0.6) if Materials.has("painted_metal_shutter") else _flat(Color(0.7, 0.38, 0.16), 0.6, 0.6)
	for l in arena.def.ledges:
		var h := float(l.top) - float(l.base)
		if h < 5.0:
			continue
		var a := Vector3(float(l.ax), 0, float(l.az))
		var b := Vector3(float(l.bx), 0, float(l.bz))
		var len := a.distance_to(b)
		var along_x := absf(b.x - a.x) > absf(b.z - a.z)
		_box(world, Vector3(len + 0.4, 0.25, 0.5) if along_x else Vector3(0.5, 0.25, len + 0.4), (a + b) * 0.5 + Vector3(0, float(l.top) + 0.12, 0), steel)
		var n := maxi(1, int(len / 6.0))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			_box(world, Vector3(0.45, h, 0.45), p + Vector3(0, float(l.base) + h * 0.5, 0), steel)
	# trusses over the refineries: the roofless sheds read as steel-framed buildings
	for s: float in [1.0, -1.0]:
		var x0 := -34.0 * s
		var x1 := -14.0 * s
		var z := 18.0
		while z <= 34.0:
			var zz := z * s
			_box(world, Vector3(absf(x1 - x0) + 0.6, 0.5, 0.35), Vector3((x0 + x1) * 0.5, 28.2, zz), orange)
			_box(world, Vector3(absf(x1 - x0) + 0.6, 0.3, 0.3), Vector3((x0 + x1) * 0.5, 26.6, zz), orange)
			for k in 5:
				var x := lerpf(x0, x1, (k + 0.5) / 5.0)
				var web := _box(world, Vector3(0.2, 2.0, 0.2), Vector3(x, 27.4, zz), orange)
				web.rotation.z = 0.6 if k % 2 == 0 else -0.6
			z += 4.0
		# a purlin along each side and a run of process pipe over the floor
		for xx: float in [x0, x1]:
			_box(world, Vector3(0.3, 0.3, 16.4), Vector3(xx, 28.5, 26.0 * s), orange)

## cover drawn as real models on the canyon (the box stays the solid): HESCO bastions for the spawn screens, cast jersey
## barriers, ammo crates, an electrical cabinet for the consoles, an air-con unit, a fuel tank (CoD's outposts, not
## painted boxes). Returns false for a kind it doesn't draw.
const COVER_MODELS := {
	"wall": ["res://models/military/hesco.glb", true],
	"barrier": ["res://models/ph/concrete_road_barrier/concrete_road_barrier_1k.gltf", true],
	"crate": ["res://models/military/ammo-crates.glb", false],
	"console": ["res://models/ph/utility_box_02/utility_box_02_1k.gltf", false],
	"hvac": ["res://models/ph/exterior_aircon_unit/exterior_aircon_unit_1k.gltf", false],
	"tank": ["res://models/military/fuel-tank.glb", false],
}

static func draw_cover(holder: Node3D, kind: String, size: Vector3, centre: Vector3) -> bool:
	if not COVER_MODELS.has(kind):
		return false
	var path: String = COVER_MODELS[kind][0]
	if not ResourceLoader.exists(path):
		return false
	var tile: bool = COVER_MODELS[kind][1]
	var probe := (load(path) as PackedScene).instantiate() as Node3D
	var bb := _aabb(probe)
	probe.free()
	var foot := centre - Vector3(0, size.y * 0.5, 0)
	var box_long_x := size.x >= size.z
	var model_long_x := bb.size.x >= bb.size.z
	var turn := 0.0 if box_long_x == model_long_x else PI * 0.5
	var m_long := maxf(bb.size.x, bb.size.z)
	var m_short := minf(bb.size.x, bb.size.z)
	var b_long := maxf(size.x, size.z)
	var b_short := minf(size.x, size.z)
	if tile:
		# a row of them along the box: scaled to its height, as many as fit its length, stretched a little to fill it
		var s := size.y / maxf(bb.size.y, 0.01)
		var n := maxi(1, int(round(b_long / maxf(m_long * s, 0.01))))
		var along := s * (b_long / (n * m_long * s)) if n > 0 else s
		for i in n:
			var t := (i + 0.5) / n - 0.5
			var at := foot + (Vector3(t * b_long, 0, 0) if box_long_x else Vector3(0, 0, t * b_long))
			_put(holder, path, bb, at, turn, Vector3(along, s, s * clampf(b_short / maxf(m_short * s, 0.01), 0.8, 1.3)))
	else:
		var s2 := minf(size.y / maxf(bb.size.y, 0.01), minf(b_long / maxf(m_long, 0.01), b_short / maxf(m_short, 0.01)))
		_put(holder, path, bb, foot, turn, Vector3.ONE * s2)
	return true

## one model, its footprint centred on `at`, its base on `at`'s height; `sc` is scale along its own long axis, up, across
static func _put(holder: Node3D, path: String, bb: AABB, at: Vector3, turn: float, sc: Vector3) -> void:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	var pivot := Node3D.new()
	holder.add_child(pivot)
	pivot.add_child(model)
	var long_x := bb.size.x >= bb.size.z
	var k := Vector3(sc.x, sc.y, sc.z) if long_x else Vector3(sc.z, sc.y, sc.x)
	model.scale = k
	model.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * k.x, -bb.position.y * k.y, -(bb.position.z + bb.size.z * 0.5) * k.z)
	pivot.rotation.y = turn
	pivot.global_position = at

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

## the outpost round the fight, past the map's edges: watchtowers at the spawn corners, a radar, parked trucks and an MRAP,
## a barracks and sandbag nests (existing models, looks only)
static func _outpost(world: Node3D) -> void:
	var spots := [
		["res://models/military/watchtower.glb", Vector3(-61, 20, 42), 0.0, 9.0],
		["res://models/military/watchtower.glb", Vector3(61, 20, 30), PI, 9.0],
		["res://models/military/radar.glb", Vector3(-70, 20, 24), 0.6, 8.0],
		["res://models/military/mrap.glb", Vector3(66, 20, 40), 1.4, 2.8],
		["res://models/military/cargo-truck.glb", Vector3(-68, 20, 36), -1.2, 3.2],
		["res://models/military/barracks.glb", Vector3(-40, 20, 58), 0.0, 4.5],
		["res://models/military/sandbags.glb", Vector3(-58.5, 20, 20), PI * 0.5, 1.1],
		["res://models/military/sandbags.glb", Vector3(58.5, 20, 16), PI * 0.5, 1.1],
	]
	for side: float in [1.0, -1.0]:
		for sp: Array in spots:
			var path: String = sp[0]
			if not ResourceLoader.exists(path):
				continue
			var model := (load(path) as PackedScene).instantiate() as Node3D
			var bb := _aabb(model)
			var holder := Node3D.new()
			world.add_child(holder)
			holder.add_child(model)
			var s := float(sp[3]) / maxf(bb.size.y, 0.01)
			model.scale = Vector3.ONE * s
			model.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s)
			var p: Vector3 = sp[1]
			holder.position = Vector3(p.x * side, p.y, p.z * side)
			holder.rotation.y = float(sp[2]) + (PI if side < 0.0 else 0.0)

## the dressing's answers to arena_view (the same calls every realistic map's dressing answers)
static func has_model(kind: String) -> bool:
	return COVER_MODELS.has(kind)

static func ledge_material(b: AABB, concrete: Material) -> Material:
	# the sheds are galvanised cladding (a real scan); the Underground's retaining walls and the parapets cast concrete
	if b.position.y < 19.0 or b.size.y < 3.0:
		return concrete
	return Materials.pbr("corrugated_iron", Color(0.66, 0.64, 0.6), 2.5, 0.6, 0.5) if Materials.has("corrugated_iron") else concrete

static func ramp_material() -> Material:
	return Materials.pbr("concrete_floor_worn_001", Color(0.85, 0.78, 0.68), 3.0) if Materials.has("concrete_floor_worn_001") else _flat(Color(0.5, 0.46, 0.4))

static func cover_overrides(mats: Dictionary) -> void:
	# a container in faded desert paint, the rock stacks in sandstone (arena_look loaded here: it preloads this file)
	mats.container = load("res://scripts/killbox/arena_look.gd").ribbed(Color(0.48, 0.42, 0.32))
	mats.pillar = sandstone(0.0)
