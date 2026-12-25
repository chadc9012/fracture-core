extends Node
## Skating played at the Concrete Tide skatepark (scripts/sports/skate_view.gd over skate_game.gd): the park stands in
## the district in daylight, poured from the game's own surface; SKATE puts the skater on his board; PUSH rolls him,
## OLLIE pops board and body, FLIP turns the board under him, a grind shows the balance needle and the grind pose; the
## combo builds on the HUD and banks; the session runs out to its results; the district comes back after.
## Run: godot --headless --path . res://tests/sports/skate_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")
const Skate := preload("res://scripts/sports/skate_game.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func run(v: Node, n: int, inp := {}) -> void:
	v.input = inp
	for i in n:
		v._process(1.0 / 60.0)

func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	check("the district has the skatepark", String(s._views[Sports.SKATE_VIEW][0]) == "CONCRETE TIDE SKATEPARK")
	s.show_view(Sports.SKATE_VIEW)
	check("the park is in the afternoon light", s._we.environment == s._envs.beach and s._sun.visible)
	# the park's mesh is the game's own surface: the quarter pipes stand their full height, the funbox its 0.6 m
	# (the district merges its static meshes by material, so look for the merged one that spans the park)
	var park_top := -1.0
	for n in s.world.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.x > 39.0 and bb.position.x <= Sports.SKATE.x - 19.5 and bb.end.x >= Sports.SKATE.x + 19.5 and bb.position.y > -0.5 and bb.end.y < 3.0:
			park_top = maxf(park_top, bb.end.y)
	check("the riding surface is poured from skate_game.gd's height field (its top %.2f m, the quarter pipes' %.1f)" % [park_top, Skate.QPS[0].r], absf(park_top - Skate.QPS[0].r) < 0.1)
	s.play_skate(3)
	await get_tree().process_frame
	var v: Node = s.skate
	check("SKATE starts a session at the park", v != null and v.origin == Sports.SKATE)
	s.play_boat_race(1)
	s.play_volley(1)
	check("no race or volleyball over a session", s.boat == null and s.volley == null)
	check("the skater on his board, the pose layer on his skeleton", v.rider.is_inside_tree() and v.board.get_parent() == v.rider and v.layer != null)
	v.scripted = true
	var g: Skate = v.game
	g.pos = Vector2(-16, 8)
	g.vel = Vector2(0.1, 0)
	g.yaw = 0.0
	run(v, 90, { "push": true })
	check("PUSH rolls him away (%.1f m/s), pushing pose" % g.vel.length(), g.vel.length() > 3.0 and v._pose == "push")
	run(v, 50, {})
	check("coasting: the riding stance", v._pose == "ride")
	var z0: float = v.rider.position.y
	run(v, 1, { "ollie": true })
	run(v, 1, { "ollie": true, "flip": true })
	var spun_board := false
	var peak := 0.0
	for i in 30:
		run(v, 1, {})
		spun_board = spun_board or absf(v.board.rotation.x) > 1.0
		peak = maxf(peak, v.rider.position.y - z0)
	check("OLLIE: board and body pop up (%.2f m), the ollie pose" % peak, peak > 0.5)
	check("FLIP turns the board over under him", spun_board)
	run(v, 60, {})
	check("the Kickflip shows in the combo, then banks", g.score > 0 or v._combo.text.contains("Kickflip"))
	# a grind: dropped onto the flatbar
	g.pos = Vector2(-15.5, 6.05)
	g.state = "air"
	g.z = 0.7
	g.vz = -0.5
	g.vel = Vector2(4.0, 0.0)
	g.yaw = 0.0
	run(v, 1, {})
	check("on the flatbar: the grind pose and the balance needle", g.state == "grind" and v._pose == "grind" and v._bal_back.visible)
	check("the combo line names it", v._combo.text.contains("flatbar"))
	var hb := { "move": Vector2.ZERO }
	for i in 80:
		hb.move = Vector2(clampf(g.balance * 1.8 + g.bal_v * 0.9, -1.0, 1.0), 0.0)
		run(v, 1, hb)
		if g.state != "grind":
			break
	check("held to the end of the rail", g.state != "bail")
	check("the goals listed on the HUD", v._goals.text.contains("handrail") and v._goals.text.count("\n") == Skate.GOALS.size() - 1)
	# the clock: the session runs out to its results
	g.clock = Skate.SESSION - 0.1
	run(v, 20, {})
	check("the session over: score, best combo and goals, SKATE AGAIN / LEAVE THE PARK", v._results.visible and v._results_lbl.text.contains("SCORE"))
	v._again()
	check("SKATE AGAIN: a fresh session", v.game.clock == 0.0 and not v._results.visible)
	v.closed.emit()
	await get_tree().process_frame
	check("leaving brings the district back", s.skate == null and s._buttons.visible)
	print("skate play: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
