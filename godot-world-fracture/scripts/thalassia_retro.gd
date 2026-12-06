extends RefCounted
## THALASSIA, RETRO-FUTURE (owner's list, Dec 5 19:34: "the underwater city like Futurama with flying cars"; the look only —
## none of the show's characters, logos or names; references docs/reference/world-dec6 07 and 08 for the towers).
## Inside the dome, round the districts:
##   - the towers: tall tapered stems on round plinths, three swept fins, chrome collars and neon rings, a glass bubble at
##     the top round a saucer floor, a needle and a beacon ball — pastel bodies, chrome, pink / mint / tangerine neon
##   - THE LOOP: a glass transport tube on pylons round the city with capsules of light whizzing through it, and four
##     stations whose lift tubes come down to the street; ENTER at one rides you up, round and down at the next
##     (arrival_view.gd `_step_tube`; the stations are `stations`)
##   - saucer-roofed kiosks on the plaza ring with neon names of our own, and big neon signs on the towers
## The flying cars over the streets are the skyline's hover traffic (thalassia_skyline.gd, the Meshy hover car).

const Reef := preload("res://scripts/thalassia_reef.gd")

## the tube's stations as the region's local positions: [{name, at (street, local), angle}] — set by build()
static var stations: Array = []
static var loop_centre := Vector3.ZERO
static var loop_r := 46.0
static var loop_y := 0.0

const STATION_NAMES := ["PLAZA LOOP", "PALACE GATE", "PORT SIDE", "NEON MILE"]
const KIOSKS := [["ATOMIC DONUTS", Color(1.0, 0.45, 0.75)], ["ROCKET ROLLS", Color(0.4, 1.0, 0.8)], ["MOONBEAM MALTS", Color(1.0, 0.85, 0.35)],
	["STARLANE DINER", Color(0.5, 0.8, 1.0)], ["PLANET PAWN", Color(1.0, 0.55, 0.2)], ["ORBIT OPTICS", Color(0.75, 0.55, 1.0)]]
const TOWER_SIGNS := ["HYPERDYNE", "LUNA LOFTS", "CORAL CORP", "TOMORROWTEL", "BUBBLE BANK", "NEPTUNIA", "AQUAMATIC", "GLOBEX TOWERS"]
const BODY := [Color(0.72, 0.9, 0.82), Color(0.95, 0.84, 0.66), Color(0.78, 0.74, 0.95), Color(0.96, 0.72, 0.66), Color(0.7, 0.86, 0.96)]
const NEON := [Color(1.0, 0.35, 0.7), Color(0.35, 1.0, 0.75), Color(1.0, 0.6, 0.2), Color(0.5, 0.7, 1.0)]

