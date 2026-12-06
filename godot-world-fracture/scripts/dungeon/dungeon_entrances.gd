extends RefCounted
## Dungeon entrances in the lands (owner, Dec 2: "create entrance to dungeons like destiny and a icon that shows up once
## you find them"). Each dungeon has a way in, out in the land the dungeon belongs to: a monumental sealed gateway — a
## stepped stone dais, two great carved piers under a lintel, the seal turning slowly in the dark doorway, braziers, broken
## walls and rubble round it — tucked a little way off one of the land's places, never on a road or a landing. All of it
## our own; Destiny's dungeons (a way in you come upon out in the world) are only the brief.
##
## Walking within FIND_R of it discovers it: a toast, the profile remembers it (`dungeons_found` {id: {map, x, z}}) and
## only from then on does it show — a DUNGEON nav marker over the doorway (nav_markers.gd kind "dungeon"), a DUNGEON node
## on the land's map (region_map.gd activities), a FOUND badge on the dungeon picker (dungeon_view.gd). Standing at the
## seal (ENTER_R) offers ENTER: arrival_view.gd opens the dungeon and walks you back out to the land after.
##
## Where: `place()` picks one of the land's places (PREFER, in order; not a landing / strike / patrol / story place) by the
## dungeon's id, then steps off it 18-34 m to the first spot that is dry, near level and clear of buildings. The same land
## always gives the same spot.

const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Dress := preload("res://scripts/explore/ruin_dress.gd")

const FIND_R := 30.0       # metres: within this you have found it
const ENTER_R := 5.5       # metres from the seal: ENTER
const COLOR := Color(0.72, 0.5, 1.0)     # the dungeon icon's colour (nav marker, map node)

## land (map id) → the dungeon whose way in stands there, the kinds of place it hides near (in order), its stone and glow
const LANDS := {
	"solara": { "id": "arcology_vaults", "prefer": ["cave", "ruins", "hazard", "landmark"], "stone": Color(0.78, 0.6, 0.42), "glow": Color(1.0, 0.66, 0.3) },
	"frostspire": { "id": "glacial-crevasse", "prefer": ["cave", "hazard", "falls", "peak"], "stone": Color(0.66, 0.74, 0.84), "glow": Color(0.4, 0.85, 1.0) },
	"swamps": { "id": "temple-echoes", "prefer": ["ruins", "hazard", "outpost"], "stone": Color(0.5, 0.56, 0.46), "glow": Color(0.45, 1.0, 0.75) },
	"neon-city": { "id": "blackout-stacks", "prefer": ["landmark", "entertainment", "station"], "stone": Color(0.3, 0.3, 0.36), "glow": Color(1.0, 0.3, 0.8) },
	"veridan": { "id": "rootvault", "prefer": ["cave", "ruins", "falls", "wreck"], "stone": Color(0.52, 0.56, 0.44), "glow": Color(0.6, 1.0, 0.4) },
	"thalassia": { "id": "pressure-halls", "prefer": ["research", "civic", "park"], "stone": Color(0.42, 0.5, 0.58), "glow": Color(0.35, 0.8, 1.0) },
	"ember": { "id": "cinder-forge", "prefer": ["cave", "hazard", "falls", "ruins"], "stone": Color(0.28, 0.24, 0.23), "glow": Color(1.0, 0.45, 0.15) },
	"skyhaven": { "id": "stormspire", "prefer": ["temple", "viewpoint", "landmark"], "stone": Color(0.86, 0.86, 0.9), "glow": Color(0.62, 0.5, 1.0) },
}

## the land a dungeon's way in stands in ("" if none)
static func land_of(dungeon_id: String) -> String:
	for m in LANDS:
		if String(LANDS[m].id) == dungeon_id:
			return m
	return ""

# ---------------------------------------------------------------- found

static func found_all(profile: Dictionary = {}) -> Dictionary:
	var p := profile if not profile.is_empty() else Gear.profile_load()
	return p.get("dungeons_found", {})

static func is_found(dungeon_id: String, profile: Dictionary = {}) -> bool:
	return found_all(profile).has(dungeon_id)

## remember a find (map coordinates of the seal); true if it was new
static func mark_found(dungeon_id: String, map_id: String, at_map: Vector2) -> bool:
	var p := Gear.profile_load()
	var f: Dictionary = p.get("dungeons_found", {})
	if f.has(dungeon_id):
		return false
	f[dungeon_id] = { "map": map_id, "x": at_map.x, "z": at_map.y, "t": Time.get_unix_time_from_system() }
	p["dungeons_found"] = f
	Gear.profile_save(p)
	return true

