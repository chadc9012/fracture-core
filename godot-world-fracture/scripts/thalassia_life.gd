extends RefCounted
## Thalassia's wildlife (owner, Nov 29: "Think GTA 5 and actual ocean floor with fish and sharks whales dolphins the works
## crabs all of it jellyfish i want it all"). thalassia_reef.gd dresses the ground and the drifting things; this fills the
## water: great whites and hammerheads on wide patrols, dolphin pods arcing over the reef, whales, sea turtles, a giant squid
## and anglerfish in the trench, morays in the ruins, octopuses in the caverns, stingrays on the sand, clownfish in the coral,
## crabs, starfish and urchins on the floor. Every animal is a body-of-revolution mesh built here and moved by the shared
## orbit shader alone (no per-frame script, one MultiMesh per group), so a hundred animals cost a few dozen draws.

const Seabed := preload("res://scripts/world/seabed.gd")
const Reef := preload("res://scripts/thalassia_reef.gd")
const Phone := preload("res://scripts/phone.gd")

var _root: Node3D
var _h: Callable
var _dome := Vector2.ZERO
var _dome_r := 85.0
var _half := 160.0
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _budget := 1.0
var counts := {}

func build(root: Node3D, m: Dictionary, h: Callable, dome: Vector2, dome_r: float) -> void:
	_root = root
	_h = h
	_dome = dome
	_dome_r = dome_r
	_half = float(m.bounds.span) / 2.0
	_rng.seed = 9917
	match Phone.tier():
		"low":
			_budget = 0.45
		"medium":
			_budget = 0.75
		_:
			_budget = 1.0
	_sharks()
	_dolphins()
	_turtles()
	_whales()
	_squid_and_anglers()
	_morays()
	_octopus()
	_stingrays()
	_clownfish()
	_crabs()
	_floor_life()

# ---------------------------------------------------------------- meshes

func _g(p: Vector2) -> float:
	return float(_h.call(p.x, p.y))

func _n(n: int) -> int:
	return maxi(int(round(n * _budget)), 1)

