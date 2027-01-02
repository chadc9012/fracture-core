extends "res://scripts/mission/sites/story_site.gd"
## Mission 198 — The External Authority Station (the owner's script, conv-16): "a structure suspended above a vast field
## of fractured space … Six enormous rings surround a central tower. Each ring rotates independently, but none follows
## the same direction … Six docking platforms extend from the station. Beyond the six platforms, a smaller structure
## remains dark … The central tower opens. Inside is a circular chamber with six suspended record structures. At its
## center, a seventh structure is physically disconnected from the others." The boss fights in "the six-ring Authority
## Chamber"; the ending shows "an enormous dark installation suspended beyond the visible boundary of the network".
##
## Its look: reference 05 (cliff-military-outpost — stacked armoured blocks, glowing energy conduits, a landing pad with
## lit markings, a docked gunship, turrets, fog) and reference 07 (ring-city-highway — a giant ring over a spire, a beam of
## light up the middle). Our own names only.
##
## Laid out round its origin, the deck 45 m over the highest ground under it (the land is lost below in the fractured
## field): the round deck (r 70) with the armoured blocks on its rim, six bridges out to six docking platforms (r 104),
## the central tower (r 30) with the Authority Chamber at its foot, the six rings turning round the tower above the deck,
## the dark seventh structure out beyond the platforms.

const STEEL := Color(0.36, 0.39, 0.43)
const DARK := Color(0.12, 0.13, 0.16)
const CYAN := Color(0.35, 0.85, 1.0)
const AMBER := Color(1.0, 0.7, 0.3)
const RED := Color(1.0, 0.25, 0.3)

const DECK_R := 70.0
const PAD_R := 104.0
const PAD_HALF := 12.0
const BRIDGE_HALF := 4.5
const TOWER_R := 30.0

var _steel: Material
var _steel_dark: Material
var _deck: Material
var _grate: Material
var _cyan: Material
var _cyan_dim: Material
var _amber: Material
var _red: Material
var _crystal: Material
var _door_box := AABB()
var door: Node3D
var records: Array[Node3D] = []
var seventh: Node3D
var terminals: Array[Vector3] = []

func _init() -> void:
	RADIUS = 130.0
	LIFT = 45.0
	spawn_heading = PI
	# the land's own sky and sun over it (the cracked planet hangs there), a cool fill in the shadows, a violet haze
	mood = { "ambient": Color(0.62, 0.66, 0.78), "ambient_energy": 1.15, "fog": Color(0.42, 0.36, 0.55), "fog_density": 0.0022,
		"sun": -1.0, "exposure": 1.0, "background": Color(0, 0, 0, 0) }

func _ang(i: int) -> float:
	return PI * 0.5 + TAU * float(i) / 6.0

func _at(a: float, r: float) -> Vector2:
	return Vector2(cos(a), sin(a)) * r

func _build() -> void:
	_steel = _pbr("metal_plate", Color(0.78, 0.82, 0.88), 4.0, STEEL, 0.55)
	_steel_dark = _pbr("metal_plate_02", Color(0.42, 0.45, 0.5), 3.0, DARK, 0.6)
	_deck = _pbr("concrete_floor", Color(0.55, 0.58, 0.63), 10.0, Color(0.3, 0.32, 0.35), 0.8)
	_grate = _pbr("metal_grate_rusty", Color(0.6, 0.62, 0.66), 3.0, Color(0.25, 0.26, 0.28), 0.6)
	_cyan = _mat(CYAN, 0.3, 0.0, 1.4)
	_cyan_dim = _mat(Color(0.06, 0.12, 0.16), 0.4, 0.0, 0.4)
	_amber = _mat(AMBER, 0.4, 0.0, 1.3)
	_red = _mat(RED, 0.4, 0.0, 1.4)
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(0.3, 0.6, 0.8, 0.5)
	c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.roughness = 0.08
	c.metallic = 0.3
	c.emission_enabled = true
	c.emission = Color(0.3, 0.75, 1.0)
	c.emission_energy_multiplier = 0.6
	c.rim_enabled = true
	c.rim = 0.6
	_crystal = c
	_deck_and_rim()
	for i in 6:
		_bridge_and_pad(i)
	_tower()
	_chamber()
	_rings()
	_field_below()
	_seventh_beyond()
	_points()

