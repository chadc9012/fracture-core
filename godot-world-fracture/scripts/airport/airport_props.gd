extends RefCounted
## The airport's working kit, built to real proportions (owner, Dec 3: "i want my airports to look like the real thing
## with TSA gates ramps the whole works"). No Meshy credits are left for props and there are no airport models in the
## game, so each piece is assembled here from many parts on the PBR sets — steel, rubber, plastic, glass — through the
## view's own helpers (`_box` / `_cyl` / `_mat` / `_glow` / `_glass`), so it batches with the rest of the terminal.
## Vehicles are not built here (the owner's rule: Meshy only).
##
## Every function takes the view `v`, a position and a yaw, builds in a group of its own and returns the AABBs (world)
## that should block the operator. Local axes: -z is the direction of travel (landside to airside), +x to the right.

const Materials := preload("res://scripts/city/materials.gd")

static var _cache := {}

## the Meshy models of the kit (models/airport/, owner Dec 3: "give me better models"): each imported with its base on
## y = 0, centred, its working face (screen, seats, the lane's entry, a vehicle's nose) toward +z. Where one is
## present it stands in for the parts built here; where not (a fresh clone without the models), the built parts do.
const MODELS := "res://models/airport/"

static func has_model(name: String) -> bool:
	return ResourceLoader.exists(MODELS + name + ".glb")

static func model(v, name: String, at: Vector3, yaw: float, parent: Node3D = null) -> Node3D:
	if not has_model(name):
		return null
	var n := (load(MODELS + name + ".glb") as PackedScene).instantiate() as Node3D
	n.position = at
	n.rotation.y = yaw
	(parent if parent else v.static_root).add_child(n)
	return n

static func _steel() -> Material:
	return _pbr("metal_plate_02", Color(0.82, 0.84, 0.88), 1.0, 0.35, 0.9)

static func _pbr(set: String, tint: Color, tile: float, rough: float, metal: float) -> Material:
	var key := "p%s%s%.2f%.2f%.2f" % [set, tint.to_html(), tile, rough, metal]
	if not _cache.has(key):
		_cache[key] = Materials.pbr(set, tint, tile, rough, metal) if Materials.has(set) else _flat(tint, rough, metal)
	return _cache[key]

static func _flat(c: Color, rough := 0.5, metal := 0.0) -> Material:
	var key := "f%s%.2f%.2f" % [c.to_html(), rough, metal]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		_cache[key] = m
	return _cache[key]

static func _glow(c: Color, e := 2.0) -> Material:
	var key := "g%s%.2f" % [c.to_html(), e]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		_cache[key] = m
	return _cache[key]

## a screen: dark glass with a lit UI (a few bars of text-like light), its colour the airport's accent
static func _screen(c: Color) -> Material:
	var key := "s" + c.to_html()
	if not _cache.has(key):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color = vec3(0.2, 0.6, 1.0);
float h(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
// a rounded bar from x0 to x1 at the centre of a row band, antialiased
float bar(vec2 uv, float x0, float x1, float y, float th) {
	float aa = fwidth(uv.y) * 1.5 + fwidth(uv.x);
	float dx = max(x0 - uv.x, uv.x - x1);
	float d = max(dx, abs(uv.y - y) - th);
	return 1.0 - smoothstep(-aa, aa, d);
}
void fragment() {
	vec2 uv = fract(UV * vec2(3.0, 2.0));      // the face's own 0..1 (BoxMesh lays faces 3 x 2)
	uv.y = 1.0 - uv.y;
	vec3 bg = mix(vec3(0.015, 0.03, 0.07), tint * 0.18, uv.y);
	vec3 c = bg;
	// the header band with the airline colour and a title line
	float head = smoothstep(0.80, 0.805, uv.y);
	c = mix(c, tint * 0.75, head);
	c = mix(c, vec3(0.95), bar(uv, 0.08, 0.46, 0.89, 0.025));
	// rows of soft text: each row three words of varied length
	for (int r = 0; r < 6; r++) {
		float y = 0.70 - float(r) * 0.11;
		float x = 0.08;
		for (int w = 0; w < 3; w++) {
			float len = 0.08 + 0.16 * h(float(r * 7 + w) + 1.3);
			c = mix(c, vec3(0.82, 0.9, 1.0), bar(uv, x, x + len, y, 0.016) * 0.85);
			x += len + 0.05;
		}
		// a status chip at the right of every other row
		if (r % 2 == 0) { c = mix(c, tint, bar(uv, 0.80, 0.92, y, 0.022)); }
	}
	ALBEDO = c;
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		_cache[key] = m
	return _cache[key]

static func _group(v, at: Vector3, yaw: float) -> Node3D:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = yaw
	v.static_root.add_child(g)
	return g

## the world AABB of a local box in group `g`
static func _aabb(g: Node3D, centre: Vector3, size: Vector3) -> AABB:
	var xf := g.transform
	var c := xf * centre
	var ex := (xf.basis * Vector3(size.x, 0, 0)).abs() + (xf.basis * Vector3(0, size.y, 0)).abs() + (xf.basis * Vector3(0, 0, size.z)).abs()
	return AABB(c - ex * 0.5, ex)

# --------------------------------------------------------------------------------------------- security (TSA)
## a roller conveyor `len` long along -z from its start: two side rails, rollers every 12 cm, legs
static func _rollers(v, g: Node3D, start: Vector3, len: float, w: float, h: float) -> void:
	var steel := _steel()
	var roller := _flat(Color(0.7, 0.72, 0.75), 0.2, 0.95)
	var mid := start + Vector3(0, h, -len * 0.5)
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.05, 0.12, len), mid + Vector3(s * (w * 0.5 + 0.025), 0.02, 0), steel, g)
	var n := int(len / 0.12)
	for k in n:
		var r: MeshInstance3D = v._cyl(0.025, w, start + Vector3(0, h, -0.06 - k * 0.12), roller, g, -1.0, 8)
		r.rotation.z = PI * 0.5
	for k in 2:
		for s in [-1.0, 1.0]:
			v._box(Vector3(0.05, h, 0.05), start + Vector3(s * w * 0.45, h * 0.5, -0.15 - k * (len - 0.3)), steel, g)