# ---------------------------------------------------------------- the rift break
## (owner, Dec 3: "add features from solo leveling anime as well" — a rift left alone too long breaks open): a found
## dungeon not cleared for BREAK_S since it was found (or last cleared) spills its monsters round its way in, out in the
## land, until you clear it (arrival_view.gd sets them loose; dungeon_view.gd `cleared()` on a full clear)
const BREAK_S := 3 * 24 * 3600
const BREAK_SQUAD := ["brute", "raider", "raider", "scout", "raider"]

static func break_due(dungeon_id: String, now := -1.0, profile: Dictionary = {}) -> bool:
	var f: Dictionary = found_all(profile)
	if not f.has(dungeon_id) or not (f[dungeon_id] as Dictionary).has("t"):
		return false
	var since: float = maxf(float(f[dungeon_id].get("t", 0.0)), float(f[dungeon_id].get("cleared_t", 0.0)))
	var t := now if now >= 0.0 else Time.get_unix_time_from_system()
	return t - since > BREAK_S

## a full clear: the rift is quiet again for BREAK_S
static func cleared(dungeon_id: String) -> void:
	var p := Gear.profile_load()
	var f: Dictionary = p.get("dungeons_found", {})
	if not f.has(dungeon_id):
		return
	f[dungeon_id]["cleared_t"] = Time.get_unix_time_from_system()
	p["dungeons_found"] = f
	Gear.profile_save(p)

# ---------------------------------------------------------------- where

## the place (map coordinates) the way in hides near: one of the land's places of the kinds it prefers, picked by the
## dungeon's id, clear of the places the map's director already uses (`taken`: map points)
static func anchor(map_id: String, md: Dictionary, taken: Array = []) -> Vector2:
	if not LANDS.has(map_id) or md.is_empty():
		return Vector2.INF
	var land: Dictionary = LANDS[map_id]
	var pois: Array = md.get("pois", [])
	var b: Dictionary = md.bounds
	var inner := Rect2(float(b.x0), float(b.z0), float(b.span), float(b.span)).grow(-float(b.span) * 0.08)
	var free := func(p: Dictionary) -> bool:
		var at := Vector2(float(p.x), float(p.z))
		if not inner.has_point(at) or String(p.cat) in ["airport", "terminal", "port"]:
			return false
		for t: Vector2 in taken:
			if t.distance_to(at) < 40.0:
				return false
		return true
	for cat in land.prefer:
		var cands: Array = pois.filter(func(p): return String(p.cat) == cat and free.call(p))
		if not cands.is_empty():
			var c: Dictionary = cands[absi(String(land.id).hash()) % cands.size()]
			return Vector2(float(c.x), float(c.z))
	var any: Array = pois.filter(func(p): return free.call(p))
	if not any.is_empty():
		var c: Dictionary = any[absi(String(land.id).hash()) % any.size()]
		return Vector2(float(c.x), float(c.z))
	return Vector2(float(b.x0) + float(b.span) * 0.35, float(b.z0) + float(b.span) * 0.6)

## where on the land's map the dungeon's node goes: where it was found, else (unfound: not shown) the anchor
static func map_spot(map_id: String, md: Dictionary, taken: Array = []) -> Vector2:
	if not LANDS.has(map_id):
		return Vector2.INF
	var f: Dictionary = found_all()
	var id := String(LANDS[map_id].id)
	if f.has(id) and String(f[id].get("map", "")) == map_id:
		return Vector2(float(f[id].x), float(f[id].z))
	return anchor(map_id, md, taken)

# ---------------------------------------------------------------- the way in, built

