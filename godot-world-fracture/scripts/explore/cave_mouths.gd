extends RefCounted
## The ways down out in the lands (explore/caves.gd sites of kind "cave" and "sea"): a mouth in a rock outcrop — a dark
## opening between leaning slabs, the land's crystal glow inside, a cairn and a weathered marker post — tucked off one of
## the land's places the way the dungeons' gateways are (dungeon_entrances.gd `anchor`), never on top of one. Walking
## within FIND_R finds it (the profile's `caves_found`, a CAVE nav marker from then on); ENTER at the mouth goes down
## (arrival_view.gd opens the cave in an interior_view and walks you back out after).

const Caves := preload("res://scripts/explore/caves.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const CaveBuild := preload("res://scripts/explore/cave_build.gd")
const Dress := preload("res://scripts/explore/ruin_dress.gd")

const FIND_R := 30.0
const ENTER_R := 4.5
const COLOR := Color(0.55, 0.9, 0.7)
## the kinds of place each land's cave hides near (in order)
const PREFER := ["cave", "falls", "hazard", "ruins", "peak", "wreck", "research", "outpost", "landmark", "park"]

## the land's cave site id ("" when none) — the first cave or sea site whose land this is
static func site_for(map_id: String) -> String:
	for id in Caves.sites_in(map_id):
		if String(Caves.site(id).kind) in ["cave", "sea"]:
			return id
	return ""

## where the mouth hides: a place of the land, picked by the cave's own id (not the dungeon's), clear of `taken`
static func anchor(map_id: String, md: Dictionary, taken: Array, site_id: String) -> Vector2:
	var pois: Array = md.get("pois", [])
	if not md.has("bounds"):
		return Vector2.INF
	var b: Dictionary = md.bounds
	var inner := Rect2(float(b.x0), float(b.z0), float(b.span), float(b.span)).grow(-float(b.span) * 0.08)
	var free := func(p: Dictionary) -> bool:
		var at := Vector2(float(p.x), float(p.z))
		if not inner.has_point(at) or String(p.cat) in ["airport", "terminal", "port"]:
			return false
		for t: Vector2 in taken:
			if t.distance_to(at) < 60.0:
				return false
		return true
	for cat in PREFER:
		var cands: Array = pois.filter(func(p): return String(p.cat) == cat and free.call(p))
		if not cands.is_empty():
			var c: Dictionary = cands[absi(site_id.hash()) % cands.size()]
			return Vector2(float(c.x), float(c.z))
	var any: Array = pois.filter(func(p): return free.call(p))
	if not any.is_empty():
		var c: Dictionary = any[absi(site_id.hash()) % any.size()]
		return Vector2(float(c.x), float(c.z))
	# (a land whose places are all spoken for: the spot inside it farthest from everything already there)
	var best := inner.get_center()
	var best_d := -1.0
	for i in 7:
		for j in 7:
			var c := inner.position + inner.size * Vector2((i + 0.5) / 7.0, (j + 0.5) / 7.0)
			var dmin := INF
			for t: Vector2 in taken:
				dmin = minf(dmin, t.distance_to(c))
			if dmin > best_d:
				best_d = dmin
				best = c
	return best

## builds the mouth into the region's 3D world; {} when the land has no cave. Returns { id, node, at (local), at_map, yaw }
static func build(region: Node, map_id: String, taken: Array = []) -> Dictionary:
	var site_id := site_for(map_id)
	if site_id == "":
		return {}
	var a := anchor(map_id, region.m, taken, site_id)
	if a == Vector2.INF:
		return {}
	var org: Vector2 = region.origin()
	var al := a - org
	var boxes: Array = region.building_boxes()
	var water: float = region.water_level()
	var rng := RandomNumberGenerator.new()
	rng.seed = site_id.hash()
	var sea := String(Caves.site(site_id).kind) == "sea"
	var best := al
	var a0 := rng.randf() * TAU
	var found := false
	for rad in [24.0, 32.0, 40.0, 20.0, 50.0]:
		for k in 12:
			var c := al + Vector2(cos(a0 + TAU * k / 12.0), sin(a0 + TAU * k / 12.0)) * float(rad)
			# (Thalassia is all under the sea: no dry test there)
			if sea or Entrances._good(region, c, boxes, water):
				best = c
				found = true
				break
		if found:
			break
	var face := al - best
	var yaw := atan2(face.x, face.y) if face.length() > 0.5 else 0.0
	var base: float = minf(region.ground(best.x, best.y), minf(region.ground(best.x - 4, best.y), region.ground(best.x + 4, best.y)))
	var root := Node3D.new()
	root.name = "CaveMouth"
	root.position = Vector3(best.x, base, best.y)
	root.rotation.y = yaw
	region.world().add_child(root)
	var land := String(Caves.site(site_id).land)
	var rc: Color = CaveBuild.ROCK.get(land, CaveBuild.ROCK[""])
	var gc: Color = CaveBuild.GLOW.get(land, CaveBuild.GLOW[""])
	# (picture 06: moss, snow, sand or ash on the tops of the stones, by land)
	var stone := Dress.stone(land, rc, base, 3.0)
	var dark := Dress.stone(land, rc.darkened(0.6), base, 2.0)
	var ext: Array = []
	_mouth(root, stone, dark, gc, rng, ext)
	_dress(root, stone, land, rng, ext)
	var xf := root.transform
	for bx: AABB in ext:
		var lo := xf * bx.position
		var hi := lo
		for i in 8:
			var p := xf * bx.get_endpoint(i)
			lo = lo.min(p)
			hi = hi.max(p)
		region.extra_boxes.append(AABB(lo, hi - lo))
	var at := xf * Vector3(0, 0, 2.0)
	at.y = maxf(base, region.ground(at.x, at.z))
	return { "id": site_id, "node": root, "at": at, "at_map": Vector2(at.x, at.z) + org, "yaw": yaw, "label": root.get_node("Glow") }

## the outcrop in its own frame (+z out of the mouth toward you)
static func _mouth(root: Node3D, stone: Material, dark: Material, gc: Color, rng: RandomNumberGenerator, ext: Array) -> void:
	# the hill the cave goes into: big leaning slabs piled round the back and sides
	for i in 9:
		var ang := PI * (0.15 + 0.7 * i / 8.0)
		var r := rng.randf_range(5.0, 7.0)
		var c := Vector3(cos(ang) * r * 1.2, 0, -sin(ang) * r - 1.0)
		var sz := Vector3(rng.randf_range(4.0, 6.5), rng.randf_range(5.0, 9.0), rng.randf_range(3.0, 5.0))
		var b := Kit.slab(root, sz, c + Vector3(0, sz.y * 0.45, 0), stone if i % 3 != 1 else dark, 0.15)
		b.rotation = Vector3(rng.randf_range(-0.15, 0.15), ang + rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.2))
		ext.append(AABB(c - Vector3(sz.x * 0.4, 0, sz.z * 0.4), Vector3(sz.x * 0.8, sz.y, sz.z * 0.8)))
	# the lintel slab over the opening, the black of the way down, the glow from inside
	var lintel := Kit.slab(root, Vector3(6.5, 1.6, 3.0), Vector3(0, 4.6, -1.6), stone, 0.15)
	lintel.rotation.z = 0.06
	Kit.slab(root, Vector3(3.6, 4.0, 0.3), Vector3(0, 2.0, -3.0), dark, 0.0, 0.0, false)
	var glow := Kit.slab(root, Vector3(2.6, 0.12, 2.0), Vector3(0, 0.08, -2.2), Kit.glyph(gc, 2.4), 0.0, 0.0, false)
	glow.name = "Glow"
	var o := OmniLight3D.new()
	o.light_color = gc
	o.light_energy = 2.0
	o.omni_range = 8.0
	o.position = Vector3(0, 1.6, -1.6)
	root.add_child(o)
	# a cairn and a marker post with a strip of cloth
	for k in 4:
		Kit.slab(root, Vector3(0.9 - k * 0.18, 0.4, 0.8 - k * 0.15), Vector3(3.6, 0.2 + k * 0.38, 2.4), stone, 0.1)
	Kit.slab(root, Vector3(0.16, 2.4, 0.16), Vector3(-3.4, 1.2, 2.6), dark, 0.02)
	Kit.slab(root, Vector3(0.05, 0.5, 0.7), Vector3(-3.4, 2.0, 2.95), Kit.glyph(gc * 0.7, 0.6), 0.0, 0.0, false)
	Kit.rubble(root, Vector3(0, 0, 3.0), 6.0, 10, stone, rng, 0.6)

