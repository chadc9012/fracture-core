extends RefCounted
## THALASSIA, GLASS-AND-LIGHT (owner, Dec 6 14:07 + "design city like reference images": docs/reference/thalassia-dec6
## 01 underwater metropolis, 02 surface super-earth; the look only, our own names). Inside the dome, over the retro pass:
##   - garden domes: a lit drum of floors under a ribbed glass dome, a garden of trees and a glowing fountain orb inside;
##     one holds a hologram whale swimming in its glass
##   - banner blocks: square glass-and-steel mid-rises with lit floors, planted terraces and a roof garden, each with a
##     glowing trident banner down its face (the three-pronged sign of the Oceanic Council)
##   - the Central Spire: a tall steel stem with three buttress arches, glowing rings and a light-beam to the dome's glass
## Everything is batched by material; the sites are added to `spots` so the retro towers keep clear of them.

const Reef := preload("res://scripts/thalassia_reef.gd")

const DOMES := ["TIDEGARDEN", "PEARL CONSERVATORY", "KELP ATRIUM", "LAGOON HALL"]
const BLOCKS := ["ORCA HOUSE", "NAUTILUS TOWER", "BRINE & CO", "SEAGLASS TOWER", "OCEANIC COUNCIL", "DEEPLINE", "REEF EXCHANGE", "MERIDIAN"]
const STEEL := Color(0.16, 0.26, 0.4)
const CYAN := Color(0.3, 0.9, 1.0)
const VIOLET := Color(0.55, 0.4, 1.0)

static var spire_at := Vector3.ZERO
static var spire_h := 0.0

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
	_rng.seed = 6112
	var taken: Array = []
	for k in spots:
		taken.append(spots[k])
	_spire(taken)
	_domes(taken)
	_blocks(taken)
	for i in taken.size():
		if i >= spots.size():
			spots["gl_%d" % i] = taken[i]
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
		var bm := mat as BaseMaterial3D
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.emission_enabled:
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
	s.radial_segments = 20
	s.rings = 10
	return s

func _torus(r: float, t: float, seg := 28) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r - t
	m.outer_radius = r + t
	m.rings = seg
	m.ring_segments = 6
	return m

func _light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	_root.add_child(l)

func _sign(text: String, pos: Vector3, yaw: float, col: Color, size := 80) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.02
	l.modulate = col
	l.outline_size = 16
	l.outline_modulate = Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.9)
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

func _ceiling(d: float) -> float:
	return sqrt(maxf(0.0, _r * _r - d * d)) - 4.0

## a spot on the ring [d0, d1] from the centre, clear of `taken` by `gap`; Vector2.INF when none
func _site(taken: Array, d0: float, d1: float, gap: float, tries := 60) -> Vector2:
	for k in tries:
		var a := _rng.randf() * TAU
		var p := _c + Vector2(cos(a), sin(a)) * _rng.randf_range(d0, d1)
		if _clear(p, taken, gap):
			return p
	return Vector2.INF