## a grey security bin (open: a floor and four walls)
static func bin(v, g: Node3D, at: Vector3, yaw := 0.0) -> void:
	var plastic := _flat(Color(0.42, 0.44, 0.47), 0.55)
	var b := Node3D.new()
	b.position = at
	b.rotation.y = yaw
	g.add_child(b)
	v._box(Vector3(0.6, 0.02, 0.42), Vector3(0, 0.01, 0), plastic, b)
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.02, 0.13, 0.42), Vector3(s * 0.29, 0.075, 0), plastic, b)
		v._box(Vector3(0.6, 0.13, 0.02), Vector3(0, 0.075, s * 0.2), plastic, b)

## the X-ray: divest table and infeed rollers, the scanner with its tunnel and lead curtains, the outfeed rollers with
## a stop, the officer's console with two monitors. 9.4 m long, from `at` along -z.
static func xray_lane(v, at: Vector3, yaw: float, accent: Color) -> Array:
	var g := _group(v, at, yaw)
	var out: Array = []
	var steel := _steel()
	var body := _flat(Color(0.86, 0.87, 0.89), 0.35, 0.1)
	var trim := _flat(Color(0.2, 0.22, 0.26), 0.4, 0.3)
	var rubber := _flat(Color(0.04, 0.04, 0.045), 0.9)
	# the divest table: stainless top, bins on it and a stack at its head
	v._box(Vector3(0.9, 0.04, 2.6), Vector3(0, 0.9, -1.3), steel, g)
	v._box(Vector3(0.86, 0.75, 2.5), Vector3(0, 0.45, -1.3), _pbr("metal_plate_02", Color(0.72, 0.74, 0.78), 1.0, 0.45, 0.85), g)
	v._box(Vector3(0.88, 0.06, 2.52), Vector3(0, 0.05, -1.3), _flat(Color(0.12, 0.12, 0.14), 0.7), g)     # the kick plate
	for k in 3:
		bin(v, g, Vector3(0, 0.92, -0.4 - k * 0.75), 0.0)
	for k in 6:
		bin(v, g, Vector3(0, 0.92 + k * 0.03, 0.25), 0.0)
	out.append(_aabb(g, Vector3(0, 0.5, -1.3), Vector3(0.9, 1.0, 2.6)))
	if model(v, "xray", Vector3(0, 0, -2.6 - 2.17), PI * 0.5, g):
		# the Meshy X-ray (4.34 m: infeed rollers, the tunnel with its curtains, the outfeed; the officer's screen to +x)
		out.append(_aabb(g, Vector3(0, 0.9, -4.77), Vector3(1.8, 1.8, 4.34)))
		return out
	# infeed rollers
	_rollers(v, g, Vector3(0, 0, -2.6), 1.6, 0.8, 0.88)
	# the scanner: a 2.6 m housing with a 0.65 x 0.45 tunnel through it
	var sz := -4.2 - 1.3
	v._box(Vector3(1.4, 0.85, 2.6), Vector3(0, 0.425, sz), body, g)                       # the base, below the tunnel
	v._box(Vector3(1.4, 0.75, 2.6), Vector3(0, 1.73, sz), body, g)                        # the hood
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.375, 0.47, 2.6), Vector3(s * 0.512, 1.12, sz), body, g)            # the cheeks
	v._box(Vector3(0.65, 0.03, 2.62), Vector3(0, 0.86, sz), rubber, g)                    # the belt through it
	v._box(Vector3(1.42, 0.06, 2.62), Vector3(0, 2.1, sz), trim, g)
	v._box(Vector3(1.42, 0.08, 2.62), Vector3(0, 0.05, sz), trim, g)
	v._box(Vector3(0.03, 0.18, 2.0), Vector3(0.716, 1.55, sz), _glow(accent, 1.2), g)    # the side light band
	v._box(Vector3(0.03, 0.12, 0.5), Vector3(0.716, 1.85, sz + 0.9), _flat(Color(0.95, 0.8, 0.1), 0.5), g)   # the warning label
	# the tunnel mouths: a dark recess and lead curtain strips
	for e in [1.0, -1.0]:
		var mz: float = sz + e * 1.3
		v._box(Vector3(0.66, 0.46, 0.04), Vector3(0, 1.12, mz - e * 0.25), _flat(Color(0.02, 0.02, 0.025), 0.9), g)
		for k in 6:
			v._box(Vector3(0.1, 0.4, 0.01), Vector3(-0.27 + k * 0.108, 1.15, mz - e * 0.05), _flat(Color(0.12, 0.13, 0.14), 0.8), g)
	out.append(_aabb(g, Vector3(0, 1.05, sz), Vector3(1.4, 2.1, 2.6)))
	# outfeed rollers with an end stop, and a bench to put shoes back on
	_rollers(v, g, Vector3(0, 0, -6.8), 2.0, 0.8, 0.86)
	v._box(Vector3(0.9, 0.18, 0.06), Vector3(0, 0.98, -8.8), trim, g)
	# the officer's console beside the scanner, two monitors on it
	v._box(Vector3(0.6, 0.78, 1.0), Vector3(1.05, 0.39, sz + 0.6), trim, g)
	v._box(Vector3(0.62, 0.04, 1.02), Vector3(1.05, 0.8, sz + 0.6), _flat(Color(0.16, 0.17, 0.2), 0.3, 0.4), g)
	for k in 2:
		var mon: MeshInstance3D = v._box(Vector3(0.04, 0.32, 0.5), Vector3(1.25, 1.05, sz + 0.35 + k * 0.52), _screen(Color(0.6, 0.9, 1.0)), g)
		mon.rotation.y = 0.15 * (k * 2 - 1)
		v._box(Vector3(0.05, 0.2, 0.05), Vector3(1.25, 0.88, sz + 0.35 + k * 0.52), steel, g)
	out.append(_aabb(g, Vector3(1.05, 0.4, sz + 0.6), Vector3(0.6, 0.8, 1.0)))
	return out

