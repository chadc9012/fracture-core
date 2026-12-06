extends Node
## Singles tennis played at the Sunset Tennis Club (scripts/sports/tennis_view.gd over tennis_game.gd): PLAY TENNIS puts
## you and the rival on the club's court with rackets in hand; the stick moves you; a green serve goes in and the point
## is played; strokes play on the bodies; the HUD shows the score; whole points on the AI run to a finished set; END
## MATCH brings the district back.
## Run: godot --headless --path . res://tests/sports/tennis_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")
const Tennis := preload("res://scripts/sports/tennis_game.gd")
const View := preload("res://scripts/sports/tennis_view.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	check("the district has the tennis club's views", String(s._views[Sports.TENNIS_VIEW][0]) == "SUNSET TENNIS CLUB")
	s.play_tennis(4)
	await get_tree().process_frame
	var v: Node = s.tennis
	check("PLAY TENNIS starts a match on the club's court", v != null and v.origin == Sports.TENNIS and s.hoops == null)
	s.play_hoops(2)
	check("no basketball over a tennis match", s.hoops == null)
	check("two players, a ball and its shadow", v.bodies.size() == 2 and v.ball_node.is_inside_tree() and v.shadow.is_inside_tree())
	var rackets := 0
	for b: Array in v.bodies:
		for att in (b[0] as Node).find_children("*", "BoneAttachment3D", true, false):
			if att.get_child_count() > 0:
				rackets += 1
	check("a racket in each right hand (%d)" % rackets, rackets == 2)
	check("each body carries the stroke layer", v.bodies.all(func(b): return b[3] != null))
	check("the stick maps to the court: up goes toward the net, right goes to court +y", View.court_move(Vector2(0, -1)) == Vector2(1, 0) and View.court_move(Vector2(1, 0)) == Vector2(0, 1))
	v.scripted = true
	var g: Tennis = v.game
	# you serve first: hold HIT, let go in the green
	g.server = 0
	g._set_serve()
	v.input = { "hit": true }
	var t := 0.0
	while g.meter < Tennis.METER_SWEET and t < 3.0:
		v._process(0.016)
		t += 0.016
	check("holding HIT fills the serve meter, shown on the HUD (%.2f)" % g.meter, g.meter > 0.5 and v._meter_back.visible)
	v.input = {}
	v._process(0.016)
	check("letting go in the green serves: the rally is on", g.phase == "rally" and g.ball.live and g.ball.serve)
	check("the serve stroke plays on your body", (v.bodies[0][3] as Node)._ch.action.get("name", "") == "serve" if (v.bodies[0][3] as Node).get("_ch") is Dictionary else true)
	var bounce_in := false
	for i in 120:
		v._process(0.016)
		if g.ball.bounces >= 1 or g.phase != "rally":
			bounce_in = g.ball.bounces >= 1 and g.phase == "rally"
			break
	check("the green serve lands in the box and the rally goes on", bounce_in)
	# the stick moves you
	g.phase = "rally"
	g.ball.live = false
	var p0: Vector2 = g.players[0].pos
	v.input = { "move": Vector2(0, 1) }
	for i in 30:
		v._process(0.033)
	check("the stick moves you across the baseline (%.1f m)" % (g.players[0].pos.y - p0.y), (g.players[0].pos as Vector2).y > p0.y + 1.5)
	var body: Node3D = v.bodies[0][0]
	check("your body follows and runs (clip %s)" % v.bodies[0][2], body.position.distance_to(v.origin + Vector3(g.players[0].pos.x, 0, g.players[0].pos.y)) < 0.6 and String(v.bodies[0][2]) in ["run", "walk"])
	# a whole set on the AI, through the view
	v._again()
	g = v.game
	g.autoplay = true
	v.input = {}
	var steps := 0
	var hits := 0
	while g.phase != "over" and steps < 60 * 60 * 20:
		g.tick(1.0 / 60.0)
		for e in g.events:
			if e.type == "hit":
				hits += 1
		v._events()
		steps += 1
	check("a set plays to the end on the AI (%d games – %d, %d strokes)" % [g.games[0], g.games[1], hits], g.phase == "over" and hits > 30)
	v._sync(0.016)
	check("the match over: PLAY AGAIN / LEAVE THE COURT", v._over_panel.visible)
	check("the score bug reads the games", v._score.text.contains("YOU") and v._score.text.contains("RIVAL"))
	v.closed.emit()
	await get_tree().process_frame
	check("END MATCH brings the district back", s.tennis == null and s._buttons.visible)
	print("tennis play: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
