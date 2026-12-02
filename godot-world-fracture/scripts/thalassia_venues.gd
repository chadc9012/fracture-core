extends RefCounted
## Thalassia's places of entertainment inside the dome (owner, Dec 1: "No casino make a amusement park mall palace movie
## theater classic theater"): Tidewater Amusement Park (ferris wheel, carousel, coaster with running cars, drop tower),
## the Pearl Cinema, the Grand Tidal Theatre (a classic playhouse), and dressing for Arcadia Mall and the Royal Palace
## that thalassia_city.gd already stands. No casino. These are lit, signed exteriors; their rooms are not built yet.
##
## The rides move in the vertex shader (no per-frame scripts): RIDE_SHADER spins a ride about its hub (the ride's Node3D
## origin) or keeps each instance upright while it travels the wheel, bobs, lifts, or runs the coaster's cars round the
## track curve. Everything else is merged by material.

const RIDE_SHADER := """
shader_type spatial;
render_mode world_vertex_coords, cull_back;
uniform int mode = 0;          // 0 spin everything about the hub, 1 spin each instance's origin (upright cars), 2 lift, 3 coaster car
uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform float speed = 0.3;
uniform float lift = 0.0;
uniform float bob = 0.0;
uniform float track_r = 9.0;
uniform vec3 col : source_color = vec3(1.0);
uniform float glow = 0.0;
vec3 rot(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }
vec3 curve(float t) {
	float r = track_r * (1.0 + 0.18 * cos(3.0 * t));
	return vec3(r * cos(t), 6.0 + 4.5 * sin(2.0 * t), r * sin(t));
}
void vertex() {
	vec3 hub = NODE_POSITION_WORLD;
	float a = TIME * speed;
	if (mode == 0) {
		VERTEX = hub + rot(VERTEX - hub, axis, a);
		NORMAL = rot(NORMAL, axis, a);
	} else if (mode == 1) {
		vec3 o = MODEL_MATRIX[3].xyz;
		VERTEX += rot(o - hub, axis, a) - (o - hub);
		VERTEX.y += sin(TIME * 2.2 + INSTANCE_CUSTOM.x) * bob;
	} else if (mode == 2) {
		float k = 0.5 - 0.5 * cos(a);
		VERTEX.y += lift * smoothstep(0.0, 1.0, k);
	} else {
		vec3 o = MODEL_MATRIX[3].xyz;
		vec3 loc = VERTEX - o;
		float t = INSTANCE_CUSTOM.x + a;
		vec3 p = curve(t);
		vec3 tg = normalize(curve(t + 0.02) - curve(t - 0.02));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), tg));
		vec3 up = cross(tg, side);
		VERTEX = hub + p + side * loc.x + up * loc.y + tg * loc.z + up * 0.5;
		NORMAL = side * NORMAL.x + up * NORMAL.y + tg * NORMAL.z;
	}
}
void fragment() {
	ALBEDO = col;
	METALLIC = 0.3;
	ROUGHNESS = 0.45;
	EMISSION = col * glow;
}
"""

var _root: Node3D
var _y := 0.0
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _batches := {}
var counts := {}
## the doors you can walk in by: [{kind, label, pos (local metres), r}] — region_3d.gd shows ENTER near one
var doors: Array = []

## where the new venues stand, local metres: id -> position (bearing from north, clockwise, and distance from the dome's
## centre). thalassia_city.gd adds these to the spots that thalassia_streets.gd lays avenues to.
static func sites(centre: Vector2) -> Dictionary:
	var s := {}
	for e in [["th-park", 71.0, 64.0], ["th-cinema", 150.0, 52.0], ["th-theatre", -95.0, 55.0]]:
		var b := deg_to_rad(float(e[1]))
		s[String(e[0])] = centre + Vector2(sin(b), cos(b)) * float(e[2])
	return s

func build(root: Node3D, spots: Dictionary, centre: Vector2, radius: float, deck_y: float) -> void:
	_root = root
	_y = deck_y
	_rng.seed = 7741
	if radius <= 0.0:
		return
	var at := sites(centre)
	_park(at["th-park"], centre)
	_cinema(at["th-cinema"], centre)
	_theatre(at["th-theatre"], centre)
	if spots.has("th-arcadia"):
		_mall(spots["th-arcadia"], centre)
	if spots.has("th-royal-palace"):
		_palace(spots["th-royal-palace"], centre)
	_shops(spots, centre)
	_flush()