# --------------------------------------------------------------------------------------------- the deck
func _deck_and_rim() -> void:
	_cyl(DECK_R, 3.0, 0, -3.0, 0, _deck, false, -1.0, null, 64)
	_cyl(DECK_R + 1.5, 6.0, 0, -9.0, 0, _steel_dark, false, DECK_R - 14.0, null, 64)   # the underside, tapering
	# lit lane lines from each bridge to the tower
	for i in 6:
		var a := _ang(i)
		for s in [-1.0, 1.0]:
			var p0 := _at(a, TOWER_R + 2.0) + _at(a + PI * 0.5, 3.2 * s)
			var p1 := _at(a, DECK_R - 1.0) + _at(a + PI * 0.5, 3.2 * s)
			var mid := (p0 + p1) * 0.5
			var l := _box(Vector3((p1 - p0).length(), 0.03, 0.12), mid.x, 0.0, mid.y, _cyan, false)
			l.rotation.y = -atan2((p1 - p0).y, (p1 - p0).x)
	# the rim: the armoured blocks of reference 05 between the bridges, conduits glowing in their faces, a turret on each
	for i in 6:
		var a := _ang(i) + TAU / 12.0
		var c := _at(a, DECK_R - 7.0)
		var deg := -rad_to_deg(a) + 90.0
		_box(Vector3(22.0, 7.0, 9.0), c.x, 0.0, c.y, _steel_dark, true, deg)
		_box(Vector3(14.0, 5.0, 7.0), c.x, 7.0, c.y, _steel, false, deg)
		var cc := _at(a, DECK_R - 11.6)
		var cond := _box(Vector3(18.0, 0.35, 0.3), cc.x, 3.2, cc.y, _cyan, false, deg)
		cond.rotation.y = deg_to_rad(deg)
		var t := _at(a, DECK_R - 7.0)
		_cyl(1.6, 1.4, t.x, 12.0, t.y, _steel_dark, false)
		var barrel := _box(Vector3(0.5, 0.5, 4.5), t.x, 12.6, t.y, _steel, false, deg)
		barrel.rotation.y = deg_to_rad(deg + 180.0)
		_light(c.x * 0.93, 8.5, c.y * 0.93, AMBER, 1.6, 16.0)
	# the rim rail, open where the six bridges leave
	var gaps: Array = []
	for i in 6:
		gaps.append(_ang(i))
	_rail_circle(DECK_R, 1.3, _steel, gaps, (BRIDGE_HALF * 2.0 + 0.6) / DECK_R, 96)

# --------------------------------------------------------------------------------------------- the bridges and platforms
func _bridge_and_pad(i: int) -> void:
	var a := _ang(i)
	var fwd := _at(a, 1.0)
	var side := _at(a + PI * 0.5, 1.0)
	var r0 := DECK_R - 0.5
	var r1 := PAD_R - PAD_HALF
	var mid := fwd * (r0 + r1) * 0.5
	var deg := -rad_to_deg(a)
	var b := _box(Vector3(r1 - r0, 1.2, BRIDGE_HALF * 2.0), mid.x, -1.2, mid.y, _grate, false)
	b.rotation.y = deg_to_rad(deg)
	for s in [-1.0, 1.0]:
		_rail(fwd * r0 + side * BRIDGE_HALF * s, fwd * r1 + side * BRIDGE_HALF * s, 1.3, _steel)
		var strip := _box(Vector3(r1 - r0, 0.06, 0.18), mid.x + side.x * (BRIDGE_HALF - 0.5) * s, 0.0, mid.y + side.y * (BRIDGE_HALF - 0.5) * s, _cyan, false)
		strip.rotation.y = deg_to_rad(deg)
	# the platform: a square deck with lit markings (reference 05's landing pad), its terminal at the far edge
	var c := fwd * PAD_R
	var pad := _box(Vector3(PAD_HALF * 2.0, 2.0, PAD_HALF * 2.0), c.x, -2.0, c.y, _steel_dark, false)
	pad.rotation.y = deg_to_rad(deg)
	var ring := _ring(8.0, 0.18, c.x, 0.03, c.y, _amber if i == 0 else _cyan_dim)
	ring.rotation.x = 0.0
	for k in 4:
		var corner := c + fwd * (PAD_HALF - 1.0) * (1.0 if k < 2 else -1.0) + side * (PAD_HALF - 1.0) * (1.0 if k % 2 == 0 else -1.0)
		_cyl(0.3, 0.6, corner.x, 0.0, corner.y, _amber, false)
	# its rails: three sides closed, the bridge side open
	var c0 := c - fwd * PAD_HALF
	var c1 := c + fwd * PAD_HALF
	_rail(c0 + side * PAD_HALF, c1 + side * PAD_HALF, 1.3, _steel)
	_rail(c0 - side * PAD_HALF, c1 - side * PAD_HALF, 1.3, _steel)
	_rail(c1 - side * PAD_HALF, c1 + side * PAD_HALF, 1.3, _steel)
	_rail(c0 + side * PAD_HALF, c0 + side * BRIDGE_HALF, 1.3, _steel)
	_rail(c0 - side * PAD_HALF, c0 - side * BRIDGE_HALF, 1.3, _steel)
	# the authorization terminal: a console with its screen towards the bridge
	var tp := c + fwd * (PAD_HALF - 3.5)
	_box(Vector3(2.4, 1.1, 1.0), tp.x, 0.0, tp.y, _steel, true, deg + 90.0)
	var scr := _box(Vector3(2.0, 1.2, 0.08), tp.x - fwd.x * 0.45, 1.3, tp.y - fwd.y * 0.45, _cyan, false, deg + 90.0)
	scr.rotation.x = deg_to_rad(-15.0)
	_label("AUTHORIZATION 0%d" % (i + 1), tp.x - fwd.x * 0.6, 2.9, tp.y - fwd.y * 0.6, CYAN, 0.012, -a + PI * 0.5 + PI)
	_light(tp.x, 3.0, tp.y, CYAN, 1.2, 10.0)
	terminals.append(P(tp.x - fwd.x * 2.0, 0.0, tp.y - fwd.y * 2.0))
	if i == 0:
		_ship(c + side * 3.0 + fwd * 1.0, a)