# ---------------------------------------------------------------- the Central Spire
func _spire(taken: Array) -> void:
	var p := _site(taken, 6.0, 34.0, 15.0, 200)
	if p == Vector2.INF:
		counts["spire"] = 0
		return
	var d := (p - _c).length()
	var h := minf(_ceiling(d) + 2.0, 82.0)
	var steel := _mat("gl_steel", STEEL, 0.25, 0.8, 0.22)
	var cyan := _mat("gl_cyan", CYAN, 3.4)
	var beam := _mat("gl_beam", CYAN, 1.2, 0.0, 0.1, 0.16)
	var base := Vector3(p.x, _deck_y, p.y)
	spire_at = base
	spire_h = h
	# the stem: five tapering drums
	var seg_h := h * 0.82 / 5.0
	for s in 5:
		var r0 := lerpf(6.0, 1.3, float(s) / 5.0)
		var r1 := lerpf(6.0, 1.3, float(s + 1) / 5.0)
		_put(_cyl(r1, r0, seg_h, 8), _at(base + Vector3(0, seg_h * (s + 0.5), 0)), steel)
	# the glowing core: a bright strip up each of four faces
	for f in 4:
		var fb := Basis(Vector3.UP, TAU * f / 4.0 + PI * 0.25)
		_put(_box(0.35, h * 0.74, 0.3), Transform3D(fb, base + fb * Vector3(0, 0, 3.4) + Vector3(0, h * 0.42, 0)), cyan)
	# three rings round it, the middle one wide
	for k in 3:
		var y := h * (0.3 + 0.2 * k)
		var rr := lerpf(6.0, 1.3, y / (h * 0.82)) + (3.8 if k == 1 else 1.4)
		_put(_torus(rr, 0.3 if k != 1 else 0.5), _at(base + Vector3(0, y, 0)), cyan if k != 1 else steel)
		if k == 1:
			_put(_torus(rr - 0.2, 0.18), _at(base + Vector3(0, y + 0.5, 0)), cyan)
	# three buttress arches: swept struts from the ground out to the stem
	for k in 3:
		var ang := TAU * k / 3.0 + 0.4
		var out := Vector3(cos(ang), 0, sin(ang))
		var from := base + out * 13.0
		var to := base + out * 3.6 + Vector3(0, h * 0.42, 0)
		var mid := (from + to) * 0.5 + out * 3.0
		for half in 2:
			var a: Vector3 = from if half == 0 else mid
			var b: Vector3 = mid if half == 0 else to
			var dir := b - a
			_put(_box(1.3, 1.3, dir.length()), _at((a + b) * 0.5, Basis.looking_at(dir.normalized(), Vector3.UP)), steel)
		_put(_sphere(0.7), _at(from), cyan)
	# the crown: a needle and a beacon
	var top := h * 0.82
	_put(_cyl(0.05, 0.9, h - top, 8), _at(base + Vector3(0, top + (h - top) * 0.5, 0)), steel)
	_put(_sphere(0.9), _at(base + Vector3(0, h, 0)), cyan)
	# a light beam up to the dome's glass
	_put(_cyl(0.6, 0.6, _r * 0.5, 10), _at(base + Vector3(0, h + _r * 0.25, 0)), beam)
	_light(base + Vector3(0, h * 0.4, 0), CYAN, 3.0, 36.0)
	_light(base + Vector3(0, 5.0, 0), CYAN, 1.6, 20.0)
	_sign("CENTRAL SPIRE", base + Vector3(0, 7.5, 7.5), 0.0, CYAN, 90)
	taken.append(p)
	counts["spire"] = 1

# ---------------------------------------------------------------- the garden domes
func _domes(taken: Array) -> void:
	var n := 0
	for k in DOMES.size():
		var p := _site(taken, 36.0, 52.0, 22.0)
		if p == Vector2.INF:
			continue
		_garden_dome(p, DOMES[k], n)
		taken.append(p)
		n += 1
	counts["domes"] = n