# ---------------------------------------------------------------- helpers
func _mat(key: String, col: Color, glow := 0.0, metal := 0.0, rough := 0.6, alpha := 1.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m

func _ride_mat(mode: int, col: Color, glow: float, params := {}) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = RIDE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("glow", glow)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

func _put(mesh: Mesh, xf: Transform3D, mat: Material) -> void:
	if not _batches.has(mat):
		_batches[mat] = []
	_batches[mat].append([mesh, xf])

func _at(p: Vector2, up := 0.0, yaw := 0.0, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scl), Vector3(p.x, _y + up, p.y))

func _flush() -> void:
	for mat in _batches:
		var st := SurfaceTool.new()
		for piece in _batches[mat]:
			st.append_from(piece[0], 0, piece[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
	_batches.clear()

func _cyl(top: float, bottom: float, h: float, seg := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _sphere(r: float, hemi := false, seg := 20) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r if hemi else r * 2.0
	s.is_hemisphere = hemi
	s.radial_segments = seg
	s.rings = 10
	return s

func _torus(inner: float, outer: float, seg := 40, ring_seg := 6) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = seg
	t.ring_segments = ring_seg
	return t

func _light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	_root.add_child(l)

## a glowing sign, facing along `face` (a horizontal direction)
func _label(text: String, pos: Vector3, face: Vector2, col: Color, size := 0.02, fs := 96) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.03, 0.06)
	l.no_depth_test = false
	l.position = pos
	l.rotation.y = atan2(face.x, face.y)
	_root.add_child(l)

func _multi(mesh: Mesh, xf: Array[Transform3D], mat: Material, parent: Node3D = null, custom: Array = []) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if not custom.is_empty():
			mm.set_instance_custom_data(i, Color(float(custom[i]), 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 60, 80))
	(parent if parent else _root).add_child(mi)

## parts merged into one mesh (relative to the ride's hub) as a child of the ride node
func _ride_mesh(node: Node3D, parts: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	for piece in parts:
		st.append_from(piece[0], 0, piece[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 60, 80))
	node.add_child(mi)

func _node(p: Vector2, up := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(p.x, _y + up, p.y)
	_root.add_child(n)
	return n

# ---------------------------------------------------------------- Tidewater Amusement Park
func _park(c: Vector2, centre: Vector2) -> void:
	var d := (c - centre).normalized()      # outward
	var s := d.orthogonal()                  # across
	var yaw := atan2(d.x, d.y)
	var pink := Color("#ff3fb4")
	var cyan := Color("#38e8ff")
	var gold := Color("#ffcf5a")
	var violet := Color("#8f6bff")
	# the fairground: a round plate with a lit rim
	_put(_cyl(19.0, 19.5, 0.3, 48), _at(c, 0.15), _mat("park_floor", Color("#2a3050"), 0.0, 0.1, 0.7))
	_put(_torus(18.6, 19.4, 64, 5), _at(c, 0.4, 0.0, Vector3(1, 0.5, 1)), _mat("park_rim", cyan, 2.2))
	# the entrance arch on the avenue side, with its sign
	var arch := c - d * 18.0
	for sd in [-1.0, 1.0]:
		var pp: Vector2 = arch + s * 5.2 * sd
		_put(_cyl(0.7, 0.9, 9.0, 10), _at(pp, 4.5), _mat("park_gold", gold, 1.0, 0.7, 0.3))
	_put(_box(12.0, 1.8, 1.0), _at(arch, 9.2, yaw), _mat("park_sign", pink, 2.2))
	_label("TIDEWATER PARK", Vector3(arch.x, _y + 9.2, arch.y) - Vector3(d.x, 0, d.y) * 0.6, -d, Color("#fff4fb"), 0.016, 96)
	# string lights over the path
	var bulbs: Array[Transform3D] = []
	for k in 28:
		var a := float(k) / 27.0
		var along := lerpf(-5.2, 5.2, a)
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(arch.x + s.x * along, _y + 8.0 - 1.1 * sin(a * PI), arch.y + s.y * along)))
	_multi(_sphere(0.22, false, 6), bulbs, _mat("park_bulb", Color("#ffe9a8"), 3.0))
	_light(Vector3(arch.x, _y + 8.0, arch.y), Color("#ffb3e8"), 2.0, 22.0)
	# ferris wheel: hub 11.5 m up, rim 10 m, 16 upright gondolas
	var hubp := c + d * 3.0
	var fw := _node(hubp, 11.5)
	var ax := Vector3(s.x, 0, s.y)
	var ex := Vector3(d.x, 0, d.y)
	var parts: Array = []
	var rim_basis := Basis(Quaternion(Vector3.UP, ax))
	parts.append([_torus(9.8, 10.2, 48, 6), Transform3D(rim_basis, Vector3.ZERO)])
	parts.append([_torus(6.3, 6.6, 36, 6), Transform3D(rim_basis, Vector3.ZERO)])
	for k in 8:
		var ang := k * PI / 8.0
		var dir := ex * cos(ang) + Vector3.UP * sin(ang)
		var y_ax := ax.cross(dir)
		parts.append([_box(20.0, 0.18, 0.18), Transform3D(Basis(dir, y_ax, ax), Vector3.ZERO)])
	parts.append([_cyl(0.9, 0.9, 1.6, 12), Transform3D(rim_basis, Vector3.ZERO)])
	_ride_mesh(fw, parts, _ride_mat(0, Color("#dfe9ff"), 0.7, {"axis": ax, "speed": 0.12}))
	for side_k in [-1.0, 1.0]:
		var foot: Vector2 = hubp + s * 1.2 * side_k
		_put(_box(0.5, 12.0, 0.5), Transform3D(Basis(Vector3.UP, yaw), Vector3(foot.x + d.x * 5.0, _y + 5.8, foot.y + d.y * 5.0)), _mat("park_steel", Color("#7e8ba0"), 0.0, 0.7, 0.4))
		_put(_box(0.5, 12.0, 0.5), Transform3D(Basis(Vector3.UP, yaw), Vector3(foot.x - d.x * 5.0, _y + 5.8, foot.y - d.y * 5.0)), _mat("park_steel", Color("#7e8ba0"), 0.0, 0.7, 0.4))
	for pair in [[0, pink], [1, cyan]]:
		var gx: Array[Transform3D] = []
		var gc: Array = []
		for k in 8:
			var ang := (k * 2 + int(pair[0])) * TAU / 16.0
			var pos := ex * cos(ang) * 10.0 + Vector3.UP * sin(ang) * 10.0
			gx.append(Transform3D(Basis(Vector3.UP, yaw), pos))
			gc.append(float(k))
		_multi(_box(1.6, 1.4, 1.6), gx, _ride_mat(1, pair[1], 1.6, {"axis": ax, "speed": 0.12}), fw, gc)
	# carousel: a platform, a striped canopy and horses on poles, going round and up and down
	var cp := c + s * 11.0 - d * 4.0
	var cr := _node(cp, 0.0)
	var cparts: Array = []
	cparts.append([_cyl(5.2, 5.4, 0.7, 28), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))])
	cparts.append([_cyl(0.7, 0.7, 5.0, 10), Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0))])
	cparts.append([_cyl(0.1, 5.6, 2.0, 28), Transform3D(Basis.IDENTITY, Vector3(0, 6.5, 0))])
	cparts.append([_sphere(0.6, false, 8), Transform3D(Basis.IDENTITY, Vector3(0, 7.8, 0))])
	_ride_mesh(cr, cparts, _ride_mat(0, Color("#ffd1ec"), 0.9, {"axis": Vector3.UP, "speed": 0.5}))
	var hx: Array[Transform3D] = []
	var hc: Array = []
	for k in 8:
		var a := k * TAU / 8.0
		hx.append(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 3.6, 1.9, sin(a) * 3.6)))
		hc.append(float(k) * 0.8)
	_multi(_box(0.5, 1.3, 1.5), hx, _ride_mat(1, gold, 1.3, {"axis": Vector3.UP, "speed": 0.5, "bob": 0.35}), cr, hc)
	var hp: Array[Transform3D] = []
	for k in 8:
		var a := k * TAU / 8.0
		hp.append(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 3.6, 3.2, sin(a) * 3.6)))
	_multi(_cyl(0.05, 0.05, 3.4, 4), hp, _ride_mat(1, Color("#ffffff"), 0.8, {"axis": Vector3.UP, "speed": 0.5}), cr, hc)
	_light(Vector3(cp.x, _y + 6.0, cp.y), Color("#ffd8f2"), 2.0, 16.0)
	# drop tower: a lit mast with a ring that rises and falls
	var tp := c + d * 9.0 + s * 9.0
	_put(_box(1.4, 26.0, 1.4), _at(tp, 13.0), _mat("park_mast", Color("#5a6a92"), 0.2, 0.6, 0.4))
	_put(_box(1.8, 0.4, 1.8), _at(tp, 26.2), _mat("park_cap", pink, 2.4))
	var dt := _node(tp, 3.0)
	_ride_mesh(dt, [[_torus(1.7, 2.3, 24, 6), Transform3D(Basis(), Vector3.ZERO)], [_box(2.2, 0.35, 2.2), Transform3D(Basis(), Vector3(0, -0.3, 0))]], _ride_mat(2, violet, 1.5, {"speed": 0.6, "lift": 18.0}))
	# the coaster: a looping track (the curve the shader runs the cars on) on supports, a train of six cars
	var kp := c - d * 2.0 - s * 12.0
	var kr := 7.2
	var track := _mat("park_track", Color("#ff8a3d"), 0.6, 0.5, 0.35)
	var post := _mat("park_post", Color("#6f7c92"), 0.0, 0.6, 0.45)
	var n := 90
	for k in n:
		var t0 := TAU * float(k) / n
		var t1 := TAU * float(k + 1) / n
		var p0 := _curve(t0, kr)
		var p1 := _curve(t1, kr)
		var mid := (p0 + p1) * 0.5
		var dirv := (p1 - p0)
		var len := dirv.length()
		dirv = dirv.normalized()
		var sd := Vector3.UP.cross(dirv).normalized()
		var upv := dirv.cross(sd)
		_put(_box(0.9, 0.22, len + 0.1), Transform3D(Basis(sd, upv, dirv), Vector3(kp.x + mid.x, _y + mid.y + 0.5, kp.y + mid.z)), track)
		if k % 6 == 0:
			var h := mid.y
			_put(_cyl(0.14, 0.18, h, 6), Transform3D(Basis(), Vector3(kp.x + mid.x, _y + h / 2.0, kp.y + mid.z)), post)
	var kn := _node(kp, 0.0)
	var cars: Array[Transform3D] = []
	var cc: Array = []
	for k in 6:
		cars.append(Transform3D(Basis.IDENTITY, Vector3.ZERO))
		cc.append(-float(k) * 0.13)
	_multi(_box(1.4, 0.8, 1.6), cars, _ride_mat(3, Color("#38e8ff"), 1.4, {"speed": 0.35, "track_r": kr}), kn, cc)
	_light(Vector3(kp.x, _y + 10.0, kp.y), Color("#ffb070"), 1.6, 20.0)
	counts["park_rides"] = 5
	# board a ride: each opens its own cabin (ride_interiors.gd)
	doors.append({"kind": "ride-wheel", "label": "FERRIS WHEEL", "pos": hubp, "r": 4.5})
	doors.append({"kind": "ride-carousel", "label": "CAROUSEL", "pos": cp + s * 6.2, "r": 3.5})
	doors.append({"kind": "ride-tower", "label": "DROP TOWER", "pos": tp - d * 2.6, "r": 3.5})
	doors.append({"kind": "ride-coaster", "label": "COASTER", "pos": kp + d * 8.2, "r": 3.5})
	_arcade(c, d, s, yaw)

