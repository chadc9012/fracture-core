extends RefCounted
## The seabed round Thalassia's dome and the life that moves over it (owner, Nov 29: "Work on both underwater terrain and
## underwater city"), after the Thalassia region board: Coral Reefs, Kelp Forests, Deep Trenches, Underwater Caves, Sunken
## Ruins and Fracture Zones. The ground itself is carved by scripts/world/seabed.gd; this dresses each of its seven lands
## from the same sector rules — coral and sponges on the Coralreef Range, swaying kelp in Kelpwood Valley, columns and arches
## on the Sunken Ruins' terraces, black smokers, tube worms and fracture crystals along the Abyssal Trench, rock arches and
## crystals in the Crystal Caverns, a creature's ribs in the Leviathan Basin, the Research Arcology's tower — and fish
## schools, jellyfish, manta rays, a whale, drifting marine snow and shafts of light over all of it.
##
## Everything repeated is a MultiMesh with one shader (the instance's colour rides in its custom data), everything one-off is
## merged per material, so the whole sea floor is a few dozen draws. The animals are moved by their shaders alone (no
## per-frame script): schools circle, bells pulse, rays flap, kelp sways. Counts scale with the device tier.

const Seabed := preload("res://scripts/world/seabed.gd")
const Phone := preload("res://scripts/phone.gd")

var _root: Node3D
var _h: Callable
var _dome := Vector2.ZERO
var _dome_r := 85.0
var _half := 160.0
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _batches := {}
var _budget := 1.0
## what was placed, by kind: the test (and the street-view shots) read this
var counts := {}

func build(root: Node3D, m: Dictionary, h: Callable, dome: Vector2, dome_r: float) -> void:
	_root = root
	_h = h
	_dome = dome
	_dome_r = dome_r
	_half = float(m.bounds.span) / 2.0
	_rng.seed = 4421
	match Phone.tier():
		"low":
			_budget = 0.4
		"medium":
			_budget = 0.7
		_:
			_budget = 1.0
	_reef()
	_kelp()
	_ruins()
	_trench()
	_caverns()
	_basin()
	_arcology()
	_scatter()
	_flush()
	_fish()
	_jellies()
	_giants()
	_snow()
	_shafts()
	_bubbles()

# ---------------------------------------------------------------- shaders

const REEF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float glow = 0.25;
uniform float sway = 0.0;
uniform float rough = 0.7;
uniform float tip = 0.0;
varying vec3 vcol;
varying vec3 wp;
varying vec3 wn;
uniform float caus = 0.5;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	vcol = INSTANCE_CUSTOM.rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (sway > 0.0) {
		float h = COLOR.r;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float ph = TIME * 0.9 + w.x * 0.31 + w.z * 0.27;
		VERTEX.x += sin(ph) * sway * h * h;
		VERTEX.z += cos(ph * 0.8 + 1.3) * sway * h * h * 0.7;
	}
}
void fragment() {
	float g = mix(0.55, 1.0, UV.y);
	// surface grain: mottling, pits and polyp dots in world space so every instance differs, plus the sun's net on top faces
	float mott = n3(wp * 0.9) * 0.6 + n3(wp * 3.1) * 0.3 + n3(wp * 9.0) * 0.1;
	float dots = smoothstep(0.62, 0.8, n3(wp * 7.0));
	vec3 c = vcol * g * (0.8 + 0.6 * mott) * (1.0 - 0.28 * dots);
	c = mix(c, c * vec3(1.15, 1.05, 0.9), smoothstep(0.55, 0.9, n3(wp * 0.35)));
	float k1 = 1.0 - abs(n3(vec3(wp.x * 0.33 + TIME * 0.17, wp.z * 0.33 - TIME * 0.11, 3.0)) * 2.0 - 1.0);
	float k2 = 1.0 - abs(n3(vec3(wp.x * 0.47 - TIME * 0.13, wp.z * 0.47 + TIME * 0.19, 9.0)) * 2.0 - 1.0);
	c += vec3(0.3, 0.65, 0.7) * pow(k1 * k2, 6.0) * 1.5 * caus * clamp(wn.y, 0.0, 1.0);
	c = mix(c, vec3(1.0, 0.95, 0.85), tip * smoothstep(0.82, 1.0, UV.y));
	ALBEDO = c;
	EMISSION = c * glow * (0.6 + 0.8 * UV.y);
	ROUGHNESS = rough;
}
"""

const ORBIT_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 body : source_color = vec3(0.7, 0.8, 0.9);
uniform vec3 belly : source_color = vec3(0.9, 0.95, 1.0);
uniform float glow = 0.35;
uniform float flap = 0.0;
uniform float wag = 0.0;
uniform float wag_speed = 7.0;
uniform float sweep = 1.0;
uniform float length_m = 1.0;
varying float vup;
varying float vlamp;
varying vec3 icol;
varying float zpos;
uniform float tint_mix = 0.0;
uniform int pattern = 0;
uniform float lamp_gain = 2.5;
void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float rad = INSTANCE_CUSTOM.y;
	float spd = INSTANCE_CUSTOM.z;
	float yo = INSTANCE_CUSTOM.w;
	float a = TIME * spd + ph;
	vec3 v = VERTEX;
	float side = v.x;
	v.y += flap * sin(TIME * 1.7 - abs(side) * 0.45 + ph) * abs(side);
	v.x += wag * sin(TIME * wag_speed + v.z * 3.5 + ph) * smoothstep(0.0, 1.0, (v.z / length_m) * 0.5 + 0.5) * 0.6;
	float yaw = -a + 1.5707963 + (spd < 0.0 ? 3.1415927 : 0.0);
	mat3 ry = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	vec3 off = vec3(cos(a) * rad, yo + sin(a * 1.7 + ph) * sweep, sin(a) * rad);
	icol = COLOR.rgb;
	zpos = VERTEX.z;
	float sc = length(MODEL_MATRIX[0].xyz);
	VERTEX = ry * v + off / sc;
	NORMAL = ry * NORMAL;
	vup = NORMAL.y;
	vlamp = UV.x;
}
void fragment() {
	vec3 b0 = mix(body, icol, tint_mix);
	vec3 c = mix(b0, belly, smoothstep(0.1, -0.5, vup));
	if (pattern == 1) {
		c = mix(c, vec3(0.97, 0.97, 0.95), smoothstep(0.55, 0.62, abs(sin(zpos * 16.0 + 0.6))) * step(-0.25, zpos) * step(zpos, 0.3));
		c *= 1.0 - 0.7 * smoothstep(0.82, 0.9, abs(sin(zpos * 16.0 + 0.6))) * step(-0.25, zpos) * step(zpos, 0.3);
	} else if (pattern == 2) {
		float sp = sin(zpos * 31.0) * sin(vup * 9.0 + zpos * 17.0);
		c *= 1.0 - 0.35 * smoothstep(0.55, 0.75, sp) * smoothstep(0.25, -0.2, vup);
	} else if (pattern == 3) {
		c = mix(c, c * 0.45, smoothstep(0.1, 0.4, vup) * 0.8);
		c += vec3(0.4, 0.7, 1.0) * smoothstep(0.93, 1.0, sin(zpos * 22.0)) * 0.4 * smoothstep(0.0, 0.3, vup);
	}
	// eye: a dark bead near the snout on each flank
	c = mix(c, vec3(0.02), smoothstep(0.03, 0.015, length(vec2(abs(zpos + 0.36), vup * 0.4))) * step(-0.43, zpos) * step(zpos, -0.3));
	ALBEDO = c;
	EMISSION = c * glow + vec3(1.0, 0.85, 0.35) * vlamp * lamp_gain;
	ROUGHNESS = 0.55;
}
"""