## the body scanner (advanced imaging): a platform with the yellow footprints, two curved arms either side, a canopy,
## light strips. The walk-through for a lane `w` wide (the lane gate sits in it).
static func body_scanner(v, at: Vector3, yaw: float, w: float, accent: Color) -> Array:
	var g := _group(v, at, yaw)
	if model(v, "body-scanner", Vector3.ZERO, 0.0, g):
		# the Meshy scanner (1.33 m wide, 1.44 deep) in the lane's gap, glass panels closing the rest of it
		var half := 0.67
		for s in [-1.0, 1.0]:
			var fw := w * 0.5 - half
			v._box(Vector3(fw, 2.2, 0.06), Vector3(s * (half + fw * 0.5), 1.1, 0), v._glass(Color(0.75, 0.85, 0.95)), g)
			v._box(Vector3(fw, 0.06, 0.1), Vector3(s * (half + fw * 0.5), 2.2, 0), _steel(), g)
		v._box(Vector3(0.03, 1.8, 0.05), Vector3(-half - 0.02, 1.1, 0.73), _glow(accent, 2.2), g)
		v._box(Vector3(0.03, 1.8, 0.05), Vector3(half + 0.02, 1.1, 0.73), _glow(accent, 2.2), g)
		return [_aabb(g, Vector3(-(w * 0.25 + half * 0.5), 1.15, 0), Vector3(w * 0.5 - half + 0.2, 2.3, 1.44)),
			_aabb(g, Vector3(w * 0.25 + half * 0.5, 1.15, 0), Vector3(w * 0.5 - half + 0.2, 2.3, 1.44))]
	var shell := _flat(Color(0.9, 0.91, 0.93), 0.3, 0.15)
	var trim := _flat(Color(0.16, 0.17, 0.2), 0.4, 0.4)
	var glass: Material = v._glass(Color(0.75, 0.85, 0.95))
	# the platform and its footprint decals
	v._box(Vector3(w, 0.05, 1.5), Vector3(0, 0.025, 0), _flat(Color(0.22, 0.24, 0.28), 0.6, 0.2), g)
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.12, 0.01, 0.28), Vector3(s * 0.18, 0.055, 0.05), _flat(Color(1.0, 0.8, 0.1), 0.6), g)
	# the arms: each side a column of three slabs bowed round the person, glass in front of each
	for s in [-1.0, 1.0]:
		for k in 3:
			var a := (k - 1) * 0.45
			var slab: MeshInstance3D = v._box(Vector3(0.18, 2.3, 0.55), Vector3(s * (w * 0.5 - 0.15 - absf(sin(a)) * 0.12), 1.2, (k - 1) * 0.48), shell, g)
			slab.rotation.y = -s * a
		v._box(Vector3(0.02, 2.0, 1.3), Vector3(s * (w * 0.5 - 0.3), 1.15, 0), glass, g)
		v._box(Vector3(0.03, 1.8, 0.05), Vector3(s * (w * 0.5 - 0.29), 1.2, 0.68), _glow(accent, 2.2), g)
	# the canopy with its downlight and the status lamp
	v._box(Vector3(w, 0.25, 1.6), Vector3(0, 2.45, 0), shell, g)
	v._box(Vector3(w + 0.02, 0.05, 1.62), Vector3(0, 2.33, 0), trim, g)
	v._box(Vector3(0.8, 0.02, 0.6), Vector3(0, 2.32, 0), _glow(Color(0.85, 0.95, 1.0), 1.6), g)
	v._box(Vector3(0.3, 0.12, 0.05), Vector3(0, 2.45, 0.81), _glow(Color(0.3, 1.0, 0.5), 2.5), g)
	return [_aabb(g, Vector3(-(w * 0.5 - 0.15), 1.2, 0), Vector3(0.3, 2.4, 1.5)), _aabb(g, Vector3(w * 0.5 - 0.15, 1.2, 0), Vector3(0.3, 2.4, 1.5))]