## the Reef Arcade: a low neon building just inside the park's arch, its door toward the avenue
func _arcade(c: Vector2, d: Vector2, s: Vector2, yaw: float) -> void:
	var p := c - d * 18.0 + s * 14.0
	var body := _mat("arc_body", Color("#15162a"), 0.05, 0.5, 0.3)
	_put(_box(10.0, 5.0, 8.0), _at(p, 2.5, yaw), body)
	_put(_box(10.4, 0.3, 8.4), _at(p, 5.1, yaw), _mat("arc_roof", Color("#38e8ff"), 2.0))
	var front := p - d * 4.1
	_put(_box(7.0, 1.6, 0.3), _at(front, 4.0, yaw), _mat("arc_sign", Color("#ff3fb4"), 2.2))
	_label("REEF ARCADE", Vector3(front.x, _y + 4.0, front.y) - Vector3(d.x, 0, d.y) * 0.3, -d, Color("#fff4fb"), 0.014, 96)
	_put(_box(3.2, 3.0, 0.2), _at(front, 1.6, yaw), _mat("arc_door", Color("#6fe8ff"), 1.8))
	var cols := [Color("#ff3fb4"), Color("#38e8ff"), Color("#ffcf5a"), Color("#8f6bff")]
	var offs := [-4.1, -2.6, 2.6, 4.1]
	for k in 4:
		var wp: Vector2 = front + s * float(offs[k])
		_put(_box(1.1, 1.8, 0.15), _at(wp, 2.4, yaw), _mat("arc_win%d" % k, cols[k], 1.5))
	_light(Vector3(front.x, _y + 4.0, front.y) - Vector3(d.x, 0, d.y) * 2.0, Color("#ff9be9"), 1.6, 14.0)
	doors.append({"kind": "arcade", "label": "REEF ARCADE", "pos": front - d * 2.0, "r": 5.5})