const JELLY_SHADER := """
shader_type spatial;
render_mode cull_disabled, blend_add, unshaded, depth_draw_never;
uniform float size = 1.0;
varying float vh;
varying vec3 vcol;
void vertex() {
	float ph = INSTANCE_CUSTOM.a;
	vcol = INSTANCE_CUSTOM.rgb;
	float pulse = 0.5 + 0.5 * sin(TIME * 1.6 + ph * 6.28);
	vec3 v = VERTEX;
	vh = clamp(-v.y / 3.0 + 0.0, 0.0, 1.0);
	v.xz *= 1.0 + 0.12 * pulse * (v.y > -0.05 ? 1.0 : 0.0);
	v.y *= 0.9 + 0.2 * (1.0 - pulse);
	v.xz += vec2(sin(TIME * 0.7 + ph * 9.0 + v.y * 1.4), cos(TIME * 0.6 + ph * 5.0 + v.y * 1.2)) * 0.06 * clamp(-v.y, 0.0, 6.0);
	VERTEX = v;
}
void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = vcol * (0.35 + 0.9 * fres) * (1.0 - vh * 0.6);
	ALPHA = (0.5 + 0.45 * fres - vh * 0.3) * smoothstep(1.5, 9.0, length(VERTEX));
}
"""

const SNOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float box = 90.0;
void vertex() {
	vec3 base = vec3(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z) * box;
	vec3 drift = vec3(sin(TIME * 0.21 + base.y), -0.35, cos(TIME * 0.17 + base.x)) * 1.0;
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 p = base + drift * TIME;
	p = cam + (mod(p - cam + box * 0.5, box) - box * 0.5);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 w = p + (right * VERTEX.x + up * VERTEX.y) * (0.5 + INSTANCE_CUSTOM.w);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = smoothstep(1.0, 0.25, d) * 0.55;
	ALBEDO = vec3(0.75, 0.9, 1.0) * a;
	ALPHA = a;
}
"""

const SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 col : source_color = vec3(0.45, 0.85, 1.0);
uniform float strength = 0.1;
void fragment() {
	float edge = 1.0 - abs(UV.x - 0.5) * 2.0;
	float fall = pow(UV.y, 0.8);
	float shim = 0.75 + 0.25 * sin(TIME * 0.6 + UV.x * 9.0);
	ALBEDO = col;
	ALPHA = clamp(edge * edge * fall * shim * strength, 0.0, 1.0);
}
"""

func _shader_mat(code: String, params := {}) -> ShaderMaterial:
	var key := str(code.hash()) + str(params)
	if _mats.has(key):
		return _mats[key]
	var sh := Shader.new()
	sh.code = code
	var mt := ShaderMaterial.new()
	mt.shader = sh
	for k in params:
		mt.set_shader_parameter(k, params[k])
	_mats[key] = mt
	return mt

static func _bounds_of(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var bb := mi.transform * mi.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out

static func _shader_mat_static(code: String, params: Dictionary, cache: Dictionary) -> ShaderMaterial:
	var key := str(code.hash()) + str(params)
	if cache.has(key):
		return cache[key]
	var sh := Shader.new()
	sh.code = code
	var mt := ShaderMaterial.new()
	mt.shader = sh
	for k in params:
		mt.set_shader_parameter(k, params[k])
	cache[key] = mt
	return mt

func _std(key: String, col: Color, glow := 0.0, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = rough
	mt.metallic = metal
	if glow > 0.0:
		mt.emission_enabled = true
		mt.emission = col
		mt.emission_energy_multiplier = glow
	_mats[key] = mt
	return mt

# ---------------------------------------------------------------- placing helpers

func _g(p: Vector2) -> float:
	return float(_h.call(p.x, p.y))

func _put(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var key := str(mat.get_instance_id()) + mesh.get_class()
	if not _batches.has(key):
		_batches[key] = {"mat": mat, "items": []}
	_batches[key].items.append([mesh, Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)])

func _flush() -> void:
	for key in _batches:
		var st := SurfaceTool.new()
		for piece in _batches[key].items:
			st.append_from(piece[0], 0, piece[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _batches[key].mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
	_batches.clear()

func _n(kind: String, n: int) -> int:
	return maxi(int(round(n * _budget)), 1)

## one MultiMesh of `xf` transforms with a colour each (in the instance's custom data)
func _multi(kind: String, mesh: Mesh, xf: Array[Transform3D], cols: Array[Color], mat: Material, range_m := 0.0) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, cols[i] if i < cols.size() else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_m > 0.0:
		mi.visibility_range_end = range_m
	_root.add_child(mi)
	counts[kind] = int(counts.get(kind, 0)) + xf.size()

func _light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy * (0.6 + 0.4 * _budget)
	l.omni_range = rng
	l.shadow_enabled = false
	_root.add_child(l)
	counts["lights"] = int(counts.get("lights", 0)) + 1

# ---------------------------------------------------------------- mesh makers (SurfaceTool, one mesh each)

static func _frame(dir: Vector3) -> Basis:
	var up := dir.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)

## a tapered tube from a to b; `h0` / `h1` are the height fraction written to the vertex colour and UV.y (the shader's sway
## and shading read them)
static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, seg: int, h0: float, h1: float) -> void:
	var bs := _frame(b - a)
	for s in seg:
		var a0 := TAU * s / seg
		var a1 := TAU * (s + 1) / seg
		var d0 := bs * Vector3(cos(a0), 0, sin(a0))
		var d1 := bs * Vector3(cos(a1), 0, sin(a1))
		var v := [[a + d0 * r0, d0, h0, float(s) / seg], [a + d1 * r0, d1, h0, float(s + 1) / seg], [b + d1 * r1, d1, h1, float(s + 1) / seg], [b + d0 * r1, d0, h1, float(s) / seg]]
		for idx in [0, 1, 2, 0, 2, 3]:
			var e: Array = v[idx]
			st.set_color(Color(e[2], 0, 0))
			st.set_uv(Vector2(e[3], e[2]))
			st.set_normal(e[1])
			st.add_vertex(e[0])

static func _cap(st: SurfaceTool, tip: Vector3, base: Vector3, r: float, seg: int, h0: float, h1: float) -> void:
	_tube(st, base, tip, r, 0.0, seg, h0, h1)

static func _branch(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, dir: Vector3, length: float, r: float, depth: int, h0: float, kids: int) -> void:
	var tip := at + dir * length
	var h1 := minf(h0 + length / 4.0, 1.0)
	_tube(st, at, tip, r, r * 0.68, 5, h0, h1)
	if depth <= 0:
		_cap(st, tip + dir * r * 1.4, tip, r * 0.68, 5, h1, minf(h1 + 0.05, 1.0))
		return
	for k in kids:
		var side := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.6), rng.randf_range(-1, 1)).normalized()
		var nd := (dir + side * 0.75).normalized()
		_branch(st, rng, tip, nd, length * rng.randf_range(0.62, 0.8), r * 0.66, depth - 1, h1, kids)

func _branching_coral(seed_v: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var lean := Vector3(r.randf_range(-0.5, 0.5), 1.0, r.randf_range(-0.5, 0.5)).normalized()
		_branch(st, r, Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3)), lean, 1.0, 0.16, 3, 0.0, 2)
	return st.commit()