func _garden_dome(p: Vector2, name: String, i: int) -> void:
	var steel := _mat("gl_steel", STEEL, 0.25, 0.8, 0.22)
	var cyan := _mat("gl_cyan", CYAN, 3.4)
	var glass := _mat("gl_glass", Color(0.55, 0.9, 1.0), 0.3, 0.0, 0.04, 0.22)
	var rib := _mat("gl_rib", Color(0.8, 0.92, 1.0), 0.6, 0.9, 0.2)
	var win := _mat("gl_win", Color(0.8, 0.95, 1.0), 1.7)
	var leaf := _mat("gl_leaf", Color(0.2, 0.62, 0.34), 0.35, 0.0, 0.7)
	var trunk := _mat("gl_trunk", Color(0.32, 0.22, 0.14), 0.0, 0.0, 0.8)
	var base := Vector3(p.x, _deck_y, p.y)
	var r := 13.0 + 2.0 * (i % 2)
	var drum := 7.5
	# the drum: two floors of lit windows round a steel wall, a deck ring on top
	_put(_cyl(r + 1.2, r + 2.2, drum, 40), _at(base + Vector3(0, drum * 0.5, 0)), steel)
	for f in 2:
		_put(_cyl(r + 1.28, r + 1.28, 1.2, 40), _at(base + Vector3(0, 2.4 + f * 2.8, 0)), win)
	_put(_torus(r + 1.2, 0.35, 40), _at(base + Vector3(0, drum, 0)), cyan)
	# the ribbed glass dome: a hemisphere, six meridian ribs, two latitude rings
	var gy := base + Vector3(0, drum, 0)
	_put(_sphere(r, true), _at(gy), glass)
	for m in 6:
		var mb := Basis(Vector3.UP, TAU * m / 6.0) * Basis(Vector3.RIGHT, PI * 0.5)
		_put(_torus(r, 0.12, 24), Transform3D(mb, gy), rib)
	for lat in 2:
		var ang := deg_to_rad(28.0 + 30.0 * lat)
		_put(_torus(r * cos(ang), 0.12, 32), _at(gy + Vector3(0, r * sin(ang), 0)), rib)
	# the garden: a lawn disc, a ring of trees, a path of lights, the fountain orb
	_put(_cyl(r - 0.6, r - 0.6, 0.4, 36), _at(gy + Vector3(0, 0.2, 0)), leaf)
	for t in 11:
		var ta := TAU * t / 11.0 + _rng.randf() * 0.3
		var td := _rng.randf_range(r * 0.45, r * 0.85)
		var tp := gy + Vector3(cos(ta) * td, 0.4, sin(ta) * td)
		var th := _rng.randf_range(2.6, 4.6)
		_put(_cyl(0.18, 0.28, th, 6), _at(tp + Vector3(0, th * 0.5, 0)), trunk)
		_put(_sphere(_rng.randf_range(1.3, 2.0)), _at(tp + Vector3(0, th + 0.6, 0)), leaf)
	_put(_cyl(1.6, 2.2, 0.8, 18), _at(gy + Vector3(0, 0.8, 0)), steel)
	_put(_sphere(1.5), _at(gy + Vector3(0, 2.8, 0)), cyan)
	_light(gy + Vector3(0, 3.0, 0), CYAN, 2.4, r * 1.8)
	if i == 0:
		_hologram_whale(gy + Vector3(0, r * 0.55, 0), r * 0.62)
	_sign(name, base + Vector3(0, drum + 1.2, r + 3.0).rotated(Vector3.UP, 0.0), 0.0, CYAN, 70)

## a whale of light swimming under the glass: body, tail, flukes, flippers
func _hologram_whale(at: Vector3, len: float) -> void:
	var holo := _mat("gl_holo", Color(0.35, 0.85, 1.0), 1.6, 0.0, 0.2, 0.55)
	var body := _sphere(len * 0.22)
	_put(body, Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 0.9, 0.9)), at), holo)
	_put(_cyl(len * 0.02, len * 0.09, len * 0.34, 8), _at(at + Vector3(-len * 0.58, 0.4, 0), Basis(Vector3.FORWARD, PI * 0.5 - 0.15)), holo)
	_put(_box(len * 0.05, 0.1, len * 0.3), _at(at + Vector3(-len * 0.78, 0.9, 0)), holo)
	_put(_box(len * 0.18, 0.08, len * 0.07), _at(at + Vector3(len * 0.12, -len * 0.14, len * 0.16), Basis(Vector3.UP, 0.5)), holo)
	_put(_box(len * 0.18, 0.08, len * 0.07), _at(at + Vector3(len * 0.12, -len * 0.14, -len * 0.16), Basis(Vector3.UP, -0.5)), holo)

# ---------------------------------------------------------------- the banner blocks
func _blocks(taken: Array) -> void:
	var n := 0
	for k in 10:
		if n >= 5:
			break
		var p := _site(taken, 26.0, 50.0, 13.0)
		if p == Vector2.INF:
			continue
		var d := (p - _c).length()
		var h := minf(_ceiling(d + 6.0), _rng.randf_range(22.0, 44.0))
		if h < 18.0:
			continue
		_block(p, h, n)
		taken.append(p)
		n += 1
	counts["blocks"] = n