static func _curve(t: float, r0: float) -> Vector3:
	var r := r0 * (1.0 + 0.18 * cos(3.0 * t))
	return Vector3(r * cos(t), 6.0 + 4.5 * sin(2.0 * t), r * sin(t))

# ---------------------------------------------------------------- the Pearl Cinema
func _cinema(c: Vector2, centre: Vector2) -> void:
	var d := (c - centre).normalized()
	var f := -d                                 # the front faces the plaza
	var s := d.orthogonal()
	var yaw := atan2(d.x, d.y)
	var body := _mat("cin_body", Color("#1b1f36"), 0.05, 0.5, 0.3)
	var gold := Color("#ffcf5a")
	var mag := Color("#ff3fb4")
	var cyan := Color("#38e8ff")
	_put(_box(26.0, 13.0, 16.0), _at(c, 6.5, yaw), body)
	_put(_box(26.6, 0.5, 16.6), _at(c, 13.2, yaw), _mat("cin_cap", cyan, 2.0))
	# the marquee over the doors and its bulbs
	var front := c + f * 8.4
	_put(_box(18.0, 3.2, 0.7), _at(front, 9.6, yaw), _mat("cin_marquee", gold, 1.8))
	_label("PEARL CINEMA", Vector3(front.x, _y + 9.6, front.y) + Vector3(f.x, 0, f.y) * 0.5, f, Color("#2b1a00"), 0.022, 96)
	_put(_box(16.0, 0.4, 4.0), _at(front + f * 2.0, 5.0, yaw), _mat("cin_canopy", Color("#d8dcea"), 0.0, 0.6, 0.3))
	var bulbs: Array[Transform3D] = []
	for k in 22:
		var along := lerpf(-8.0, 8.0, float(k) / 21.0)
		var bp := front + f * 4.0 + s * along
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(bp.x, _y + 4.9, bp.y)))
		var tp := front + f * 0.5 + s * along
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(tp.x, _y + 11.4, tp.y)))
	_multi(_sphere(0.2, false, 6), bulbs, _mat("cin_bulb", Color("#fff1c2"), 3.0))
	# posters beside the doors: five lit boards
	var cols := [mag, cyan, Color("#ff8a3d"), Color("#8f6bff")]
	var offs := [-10.4, -6.8, 6.8, 10.4]
	for k in 4:
		var pp := front + f * 0.5 + s * float(offs[k])
		_put(_box(3.2, 4.4, 0.2), _at(pp, 3.2, yaw), _mat("poster%d" % k, cols[k], 1.4))
	# the blade sign, tall and lit
	var blade := c + f * 8.0 + s * 12.5
	_put(_box(1.4, 14.0, 0.6), _at(blade, 8.0, yaw), _mat("cin_blade", mag, 2.4))
	_label("CINEMA", Vector3(blade.x, _y + 8.0, blade.y) + Vector3(f.x, 0, f.y) * 0.4, f, Color("#fff4fb"), 0.016, 64)
	# the film reel on the roof, turning slowly
	var reel := _node(c + s * -7.0, 17.5)
	var rparts: Array = []
	var fb := Basis(Quaternion(Vector3.UP, Vector3(f.x, 0, f.y)))
	rparts.append([_torus(2.6, 3.1, 28, 6), Transform3D(fb, Vector3.ZERO)])
	rparts.append([_torus(0.3, 0.9, 12, 6), Transform3D(fb, Vector3.ZERO)])
	var fz := Vector3(f.x, 0, f.y)
	for k in 6:
		var a := k * TAU / 6.0
		var dir := Vector3(s.x, 0, s.y) * cos(a) + Vector3.UP * sin(a)
		rparts.append([_cyl(0.55, 0.55, 0.3, 10), Transform3D(fb, dir * 1.8)])
	_ride_mesh(reel, rparts, _ride_mat(0, cyan, 1.6, {"axis": fz, "speed": 0.4}))
	# searchlights over the roof
	var beam := _mat("cin_beam", Color("#bff4ff"), 1.0, 0.0, 0.2, 0.18)
	for sd in [-1.0, 1.0]:
		var bp: Vector2 = c + s * 10.0 * sd
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), 0.3 * sd)
		_put(_cyl(0.5, 1.6, 44.0, 10), Transform3D(tilt, Vector3(bp.x, _y + 34.0, bp.y)), beam)
	_light(Vector3(front.x, _y + 8.0, front.y) + Vector3(f.x, 0, f.y) * 3.0, Color("#ffd9a0"), 2.6, 24.0)
	doors.append({"kind": "cinema", "label": "PEARL CINEMA", "pos": c + f * 11.0, "r": 6.5})
	counts["cinema"] = 1