## builds the gateway into a region's 3D world (region_3d.gd in PLAY): stepped off the anchor to dry, near-level ground
## clear of buildings; its piers, walls and dais steps go into `region.extra_boxes` (the operator walks the dais steps and
## round the piers). Returns { id, map, node, seal (Node3D: the turning ring's parent), at (local), at_map, yaw, ring }
## or {} when the land has no dungeon.
static func build(region: Node, map_id: String, taken: Array = []) -> Dictionary:
	if not LANDS.has(map_id):
		return {}
	var land: Dictionary = LANDS[map_id]
	var md: Dictionary = region.m
	var a := anchor(map_id, md, taken)
	if a == Vector2.INF:
		return {}
	var org: Vector2 = region.origin()
	var al := a - org
	var boxes: Array = region.building_boxes()
	var water: float = region.water_level()
	var rng := RandomNumberGenerator.new()
	rng.seed = String(land.id).hash()
	# step off the place to the first good spot (dry, the dais' corners within 2.5 m of each other, no building within)
	var best := al
	var a0 := rng.randf() * TAU
	var found := false
	for rad in [22.0, 30.0, 38.0, 18.0, 46.0]:
		for k in 12:
			var ang := a0 + TAU * k / 12.0
			var c := al + Vector2(cos(ang), sin(ang)) * float(rad)
			if _good(region, c, boxes, water):
				best = c
				found = true
				break
		if found:
			break
	# it faces the place it hides beside (you come on it from there)
	var face := (al - best)
	var yaw := atan2(face.x, face.y) if face.length() > 0.5 else 0.0
	var hs := [region.ground(best.x - 6, best.y - 6), region.ground(best.x + 6, best.y - 6), region.ground(best.x - 6, best.y + 6), region.ground(best.x + 6, best.y + 6), region.ground(best.x, best.y)]
	var base: float = hs.min()
	var root := Node3D.new()
	root.name = "DungeonEntrance"
	root.position = Vector3(best.x, base, best.y)
	root.rotation.y = yaw
	region.world().add_child(root)
	# (picture 06, docs/reference/world-dec6: the land's growth on the stones' tops, vines, glow plants)
	var stone := Dress.stone(map_id, land.stone, base, 2.6)
	var dark := Dress.stone(map_id, (land.stone as Color).darkened(0.55), base, 2.0)
	var glow := Kit.glyph(land.glow, 2.8)
	var ext: Array = []
	_gateway(root, stone, dark, glow, land.glow, rng, ext)
	_overgrow(root, map_id, rng)
	# the boxes, from the gateway's own frame into the region's
	var xf := root.transform
	for bx: AABB in ext:
		var corners := []
		for i in 8:
			corners.append(xf * bx.get_endpoint(i))
		var lo: Vector3 = corners[0]
		var hi: Vector3 = corners[0]
		for p: Vector3 in corners:
			lo = lo.min(p)
			hi = hi.max(p)
		region.extra_boxes.append(AABB(lo, hi - lo))
	var seal: Node3D = root.get_node("Seal")
	var at_seal := xf * Vector3(0, 0, 1.2)
	return { "id": String(land.id), "map": map_id, "node": root, "seal": seal, "ring": seal.get_node("Ring"),
		# (the land may rise over the dais' low side)
		"at": Vector3(at_seal.x, maxf(base + 0.9, region.ground(at_seal.x, at_seal.z)), at_seal.z),
		"at_map": Vector2(at_seal.x, at_seal.z) + org, "yaw": yaw }

static func _good(region: Node, c: Vector2, boxes: Array, water: float) -> bool:
	var hs := []
	for o in [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7), Vector2.ZERO]:
		hs.append(region.ground(c.x + o.x, c.y + o.y))
	if hs.min() < water + 0.6 or hs.max() - hs.min() > 2.5:
		return false
	var foot := AABB(Vector3(c.x - 9, -1000, c.y - 9), Vector3(18, 3000, 18))
	for b: AABB in boxes:
		if b.intersects(foot):
			return false
	# off the roads too (an Ember cave mouth stood across the highway, Dec 6)
	if region.has_method("_on_other_road"):
		region._road_kinds_now()
		if region._on_other_road(c, -1, 9.0):
			return false
	return true