func _fan_branch(st: SurfaceTool, r: RandomNumberGenerator, at: Vector3, ang: float, length: float, rad: float, depth: int, h0: float) -> void:
	# a sea fan: branches that fork in one plane (x/y), thinning, with a slight ripple in z
	var dir := Vector3(sin(ang), cos(ang), r.randf_range(-0.08, 0.08)).normalized()
	var tip := at + dir * length
	var h1 := minf(h0 + length / 2.4, 1.0)
	_tube(st, at, tip, rad, rad * 0.7, 4, h0, h1)
	if depth <= 0:
		return
	for k in 2:
		_fan_branch(st, r, tip, ang + (0.5 if k == 0 else -0.5) + r.randf_range(-0.15, 0.15), length * r.randf_range(0.66, 0.8), rad * 0.7, depth - 1, h1)
	if depth > 1 and r.randf() < 0.6:
		_fan_branch(st, r, tip, ang + r.randf_range(-0.12, 0.12), length * 0.75, rad * 0.7, depth - 2, h1)

func _fan_coral() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 55
	for k in 5:
		_fan_branch(st, r, Vector3((k - 2) * 0.1, 0, 0), (k - 2) * 0.32, 0.5, 0.045, 4, 0.0)
	return st.commit()

func _lump(seed_v: int, ridges: float, squash: float) -> Mesh:
	## a rounded lump: a sphere with `ridges` ripples (brain coral) or a rocky noise (ridges = 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 9
	var segs := 14
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * i / rings
		var row: Array = []
		for j in segs + 1:
			var lon := TAU * j / segs
			var dir := Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon))
			var rr := 1.0
			if ridges > 0.0:
				rr += 0.07 * sin(lat * ridges) * sin(lon * ridges * 0.8)
			else:
				rr += (Seabed.noise(dir.x * 2.2 + seed_v, dir.z * 2.2 + dir.y * 1.7, seed_v) - 0.5) * 0.7
			row.append(dir * rr * Vector3(1, squash, 1))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_color(Color(0, 0, 0))
				st.set_uv(Vector2(0.5, clampf(e.y * 0.5 + 0.5, 0.0, 1.0)))
				st.set_normal((e / Vector3(1, squash, 1)).normalized())
				st.add_vertex(e)
	return st.commit()

func _kelp_blade() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 7
	for i in segs:
		var f0 := float(i) / segs
		var f1 := float(i + 1) / segs
		var w0 := 0.16 * (1.0 - f0 * 0.75)
		var w1 := 0.16 * (1.0 - f1 * 0.75)
		var x0 := sin(f0 * 2.6) * 0.18
		var x1 := sin(f1 * 2.6) * 0.18
		var q := [Vector3(x0 - w0, f0, 0), Vector3(x0 + w0, f0, 0), Vector3(x1 + w1, f1, 0), Vector3(x1 - w1, f1, 0)]
		var f := [f0, f0, f1, f1]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(f[idx], 0, 0))
			st.set_uv(Vector2(float(idx == 1 or idx == 2), f[idx]))
			st.set_normal(Vector3.BACK)
			st.add_vertex(q[idx])
	return st.commit()

func _grass_tuft() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	for k in 7:
		var a := r.randf() * TAU
		var lean := Vector3(cos(a) * 0.25, 1.0, sin(a) * 0.25).normalized()
		var base := Vector3(cos(a) * 0.12, 0, sin(a) * 0.12)
		_tube(st, base, base + lean * r.randf_range(0.55, 1.0), 0.035, 0.0, 3, 0.0, 1.0)
	return st.commit()

func _crystal_cluster(seed_v: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var dir := Vector3(r.randf_range(-0.55, 0.55), 1.0, r.randf_range(-0.55, 0.55)).normalized()
		var len := r.randf_range(0.7, 1.7) if k > 0 else 2.2
		var rad := r.randf_range(0.12, 0.22)
		var base := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
		var mid := base + dir * len * 0.75
		_tube(st, base, mid, rad, rad * 0.9, 6, 0.0, 0.75)
		_cap(st, base + dir * len, mid, rad * 0.9, 6, 0.75, 1.0)
	return st.commit()

func _column(broken: bool, flutes := 12) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	for i in rings:
		var f0 := float(i) / rings
		var f1 := float(i + 1) / rings
		var y0 := f0
		var y1 := f1
		for s in flutes:
			var a0 := TAU * s / flutes
			var a1 := TAU * (s + 1) / flutes
			var am := (a0 + a1) * 0.5
			var wob := 1.0 - 0.07 * (1.0 if s % 2 == 0 else 0.0)
			var rad0 := 0.5 * (1.0 - 0.12 * f0) * wob
			var rad1 := 0.5 * (1.0 - 0.12 * f1) * wob
			var top0 := y0
			var top1 := y1
			if broken:
				top0 = y0 * (1.0 - 0.35 * maxf(0.0, cos(am)) * f0)
				top1 = y1 * (1.0 - 0.35 * maxf(0.0, cos(am)) * f1)
			var p := [Vector3(cos(a0) * rad0, top0, sin(a0) * rad0), Vector3(cos(a1) * rad0, top0, sin(a1) * rad0), Vector3(cos(a1) * rad1, top1, sin(a1) * rad1), Vector3(cos(a0) * rad1, top1, sin(a0) * rad1)]
			var nrm := Vector3(cos(am), 0, sin(am))
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(0, 0, 0))
				st.set_uv(Vector2(0.5, top0 if idx < 2 else top1))
				st.set_normal(nrm)
				st.add_vertex(p[idx])
	return st.commit()

# ---------------------------------------------------------------- the seven lands

func _spots(id: String, n: int, seed_v: int, min_r := 0.0, max_r := 1.0e9) -> Array[Vector2]:
	return Seabed.spots(id, _n(id, n), seed_v, _dome_r, _half, min_r, max_r)

func _colors(palette: Array, n: int) -> Array[Color]:
	var out: Array[Color] = []
	for i in n:
		var c: Color = palette[_rng.randi() % palette.size()]
		out.append(c.lerp(Color.WHITE, _rng.randf() * 0.12))
	return out

func _xf(p: Vector2, scale: Vector3, yaw := -1.0, sink := 0.0) -> Transform3D:
	var y := _g(p) - sink
	return Transform3D(Basis(Vector3.UP, (_rng.randf() * TAU) if yaw < 0.0 else yaw).scaled(scale), Vector3(p.x, y, p.y))