## the ID check podium: a lectern with its sloped top, a UV lamp, a scanner pad and a small screen
static func id_podium(v, at: Vector3, yaw: float, accent: Color) -> Array:
	var g := _group(v, at, yaw)
	var dark := _flat(Color(0.14, 0.15, 0.18), 0.35, 0.4)
	v._box(Vector3(0.9, 1.05, 0.6), Vector3(0, 0.525, 0), dark, g)
	var top: MeshInstance3D = v._box(Vector3(0.95, 0.04, 0.66), Vector3(0, 1.1, 0.02), _flat(Color(0.75, 0.77, 0.8), 0.25, 0.8), g)
	top.rotation.x = -0.25
	v._box(Vector3(0.88, 0.5, 0.02), Vector3(0, 0.6, 0.31), _glow(accent, 0.9), g)
	v._box(Vector3(0.22, 0.03, 0.16), Vector3(-0.22, 1.15, 0.1), _glow(Color(0.5, 0.3, 1.0), 2.0), g)
	var sc: MeshInstance3D = v._box(Vector3(0.3, 0.2, 0.02), Vector3(0.25, 1.25, -0.15), _screen(Color(0.4, 0.8, 1.0)), g)
	sc.rotation.x = -0.4
	v._cyl(0.012, 0.4, Vector3(-0.38, 1.3, -0.2), _steel(), g, -1, 6)
	v._box(Vector3(0.16, 0.04, 0.1), Vector3(-0.38, 1.5, -0.12), dark, g)
	return [_aabb(g, Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.6))]

## belt-barrier posts with belts between them along a list of points (a queue maze), chrome on weighted bases
static func belt_line(v, pts: Array, belt_col: Color) -> void:
	var chrome := _flat(Color(0.82, 0.84, 0.87), 0.15, 0.95)
	var belt := _flat(belt_col, 0.6)
	for i in pts.size():
		var p: Vector3 = pts[i]
		v._cyl(0.035, 0.98, p + Vector3(0, 0.49, 0), chrome, null, -1, 8)
		v._cyl(0.17, 0.03, p + Vector3(0, 0.015, 0), chrome, null, 0.15, 14)
		v._cyl(0.045, 0.06, p + Vector3(0, 1.0, 0), chrome, null, -1, 8)
		if i < pts.size() - 1:
			var q: Vector3 = pts[i + 1]
			var d := q - p
			var b: MeshInstance3D = v._box(Vector3(0.005, 0.05, d.length()), (p + q) * 0.5 + Vector3(0, 0.93, 0), belt)
			b.rotation.y = atan2(d.x, d.z)

## a recompose bench: a long seat and a steel table to repack at
static func recompose(v, at: Vector3, yaw: float) -> Array:
	var g := _group(v, at, yaw)
	v._box(Vector3(0.45, 0.06, 2.4), Vector3(0, 0.45, 0), _flat(Color(0.18, 0.2, 0.24), 0.5, 0.2), g)
	for k in 3:
		v._box(Vector3(0.06, 0.42, 0.06), Vector3(0, 0.21, -1.0 + k), _steel(), g)
	v._box(Vector3(0.8, 0.04, 2.4), Vector3(0.75, 0.88, 0), _steel(), g)
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.05, 0.86, 0.05), Vector3(0.75, 0.43, s * 1.1), _steel(), g)
	return [_aabb(g, Vector3(0.4, 0.45, 0), Vector3(1.3, 0.9, 2.4))]

