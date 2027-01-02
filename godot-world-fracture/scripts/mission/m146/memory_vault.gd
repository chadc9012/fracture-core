extends Node3D
## Mission 146's place: the Memory Vault inside the Shattered Origin (the owner's script, conv-11: "an enormous structure
## … six crystalline channels run through the walls … a massive circular doorway … a vast chamber filled with suspended
## crystalline structures … three memory chambers … the floor separates into six platforms"). Its look follows the
## owner's reference picture 06, jungle-ruins-glyph-monoliths (docs/reference/world-dec6): weathered stone, monoliths
## with carved glyphs glowing cyan, light shafts through the broken roof — an underground version of it. Our own names.
##
## Laid out along -z from its origin (the floor is flat at `floor_y`; the operator and everything spawned in it walk that
## floor while inside, `inside`):
##   the Outer Chamber (z 0 … -30): the six channels, five dark and one pulsing; the circular door at its far wall
##   the Central Archive (z -30 … -92, 64 m wide): suspended crystals, the first-memory platform, the three conduits and
##     the three anchors; the memory chambers A and C off its west side, B and the Voss terminal off its east
##   the Inner Memory Chamber (round, centre z -128, r 30): six platforms in a ring, three command relays on its wall,
##     the verification platform; sealed until the anchors are settled
## Every wall is solid (the operator's obstacle boxes); the doors' boxes come away when they open.

const Materials := preload("res://scripts/city/materials.gd")

const OUTER := Rect2(-16, -30, 32, 30)        # x, z (z runs negative: position.y is the far edge)
const ARCHIVE_Z0 := -30.0
const ARCHIVE_Z1 := -92.0
const ARCHIVE_HALF := 32.0
const ARENA_C := Vector2(0, -128)
const ARENA_R := 30.0
const WALL_H := 18.0
const CYAN := Color(0.35, 0.92, 1.0)
const AMBER := Color(1.0, 0.72, 0.35)
const RED := Color(1.0, 0.25, 0.35)

var floor_y := 0.0
var obstacles: Array[AABB] = []         # the operator's list (shared)
var _mine: Array[AABB] = []
var _door_box := AABB()
var _gate_box := AABB()
var door: Node3D
var gate: Node3D
var channels: Array[MeshInstance3D] = []
var channel_lit := 1
var _crystals: Array[Node3D] = []
var _t := 0.0

## the points the slice plays on (world positions, on the floor)
var spawn_point := Vector3.ZERO
var door_point := Vector3.ZERO
var memory_platform := Vector3.ZERO
var conduits: Array[Vector3] = []
var conduit_nodes: Array[Node3D] = []
var anchors: Array[Vector3] = []
var anchor_nodes: Array[Node3D] = []
var chambers := {}                      # "A" / "B" / "C" -> Rect2 in world x/z (walk in: it plays)
var chamber_points := {}                # "A" / "B" / "C" -> the projection's spot
var terminal_point := Vector3.ZERO
var arena_center := Vector3.ZERO
var arena_entry := Vector3.ZERO
var platforms: Array[Vector3] = []      # the six
var markers: Array[Vector3] = []        # twelve: two a platform (side 0, side 1)
var marker_nodes: Array[Node3D] = []
var relays: Array[Vector3] = []
var relay_nodes: Array[Node3D] = []
var verify_point := Vector3.ZERO
var verify_node: Node3D
var spawn_ring: Array[Vector3] = []     # the archive's walls, where the defenders come out

var _stone: Material
var _stone_dark: Material
var _floor: Material
var _glyph: Material
var _glyph_dim: Material
var _crystal: Material
var _crystal_dark: Material

func P(x: float, y: float, z: float) -> Vector3:
	return position + Vector3(x, floor_y - position.y + y, z)

## build it at `at` (its origin on the ground), the floor flat at the highest ground under its footprint
var keep: Array = []            # never hidden (the operator, the enemies, the waypoint)

func build(at: Vector3, obs: Array[AABB], ground_at: Callable) -> void:
	obstacles = obs
	position = Vector3(at.x, 0.0, at.z)
	var top := -INF
	for gx in range(-48, 49, 8):
		for gz in range(0, -160, -8):
			top = maxf(top, float(ground_at.call(at.x + gx, at.z + gz)))
	floor_y = top + 0.05
	_clear_footprint()
	_materials()
	_outer_chamber()
	_archive()
	_chambers()
	_arena()
	_roof_and_light()
	_water_and_growth()

## the region's own things where the vault stands (rocks, barriers, wrecks: their boxes would block the halls and their
## meshes would poke through the walls) are set aside while it is up, and come back when it goes
var _set_aside_boxes: Array[AABB] = []
var _hidden: Array[Node3D] = []

func _footprint_hit(b: AABB, pad := 2.0) -> bool:
	var lx0 := b.position.x - position.x
	var lx1 := b.end.x - position.x
	var lz0 := b.position.z - position.z
	var lz1 := b.end.z - position.z
	# the halls and chambers: x -50…50, z 2…-94; the arena: a square round its circle
	if lx1 > -50.0 - pad and lx0 < 50.0 + pad and lz1 > ARCHIVE_Z1 - pad and lz0 < 2.0 + pad:
		return true
	return lx1 > ARENA_C.x - ARENA_R - 3.0 and lx0 < ARENA_C.x + ARENA_R + 3.0 and lz1 > ARENA_C.y - ARENA_R - 3.0 and lz0 < ARENA_C.y + ARENA_R + 3.0