func _reef() -> void:
	var coral_mat := _shader_mat(REEF_SHADER, {"glow": 0.45, "rough": 0.6, "tip": 0.0})
	var palette := [Color(0.98, 0.42, 0.36), Color(0.95, 0.25, 0.6), Color(0.62, 0.35, 0.95), Color(0.2, 0.85, 0.8), Color(0.98, 0.78, 0.25), Color(0.95, 0.55, 0.2)]
	for variant in 3:
		var xf: Array[Transform3D] = []
		for p in _spots("coral", 70, 100 + variant):
			var s := _rng.randf_range(1.4, 3.6)
			xf.append(_xf(p, Vector3(s, s * _rng.randf_range(0.9, 1.5), s)))
		_multi("coral", _branching_coral(10 + variant), xf, _colors(palette, xf.size()), coral_mat, 190.0)
	var fans: Array[Transform3D] = []
	for p in _spots("coral", 70, 120):
		var s := _rng.randf_range(1.2, 3.0)
		fans.append(_xf(p, Vector3(s, s, s)))
	_multi("coral_fan", _fan_coral(), fans, _colors([Color(0.9, 0.3, 0.7), Color(0.55, 0.4, 0.95), Color(0.95, 0.5, 0.35)], fans.size()), coral_mat, 170.0)
	var brains: Array[Transform3D] = []
	for p in _spots("coral", 60, 121):
		var s := _rng.randf_range(0.9, 2.6)
		brains.append(_xf(p, Vector3(s, s, s), -1.0, s * 0.25))
	_multi("brain", _lump(3, 14.0, 0.7), brains, _colors([Color(0.9, 0.7, 0.4), Color(0.6, 0.85, 0.55), Color(0.85, 0.5, 0.55)], brains.size()), coral_mat, 150.0)
	# the range's own rock: crests of dark stone the coral grows on
	var rocks: Array[Transform3D] = []
	for p in _spots("coral", 36, 122, 105.0):
		var s := _rng.randf_range(3.0, 8.5)
		rocks.append(_xf(p, Vector3(s, s * _rng.randf_range(0.8, 1.8), s), -1.0, s * 0.3))
	_multi("reef_rock", _lump(5, 0.0, 1.0), rocks, _colors([Color(0.28, 0.33, 0.4), Color(0.22, 0.3, 0.34)], rocks.size()), _shader_mat(REEF_SHADER, {"glow": 0.04, "rough": 0.95}), 210.0)
	# tube sponges: clusters of hollow-looking pipes, teal and yellow
	var sponges: Array[Transform3D] = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 77
	for k in 5:
		var base := Vector3(r2.randf_range(-0.35, 0.35), 0, r2.randf_range(-0.35, 0.35))
		_tube(st, base, base + Vector3(r2.randf_range(-0.12, 0.12), r2.randf_range(0.9, 1.8), 0), 0.2, 0.17, 7, 0.0, 1.0)
	for p in _spots("coral", 44, 123):
		var s := _rng.randf_range(0.8, 2.0)
		sponges.append(_xf(p, Vector3(s, s, s)))
	_multi("sponge", st.commit(), sponges, _colors([Color(0.95, 0.8, 0.3), Color(0.3, 0.85, 0.8), Color(0.85, 0.4, 0.55)], sponges.size()), _shader_mat(REEF_SHADER, {"glow": 0.3, "rough": 0.7, "tip": 0.35}), 150.0)

func _kelp() -> void:
	var kelp_mat := _shader_mat(REEF_SHADER, {"glow": 0.22, "sway": 1.4, "rough": 0.8})
	var xf: Array[Transform3D] = []
	for p in _spots("kelp", 900, 200):
		var hh := _rng.randf_range(7.0, 19.0)
		xf.append(_xf(p, Vector3(_rng.randf_range(0.8, 1.6), hh, 1.0)))
	# outside the valley a thin scatter of single stalks along the whole belt
	for k in _n("kelp", 90):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(_dome_r + 10.0, _half * 1.2)
		var p := Vector2(cos(a), sin(a)) * d
		if absf(p.x) < _half - 3.0 and absf(p.y) < _half - 3.0 and Seabed.sector_at(p).id != "trench":
			xf.append(_xf(p, Vector3(_rng.randf_range(0.8, 1.4), _rng.randf_range(4.0, 11.0), 1.0)))
	_multi("kelp", _kelp_blade(), xf, _colors([Color(0.18, 0.55, 0.28), Color(0.25, 0.62, 0.3), Color(0.35, 0.6, 0.2), Color(0.15, 0.5, 0.4)], xf.size()), kelp_mat, 230.0)
	var gr: Array[Transform3D] = []
	for p in _spots("kelp", 380, 201):
		var s := _rng.randf_range(0.9, 1.8)
		gr.append(_xf(p, Vector3(s, s * _rng.randf_range(0.8, 1.6), s)))
	_multi("seagrass", _grass_tuft(), gr, _colors([Color(0.3, 0.7, 0.4), Color(0.45, 0.75, 0.35), Color(0.25, 0.6, 0.5)], gr.size()), _shader_mat(REEF_SHADER, {"glow": 0.2, "sway": 0.5, "rough": 0.8}), 110.0)
	# kelp has a few drifting lights in it: glow-spores
	for k in 3:
		var sp := _spots("kelp", 3, 210 + k)
		if sp.size() > 0:
			_light(Vector3(sp[0].x, _g(sp[0]) + 5.0, sp[0].y), Color(0.45, 1.0, 0.7), 2.2, 24.0)

