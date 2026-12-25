extends Node
## Water racing played off Sunset Beach (scripts/sports/boat_race_view.gd over boat_race_game.gd): WATER RACE puts six
## of the fleet's speedboats on the grid behind the start, the buoy course on the sea; the countdown holds you; the
## throttle and helm drive your boat and the chase camera follows; gates light up as you come to them, wakes lie on
## the water and spray flies; a whole race with you at the helm runs to the results; the beach comes back after.
## Run: godot --headless --path . res://tests/sports/boat_race_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")
const Race := preload("res://scripts/sports/boat_race_game.gd")
const View := preload("res://scripts/sports/boat_race_view.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	s.play_boat_race(5)
	await get_tree().process_frame
	var v: Node = s.boat
	check("WATER RACE starts a race off Sunset Beach, in its daylight", v != null and s._we.environment == s._envs.beach)
	s.play_volley(1)
	s.play_tennis(1)
	check("no volleyball or tennis over a race", s.volley == null and s.tennis == null)
	check("six boats on the water", v.boats.size() == 6 and v.boats.all(func(b): return (b[0] as Node3D).is_inside_tree()))
	check("each boat is the fleet's speedboat model (never built here)", v.boats.all(func(b): return not (b[1] as Node3D).find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.get_parent() != b[1]).is_empty()))
	check("twenty buoys in ten gates", v.buoy_nodes.size() == Race.GATES and v.buoy_nodes.all(func(p): return p.size() == 2))
	var water_y: float = (Sports.BEACH + View.OUT).y
	check("the course sits out on the sea (%.0f m off the beach, on the water)" % View.OUT.z, absf(v.boats[0][0].position.y - water_y) < 0.01 and View.OUT.z > 150.0)
	v.scripted = true
	var g: Race = v.game
	# the countdown holds you; then the throttle drives you on
	v.input = { "throttle": 1.0, "steer": 0.0 }
	var p0: Vector2 = g.boats[0].pos
	for i in 120:
		v._process(1.0 / 60.0)
	check("the countdown holds the grid (%s)" % g.phase, g.phase == "count" and g.boats[0].pos == p0)
	for i in 120:
		v._process(1.0 / 60.0)
	check("GO: full throttle and your boat is off (%.1f m/s)" % g.boats[0].speed, g.phase == "race" and float(g.boats[0].speed) > 5.0)
	check("the HUD reads place, lap and speed", v._pos_lbl.text.contains("POS") and v._pos_lbl.text.contains("LAP 1 / 3") and v._speed_lbl.text.ends_with("KM/H"))
	check("the next gate is ringed in light", v.halos.all(func(h): return h.visible) and (v.halos[0] as Node3D).position.distance_to(v.buoy_nodes[1][0].position) < 1.0)
	check("spray off the sterns once they're moving", v.boats.any(func(b): return (b[2] as CPUParticles3D).emitting))
	var cam_d: float = s.cam.position.distance_to(v.boats[0][0].position)
	check("the chase camera rides behind you (%.0f m)" % cam_d, cam_d > 8.0 and cam_d < 20.0)
	# a whole race with you at the helm (the rivals' line, for a steady hand)
	var steps := 0
	var wake_seen := false
	var gates_seen := 0
	while g.phase != "over" and steps < 60 * 400:
		v.input = g.ai(0)
		v._process(1.0 / 30.0)
		wake_seen = wake_seen or (v.wake.mesh as ImmediateMesh).get_surface_count() > 0
		gates_seen = maxi(gates_seen, int(g.boats[0].lap) * Race.GATES + int(g.boats[0].gate))
		steps += 1
	check("wakes lie on the water behind the boats", wake_seen)
	check("you run all %d laps and finish (%.0f s, place %d)" % [Race.LAPS, float(g.boats[0].time), int(g.boats[0].place)], g.phase == "over" and g.boats[0].done)
	check("the results come up: RACE AGAIN / BACK TO THE BEACH", v._results.visible and v._results_lbl.text.contains("RESULTS") and v._results_lbl.text.contains("YOU"))
	v._again()
	check("RACE AGAIN: back on the grid for a new start", v.game.phase == "count" and not v._results.visible)
	v.closed.emit()
	await get_tree().process_frame
	check("leaving brings the beach and the district's buttons back", s.boat == null and s._buttons.visible)
	print("boat race play: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
