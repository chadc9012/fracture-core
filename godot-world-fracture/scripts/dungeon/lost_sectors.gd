extends RefCounted
## Lost sectors (owner, Jan 2 "Start": Destiny's lost sectors, our own names): a short solo dungeon hidden in every land,
## two rooms — clear the squads holding it, then its keeper (a boss from boss.gd with a dungeon mechanic round it). The
## way in is a small sunken doorway in the ground off one of the land's places, a glowing hatch under a broken stone
## frame; you find it within FIND_R (a toast, the profile's dungeons_found, a LOST SECTOR marker from then on) and ENTER
## at the hatch. It plays in dungeon_view.gd like any dungeon (dungeon() looks here too). The keeper pays a drop, and
## RELIC_CHANCE of the time a relic (an exotic weapon or relic armour piece) — the first clear of a sector each day
## always does.

const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Dress := preload("res://scripts/explore/ruin_dress.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")

const FIND_R := 24.0
const ENTER_R := 3.2
const COLOR := Color(1.0, 0.82, 0.35)
const RELIC_CHANCE := 0.3
const PREFER := ["cave", "ruins", "wreck", "hazard", "outpost", "falls", "landmark", "village", "park"]

## the three boss rooms the dungeons already have, each with its mechanic
const KEEP_ROOMS := [["buried_index", "archive"], ["absolute_zero", "rime"], ["antiphon_sanctum", "antiphon"]]

## land → [sector name, its keeper (boss.gd row), the keeper's title, the look (a dungeon theme, or "")]
const LANDS := {
	"solara": ["The Sunken Causeway", "rift-hound", "Dune Ravager", ""],
	"frostspire": ["Whiteout Pass", "rime-alpha", "The Pale Tracker", ""],
	"swamps": ["The Drowned Chapel", "drowned-monarch", "The Bog Regent", "root"],
	"neon-city": ["Dead Channel", "black-market-phantom", "The Signal Thief", "neon"],
	"veridan": ["The Rootcellar", "verdant-sovereign", "The Thorn Matron", "root"],
	"thalassia": ["Ballast Nine", "abyssal-leviathan", "The Tank Warden", "deep"],
	"ember": ["The Slag Pit", "colossus", "The Cinder Brute", "cinder"],
	"skyhaven": ["The Windshaft", "gale-regent", "The Gust Marshal", "storm"],
	"storm": ["Lightning Cistern", "lightweaver", "The Arc Preacher", "storm"],
	"riverdale": ["The Old Pumphouse", "last-dispatcher", "The Night Foreman", ""],
	"goldenreach": ["The Gilded Vault", "vault-warden", "The Counting House Guard", ""],
	"horizon-gate": ["The Threshold Crypt", "outer-seal-guardian", "The Gatekeeper", ""],
	"azure-isles": ["The Smugglers' Grotto", "red-ronin", "The Tide Duelist", "deep"],
	"crystal-badlands": ["The Shard Warren", "crystal-stalker", "The Glass Hunter", ""],
	"wastelands": ["The Rust Bunker", "iron-behemoth", "The Scrap King", ""],
	"shattered-reefs": ["The Coral Tomb", "hollow-saint", "The Reef Mourner", "deep"],
	"aurora-gate": ["The Aurora Well", "watcher-sentinel", "The Glow Warden", "storm"],
	"eldergrove": ["The Hollow Oak", "eternal-huntress", "The Stag Queen", "root"],
	"frostveil": ["The Frozen Reliquary", "the-hush", "The Quiet One", ""],
	"old-harrow": ["The Harrow Catacombs", "clockwork-saint", "The Bell Keeper", ""],
}

static func sector_id(map_id: String) -> String:
	return "ls-" + map_id

static func land_of(id: String) -> String:
	return id.trim_prefix("ls-") if id.begins_with("ls-") else ""

