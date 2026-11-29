extends RefCounted
## Thalassia's engineering (owner, Nov 29: "Work on both underwater terrain and underwater city"; the region board's skyline):
## what holds the city up and joins it — caisson pylons round the dome's foot, glass transit tubes from the dome to the Research
## Arcology, the Sunken Ruins' dig station and a kelp-valley farm station with shuttle pods sliding through them, a lit
## skyway ring and spokes inside the dome, the Trident Spire standing north of it, habitat towers on the seabed, and hover
## traffic on lanes over the city. Everything repeated is a MultiMesh, everything one-off is merged per material.

const Seabed := preload("res://scripts/world/seabed.gd")
const Reef := preload("res://scripts/thalassia_reef.gd")
const Phone := preload("res://scripts/phone.gd")

var _root: Node3D
var _h: Callable
var _dome := Vector2.ZERO
var _dome_r := 85.0
var _half := 160.0
var _deck_y := -INF
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _batches := {}
var _budget := 1.0
var counts := {}

const SHUTTLE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float length_m = 30.0;
uniform float speed = 0.1;
uniform vec3 col : source_color = vec3(0.6, 0.95, 1.0);
void vertex() {
	float t = fract(TIME * speed + INSTANCE_CUSTOM.x);
	// out and back: one pod per phase, eased at the stations
	float u = 0.5 - 0.5 * cos(t * 6.2831853);
	VERTEX.z += u * length_m;
}
void fragment() {
	float e = 0.6 + 0.4 * UV.x;
	ALBEDO = col * e;
}
"""

func build(root: Node3D, m: Dictionary, h: Callable, dome: Vector2, dome_r: float) -> void:
	_root = root
	_h = h
	_dome = dome
	_dome_r = dome_r
	_half = float(m.bounds.span) / 2.0
	_rng.seed = 6603
	match Phone.tier():
		"low":
			_budget = 0.5
		"medium":
			_budget = 0.75
		_:
			_budget = 1.0
	for k in 400:
		var a := k * 0.618 * TAU
		var d := sqrt(float(k) / 400.0) * dome_r
		_deck_y = maxf(_deck_y, _g(dome + Vector2(cos(a), sin(a)) * d))
	_pylons()
	var arc: Vector2 = dome + Vector2(dome_r + 44.0, 0.0)
	arc.x = minf(arc.x, _half - 14.0)
	_tube(Seabed.bearing_of(arc - dome), arc, 16.0, 14.0, "arcology")
	_tube(45.0, dome + _dir(45.0) * 138.0, 0.0, 6.0, "ruins")
	_tube(225.0, dome + _dir(225.0) * 128.0, 0.0, 6.0, "kelp")
	_skyways()
	_trident()
	_habitats()
	_flush()
	_traffic()

func _g(p: Vector2) -> float:
	return float(_h.call(p.x, p.y))

func _dir(bearing: float) -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(sin(a), -cos(a))

func _mat(key: String, col: Color, glow := 0.0, metal := 0.0, rough := 0.5, alpha := 1.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(col.r, col.g, col.b, alpha)
	mt.metallic = metal
	mt.roughness = rough
	if glow > 0.0:
		mt.emission_enabled = true
		mt.emission = col
		mt.emission_energy_multiplier = glow
	if alpha < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = mt
	return mt

func _put(mesh: Mesh, pos: Vector3, mat: Material, basis := Basis.IDENTITY) -> void:
	var key := str(mat.get_instance_id()) + mesh.get_class()
	if not _batches.has(key):
		_batches[key] = {"mat": mat, "items": []}
	_batches[key].items.append([mesh, Transform3D(basis, pos)])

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

func _cyl(top: float, bottom: float, hgt: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = hgt
	c.radial_segments = seg
	c.rings = 1
	return c

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy * (0.6 + 0.4 * _budget)
	l.omni_range = rng
	_root.add_child(l)
	counts["lights"] = int(counts.get("lights", 0)) + 1

## a strut standing on the seabed at `p` and rising to `top_y`: a flared foot, a ringed shaft
func _pylon(p: Vector2, top_y: float, r: float) -> void:
	var steel := _mat("sk_steel", Color(0.5, 0.6, 0.68), 0.05, 0.6, 0.4)
	var band := _mat("sk_band", Color(0.3, 0.9, 1.0), 2.0, 0.0, 0.4)
	var y0 := _g(p) - 1.5
	var hgt := maxf(top_y - y0, 2.0)
	_put(_cyl(r, r * 1.15, hgt), Vector3(p.x, y0 + hgt * 0.5, p.y), steel)
	_put(_cyl(r * 2.2, r * 3.0, 2.2, 14), Vector3(p.x, y0 + 0.4, p.y), steel)
	var rings := maxi(int(hgt / 7.0), 1)
	for k in rings:
		_put(_cyl(r * 1.08, r * 1.08, 0.35), Vector3(p.x, y0 + hgt * (float(k) + 0.6) / float(rings), p.y), band)
	counts["pylons"] = int(counts.get("pylons", 0)) + 1

func _pylons() -> void:
	# caissons: twelve legs round the dome's foot, taller where the seabed falls away
	for k in 12:
		var a := TAU * k / 12.0 + 0.13
		var p := _dome + Vector2(cos(a), sin(a)) * (_dome_r + 3.0)
		if absf(p.x) > _half - 4.0 or absf(p.y) > _half - 4.0:
			continue
		_pylon(p, _deck_y + 7.0, 1.7)

# ---------------------------------------------------------------- transit tubes

## a glass tube from the dome's rim at `bearing` to `to`, ending at an arcology (`y_off` over its floor) or a small station
func _tube(bearing: float, to: Vector2, end_off: float, y_off: float, kind: String) -> void:
	var glass := _mat("sk_glass", Color(0.5, 0.9, 1.0), 0.5, 0.0, 0.1, 0.28)
	var steel := _mat("sk_steel", Color(0.5, 0.6, 0.68), 0.05, 0.6, 0.4)
	var rib := _mat("sk_band", Color(0.3, 0.9, 1.0), 2.0, 0.0, 0.4)
	var a := _dome + _dir(bearing) * (_dome_r - 2.0)
	var b := to - _dir(bearing) * end_off
	if absf(b.x) > _half - 4.0 or absf(b.y) > _half - 4.0:
		return
	var ya := _deck_y + 6.0
	var yb := _g(to) + y_off + 1.0
	var pa := Vector3(a.x, ya, a.y)
	var pb := Vector3(b.x, yb, b.y)
	var len := pa.distance_to(pb)
	var dir := (pb - pa).normalized()
	var basis := Reef._frame(dir)
	_put(_cyl(2.6, 2.6, len, 14), (pa + pb) * 0.5, glass, basis)
	var ribs := int(len / 6.0)
	for k in ribs + 1:
		var pt := pa.lerp(pb, float(k) / maxf(ribs, 1))
		_put(_cyl(2.75, 2.75, 0.3, 14), pt, rib, basis)
	# a lit floor strip
	_put(_box(1.4, 0.1, len), (pa + pb) * 0.5 + Vector3(0, -2.0, 0), rib, Basis.looking_at(dir, Vector3.UP))
	# supports every 14 m
	var sup := int(len / 14.0)
	for k in range(1, sup + 1):
		var pt := pa.lerp(pb, float(k) / float(sup + 1))
		if pt.y - _g(Vector2(pt.x, pt.z)) > 4.0:
			_pylon(Vector2(pt.x, pt.z), pt.y - 2.4, 0.9)
	# the far station: a glass dome on a ring (the arcology is its own end)
	if kind != "arcology":
		_put(_cyl(6.5, 7.5, 1.6, 20), Vector3(to.x, _g(to) + 0.4, to.y), steel)
		var dome_mesh := SphereMesh.new()
		dome_mesh.radius = 6.0
		dome_mesh.height = 12.0
		dome_mesh.radial_segments = 20
		dome_mesh.rings = 10
		_put(dome_mesh, Vector3(to.x, _g(to) + 1.2, to.y), glass)
		_light(Vector3(to.x, _g(to) + 5.0, to.y), Color(0.4, 0.95, 1.0), 2.4, 24.0)
	counts["tubes"] = int(counts.get("tubes", 0)) + 1
	# the shuttle pods
	var pods := maxi(int(round(3.0 * _budget)), 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var pm := _box(1.5, 1.0, 4.2)
	mm.mesh = pm
	mm.instance_count = pods
	for i in pods:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(i) / pods, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Reef._shader_mat_static(SHUTTLE_SHADER, {"length_m": len - 5.0, "speed": 0.045 + 0.01 * _rng.randf()}, _mats)
	mi.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pa + dir * 2.5 + Vector3(0, -1.2, 0))
	mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, len + 8.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	counts["pods"] = int(counts.get("pods", 0)) + pods

# ---------------------------------------------------------------- skyways

func _skyways() -> void:
	# a lit ring walkway high over the city, on slender masts, and four spokes to a hub over the plaza
	var deck := _mat("sk_deck", Color(0.62, 0.74, 0.82), 0.1, 0.4, 0.4)
	var lamp := _mat("sk_lamp", Color(0.5, 0.95, 1.0), 1.1, 0.0, 0.4)
	var y := _deck_y + 24.0
	var r := _dome_r * 0.6
	var segs := 40
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var p0 := _dome + Vector2(cos(a0), sin(a0)) * r
		var p1 := _dome + Vector2(cos(a1), sin(a1)) * r
		var mid := (p0 + p1) * 0.5
		var d := Vector3(p1.x - p0.x, 0, p1.y - p0.y)
		var b := Basis.looking_at(d.normalized(), Vector3.UP)
		_put(_box(3.6, 0.5, d.length() + 0.3), Vector3(mid.x, y, mid.y), deck, b)
		_put(_box(0.12, 0.12, d.length()), Vector3(mid.x, y + 1.0, mid.y) + b.x * 1.8, lamp, b)
		_put(_box(0.12, 0.12, d.length()), Vector3(mid.x, y + 1.0, mid.y) - b.x * 1.8, lamp, b)
		if k % 5 == 0:
			_put(_cyl(0.5, 0.7, y - _deck_y), Vector3(p0.x, _deck_y + (y - _deck_y) * 0.5, p0.y), deck)
	# spokes in to the hub, and the hub's disc
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var p0 := _dome + Vector2(cos(a), sin(a)) * r
		var p1 := _dome + Vector2(cos(a), sin(a)) * 9.0
		var mid := (p0 + p1) * 0.5
		var d := Vector3(p1.x - p0.x, 0, p1.y - p0.y)
		var b := Basis.looking_at(d.normalized(), Vector3.UP)
		_put(_box(3.0, 0.5, d.length()), Vector3(mid.x, y, mid.y), deck, b)
		_put(_box(0.12, 0.12, d.length()), Vector3(mid.x, y + 1.0, mid.y) + b.x * 1.5, lamp, b)
		_put(_box(0.12, 0.12, d.length()), Vector3(mid.x, y + 1.0, mid.y) - b.x * 1.5, lamp, b)
	_put(_cyl(10.0, 10.0, 0.6, 28), Vector3(_dome.x, y, _dome.y), deck)
	_put(_cyl(9.8, 9.8, 0.2, 28), Vector3(_dome.x, y + 0.4, _dome.y), lamp)
	_light(Vector3(_dome.x, y + 3.0, _dome.y), Color(0.5, 0.95, 1.0), 2.8, 40.0)
	counts["skyways"] = segs + 4

# ---------------------------------------------------------------- the Trident Spire and the habitat towers

func _trident() -> void:
	# north of the dome on the seabed: a three-pronged spire for the sea-god, its prongs lit gold at the tips, a beacon
	# turning in the middle prong
	var stone := _mat("sk_stone", Color(0.46, 0.56, 0.6), 0.05, 0.2, 0.7)
	var gold := _mat("sk_gold", Color(1.0, 0.78, 0.28), 2.6, 0.5, 0.3)
	var p := _dome + _dir(0.0) * (_dome_r + 38.0)
	p.y = maxf(p.y, -_half + 18.0)
	var y := _g(p)
	_put(_cyl(9.0, 14.0, 5.0, 8), Vector3(p.x, y + 1.0, p.y), stone)
	_put(_cyl(5.0, 8.0, 4.0, 8), Vector3(p.x, y + 5.0, p.y), stone)
	_put(_cyl(1.6, 2.4, 40.0, 8), Vector3(p.x, y + 27.0, p.y), stone)   # the shaft
	for sgn in [-1.0, 0.0, 1.0]:
		var hgt := 22.0 if sgn == 0.0 else 17.0
		var base := Vector3(p.x + sgn * 6.5, y + 47.0, p.y)
		_put(_cyl(0.15, 0.7, hgt, 6), base + Vector3(0, hgt * 0.5 - 2.0, 0), gold)
		if sgn != 0.0:
			# the outer prongs spring from a crossbar curve
			_put(_box(7.0, 0.9, 0.9), Vector3(p.x + sgn * 3.2, y + 46.2, p.y), stone)
	_put(_box(14.0, 1.2, 1.2), Vector3(p.x, y + 46.0, p.y), stone)
	_light(Vector3(p.x, y + 64.0, p.y), Color(1.0, 0.82, 0.4), 4.0, 60.0)
	_light(Vector3(p.x, y + 20.0, p.y), Color(0.5, 0.9, 1.0), 2.4, 40.0)
	counts["trident"] = 1
	_root.set_meta("trident", Vector3(p.x, y, p.y))

func _habitats() -> void:
	# habitat towers: ringed lit stacks on the seabed in the gaps between the lands, with a mast each
	var hull := _mat("sk_hab", Color(0.55, 0.66, 0.74), 0.05, 0.5, 0.4)
	var win := _mat("sk_win", Color(1.0, 0.85, 0.5), 2.0, 0.0, 0.4)
	var band := _mat("sk_band", Color(0.3, 0.9, 1.0), 2.0, 0.0, 0.4)
	var bearings := [352.0, 160.0, 250.0, 292.0, 20.0]
	for k in maxi(int(round(5.0 * _budget)), 3):
		var bearing: float = bearings[k]
		var p := _dome + _dir(bearing) * _rng.randf_range(_dome_r + 30.0, _dome_r + 55.0)
		if absf(p.x) > _half - 12.0 or absf(p.y) > _half - 12.0:
			continue
		var y := _g(p)
		var tiers := _rng.randi_range(3, 5)
		var yy := y - 1.0
		for t in tiers:
			var r := 6.5 - t * 0.9
			var hh := _rng.randf_range(5.0, 8.0)
			_put(_cyl(r * 0.95, r, hh, 16), Vector3(p.x, yy + hh * 0.5, p.y), hull)
			_put(_cyl(r * 1.04, r * 1.04, 0.5, 16), Vector3(p.x, yy + hh * 0.55, p.y), win)
			yy += hh
		_put(_cyl(0.1, 0.3, 9.0, 6), Vector3(p.x, yy + 4.5, p.y), hull)
		_put(SphereMesh.new(), Vector3(p.x, yy + 9.2, p.y), band)
		_light(Vector3(p.x, yy + 6.0, p.y), Color(0.5, 0.95, 1.0), 2.0, 26.0)
		counts["habitats"] = int(counts.get("habitats", 0)) + 1

# ---------------------------------------------------------------- hover traffic

func _traffic() -> void:
	# hover cars on lanes over the city and out between the lands: orbit-shader bodies with their lamps lit
	var amber := Reef._shader_mat_static(Reef.ORBIT_SHADER, {"body": Color(1.0, 0.75, 0.3), "belly": Color(1.0, 0.95, 0.8), "glow": 0.9, "lamp_gain": 0.0, "wag": 0.0, "sweep": 0.2, "length_m": 1.0}, _mats)
	var cyan := Reef._shader_mat_static(Reef.ORBIT_SHADER, {"body": Color(0.4, 0.95, 1.0), "belly": Color(0.85, 1.0, 1.0), "glow": 0.9, "lamp_gain": 0.0, "wag": 0.0, "sweep": 0.2, "length_m": 1.0}, _mats)
	var mesh := _box(0.9, 0.32, 2.2)
	var lanes := [[26.0, 0.35, 5.0, amber, 26], [40.0, 0.2, 5.0, cyan, 22], [58.0, 0.14, 6.0, amber, 18], [86.0, 0.09, 9.0, cyan, 14]]
	for lane in lanes:
		var rad: float = lane[0]
		var n := maxi(int(round(int(lane[4]) * _budget)), 6)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = n
		var alt: float = 30.0 if rad < 50.0 else (12.0 if rad < 80.0 else 28.0)
		for i in n:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.9, 1.4)), Vector3.ZERO))
			# lanes alternate direction by the sign of the speed
			var spd: float = float(lane[1]) * _rng.randf_range(0.9, 1.1) * (1.0 if i % 2 == 0 else -1.0)
			mm.set_instance_custom_data(i, Color(_rng.randf() * TAU, rad + (i % 3 - 1) * float(lane[2]) * 0.3, spd, alt + (i % 4) * 2.2))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = lane[3]
		mi.position = Vector3(_dome.x, _deck_y, _dome.y)
		mi.custom_aabb = AABB(Vector3(-rad - 20, -10, -rad - 20), Vector3(rad * 2 + 40, 90, rad * 2 + 40))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
		counts["traffic"] = int(counts.get("traffic", 0)) + n