## the Operator's ship on the first platform (reference 05's docked gunship)
func _ship(c: Vector2, a: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = P(c.x, 2.6, c.y)
	n.rotation.y = -a + PI * 0.5
	var hull := MeshInstance3D.new()
	var hm := CapsuleMesh.new()
	hm.radius = 1.9
	hm.height = 13.0
	hull.mesh = hm
	hull.material_override = _steel
	hull.rotation.x = PI * 0.5
	n.add_child(hull)
	for s in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(5.5, 0.3, 3.2)
		w.mesh = wm
		w.material_override = _steel_dark
		w.position = Vector3(3.6 * s, -0.2, 1.0)
		n.add_child(w)
		var eng := MeshInstance3D.new()
		var em := CylinderMesh.new()
		em.top_radius = 0.7
		em.bottom_radius = 0.9
		em.height = 2.6
		eng.mesh = em
		eng.material_override = _steel_dark
		eng.rotation.x = PI * 0.5
		eng.position = Vector3(5.6 * s, -0.2, 2.2)
		n.add_child(eng)
		var glow := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.55
		gm.height = 1.1
		glow.mesh = gm
		glow.material_override = _glow(Color(0.3, 0.7, 1.0))
		glow.position = Vector3(5.6 * s, -0.2, 3.6)
		n.add_child(glow)
	var canopy := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 1.3
	cm.height = 1.6
	canopy.mesh = cm
	canopy.material_override = _mat(Color(0.08, 0.12, 0.16), 0.05, 0.6)
	canopy.position = Vector3(0, 1.1, -3.8)
	n.add_child(canopy)
	for s in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.15
		lm.bottom_radius = 0.2
		lm.height = 2.6
		leg.mesh = lm
		leg.material_override = _steel_dark
		leg.position = Vector3(2.2 * s, -1.4, 0)
		n.add_child(leg)
	var at := n.global_position
	_solid(AABB(Vector3(at.x - 3.5, floor_y, at.z - 3.5), Vector3(7.0, 4.0, 7.0)))

# --------------------------------------------------------------------------------------------- the tower
func _tower() -> void:
	# the Authority Chamber's wall (the tower's foot), its one door towards the first platform
	var door_a := _ang(0)
	var gap := 11.0 / TOWER_R
	var segs := 40
	for k in segs:
		var a0 := TAU * float(k) / segs
		var a1 := TAU * float(k + 1) / segs
		var mid := (a0 + a1) * 0.5
		if absf(wrapf(mid - door_a, -PI, PI)) < gap * 0.5:
			continue
		var p := _at(mid, TOWER_R)
		var w := _box(Vector3(TOWER_R * TAU / segs + 0.3, 16.0, 2.0), p.x, 0.0, p.y, _steel_dark if k % 2 else _steel, false, -rad_to_deg(mid) + 90.0)
		w.rotation.y = -mid + PI * 0.5
		if k % 4 == 0:
			var rib := _box(Vector3(0.25, 15.0, 0.25), p.x * 1.04, 0.5, p.y * 1.04, _cyan, false)
			rib.rotation.y = -mid + PI * 0.5
	_rail_circle(TOWER_R, 16.0, _steel, [door_a], gap, 64)
	# the door: two armoured leaves (solid until the tower opens, chapter E)
	door = Node3D.new()
	add_child(door)
	var dp := _at(door_a, TOWER_R)
	door.global_position = P(dp.x, 0.0, dp.y)
	door.rotation.y = -door_a + PI * 0.5
	for s in [-1.0, 1.0]:
		var leaf := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(5.4, 12.0, 1.2)
		leaf.mesh = lm
		leaf.material_override = _steel
		leaf.position = Vector3(2.75 * s, 6.0, 0)
		door.add_child(leaf)
		var seam := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.2, 11.0, 1.3)
		seam.mesh = sm
		seam.material_override = _red
		seam.position = Vector3(0.1 * s, 6.0, 0)
		door.add_child(seam)
	var dw := P(dp.x, 0.0, dp.y)
	_door_box = AABB(Vector3(dw.x - 6.0, dw.y, dw.z - 6.0), Vector3(12.0, 12.0, 12.0))
	_solid(_door_box)
	# the tower above the chamber: rising and narrowing, conduits up its faces, a beam of light from its crown (ref 07)
	_cyl(TOWER_R + 1.0, 2.0, 0, 16.0, 0, _steel_dark, false, TOWER_R - 2.0, null, 48)
	_cyl(22.0, 60.0, 0, 18.0, 0, _steel, false, 13.0, null, 32)
	_cyl(14.0, 16.0, 0, 78.0, 0, _steel_dark, false, 6.0, null, 24)
	for k in 8:
		var a := TAU * float(k) / 8.0
		var p0 := _at(a, 21.0)
		var strip := _box(Vector3(0.3, 58.0, 0.3), p0.x * 0.82, 19.0, p0.y * 0.82, _cyan, false)
		strip.rotation.z = 0.0
	var beam := _cyl(3.5, 400.0, 0, 94.0, 0, _glow(Color(0.25, 0.6, 1.0, 1.0) * 0.5), false, 2.0, null, 16)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(0, 96.0, 0, CYAN, 6.0, 80.0)