# --------------------------------------------------------------------------------------------- check-in
## a check-in position facing +z (the passenger): the counter, the bag scale in front with its readout, the takeaway
## belt behind running to the wall, the agent's screen, the airline screen on a post. 2 m wide.
static func checkin_position(v, at: Vector3, yaw: float, accent: Color, night: bool) -> Array:
	var g := _group(v, at, yaw)
	if model(v, "checkin-counter", Vector3(0, 0, 0.47), 0.0, g):
		# the Meshy position (1.9 m wide: counter, agent screen, bag scale, the takeaway belt 3 m back to the wall)
		return [_aabb(g, Vector3(0, 0.6, 0.47), Vector3(1.9, 1.2, 4.45))]
	var face := _flat(Color(0.93, 0.94, 0.96) if not night else Color(0.12, 0.12, 0.16), 0.3, 0.2)
	var top := _flat(Color(0.2, 0.21, 0.24), 0.25, 0.5)
	var rubber := _flat(Color(0.05, 0.05, 0.055), 0.85)
	# the agent's counter (left) and the bag well (right)
	v._box(Vector3(1.1, 1.05, 0.7), Vector3(-0.45, 0.525, 0), face, g)
	v._box(Vector3(1.15, 0.05, 0.8), Vector3(-0.45, 1.08, -0.05), top, g)
	v._box(Vector3(1.1, 0.12, 0.02), Vector3(-0.45, 0.9, 0.36), _glow(accent, 1.3), g)
	# the scale: a low steel deck with a rubber top, the weight readout on a stalk
	v._box(Vector3(0.75, 0.3, 0.9), Vector3(0.55, 0.15, 0.1), _steel(), g)
	v._box(Vector3(0.7, 0.02, 0.85), Vector3(0.55, 0.31, 0.1), rubber, g)
	v._box(Vector3(0.05, 0.5, 0.05), Vector3(0.95, 0.55, 0.45), _steel(), g)
	v._box(Vector3(0.22, 0.1, 0.03), Vector3(0.95, 0.85, 0.47), _glow(Color(1.0, 0.35, 0.2), 2.0), g)
	# the takeaway belt to the back wall, and the rubber flaps of its hole
	v._box(Vector3(0.75, 0.3, 1.6), Vector3(0.55, 0.15, -0.95), _flat(Color(0.3, 0.32, 0.36), 0.5, 0.5), g)
	v._box(Vector3(0.7, 0.02, 1.6), Vector3(0.55, 0.31, -0.95), rubber, g)
	for k in 5:
		v._box(Vector3(0.13, 0.5, 0.01), Vector3(0.29 + k * 0.13, 0.6, -1.74), _flat(Color(0.08, 0.08, 0.09), 0.8), g)
	# the agent's monitor and keyboard, the airline screen on its post
	var mon: MeshInstance3D = v._box(Vector3(0.48, 0.3, 0.03), Vector3(-0.55, 1.32, -0.15), _screen(accent), g)
	mon.rotation.y = PI
	v._box(Vector3(0.05, 0.18, 0.05), Vector3(-0.55, 1.15, -0.15), _steel(), g)
	v._box(Vector3(0.42, 0.02, 0.15), Vector3(-0.5, 1.11, 0.05), top, g)
	v._box(Vector3(0.06, 1.3, 0.06), Vector3(0.0, 1.75, -0.3), _steel(), g)
	v._box(Vector3(0.9, 0.5, 0.05), Vector3(0.0, 2.55, -0.3), _screen(accent), g)
	return [_aabb(g, Vector3(-0.45, 0.55, 0), Vector3(1.1, 1.1, 0.8)), _aabb(g, Vector3(0.55, 0.2, -0.95), Vector3(0.8, 0.4, 1.6))]

## a self-service kiosk: a slim pedestal with a tilted touchscreen, a printer slot and a card reader
static func kiosk(v, at: Vector3, yaw: float, accent: Color) -> Array:
	var g := _group(v, at, yaw)
	if model(v, "kiosk", Vector3.ZERO, 0.0, g):
		# the Meshy kiosk (0.57 x 0.44 x 1.65: touchscreen, printer, card and passport readers)
		return [_aabb(g, Vector3(0, 0.8, 0), Vector3(0.57, 1.65, 0.44))]
	var shell := _flat(Color(0.92, 0.93, 0.95), 0.3, 0.2)
	var dark := _flat(Color(0.12, 0.13, 0.16), 0.35, 0.4)
	v._box(Vector3(0.55, 0.05, 0.45), Vector3(0, 0.025, 0), dark, g)
	v._box(Vector3(0.42, 1.05, 0.32), Vector3(0, 0.55, -0.02), shell, g)
	v._box(Vector3(0.44, 0.9, 0.02), Vector3(0, 0.55, 0.15), _flat(accent, 0.4, 0.2), g)
	var head := Node3D.new()
	head.position = Vector3(0, 1.22, 0.02)
	head.rotation.x = -0.45
	g.add_child(head)
	v._box(Vector3(0.52, 0.42, 0.08), Vector3.ZERO, dark, head)
	v._box(Vector3(0.46, 0.34, 0.01), Vector3(0, 0, 0.045), _screen(accent), head)
	v._box(Vector3(0.22, 0.02, 0.04), Vector3(-0.05, 1.0, 0.16), _flat(Color(0.02, 0.02, 0.02), 0.8), g)     # the printer slot
	v._box(Vector3(0.09, 0.06, 0.06), Vector3(0.14, 1.02, 0.17), dark, g)                                    # the card reader
	v._box(Vector3(0.05, 0.015, 0.02), Vector3(0.14, 1.055, 0.2), _glow(Color(0.3, 1.0, 0.5), 2.0), g)
	return [_aabb(g, Vector3(0, 0.6, 0), Vector3(0.5, 1.2, 0.45))]