## a fish-like body along z (head -z, tail +z, unit length): `hx` / `hy` half-width and half-height, `dorsal` fin height,
## `tail` fluke half-span, `flat_tail` for a horizontal fluke (dolphin, whale), `pect` pectoral fin length, `hammer` for a
## hammerhead's wide head, `lamp` for an anglerfish's lure on a stalk
func _fish(hx: float, hy: float, dorsal: float, tail: float, flat_tail: bool, pect: float, hammer := 0.0, lamp := false, snout := 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)   # every vertex carries a UV (the lure's is 1)
	var rings := 12
	var segs := 8
	var pts: Array = []
	for i in rings + 1:
		var f := float(i) / rings
		var r := pow(sin(PI * clampf(0.03 + 0.94 * f, 0.0, 1.0)), 0.7) * lerpf(1.0, 0.16, smoothstep(0.5, 1.0, f))
		if snout > 0.0 and f < 0.2:
			r *= lerpf(0.55, 1.0, f / 0.2)   # a dolphin's beak
		var row: Array = []
		for j in segs + 1:
			var a := TAU * j / segs
			var y := sin(a) * r * hy
			if sin(a) < 0.0:
				y *= 0.75   # a flatter belly
			row.append(Vector3(cos(a) * r * hx, y, lerpf(-0.5, 0.5, f)))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_normal(Vector3(e.x / maxf(hx, 0.001), e.y / maxf(hy, 0.001), 0).normalized())
				st.add_vertex(e)
	# dorsal fin (a swept triangle) and tail fluke
	if dorsal > 0.0:
		for e in [Vector3(0, hy * 0.9, -0.1), Vector3(0, hy * 0.9, 0.12), Vector3(0, hy * 0.9 + dorsal, 0.12)]:
			st.set_normal(Vector3.RIGHT)
			st.add_vertex(e)
	for sgn in [-1.0, 1.0]:
		var tip := Vector3(sgn * tail, 0, 0.62) if flat_tail else Vector3(0, sgn * tail, 0.64)
		var root_a := Vector3(0, 0, 0.44)
		var root_b := Vector3(0, 0, 0.56)
		for e in [root_a, tip, root_b]:
			st.set_normal(Vector3.UP if flat_tail else Vector3.RIGHT)
			st.add_vertex(e)
		if pect > 0.0:
			var base := Vector3(sgn * hx * 0.8, -hy * 0.35, -0.2)
			for e in [base, base + Vector3(sgn * pect, -pect * 0.5, 0.14), base + Vector3(0, 0, 0.1)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(e)
	if hammer > 0.0:
		# the cephalofoil: a wide flat bar across the head
		for e in [Vector3(-hammer, 0, -0.5), Vector3(hammer, 0, -0.5), Vector3(hammer, 0, -0.36), Vector3(-hammer, 0, -0.5), Vector3(hammer, 0, -0.36), Vector3(-hammer, 0, -0.36)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	if lamp:
		# a stalk from the brow and the glowing lure (UV.x = 1 reads as light in the shader)
		var a := Vector3(0, hy * 0.8, -0.36)
		var b := Vector3(0, hy * 2.6, -0.5)
		for e in [a, a + Vector3(0.02, 0, 0), b, a + Vector3(0.02, 0, 0), b + Vector3(0.02, 0, 0), b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			for e in [b, b + Vector3(cos(a0), sin(a0), 0) * 0.04, b + Vector3(cos(a1), sin(a1), 0) * 0.04]:
				st.set_normal(Vector3.FORWARD)
				st.set_uv(Vector2(1, 0))
				st.add_vertex(e)
	return st.commit()

func _turtle_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 8
	var segs := 12
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * 0.5 * i / rings
		var row: Array = []
		for j in segs + 1:
			var lon := TAU * j / segs
			row.append(Vector3(cos(lon) * cos(lat) * 0.3, sin(lat) * 0.16, sin(lon) * cos(lat) * 0.4))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_normal((e / Vector3(0.3, 0.16, 0.4)).normalized())
				st.add_vertex(e)
	# front flippers (long, they flap), hind flippers, head
	for sgn in [-1.0, 1.0]:
		for e in [Vector3(sgn * 0.26, 0, -0.14), Vector3(sgn * 0.78, 0, -0.34), Vector3(sgn * 0.3, 0, -0.02)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
		for e in [Vector3(sgn * 0.14, 0, 0.36), Vector3(sgn * 0.34, 0, 0.55), Vector3(sgn * 0.08, 0, 0.4)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	for e in [Vector3(-0.07, 0.02, -0.38), Vector3(0.07, 0.02, -0.38), Vector3(0, 0.0, -0.62)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(e)
	return st.commit()

## a squid / octopus: a mantle (cone) and `arms` tapering arms trailing behind it (+z)
func _cephalopod(arms: int, arm_len: float, mantle: float, fins: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 8
	var segs := 8
	var pts: Array = []
	for i in rings + 1:
		var f := float(i) / rings
		var r := sin(PI * clampf(f * 0.85 + 0.08, 0.0, 1.0)) * 0.14
		var row: Array = []
		for j in segs + 1:
			var a := TAU * j / segs
			row.append(Vector3(cos(a) * r, sin(a) * r, lerpf(-0.5, -0.5 + mantle, f)))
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
	var r2 := RandomNumberGenerator.new()
	r2.seed = 12
	for k in arms:
		var ang := TAU * k / arms
		var base := Vector3(cos(ang) * 0.07, sin(ang) * 0.07, -0.5 + mantle)
		var pr := base
		var steps := 6
		for s in steps:
			var f := float(s + 1) / steps
			var nx := base + Vector3(cos(ang) * 0.05 * f + r2.randf_range(-0.02, 0.02), sin(ang) * 0.05 * f, f * arm_len)
			var w0 := 0.045 * (1.0 - float(s) / steps)
			var w1 := 0.045 * (1.0 - f)
			for e in [pr - Vector3(w0, 0, 0), pr + Vector3(w0, 0, 0), nx + Vector3(w1, 0, 0), pr - Vector3(w0, 0, 0), nx + Vector3(w1, 0, 0), nx - Vector3(w1, 0, 0)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(e)
			pr = nx
	if fins:
		for sgn in [-1.0, 1.0]:
			for e in [Vector3(sgn * 0.1, 0, -0.5 + mantle * 0.25), Vector3(sgn * 0.3, 0, -0.5 + mantle * 0.55), Vector3(sgn * 0.1, 0, -0.5 + mantle * 0.8)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(e)
	return st.commit()

func _crab_mesh() -> Mesh:
	# the body's long axis is z, so the orbit shader (which moves the animal along its z) walks it sideways, as a crab goes
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 10
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * 0.5 * i / rings
		var row: Array = []
		for j in segs + 1:
			var lon := TAU * j / segs
			row.append(Vector3(cos(lon) * cos(lat) * 0.22, sin(lat) * 0.12, sin(lon) * cos(lat) * 0.34))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_normal((e / Vector3(0.22, 0.12, 0.34)).normalized())
				st.add_vertex(e)
	for sgn in [-1.0, 1.0]:
		for k in 4:
			var z := -0.2 + 0.13 * k
			var knee := Vector3(sgn * 0.34, 0.14, z)
			var foot := Vector3(sgn * 0.5, -0.02, z + 0.04)
			for e in [Vector3(sgn * 0.18, 0.04, z), knee, Vector3(sgn * 0.18, 0.06, z), Vector3(sgn * 0.18, 0.04, z), knee + Vector3(0, 0.02, 0), knee, knee, foot, knee + Vector3(0, 0.02, 0)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(e)
		# claw arm and the pincer
		var arm := Vector3(sgn * 0.3, 0.06, -0.3)
		var claw := Vector3(sgn * 0.34, 0.07, -0.56)
		for e in [Vector3(sgn * 0.14, 0.05, -0.3), arm + Vector3(0, 0.02, -0.02), claw, claw, claw + Vector3(sgn * 0.1, 0, 0), claw + Vector3(sgn * 0.05, 0.0, -0.16)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	return st.commit()

func _star_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := TAU * k / 5.0
		var tip := Vector3(cos(a), 0.05, sin(a))
		var vl := Vector3(cos(a - TAU / 10.0) * 0.3, 0.08, sin(a - TAU / 10.0) * 0.3)
		var vr := Vector3(cos(a + TAU / 10.0) * 0.3, 0.08, sin(a + TAU / 10.0) * 0.3)
		for e in [Vector3(0, 0.13, 0), vl, tip, Vector3(0, 0.13, 0), tip, vr]:
			st.set_color(Color(0, 0, 0))
			st.set_uv(Vector2(0.5, 0.5 + e.y))
			st.set_normal(Vector3.UP)
			st.add_vertex(e)
	return st.commit()

func _urchin_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for k in 38:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.0, 1.0), r.randf_range(-1, 1)).normalized()
		var base := d * 0.2
		var tip := d * 0.62
		var side := d.cross(Vector3.UP).normalized() * 0.025
		for e in [base - side, base + side, tip]:
			st.set_color(Color(0, 0, 0))
			st.set_uv(Vector2(0.5, 1.0 if e == tip else 0.4))
			st.set_normal(d)
			st.add_vertex(e)
	return st.commit()

# ---------------------------------------------------------------- placing

func _mat(body: Color, belly: Color, glow := 0.25, wag := 1.0, wag_speed := 7.0, sweep := 1.0, flap := 0.0, len_m := 0.5) -> ShaderMaterial:
	return Reef._shader_mat_static(Reef.ORBIT_SHADER, {"body": body, "belly": belly, "glow": glow, "wag": wag, "wag_speed": wag_speed, "sweep": sweep, "flap": flap, "length_m": len_m}, _mats)

## one MultiMesh of `n` animals circling `centre` (local x, z) at `y` metres over the floor
func _group(kind: String, mesh: Mesh, mat: Material, centre: Vector2, n: int, size: Vector2, rad: float, spread: float, spd: float, y: float, yspread: float, range_m := 190.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(size.x, size.y)), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(_rng.randf() * TAU, rad + _rng.randf_range(-spread, spread), spd * _rng.randf_range(0.85, 1.15), y + _rng.randf_range(-yspread, yspread)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.position = Vector3(centre.x, _g(centre), centre.y)
	var ext := rad + spread + 12.0
	mi.custom_aabb = AABB(Vector3(-ext, -10, -ext), Vector3(ext * 2.0, 80, ext * 2.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_m > 0.0:
		mi.visibility_range_end = range_m + rad
	_root.add_child(mi)
	counts[kind] = int(counts.get(kind, 0)) + n

func _spot(id: String, seed_v: int, min_r := 0.0) -> Vector2:
	var sp := Seabed.spots(id, 1, seed_v, _dome_r, _half, min_r)
	return sp[0] if sp.size() > 0 else Vector2(_dome_r + 40.0, 0.0)

# ---------------------------------------------------------------- the animals

func _sharks() -> void:
	var white := _mat(Color(0.42, 0.48, 0.54), Color(0.93, 0.95, 0.97), 0.18, 0.9, 3.2, 1.8, 0.0, 0.5)
	var ham := _mat(Color(0.36, 0.4, 0.42), Color(0.82, 0.85, 0.82), 0.18, 0.9, 3.6, 1.2, 0.0, 0.5)
	var gm := _fish(0.1, 0.13, 0.12, 0.17, false, 0.14)
	var hm := _fish(0.09, 0.1, 0.12, 0.16, false, 0.12, 0.17)
	# great whites: big, alone, wide slow circles round the dome and over the reef
	for k in _n(4):
		var c := _dome + Vector2(cos(k * 1.7), sin(k * 1.7)) * _rng.randf_range(20.0, 60.0)
		_group("shark", gm, white, c, 1, Vector2(5.0, 6.5), _rng.randf_range(70.0, 120.0), 6.0, _rng.randf_range(0.05, 0.075), _rng.randf_range(12.0, 30.0), 3.0, 260.0)
	# hammerheads: a school of six over the Leviathan Basin
	_group("hammerhead", hm, ham, _spot("basin", 801, 100.0), _n(6), Vector2(3.2, 4.2), 34.0, 6.0, 0.08, 14.0, 4.0, 220.0)
	_group("hammerhead", hm, ham, _spot("trench", 802, 110.0), _n(4), Vector2(3.0, 4.0), 40.0, 5.0, 0.07, 18.0, 4.0, 220.0)

func _dolphins() -> void:
	var mat := _mat(Color(0.4, 0.5, 0.62), Color(0.9, 0.93, 0.96), 0.22, 0.8, 5.0, 3.5, 0.0, 0.5)
	var mesh := _fish(0.1, 0.13, 0.11, 0.2, true, 0.13, 0.0, false, 1.0)
	for k in _n(3):
		var sec: String = ["coral", "kelp", "ruins"][k % 3]
		_group("dolphin", mesh, mat, _spot(sec, 810 + k, 100.0), _n(6), Vector2(2.2, 2.9), _rng.randf_range(26.0, 48.0), 5.0, 0.16, _rng.randf_range(14.0, 24.0), 2.0, 200.0)

func _turtles() -> void:
	var mat := _mat(Color(0.3, 0.42, 0.28), Color(0.78, 0.8, 0.6), 0.2, 0.0, 1.0, 0.8, 0.45, 1.0)
	var mesh := _turtle_mesh()
	for k in _n(3):
		_group("turtle", mesh, mat, _spot("coral" if k % 2 == 0 else "kelp", 820 + k, 100.0), _n(3), Vector2(1.3, 2.0), _rng.randf_range(10.0, 22.0), 3.0, 0.11, _rng.randf_range(5.0, 11.0), 1.5, 150.0)

func _whales() -> void:
	# a pair of humpbacks and a calf, far out, singing past the dome (their own, slower, circuit to the one in the reef)
	var mat := _mat(Color(0.14, 0.2, 0.3), Color(0.8, 0.86, 0.9), 0.18, 0.7, 1.3, 2.4, 0.0, 0.5)
	var mesh := _fish(0.16, 0.18, 0.06, 0.34, true, 0.4, 0.0, false, 0.0)
	_group("whale", mesh, mat, _dome, 2, Vector2(15.0, 19.0), 175.0, 20.0, 0.028, 38.0, 8.0, 0.0)
	_group("whale", mesh, mat, _dome, 1, Vector2(7.0, 8.0), 150.0, 10.0, 0.03, 30.0, 4.0, 0.0)

func _squid_and_anglers() -> void:
	var squid := _mat(Color(0.55, 0.14, 0.2), Color(0.85, 0.5, 0.45), 0.7, 0.9, 1.6, 3.0, 0.0, 0.5)
	_group("giant_squid", _cephalopod(8, 0.9, 0.55, true), squid, _spot("trench", 830, 115.0), 1, Vector2(9.0, 9.0), 48.0, 6.0, 0.05, 20.0, 6.0, 0.0)
	var angler := _mat(Color(0.12, 0.1, 0.14), Color(0.25, 0.2, 0.22), 0.1, 0.8, 5.0, 1.2, 0.0, 0.5)
	var am := _fish(0.3, 0.3, 0.1, 0.18, false, 0.12, 0.0, true)
	for k in _n(3):
		_group("anglerfish", am, angler, _spot("trench", 835 + k, 105.0), 1, Vector2(1.8, 2.6), _rng.randf_range(8.0, 16.0), 2.0, 0.12, _rng.randf_range(4.0, 8.0), 1.5, 120.0)

func _morays() -> void:
	var mat := _mat(Color(0.3, 0.34, 0.14), Color(0.62, 0.58, 0.3), 0.12, 1.6, 2.4, 0.0, 0.0, 0.5)
	var mesh := _fish(0.035, 0.05, 0.03, 0.04, false, 0.0)
	for k in _n(5):
		_group("moray", mesh, mat, _spot("ruins", 840 + k, 100.0), 1, Vector2(2.4, 3.4), _rng.randf_range(1.5, 3.0), 0.5, 0.2, 1.2, 0.2, 90.0)

func _octopus() -> void:
	var mat := _mat(Color(0.7, 0.28, 0.22), Color(0.9, 0.55, 0.45), 0.3, 1.0, 2.0, 0.4, 0.0, 0.5)
	var mesh := _cephalopod(8, 0.5, 0.4, false)
	for k in _n(4):
		_group("octopus", mesh, mat, _spot("caverns", 850 + k, 100.0), 1, Vector2(1.6, 2.4), _rng.randf_range(3.0, 6.0), 1.0, 0.09, 1.5, 0.8, 100.0)

func _stingrays() -> void:
	var mat := _mat(Color(0.5, 0.44, 0.34), Color(0.88, 0.86, 0.8), 0.1, 0.0, 1.0, 0.3, 0.35, 1.0)
	var pts := [Vector3(0, 0, -0.5), Vector3(-0.55, 0, 0.0), Vector3(0, 0.05, 0.3), Vector3(0.55, 0, 0.0)]
	var mesh := _ray_again(pts)
	for k in _n(5):
		_group("stingray", mesh, mat, _spot(["kelp", "ruins", "basin", "coral", "caverns"][k % 5], 860 + k, 100.0), _n(2), Vector2(2.0, 3.2), _rng.randf_range(10.0, 24.0), 3.0, 0.08, 1.4, 0.2, 130.0)

func _ray_again(pts: Array) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for idx in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[idx])
	for e in [Vector3(-0.03, 0.03, 0.28), Vector3(0.03, 0.03, 0.28), Vector3(0, 0.02, 1.0)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(e)
	return st.commit()

func _clownfish() -> void:
	var mat := Reef._shader_mat_static(Reef.ORBIT_SHADER, {"body": Color(1.0, 0.45, 0.08), "belly": Color(1.0, 0.8, 0.5), "glow": 0.45, "wag": 1.0, "wag_speed": 12.0, "sweep": 0.4, "length_m": 0.5, "pattern": 1}, _mats)
	var blue := Reef._shader_mat_static(Reef.ORBIT_SHADER, {"body": Color(0.15, 0.45, 0.95), "belly": Color(0.6, 0.85, 1.0), "glow": 0.45, "wag": 1.0, "wag_speed": 12.0, "sweep": 0.5, "length_m": 0.5, "pattern": 2}, _mats)
	var mesh := _fish(0.11, 0.17, 0.12, 0.15, false, 0.09)
	for k in _n(10):
		_group("reef_fish", mesh, mat if k % 3 else blue, _spot("coral", 870 + k, 95.0), _n(9), Vector2(0.3, 0.55), _rng.randf_range(1.6, 4.0), 0.8, 0.5, 2.0, 0.8, 90.0)

func _crabs() -> void:
	var red := _mat(Color(0.8, 0.28, 0.16), Color(0.9, 0.62, 0.45), 0.2, 0.0, 1.0, 0.0, 0.0, 0.5)
	var tan := _mat(Color(0.6, 0.45, 0.3), Color(0.8, 0.7, 0.55), 0.15, 0.0, 1.0, 0.0, 0.0, 0.5)
	var mesh := _crab_mesh()
	for k in _n(14):
		var sec: String = ["coral", "kelp", "ruins", "caverns", "basin"][k % 5]
		var c := _spot(sec, 880 + k, 92.0)
		_group("crab", mesh, red if k % 2 == 0 else tan, c, _n(5), Vector2(0.35, 0.8), _rng.randf_range(1.5, 3.5), 1.0, 0.18, 0.08, 0.0, 70.0)
	# spider crabs on the trench lip: big and slow
	for k in _n(3):
		_group("crab", mesh, tan, _spot("trench", 900 + k, 100.0), 1, Vector2(1.6, 2.2), 3.0, 0.5, 0.08, 0.2, 0.0, 120.0)

func _floor_life() -> void:
	var shader: String = Reef.REEF_SHADER
	var star_mat := Reef._shader_mat_static(shader, {"glow": 0.2, "rough": 0.8, "tip": 0.0}, _mats)
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	var pal := [Color(0.95, 0.4, 0.2), Color(0.95, 0.65, 0.2), Color(0.85, 0.25, 0.4), Color(0.9, 0.5, 0.65)]
	for sec: String in ["coral", "kelp", "caverns", "ruins"]:
		for p in Seabed.spots(sec, _n(46), 910 + sec.length(), _dome_r, _half, 90.0):
			var s := _rng.randf_range(0.5, 1.3)
			xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, _g(p), p.y)))
			cols.append(pal[_rng.randi() % pal.size()])
	_multi("starfish", _star_mesh(), xf, cols, star_mat, 110.0)
	var ux: Array[Transform3D] = []
	var ucols: Array[Color] = []
	var upal := [Color(0.25, 0.1, 0.35), Color(0.12, 0.12, 0.2), Color(0.4, 0.12, 0.18)]
	for sec: String in ["coral", "ruins", "caverns", "basin"]:
		for p in Seabed.spots(sec, _n(40), 930 + sec.length(), _dome_r, _half, 90.0):
			var s := _rng.randf_range(0.5, 1.1)
			ux.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, _g(p) + 0.1, p.y)))
			ucols.append(upal[_rng.randi() % upal.size()])
	# the floor's own detail: pebbles, scallop shells, anemones, giant clams, sea fans, glowing plankton, bubble vents
	var peb_x: Array[Transform3D] = []
	var peb_c: Array[Color] = []
	for k in _n(800):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(_dome_r + 6.0, _half * 1.3)
		var p := Vector2(cos(a), sin(a)) * d
		if absf(p.x) > _half - 3.0 or absf(p.y) > _half - 3.0:
			continue
		var s := _rng.randf_range(0.15, 0.55)
		peb_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s * 1.4, s, s)), Vector3(p.x, _g(p) - s * 0.2, p.y)))
		var gv := _rng.randf_range(0.18, 0.42)
		peb_c.append(Color(gv * 0.9, gv, gv * 1.05))
	_multi("pebble", _blob(1.0, 0.7, 1.0, 4), peb_x, peb_c, Reef._shader_mat_static(shader, {"glow": 0.02, "rough": 0.95}, _mats), 90.0)
	var sh_x: Array[Transform3D] = []
	var sh_c: Array[Color] = []
	for sec: String in ["coral", "ruins", "kelp", "basin"]:
		for p in Seabed.spots(sec, _n(46), 950 + sec.length(), _dome_r, _half, 90.0):
			var s := _rng.randf_range(0.25, 0.6)
			sh_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(s, s * 0.5, s)), Vector3(p.x, _g(p) + 0.05, p.y)))
			sh_c.append([Color(0.95, 0.8, 0.7), Color(0.9, 0.55, 0.5), Color(0.95, 0.92, 0.8)][_rng.randi() % 3])
	_multi("shell", _blob(1.0, 0.6, 0.85, 6, 9.0), sh_x, sh_c, Reef._shader_mat_static(shader, {"glow": 0.12, "rough": 0.5, "tip": 0.0}, _mats), 90.0)
	var an_x: Array[Transform3D] = []
	var an_c: Array[Color] = []
	for p in Seabed.spots("coral", _n(60), 960, _dome_r, _half, 92.0):
		var s := _rng.randf_range(0.8, 1.7)
		an_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, _g(p), p.y)))
		an_c.append([Color(0.9, 0.35, 0.7), Color(0.4, 0.85, 0.6), Color(0.95, 0.6, 0.3)][_rng.randi() % 3])
	_multi("anemone", _anemone_mesh(), an_x, an_c, Reef._shader_mat_static(shader, {"glow": 0.5, "sway": 0.5, "tip": 0.7, "rough": 0.6}, _mats), 100.0)
	var cl_x: Array[Transform3D] = []
	var cl_c: Array[Color] = []
	for p in Seabed.spots("coral", _n(14), 961, _dome_r, _half, 95.0) + Seabed.spots("ruins", _n(8), 962, _dome_r, _half, 95.0):
		var s := _rng.randf_range(1.2, 2.6)
		cl_x.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, _g(p) + 0.1, p.y)))
		cl_c.append([Color(0.25, 0.7, 0.55), Color(0.35, 0.5, 0.85), Color(0.6, 0.3, 0.7)][_rng.randi() % 3])
	_multi("giant_clam", _blob(0.9, 0.55, 0.7, 9, 7.0), cl_x, cl_c, Reef._shader_mat_static(shader, {"glow": 0.9, "rough": 0.5, "tip": 0.0}, _mats), 110.0)
	_multi("urchin", _urchin_mesh(), ux, ucols, Reef._shader_mat_static(shader, {"glow": 0.12, "rough": 0.7, "tip": 0.6}, _mats), 100.0)