## the sector as a dungeon_view.gd dungeon ({} if `id` isn't one)
static func dungeon(id: String) -> Dictionary:
	var m := land_of(id)
	if m == "" or not LANDS.has(m):
		return {}
	var l: Array = LANDS[m]
	var room: Array = KEEP_ROOMS[absi(m.hash()) % KEEP_ROOMS.size()]
	var d := { "name": String(l[0]), "region": m, "gauge": "SECTOR FAULT", "lost": true,
		"blurb": "A lost sector: two rooms and a keeper, for one operator.",
		"stages": [
			{ "set": "memory_stacks", "name": "The Hold", "kind": "groups", "nex": 250, "xp": 450,
				"intro": "A squad holds every room. Clear them out; the keeper waits below." },
			{ "set": String(room[0]), "name": String(l[2]), "kind": "boss", "boss": String(l[1]), "title": String(l[2]),
				"mech": String(room[1]), "nex": 650, "xp": 550 },
		] }
	if String(l[3]) != "":
		d.theme = String(l[3])
	return d

static func is_sector(id: String) -> bool:
	return not dungeon(id).is_empty()

# ------------------------------------------------------------------------------------------------ the relic
## the keeper's relic: today's first clear of this sector always, else RELIC_CHANCE; an exotic weapon that drops in the
## world or a relic armour piece, as a sealed engram. {} when it didn't drop
static func relic_drop(gear: Dictionary, profile: Dictionary, id: String, roll: float, rng_seed: int, day := -1) -> Dictionary:
	var today := day if day >= 0 else int(Time.get_unix_time_from_system() / 86400.0)
	var firsts: Dictionary = profile.get("sector_firsts", {})
	var first := int(firsts.get(id, -1)) != today
	if not first and roll >= RELIC_CHANCE:
		return {}
	firsts[id] = today
	profile.sector_firsts = firsts
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var guns: Array = (Gear.data().get("weapons", []) as Array).filter(func(w) -> bool:
		return String(w.get("rarity", "")) == "exotic" and String(w.get("via", "")) in ["loot", "boss"])
	var exos: Array = Gear.data().get("exoticArmor", [])
	var it := {}
	if not exos.is_empty() and (guns.is_empty() or r.randf() < 0.4):
		it = Gear.exotic_piece(exos[r.randi() % exos.size()])
	elif not guns.is_empty():
		var w: Dictionary = guns[r.randi() % guns.size()]
		it = { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": w.rarity }
	else:
		return {}
	it.id = "drop-%d" % int(gear.get("next_id", 1))
	gear.next_id = int(gear.get("next_id", 1)) + 1
	it.power = int(clampf(Gear.operator_power(gear, int(profile.get("level", 1))) + r.randf_range(0.0, 20.0) + 10.0, 80.0, 500.0))
	it.level = 1
	it.source = "Lost Sector"
	it.sealed = true
	if not gear.has("engrams"):
		gear.engrams = []
	gear.engrams.append(it)
	return it

# ------------------------------------------------------------------------------------------------ the way in
## where the hatch goes: a land's place of the PREFER kinds, away from what's `taken`, picked by the land; then off it
static func anchor(map_id: String, md: Dictionary, taken: Array = []) -> Vector2:
	if not LANDS.has(map_id) or md.is_empty():
		return Vector2.INF
	var pois: Array = md.get("pois", [])
	var b: Dictionary = md.bounds
	var inner := Rect2(float(b.x0), float(b.z0), float(b.span), float(b.span)).grow(-float(b.span) * 0.1)
	var seed := absi(sector_id(map_id).hash())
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
			var c: Dictionary = cands[seed % cands.size()]
			return Vector2(float(c.x), float(c.z))
	var any: Array = pois.filter(func(p): return free.call(p))
	if not any.is_empty():
		var c: Dictionary = any[seed % any.size()]
		return Vector2(float(c.x), float(c.z))
	return Vector2(float(b.x0) + float(b.span) * 0.62, float(b.z0) + float(b.span) * 0.38)

## builds the sunken doorway in the land (region3d.gd): {id, map, node, seal, ring, at, at_map} or {}
static func build(region: Node, map_id: String, taken: Array = []) -> Dictionary:
	if not LANDS.has(map_id):
		return {}
	var md: Dictionary = region.m
	var a := anchor(map_id, md, taken)
	if a == Vector2.INF:
		return {}
	var org: Vector2 = region.origin()
	var al := a - org
	var boxes: Array = region.building_boxes()
	var water: float = region.water_level()
	var rng := RandomNumberGenerator.new()
	rng.seed = sector_id(map_id).hash()
	var best := al
	var a0 := rng.randf() * TAU
	var found := false
	for rad in [16.0, 24.0, 12.0, 32.0, 40.0]:
		for k in 12:
			var ang := a0 + TAU * k / 12.0
			var c := al + Vector2(cos(ang), sin(ang)) * float(rad)
			if Entrances._good(region, c, boxes, water):
				best = c
				found = true
				break
		if found:
			break
	var face := (al - best)
	var yaw := atan2(face.x, face.y) if face.length() > 0.5 else 0.0
	var base: float = minf(region.ground(best.x, best.y), minf(region.ground(best.x - 3, best.y - 3), region.ground(best.x + 3, best.y + 3)))
	var root := Node3D.new()
	root.name = "LostSector"
	root.position = Vector3(best.x, base, best.y)
	root.rotation.y = yaw
	region.world().add_child(root)
	var stone := Dress.stone(map_id, Color(0.55, 0.52, 0.48), base, 2.0)
	var dark := Dress.stone(map_id, Color(0.22, 0.21, 0.2), base, 1.6)
	var glow := Kit.glyph(COLOR, 2.4)
	var ext: Array = []
	# a sunken stair's frame: a low broken stone surround round a glowing hatch, two short posts and a fallen lintel
	for sx in [-1.0, 1.0]:
		Kit.slab(root, Vector3(0.6, 0.55, 3.4), Vector3(sx * 1.6, 0.27, 0), stone, 0.06)
		ext.append(AABB(Vector3(sx * 1.6 - 0.3, 0, -1.7), Vector3(0.6, 0.55, 3.4)))
		var post := Kit.slab(root, Vector3(0.55, 2.2 + rng.randf_range(-0.3, 0.2), 0.55), Vector3(sx * 1.6, 1.1, -1.4), dark, 0.08)
		post.rotation.z = rng.randf_range(-0.06, 0.06)
		ext.append(AABB(Vector3(sx * 1.6 - 0.3, 0, -1.7), Vector3(0.6, 2.3, 0.6)))
	Kit.slab(root, Vector3(2.6, 0.55, 0.6), Vector3(0, 0.27, -1.75), stone, 0.06)
	var lintel := Kit.slab(root, Vector3(3.8, 0.5, 0.7), Vector3(0.3, 2.3, -1.4), stone, 0.08)
	lintel.rotation.z = 0.12
	# the hatch: a dark pit face with a glowing ring turning over it
	Kit.slab(root, Vector3(2.5, 0.06, 2.9), Vector3(0, 0.04, 0), dark, 0.0)
	var seal := Node3D.new()
	seal.name = "Seal"
	seal.position = Vector3(0, 0.12, 0)
	root.add_child(seal)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 0.95
	tm.rings = 24
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = glow
	seal.add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = COLOR
	l.light_energy = 2.4
	l.omni_range = 7.0
	l.position = Vector3(0, 0.8, 0)
	root.add_child(l)
	Kit.rubble(root, Vector3(0, 0, 1.6), 4.0, 8, stone, rng, 0.5)
	var xf := root.transform
	for bx: AABB in ext:
		var lo := xf * bx.get_endpoint(0)
		var hi := lo
		for i in 8:
			var p: Vector3 = xf * bx.get_endpoint(i)
			lo = lo.min(p)
			hi = hi.max(p)
		region.extra_boxes.append(AABB(lo, hi - lo))
	var at := xf * Vector3(0, 0, 1.0)
	return { "id": sector_id(map_id), "map": map_id, "node": root, "seal": seal, "ring": ring,
		"at": Vector3(at.x, maxf(base, region.ground(at.x, at.z)), at.z), "at_map": Vector2(at.x, at.z) + org, "yaw": yaw }

static func show_marker(e: Dictionary, name: String) -> void:
	var seal: Node3D = e.seal
	if not seal.is_in_group(NavMarkers.GROUP):
		NavMarkers.mark(seal, "LOST SECTOR · " + name, COLOR, "dungeon", 2.5)
