extends SceneTree
## tennis_game.gd headless (owner, Dec 5 list "Activities … tennis"): the umpire's score (15/30/40, deuce, advantage,
## games, the set, the tiebreak), the serve (the box, faults, the double fault), the net and the lines, and whole
## matches on the AI: they finish, the rallies are real, both sides win points.
const Tennis = preload("res://scripts/sports/tennis_game.gd")
const DT := 1.0 / 60.0

var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _init() -> void:
	# --- the score
	var g := Tennis.new(3)
	_check("love all", g.score_text() == "0 – 0")
	g._point(0, ""); g._point(0, "")
	_check("30 – 0", g.score_text() == "30 – 0", g.score_text())
	g._point(1, ""); g._point(1, ""); g._point(1, "")
	_check("30 – 40", g.score_text() == "30 – 40", g.score_text())
	g._point(0, "")
	_check("deuce at 40 all", g.score_text() == "DEUCE")
	g._point(0, "")
	_check("advantage you", g.score_text() == "ADVANTAGE YOU")
	g._point(1, "")
	_check("back to deuce", g.score_text() == "DEUCE")
	var server0 := g.server
	g._point(1, ""); g._point(1, "")
	_check("advantage then game to the rival; the serve changes; points reset", g.games == [0, 1] and g.points == [0, 0] and g.server != server0)
	# a set to GAMES_TO by two, a tiebreak at all
	var s := Tennis.new(4)
	for i in Tennis.GAMES_TO:
		for j in 4:
			s._point(0, "")
		for j in 4:
			s._point(1, "")
	_check("%d all goes to a tiebreak" % Tennis.GAMES_TO, s.tiebreak and s.games == [Tennis.GAMES_TO, Tennis.GAMES_TO] and s.phase != "over", str(s.games))
	var t := Tennis.new(5)
	t.games = [Tennis.GAMES_TO, Tennis.GAMES_TO]
	t.tiebreak = true
	for i in 6:
		t._point(0, ""); t._point(1, "")
	_check("the tiebreak runs past 7 until two clear", t.phase != "over" and t.score_text() == "6 – 6")
	t._point(0, ""); t._point(0, "")
	_check("…and wins the set", t.phase == "over" and t.winner == 0 and t.games[0] == Tennis.GAMES_TO + 1)
	var u := Tennis.new(6)
	u.games = [Tennis.GAMES_TO - 1, Tennis.GAMES_TO - 2]
	for i in 4:
		u._point(0, "")
	_check("a set won by two before the tiebreak", u.phase == "over" and u.winner == 0)

	# --- the serve: deuce court on even points, cross-court into the box
	var sv := Tennis.new(7)
	sv.server = 0
	sv._set_serve()
	var sy: float = sv.players[0].pos.y
	_check("you serve from your right (the deuce court) at 0 – 0", sy < 0.0 and sv.players[0].pos.x < -Tennis.HALF_L)
	# a perfect serve lands in the box across
	sv._serve(0, 1.0, 0.0)
	sv.phase = "rally"
	var landed := Vector2.INF
	for i in 300:
		sv._ball(DT)
		for e in sv.events:
			if e.type == "bounce" and landed == Vector2.INF:
				landed = e.at
		if landed != Vector2.INF:
			break
	_check("a green serve lands in the box across", landed.x > 0.0 and landed.x <= Tennis.SERVICE and landed.y > 0.0 and absf(landed.y) <= Tennis.HALF_W, str(landed))
	# a serve that misses the box is a fault; two are a double fault and the point
	var f := Tennis.new(8)
	f.server = 0
	f._set_serve()
	f.phase = "rally"
	f.ball.live = true; f.ball.serve = true; f.ball.last = 0; f.ball.bounces = 0
	f.ball.pos = Vector2(9.0, 2.0); f.ball.z = 0.0
	f._bounce()
	_check("a long serve is a fault: a second serve", f.faults == 1 and f.phase == "serve" and f.points == [0, 0])
	f.phase = "rally"
	f.ball.live = true; f.ball.serve = true; f.ball.last = 0; f.ball.bounces = 0
	f.ball.pos = Vector2(3.0, -2.0)      # the wrong box (same side as the server)
	f._bounce()
	_check("the wrong box twice: double fault, the rival's point", f.points == [0, 1])

	# --- the rally ball: the net, out, a second bounce
	var r := Tennis.new(9)
	r.phase = "rally"
	r.ball.live = true; r.ball.serve = false; r.ball.last = 0; r.ball.bounces = 0
	r.ball.pos = Vector2(-0.2, 0.0); r.ball.z = 0.5; r.ball.vel = Vector2(10, 0); r.ball.vz = 0.0
	r._ball(0.05)
	_check("into the net: the other side's point", r.points == [0, 1])
	r = Tennis.new(10)
	r.phase = "rally"
	r.ball.live = true; r.ball.last = 0; r.ball.bounces = 0; r.ball.pos = Vector2(13.0, 0.0)
	r._bounce()
	_check("long: out", r.points == [0, 1])
	r = Tennis.new(11)
	r.phase = "rally"
	r.ball.live = true; r.ball.last = 0; r.ball.bounces = 1; r.ball.pos = Vector2(8.0, 0.0)
	r._bounce()
	_check("a second bounce: the hitter's point", r.points == [1, 0])
	# _launch clears the net from a baseline at an ordinary pace
	var l := Tennis.new(12)
	l.ball.pos = Vector2(-11.0, 1.0); l.ball.z = 0.9
	l._launch(Vector2(9.0, -2.0), 24.0)
	var tn: float = 11.0 / l.ball.vel.x
	var zn: float = 0.9 + l.ball.vz * tn - 0.5 * Tennis.G * tn * tn
	_check("a groundstroke clears the tape", zn > Tennis.NET_H + 0.2, "%.2f m at the net" % zn)

	# --- whole matches on the AI: they finish, the rallies are real, both win points
	var finished := 0
	var rallies: Array = []
	var won := [0, 0]
	for m in 6:
		var mg := Tennis.new(100 + m)
		mg.autoplay = true
		var steps := 0
		var pts_was := 0
		while mg.phase != "over" and steps < 60 * 60 * 25:
			mg.tick(DT)
			steps += 1
			for e in mg.events:
				if e.type == "point" or e.type == "game" or e.type == "over":
					rallies.append(mg.rally)
					won[int(e.by)] += 1
			mg.events.clear()
		if mg.phase == "over":
			finished += 1
	var mean := 0.0
	for x in rallies:
		mean += x
	mean /= maxf(rallies.size(), 1)
	_check("six AI matches all finish", finished == 6, "%d / 6" % finished)
	_check("rallies are real (%.1f strikes a point)" % mean, mean >= 2.5)
	_check("both sides win points", won[0] > 10 and won[1] > 10, str(won))

	# --- a person can play it: run at the ball with the stick, press HIT as it arrives (no AI help on your side)
	var returned := 0
	var chances := 0
	for m in 4:
		var hg := Tennis.new(200 + m)
		hg.server = 1
		hg._set_serve()
		var ht := 0.0
		while hg.phase != "over" and ht < 240.0:
			var me: Vector2 = hg.players[0].pos
			var inp := { "move": Vector2.ZERO, "hit": false }
			if hg.phase == "serve" and hg.server == 0:
				# hold to the green, then let go
				inp.hit = hg.meter < Tennis.METER_SWEET
			elif hg.ball.live and hg.ball.last == 1:
				var want: Vector2 = hg._intercept(0)
				inp.move = ((want - me) / 0.8).limit_length(1.0)
				var bp: Vector2 = hg.ball.pos
				inp.hit = bp.distance_to(me) < 2.6 and bp.x < 0.0
			hg.tick(DT, inp)
			for e in hg.events:
				if e.type == "hit" and int(e.by) == 1:
					chances += 1
				if e.type == "hit" and int(e.by) == 0:
					returned += 1
			hg.events.clear()
			ht += DT
	var rate := float(returned) / maxf(chances, 1)
	_check("a person running at the ball and pressing HIT returns most balls (%d of %d)" % [returned, chances], chances > 40 and rate > 0.55)

	print("Tennis game test: ", ok)
	quit(0 if ok else 1)
