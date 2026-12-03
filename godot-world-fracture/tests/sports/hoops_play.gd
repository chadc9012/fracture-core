extends Node
## 3v3 pickup basketball played in the sports district (scripts/sports/hoops_view.gd): PLAY 3V3 puts six Meshy players
## on the court the camera is at and hides the joggers there; your stick moves your player; a perfect release from close
## in scores; the HUD shows the score and the meter; END GAME brings the district back.
## Run: godot --headless --path . res://tests/sports/hoops_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")
const Hoops := preload("res://scripts/sports/hoops_game.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	s.show_view(3)
	var near := 0
	for n: Node3D in s._court_people:
		if n.position.distance_to(Sports.COURTS + Vector3(0, 0, -10)) < 18.0:
			near += 1
	s.play_hoops(9)
	await get_tree().process_frame
	var h: Node = s.hoops
	check("PLAY 3V3 starts a game on Sunset Courts' north court", h != null and h.origin == Sports.COURTS + Vector3(0, 0, -10))
	var hidden := 0
	for n: Node3D in s._court_people:
		if not n.visible:
			hidden += 1
	check("the joggers on that court step off (%d of %d hidden)" % [hidden, near], hidden == near and near > 0)
	check("six Meshy players and a ball on the floor", h.bodies.size() == 6 and h.ball_node.is_inside_tree())
	h.scripted = true
	var g: Hoops = h.game
	var u: int = g.user
	var p0: Vector2 = g.players[u].pos
	h.input = { "move": Vector2(1, 0) }
	for i in 30:
		h._process(0.033)
	check("the stick moves your player toward the hoop (%.1f m)" % (g.players[u].pos as Vector2).distance_to(p0), (g.players[u].pos as Vector2).x > p0.x + 1.5)
	var body: Node3D = h.bodies[u][0]
	check("your Meshy body follows and runs (clip %s)" % h.bodies[u][2], body.position.distance_to(h.origin + Vector3(g.players[u].pos.x, 0, g.players[u].pos.y)) < 0.6 and String(h.bodies[u][2]) in ["run", "walk", "dribble_run"])
	# a perfect release from close in, the defence cleared away
	for k in [3, 4, 5]:
		g.players[k].pos = Vector2(1.0, 6.0)
	g.players[u].pos = Hoops.RIM + Vector2(-3.0, 0)
	h.input = { "shoot": true }
	var t := 0.0
	while t < Hoops.METER_SWEET * Hoops.METER_S:
		h._process(0.01)
		t += 0.01
	check("the meter shows while SHOOT is held", h._meter_back.visible)
	h.input = {}
	var shot_clip := false
	for i in 200:
		h._process(0.01)
		shot_clip = shot_clip or String(h.bodies[u][2]) == "shoot"
	check("letting go plays the jump shot", shot_clip)
	check("a perfect release scores, and the score bug says so (%s)" % h._score.text, g.score[0] == 1 and h._score.text.begins_with("VOLTAGE  1"))
	# the Meshy basketball clips: the shooter's jump shot was played, the scorers cheer, the new ball handler dribbles
	var ap: AnimationPlayer = h.bodies[u][1]
	check("the players carry the basketball clips (%s)" % [ap.get_animation_list() if ap else []], ap != null and ap.has_animation("shoot") and ap.has_animation("dribble") and ap.has_animation("cheer") and ap.has_animation("block"))
	var cheered := false
	for k in 3:
		cheered = cheered or String(h.bodies[k][2]) == "cheer"
	check("after the basket your side cheers", cheered)
	for i in 120:
		h._process(0.02)
	var hd: int = g.holder()
	check("the side checking it dribbles (holder %d plays %s)" % [hd, h.bodies[hd][2]], hd >= 0 and String(h.bodies[hd][2]) in ["dribble", "run", "walk"])
	# the running dribble and the dunk: you drive at speed with the ball, then dunk with TURBO at the rim
	g._check(0)
	u = g.user
	for k in [3, 4, 5]:
		g.players[k].pos = Vector2(1.0, -6.0)
	g.players[u].pos = Hoops.RIM + Vector2(-6.0, 0)
	h.input = { "move": Vector2(1, 0), "turbo": true }
	var ran := false
	for i in 40:
		h._process(0.02)
		ran = ran or String(h.bodies[u][2]) == "dribble_run"
		if g.dist_to_rim(g.players[u].pos) < 1.8:
			break
	check("driving at speed plays the running dribble", ran)
	h.input = { "move": Vector2(1, 0), "turbo": true, "shoot": true }
	var dunked := false
	for i in 60:
		h._process(0.02)
		dunked = dunked or String(h.bodies[u][2]) == "dunk"
		h.input = { "turbo": true }
	check("TURBO + SHOOT at the rim plays the dunk", dunked)
	h.closed.emit()
	await get_tree().process_frame
	var back := 0
	for n: Node3D in s._court_people:
		if n.visible:
			back += 1
	check("END GAME brings the district back", s.hoops == null and back == s._court_people.size() and s._buttons.visible)
	print("hoops play: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