func _ruins() -> void:
	var stone := _std("ruin_stone", Color(0.4, 0.5, 0.52), 0.05, 0.9)
	var moss := _std("ruin_moss", Color(0.2, 0.42, 0.34), 0.0, 0.95)
	var rune := _std("ruin_rune", Color(0.3, 0.95, 1.0), 2.4, 0.4)
	var col_ok := _column(false)
	var col_br := _column(true)
	var tr: Array[Vector2] = _spots("ruins", 34, 300, 100.0)
	for i in tr.size():
		var p: Vector2 = tr[i]
		var hgt := _rng.randf_range(5.0, 11.0)
		var broken := _rng.randf() < 0.5
		var y := _g(p)
		_put(col_br if broken else col_ok, Vector3(p.x, y - 0.3, p.y), stone if i % 3 else moss, Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf() * TAU, _rng.randf_range(-0.05, 0.05)), Vector3(1.5, hgt * (0.6 if broken else 1.0), 1.5))
		if not broken:
			_put(_box(2.4, 0.6, 2.4), Vector3(p.x, y + hgt - 0.1, p.y), stone)   # capital
		_put(_box(2.3, 0.5, 2.3), Vector3(p.x, y - 0.1, p.y), stone)         # plinth
		if i % 6 == 0:
			counts["rune"] = int(counts.get("rune", 0)) + 1
			_put(_box(0.3, 1.8, 0.1), Vector3(p.x + 1.3, y + 1.5, p.y), rune)
	# arches: two columns and a lintel, standing in the courts
	for i in _n("arch", 5):
		var sp := _spots("ruins", 1, 340 + i, 105.0)
		if sp.is_empty():
			continue
		var p: Vector2 = sp[0]
		var yaw := _rng.randf() * TAU
		var axis := Vector2(cos(yaw), sin(yaw))
		var y := _g(p)
		for sgn in [-1.0, 1.0]:
			var q: Vector2 = p + axis * 4.5 * sgn
			_put(col_ok, Vector3(q.x, _g(q) - 0.3, q.y), stone, Vector3(0, _rng.randf() * TAU, 0), Vector3(1.8, 12.0, 1.8))
		_put(_box(11.0, 1.4, 2.4), Vector3(p.x, y + 11.6, p.y), stone, Vector3(0, -yaw, 0))
		_put(_box(10.0, 0.5, 2.0), Vector3(p.x, y + 12.5, p.y), moss, Vector3(0, -yaw, 0))
	# walls and steps: low ruined courses on the terraces
	for p in _spots("ruins", 22, 350, 100.0):
		var yaw := _rng.randf() * PI
		var len := _rng.randf_range(5.0, 12.0)
		var hh := _rng.randf_range(1.2, 3.8)
		_put(_box(len, hh, 1.2), Vector3(p.x, _g(p) + hh * 0.4, p.y), stone if _rng.randf() < 0.7 else moss, Vector3(0, yaw, 0))
	# the great gate: a colossal broken ring half-sunk in the sand, its rune light the one bright thing there
	var gp := _spots("ruins", 1, 360, 125.0, 150.0)
	if gp.size() > 0:
		var g: Vector2 = gp[0]
		var y := _g(g)
		for k in 14:
			var a := PI * (0.05 + 0.9 * float(k) / 13.0)
			_put(_box(2.4, 3.6, 2.8), Vector3(g.x + cos(a) * 9.0, y + sin(a) * 9.0 - 1.0, g.y), stone, Vector3(0, 0, a - PI * 0.5))
		_light(Vector3(g.x, y + 6.0, g.y), Color(0.35, 0.95, 1.0), 2.6, 26.0)
		for k in 7:
			var a2 := PI * (0.1 + 0.8 * float(k) / 6.0)
			_put(_box(0.5, 1.0, 0.2), Vector3(g.x + cos(a2) * 7.2, y + sin(a2) * 7.2 - 1.0, g.y - 1.5), rune, Vector3(0, 0, a2 - PI * 0.5))

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _trench() -> void:
	# black smokers along the lip, with a plume each; tube worms round their feet
	var vent_mat := _std("vent_rock", Color(0.1, 0.11, 0.13), 0.0, 0.95)
	var hot := _std("vent_hot", Color(1.0, 0.45, 0.15), 3.0, 0.5)
	var vents := _spots("trench", 7, 400, _dome_r + 30.0)
	var vent_count := mini(vents.size(), maxi(2, int(round(6.0 * _budget))))
	for i in vent_count:
		var p: Vector2 = vents[i]
		var y := _g(p)
		var hgt := _rng.randf_range(4.0, 9.0)
		var chim := CylinderMesh.new()
		chim.top_radius = 0.55
		chim.bottom_radius = 1.7
		chim.height = hgt
		chim.radial_segments = 8
		chim.rings = 1
		_put(chim, Vector3(p.x, y + hgt * 0.5 - 0.4, p.y), vent_mat)
		var lip := CylinderMesh.new()
		lip.top_radius = 0.62
		lip.bottom_radius = 0.62
		lip.height = 0.25
		lip.radial_segments = 8
		_put(lip, Vector3(p.x, y + hgt - 0.35, p.y), hot)
		_plume(Vector3(p.x, y + hgt, p.y))
		if i < 3:
			_light(Vector3(p.x, y + hgt + 1.0, p.y), Color(1.0, 0.5, 0.2), 3.4, 22.0)
	# tube worms: red-and-white stalks in tufts
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 41
	for k in 14:
		var base := Vector3(r2.randf_range(-0.6, 0.6), 0, r2.randf_range(-0.6, 0.6))
		_tube(st, base, base + Vector3(r2.randf_range(-0.25, 0.25), r2.randf_range(1.0, 2.2), r2.randf_range(-0.25, 0.25)), 0.07, 0.05, 4, 0.0, 1.0)
	var worms: Array[Transform3D] = []
	for p in _spots("trench", 80, 401, _dome_r + 24.0):
		var s := _rng.randf_range(0.8, 1.6)
		worms.append(_xf(p, Vector3(s, s, s)))
	_multi("tube_worm", st.commit(), worms, _colors([Color(0.9, 0.2, 0.2), Color(0.95, 0.4, 0.3)], worms.size()), _shader_mat(REEF_SHADER, {"glow": 0.5, "tip": 0.9, "rough": 0.6, "sway": 0.25}), 140.0)
	# the trench walls' rock, and the fracture crystals in its floor (violet: the zone the Fracture reached)
	var rocks: Array[Transform3D] = []
	for p in _spots("trench", 44, 402, _dome_r + 20.0):
		var s := _rng.randf_range(2.5, 7.5)
		rocks.append(_xf(p, Vector3(s, s * _rng.randf_range(0.9, 2.2), s), -1.0, s * 0.3))
	_multi("trench_rock", _lump(9, 0.0, 1.0), rocks, _colors([Color(0.12, 0.14, 0.2), Color(0.16, 0.14, 0.24)], rocks.size()), _shader_mat(REEF_SHADER, {"glow": 0.03, "rough": 0.95}), 200.0)
	var crys: Array[Transform3D] = []
	for p in _spots("trench", 42, 403, _dome_r + 24.0):
		var s := _rng.randf_range(1.4, 4.2)
		crys.append(_xf(p, Vector3(s, s, s)))
	_multi("fracture_crystal", _crystal_cluster(17), crys, _colors([Color(0.68, 0.3, 1.0), Color(0.5, 0.35, 1.0), Color(0.9, 0.35, 0.95)], crys.size()), _shader_mat(REEF_SHADER, {"glow": 1.6, "tip": 0.45, "rough": 0.25}), 220.0)
	for p in _spots("trench", 3, 404, _dome_r + 30.0):
		_light(Vector3(p.x, _g(p) + 3.0, p.y), Color(0.65, 0.35, 1.0), 3.0, 26.0)

func _plume(at: Vector3) -> void:
	var pt := GPUParticles3D.new()
	pt.position = at
	pt.amount = maxi(int(26.0 * _budget), 8)
	pt.lifetime = 6.0
	pt.local_coords = false
	pt.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 40, 24))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 10.0
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.25, 0.0, 0.1)
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.damping_min = 0.4
	pm.damping_max = 0.7
	pt.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.albedo_color = Color(0.04, 0.05, 0.07, 0.38)
	q.material = mt
	pt.draw_pass_1 = q
	_root.add_child(pt)
	counts["plumes"] = int(counts.get("plumes", 0)) + 1

