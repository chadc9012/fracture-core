extends SceneTree
## Beach volleyball rules (scripts/sports/volley_game.gd): serves, three touches, the net, out, rally scoring, win by two,
## the serve rotation, and whole AI matches that finish with real rallies in them.

const VolleyGame := preload("res://scripts/sports/volley_game.gd")

var fails := 0
var checks := 0

func clear_court(g) -> void:
	for k in 4:
		g.players[k].pos = Vector2(VolleyGame.side(VolleyGame.team_of(k)) * 7.5, 6.5)

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _init() -> void:
	# the start: the serving pair set up, the ball dead, 0-0
	var g = VolleyGame.new(3)
	ok(g.phase == "serve" and not g.ball.live, "a set starts waiting on the serve")
	ok(g.score == [0, 0], "0-0")
	var s: int = g.server[g.serve_team]
	ok(absf((g.players[s].pos as Vector2).x) > VolleyGame.HALF_L, "the server stands behind the end line")

	# the AI serve goes in the air and crosses
	g.serve_team = 1
	g.server[1] = 2
	g._set_serve()
	var crossed := false
	for i in 200:
		g.tick(1.0 / 60.0, {})
		if g.phase == "rally" and (g.ball.pos as Vector2).x < 0.0:
			crossed = true
			break
	ok(crossed, "the rivals' serve comes over the net")
	ok(int(g.ball.side) == 0 and g.touches == 0, "and it is your side's ball with three touches to come")

	# into the net: the side that hit it loses the rally
	g = VolleyGame.new(4)
	g.phase = "rally"
	g.ball.live = true
	g.ball.side = 0
	g.ball.serve = false
	g.last = 0
	g.ball.pos = Vector2(-1.0, 0)
	g.ball.z = 1.2
	clear_court(g)
	g.ball.vel = Vector2(8, 0)
	g.ball.vz = 0.0
	for i in 30:
		g.tick(1.0 / 60.0, {})
	ok(g.score == [0, 1], "a ball into the net is the rivals' point (%s)" % str(g.score))
	ok(g.serve_team == 1, "and their serve")

	# out: last touch loses
	g = VolleyGame.new(5)
	g.phase = "rally"
	g.ball.live = true
	g.ball.side = 1
	g.ball.serve = false
	g.last = 2
	g.ball.pos = Vector2(-3.0, 3.5)
	g.ball.z = 0.3
	clear_court(g)
	g.ball.vel = Vector2(0, 8)
	g.ball.vz = 0.0
	for i in 30:
		g.tick(1.0 / 60.0, {})
	ok(g.score[0] == 1, "a rival's ball landing wide is your point")

	# in: the side it lands on loses
	g = VolleyGame.new(6)
	g.phase = "rally"
	g.ball.live = true
	g.ball.side = 0
	g.ball.serve = false
	g.last = 2
	g.ball.pos = Vector2(-4.0, 0)
	g.ball.z = 0.3
	clear_court(g)
	g.ball.vel = Vector2(0, 0)
	g.ball.vz = -1.0
	for i in 30:
		g.tick(1.0 / 60.0, {})
	ok(g.score[1] == 1, "a ball down in your court is their point")
	var kill := false
	for e in g.events:
		if e.type == "call" and e.text == "KILL":
			kill = true
	ok(kill, "and it is called a kill")

	# the serve rotation: a side winning the serve back changes server
	g = VolleyGame.new(7)
	g.serve_team = 0
	g.server = [0, 2]
	g._point(1, "")
	ok(g.serve_team == 1 and g.server[1] == 3, "side-out: the rivals' other player serves")
	g._point(0, "")
	ok(g.serve_team == 0 and g.server[0] == 1, "side-out back: your partner serves")
	g._point(0, "")
	ok(g.server[0] == 1, "holding serve keeps the server")

	# win by two
	g = VolleyGame.new(8)
	g.score = [14, 14]
	g._point(0, "")
	ok(g.phase != "over", "15-14 is not the set")
	g._point(1, "")
	g._point(1, "")
	ok(g.phase != "over", "15-16 is not the set either")
	g._point(1, "")
	ok(g.phase == "over" and g.winner == 1, "15-16 then 15-17: the rivals take it")

	# three touches, no double touch: the responsible player is the passer's partner on the second
	g = VolleyGame.new(9)
	g.phase = "rally"
	g.ball.live = true
	g.ball.side = 0
	g.ball.serve = false
	g.touches = 1
	g.first = 0
	g.last = 0
	ok(g.responsible(0) == 1, "the set goes to the passer's partner")
	g.touches = 2
	g.last = 1
	ok(g.responsible(0) == 0, "the attack back to the passer")
	ok(g.responsible(1) == -1, "nobody on the other side plays your ball")

	# whole AI matches: they finish, the score is a legal set, and there are real rallies (pass, set, attack)
	var finished := 0
	var kinds := { "pass": 0, "set": 0, "spike": 0, "shot": 0, "serve": 0 }
	var long_rallies := 0
	var points := 0
	for m in 6:
		g = VolleyGame.new(100 + m)
		g.autoplay = true
		g.difficulty = 0.65
		var max_rally := 0
		for i in 60 * 60 * 25:
			g.tick(1.0 / 60.0, {})
			max_rally = maxi(max_rally, g.rally)
			for e in g.events:
				if e.type == "touch":
					kinds[e.kind] += 1
				elif e.type == "point" or e.type == "over":
					points += 1
					if g.rally >= 4:
						long_rallies += 1
			g.events.clear()
			if g.phase == "over":
				break
		if g.phase == "over":
			finished += 1
			var w: int = g.winner
			ok(g.score[w] >= VolleyGame.TARGET and g.score[w] - g.score[1 - w] >= 2, "match %d ends on a legal score %s" % [m, str(g.score)])
	ok(finished == 6, "six AI matches finish (%d)" % finished)
	print("touches ", kinds, " points ", points, " rallies of 4+ touches ", long_rallies)
	ok(kinds.pass > points * 0.4, "serves are passed, not just aced (%d passes, %d points)" % [kinds.pass, points])
	ok(kinds.set > kinds.pass * 0.6, "passes get set (%d / %d)" % [kinds.set, kinds.pass])
	ok(kinds.spike + kinds.shot > kinds.set * 0.7, "sets get attacked (%d)" % (kinds.spike + kinds.shot))
	ok(long_rallies > points * 0.3, "plenty of rallies go pass-set-attack (%d of %d)" % [long_rallies, points])

	print("volley_game_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