func _blob(sx: float, sy: float, sz: float, seed_v: int, ridges := 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 9
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * 0.5 * i / rings
		var row: Array = []
		for j in segs + 1:
			var lon := TAU * j / segs
			var rr := 1.0 + (Seabed.noise(cos(lon) * 2.0 + seed_v, sin(lon) * 2.0 + lat, seed_v) - 0.5) * 0.45
			if ridges > 0.0:
				rr *= 1.0 + 0.1 * sin(lon * ridges)   # a scallop's ribs
			row.append(Vector3(cos(lon) * cos(lat) * sx, sin(lat) * sy, sin(lon) * cos(lat) * sz) * rr)
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			for e in [a, b, c, a, c, d]:
				st.set_color(Color(0, 0, 0))
				st.set_uv(Vector2(0.5, clampf(e.y / maxf(sy, 0.001), 0.0, 1.0)))
				st.set_normal((e / Vector3(sx, maxf(sy, 0.001), sz)).normalized())
				st.add_vertex(e)
	return st.commit()

func _anemone_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for k in 16:
		var a := TAU * k / 16.0 + r.randf() * 0.3
		var base := Vector3(cos(a) * 0.12, 0, sin(a) * 0.12)
		var tip := base + Vector3(cos(a) * r.randf_range(0.1, 0.3), r.randf_range(0.5, 0.85), sin(a) * r.randf_range(0.1, 0.3))
		Reef._tube(st, base, tip, 0.035, 0.012, 4, 0.0, 1.0)
	return st.commit()

func _multi(kind: String, mesh: Mesh, xf: Array[Transform3D], cols: Array[Color], mat: Material, range_m: float) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = range_m
	_root.add_child(mi)
	counts[kind] = int(counts.get(kind, 0)) + xf.size()