# --------------------------------------------------------------------------------------------- the Authority Chamber
func _chamber() -> void:
	_cyl(TOWER_R - 1.0, 0.1, 0, 0.0, 0, _grate, false, -1.0, null, 48)
	_ring(TOWER_R - 3.0, 0.2, 0, 0.12, 0, _cyan_dim)
	_ring(9.0, 0.2, 0, 0.12, 0, _cyan)
	_cyl(TOWER_R - 1.0, 0.6, 0, 15.4, 0, _steel_dark, false, -1.0, null, 48)      # its ceiling
	for k in 6:
		var a := _ang(k) + TAU / 12.0
		var p := _at(a, 21.0)
		# a suspended record structure: a tall prism hanging over a lit floor mark, turning slowly
		var n := Node3D.new()
		add_child(n)
		n.global_position = P(p.x, 5.5, p.y)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.2, 5.0, 2.2)
		mi.mesh = pm
		mi.material_override = _crystal
		n.add_child(mi)
		var low := MeshInstance3D.new()
		var lm := PrismMesh.new()
		lm.size = Vector3(2.2, 3.0, 2.2)
		low.mesh = lm
		low.material_override = _crystal
		low.rotation.z = PI
		low.position = Vector3(0, -4.0, 0)
		n.add_child(low)
		records.append(n)
		_spin(n, Vector3.UP, 0.25 + 0.05 * k)
		_ring(1.8, 0.1, p.x, 0.1, p.y, _cyan)
		_light(p.x, 4.0, p.y, CYAN, 1.4, 12.0)
		# the arm that links it to its platform's authorization channel: a conduit in the ceiling
		var c := _box(Vector3(0.4, 0.3, TOWER_R - 22.0), p.x * 1.2, 14.9, p.y * 1.2, _cyan, false)
		c.rotation.y = -a + PI * 0.5 + PI * 0.5
	# the seventh: dark, floating apart at the centre, no conduit to it
	seventh = Node3D.new()
	add_child(seventh)
	seventh.global_position = P(0, 6.5, 0)
	var sm := MeshInstance3D.new()
	var ob := PrismMesh.new()
	ob.size = Vector3(3.0, 6.5, 3.0)
	sm.mesh = ob
	sm.material_override = _mat(Color(0.04, 0.04, 0.06), 0.2, 0.7)
	seventh.add_child(sm)
	_spin(seventh, Vector3.UP, -0.08)
	# the central console between the door and the seventh
	var cp := _at(_ang(0), 12.0)
	_box(Vector3(4.0, 1.1, 1.6), cp.x, 0.0, cp.y, _steel, true, -rad_to_deg(_ang(0)))
	var scr := _box(Vector3(3.4, 0.06, 1.2), cp.x, 1.12, cp.y, _cyan, false, -rad_to_deg(_ang(0)))
	scr.rotation.x = 0.0
	_light(0, 12.0, 0, Color(0.6, 0.75, 1.0), 3.0, 45.0)
	for k in 6:
		var lp := _at(_ang(k), 26.0)
		_light(lp.x, 10.0, lp.y, Color(0.75, 0.82, 1.0), 1.6, 22.0)

