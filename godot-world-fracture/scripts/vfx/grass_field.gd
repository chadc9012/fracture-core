extends MultiMeshInstance3D
## Real grass round the camera (owner, Nov 23: "make the grass look real … fix to whole game"): clumps of tapered blades
## that sway in the wind, grown on every grassy cover of a region (meadow, grass, scrub, forest floor, crops) and kept
## off roads, paving and water. One MultiMesh: the clumps sit on a fixed jittered grid (so they never swim as you move),
## refilled when the camera has moved a few metres; past the edge of the field the blades shrink into the ground, and the
## terrain shader's grass carries on beyond. Budget from Phone (radius / spacing per tier; off on LOW).
##   var g := GrassField.new(); add_child(g); g.setup(can_grow, ground, base_col, tip_col)
## can_grow(lx, lz) -> bool and ground(lx, lz) -> float are the host's (region_3d.gd).

const Phone := preload("res://scripts/phone.gd")

var can_grow: Callable
var ground: Callable
var world_off := Vector2.ZERO   # the host's local → world offset (the ground shader's rows are in world metres)
var kind_at: Callable          # optional: (lx, lz) -> 1 grass / 2 crop (grain in rows) / 3 forest floor (sparser, darker)
var radius := 26.0
var spacing := 0.75
## the green lands' fuller fields (owner, Jan 2 13:48 "Do what you can do", after a lush fantasy clip and against the
## Eldergrove key art): `lush` 0..1 packs the clumps closer and grows them taller; `flowers` colours wildflowers that
## grow in drifts through the grass (a second MultiMesh, FlowerField), none when empty
var lush := 0.0
var flowers: PackedColorArray = []
var flower_field: MultiMeshInstance3D = null
var flower_share := 0.5          # of the clumps inside a drift that carry a flower
var _last := Vector3(INF, 0, INF)
var _mat: ShaderMaterial

const SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 base_col : source_color = vec3(0.12, 0.2, 0.06);
uniform vec3 tip_col : source_color = vec3(0.55, 0.62, 0.28);
uniform vec3 dry_col : source_color = vec3(0.62, 0.56, 0.3);
uniform float radius = 26.0;
uniform float dry_amt = 1.0;   // a green land's fuller field is greener (lush: fewer straw blades)
uniform vec3 centre = vec3(0.0);
global uniform vec4 wind;   // scripts/world/weather.gd: x, y = where it blows, z = strength, w = gust
global uniform vec4 player_pos;   // where the player wades through (weather.gd body_push)
uniform vec3 crop_base : source_color = vec3(0.35, 0.3, 0.12);
uniform vec3 crop_tip : source_color = vec3(0.85, 0.72, 0.36);
varying float vh;
varying float vtint;
varying float vkind;
varying float vwave;
varying float vblade;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
vec3 body_push(vec3 wvert, float hgt, float reach) {
	vec2 d = wvert.xz - player_pos.xz;
	float dist = length(d);
	float dy = wvert.y - player_pos.y;
	if (dist > reach || dy < -0.5 || dy > 2.2) { return vec3(0.0); }
	float k = (1.0 - dist / reach);
	k = k * k * (0.55 + 0.45 * player_pos.w);
	vec2 out_dir = dist > 0.001 ? d / dist : vec2(1.0, 0.0);
	return vec3(out_dir.x, -0.6, out_dir.y) * k * reach * 0.75 * clamp(hgt, 0.0, 1.0);
}
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vh = UV.y;
	// shrink toward the edge of the field so it melts into the painted ground
	float d = length(root.xz - centre.xz);
	float grow = 1.0 - smoothstep(radius * 0.65, radius, d);
	VERTEX.y *= grow;
	VERTEX.xz *= mix(0.4, 1.0, grow);
	// wind: waves rolling across the field downwind (owner, Dec 25: "wind comes in waves") — long wave fronts square to
	// the wind, broken up by noise so they wander, each one laying the grass over as it passes; a breeze stirs it, a gale
	// flattens it; a small flick on top keeps every tip alive
	float w = wind.z;
	vec2 wd = length(wind.xy) > 0.01 ? normalize(wind.xy) : vec2(1.0, 0.0);
	float along = dot(root.xz, wd) + vnoise(root.xz * 0.045) * 9.0;
	float speed = 2.2 + w * 6.0;
	float wave = pow(0.5 + 0.5 * sin(along * 0.22 - TIME * speed * 0.22), 3.0);
	float wave2 = pow(0.5 + 0.5 * sin(along * 0.61 - TIME * speed * 0.61 + 1.7), 4.0) * 0.35;
	float gust = vnoise(root.xz * 0.05 - wd * TIME * (0.4 + w * 2.0));
	vwave = clamp((wave + wave2) * (0.5 + gust), 0.0, 1.2);
	float flick = sin(TIME * (2.1 + w * 3.0) + root.x * 0.7 + root.z * 0.5 + UV.x * 9.0);
	float push = (0.12 + w * 1.5) * (0.25 + vwave * (1.0 + wind.w * 0.6)) + flick * (0.08 + w * 0.22);
	vec2 off = wd * push * 0.35 * vh * vh;
	// the push is in the world; each blade is turned and scaled, so take it into the blade's own frame
	vec3 wo = vec3(off.x, -length(off) * 0.35 * vh, off.y);   // laid over, the blade is shorter
	// and the player wading through parts it (weather.gd body_push)
	wo += body_push(root, vh * vh, 0.9);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * wo / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 1e-4);
	vblade = hash(root.xz + UV.x * 17.0);
	vtint = hash(root.xz) * 0.6 + vnoise(root.xz * 0.05) * 0.8;
	vkind = INSTANCE_CUSTOM.r;
}
void fragment() {
	// the blade roots in the ground's own colour (base_col is the cover's ground colour, set by the host) and lightens
	// toward the tip, so a tuft grows out of the sward rather than standing on it as a dark spike (Nov 28)
	bool crop = vkind > 0.4 && vkind < 0.6;
	bool rows = vkind > 0.3 && vkind < 0.4;   // a field's green rows: green whatever the season
	vec3 b = crop ? crop_base : (rows ? vec3(0.12, 0.2, 0.05) : base_col);
	vec3 t = crop ? crop_tip : (rows ? vec3(0.4, 0.55, 0.2) : tip_col);
	// owner, Dec 25: "Give grass dark roots, dark ground, never one green mix with in dry blades": each blade dark and
	// shadowed down at its root, its own green (yellow-green, blue-green, olive, picked per blade), some blades straw-dry
	// among the green, whole patches drier
	vec3 hue = vblade < 0.33 ? vec3(1.08, 1.04, 0.78) : (vblade < 0.66 ? vec3(0.86, 1.0, 1.05) : vec3(1.05, 0.95, 0.82));
	vec3 tt = t * (crop ? vec3(1.0) : hue);
	vec3 c = mix(b * 0.32, b, smoothstep(0.0, 0.3, vh));
	c = mix(c, tt, smoothstep(0.2, 1.0, vh));
	float dry_patch = smoothstep(0.8, 1.2, vtint);
	float dry_blade = step(0.8 - dry_patch * 0.35, fract(vblade * 13.7));
	c = mix(c, dry_col * mix(0.45, 1.05, vh), max(dry_patch * 0.45, dry_blade * 0.85) * (crop ? 0.2 : 1.0) * smoothstep(0.08, 0.35, vh) * dry_amt);
	c *= 0.82 + 0.3 * fract(vtint * 7.3);
	// a passing wave shows: the laid-over blades turn their paler undersides and the light runs across the field
	c *= 1.0 + 0.16 * vwave * vh;
	if (vkind > 0.6) { c *= 0.85; }   // the forest floor, under the canopy
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.35, 0.45, 0.15) * vh;   // sun through the blades
	AO = mix(0.25, 1.0, smoothstep(0.0, 0.6, vh));   // dark down among the roots
	AO_LIGHT_AFFECT = 0.6;
}
"""

func setup(grow: Callable, ground_at: Callable, base: Color, tip: Color, dry := Color(0.62, 0.56, 0.3), kind := Callable()) -> void:
	can_grow = grow
	ground = ground_at
	kind_at = kind
	var tier := Phone.tier()
	if tier == "low":
		visible = false
		set_process(false)
		return
	radius = 34.0 if tier in ["high", "ultra"] else 24.0
	spacing = 0.55 if tier in ["high", "ultra"] else 0.72
	if lush > 0.0:
		spacing *= 1.0 - 0.22 * lush
		radius += 4.0 * lush
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mat.set_shader_parameter("base_col", base)
	_mat.set_shader_parameter("tip_col", tip)
	_mat.set_shader_parameter("dry_col", dry)
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("dry_amt", 1.0 - 0.75 * lush)
	material_override = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = clump()
	multimesh.instance_count = 0
	name = "GrassField"
	if not flowers.is_empty():
		flower_field = MultiMeshInstance3D.new()
		flower_field.name = "FlowerField"
		flower_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fm := ShaderMaterial.new()
		fm.shader = Shader.new()
		fm.shader.code = FLOWER_SHADER
		fm.set_shader_parameter("radius", radius)
		flower_field.material_override = fm
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = flower()
		mm.instance_count = 0
		flower_field.multimesh = mm
		add_child(flower_field)

## the colours, when the season turns (region_3d.gd _apply_season)
func colours(base: Color, tip: Color, crop_base: Color, crop_tip: Color) -> void:
	if _mat:
		_mat.set_shader_parameter("base_col", base)
		_mat.set_shader_parameter("tip_col", tip)
		_mat.set_shader_parameter("crop_base", crop_base)
		_mat.set_shader_parameter("crop_tip", crop_tip)

## five tapered blades leaning out from a point, 0.35-0.6 m tall (UV.y = height along the blade)
static func clump() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k * TAU / 5.0 + 0.4 * k
		var h := 0.38 + 0.05 * ((k * 7) % 5)
		var lean := Vector3(cos(a), 0, sin(a)) * (0.08 + 0.03 * (k % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.016
		var off := Vector3(cos(a), 0, sin(a)) * 0.04
		var p0 := off - side
		var p1 := off + side
		var m0 := off - side * 0.6 + lean * 0.5 + Vector3(0, h * 0.55, 0)
		var m1 := off + side * 0.6 + lean * 0.5 + Vector3(0, h * 0.55, 0)
		var tip := off + lean + Vector3(0, h, 0)
		var n := Vector3(cos(a), 0.6, sin(a)).normalized()
		for v in [[p0, 0.0], [p1, 0.0], [m1, 0.55], [p0, 0.0], [m1, 0.55], [m0, 0.55], [m0, 0.55], [m1, 0.55], [tip, 1.0]]:
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / 5.0, float(v[1])))   # x: which blade (its own green, dry or not)
			st.add_vertex(v[0])
	return st.commit()

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or multimesh == null:
		return
	var c := cam.global_position
	# from high up (city view, flying) the blades would be a few pixels: leave the field empty
	var g: float = ground.call(c.x, c.z)
	if c.y - g > 30.0:
		if multimesh.instance_count > 0:
			multimesh.instance_count = 0
		if flower_field:
			flower_field.multimesh.instance_count = 0
		_last = Vector3(INF, 0, INF)
		return
	_mat.set_shader_parameter("centre", c)
	if flower_field:
		(flower_field.material_override as ShaderMaterial).set_shader_parameter("centre", c)
	if Vector2(c.x - _last.x, c.z - _last.z).length() < radius * 0.18:
		return
	_last = c
	_fill(c)

func _fill(c: Vector3) -> void:
	var xfs: Array[Transform3D] = []
	var kinds: PackedFloat32Array = []
	var fxf: Array[Transform3D] = []
	var fcol: PackedColorArray = []
	var i0 := floori((c.x - radius) / spacing)
	var i1 := ceili((c.x + radius) / spacing)
	var j0 := floori((c.z - radius) / spacing)
	var j1 := ceili((c.z + radius) / spacing)
	var r2 := radius * radius
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var hsh := _hash(i, j)
			var x := (i + fmod(hsh * 13.7, 1.0)) * spacing
			var z := (j + fmod(hsh * 71.3, 1.0)) * spacing
			if (x - c.x) * (x - c.x) + (z - c.z) * (z - c.z) > r2:
				continue
			if not can_grow.call(x, z):
				continue
			var kd := int(kind_at.call(x, z)) if kind_at.is_valid() else 1
			if kd == 0:
				continue   # bare (a ploughed field)
			var s := 0.55 + fmod(hsh * 5.1, 1.0) * 0.65
			var tall := (0.8 + fmod(hsh * 3.3, 1.0) * 0.5) * (1.0 + 0.45 * lush)
			if kd in [2, 4, 5, 6] or kd == 7 or kd == 8:
				# grain (2, 5) and stubble (4, 6) stand in the field's rows, on the ground's crests (terrain3d.gdshader i_crop:
				# every 0.85 m, at a quarter period), across x (2, 4) or z (5, 6); a host world offset aligns them
				var jit := (fmod(hsh * 9.1, 1.0) - 0.5) * 0.1
				if kd == 2 or kd == 4 or kd == 7:
					x = (round((x + world_off.x) / 0.85 - 0.25) + 0.25) * 0.85 - world_off.x + jit
				else:
					z = (round((z + world_off.y) / 0.85 - 0.25) + 0.25) * 0.85 - world_off.y + jit
				if kd == 2 or kd == 5:
					s = 0.8 + fmod(hsh * 5.1, 1.0) * 0.25
					tall = 1.9 + fmod(hsh * 3.3, 1.0) * 0.3
				elif kd == 7 or kd == 8:
					tall = 1.1
				else:
					tall = 0.45
			elif kd == 3 and fmod(hsh * 2.7, 1.0) < 0.5:
				continue   # the forest floor: half as much, in the shade
			var b := Basis(Vector3.UP, hsh * TAU).scaled(Vector3(s, s * tall, s))
			var gy: float = ground.call(x, z)
			xfs.append(Transform3D(b, Vector3(x, gy - 0.02, z)))
			# a wildflower, where the drifts run (meadow grass only, not crops or the forest floor)
			if not flowers.is_empty() and kd == 1:
				var drift := _drift(x + world_off.x, z + world_off.y)
				if drift > 0.5 and fmod(hsh * 17.3, 1.0) < flower_share * (drift - 0.5) * 2.0 + 0.02:
					var fs := 0.9 + fmod(hsh * 23.1, 1.0) * 0.6
					var fb := Basis(Vector3.UP, hsh * 91.0).scaled(Vector3(fs, fs * (0.85 + 0.5 * lush), fs))
					fxf.append(Transform3D(fb, Vector3(x + 0.11, gy - 0.02, z - 0.07)))
					fcol.append(flowers[int(fmod(hsh * 41.7 + drift * 3.0, 1.0) * flowers.size()) % flowers.size()])
			kinds.append(0.5 if kd in [2, 4, 5, 6] else (0.8 if kd == 3 else (0.35 if kd == 7 or kd == 8 else 0.2)))
	multimesh.instance_count = xfs.size()
	for k in xfs.size():
		multimesh.set_instance_transform(k, xfs[k])
		multimesh.set_instance_custom_data(k, Color(kinds[k], 0, 0, 0))
	if flower_field:
		flower_field.multimesh.instance_count = fxf.size()
		for k in fxf.size():
			flower_field.multimesh.set_instance_transform(k, fxf[k])
			flower_field.multimesh.set_instance_color(k, fcol[k])
	flowers_drawn = fxf.size()
	flower_points.resize(fxf.size())
	for k in fxf.size():
		flower_points[k] = fxf[k].origin

static func _hash(i: int, j: int) -> float:
	var h := (i * 73856093) ^ (j * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFFFFFF) / float(0x1000000)

var flowers_drawn := 0      # (tests)
var flower_points: PackedVector3Array = []     # (tests: the headless renderer keeps no MultiMesh transforms)

## where the wildflower drifts run (0..1, over 0.5 inside one): a low, lumpy value noise in world metres, so the same
## drifts lie in the same places every visit
static func _drift(wx: float, wz: float) -> float:
	var p := Vector2(wx, wz) / 23.0
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var a := _hash(int(i.x), int(i.y))
	var b := _hash(int(i.x) + 1, int(i.y))
	var c := _hash(int(i.x), int(i.y) + 1)
	var d := _hash(int(i.x) + 1, int(i.y) + 1)
	var n := lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)
	return n

## a wildflower: a thin stem and a flat head of five petals round a bright eye, ~0.66 m (UV.y: 0 root, 1 the head;
## UV.x > 0.5 the head)
static func flower() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.66          # above the lush grass's tips, so the heads show over the field
	var w := 0.013
	for q in [[Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w * 0.6, h, 0), Vector3(-w * 0.6, h, 0)], [Vector3(0, 0, -w), Vector3(0, 0, w), Vector3(0, h, w * 0.6), Vector3(0, h, -w * 0.6)]]:
		for v in [[q[0], 0.0], [q[1], 0.0], [q[2], 1.0], [q[0], 0.0], [q[2], 1.0], [q[3], 1.0]]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(0.0, float(v[1])))
			st.add_vertex(v[0])
	var top := Vector3(0, h, 0)
	var r := 0.13
	for k in 5:
		var a0 := k * TAU / 5.0
		var a1 := a0 + TAU / 10.0
		var a2 := a0 + TAU / 5.0
		var tip := top + Vector3(cos(a1) * r * 1.35, 0.012, sin(a1) * r * 1.35)
		var e0 := top + Vector3(cos(a0) * r * 0.35, 0.0, sin(a0) * r * 0.35)
		var e2 := top + Vector3(cos(a2) * r * 0.35, 0.0, sin(a2) * r * 0.35)
		for v in [[top, 0.55], [e0, 0.75], [tip, 1.0], [top, 0.55], [tip, 1.0], [e2, 0.75]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(float(v[1]), 1.0))
			st.add_vertex(v[0])
	return st.commit()

const FLOWER_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float radius = 26.0;
uniform vec3 centre = vec3(0.0);
global uniform vec4 wind;
varying float vh;
varying float vpet;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vh = UV.y;
	vpet = UV.x;
	float d = length(root.xz - centre.xz);
	float grow = 1.0 - smoothstep(radius * 0.6, radius * 0.95, d);
	VERTEX *= grow;
	float w = wind.z;
	vec2 wd = length(wind.xy) > 0.01 ? normalize(wind.xy) : vec2(1.0, 0.0);
	float sway = sin(TIME * (1.6 + w * 2.5) + root.x * 0.9 + root.z * 0.6) * (0.04 + w * 0.12) * vh;
	VERTEX.xz += (transpose(mat3(MODEL_MATRIX)) * vec3(wd.x, 0.0, wd.y)).xz * sway;
}
void fragment() {
	vec3 stem = vec3(0.16, 0.3, 0.08);
	vec3 petal = COLOR.rgb;
	vec3 eye = vec3(1.0, 0.82, 0.25);
	vec3 c = vpet > 0.5 ? (vpet < 0.65 ? eye : mix(petal * 0.8, petal, smoothstep(0.7, 1.0, vpet))) : stem * mix(0.4, 1.0, vh);
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	BACKLIGHT = vpet > 0.5 ? petal * 0.45 : vec3(0.1, 0.2, 0.05);
	EMISSION = vpet > 0.65 ? petal * 0.06 : vec3(0.0);
}
"""