func _clear_footprint() -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		if _footprint_hit(obstacles[i]):
			_set_aside_boxes.append(obstacles[i])
			obstacles.remove_at(i)
	var world := get_parent()
	if world == null:
		return
	for n in world.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v == null or not v.visible or is_ancestor_of(v) or v is Light3D:
			continue
		var kept := false
		for k in keep:
			if is_instance_valid(k) and (k == v or k.is_ancestor_of(v)):
				kept = true
				break
		if kept:
			continue
		var b := v.get_aabb()
		if b.size == Vector3.ZERO:
			continue
		var gb := v.global_transform * b
		if gb.size.x > 90.0 or gb.size.z > 90.0:
			continue       # the terrain and the wide scatter: the floor covers them (it is laid at their highest point)
		if _footprint_hit(gb, 0.5):
			v.visible = false
			_hidden.append(v)

func _restore_footprint() -> void:
	for b in _set_aside_boxes:
		obstacles.append(b)
	_set_aside_boxes.clear()
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	_hidden.clear()

## inside its footprint (the floor the slice hands the operator and the Memory Defenders while they are in it)
func inside(x: float, z: float) -> bool:
	var lx := x - position.x
	var lz := z - position.z
	if lz <= 0.5 and lz >= ARCHIVE_Z1 and absf(lx) <= 48.0:
		return true
	return Vector2(lx, lz).distance_to(ARENA_C) <= ARENA_R + 1.0

func _materials() -> void:
	# the reference's weathered stone blocks, grey (rock_wall_08), its monoliths a paler worn face (rock_face_03, cooled
	# towards grey), and a worn tiled floor
	var stone := Color(0.72, 0.8, 0.9)
	_stone = Materials.pbr("rock_wall_08", stone, 3.0) if Materials.has("rock_wall_08") else _mat(Color(0.42, 0.44, 0.47), 0.95)
	_stone_dark = Materials.pbr("rock_wall_08", Color(0.52, 0.58, 0.66), 2.0) if Materials.has("rock_wall_08") else _mat(Color(0.25, 0.27, 0.3), 0.95)
	_floor = Materials.pbr("marble_tiles", Color(0.6, 0.62, 0.66), 4.0, 0.8) if Materials.has("marble_tiles") else _mat(Color(0.3, 0.32, 0.36), 0.6)
	_glyph = _mat(CYAN, 0.3, 0.0, 4.0)
	_glyph_dim = _mat(Color(0.08, 0.16, 0.2), 0.5, 0.0, 0.3)
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(0.25, 0.55, 0.75, 0.38)
	c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.roughness = 0.08
	c.metallic = 0.2
	c.emission_enabled = true
	c.emission = Color(0.3, 0.75, 1.0)
	c.emission_energy_multiplier = 0.4
	c.rim_enabled = true
	c.rim = 0.6
	_crystal = c
	var d := c.duplicate() as StandardMaterial3D
	d.albedo_color = Color(0.1, 0.12, 0.15, 0.9)      # a crystal gone dark: slate, a faint blue life left in it
	d.emission = Color(0.1, 0.18, 0.26)
	d.emission_energy_multiplier = 0.35
	_crystal_dark = d

## carved glyphs glowing cyan on a monolith face (the reference's carvings): a fixed Label3D of our own sigils
const GLYPHS := ["◇\n⟁\n◎", "⌬\n◇\n⊕", "◎\n⟐\n◇", "⊕\n⌬\n⟁", "⟐\n◎\n⌬"]
func _glyphs(at: Vector3, yaw: float, k: int, size := 0.02) -> Label3D:
	var l := Label3D.new()
	l.text = String(GLYPHS[k % GLYPHS.size()])
	l.font_size = 64
	l.pixel_size = size
	l.modulate = CYAN
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.line_spacing = 6.0
	add_child(l)
	l.global_position = at
	l.rotation.y = yaw
	return l