# --------------------------------------------------------------------------------------------- the gates
## a row of `n` beam seats (gate seating): the steel beam on its legs, moulded seat pans and backs, armrests between,
## a power outlet box at the end. Centred on `at`, facing +z.
static func beam_seats(v, at: Vector3, yaw: float, n: int, seat_col: Color) -> Array:
	var g := _group(v, at, yaw)
	if n >= 4 and model(v, "gate-seats", Vector3.ZERO, 0.0, g):
		# the Meshy row of four (2.34 m x 0.61, leather and chrome)
		return [_aabb(g, Vector3(0, 0.45, 0), Vector3(2.34, 0.9, 0.62))]
	var steel := _steel()
	var seat := _flat(seat_col, 0.45, 0.1)
	var arm := _flat(Color(0.75, 0.77, 0.8), 0.2, 0.9)
	var w := 0.62
	var half := n * w * 0.5
	v._box(Vector3(n * w, 0.08, 0.1), Vector3(0, 0.34, -0.05), steel, g)
	for k in range(0, n + 1, 2):
		var x := -half + k * w
		v._box(Vector3(0.06, 0.34, 0.06), Vector3(clampf(x, -half + 0.05, half - 0.05), 0.17, -0.05), steel, g)
		v._box(Vector3(0.08, 0.02, 0.55), Vector3(clampf(x, -half + 0.05, half - 0.05), 0.01, -0.05), steel, g)
	for k in n:
		var x := -half + w * 0.5 + k * w
		var pan: MeshInstance3D = v._box(Vector3(w - 0.06, 0.06, 0.48), Vector3(x, 0.45, 0.02), seat, g)
		pan.rotation.x = 0.06
		v._box(Vector3(w - 0.06, 0.03, 0.08), Vector3(x, 0.44, 0.27), seat, g)        # the rolled front edge
		var back: MeshInstance3D = v._box(Vector3(w - 0.06, 0.52, 0.05), Vector3(x, 0.74, -0.24), seat, g)
		back.rotation.x = 0.18
		v._box(Vector3(w - 0.1, 0.06, 0.06), Vector3(x, 1.0, -0.29), seat, g)        # the top roll
	for k in range(1, n):
		var x := -half + k * w
		v._box(Vector3(0.05, 0.04, 0.42), Vector3(x, 0.66, 0.02), arm, g)
		v._box(Vector3(0.04, 0.2, 0.04), Vector3(x, 0.56, -0.12), arm, g)
	v._box(Vector3(0.18, 0.12, 0.12), Vector3(half + 0.1, 0.42, -0.05), _flat(Color(0.25, 0.27, 0.3), 0.4, 0.5), g)
	v._box(Vector3(0.12, 0.05, 0.01), Vector3(half + 0.1, 0.44, 0.012), _glow(Color(0.3, 0.8, 1.0), 1.5), g)
	return [_aabb(g, Vector3(0, 0.5, -0.02), Vector3(n * w, 1.0, 0.65))]

## the gate podium: an L counter with two agent screens and a boarding-pass reader, the gate screen on a post behind
static func gate_podium(v, at: Vector3, yaw: float, accent: Color, gate: String) -> Array:
	var g := _group(v, at, yaw)
	var face := _flat(Color(0.14, 0.15, 0.19), 0.3, 0.4)
	v._box(Vector3(2.6, 1.05, 0.7), Vector3(0, 0.525, 0), face, g)
	v._box(Vector3(2.7, 0.05, 0.8), Vector3(0, 1.08, 0), _flat(Color(0.82, 0.84, 0.87), 0.2, 0.8), g)
	v._box(Vector3(2.6, 0.1, 0.02), Vector3(0, 0.95, 0.36), _glow(accent, 1.4), g)
	for s in [-1.0, 1.0]:
		var mon: MeshInstance3D = v._box(Vector3(0.5, 0.32, 0.03), Vector3(s * 0.6, 1.3, -0.1), _screen(accent), g)
		mon.rotation.y = PI
		v._box(Vector3(0.05, 0.16, 0.05), Vector3(s * 0.6, 1.15, -0.1), _steel(), g)
	v._box(Vector3(0.18, 0.12, 0.14), Vector3(1.0, 1.16, 0.2), _flat(Color(0.1, 0.1, 0.12), 0.4), g)
	v._box(Vector3(0.12, 0.01, 0.08), Vector3(1.0, 1.225, 0.2), _glow(Color(0.3, 1.0, 0.5), 2.0), g)
	# the gate screen: GATE <g> over the flight, on a post
	v._box(Vector3(0.12, 2.4, 0.12), Vector3(-1.6, 1.2, -0.3), _steel(), g)
	v._box(Vector3(1.6, 0.9, 0.08), Vector3(-1.6, 2.8, -0.3), _screen(accent), g)
	var l: Label3D = v._text(gate, Vector3(-1.6, 2.8, -0.25), 64, Color(1, 1, 1), 0.0, g)
	l.pixel_size = 0.008
	return [_aabb(g, Vector3(0, 0.55, 0), Vector3(2.7, 1.1, 0.8))]

## the boarding lanes in front of the podium: two belt lines and their group signs
static func boarding_lanes(v, at: Vector3, yaw: float, accent: Color) -> void:
	var g := _group(v, at, yaw)
	var pts_a: Array = []
	var pts_b: Array = []
	for k in 4:
		pts_a.append(g.transform * Vector3(-0.6, 0, 0.5 + k * 1.2))
		pts_b.append(g.transform * Vector3(0.6, 0, 0.5 + k * 1.2))
	belt_line(v, pts_a, accent.darkened(0.3))
	belt_line(v, pts_b, accent.darkened(0.3))
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.03, 0.4, 0.3), Vector3(s * 0.6, 1.2, 4.1), _flat(Color(0.1, 0.1, 0.12), 0.4), g)
		var l: Label3D = v._text("GROUPS 1–2" if s < 0 else "GROUPS 3–5", Vector3(s * 0.6, 1.2, 4.27), 40, Color(1, 1, 1), 0.0, g)
		l.pixel_size = 0.003