# ---------------------------------------------------------------- the Grand Tidal Theatre
func _theatre(c: Vector2, centre: Vector2) -> void:
	var d := (c - centre).normalized()
	var f := -d
	var s := d.orthogonal()
	var yaw := atan2(d.x, d.y)
	var ivory := _mat("th_ivory", Color("#d9d0bc"), 0.0, 0.0, 0.55)
	var gold := _mat("th_gold", Color("#e8b94a"), 0.7, 0.9, 0.25)
	var red := _mat("th_carpet", Color("#9a1830"), 0.5, 0.0, 0.8)
	# the playhouse behind: a tall hall under a dome
	_put(_box(20.0, 13.0, 15.0), _at(c + d * 2.0, 6.5, yaw), ivory)
	_put(_sphere(8.0, true, 28), _at(c + d * 3.0, 13.0, yaw), _mat("th_dome", Color("#3fb6a8"), 0.35, 0.8, 0.3))
	_put(_cyl(0.0, 0.5, 4.0, 8), _at(c + d * 3.0, 22.0, yaw), gold)
	# the portico: steps, six columns, an entablature and a pediment
	var por := c + f * 6.0
	for k in 3:
		_put(_box(21.0 - k * 1.4, 0.4, 7.0 - k * 0.7), _at(por + f * (3.2 - k * 0.5), 0.2 + k * 0.4, yaw), _mat("th_step", Color("#bfb7a4"), 0.0, 0.0, 0.7))
	for k in 6:
		var cp := por + s * (-8.0 + k * 3.2)
		_put(_cyl(0.7, 0.8, 9.0, 14), _at(cp, 5.6, yaw), ivory)
		_put(_cyl(0.95, 0.95, 0.4, 14), _at(cp, 10.3, yaw), gold)
	_put(_box(21.0, 1.6, 6.4), _at(por, 11.2, yaw), ivory)
	var pm := PrismMesh.new()
	pm.size = Vector3(21.0, 3.6, 6.4)
	_put(pm, _at(por, 14.0, yaw), ivory)
	_label("GRAND TIDAL THEATRE", Vector3(por.x, _y + 11.2, por.y) + Vector3(f.x, 0, f.y) * 3.3, f, Color("#ffe9a8"), 0.016, 96)
	var bulbs: Array[Transform3D] = []
	for k in 20:
		var bp := por + f * 3.3 + s * lerpf(-9.6, 9.6, float(k) / 19.0)
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(bp.x, _y + 10.2, bp.y)))
	_multi(_sphere(0.17, false, 6), bulbs, _mat("th_bulb", Color("#ffe3a0"), 3.0))
	# the red carpet to the door, two lanterns
	_put(_box(3.4, 0.06, 12.0), _at(c + f * 14.0, 0.45, yaw), red)
	for sd in [-1.0, 1.0]:
		var lp: Vector2 = c + f * 12.0 + s * 3.2 * sd
		_put(_cyl(0.1, 0.14, 3.0, 6), _at(lp, 1.5, yaw), gold)
		_put(_sphere(0.4, false, 8), _at(lp, 3.2, yaw), _mat("th_lamp", Color("#ffdca0"), 2.4))
	_light(Vector3(por.x, _y + 9.0, por.y) + Vector3(f.x, 0, f.y) * 3.0, Color("#ffd9a0"), 2.4, 24.0)
	doors.append({"kind": "theatre", "label": "GRAND TIDAL THEATRE", "pos": c + f * 12.0, "r": 6.5})
	counts["theatre"] = 1