func _block(p: Vector2, h: float, i: int) -> void:
	var steel := _mat("gl_steel", STEEL, 0.25, 0.8, 0.22)
	var glassy := _mat("gl_wall", Color(0.1, 0.2, 0.34), 0.5, 0.6, 0.15)
	var win := _mat("gl_win", Color(0.8, 0.95, 1.0), 1.7)
	var cyan := _mat("gl_cyan", CYAN, 3.4)
	var leaf := _mat("gl_leaf", Color(0.2, 0.62, 0.34), 0.35, 0.0, 0.7)
	var banner := _mat("gl_banner", VIOLET, 1.5)
	var base := Vector3(p.x, _deck_y, p.y)
	var w := _rng.randf_range(7.0, 10.0)
	_put(_box(w, h, w), _at(base + Vector3(0, h * 0.5, 0)), glassy)
	_put(_box(w + 1.2, 1.0, w + 1.2), _at(base + Vector3(0, 0.5, 0)), steel)
	var to_c := (_c - p).normalized()
	var yaw := atan2(to_c.x, to_c.y)
	var face := Basis(Vector3.UP, yaw)
	# lit floors on the two sides that show: a strip every 3.4 m; a planted terrace every third floor
	var floors := int(h / 3.4)
	for f in floors:
		var y := 2.2 + f * 3.4
		_put(_box(w - 1.0, 1.1, 0.14), Transform3D(face, base + face * Vector3(0, 0, w * 0.5 + 0.05) + Vector3(0, y, 0)), win)
		_put(_box(0.14, 1.1, w - 1.0), Transform3D(face, base + face * Vector3(w * 0.5 + 0.05, 0, 0) + Vector3(0, y, 0)), win)
		if f % 3 == 2:
			_put(_box(w + 2.0, 0.4, w + 2.0), _at(base + Vector3(0, y + 1.3, 0)), steel)
			for g in 4:
				_put(_sphere(0.8), _at(base + Vector3((g - 1.5) * (w + 1.0) / 3.0, y + 2.0, 0).rotated(Vector3.UP, yaw)), leaf)
	# a roof garden and a beacon
	_put(_box(w + 1.0, 0.5, w + 1.0), _at(base + Vector3(0, h + 0.25, 0)), steel)
	for g in 5:
		_put(_sphere(_rng.randf_range(0.9, 1.5)), _at(base + Vector3(_rng.randf_range(-w, w) * 0.4, h + 1.0, _rng.randf_range(-w, w) * 0.4)), leaf)
	_put(_cyl(0.06, 0.2, 5.0, 6), _at(base + Vector3(0, h + 3.0, 0)), steel)
	_put(_sphere(0.35), _at(base + Vector3(0, h + 5.5, 0)), cyan)
	# the trident banner: a violet panel down the face with three glowing prongs
	var bh := minf(h * 0.7, 14.0)
	var bc := base + face * Vector3(0, 0, w * 0.5 + 0.45) + Vector3(0, h * 0.5, 0)
	_put(_box(3.4, bh, 0.2), Transform3D(face, bc), banner)
	for pr in 3:
		var px := (pr - 1) * 0.95
		var ph := bh * (0.62 if pr == 1 else 0.46)
		_put(_box(0.28, ph, 0.12), Transform3D(face, bc + face * Vector3(px, -bh * 0.5 + ph * 0.5 + bh * 0.1, 0.16)), cyan)
	_put(_box(2.4, 0.25, 0.12), Transform3D(face, bc + face * Vector3(0, -bh * 0.2, 0.16)), cyan)
	_put(_box(0.28, bh * 0.4, 0.12), Transform3D(face, bc + face * Vector3(0, -bh * 0.42, 0.16)), cyan)
	_sign(BLOCKS[i % BLOCKS.size()], base + face * Vector3(0, 0, w * 0.5 + 0.9) + Vector3(0, 3.2, 0), yaw, CYAN, 56)
	if i % 2 == 0:
		_light(base + face * Vector3(0, 0, w * 0.5 + 3.0) + Vector3(0, h * 0.4, 0), VIOLET, 1.8, 18.0)