func _caverns() -> void:
	var rock := _std("cave_rock", Color(0.24, 0.28, 0.34), 0.0, 0.95)
	# rock arches: a half ring of stone you can swim through, with cave mouths dark under them
	for i in _n("cave_arch", 7):
		var sp := _spots("caverns", 1, 500 + i, 100.0)
		if sp.is_empty():
			continue
		var p: Vector2 = sp[0]
		var yaw := _rng.randf() * PI
		var ax := Vector2(cos(yaw), sin(yaw))
		var w := _rng.randf_range(7.0, 13.0)
		var tall := _rng.randf_range(5.5, 10.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 16
		for k in steps:
			var a0 := PI * k / steps
			var a1 := PI * (k + 1) / steps
			var rr0 := 2.2 + 0.9 * Seabed.noise(k * 0.7 + i * 3.1, 1.3, 61)
			var rr1 := 2.2 + 0.9 * Seabed.noise((k + 1) * 0.7 + i * 3.1, 1.3, 61)
			_tube(st, Vector3(cos(a0) * w, sin(a0) * tall, 0), Vector3(cos(a1) * w, sin(a1) * tall, 0), rr0, rr1, 7, 0.5, 0.5)
		var y := _g(p)
		_put(st.commit(), Vector3(p.x, y - 1.2, p.y), rock, Vector3(0, -yaw, 0))
		_put(_lump(7 + i, 0.0, 1.2) if false else SphereMesh.new(), Vector3(p.x + ax.x * w, y - 1.0, p.y + ax.y * w), rock, Vector3.ZERO, Vector3(3.6, 3.0, 3.6))
		_put(SphereMesh.new(), Vector3(p.x - ax.x * w, y - 1.0, p.y - ax.y * w), rock, Vector3.ZERO, Vector3(3.6, 3.0, 3.6))
	# stone humps and spires round the caverns
	var rocks: Array[Transform3D] = []
	for p in _spots("caverns", 54, 520, 100.0):
		var s := _rng.randf_range(2.5, 8.0)
		rocks.append(_xf(p, Vector3(s, s * _rng.randf_range(0.9, 2.4), s), -1.0, s * 0.25))
	_multi("cave_stone", _lump(13, 0.0, 1.0), rocks, _colors([Color(0.22, 0.27, 0.33), Color(0.2, 0.24, 0.3)], rocks.size()), _shader_mat(REEF_SHADER, {"glow": 0.04, "rough": 0.95}), 210.0)
	# crystals: cyan and teal clusters, the caverns' own light
	var crys: Array[Transform3D] = []
	for p in _spots("caverns", 64, 521, 100.0):
		var s := _rng.randf_range(1.2, 3.8)
		crys.append(_xf(p, Vector3(s, s, s)))
	_multi("cave_crystal", _crystal_cluster(23), crys, _colors([Color(0.3, 0.9, 1.0), Color(0.25, 0.75, 0.95), Color(0.5, 0.95, 0.85), Color(0.7, 0.5, 1.0)], crys.size()), _shader_mat(REEF_SHADER, {"glow": 1.5, "tip": 0.5, "rough": 0.25}), 220.0)
	for p in _spots("caverns", 3, 522, 100.0):
		_light(Vector3(p.x, _g(p) + 3.0, p.y), Color(0.35, 0.9, 1.0), 3.0, 24.0)

func _basin() -> void:
	var bone := _std("bone", Color(0.78, 0.8, 0.74), 0.12, 0.85)
	var glow := _std("bone_glow", Color(0.45, 0.8, 1.0), 1.4, 0.5)
	# the creature on its side in the bowl: a spine of vertebrae with rib pairs rising from it, and the great skull
	var centre := Vector2.ZERO
	var sp := _spots("basin", 1, 600, 105.0, 130.0)
	centre = sp[0] if sp.size() > 0 else Vector2(0, _dome_r + 40.0)
	var along := (centre - _dome).orthogonal().normalized()
	var out := (centre - _dome).normalized()
	var length := 62.0
	var verts := 18
	for k in verts:
		var f := float(k) / (verts - 1)
		var at := centre + along * (f - 0.5) * length
		var y := _g(at)
		var r := lerpf(2.6, 1.0, absf(f - 0.35) * 1.4)
		var cyl := CylinderMesh.new()
		cyl.top_radius = r
		cyl.bottom_radius = r * 1.1
		cyl.height = 1.6
		cyl.radial_segments = 8
		_put(cyl, Vector3(at.x, y + 2.8, at.y), bone, Vector3(0, atan2(along.x, along.y), PI * 0.5))
		if k % 2 == 0 and f > 0.1 and f < 0.75:
			# a rib pair: arcs bowing out and up from the spine, one side lying half-buried
			for side in [-1.0, 1.0]:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var steps := 10
				var rib := 9.0 + 6.0 * sin(f * PI)
				for s in steps:
					var a0 := PI * 0.55 * s / steps
					var a1 := PI * 0.55 * (s + 1) / steps
					var p0 := Vector3(0, 0, 0) + Vector3(0, sin(a0) * rib, side * (1.0 - cos(a0)) * rib * 0.9)
					var p1 := Vector3(0, 0, 0) + Vector3(0, sin(a1) * rib, side * (1.0 - cos(a1)) * rib * 0.9)
					_tube(st, p0, p1, 0.75 * (1.0 - float(s) / steps * 0.7), 0.75 * (1.0 - float(s + 1) / steps * 0.7), 6, 0.5, 0.5)
				_put(st.commit(), Vector3(at.x, y + 2.8, at.y), bone, Vector3(0, atan2(out.x, out.y) + PI * 0.5 - PI * 0.5 + (0.0), 0.0) + Vector3(0, atan2(along.x, along.y) + PI * 0.5, 0))
	# the skull: a great ellipsoid with two tusks, one socket glowing
	var head := centre + along * (-0.5 * length - 7.0)
	var hy := _g(head)
	_put(SphereMesh.new(), Vector3(head.x, hy + 5.0, head.y), bone, Vector3.ZERO, Vector3(9.0, 6.0, 12.0))
	_put(SphereMesh.new(), Vector3(head.x + out.x * 3.5, hy + 7.5, head.y + out.y * 3.5), glow, Vector3.ZERO, Vector3(0.7, 0.7, 0.7))
	_light(Vector3(head.x, hy + 7.0, head.y), Color(0.4, 0.8, 1.0), 3.2, 28.0)
	for sgn in [-1.0, 1.0]:
		var tusk := SurfaceTool.new()
		tusk.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev := Vector3.ZERO
		for s in 8:
			var f := float(s + 1) / 8.0
			var nx := Vector3(sgn * f * 5.0, -sin(f * 1.8) * 4.0 + 3.0 * f * f, -f * 11.0)
			_tube(tusk, prev, nx, 1.1 * (1.0 - float(s) / 8.0), 1.1 * (1.0 - f), 6, 0.5, 0.5)
			prev = nx
		_put(tusk.commit(), Vector3(head.x, hy + 4.0, head.y), bone, Vector3(0, atan2(along.x, along.y) + PI * 0.5, 0))
	# scattered smaller bones
	for p in _spots("basin", 26, 601, 100.0):
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.4
		cyl.bottom_radius = 0.5
		cyl.height = _rng.randf_range(2.5, 6.0)
		cyl.radial_segments = 5
		_put(cyl, Vector3(p.x, _g(p) + 0.5, p.y), bone, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, PI * 0.5 + _rng.randf_range(-0.3, 0.3)))