## picture 06 (docs/reference/world-dec6): two glyph monoliths standing guard either side, vines off the lintel and the
## slabs' brows, glow plants at the foot, a slanting shaft of sun on the threshold (kept short: a tall one read as a pillar in the sky)
static func _dress(root: Node3D, stone: Material, land: String, rng: RandomNumberGenerator, ext: Array) -> void:
	for sx in [-1.0, 1.0]:
		var h := rng.randf_range(5.5, 7.5)
		ext.append(Dress.monolith(root, Vector3(sx * 5.6, 0, 0.6), h, sx * -0.25, stone, rng, rng.randf_range(-0.05, 0.05)))
	Dress.vines(root, Vector3(-3.0, 3.85, -0.15), Vector3(3.0, 3.85, -0.15), 14, 2.6, land, rng)
	# off the brows of the slabs piled round the back (the first nine boxes _mouth logged), on their near faces
	for i in mini(9, ext.size()):
		var b: AABB = ext[i]
		if i % 2 == 0:
			var y := b.size.y * 0.82
			var z := b.end.z - 0.2
			Dress.vines(root, Vector3(b.position.x + 0.3, y, z), Vector3(b.end.x - 0.3, y, z), 4, minf(3.5, y * 0.6), land, rng)
	Dress.glow_plants(root, Vector3(-4.6, 0, 1.8), 1.0, 3, land, rng)
	Dress.glow_plants(root, Vector3(4.4, 0, 1.4), 1.0, 3, land, rng)
	# (only where the sun is up: Ember's dusk and the night lands showed it as a lit white cone)
	if land in ["veridan", "solara"]:
		Kit.light_shaft(root, Vector3(-6.0, 9.5, -2.0), Vector3(0.0, 0.0, 1.5), 1.2, 2.4, Color(1.0, 0.9, 0.7), 0.18)

static func show_marker(m: Dictionary) -> void:
	var n: Node3D = m.node
	if not n.is_in_group(NavMarkers.GROUP):
		NavMarkers.mark(n, String(Caves.site(String(m.id)).name), COLOR, "dungeon", 6.0)