## the gateway in its own frame: +z is out of the doorway toward you, y = 0 the lowest ground under it
static func _gateway(root: Node3D, stone: Material, dark: Material, glow: Material, glow_col: Color, rng: RandomNumberGenerator, ext: Array) -> void:
	# the dais: three broad steps out of the ground (each a box you step up, 0.3 m)
	for k in 3:
		var w := 14.0 - k * 2.2
		var d := 11.0 - k * 2.0
		var top := 0.3 * (k + 1)
		var zc := -1.0 - k * 0.6
		Kit.slab(root, Vector3(w, top + 2.0, d), Vector3(0, top - (top + 2.0) * 0.5, zc), stone if k != 1 else dark, 0.08)
		ext.append(AABB(Vector3(-w * 0.5, -2.0, zc - d * 0.5), Vector3(w, top + 2.0, d)))
	var floor_y := 0.9
	# the doorway's back: a thick dark wall the seal stands in
	Kit.slab(root, Vector3(7.0, 9.5, 1.6), Vector3(0, floor_y + 4.75, -3.6), dark, 0.1)
	ext.append(AABB(Vector3(-3.5, floor_y, -4.4), Vector3(7.0, 9.5, 1.6)))
	# the two great piers, carved courses with a glyph inlay up each face, and their caps
	for sx in [-1.0, 1.0]:
		var px: float = sx * 4.3
		Kit.slab(root, Vector3(2.2, 0.6, 2.4), Vector3(px, floor_y + 0.3, -2.8), dark, 0.08)
		for c in 6:
			var hgt := 1.55
			var b := Kit.slab(root, Vector3(1.9 - (c % 2) * 0.12, hgt - 0.05, 2.1 - (c % 2) * 0.12), Vector3(px, floor_y + 0.6 + hgt * (c + 0.5), -2.8), stone, 0.1)
			b.rotation.y = rng.randf_range(-0.015, 0.015)
		Kit.slab(root, Vector3(0.12, 7.6, 0.06), Vector3(px - sx * 0.0, floor_y + 4.6, -1.72), glow, 0.0, 0.0, false)
		Kit.slab(root, Vector3(2.5, 0.7, 2.7), Vector3(px, floor_y + 10.25, -2.8), dark, 0.1)
		ext.append(AABB(Vector3(px - 1.1, floor_y, -4.0), Vector3(2.2, 10.6, 2.4)))
		# a brazier before each pier
		var bz: Vector3 = Vector3(sx * 3.2, floor_y, 1.4)
		Kit.slab(root, Vector3(0.7, 1.1, 0.7), bz + Vector3(0, 0.55, 0), dark, 0.06)
		Kit.slab(root, Vector3(0.95, 0.25, 0.95), bz + Vector3(0, 1.22, 0), dark, 0.05)
		Kit.slab(root, Vector3(0.5, 0.3, 0.5), bz + Vector3(0, 1.45, 0), glow, 0.05, PI * 0.25, false)
		var o := OmniLight3D.new()
		o.light_color = glow_col
		o.light_energy = 2.2
		o.omni_range = 9.0
		o.position = bz + Vector3(0, 2.0, 0)
		root.add_child(o)
	# the lintel: a heavy beam over both piers, a glyph line under it, a broken crest
	Kit.slab(root, Vector3(11.4, 1.5, 2.8), Vector3(0, floor_y + 11.35, -2.8), stone, 0.12)
	Kit.slab(root, Vector3(8.0, 0.08, 0.06), Vector3(0, floor_y + 10.62, -1.38), glow, 0.0, 0.0, false)
	var crest := Kit.slab(root, Vector3(4.0, 1.4, 1.6), Vector3(-1.2, floor_y + 12.8, -2.8), dark, 0.1)
	crest.rotation.z = 0.08
	# the seal in the doorway, turning (arrival_view.gd turns "Ring")
	var seal := Kit.seal_gate(root, Vector3(0, floor_y + 4.4, -2.7), 0.0, 3.0, stone, dark, glow)
	seal.name = "Seal"
	var sl := OmniLight3D.new()
	sl.light_color = glow_col
	sl.light_energy = 2.6
	sl.omni_range = 11.0
	sl.position = Vector3(0, floor_y + 4.0, -0.6)
	root.add_child(sl)
	# broken walls running off either side, and rubble
	for sx in [-1.0, 1.0]:
		for k in 3:
			var h := 4.5 - k * 1.3 + rng.randf_range(-0.6, 0.6)
			var wx: float = sx * (7.4 + k * 3.1)
			var wb := Kit.slab(root, Vector3(3.0, h, 1.4), Vector3(wx, h * 0.5 - 0.6, -3.2 + k * 0.6), stone if k % 2 == 0 else dark, 0.1)
			wb.rotation = Vector3(0, sx * (0.12 + k * 0.1), rng.randf_range(-0.05, 0.05))
			ext.append(AABB(Vector3(wx - 1.5, -0.6, -4.2 + k * 0.6), Vector3(3.0, h, 2.0)))
	Kit.rubble(root, Vector3(0, 0, 2.0), 9.0, 14, stone, rng, 0.9)

## picture 06: vines off the lintel and the pier caps, glow plants on the dais' corners
static func _overgrow(root: Node3D, land: String, rng: RandomNumberGenerator) -> void:
	var fy := 0.9
	Dress.vines(root, Vector3(-5.4, fy + 10.62, -1.35), Vector3(5.4, fy + 10.62, -1.35), 18, 4.5, land, rng)
	for sx in [-1.0, 1.0]:
		Dress.vines(root, Vector3(sx * 4.3 - 1.1, fy + 9.9, -1.42), Vector3(sx * 4.3 + 1.1, fy + 9.9, -1.42), 4, 3.0, land, rng)
		Dress.glow_plants(root, Vector3(sx * 5.8, 0.3, 3.2), 1.0, 3, land, rng)

# ---------------------------------------------------------------- in play

## once found: the nav marker over the doorway (nav_markers.gd draws kind "dungeon" as the dungeon glyph)
static func show_marker(e: Dictionary, name: String) -> void:
	var seal: Node3D = e.seal
	if not seal.is_in_group(NavMarkers.GROUP):
		NavMarkers.mark(seal, name, COLOR, "dungeon", 4.0)
