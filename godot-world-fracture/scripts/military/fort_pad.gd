extends RefCounted
## Fort Kessler's gunship pad, after the owner's picture 05 (docs/reference/world-dec6, the cliff outpost): a dark
## armoured deck with its markings lit cyan — the octagon, the bar across it, the edge strips with lit studs — cyan lamp
## posts at its corners, crates and barriers at its side, and a conduit of light running from the pad to the tower's foot.
## And picture 09 (the desert base at dusk): `beacons` puts the red aviation lights on the roofs and masts for the night.

const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")

const CYAN := Color(0.25, 0.9, 1.0)
const SIZE := 26.0

static func _flat(col: Color, rough := 0.7, metal := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

static func _strip(p: Node3D, size: Vector3, pos: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var mi := Kit.slab(p, size, pos, mat, 0.0, yaw, false)
	return mi

## builds the pad round `at` (y = the ground), the conduit running to `to`; returns the pad's root
static func build(parent: Node3D, at: Vector3, to: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "GunshipPad"
	root.position = at
	parent.add_child(root)
	var deck := _flat(Color(0.16, 0.17, 0.19), 0.55, 0.6)
	var rim := _flat(Color(0.28, 0.29, 0.31), 0.5, 0.7)
	var lit := Kit.glyph(CYAN, 2.2)
	var h := SIZE * 0.5
	# the deck: a raised armoured plate in panels, a stepped rim round it
	Kit.slab(root, Vector3(SIZE + 1.2, 0.1, SIZE + 1.2), Vector3(0, 0.05, 0), rim, 0.03)
	for i in 3:
		for j in 3:
			Kit.slab(root, Vector3(SIZE / 3.0 - 0.12, 0.05, SIZE / 3.0 - 0.12), Vector3((i - 1) * SIZE / 3.0, 0.11, (j - 1) * SIZE / 3.0), deck, 0.03)
	var top := 0.145
	# the octagon and the bar across it
	var r := SIZE * 0.3
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var c := Vector3(cos(a), 0, sin(a)) * r * cos(PI / 8.0)
		_strip(root, Vector3(0.22, 0.02, 2.0 * r * sin(PI / 8.0)), c + Vector3(0, top, 0), lit, -a)
	_strip(root, Vector3(r * 0.9, 0.02, 0.35), Vector3(0, top, 0), lit)
	for sx in [-1.0, 1.0]:
		_strip(root, Vector3(0.35, 0.02, r * 0.7), Vector3(sx * r * 0.45, top, 0), lit)
	# the edge strips and their studs, a gap at each corner
	for side in 4:
		var yaw := side * PI * 0.5
		var b := Basis(Vector3.UP, yaw)
		_strip(root, Vector3(SIZE - 4.0, 0.02, 0.16), b * Vector3(0, top, h - 0.7), lit, yaw)
		for k in 7:
			var s := Kit.slab(root, Vector3(0.22, 0.08, 0.22), b * Vector3(-h + 2.0 + k * (SIZE - 4.0) / 6.0, top + 0.02, h - 0.2), lit, 0.02, yaw, false)
			s.name = "Stud"
	# lamp posts at the corners, cyan heads looking in
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var pp := Vector3(cx * (h + 1.4), 0, cz * (h + 1.4))
			Kit.slab(root, Vector3(0.22, 6.0, 0.22), pp + Vector3(0, 3.0, 0), rim, 0.04)
			Kit.slab(root, Vector3(0.5, 0.25, 0.5), pp + Vector3(0, 6.1, 0), lit, 0.04, 0.0, false)
			var l := OmniLight3D.new()
			l.light_color = CYAN
			l.light_energy = 1.4
			l.omni_range = 14.0
			l.position = pp + Vector3(0, 5.6, 0)
			root.add_child(l)
	# cargo at one side: crates and a striped barrier
	var crate := _flat(Color(0.26, 0.3, 0.27), 0.8, 0.3)
	for k in 3:
		Kit.slab(root, Vector3(1.6, 1.1, 1.2), Vector3(-h + 1.6 + k * 1.8, top + 0.55, -h - 2.6), crate, 0.05)
	Kit.slab(root, Vector3(1.6, 1.1, 1.2), Vector3(-h + 2.5, top + 1.65, -h - 2.6), crate, 0.05)
	# the conduit: an armoured pipe from the pad's edge to `to`, a lit line down its top
	var t2 := Vector2(to.x - at.x, to.z - at.z)
	# (from the middle of the pad's side that faces `to`)
	var a2 := Vector2(signf(t2.x) * (h + 0.8), 0) if absf(t2.x) > absf(t2.y) else Vector2(0, signf(t2.y) * (h + 0.8))
	var dir := t2 - a2
	if dir.length() > 2.0:
		var mid := (a2 + t2) * 0.5
		var yaw2 := atan2(dir.x, dir.y)
		Kit.slab(root, Vector3(1.2, 0.9, dir.length()), Vector3(mid.x, 0.45, mid.y), rim, 0.2, yaw2)
		_strip(root, Vector3(0.2, 0.04, dir.length()), Vector3(mid.x, 0.92, mid.y), lit, yaw2)
	return root

## picture 09: red aviation lights, a slow blink, on every point given (roof ridges, masts, the tower)
static func beacons(parent: Node3D, points: Array) -> Array:
	var out: Array = []
	var red := Kit.glyph(Color(1.0, 0.12, 0.08), 3.0)
	for pt: Vector3 in points:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		b.mesh = sm
		b.material_override = red
		b.position = pt
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(b)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.15, 0.1)
		l.light_energy = 1.2
		l.omni_range = 6.0
		b.add_child(l)
		out.append(b)
	return out