const POD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float radius = 46.0;
uniform float speed = 0.35;
uniform vec3 col : source_color = vec3(0.6, 1.0, 0.9);
void vertex() {
	float a = INSTANCE_CUSTOM.x * 6.2831853 + TIME * speed;
	// round the loop, the capsule along its tangent
	float c = cos(a);
	float s = sin(a);
	vec3 v = VERTEX;
	VERTEX = vec3(c * radius + v.x * c - v.z * s, v.y, s * radius + v.x * s + v.z * c);
}
void fragment() {
	ALBEDO = col * (0.75 + 0.25 * UV.x);
}
"""

var _root: Node3D
var _deck_y := 0.0
var _c := Vector2.ZERO
var _r := 85.0
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _batches := {}
var counts := {}

func build(root: Node3D, spots: Dictionary, centre: Vector2, radius: float, deck_y: float) -> void:
	_root = root
	_c = centre
	_r = radius
	_deck_y = deck_y
	_rng.seed = 3031
	var taken: Array = []
	for k in spots:
		taken.append(spots[k])
	_towers(taken)
	_loop(taken)
	_kiosks(taken)
	_flush()

# ---------------------------------------------------------------- helpers
func _mat(key: String, col: Color, glow := 0.0, metal := 0.0, rough := 0.5, alpha := 1.0) -> StandardMaterial3D:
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

func _put(mesh: Mesh, xf: Transform3D, mat: Material) -> void:
	if not _batches.has(mat):
		_batches[mat] = []
	_batches[mat].append([mesh, xf])

func _at(p: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, p)

func _flush() -> void:
	for mat in _batches:
		var st := SurfaceTool.new()
		for piece in _batches[mat]:
			st.append_from(piece[0], 0, piece[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		if (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or (mat as BaseMaterial3D).emission_enabled:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
	_batches.clear()

func _cyl(top: float, bottom: float, h: float, seg := 18) -> CylinderMesh:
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

func _sphere(r: float, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r if hemi else r * 2.0
	s.is_hemisphere = hemi
	s.radial_segments = 24
	s.rings = 12
	return s

func _torus(r: float, t: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r - t
	m.outer_radius = r + t
	m.rings = 28
	m.ring_segments = 8
	return m

func _light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	_root.add_child(l)

func _sign(text: String, pos: Vector3, yaw: float, col: Color, size := 96) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.02
	l.modulate = col
	l.outline_size = 18
	l.outline_modulate = Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, 0.9)
	l.shaded = false
	l.double_sided = true
	l.position = pos
	l.rotation.y = yaw
	_root.add_child(l)

func _clear(p: Vector2, taken: Array, d: float) -> bool:
	for t: Vector2 in taken:
		if t.distance_to(p) < d:
			return false
	return true

## how tall something at distance `d` from the centre can stand under the dome's glass
func _ceiling(d: float) -> float:
	return sqrt(maxf(0.0, _r * _r - d * d)) - 4.0

# ---------------------------------------------------------------- the towers
func _towers(taken: Array) -> void:
	var chrome := _mat("rt_chrome", Color(0.82, 0.86, 0.9), 0.05, 0.9, 0.18)
	var glass := _mat("rt_glass", Color(0.6, 0.95, 1.0), 0.35, 0.0, 0.05, 0.3)
	var n := 0
	var a0 := _rng.randf() * TAU
	for k in 30:
		var ang := a0 + TAU * k / 30.0
		var d := _rng.randf_range(54.0, 70.0)
		var p := _c + Vector2(cos(ang), sin(ang)) * d
		if not _clear(p, taken, 17.0):
			continue
		var h := minf(_ceiling(d), _rng.randf_range(40.0, 68.0))
		if h < 26.0:
			continue
		_tower(p, h, n, chrome, glass)
		taken.append(p)
		n += 1
	counts["towers"] = n

func _tower(p: Vector2, h: float, i: int, chrome: Material, glass: Material) -> void:
	var body := _mat("rt_body%d" % (i % BODY.size()), BODY[i % BODY.size()], 0.45, 0.2, 0.4)
	var neon_c: Color = NEON[i % NEON.size()]
	var neon := _mat("rt_neon%d" % (i % NEON.size()), neon_c, 3.2)
	var y := _deck_y
	var base := Vector3(p.x, y, p.y)
	# the plinth and its chrome collar
	_put(_cyl(4.6, 5.4, 2.4), _at(base + Vector3(0, 1.2, 0)), body)
	_put(_torus(4.9, 0.22), _at(base + Vector3(0, 2.5, 0)), neon)
	# the stem: tapering up, with a waist
	var stem_h := h * 0.68
	_put(_cyl(1.7, 3.3, stem_h * 0.55), _at(base + Vector3(0, 2.4 + stem_h * 0.275, 0)), body)
	_put(_cyl(2.4, 1.7, stem_h * 0.45), _at(base + Vector3(0, 2.4 + stem_h * 0.775, 0)), body)
	# windows: a lit stripe up the stem
	_put(_box(0.5, stem_h * 0.8, 0.12), _at(base + Vector3(0, 2.4 + stem_h * 0.45, 2.9)), _mat("rt_win", Color(1.0, 0.92, 0.7), 1.6))
	# three swept fins, chrome, from the plinth up the lower stem
	for f in 3:
		var fa := TAU * f / 3.0 + i
		var fb := Basis(Vector3.UP, fa)
		var fin_h := stem_h * 0.6
		var fin := _box(0.35, fin_h, 3.0)
		var off := fb * Vector3(0, 0, 3.6)
		var tilt := Basis(fb * Vector3.RIGHT, -0.12)
		_put(fin, Transform3D(tilt * fb, base + off + Vector3(0, 2.4 + fin_h * 0.5, 0)), chrome)
		# a neon edge on each fin
		_put(_box(0.12, fin_h * 0.95, 0.12), Transform3D(tilt * fb, base + fb * Vector3(0, 0, 5.1) + Vector3(0, 2.4 + fin_h * 0.5, 0)), neon)
	# neon rings round the stem
	for r in 3:
		var ry := 2.4 + stem_h * (0.3 + 0.22 * r)
		var rr := lerpf(3.0, 2.0, (ry - 2.4) / stem_h) + 0.6
		_put(_torus(rr, 0.16), _at(base + Vector3(0, ry, 0)), neon)
	# the saucer floor and its glass bubble
	var top := 2.4 + stem_h
	var bub := clampf(h * 0.12, 4.5, 7.5)
	_put(_cyl(bub + 2.2, bub * 0.6, 1.2, 32), _at(base + Vector3(0, top + 0.4, 0)), chrome)
	_put(_torus(bub + 2.2, 0.25), _at(base + Vector3(0, top + 1.0, 0)), neon)
	_put(_sphere(bub, true), _at(base + Vector3(0, top + 1.0, 0)), glass)
	_put(_cyl(bub * 0.5, bub * 0.5, 0.3, 24), _at(base + Vector3(0, top + 1.2, 0)), _mat("rt_win", Color(1.0, 0.92, 0.7), 1.6))
	# the needle and the beacon ball
	var needle_h := maxf(3.0, h - top - bub - 1.0)
	_put(_cyl(0.08, 0.4, needle_h, 8), _at(base + Vector3(0, top + bub + needle_h * 0.5, 0)), chrome)
	_put(_sphere(0.6), _at(base + Vector3(0, top + bub + needle_h, 0)), neon)
	# a big vertical neon name on the stem, facing the city
	var to_c := (_c - p).normalized()
	var yaw := atan2(to_c.x, to_c.y)
	_sign(TOWER_SIGNS[i % TOWER_SIGNS.size()], base + Vector3(to_c.x * 3.4, 2.4 + stem_h * 0.45, to_c.y * 3.4), yaw, neon_c, 110)

# ---------------------------------------------------------------- THE LOOP
func _loop(taken: Array) -> void:
	loop_r = minf(46.0, _r * 0.54)
	loop_y = _deck_y + 13.0
	loop_centre = Vector3(_c.x, _deck_y, _c.y)
	var glass := _mat("rt_tube", Color(0.6, 1.0, 0.95), 0.3, 0.0, 0.05, 0.24)
	var rib := _mat("rt_rib", Color(0.82, 0.86, 0.9), 0.1, 0.9, 0.2)
	var strip := _mat("rt_strip", Color(0.35, 1.0, 0.8), 2.6)
	var segs := 48
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var p0 := Vector3(_c.x + cos(a0) * loop_r, loop_y, _c.y + sin(a0) * loop_r)
		var p1 := Vector3(_c.x + cos(a1) * loop_r, loop_y, _c.y + sin(a1) * loop_r)
		var dir := (p1 - p0)
		var b := Reef._frame(dir)
		_put(_cyl(1.8, 1.8, dir.length() + 0.05, 16), _at((p0 + p1) * 0.5, b), glass)
		_put(_cyl(1.95, 1.95, 0.25, 16), _at(p0, b), rib)
		_put(_box(0.5, 0.06, dir.length()), _at((p0 + p1) * 0.5 + Vector3(0, -1.55, 0), Basis.looking_at(dir.normalized(), Vector3.UP)), strip)
		# pylons every few segments where the street under is clear
		if k % 4 == 2 and _clear(Vector2(p0.x, p0.z), taken, 6.0):
			_put(_cyl(0.45, 0.7, loop_y - _deck_y - 1.8), _at(Vector3(p0.x, _deck_y + (loop_y - _deck_y - 1.8) * 0.5, p0.z)), rib)
	# the capsules: light pods whizzing round
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _capsule()
	var pods := 6
	mm.instance_count = pods
	for i in pods:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(i) / pods, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Reef._shader_mat_static(POD_SHADER, {"radius": loop_r, "speed": 0.32}, _mats)
	mi.position = Vector3(_c.x, loop_y - 0.4, _c.y)
	mi.custom_aabb = AABB(Vector3(-loop_r - 5, -5, -loop_r - 5), Vector3(loop_r * 2 + 10, 10, loop_r * 2 + 10))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	counts["pods"] = pods
	# the four stations: a lift tube from the street up into the loop, a bubble platform, a neon name
	stations = []
	var picked := 0
	for k in 24:
		if picked >= 4:
			break
		var ang := TAU * (float(picked) / 4.0) + 0.35 + 0.12 * k
		var gp := _c + Vector2(cos(ang), sin(ang)) * loop_r
		var ok := _clear(gp, taken, 9.0)
		for s in stations:
			if absf(angle_difference(float(s.angle), ang)) < 0.9:
				ok = false
		if not ok:
			continue
		var name: String = STATION_NAMES[picked]
		var g := Vector3(gp.x, _deck_y, gp.y)
		_put(_cyl(3.2, 3.6, 0.5, 24), _at(g + Vector3(0, 0.25, 0)), rib)
		_put(_cyl(2.0, 2.0, loop_y - _deck_y, 18), _at(g + Vector3(0, (loop_y - _deck_y) * 0.5, 0)), glass)
		_put(_torus(2.2, 0.15), _at(g + Vector3(0, 2.8, 0)), strip)
		_put(_sphere(3.4, true), _at(g + Vector3(0, loop_y - _deck_y + 1.0, 0)), glass)
		_put(_cyl(3.6, 3.6, 0.4, 24), _at(g + Vector3(0, loop_y - _deck_y + 1.0, 0)), rib)
		var out := (gp - _c).normalized()
		_sign("THE LOOP · " + name, g + Vector3(out.x * 2.3, 4.0, out.y * 2.3), atan2(out.x, out.y), Color(0.45, 1.0, 0.85), 64)
		_light(g + Vector3(0, 3.0, 0), Color(0.45, 1.0, 0.85), 1.6, 12.0)
		stations.append({ "name": name, "at": g, "angle": ang })
		taken.append(gp)
		picked += 1
	counts["stations"] = stations.size()

func _capsule() -> Mesh:
	var c := CapsuleMesh.new()
	c.radius = 0.9
	c.height = 4.5
	c.radial_segments = 12
	c.rings = 4
	# lying along the loop's tangent (x)
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO))
	return st.commit()

## where a ride stands at fraction t (0..1) from station i to the next: up the lift, round the loop, down
static func ride_point(i: int, t: float) -> Vector3:
	if stations.is_empty():
		return Vector3.ZERO
	var a: Dictionary = stations[i % stations.size()]
	var b: Dictionary = stations[(i + 1) % stations.size()]
	var a0 := float(a.angle)
	var a1 := float(b.angle)
	while a1 <= a0:
		a1 += TAU
	var top_a := Vector3(loop_centre.x + cos(a0) * loop_r, loop_y, loop_centre.z + sin(a0) * loop_r)
	if t < 0.15:
		return (a.at as Vector3).lerp(top_a, t / 0.15)
	if t > 0.85:
		var top_b := Vector3(loop_centre.x + cos(a1) * loop_r, loop_y, loop_centre.z + sin(a1) * loop_r)
		return top_b.lerp(b.at as Vector3, (t - 0.85) / 0.15)
	var u := (t - 0.15) / 0.7
	var ang := lerpf(a0, a1, u * u * (3.0 - 2.0 * u))
	return Vector3(loop_centre.x + cos(ang) * loop_r, loop_y - 0.6, loop_centre.z + sin(ang) * loop_r)

# ---------------------------------------------------------------- the kiosks
func _kiosks(taken: Array) -> void:
	var chrome := _mat("rt_chrome", Color(0.82, 0.86, 0.9), 0.05, 0.9, 0.18)
	var glass := _mat("rt_glass", Color(0.6, 0.95, 1.0), 0.35, 0.0, 0.05, 0.3)
	var n := 0
	for k in 36:
		if n >= KIOSKS.size():
			break
		var ang := TAU * k / 36.0 * 2.7
		var d := _rng.randf_range(20.0, 34.0)
		var p := _c + Vector2(cos(ang), sin(ang)) * d
		if not _clear(p, taken, 13.0):
			continue
		var kk: Array = KIOSKS[n]
		# (the kiosks share the towers' four neons: every material is a draw call down here)
		var col: Color = NEON[n % NEON.size()]
		var neon := _mat("rt_neon%d" % (n % NEON.size()), col, 3.2)
		var base := Vector3(p.x, _deck_y, p.y)
		var body := _mat("rt_body%d" % (n % BODY.size()), BODY[n % BODY.size()], 0.45, 0.2, 0.4)
		# a round booth with a glass counter, under a flying-saucer roof on a chrome stalk
		_put(_cyl(2.4, 2.6, 2.4, 24), _at(base + Vector3(0, 1.2, 0)), body)
		_put(_cyl(2.45, 2.45, 0.9, 24), _at(base + Vector3(0, 1.9, 0)), glass)
		_put(_cyl(0.3, 0.3, 1.6, 10), _at(base + Vector3(0, 3.2, 0)), chrome)
		_put(_cyl(1.0, 4.6, 0.7, 32), _at(base + Vector3(0, 4.2, 0)), chrome)
		_put(_cyl(4.6, 3.6, 0.4, 32), _at(base + Vector3(0, 3.7, 0)), chrome)
		_put(_torus(4.4, 0.16), _at(base + Vector3(0, 3.85, 0)), neon)
		_put(_sphere(1.0, true), _at(base + Vector3(0, 4.5, 0)), glass)
		var to_c := (_c - p).normalized()
		_sign(String(kk[0]), base + Vector3(to_c.x * 4.8, 5.2, to_c.y * 4.8), atan2(to_c.x, to_c.y), col, 44)
		taken.append(p)
		n += 1
	counts["kiosks"] = n