# --------------------------------------------------------------------------------------------- the six rings
func _rings() -> void:
	# "Six enormous rings surround a central tower. Each ring rotates independently, but none follows the same direction."
	var tilts := [0.15, -0.35, 0.55, -0.7, 0.9, -1.1]
	var radii := [48.0, 58.0, 68.0, 80.0, 92.0, 106.0]
	var heights := [40.0, 48.0, 56.0, 62.0, 68.0, 74.0]
	for k in 6:
		var n := _ring(radii[k], 1.2 + k * 0.15, 0, heights[k], 0, _steel if k % 2 == 0 else _steel_dark)
		n.rotation = Vector3(tilts[k], TAU * k / 6.0, tilts[(k + 2) % 6] * 0.5)
		var lit := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radii[k] - 0.25
		tm.outer_radius = radii[k] + 0.25
		tm.rings = 96
		tm.ring_segments = 6
		lit.mesh = tm
		lit.material_override = _cyan if k % 2 == 0 else _amber
		lit.position = Vector3(0, 1.3 + k * 0.15, 0)
		n.get_child(0).add_child(lit)
		_spin(n.get_child(0), Vector3.UP, (0.05 + 0.02 * k) * (1.0 if k % 2 == 0 else -1.0))
		_spin(n, Vector3(1, 0, 0).rotated(Vector3.UP, k), 0.01 * (k + 1) * (-1.0 if k % 3 == 0 else 1.0))

# --------------------------------------------------------------------------------------------- the fractured field
func _field_below() -> void:
	# the land is lost under a dark field of broken space: a black floor far below, slabs of it tilted and split with
	# light in the cracks, drifting
	var floor_m := _mat(Color(0.02, 0.02, 0.035), 0.3, 0.3)
	var below := _cyl(900.0, 2.0, 0, -95.0, 0, floor_m, false, -1.0, null, 48)
	below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 198
	var crack := _mat(Color(0.5, 0.35, 1.0), 0.3, 0.0, 3.0)
	var slab_m := _mat(Color(0.05, 0.05, 0.08), 0.15, 0.6)
	for k in 70:
		var a := rng.randf() * TAU
		var r := 150.0 + rng.randf() * 500.0
		var p := _at(a, r)
		var s := Vector3(8.0 + rng.randf() * 40.0, 1.0 + rng.randf() * 3.0, 6.0 + rng.randf() * 30.0)
		var slab := _box(s, p.x, -90.0 + rng.randf() * 70.0, p.y, slab_m, false, rng.randf() * 360.0)
		slab.rotation.x = rng.randf_range(-0.5, 0.5)
		slab.rotation.z = rng.randf_range(-0.5, 0.5)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var seam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(s.x * 0.9, 0.2, 0.25)
		seam.mesh = bm
		seam.material_override = crack
		seam.position = Vector3(0, s.y * 0.5 + 0.05, rng.randf_range(-s.z * 0.3, s.z * 0.3))
		slab.add_child(seam)
		if k % 3 == 0:
			_spin(slab, Vector3(rng.randf(), 1.0, rng.randf()), rng.randf_range(-0.03, 0.03))
	# cracks of light across the far floor
	for k in 24:
		var a := rng.randf() * TAU
		var p := _at(a, 100.0 + rng.randf() * 600.0)
		var l := _box(Vector3(60.0 + rng.randf() * 160.0, 0.3, 1.2 + rng.randf() * 2.0), p.x, -94.0, p.y, crack, false, rng.randf() * 360.0)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## "an enormous dark installation suspended beyond the visible boundary of the network" — out past the platforms, dark,
