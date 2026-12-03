extends Node
## The dungeons' ways in out in their lands (owner, Dec 2: "create entrance to dungeons like destiny and a icon that
## shows up once you find them"). For each of the eight lands, walked on foot as arrival_view.gd does: the gateway stands
## on dry, near-level ground clear of buildings; it is not marked until found; coming within FIND_R finds it (the
## profile, the nav marker, the land map's DUNGEON node, the picker's FOUND); at the seal ENTER opens that dungeon, and
## closing it puts you back outside the doorway. The profile is put back as it was at the end.
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load().duplicate(true)
	var p := Gear.profile_load()
	p.erase("dungeons_found")
	Gear.profile_save(p)
	var only := OS.get_environment("ONLY")
	for m in Entrances.LANDS:
		if only != "" and m != only:
			continue
		var id := String(Entrances.LANDS[m].id)
		var v := Arrival.new()
		v.region_id = m
		add_child(v)
		await _frames(3)
		var g: Dictionary = v.gate
		_check("%s: the way in to %s stands in the land" % [m, id], not g.is_empty() and String(g.get("id", "")) == id)
		if g.is_empty():
			v.queue_free()
			continue
		var at: Vector3 = g.at
		var dry: bool = at.y > v.region.water_level() + 0.5
		var clear := true
		for b: AABB in v.region.building_boxes():
			if b.has_point(Vector3(at.x, b.get_center().y, at.z)) and b.size.y < 200.0 and not v.region.extra_boxes.has(b):
				clear = false
		_check("%s: on dry ground, no building over its seal" % m, dry and clear, "at %s water %.1f" % [str(at), v.region.water_level()])
		_check("%s: not marked before it is found" % m, not (g.seal as Node).is_in_group(NavMarkers.GROUP) and not Entrances.is_found(id)
			and RegionMap.activities(m, Data.map(m)).filter(func(a): return String(a.act) == "dungeon").is_empty())
		# walk up to it: found
		var near := at + ((g.node as Node3D).transform.basis * Vector3(0, 0, 1)).normalized() * 20.0
		for k in 30:
			v.operator.position = Vector3(near.x, v.region.ground(near.x, near.z), near.z)
			v.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
		_check("%s: within %d m it is found and marked" % [m, int(Entrances.FIND_R)], Entrances.is_found(id) and (g.seal as Node).is_in_group(NavMarkers.GROUP)
			and String((g.seal as Node).get_meta("nav_kind", "")) == "dungeon")
		var acts := RegionMap.activities(m, Data.map(m)).filter(func(a): return String(a.act) == "dungeon")
		_check("%s: the land's map shows its DUNGEON node, at the way in" % m, acts.size() == 1 and String(acts[0].arg) == id
			and Vector2(float(acts[0].x), float(acts[0].z)).distance_to(g.at_map) < 1.0)
		# at the seal: ENTER, in, and back out
		for k in 10:
			v.operator.position = at
			v.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
		_check("%s: at the seal it offers ENTER" % m, v._gate_prompt)
		v.enter_dungeon()
		await _frames(3)
		_check("%s: ENTER opens %s, the land asleep under it" % [m, id], v.dungeon_view != null and String(v.dungeon_view.dungeon_id) == id and not v.visible)
		if v.dungeon_view:
			v.dungeon_view.closed.emit()
		await _frames(3)
		var out: Vector3 = v.operator.position
		_check("%s: closing it walks you back out of the doorway" % m, v.dungeon_view == null and v.visible and Vector2(out.x - at.x, out.z - at.z).length() > 4.0 and Vector2(out.x - at.x, out.z - at.z).length() < 12.0)
		v.queue_free()
		await _frames(2)
	Gear.profile_save(saved)
	print("Dungeon entrance play: ", ok)
	get_tree().quit(0 if ok else 1)