var _moss: Material
func _moss_cap(lx: float, ly: float, lz: float, w: float, d: float, deg := 0.0) -> void:
	if _moss == null:
		_moss = Materials.pbr("leafy_grass", Color(0.45, 0.6, 0.4), 1.5) if Materials.has("leafy_grass") else _mat(Color(0.2, 0.32, 0.18), 1.0)
	var mi := _box(Vector3(w, 0.18, d), lx, ly, lz, _moss, false, deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## light made visible — a beam or a shaft: added on top of what is behind it, never a solid pillar
func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m

func _mat(c: Color, rough := 0.85, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

# --------------------------------------------------------------------------------------------- building blocks
func _box(size: Vector3, lx: float, ly: float, lz: float, m: Material, solid := true, deg := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	mi.global_position = P(lx, ly + size.y * 0.5, lz)
	mi.rotation.y = deg_to_rad(deg)
	if solid and size.y > 0.4:
		var c := cos(mi.rotation.y)
		var s := sin(mi.rotation.y)
		var ex := absf(size.x * 0.5 * c) + absf(size.z * 0.5 * s)
		var ez := absf(size.x * 0.5 * s) + absf(size.z * 0.5 * c)
		var at := P(lx, ly, lz)
		_solid(AABB(Vector3(at.x - ex, at.y, at.z - ez), Vector3(ex * 2.0, size.y, ez * 2.0)))
	return mi

func _cyl(r: float, h: float, lx: float, ly: float, lz: float, m: Material, solid := true, r_top := -1.0, parent: Node3D = null, sides := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	mi.global_position = P(lx, ly + h * 0.5, lz)
	if solid and h > 0.4:
		var at := P(lx, ly, lz)
		_solid(AABB(Vector3(at.x - r * 0.8, at.y, at.z - r * 0.8), Vector3(r * 1.6, h, r * 1.6)))
	return mi

func _solid(b: AABB) -> void:
	obstacles.append(b)
	_mine.append(b)

func _unsolid(b: AABB) -> void:
	var i := obstacles.find(b)
	if i >= 0:
		obstacles.remove_at(i)
	_mine.erase(b)

func _light(lx: float, ly: float, lz: float, c: Color, energy := 2.0, rng := 18.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)
	l.global_position = P(lx, ly, lz)
	return l

## a wall run from (x0, z0) to (x1, z1), WALL_H high, with the monolith ribs and glyph bands of the reference
func _wall(x0: float, z0: float, x1: float, z1: float, thick := 2.0, glyphs := true) -> void:
	var a := Vector2(x0, z0)
	var b := Vector2(x1, z1)
	var len := a.distance_to(b)
	if len < 0.5:
		return
	var mid := (a + b) * 0.5
	var deg := rad_to_deg(atan2(-(b.y - a.y), b.x - a.x))
	_box(Vector3(len, WALL_H, thick), mid.x, 0, mid.y, _stone, true, deg)
	if not glyphs:
		return
	# ribs: monoliths standing proud of the wall every 8 m, a glyph strip down each
	var n := int(len / 8.0)
	var dir := (b - a) / len
	var inward := Vector2(-dir.y, dir.x)
	for i in n:
		var t := (i + 0.5) / float(n)
		var c := a.lerp(b, t) + inward * (thick * 0.5 + 0.5)
		_box(Vector3(1.6, WALL_H - 2.0, 1.0), c.x, 0, c.y, _stone_dark, false, deg)
		var g := a.lerp(b, t) + inward * (thick * 0.5 + 1.02)
		if i % 2 == 0:
			# the carving faces into the room
			_glyphs(P(g.x, 5.5 + float(i % 3), g.y), atan2(inward.x, inward.y), i + int(absf(a.x + a.y)), 0.022)
		else:
			_box(Vector3(0.22, 5.5, 0.05), g.x, 4.0 + float(i % 3), g.y, _glyph_dim, false, deg)
		if i % 3 == 1:
			_moss_cap(c.x, WALL_H - 2.0, c.y, 1.9, 1.3, deg)

# --------------------------------------------------------------------------------------------- the rooms
func _outer_chamber() -> void:
	_box(Vector3(32, 0.6, 30), 0, -0.6, -15, _floor, false)
	_wall(-16, 0, 16, 0)                        # behind the operator: the way back is sealed
	_wall(-16, 0, -16, -30, 2.0, false)
	_wall(16, 0, 16, -30, 2.0, false)
	# the far wall with the round doorway (9 m across): two piers and a lintel
	_wall(-16, -30, -5.5, -30)
	_wall(5.5, -30, 16, -30)
	_box(Vector3(11, WALL_H - 11.0, 2.0), 0, 11.0, -30, _stone)
	# the six crystalline channels run through the side walls: three a side, floor to roof
	for side in [-1, 1]:
		for k in 3:
			var z := -6.0 - k * 9.0
			var ch := _box(Vector3(0.6, WALL_H - 1.0, 1.4), side * 14.7, 0.5, z, _crystal_dark, false)
			channels.append(ch)
	_set_channel(0, true)
	# the door: a ring of carved stone and a disc that sinks into the floor when it opens
	door = Node3D.new()
	add_child(door)
	door.global_position = P(0, 0, -30)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.6
	tm.outer_radius = 5.6
	tm.rings = 32
	ring.mesh = tm
	ring.material_override = _stone_dark
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(0, 5.6, 0)
	door.add_child(ring)
	var glow := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 4.5
	tm2.outer_radius = 4.65
	tm2.rings = 48
	glow.mesh = tm2
	glow.material_override = _glyph
	glow.rotation.x = PI * 0.5
	glow.position = Vector3(0, 5.6, 0.55)
	door.add_child(glow)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 4.6
	dm.bottom_radius = 4.6
	dm.height = 0.8
	dm.radial_segments = 40
	disc.mesh = dm
	disc.material_override = _stone
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, 5.6, 0)
	disc.name = "Disc"
	door.add_child(disc)
	var at := P(0, 0, -30)
	_door_box = AABB(Vector3(at.x - 5.5, at.y, at.z - 1.0), Vector3(11, 11, 2))
	_solid(_door_box)
	spawn_point = P(0, 0, -8)
	door_point = P(0, 0, -26)
	_light(0, 9, -12, Color(0.55, 0.75, 1.0), 1.6, 26.0)

func _archive() -> void:
	var z0 := ARCHIVE_Z0
	var z1 := ARCHIVE_Z1
	var h := ARCHIVE_HALF
	_box(Vector3(h * 2.0, 0.6, z0 - z1), 0, -0.6, (z0 + z1) * 0.5, _floor, false)
	# the walls, with the chamber openings (A at z -42…-58, C at z -64…-80 on the west; B and the terminal on the east)
	_wall(-h, z0, -16, z0)
	_wall(16, z0, h, z0)
	for side in [-1.0, 1.0]:
		_wall(side * h, z0, side * h, -40.0)
		_wall(side * h, -60.0, side * h, -62.0)
		_wall(side * h, -82.0, side * h, z1)
	# the far wall: the arena's gate (10 m) in the middle
	_wall(-h, z1, -5.0, z1)
	_wall(5.0, z1, h, z1)
	_box(Vector3(10, WALL_H - 10.0, 2.0), 0, 10.0, z1, _stone)
	gate = Node3D.new()
	add_child(gate)
	gate.global_position = P(0, 0, z1)
	var slab := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(10, 10, 1.0)
	slab.mesh = sm
	slab.material_override = _crystal_dark
	slab.position = Vector3(0, 5.0, 0)
	slab.name = "Slab"
	gate.add_child(slab)
	var g := P(0, 0, z1)
	_gate_box = AABB(Vector3(g.x - 5.0, g.y, g.z - 1.0), Vector3(10, 10, 2))
	_solid(_gate_box)
	# the first-memory platform: a raised dais of three rings, a tall crystal over it
	memory_platform = P(0, 0, -58)
	_cyl(6.0, 0.35, 0, 0, -58, _stone_dark, false, 6.2, null, 24)
	_cyl(4.2, 0.35, 0, 0.35, -58, _floor, false, 4.4, null, 24)
	_cyl(0.9, 0.5, 0, 0.7, -58, _glyph, false, 0.9, null, 24)
	# the suspended crystals: clusters hung in the air, turning slowly
	var rng := RandomNumberGenerator.new()
	rng.seed = 146
	for i in 18:
		var n := Node3D.new()
		add_child(n)
		var x := rng.randf_range(-h + 6.0, h - 6.0)
		var z := rng.randf_range(z1 + 6.0, z0 - 6.0)
		n.global_position = P(x, rng.randf_range(8.0, 14.0), z)
		for k in 3:
			var mi := MeshInstance3D.new()
			var pm := PrismMesh.new()
			var s := rng.randf_range(0.7, 2.2)
			pm.size = Vector3(s, s * rng.randf_range(2.0, 3.2), s)
			mi.mesh = pm
			mi.material_override = _crystal
			mi.position = Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.2, 1.2))
			mi.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, PI if k == 1 else rng.randf_range(-0.3, 0.3))
			n.add_child(mi)
		_crystals.append(n)
	# the three conduits: stone columns with a crystal core, a ring on the floor to stand in
	for lp in [Vector2(-22, -42), Vector2(22, -42), Vector2(0, -86)]:
		conduits.append(P(lp.x, 0, lp.y))
		conduit_nodes.append(_pillar(lp.x, lp.y, false))
	# the three independent memory anchors: lower obelisks with an amber face
	for lp in [Vector2(-22, -74), Vector2(22, -74), Vector2(0, -46)]:
		anchors.append(P(lp.x, 0, lp.y))
		anchor_nodes.append(_pillar(lp.x, lp.y, true))
	for k in 10:
		var a := k * TAU / 10.0
		spawn_ring.append(P(cos(a) * (h - 5.0), 0, (z0 + z1) * 0.5 + sin(a) * 26.0))
	# free-standing monoliths with carved glyphs (the reference's pair in front of the falls), mossed at their feet
	var mk := 0
	for lp in [Vector2(-12, -36), Vector2(12, -36), Vector2(-26, -58), Vector2(26, -58), Vector2(-10, -88), Vector2(10, -88)]:
		var hgt := 7.5 + float(mk % 3)
		_box(Vector3(2.2, hgt, 1.6), lp.x, 0, lp.y, _stone_dark, true, 8.0 * (mk % 2 * 2 - 1))
		_box(Vector3(1.4, 0.9, 1.0), lp.x, hgt, lp.y, _stone_dark, false, 20.0)       # a broken cap
		var face := 1.0 if lp.x < 0 else -1.0
		_glyphs(P(lp.x + face * 1.12, hgt * 0.55, lp.y), PI * 0.5 * face, mk, 0.03)
		_moss_cap(lp.x, 0, lp.y, 3.0, 2.4, 15.0)
		mk += 1
	_light(-18, 8, -50, CYAN, 1.2, 24.0)
	_light(18, 8, -50, CYAN, 1.2, 24.0)
	_light(0, 10, -72, Color(0.6, 0.7, 1.0), 1.4, 28.0)