## one red light on it
func _seventh_beyond() -> void:
	var a := _ang(3)
	var p := _at(a, 520.0)
	var m := _mat(Color(0.03, 0.03, 0.04), 0.3, 0.6)
	var n := _box(Vector3(90.0, 260.0, 70.0), p.x, -60.0, p.y, m, false, -rad_to_deg(a))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(140.0, 14.0, 110.0), p.x, 120.0, p.y, m, false, -rad_to_deg(a) + 20.0)
	_light(p.x, 140.0, p.y, RED, 8.0, 120.0)
	var beacon := _cyl(2.0, 4.0, p.x, 200.0, p.y, _red, false)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --------------------------------------------------------------------------------------------- where the chapters play
func _points() -> void:
	var a0 := _ang(0)
	var fwd := _at(a0, 1.0)
	spawn_point = P(fwd.x * (PAD_R - 4.0), 0.0, fwd.y * (PAD_R - 4.0))
	# A: docking (the opening) on the first platform; B: into the station, across the bridge onto the deck
	points["A"] = spawn_point
	points["B"] = P(fwd.x * (DECK_R - 8.0), 0.0, fwd.y * (DECK_R - 8.0))
	# C: the six authorization records — the terminals of the platforms across the deck (three relays)
	points["C"] = terminals[2]
	multi["C"] = [terminals[2], terminals[3], terminals[4]]
	# D: the verification process restored at the tower's door
	var dv := _at(a0 + 0.42, TOWER_R + 9.0)     # beside the door, not in front of it (its console stands there)
	points["D"] = P(dv.x, 0.0, dv.y)
	# E: into the Authority Chamber; F: its arena
	points["E"] = P(fwd.x * 14.0, 0.0, fwd.y * 14.0)
	arena_center = P(0, 0, 0)
	arena_entry = P(fwd.x * 20.0, 0.0, fwd.y * 20.0)
	points["F"] = arena_entry
	# G: the external authority record — two of the six record structures, then the seventh
	var rec1 := _at(_ang(0) + TAU / 12.0, 17.0)
	var rec4 := _at(_ang(3) + TAU / 12.0, 17.0)
	multi["G"] = [P(rec1.x, 0.0, rec1.y), P(rec4.x, 0.0, rec4.y), P(fwd.x * 4.0, 0.0, fwd.y * 4.0)]
	points["G"] = multi["G"][0]
	# H: the central display (the ending), before the seventh
	points["H"] = P(fwd.x * 6.0, 0.0, fwd.y * 6.0)

## is (x, z) on its walkable floor — the deck, a bridge or a platform?
func walkable(x: float, z: float) -> bool:
	var l := Vector2(x - position.x, z - position.z)
	if l.length() <= DECK_R + 0.5:
		return true
	for i in 6:
		var a := _ang(i)
		var fwd := _at(a, 1.0)
		var side := _at(a + PI * 0.5, 1.0)
		var f := l.dot(fwd)
		var s := absf(l.dot(side))
		if f >= DECK_R - 1.0 and f <= PAD_R - PAD_HALF + 0.5 and s <= BRIDGE_HALF + 0.3:
			return true
		if absf(f - PAD_R) <= PAD_HALF + 0.3 and s <= PAD_HALF + 0.3:
			return true
	return false

# --------------------------------------------------------------------------------------------- the story's moments
func on_chapter(id: String) -> void:
	var k := id.right(1)
	if k in ["E", "F", "G", "H"]:
		open_door()
	if k == "G":
		light_seventh()

func open_door() -> void:
	if door == null or not door.visible:
		return
	door.visible = false
	_unsolid(_door_box)

func door_open() -> bool:
	return door != null and not door.visible

func light_seventh() -> void:
	if seventh == null:
		return
	(seventh.get_child(0) as MeshInstance3D).material_override = _mat(Color(0.85, 0.9, 1.0), 0.2, 0.2, 2.5)
