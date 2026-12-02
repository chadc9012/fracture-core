extends Node
## Safe-zone fast travel (owner, Dec 1: "you have to visit area first and locate a safe zone in area to fast travel next
## time do it all over again"), scripts/world/safe_zones.gd:
##  - every region has its safe zones, on fitting places, spread apart, the same every time
##  - a region with none found: the planet map offers only TRAVEL from the border, and the walk in starts far from them
##  - walking into one finds it for good (profile), turns its light green, and it is safe: no damage inside
##  - then the planet map and the land's map fast travel there, and fast travel lands on it
##  - the next region starts from nothing again
##   godot --headless --path godot-world-fracture res://tests/world/safe_zones.tscn
const SafeZones := preload("res://scripts/world/safe_zones.gd")
const PlanetView := preload("res://scripts/planet_view.gd")
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const BAD_CATS := ["hazard", "lava", "ruins", "wreck", "cave", "spire", "peak", "arena"]
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load()
	var p := saved.duplicate(true)
	p.erase(SafeZones.KEY)
	Gear.profile_save(p)
	# 1 · every region has safe zones, on fitting places, apart, stable
	var lands := 0
	var bad := []
	var close := []
	for m in Data.map_index:
		var id := String(m.id)
		var md := Data.map(id)
		if (md.get("pois", []) as Array).is_empty():
			continue
		lands += 1
		var zs := SafeZones.zones(id)
		if zs.is_empty():
			bad.append(id + ": none")
		for z in zs:
			if String(z.cat) in BAD_CATS and zs.size() > 0 and (md.pois as Array).any(func(q): return String(q.get("cat", "")) in SafeZones.CATS):
				bad.append("%s: %s (%s)" % [id, z.name, z.cat])
		for i in zs.size():
			for j in range(i + 1, zs.size()):
				if Vector2(zs[i].x, zs[i].z).distance_to(Vector2(zs[j].x, zs[j].z)) < 60.0:
					close.append(id)
		ok(str(SafeZones.pick(id, md)) == str(zs), "%s: %d safe zone%s, the same every time (%s)" % [id, zs.size(), "" if zs.size() == 1 else "s", ", ".join(zs.map(func(z): return String(z.name)))]) if lands <= 4 else null
	ok(lands >= 15 and bad.is_empty(), "every one of the %d lands has a safe zone, none on a hazard or a ruin (%s)" % [lands, bad])
	ok(close.is_empty(), "a land's safe zones stand apart (%s)" % [close])
	var zv := SafeZones.zones("veridan")
	ok(zv.size() >= 2, "the Verdant Forest has %d safe zones" % zv.size())
	# 2 · nothing found: no fast travel into the Verdant Forest
	ok(not SafeZones.can_fast_travel(p, "veridan", String(zv[0].id)), "a safe zone not yet found cannot be fast travelled to")
	var pv: Control = PlanetView.new()
	pv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pv)
	var asked := []
	pv.fast_travel.connect(func(m: String, q: String): asked.append([m, q]))
	await _frames(5)
	pv.select("verdant-forest")
	pv.region = "veridan"
	pv.place = String((Data.map("veridan").pois as Array)[2].id)    # a place picked by hand is ignored too
	pv._refresh()
	await _frames(2)
	ok(pv._travel_b.text.begins_with("TRAVEL") and pv._travel_b.text.contains("BORDER"), "with none found the planet map offers the walk in from the border (%s)" % pv._travel_b.text)
	pv._travel_b.pressed.emit()
	ok(asked.size() == 1 and asked[0] == ["veridan", ""], "and asks for the region with no place (%s)" % [asked])
	var acts := RegionMap.activities("veridan", Data.map("veridan"))
	var lands_in := acts.filter(func(a): return a.act == "landing")
	ok(lands_in.size() == 1 and not bool(lands_in[0].safe) and String(lands_in[0].arg) == "veridan|", "the land's map: one way in, from the border (%s)" % [lands_in.map(func(a): return a.name)])
	# 3 · the walk in from the border
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "veridan"
	v.border = true
	add_child(v)
	await _frames(15)
	var at: Vector2 = v.map_at()
	var nearest := INF
	for z in zv:
		nearest = minf(nearest, at.distance_to(Vector2(z.x, z.z)))
	ok(nearest > SafeZones.RADIUS * 3.0, "the border entry starts well away from every safe zone (nearest %.0f m)" % nearest)
	ok(v.operator.position.y > v.region.water_level(), "on land, not in the sea")
	ok(v.ops.hud.banner_text().contains("NO SAFE ZONE"), "the banner says to find one (%s)" % v.ops.hud.banner_text())
	ok(v.safe_marks != null and v.safe_marks.get_child_count() == zv.size(), "a light over each of the %d safe zones" % zv.size())
	ok(not v.safe_marks.is_found_colour(String(zv[0].id)), "unknown ones burn amber")
	v.enemies.spawn_guard = 0.0
	var hull0: float = v.enemies.hull + v.enemies.shield
	v.enemies._hit_operator(30.0)
	ok(v.enemies.hull + v.enemies.shield < hull0, "outside a safe zone you take hits (%.0f -> %.0f)" % [hull0, v.enemies.hull + v.enemies.shield])
	# walk into the first safe zone
	var z0: Dictionary = zv[0]
	var o: Vector2 = v.region.origin()
	var lx := float(z0.x) - o.x
	var lz := float(z0.z) - o.y
	v.enemies.spawn_guard = 0.0
	v.operator.position = Vector3(lx, v.region.ground(lx, lz), lz)
	await _frames(25)
	var p2 := Gear.profile_load()
	ok(SafeZones.is_found(p2, "veridan", String(z0.id)), "walking into %s finds it, saved to the profile" % z0.name)
	ok(v.ops.hud.banner_text().contains("SAFE ZONE FOUND"), "SAFE ZONE FOUND · fast travel unlocked (%s)" % v.ops.hud.banner_text())
	ok(v.safe_marks.is_found_colour(String(z0.id)) and not v.safe_marks.is_found_colour(String(zv[1].id)), "its light turns green; the others stay amber")
	ok(v.safe_here == String(z0.id) and v.enemies.safe, "standing in it counts as safe")
	var hull1: float = v.enemies.hull
	v.enemies.spawn_guard = 0.0
	var both: float = v.enemies.hull + v.enemies.shield
	v.enemies._hit_operator(30.0)
	ok(v.enemies.hull + v.enemies.shield >= both, "nothing hurts you inside a found safe zone (%.0f -> %.0f)" % [hull1, v.enemies.hull])
	v.enemies.hull = v.enemies.hull_max * 0.4
	hull1 = v.enemies.hull
	await _frames(40)
	ok(v.enemies.hull > hull1 + 1.0, "and the hull comes back there (%.0f -> %.0f)" % [hull1, v.enemies.hull])
	var rp: Vector3 = v.respawn_at()
	ok(Vector2(rp.x, rp.z).distance_to(Vector2(lx, lz)) < SafeZones.RADIUS * 0.75, "going down in this land brings you back at the safe zone you found")
	v.queue_free()
	await _frames(2)
	# 4 · now fast travel goes there
	pv.region = "veridan"
	pv.place = ""
	pv._refresh()
	await _frames(2)
	ok(pv._travel_b.text == "FAST TRAVEL  ·  " + String(z0.name), "the planet map now offers FAST TRAVEL to it (%s)" % pv._travel_b.text)
	pv._travel_b.pressed.emit()
	ok(asked.size() == 2 and asked[1] == ["veridan", String(z0.id)], "and asks for that safe zone (%s)" % [asked[1] if asked.size() > 1 else asked])
	acts = RegionMap.activities("veridan", Data.map("veridan"))
	lands_in = acts.filter(func(a): return a.act == "landing")
	ok(lands_in.size() == 1 and bool(lands_in[0].safe) and String(lands_in[0].arg) == "veridan|" + String(z0.id), "the land's map: FAST TRAVEL to the found safe zone, no border entry now")
	var v2: Control = ArrivalView.new()
	v2.dest = "NXC"
	v2.region_id = "veridan"
	v2.spawn_poi = String(z0.id)
	add_child(v2)
	await _frames(20)
	ok(v2.map_at().distance_to(Vector2(z0.x, z0.z)) < SafeZones.RADIUS * 0.75 and v2.safe_here == String(z0.id), "fast travel lands inside the safe zone (%.0f m off)" % v2.map_at().distance_to(Vector2(z0.x, z0.z)))
	v2.queue_free()
	# 5 · the next land: all over again
	var other := ""
	for c in Data.continents():
		for m in c.get("maps", []):
			if m != "veridan" and other == "" and not SafeZones.zones(m).is_empty():
				other = m
	ok(other != "" and SafeZones.found_in(Gear.profile_load(), other).is_empty(), "another land (%s) has nothing found: start over there" % other)
	pv.region = other
	pv.place = ""
	pv._refresh()
	await _frames(2)
	ok(pv._travel_b.text.contains("BORDER"), "its travel is the walk in from the border again (%s)" % pv._travel_b.text)
	pv.queue_free()
	Gear.profile_save(saved)
	print("safe zones: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