## a conduit (or an anchor, `anchor`): column, glyph face, crystal crown, a floor ring
func _pillar(lx: float, lz: float, anchor: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = P(lx, 0, lz)
	var col := _cyl(0.9 if not anchor else 0.7, 5.5 if not anchor else 3.2, lx, 0, lz, _stone_dark, true, 0.7 if not anchor else 0.55)
	col.reparent(n)
	var gl := _glyphs(P(lx, (2.6 if not anchor else 1.5), lz + (0.92 if not anchor else 0.72)), 0.0, int(absf(lx + lz)), 0.016)
	gl.reparent(n)
	var core := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.9, 1.8, 0.9)
	core.mesh = pm
	core.material_override = _crystal_dark
	core.position = Vector3(0, (5.5 if not anchor else 3.2) + 1.0, 0)
	core.name = "Core"
	n.add_child(core)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	var r := 4.5 if not anchor else 4.0
	tm.inner_radius = r - 0.15
	tm.outer_radius = r
	tm.rings = 48
	ring.mesh = tm
	ring.material_override = _glyph_dim
	ring.position = Vector3(0, 0.05, 0)
	ring.name = "Ring"
	n.add_child(ring)
	return n

func _chambers() -> void:
	var h := ARCHIVE_HALF
	# four alcoves, 16 m deep off the side walls: A (west, z -40…-60), C (west, -62…-82), B (east, -40…-60), terminal (east, -62…-82)
	var defs := [["A", -1.0, -40.0, -60.0], ["C", -1.0, -62.0, -82.0], ["B", 1.0, -40.0, -60.0], ["T", 1.0, -62.0, -82.0]]
	for d in defs:
		var side: float = d[1]
		var za: float = d[2]
		var zb: float = d[3]
		var xo := side * h
		var xf := side * (h + 16.0)
		_box(Vector3(16, 0.6, absf(zb - za)), (xo + xf) * 0.5, -0.6, (za + zb) * 0.5, _floor, false)
		_wall(xo, za, xf, za, 2.0, false)
		_wall(xo, zb, xf, zb, 2.0, false)
		_wall(xf, za, xf, zb)
		var cx := (xo + xf) * 0.5
		var cz := (za + zb) * 0.5
		if String(d[0]) == "T":
			# the damaged terminal Dr Voss left his recording in
			terminal_point = P(cx, 0, cz)
			_box(Vector3(2.2, 1.2, 1.0), cx + side * 4.0, 0, cz, _stone_dark)
			_box(Vector3(1.8, 1.0, 0.12), cx + side * 3.5, 1.3, cz, _mat(Color(0.2, 0.7, 0.9), 0.3, 0.0, 1.5), false, 90.0)
			_box(Vector3(0.8, 0.5, 0.6), cx - side * 2.0, 0, cz + 3.0, _stone, false, 30.0)   # fallen debris
			_light(cx, 3, cz, Color(0.3, 0.8, 1.0), 1.2, 12.0)
			continue
		var x0 := minf(xo, xf)
		chambers[String(d[0])] = Rect2(position.x + x0, position.z + minf(za, zb), 16.0, absf(zb - za))
		chamber_points[String(d[0])] = P(cx + side * 2.0, 0, cz)
		# the projection pedestal and its column of light
		_cyl(2.2, 0.4, cx + side * 2.0, 0, cz, _stone_dark, false, 2.4)
		var beam := _cyl(1.8, 8.0, cx + side * 2.0, 0.4, cz, _glow(Color(0.03, 0.09, 0.12)), false, 1.2)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light(cx, 4, cz, CYAN, 1.0, 14.0)

