extends Node
## Beach volleyball played at Sunset Beach (scripts/sports/volley_view.gd over volley_game.gd): the beach is in the
## district in daylight, PLAY VOLLEYBALL puts the four players on the sand; a green serve goes over; the stick moves
## you; you can pass, set and spike your side's ball yourself (a person-style player: run to the ring, press as it
## arrives); touches play on the bodies; a whole match on the AI runs to the end; END MATCH brings the district back.
## Run: godot --headless --path . res://tests/sports/volley_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")
const Volley := preload("res://scripts/sports/volley_game.gd")
const View := preload("res://scripts/sports/volley_view.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

## a person on the stick: run to where your ball comes down, press BUMP as it arrives, SPIKE on the third
func person(g: Volley, pressed: Dictionary) -> Dictionary:
	var inp := { "move": Vector2.ZERO, "bump": false, "spike": false }
	if g.phase == "serve" and g.serve_team == 0 and g.server[0] == 0:
		inp.bump = g.meter < Volley.METER_SWEET - 0.02
		return inp
	if g.phase != "rally" or g.responsible(0) != 0 or g.ball.serve:
		return inp
	var me: Vector2 = g.players[0].pos
	var spot: Vector2 = g.landing(0)
	var to := spot - me
	inp.move = to.limit_length(1.0) if to.length() > 0.15 else Vector2.ZERO
	var d := (g.ball.pos as Vector2).distance_to(me)
	var z: float = g.ball.z
	if g.touches == 2:
		inp.spike = d < 1.8 and z < 4.0 and float(g.ball.vz) < 0.0 and not pressed.get("spike", false)
	else:
		inp.bump = d < 1.6 and z < 2.6 and float(g.ball.vz) < 0.0 and not pressed.get("bump", false)
	pressed.bump = inp.bump
	pressed.spike = inp.spike
	return inp

func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	check("the district has Sunset Beach", String(s._views[Sports.BEACH_VIEW][0]) == "SUNSET BEACH")
	s.show_view(Sports.BEACH_VIEW)
	check("the beach is in daylight: its own sky, the sun up, the moon down", s._we.environment == s._envs.beach and s._sun.visible and not s._moon.visible)
	s.show_view(0)
	check("and the arena is still night", s._we.environment == s._envs.arena and not s._sun.visible)
	s.play_volley(4)
	await get_tree().process_frame
	var v: Node = s.volley
	check("PLAY VOLLEYBALL starts a match on the beach court", v != null and v.origin == Sports.BEACH and s._we.environment == s._envs.beach)
	s.play_tennis(2)
	s.play_hoops(2)
	check("no tennis or basketball over a volleyball match", s.tennis == null and s.hoops == null)
	check("four players, a ball, its shadow", v.bodies.size() == 4 and v.ball_node.is_inside_tree() and v.shadow.is_inside_tree())
	check("each body carries the touch layer", v.bodies.all(func(b): return b[3] != null))
	check("the stick maps to the court: up toward the net, right to court +y", View.court_move(Vector2(0, -1)) == Vector2(1, 0) and View.court_move(Vector2(1, 0)) == Vector2(0, 1))
	v.scripted = true
	var g: Volley = v.game
	# you serve: hold, let go in the green
	g.serve_team = 0
	g.server = [0, 2]
	g._set_serve()
	v.input = { "bump": true }
	var t := 0.0
	while g.meter < Volley.METER_SWEET and t < 3.0:
		v._process(0.016)
		t += 0.016
	check("holding BUMP fills the serve meter on the HUD (%.2f)" % g.meter, g.meter > 0.5 and v._meter_back.visible)
	v.input = {}
	v._process(0.016)
	check("letting go in the green serves", g.phase == "rally" and g.ball.live and g.ball.serve)
	var over := false
	for i in 200:
		v._process(0.016)
		if (g.ball.pos as Vector2).x > 0.0 or g.phase != "rally":
			over = (g.ball.pos as Vector2).x > 0.0
			break
	check("the green serve clears the net", over)
	# the stick moves you
	g._set_serve()
	g.serve_team = 1
	g.phase = "rally"
	g.ball.live = false
	var p0: Vector2 = g.players[0].pos
	v.input = { "move": Vector2(0, 1) }
	for i in 30:
		v._process(0.033)
	check("the stick moves you across the sand (%.1f m)" % ((g.players[0].pos as Vector2).y - p0.y), (g.players[0].pos as Vector2).y > p0.y + 1.5)
	check("your body follows and runs (clip %s)" % v.bodies[0][2], String(v.bodies[0][2]) in ["run", "walk"])
	# a person playing: a whole match with you on the stick
	v._again()
	g = v.game
	var pressed := {}
	var spot_seen := false
	var hint_seen := false
	var steps := 0
	var yours := 0
	var was_last := -1
	while g.phase != "over" and steps < 60 * 60 * 25:
		v.input = person(g, pressed)
		v._process(1.0 / 60.0)
		if g.last == 0 and was_last != 0 and g.ball.live:
			yours += 1
		was_last = g.last
		spot_seen = spot_seen or v.spot.visible
		hint_seen = hint_seen or v._hint.text.begins_with("BUMP") or v._hint.text.begins_with("SET")
		steps += 1
	check("you play the ball yourself: passes, sets, spikes, serves (%d touches)" % yours, yours > 25)
	check("the match plays to the end with you on the stick (%d – %d)" % [g.score[0], g.score[1]], g.phase == "over")
	check("the ring shows where your ball comes down, the hint says what to do", spot_seen and hint_seen)
	check("the match over: PLAY AGAIN / LEAVE THE SAND", v._over_panel.visible)
	check("the score bug reads both sides", v._score.text.contains("YOU") and v._score.text.contains("RIVALS"))
	v.closed.emit()
	await get_tree().process_frame
	check("END MATCH brings the district back", s.volley == null and s._buttons.visible)
	print("volley play: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