func _arcology() -> void:
	# the Research Arcology: a stack of discs with lit window bands, a docking ring and an antenna, standing on the seabed
	# east of the dome (the transit tube from the dome runs to it, thalassia_city.gd)
	var hull := _std("arc_hull", Color(0.55, 0.66, 0.74), 0.05, 0.4, 0.5)
	var band := _std("arc_band", Color(0.35, 0.9, 1.0), 2.2, 0.4)
	var glass := _std("arc_glass", Color(0.4, 0.8, 0.95, 0.35), 0.4, 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var c := Vector2(_dome_r + 44.0, 0.0)
	c.x = minf(c.x, _half - 14.0)
	var y := _g(c)
	var tiers := [[15.0, 6.0], [12.5, 9.0], [10.0, 9.0], [8.0, 8.0], [5.5, 6.0]]
	var yy := y - 1.5
	for i in tiers.size():
		var r: float = tiers[i][0]
		var hh: float = tiers[i][1]
		var cyl := CylinderMesh.new()
		cyl.top_radius = r * 0.92
		cyl.bottom_radius = r
		cyl.height = hh
		cyl.radial_segments = 28
		_put(cyl, Vector3(c.x, yy + hh * 0.5, c.y), hull)
		var ring := CylinderMesh.new()
		ring.top_radius = r * 1.03
		ring.bottom_radius = r * 1.03
		ring.height = 0.5
		ring.radial_segments = 28
		for k in 2:
			_put(ring, Vector3(c.x, yy + hh * (0.35 + 0.3 * k), c.y), band)
		yy += hh
	var mast := CylinderMesh.new()
	mast.top_radius = 0.12
	mast.bottom_radius = 0.4
	mast.height = 16.0
	_put(mast, Vector3(c.x, yy + 8.0, c.y), hull)
	_put(SphereMesh.new(), Vector3(c.x, yy + 16.5, c.y), band, Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
	_light(Vector3(c.x, yy + 16.5, c.y), Color(0.4, 0.95, 1.0), 3.0, 40.0)
	_light(Vector3(c.x - 14.0, y + 8.0, c.y), Color(0.55, 0.9, 1.0), 2.6, 34.0)
	# a docking ring round the third tier and the glass hangar dome at its foot
	var dock := CylinderMesh.new()
	dock.top_radius = 17.5
	dock.bottom_radius = 17.5
	dock.height = 0.7
	dock.radial_segments = 28
	_put(dock, Vector3(c.x, y + 14.0, c.y), hull)
	_put(SphereMesh.new(), Vector3(c.x - 18.0, y + 1.0, c.y + 6.0), glass, Vector3.ZERO, Vector3(9.0, 6.5, 9.0))
	counts["arcology_tiers"] = tiers.size()
	# the spot the city's transit tube ends at
	_root.set_meta("arcology", Vector3(c.x, y, c.y))

func _scatter() -> void:
	# the open seabed between the lands: rocks, grass and a few coral heads so no sector edge reads as a line
	var rocks: Array[Transform3D] = []
	for k in _n("rock", 90):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(_dome_r + 8.0, _half * 1.3)
		var p := Vector2(cos(a), sin(a)) * d
		if absf(p.x) < _half - 3.0 and absf(p.y) < _half - 3.0:
			var s := _rng.randf_range(0.8, 3.4)
			rocks.append(_xf(p, Vector3(s, s * 0.7, s), -1.0, s * 0.2))
	_multi("rock", _lump(2, 0.0, 1.0), rocks, _colors([Color(0.25, 0.31, 0.36), Color(0.3, 0.34, 0.38)], rocks.size()), _shader_mat(REEF_SHADER, {"glow": 0.04, "rough": 0.95}), 160.0)

# ---------------------------------------------------------------- sea life

func _fish_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# body: a stretched lozenge along z, a forked tail; UV unused, the shader colours by normal
	var rings := 6
	var segs := 6
	for i in rings:
		var f0 := float(i) / rings
		var f1 := float(i + 1) / rings
		var z0 := lerpf(-0.5, 0.5, f0)
		var z1 := lerpf(-0.5, 0.5, f1)
		var r0 := 0.14 * sin(PI * clampf(f0 * 0.9 + 0.05, 0.0, 1.0))
		var r1 := 0.14 * sin(PI * clampf(f1 * 0.9 + 0.05, 0.0, 1.0))
		for s in segs:
			var a0 := TAU * s / segs
			var a1 := TAU * (s + 1) / segs
			var q := [Vector3(cos(a0) * r0, sin(a0) * r0 * 1.3, z0), Vector3(cos(a1) * r0, sin(a1) * r0 * 1.3, z0), Vector3(cos(a1) * r1, sin(a1) * r1 * 1.3, z1), Vector3(cos(a0) * r1, sin(a0) * r1 * 1.3, z0 + (z1 - z0))]
			var nrm := [Vector3(cos(a0), sin(a0), 0), Vector3(cos(a1), sin(a1), 0), Vector3(cos(a1), sin(a1), 0), Vector3(cos(a0), sin(a0), 0)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(nrm[idx])
				st.add_vertex(q[idx])
	for sgn in [-1.0, 1.0]:
		for e in [[Vector3(0, 0, 0.42), Vector3(0, 0, 1)], [Vector3(0, sgn * 0.2, 0.78), Vector3(0, 0, 1)], [Vector3(0, 0, 0.62), Vector3(0, 0, 1)]]:
			st.set_normal(Vector3(0, sgn, 0.3).normalized())
			st.add_vertex(e[0])
	return st.commit()

func _fish() -> void:
	var mat := _shader_mat(ORBIT_SHADER, {"body": Color(0.35, 0.65, 0.85), "belly": Color(0.9, 0.95, 1.0), "glow": 0.3, "wag": 1.0, "wag_speed": 9.0, "sweep": 1.4, "length_m": 0.5, "tint_mix": 0.85, "pattern": 3})
	var gold := _shader_mat(ORBIT_SHADER, {"body": Color(0.98, 0.7, 0.2), "belly": Color(1.0, 0.92, 0.7), "glow": 0.35, "wag": 1.0, "wag_speed": 10.0, "sweep": 1.0, "length_m": 0.5, "tint_mix": 0.85, "pattern": 2})
	var fish_pal := [Color(0.3, 0.6, 0.95), Color(0.95, 0.75, 0.2), Color(0.2, 0.85, 0.7), Color(0.9, 0.35, 0.5), Color(0.6, 0.7, 0.95)]
	var mesh := _fish_mesh()
	var schools := maxi(int(round(16.0 * _budget)), 5)
	for sc in schools:
		var land: Dictionary = Seabed.SECTORS[sc % Seabed.SECTORS.size()]
		var sp := Seabed.spots(String(land.id), 1, 700 + sc, _dome_r, _half, _dome_r + 10.0)
		var p: Vector2 = sp[0] if sp.size() > 0 else Vector2(_dome_r + 40.0, 0)
		var n := maxi(int(round(70.0 * _budget)), 20)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = n
		var school_col: Color = fish_pal[sc % fish_pal.size()]
		var rad_c := _rng.randf_range(5.0, 11.0)
		var spd := _rng.randf_range(0.35, 0.6)
		for i in n:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.9, 1.8)), Vector3.ZERO))
			mm.set_instance_color(i, school_col.lerp(Color.WHITE, _rng.randf() * 0.25))
			mm.set_instance_custom_data(i, Color(_rng.randf() * 0.5 + float(i) * 0.02, rad_c + _rng.randf_range(-2.2, 2.2), spd * _rng.randf_range(0.9, 1.1), _rng.randf_range(-1.8, 1.8)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = gold if sc % 4 == 3 else mat
		mi.position = Vector3(p.x, _g(p) + _rng.randf_range(6.0, 16.0), p.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-16, -8, -16), Vector3(32, 16, 32))
		mi.visibility_range_end = 170.0
		_root.add_child(mi)
		counts["fish"] = int(counts.get("fish", 0)) + n

func _bell_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 14
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * 0.5 * i / rings
		var row: Array = []
		for j in segs + 1:
			var lon := TAU * j / segs
			row.append(Vector3(cos(lon) * cos(lat) * 1.5, sin(lat) * 1.1, sin(lon) * cos(lat) * 1.5))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_normal(e.normalized())
				st.add_vertex(e)
	# frilled tentacles hanging from the rim: thin strips, long
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 9:
		var ang := TAU * k / 9.0
		var base := Vector3(cos(ang) * 1.3, 0, sin(ang) * 1.3)
		var tip := base + Vector3(r.randf_range(-0.4, 0.4), -r.randf_range(3.5, 6.0), r.randf_range(-0.4, 0.4))
		for e in [base, base + Vector3(0.07, 0, 0), tip, base + Vector3(0.07, 0, 0), tip + Vector3(0.05, 0, 0), tip]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	return st.commit()

func _jellies() -> void:
	var mesh := _bell_mesh()
	var mat := _shader_mat(JELLY_SHADER)
	var pal := [Color(0.5, 0.85, 1.0), Color(0.95, 0.5, 0.9), Color(0.6, 0.6, 1.0), Color(0.4, 1.0, 0.85)]
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	var n := maxi(int(round(26.0 * _budget)), 8)
	for i in n:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(_dome_r * 0.2, _half * 1.15)
		var p := Vector2(cos(a), sin(a)) * d
		if absf(p.x) > _half - 3.0 or absf(p.y) > _half - 3.0:
			continue
		var y := _g(p) + _rng.randf_range(6.0, 30.0)
		if d < _dome_r:
			y = maxf(y, _g(p) + 26.0)   # over the dome's glass, not through it
		var s := _rng.randf_range(0.7, 2.2)
		xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, y, p.y)))
		var c: Color = pal[_rng.randi() % pal.size()]
		cols.append(Color(c.r, c.g, c.b, _rng.randf()))
	_multi("jelly", mesh, xf, cols, mat, 200.0)