func _arena() -> void:
	var c := ARENA_C
	arena_center = P(c.x, 0, c.y)
	arena_entry = P(0, 0, ARCHIVE_Z1 - 4.0)
	_cyl(ARENA_R + 1.0, 0.6, c.x, -0.6, c.y, _floor, false, ARENA_R + 1.0, null, 40)
	# the corridor from the gate into the ring
	_box(Vector3(10, 0.6, 8), 0, -0.6, ARCHIVE_Z1 - 2.0, _floor, false)
	_wall(-5.0, ARCHIVE_Z1, -5.0, ARCHIVE_Z1 - 6.0, 2.0, false)
	_wall(5.0, ARCHIVE_Z1, 5.0, ARCHIVE_Z1 - 6.0, 2.0, false)
	# the round wall: 24 segments, the doorway one left open on the north side (towards the archive)
	var segs := 24
	for i in segs:
		var a0 := i * TAU / segs
		var a1 := (i + 1) * TAU / segs
		var mid := (a0 + a1) * 0.5
		if absf(wrapf(mid - PI * 0.5, -PI, PI)) < 0.2:
			continue        # the way in, at +z from the centre (the archive side)
		_wall(c.x + cos(a0) * ARENA_R, c.y + sin(a0) * ARENA_R, c.x + cos(a1) * ARENA_R, c.y + sin(a1) * ARENA_R, 2.0, i % 2 == 0)
	# the six platforms in a ring (the floor separates into six), each with two markers
	for k in 6:
		var a := -PI * 0.5 + k * TAU / 6.0 + TAU / 12.0
		var pc := c + Vector2(cos(a), sin(a)) * 17.0
		platforms.append(P(pc.x, 0.5, pc.y))
		_cyl(4.2, 0.5, pc.x, 0, pc.y, _stone_dark, false, 4.4, null, 6)
		var side := Vector2(-sin(a), cos(a))
		for s in 2:
			var mp := pc + side * (1.8 if s == 0 else -1.8)
			markers.append(P(mp.x, 0.5, mp.y))
			marker_nodes.append(_marker(mp.x, mp.y))
	# the three external command relays on the wall, and the verification platform
	for k in 3:
		var a := PI * 0.5 + PI / 3.0 + k * TAU / 3.0
		var rp := c + Vector2(cos(a), sin(a)) * (ARENA_R - 3.5)
		relays.append(P(rp.x, 0, rp.y))
		var n := Node3D.new()
		add_child(n)
		n.global_position = P(rp.x, 0, rp.y)
		var col := _cyl(1.0, 7.0, rp.x, 0, rp.y, _mat(Color(0.18, 0.1, 0.14), 0.4, 0.6), true, 0.6)
		col.reparent(n)
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.9
		sm.height = 1.8
		eye.mesh = sm
		eye.material_override = _mat(RED, 0.3, 0.0, 3.0)
		eye.position = Vector3(0, 7.8, 0)
		eye.name = "Eye"
		n.add_child(eye)
		relay_nodes.append(n)
	verify_point = P(c.x, 0.3, c.y + 11.0)
	verify_node = Node3D.new()
	add_child(verify_node)
	verify_node.global_position = verify_point
	var vm := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 2.8
	cm.height = 0.3
	cm.radial_segments = 32
	vm.mesh = cm
	vm.material_override = _glyph_dim
	vm.name = "Pad"
	verify_node.add_child(vm)
	_light(c.x, 12, c.y, Color(0.7, 0.4, 1.0), 2.2, 40.0)