# ---------------------------------------------------------------- Arcadia Mall: entrances, banners, a sign
func _mall(c: Vector2, centre: Vector2) -> void:
	var ink := _mat("mall_post", Color("#6f7c92"), 0.0, 0.6, 0.4)
	var cols := [Color("#ff3fb4"), Color("#38e8ff"), Color("#ffcf5a"), Color("#7dff9a")]
	for k in 4:
		var a := k * PI / 2.0 + 0.3
		var dir := Vector2(sin(a), cos(a))
		var door := c + dir * 14.6
		_put(_box(8.0, 0.5, 4.6), _at(door + dir * 1.8, 5.2, a), _mat("mall_canopy%d" % k, cols[k], 1.2, 0.2, 0.4))
		for sd in [-1.0, 1.0]:
			_put(_cyl(0.22, 0.26, 5.0, 8), _at(door + dir * 3.8 + dir.orthogonal() * 3.6 * sd, 2.5, a), ink)
	var toward := (centre - c).normalized()
	_label("ARCADIA MALL", Vector3(c.x, _y + 8.4, c.y) + Vector3(toward.x, 0, toward.y) * 14.2, toward, Color("#ffe9a8"), 0.02, 96)
	# banners on poles round the forecourt
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		var bp := c + Vector2(sin(a), cos(a)) * 19.0
		_put(_cyl(0.08, 0.1, 6.0, 6), _at(bp, 3.0), ink)
		_put(_box(1.4, 3.0, 0.1), _at(bp + Vector2(sin(a), cos(a)) * 0.2, 4.6, a), _mat("mall_banner%d" % (k % 4), cols[k % 4], 1.3))
	# the canopy that faces the plaza is the way in
	var best := c + toward * 18.0
	var bestd := -2.0
	for k in 4:
		var a := k * PI / 2.0 + 0.3
		var dir := Vector2(sin(a), cos(a))
		if dir.dot(toward) > bestd:
			bestd = dir.dot(toward)
			best = c + dir * 19.0
	doors.append({"kind": "mall", "label": "ARCADIA MALL", "pos": best, "r": 7.5})
	counts["mall"] = 1