func _ray_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0, 1.6), Vector3(-3.2, 0.0, -0.2), Vector3(0, 0.18, -0.6), Vector3(3.2, 0.0, -0.2)]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for idx in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[idx])
	for tri in [[0, 2, 1], [0, 3, 2]]:
		for idx in tri:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(pts[idx])
	# the tail
	for e in [Vector3(-0.1, 0.05, -0.55), Vector3(0.1, 0.05, -0.55), Vector3(0, 0.05, -4.2)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(e)
	return st.commit()

func _whale_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 14
	var segs := 10
	var pts: Array = []
	for i in rings + 1:
		var f := float(i) / rings
		var z := lerpf(-1.0, 1.0, f)
		# fat in front of the middle, tapering to the tail
		var r := 0.2 * pow(sin(PI * clampf(f * 0.95 + 0.02, 0.0, 1.0)), 0.7) * lerpf(1.0, 0.25, smoothstep(0.55, 1.0, 1.0 - f))
		var row: Array = []
		for j in segs + 1:
			var a := TAU * j / segs
			row.append(Vector3(cos(a) * r, sin(a) * r * 0.9, z))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_normal(Vector3(e.x, e.y, 0).normalized())
				st.add_vertex(e)
	# flukes and flippers
	for e in [Vector3(0, 0, -1.0), Vector3(-0.4, 0.02, -1.22), Vector3(-0.1, 0.0, -1.1), Vector3(0, 0, -1.0), Vector3(0.1, 0.0, -1.1), Vector3(0.4, 0.02, -1.22)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(e)
	for sgn in [-1.0, 1.0]:
		for e in [Vector3(sgn * 0.15, -0.08, 0.25), Vector3(sgn * 0.5, -0.2, 0.05), Vector3(sgn * 0.17, -0.08, 0.05)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	return st.commit()

func _giants() -> void:
	# manta rays: wings flapping slowly in wide circles over the reef and the dome
	var ray_mat := _shader_mat(ORBIT_SHADER, {"body": Color(0.18, 0.22, 0.34), "belly": Color(0.85, 0.9, 0.95), "glow": 0.18, "flap": 0.3, "wag": 0.0, "sweep": 3.0, "length_m": 1.0})
	var ray_n := 3 if _budget > 0.5 else 2
	var rays := MultiMesh.new()
	rays.transform_format = MultiMesh.TRANSFORM_3D
	rays.use_custom_data = true
	rays.mesh = _ray_mesh()
	rays.instance_count = ray_n
	for i in ray_n:
		rays.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (3.2 + i * 0.8)), Vector3.ZERO))
		rays.set_instance_custom_data(i, Color(i * 2.1, 78.0 + i * 24.0, 0.07 + i * 0.015, 34.0 + i * 5.0))
	var ri := MultiMeshInstance3D.new()
	ri.multimesh = rays
	ri.material_override = ray_mat
	ri.position = Vector3(_dome.x, _g(_dome), _dome.y)
	ri.custom_aabb = AABB(Vector3(-260, -60, -260), Vector3(520, 160, 520))
	ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(ri)
	counts["rays"] = ray_n
	# the whale: slow, huge, far out; its belly catches the dome's light
	var whale_mat := _shader_mat(ORBIT_SHADER, {"body": Color(0.16, 0.24, 0.36), "belly": Color(0.62, 0.78, 0.9), "glow": 0.2, "wag": 0.7, "wag_speed": 1.3, "sweep": 2.0, "length_m": 1.0})
	var wm := MultiMesh.new()
	wm.transform_format = MultiMesh.TRANSFORM_3D
	wm.use_custom_data = true
	wm.mesh = _whale_mesh()
	wm.instance_count = 1
	wm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 26.0), Vector3.ZERO))
	wm.set_instance_custom_data(0, Color(1.0, 150.0, 0.026, 44.0))
	var wi := MultiMeshInstance3D.new()
	wi.multimesh = wm
	wi.material_override = whale_mat
	wi.position = Vector3(_dome.x, _g(_dome), _dome.y)
	wi.custom_aabb = AABB(Vector3(-260, -60, -260), Vector3(520, 160, 520))
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(wi)
	counts["whales"] = 1

func _snow() -> void:
	var n := maxi(int(round(320.0 * _budget)), 100)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf() * 0.7))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _shader_mat(SNOW_SHADER, {"box": 90.0})
	mi.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	counts["snow"] = n

func _shafts() -> void:
	# soft shafts of sunlight slanting down through the water over the dome and the reef
	var mat := _shader_mat(SHAFT_SHADER, {"strength": 0.22})
	var n := 14 if _budget > 0.5 else 6
	for i in n:
		var a := TAU * float(i) / n + 0.4
		var d := _rng.randf_range(_dome_r * 0.5, _dome_r * 1.5)
		var top := Vector3(cos(a) * d + 18.0, 6.0, sin(a) * d - 12.0)
		var base := Vector3(cos(a) * d, _g(Vector2(cos(a) * d, sin(a) * d)), sin(a) * d)
		var quad := QuadMesh.new()
		quad.size = Vector2(_rng.randf_range(14.0, 24.0), top.distance_to(base))
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mid := (top + base) * 0.5
		var dir := (top - base).normalized()
		# an upright strip tilted along the beam, turned to face the middle of the dome
		var yaw := atan2(mid.x, mid.z)
		mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -asin(clampf(dir.z, -1.0, 1.0)) * 0.0), mid)
		mi.look_at_from_position(mid, mid + Vector3(0, 0, 0) + Vector3(-mid.x, 0, -mid.z).normalized(), Vector3.UP)
		_root.add_child(mi)
	counts["shafts"] = n

func _bubbles() -> void:
	# columns of bubbles rising from vents in the floor: a stream of small bright beads that wobble and swell as they climb
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.albedo_color = Color(0.8, 0.95, 1.0, 0.55)
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.28)
	q.material = mt
	var spots: Array[Vector2] = []
	for sec: String in ["coral", "ruins", "kelp", "caverns", "basin"]:
		spots.append_array(_spots(sec, 3, 990 + sec.length(), 95.0))
	for p in spots:
		var pt := GPUParticles3D.new()
		pt.position = Vector3(p.x, _g(p) + 0.2, p.y)
		pt.amount = maxi(int(40.0 * _budget), 14)
		pt.lifetime = 7.0
		pt.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 34, 8))
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 6.0
		pm.initial_velocity_min = 3.0
		pm.initial_velocity_max = 4.6
		pm.gravity = Vector3(0.1, 0.0, 0.05)
		pm.scale_min = 0.4
		pm.scale_max = 1.4
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.5
		pt.process_material = pm
		pt.draw_pass_1 = q
		pt.visibility_range_end = 120.0
		_root.add_child(pt)
		counts["bubbles"] = int(counts.get("bubbles", 0)) + 1