## a memory marker: a short stone post with a sigil plate (set by `set_marker_sigil`)
func _marker(lx: float, lz: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = P(lx, 0.5, lz)
	var post := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 1.4, 0.5)
	post.mesh = bm
	post.material_override = _stone
	post.position = Vector3(0, 0.7, 0)
	n.add_child(post)
	var l := Label3D.new()
	l.name = "Sigil"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 96
	l.pixel_size = 0.006
	l.position = Vector3(0, 2.1, 0)
	l.modulate = CYAN
	l.outline_size = 12
	l.visible = false
	n.add_child(l)
	return n

func _roof_and_light() -> void:
	# a broken roof: slabs with gaps, light shafts falling through them (the reference's light through the ruin)
	var roof_y := WALL_H
	_box(Vector3(36, 1.5, 34), 0, roof_y, -15, _stone_dark, false)
	for k in 5:
		var z := ARCHIVE_Z0 - 6.0 - k * 12.5
		_box(Vector3(ARCHIVE_HALF * 2.0 + 4.0, 1.5, 9.0), 0 if k % 2 == 0 else 3.0, roof_y, z, _stone_dark, false)
	_cyl(ARENA_R + 2.0, 1.5, ARENA_C.x, roof_y, ARENA_C.y, _stone_dark, false, ARENA_R + 2.0, null, 24)
	for sp in [Vector2(-12, -44), Vector2(14, -66), Vector2(-6, -80)]:
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.96, 0.88)
		s.light_energy = 6.0
		s.spot_range = 26.0
		s.spot_angle = 16.0
		s.shadow_enabled = false
		add_child(s)
		s.global_position = P(sp.x, roof_y - 0.5, sp.y)
		s.rotation.x = -PI * 0.5
		# (no shaft geometry: without a GPU's volumetric fog a lit column reads as a solid white pillar)

## the memories' people (the reconstructions "move, speak, argue"): translucent cyan figures standing round `at`,
## gone after `seconds`
func show_figures(at: Vector3, n: int, seconds := 30.0, radius := 3.0) -> void:
	var m := _glow(Color(0.08, 0.28, 0.36))
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	for k in n:
		var a := k * TAU / float(n) + 0.3
		var f := Node3D.new()
		root.add_child(f)
		f.position = Vector3(cos(a) * radius, 0, sin(a) * radius)
		f.rotation.y = -a - PI * 0.5
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.3
		cm.height = 1.5
		body.mesh = cm
		body.material_override = m
		body.position = Vector3(0, 0.95, 0)
		f.add_child(body)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.17
		sm.height = 0.34
		head.mesh = sm
		head.material_override = m
		head.position = Vector3(0, 1.88, 0)
		f.add_child(head)
		var robe := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.22
		rm.bottom_radius = 0.42
		rm.height = 1.0
		robe.mesh = rm
		robe.material_override = m
		robe.position = Vector3(0, 0.5, 0)
		f.add_child(robe)
	var tw := root.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(root.queue_free)