## a jet bridge from the terminal's wall at `from` to an aircraft door at `door`: the rotunda on its column, a
## three-section telescoping tunnel (each a little bigger than the one it slides into, ribbed, a window strip), the cab
## with its accordion canopy and the door frame, the drive column on its wheel bogie, the service stair to the apron
static func jet_bridge(v, from: Vector3, door: Vector3, height: float, accent: Color, night: bool) -> Array:
	var out: Array = []
	var skin := _flat(Color(0.78, 0.8, 0.83) if not night else Color(0.24, 0.24, 0.3), 0.4, 0.6)
	var rib := _flat(Color(0.6, 0.62, 0.66) if not night else Color(0.18, 0.18, 0.22), 0.35, 0.7)
	var dark := _flat(Color(0.12, 0.12, 0.14), 0.7)
	var glazing := _glow(accent.lerp(Color(0.85, 0.92, 1.0), 0.5), 0.7)
	# the rotunda by the terminal
	var rot := from + Vector3(0, 0, -2.2)
	v._cyl(1.9, 3.0, rot + Vector3(0, height, 0), skin, null, -1, 20)
	v._cyl(1.95, 0.15, rot + Vector3(0, height + 1.55, 0), rib, null, -1, 20)
	v._cyl(0.45, height - 1.5, rot + Vector3(0, (height - 1.5) * 0.5, 0), _steel(), null, -1, 12)
	out.append(AABB(rot - Vector3(0.5, 0, 0.5), Vector3(1.0, height, 1.0)))
	# the tunnel, three telescoping sections from the rotunda to the cab
	var cab := door + (rot - door).normalized() * 2.0
	var span := Vector2(cab.x - rot.x, cab.z - rot.z)
	var length := span.length() - 1.9
	var yaw := atan2(span.x, span.y)
	var dir := Vector3(span.x, 0, span.y).normalized()
	var start := rot + dir * 1.9
	var sec := length / 3.0
	for k in 3:
		var grow := 0.12 * k
		var c := start + dir * (sec * (k + 0.5))
		var t := Node3D.new()
		t.position = c + Vector3(0, height, 0)
		t.rotation.y = yaw
		v.static_root.add_child(t)
		v._box(Vector3(2.6 + grow, 2.6 + grow, sec + 0.3), Vector3.ZERO, skin, t)
		v._box(Vector3(2.66 + grow, 0.45, sec + 0.2), Vector3(0, 0.35, 0), glazing, t)                 # the window strip
		for r in int(sec / 1.2):
			v._box(Vector3(2.7 + grow, 2.7 + grow, 0.08), Vector3(0, 0, -sec * 0.5 + 0.6 + r * 1.2), rib, t)
		v._box(Vector3(2.7 + grow, 0.1, sec + 0.3), Vector3(0, -1.35 - grow * 0.5, 0), dark, t)        # the floor skirt
	# the cab: wider, its accordion canopy reaching to the door, a light over it
	var ct := Node3D.new()
	ct.position = cab + Vector3(0, height, 0)
	ct.rotation.y = yaw
	v.static_root.add_child(ct)
	v._box(Vector3(3.6, 3.0, 2.4), Vector3.ZERO, skin, ct)
	v._box(Vector3(3.66, 0.5, 2.2), Vector3(0, 0.35, 0), glazing, ct)
	for k in 6:
		v._box(Vector3(2.4 - k * 0.05, 2.5 - k * 0.04, 0.12), Vector3(0, 0, 1.3 + k * 0.14), dark, ct)  # the bellows
	v._box(Vector3(0.6, 0.12, 0.3), Vector3(0, 1.6, 1.0), _glow(Color(1.0, 0.85, 0.5), 2.5), ct)
	# the drive column and its bogie under the cab, a service stair down from the cab's side door
	var leg := cab - dir * 1.2
	v._box(Vector3(0.5, height - 1.5, 0.5), leg + Vector3(0, (height - 1.5) * 0.5, 0), _steel())
	v._box(Vector3(2.6, 0.35, 0.9), leg + Vector3(0, 0.5, 0), _flat(Color(0.95, 0.75, 0.1), 0.5, 0.3))
	for s in [-1.0, 1.0]:
		var w: MeshInstance3D = v._cyl(0.42, 0.35, leg + Vector3(s * 1.05, 0.42, 0), dark, null, -1, 14)
		w.rotation.z = PI * 0.5
		var w2: MeshInstance3D = v._cyl(0.2, 0.37, leg + Vector3(s * 1.05, 0.42, 0), _flat(Color(0.7, 0.72, 0.75), 0.3, 0.8), null, -1, 10)
		w2.rotation.z = PI * 0.5
	out.append(AABB(leg - Vector3(1.4, 0, 0.5), Vector3(2.8, height - 1.0, 1.0)))
	var side := Vector3(dir.z, 0, -dir.x)
	var stair_top := cab + side * 1.9 + Vector3(0, height - 1.3, 0)
	var steps := int((height - 1.3) / 0.2)
	for k in steps:
		var p := stair_top + dir * (-0.3 * k) - Vector3(0, 0.2 * k, 0) + side * 0.6
		var st: MeshInstance3D = v._box(Vector3(0.9, 0.06, 0.3), p, _flat(Color(0.55, 0.57, 0.6), 0.5, 0.6))
		st.rotation.y = yaw
	# the stair's stringers and handrails, and its landing by the cab's side door
	var run := Vector3(0, -0.2 * steps, 0) - dir * 0.3 * steps
	var top := stair_top + side * 0.6
	for s in [-0.47, 0.47]:
		var off: Vector3 = Vector3(dir.z, 0, -dir.x) * s
		for h in [0.0, 1.0]:
			var a: Vector3 = top + off + Vector3(0, h, 0)
			var b: Vector3 = a + run
			var rail: MeshInstance3D = v._box(Vector3(0.06, 0.08 if h > 0.0 else 0.22, (b - a).length()), (a + b) * 0.5, _flat(Color(0.95, 0.75, 0.1), 0.5, 0.3))
			rail.basis = Basis.looking_at(b - a, Vector3.UP)
	v._box(Vector3(1.2, 0.08, 1.2), top + dir * 0.5 + Vector3(0, 0.05, 0), _flat(Color(0.55, 0.57, 0.6), 0.5, 0.6))
	return out