# ---------------------------------------------------------------- the working districts' entrances (shop_interiors.gd)
const SHOP_AT := {"th-market": ["bazaar", "SUNKEN MARKET", "#ffcf5a"], "th-garden": ["conservatory", "CORAL GARDEN", "#7dff9a"],
	"th-research": ["lab", "RESEARCH RING LAB", "#6fe8ff"], "th-aqua-farms": ["farm", "AQUA FARMS", "#8dff6a"],
	"th-port": ["harbour", "PORT TERMINAL", "#ffb85a"]}

## a gatehouse in front of each district, facing the plaza: a lit lintel, a canopy, a sign and the way in
func _shops(spots: Dictionary, centre: Vector2) -> void:
	var n := 0
	for id in SHOP_AT:
		if not spots.has(id):
			continue
		var e: Array = SHOP_AT[id]
		var col := Color(String(e[2]))
		var p: Vector2 = spots[id]
		var toward := (centre - p).normalized()
		var c := p + toward * 8.0
		var yaw := atan2(toward.x, toward.y)
		var wall := _mat("shop_wall", Color("#7f93a3"), 0.0, 0.3, 0.5)
		_put(_box(9.0, 4.6, 5.0), _at(c, 2.3, yaw), wall)
		_put(_box(9.4, 0.3, 5.4), _at(c, 4.7, yaw), _mat("shop_roof", Color("#42525f"), 0.0, 0.4, 0.5))
		var front := c + toward * 2.6
		_put(_box(3.0, 3.0, 0.2), _at(front, 1.5, yaw), _mat("shop_door", Color("#161e26"), 0.0, 0.1, 0.6))
		_put(_box(4.0, 0.25, 0.3), _at(front + toward * 0.1, 3.2, yaw), _mat("shop_lintel_" + String(e[0]), col, 2.0))
		_put(_box(10.0, 0.4, 2.4), _at(front + toward * 1.2, 3.9, yaw), _mat("shop_canopy_" + String(e[0]), col, 0.8, 0.2, 0.5))
		_label(String(e[1]), Vector3(front.x, _y + 5.6, front.y) + Vector3(toward.x, 0, toward.y) * 0.4, toward, col.lightened(0.3), 0.02, 72)
		_light(Vector3(front.x, _y + 3.0, front.y) + Vector3(toward.x, 0, toward.y) * 2.0, col, 1.4, 10.0)
		doors.append({"kind": e[0], "label": String(e[1]), "pos": front + toward * 3.0, "r": 6.0})
		n += 1
	counts["shops"] = n

