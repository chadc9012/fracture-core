extends Node
## Every boat and submarine in Skyways (skyways_view.gd CRAFT, kinds BOAT / SUB), headless with the frame stepped by
## hand (owner, Nov 28 beta: "cars vehicles underwater … a great experience for the people testing it"): its model loads,
## it starts afloat at the seaport, the throttle takes it out across the water riding the surface, it never climbs onto
## land, and a submarine dives under the surface on DOWN and comes back up on UP. One line per craft.
## Run: godot --headless --path . res://tests/flying/all_watercraft_play.tscn   (ONLY=<id> for one)

const SkywaysView := preload("res://scripts/flying/skyways_view.gd")

var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _ready() -> void:
	var only := OS.get_environment("ONLY")
	var n := 0
	for id: String in SkywaysView.CRAFT:
		if String(SkywaysView.CRAFT[id].kind) not in ["BOAT", "SUB"]:
			continue
		if only != "" and id != only:
			continue
		n += 1
		await _sail(id)
	check("watercraft in the fleet: %d" % n, n >= 3 or only != "")
	print("all watercraft: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func _sail(id: String) -> void:
	var c: Dictionary = SkywaysView.CRAFT[id]
	var name := String(c.name)
	var v := SkywaysView.new()
	v.craft_id = id
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	var meshes := v.hull.find_children("*", "MeshInstance3D", true, false).size() if v.hull else 0
	var water: float = v.region.water_level()
	check("%s: model loaded (%d meshes), afloat at the seaport (%.1f m over the water line)" % [name, meshes, v.hull.position.y - water], meshes > 0 and absf(v.hull.position.y - water - 0.6) < 1.0)
	v.controls.scripted = true
	v.controls.move = Vector2(0.0, 1.0)
	var start: Vector3 = v.hull.position
	var on_land := 0
	var top := 0.0
	for i in 300:   # 15 s wide open
		v._process(0.05)
		top = maxf(top, absf(v.state.speed))
		if not v.region.over_water(v.hull.position.x, v.hull.position.z) and not v.state.blocked:
			on_land += 1
	var run := Vector2(v.hull.position.x - start.x, v.hull.position.z - start.z).length()
	check("%s: under way, %.0f m in 15 s (top %.0f m/s)" % [name, run, top], run > 40.0 and top > 5.0)
	check("%s: rides the surface (%.1f m over the water line)" % [name, v.hull.position.y - water], absf(v.hull.position.y - water - 0.6) < 0.8)
	check("%s: never ran up onto land (%d frames over land)" % [name, on_land], on_land == 0)
	# on to the harbour limits: the hull stops there with the speed reading true, and a turn takes it away again
	for i in 300:
		v._process(0.05)
	var at: Vector3 = v.hull.position
	v._process(0.05)
	var still := v.hull.position.distance_to(at) < 0.05
	check("%s: at the harbour limit the speed reads what it does (%.0f m/s, %s)" % [name, absf(v.state.speed), "held" if still else "moving"], not still or absf(v.state.speed) < 1.0)
	v.controls.move = Vector2(1.0, -0.6)
	for i in 120:
		v._process(0.05)
	v.controls.move = Vector2(0.0, 1.0)
	at = v.hull.position
	for i in 80:
		v._process(0.05)
	check("%s: turns away and gets under way again (%.0f m)" % [name, v.hull.position.distance_to(at)], v.hull.position.distance_to(at) > 15.0)
	if String(c.kind) == "SUB":
		v.controls._sprint_held = true
		var low := INF
		var seen := ""
		for i in 120:   # 6 s of DOWN
			v._process(0.05)
			low = minf(low, v.hull.position.y)
			if v.underwater() and v.cam.global_position.y < water and v._hud.text.contains("DEPTH"):
				seen = v._hud.text.get_slice("\n", 1)
		v.controls._sprint_held = false
		check("%s: dives — %.1f m under the surface" % [name, water - low], low < water - 3.0)
		check("%s: the camera goes under with it: the sea's wash is up and the HUD reads DEPTH (%s)" % [name, seen], seen != "")
		v.controls._brake_held = true
		for i in 200:   # 10 s of UP
			v._process(0.05)
		v.controls._brake_held = false
		check("%s: surfaces again (%.1f m over the water line), the view clears" % [name, v.hull.position.y - water], v.hull.position.y > water and v.hull.position.y < water + 1.0 and not v.underwater())
	v.queue_free()
	await get_tree().process_frame