# --------------------------------------------------------------------------------------------- the apron
## the Meshy ground equipment (owner's rule: vehicles are Meshy only): each model's nose lies along -x, so a yaw of
## PI/2 puts it toward +z. `facing` is the world direction of the nose. Returns its blocking box, or null without it.
const VEHICLES := { "baggage-tug": Vector3(3.9, 1.9, 1.5), "baggage-cart": Vector3(3.5, 1.9, 1.3),
	"belt-loader": Vector3(6.3, 3.0, 2.5), "fuel-truck": Vector3(7.8, 3.4, 2.8), "stairs-truck": Vector3(6.3, 5.2, 2.3) }

static func vehicle(v, name: String, at: Vector3, facing: float) -> Variant:
	var n := model(v, name, at, facing + PI * 0.5)
	if n == null:
		return null
	var sz: Vector3 = VEHICLES[name]
	var along := Vector3(sin(facing), 0, cos(facing)).abs()
	var ext := along * sz.x + Vector3(along.z, 0, along.x) * sz.z
	return AABB(at - Vector3(ext.x * 0.5, 0, ext.z * 0.5), Vector3(ext.x, sz.y, ext.z))

## a stand's turnaround: the belt loader at the forward hold, a tug with two bag carts, the fuel truck ahead of the
## wing, the stairs truck at the aft door. `p` is the parked aircraft's centre (its nose toward +z, the jet bridge to +x)
static func turnaround(v, p: Vector3) -> Array:
	var out: Array = []
	for b in [vehicle(v, "belt-loader", p + Vector3(-5.2, 0, 10.0), -PI * 0.5),
			vehicle(v, "baggage-tug", p + Vector3(-9.5, 0, 14.0), 0.0),
			vehicle(v, "baggage-cart", p + Vector3(-9.5, 0, 9.6), 0.0),
			vehicle(v, "baggage-cart", p + Vector3(-9.5, 0, 5.6), 0.0),
			vehicle(v, "fuel-truck", p + Vector3(-15.5, 0, 6.0), 0.0),
			vehicle(v, "stairs-truck", p + Vector3(5.2, 0, -14.0), -PI * 0.5)]:
		if b != null:
			out.append(b)
	return out
## a stand's paint beyond the lead-in and stop bar (_airstrip has those): the stand number by the nose, the red safety
## envelope round the parked aircraft (`half` m either side of the centre line, `depth` m back), the white
## equipment-restraint line across the nose that ground vehicles stay behind
static func stand_markings(v, nose: Vector3, number: String, half := 15.0, depth := 42.0) -> void:
	var red := _flat(Color(0.85, 0.12, 0.1), 0.7)
	var white := _flat(Color(0.95, 0.95, 0.93), 0.7)
	var l: Label3D = v._text(number, nose + Vector3(-3.2, 0.13, 3.0), 300, Color(0.98, 0.78, 0.1))
	l.rotation = Vector3(-PI * 0.5, PI, 0)     # read by the pilot taxiing in (facing +z)
	l.outline_size = 0
	var c := nose + Vector3(0, 0.1, -depth * 0.5)
	for s in [-1.0, 1.0]:
		v._box(Vector3(0.25, 0.02, depth), c + Vector3(s * half, 0, 0), red)
	v._box(Vector3(half * 2.0, 0.02, 0.25), nose + Vector3(0, 0.1, -depth), red)
	v._box(Vector3(half * 2.0, 0.02, 0.2), nose + Vector3(0, 0.1, 4.5), white)
	for k in int(half * 2.0 / 2.5):
		v._box(Vector3(0.9, 0.021, 0.2), nose + Vector3(-half + 1.25 + k * 2.5, 0.1, -depth + 6.0), red)   # the dashed no-park line

## edge lights along a line: small light heads every `step` m (blue for taxiways, white for the runway)
static func edge_lights(v, a: Vector3, b: Vector3, step: float, col: Color) -> void:
	var head := _glow(col, 3.0)
	var stem := _flat(Color(0.75, 0.75, 0.2), 0.6)
	var n := int(a.distance_to(b) / step)
	for k in n + 1:
		var p := a.lerp(b, float(k) / maxf(1.0, n))
		v._cyl(0.04, 0.3, p + Vector3(0, 0.15, 0), stem, null, -1, 6)
		v._cyl(0.08, 0.1, p + Vector3(0, 0.35, 0), head, null, -1, 8)
