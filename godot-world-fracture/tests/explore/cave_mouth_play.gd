extends Node
## The caves' mouths out in the lands (explore/cave_mouths.gd; owner's list Dec 5: "caves … to search"). For each land
## with a cave, walked on foot as arrival_view.gd does: the mouth stands in the land, apart from the dungeon's way in; it
## is not marked until found; coming within FIND_R finds it (the profile, the nav marker, the land map's CAVE node); at
## the mouth GO DOWN opens the cave, and closing it puts you back outside. SHOTS=<dir> saves a picture of each mouth.
## The profile is put back as it was at the end.
##   godot --path godot-world-fracture res://tests/explore/cave_mouth_play.tscn   (xvfb-run)
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const CaveMouths := preload("res://scripts/explore/cave_mouths.gd")
const Caves := preload("res://scripts/explore/caves.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(("ok   " if cond else "FAIL ") + name + (("  " + detail) if detail != "" else ""))

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load().duplicate(true)
	var p := Gear.profile_load()
	p.erase("caves_found")
	p.erase("cave_spots")
	Gear.profile_save(p)
	var only := OS.get_environment("ONLY")
	var shots := OS.get_environment("SHOTS")
	for m in ["solara", "frostspire", "swamps", "veridan", "ember", "thalassia"]:
		if only != "" and m != only:
			continue
		var cid := CaveMouths.site_for(m)
		var v := Arrival.new()
		v.region_id = m
		add_child(v)
		await _frames(3)
		var c: Dictionary = v.mouth
		_check("%s: %s's mouth stands in the land" % [m, cid], not c.is_empty() and String(c.get("id", "")) == cid)
		if c.is_empty():
			v.queue_free()
			continue
		var at: Vector3 = c.at
		if not v.gate.is_empty():
			_check("%s: apart from the dungeon's way in" % m, Vector2(at.x, at.z).distance_to(Vector2((v.gate.at as Vector3).x, (v.gate.at as Vector3).z)) > 30.0)
		_check("%s: not marked before it is found" % m, not (c.node as Node).is_in_group(NavMarkers.GROUP) and not Caves.found(Gear.profile_load()).has(cid))
		var front := at + ((c.node as Node3D).transform.basis * Vector3(0, 0, 1)).normalized() * 14.0
		for k in 30:
			v.operator.position = Vector3(front.x, v.region.ground(front.x, front.z), front.z)
			v.operator.velocity = Vector3.ZERO
			v.operator.heading = atan2(at.x - front.x, at.z - front.z)
			v.operator.cam_yaw = v.operator.heading + PI
			await get_tree().process_frame
		_check("%s: within %d m it is found and marked" % [m, int(CaveMouths.FIND_R)], Caves.found(Gear.profile_load()).has(cid) and (c.node as Node).is_in_group(NavMarkers.GROUP))
		var acts := RegionMap.activities(m, Data.map(m)).filter(func(a): return String(a.act) == "cave")
		_check("%s: the land's map shows its CAVE node" % m, acts.size() == 1 and String(acts[0].arg) == cid)
		if shots != "":
			await _frames(20)
			get_viewport().get_texture().get_image().save_png("%s/mouth-%s.png" % [shots, m])
		for k in 10:
			v.operator.position = at
			v.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
		_check("%s: at the mouth it offers GO DOWN" % m, v._mouth_prompt)
		v.enter_cave()
		await _frames(4)
		_check("%s: GO DOWN opens %s, the land asleep over it" % [m, cid], v.cave_view != null and String(v.cave_view.style) == cid and not v.visible)
		if v.cave_view:
			v.cave_view.closed.emit()
		await _frames(3)
		var out: Vector3 = v.operator.position
		_check("%s: coming up puts you outside the mouth" % m, v.cave_view == null and v.visible and Vector2(out.x - at.x, out.z - at.z).length() > 3.0 and Vector2(out.x - at.x, out.z - at.z).length() < 12.0)
		v.queue_free()
		await _frames(2)
	Gear.profile_save(saved)
	print("cave mouths: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