# --------------------------------------------------------------------------------------------- water and growth
## the reference's falls and its overgrowth, underground: water pouring through the broken roof in the archive's
## north-west corner into a stone pool, mist over the pool, moss along the foot of the walls and vines hanging from
## the roof's broken edges
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded;
uniform vec4 tint : source_color = vec4(0.62, 0.82, 0.92, 0.55);
uniform float speed = 1.6;
uniform float fall = 1.0;          // 1 on the falling sheet, 0 on the pool's surface
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	float streaks = noise(vec2(uv.x * 18.0, uv.y * 2.0 + t * fall * 3.0));
	float ripple = noise(uv * 9.0 + vec2(t * 0.3, t * 0.2 * (1.0 - fall)));
	float n = mix(ripple, streaks, fall);
	float edge = fall * smoothstep(0.0, 0.12, uv.x) * smoothstep(1.0, 0.88, uv.x);
	float foam = fall * smoothstep(0.82, 1.0, uv.y) * 0.6;
	ALBEDO = tint.rgb * (0.75 + 0.5 * n) + vec3(foam);
	ALPHA = tint.a * (fall > 0.5 ? edge * (0.55 + 0.45 * n) : (0.75 + 0.25 * n));
}
"""

func _water_mat(fall: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("fall", fall)
	return m

func _water_and_growth() -> void:
	var wx := -24.0
	var wz := -89.0
	# the break in the roof it comes through
	_box(Vector3(6, 0.8, 3), wx, WALL_H + 0.5, wz, _stone_dark, false, 12.0)
	# the falling sheet, against the north wall
	var sheet := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(4.5, WALL_H)
	sheet.mesh = qm
	sheet.material_override = _water_mat(1.0)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	sheet.global_position = P(wx, WALL_H * 0.5, wz - 0.9)
	# the pool: a low stone rim (it can be walked over) and the surface
	_cyl(5.2, 0.45, wx, 0, wz + 3.0, _stone_dark, false, 5.4, null, 28)
	var pool := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9.6, 9.6)
	pool.mesh = pm
	pool.material_override = _water_mat(0.0)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	pool.global_position = P(wx, 0.47, wz + 3.0)
	# mist where it lands (CPU particles: no GPU needed)
	var mist := CPUParticles3D.new()
	mist.amount = 36
	mist.lifetime = 3.5
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(2.2, 0.2, 1.0)
	mist.direction = Vector3(0, 1, 0.4)
	mist.spread = 35.0
	mist.gravity = Vector3(0, 0.15, 0)
	mist.initial_velocity_min = 0.3
	mist.initial_velocity_max = 0.9
	mist.scale_amount_min = 1.2
	mist.scale_amount_max = 2.6
	var qmm := QuadMesh.new()
	qmm.size = Vector2(1, 1)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.8, 0.9, 0.95, 0.12)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qmm.material = mm
	mist.mesh = qmm
	add_child(mist)
	mist.global_position = P(wx, 0.6, wz + 0.6)
	var glow := _light(wx, 3.0, wz + 3.0, Color(0.5, 0.8, 1.0), 1.2, 14.0)
	glow.name = "PoolLight"
	# moss along the foot of the walls and over the monoliths' bases (irregular flat patches)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14606
	var runs := [[Vector2(-31, -32), Vector2(-31, -90)], [Vector2(31, -32), Vector2(31, -90)], [Vector2(-30, -91), Vector2(30, -91)],
		[Vector2(-15, -1), Vector2(-15, -29)], [Vector2(15, -1), Vector2(15, -29)]]
	for run in runs:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n := int(a.distance_to(b) / 5.0)
		for k in n:
			if rng.randf() < 0.35:
				continue
			var c := a.lerp(b, (k + rng.randf()) / float(n))
			_moss_cap(c.x, 0.0, c.y, rng.randf_range(1.5, 3.2), rng.randf_range(0.8, 1.6), rng.randf_range(0, 180))
	# vines hanging from the roof's broken edges (one multimesh)
	var vm := MultiMeshInstance3D.new()
	var mmesh := MultiMesh.new()
	mmesh.transform_format = MultiMesh.TRANSFORM_3D
	var vb := BoxMesh.new()
	vb.size = Vector3(0.12, 1.0, 0.12)
	mmesh.mesh = vb
	var count := 90
	mmesh.instance_count = count
	for k in count:
		var x := rng.randf_range(-ARCHIVE_HALF + 2.0, ARCHIVE_HALF - 2.0)
		var row := rng.randi_range(0, 4)
		var z := ARCHIVE_Z0 - 6.0 - row * 12.5 + (4.5 if rng.randf() < 0.5 else -4.5)
		var len := rng.randf_range(2.0, 7.0)
		var t := Transform3D(Basis().scaled(Vector3(1, len, 1)).rotated(Vector3.UP, rng.randf() * TAU), P(x, WALL_H - len * 0.5, z) - global_position)
		mmesh.set_instance_transform(k, t)
	vm.multimesh = mmesh
	vm.material_override = _mat(Color(0.16, 0.26, 0.12), 0.95)
	vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vm)

# --------------------------------------------------------------------------------------------- what changes in it
func _set_channel(i: int, on: bool) -> void:
	if i < 0 or i >= channels.size():
		return
	channels[i].material_override = _crystal if on else _crystal_dark

## one more of the six channels lights (a conduit opened)
func light_channel() -> void:
	channel_lit = mini(channel_lit + 1, channels.size())
	for i in channel_lit:
		_set_channel(i, true)

func set_pillar(n: Node3D, state: String) -> void:
	if n == null:
		return
	var core := n.get_node_or_null("Core") as MeshInstance3D
	var ring := n.get_node_or_null("Ring") as MeshInstance3D
	match state:
		"active":
			if core:
				core.material_override = _mat(AMBER, 0.3, 0.0, 3.0)
			if ring:
				ring.material_override = _mat(AMBER, 0.3, 0.0, 3.0)
		"done":
			if core:
				core.material_override = _crystal
			if ring:
				ring.material_override = _glyph
		"lost":
			if core:
				core.material_override = _mat(RED, 0.5, 0.0, 1.2)
			if ring:
				ring.material_override = _mat(RED, 0.5, 0.0, 1.0)
		_:
			if core:
				core.material_override = _crystal_dark
			if ring:
				ring.material_override = _glyph_dim

func open_door() -> void:
	_unsolid(_door_box)
	var disc := door.get_node_or_null("Disc") as Node3D
	if disc:
		var tw := create_tween()
		tw.tween_property(disc, "position:y", -5.0, 3.0).set_trans(Tween.TRANS_SINE)

func open_gate() -> void:
	_unsolid(_gate_box)
	var slab := gate.get_node_or_null("Slab") as Node3D
	if slab:
		var tw := create_tween()
		tw.tween_property(slab, "position:y", -5.5, 2.5).set_trans(Tween.TRANS_SINE)

func door_open() -> bool:
	return not _mine.has(_door_box)

func gate_open() -> bool:
	return not _mine.has(_gate_box)

## a marker's sigil: the original six-point sigil, or a reconstruction (a sealed ring, or a seventh point)
const SIGIL_ORIGINAL := "◦ ◦ ◦\n◯\n◦ ◦ ◦"
const SIGIL_FALSE := ["◦ ◦ ◦\n⬤\n◦ ◦ ◦", "◦ ◦ ◦\n◯  ◦\n◦ ◦ ◦"]
func set_marker(i: int, shown: bool, original: bool, lit: bool) -> void:
	if i < 0 or i >= marker_nodes.size():
		return
	var l := marker_nodes[i].get_node_or_null("Sigil") as Label3D
	if l == null:
		return
	l.visible = shown
	l.text = SIGIL_ORIGINAL if original else String(SIGIL_FALSE[i % 2])
	l.modulate = AMBER if lit else CYAN

func set_relay(i: int, down: bool) -> void:
	if i < 0 or i >= relay_nodes.size():
		return
	var eye := relay_nodes[i].get_node_or_null("Eye") as MeshInstance3D
	if eye:
		eye.material_override = _mat(Color(0.15, 0.15, 0.18), 0.7) if down else _mat(RED, 0.3, 0.0, 3.0)

func set_verify(state: String) -> void:
	var pad := verify_node.get_node_or_null("Pad") as MeshInstance3D if verify_node else null
	if pad:
		pad.material_override = _glyph if state == "on" else (_mat(AMBER, 0.3, 0.0, 2.5) if state == "ready" else _glyph_dim)

## inside the vault the region's sky and sun are shut out (no sunset-pink ambient on the stone, no sun through the roof):
## a cool stone ambient, a blue-grey haze, every sun and fill light dimmed; put back as it was when you leave. Every
## WorldEnvironment and DirectionalLight3D in the scene is taken (a land can build its own: city/wasteland.gd has a
## sun and a fill)
var _envs_was := {}          # Environment -> its values
var _suns_was := {}          # DirectionalLight3D -> its energy
var _weathers := {}          # the land's weather node -> [process mode, visible]
var interior := false

func set_interior(on: bool) -> void:
	if on == interior:
		return
	interior = on
	if on:
		_envs_was.clear()
		_suns_was.clear()
		for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			var e := (n as WorldEnvironment).environment
			if e and not _envs_was.has(e):
				_envs_was[e] = { "src": e.ambient_light_source, "col": e.ambient_light_color, "en": e.ambient_light_energy,
					"fog": e.fog_light_color, "fd": e.fog_density, "sky": e.fog_sky_affect, "sat": e.adjustment_saturation,
					"cc": e.adjustment_color_correction, "exp": e.tonemap_exposure }
		for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			_suns_was[n] = (n as DirectionalLight3D).light_energy
		# the land's weather (region_weather.gd) writes the fog and the light every frame, and its sandstorm's dust
		# falls where the camera is: it stops and hides underground
		_weathers.clear()
		var wscript := load("res://scripts/region_weather.gd")
		for n in (get_parent().get_children() if get_parent() else []):
			if n.get_script() == wscript:
				_weathers[n] = [n.process_mode, (n as Node3D).visible]
				n.process_mode = Node.PROCESS_MODE_DISABLED
				(n as Node3D).visible = false
		_apply_interior()
	else:
		for e in _envs_was:
			if is_instance_valid(e):
				var w: Dictionary = _envs_was[e]
				e.ambient_light_source = w.src
				e.ambient_light_color = w.col
				e.ambient_light_energy = w.en
				e.fog_light_color = w.fog
				e.fog_density = w.fd
				e.fog_sky_affect = w.sky
				e.adjustment_saturation = w.sat
				e.adjustment_color_correction = w.cc
				e.tonemap_exposure = w.exp
		for l in _suns_was:
			if is_instance_valid(l):
				(l as DirectionalLight3D).light_energy = float(_suns_was[l])
		for w in _weathers:
			if is_instance_valid(w):
				w.process_mode = _weathers[w][0]
				(w as Node3D).visible = bool(_weathers[w][1])
		_weathers.clear()
		_envs_was.clear()
		_suns_was.clear()

func _apply_interior() -> void:
	for e in _envs_was:
		if is_instance_valid(e):
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.5, 0.6, 0.7)
			e.ambient_light_energy = 0.85
			e.fog_light_color = Color(0.28, 0.38, 0.46)
			e.fog_density = 0.012
			e.fog_sky_affect = 0.0
			e.fog_enabled = true
			# the land's own grade (the Wastelands' warm dust) does not reach underground
			e.adjustment_saturation = 1.0
			e.adjustment_color_correction = null
			e.tonemap_exposure = 1.0
	for l in _suns_was:
		if is_instance_valid(l):
			(l as DirectionalLight3D).light_energy = 0.0

func step(dt: float) -> void:
	_t += dt
	if interior and Engine.get_process_frames() % 30 == 0:
		_apply_interior()      # the weather writes the environment too: keep the vault's light while you are in it
	for i in _crystals.size():
		var n := _crystals[i]
		n.rotation.y += dt * (0.12 + 0.03 * (i % 4))
		n.position.y += sin(_t * 0.6 + i) * dt * 0.15
	# the one live channel pulses while the others are still dark
	if channel_lit == 1 and not channels.is_empty():
		var m := channels[0].material_override as StandardMaterial3D
		if m:
			m.emission_energy_multiplier = 1.2 + 1.0 * (0.5 + 0.5 * sin(_t * 2.4))

func _exit_tree() -> void:
	for b in _mine.duplicate():
		_unsolid(b)
	_restore_footprint()
	if is_inside_tree():
		set_interior(false)