# ---------------------------------------------------------------- the Royal Palace: gate, steps, pools, wings, banners
func _palace(c: Vector2, centre: Vector2) -> void:
	var f := (centre - c).normalized()      # the front faces the plaza
	var s := f.orthogonal()
	var yaw := atan2(f.x, f.y)
	var ivory := _mat("ivory", Color("#cfc6b2"), 0.0, 0.0, 0.5)
	var gold := _mat("gold", Color("#e8b94a"), 0.7, 0.9, 0.25)
	var water := _mat("pal_pool", Color("#35d6ff"), 1.0, 0.2, 0.05, 0.8)
	# the grand stair up to the entrance
	for k in 5:
		_put(_box(14.0 - k * 0.6, 0.4, 3.0), _at(c + f * (12.0 + (4 - k) * 1.6), 0.2 + k * 0.45 - 0.45, yaw), _mat("pal_step", Color("#bdb4a0"), 0.0, 0.0, 0.7))
	# two wings with colonnades
	for sd in [-1.0, 1.0]:
		var w: Vector2 = c + s * 21.0 * sd
		_put(_box(14.0, 7.0, 10.0), _at(w, 3.5, yaw), ivory)
		_put(_box(14.6, 0.6, 10.6), _at(w, 7.2, yaw), gold)
		for k in 4:
			var cp: Vector2 = w + f * 5.6 + s * (-5.0 + k * 3.3)
			_put(_cyl(0.4, 0.45, 6.0, 10), _at(cp, 3.0, yaw), ivory)
		_put(_sphere(3.0, true, 16), _at(w, 7.5, yaw), gold)
		# reflecting pools flanking the avenue
		var pp: Vector2 = c + f * 20.0 + s * 6.0 * sd
		_put(_box(3.0, 0.25, 14.0), _at(pp, 0.2, yaw), water)
		_put(_box(3.4, 0.4, 14.4), _at(pp, 0.1, yaw), gold)
	# banners on the towers' faces
	var reds := [Color("#9a1830"), Color("#1e5fa8")]
	for k in 6:
		var a := k * TAU / 6.0
		var bp := c + Vector2(cos(a), sin(a)) * 9.5
		_put(_box(1.2, 5.0, 0.12), _at(bp + Vector2(cos(a), sin(a)) * 1.5, 9.0, -a + PI * 0.5), _mat("pal_banner%d" % (k % 2), reds[k % 2], 0.4))
	_label("THE ROYAL PALACE", Vector3(c.x, _y + 2.8, c.y) + Vector3(f.x, 0, f.y) * 10.7, f, Color("#ffe9a8"), 0.016, 96)
	doors.append({"kind": "palace", "label": "THE ROYAL PALACE", "pos": c + f * 16.0, "r": 8.0})
	counts["palace"] = 1
