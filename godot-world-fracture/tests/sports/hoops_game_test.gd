extends SceneTree
## 3v3 pickup basketball's rules (scripts/sports/hoops_game.gd): the check at the top, a perfect release from close in
## scores 1, a make from outside the arc scores 2, a pass reaches a mate, a crossover can break a defender's ankles, a miss
## comes off the rim and is rebounded, the side that wins the ball must clear it, an all-AI game runs to 21 without the
## ball ever sticking. Run: godot --headless --path . --script res://tests/sports/hoops_game_test.gd

const Hoops := preload("res://scripts/sports/hoops_game.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

## hold SHOOT for `hold` seconds, then let go, then let the ball land
func shoot(g: RefCounted, hold: float) -> void:
	var t := 0.0
	while t < hold:
		g.tick(0.01, { "shoot": true })
		t += 0.01
	for i in 300:
		g.tick(0.01, {})
		if g.shot.is_empty():
			break

func _init() -> void:
	var g := Hoops.new(7)
	check("the game opens with your guard holding it at the top (holder %d, offence %d)" % [g.holder(), g.offense], g.holder() == g.user and g.offense == 0 and g.score == [0, 0])
	# a perfect release from close in, nobody near: 1 point, then the other side checks it
	for k in [3, 4, 5]:
		g.players[k].pos = Vector2(1.0, 6.0 + k * 0.1)
	g.players[g.user].pos = Hoops.RIM + Vector2(-3.0, 0.0)
	shoot(g, Hoops.METER_SWEET * Hoops.METER_S)
	check("a perfect release from 3 m goes in for 1 (%s)" % [g.score], g.score == [1, 0])
	check("then the other side checks it at the top", g.offense == 1 and g.holder() >= 3)
	# from beyond the arc: 2 (seed the make by trying till one drops; each try the defence is far off)
	var made2 := false
	for i in 12:
		g._check(0)
		for k in [3, 4, 5]:
			g.players[k].pos = Vector2(1.0, 6.0 + k * 0.1)
		g.players[g.user].pos = Hoops.RIM + Vector2(-7.4, 0.0)
		var before: int = g.score[0]
		shoot(g, Hoops.METER_SWEET * Hoops.METER_S)
		if g.score[0] == before + 2:
			made2 = true
			break
	check("a make from outside the arc is worth 2", made2)
	# a pass reaches a mate
	g._check(0)
	var mate := 1 if g.user != 1 else 2
	for k in [3, 4, 5]:
		g.players[k].pos = Vector2(1.0, -6.0)
	var to: Vector2 = g.players[mate].pos - g.players[g.user].pos
	g.tick(0.02, { "pass": true, "move": to.normalized() })
	for i in 100:
		g.tick(0.01, {})
		if g.ball.state == "held":
			break
	check("a pass reaches the mate it was aimed at (holder %d)" % g.holder(), g.holder() == mate)
	# a crossover on a defender in your face breaks his ankles (some of the time)
	var broke := false
	for i in 30:
		g._check(0)
		var u: int = g.user
		var d: int = g._nearest(1, g.players[u].pos)
		g.players[d].pos = (g.players[u].pos as Vector2) + Vector2(1.0, 0.0)
		g.players[d].stun = 0.0
		g._cross_was = false
		g.tick(0.02, { "cross": true })
		if float(g.players[d].stun) > 0.5:
			broke = true
			break
		g.tick(0.02, {})
	check("a crossover can break a defender's ankles", broke)
	# a miss comes off the rim, somebody rebounds it, and a defensive board must be cleared
	var missed := false
	var cleared_flag := false
	for i in 40:
		g._check(0)
		g.players[g.user].pos = Hoops.RIM + Vector2(-6.0, 1.0)
		shoot(g, 0.05)   # an early, ugly release
		if g.ball.state == "loose":
			missed = true
			for j in 800:
				g.tick(0.01, {})
				if g.ball.state == "held":
					break
			if g.offense == 1 and g.must_clear:
				cleared_flag = true
				break
	check("a bad release can come off the rim and get rebounded", missed and g.ball.state == "held")
	check("the side that rebounds a miss must take it back", cleared_flag)
	# an all-AI game to 21: the ball never sticks, somebody wins
	var a := Hoops.new(11)
	a.autoplay = true
	var stuck := 0.0
	var last_holder_change := 0.0
	var steps := 0
	while not a.over and steps < 120000:
		a.tick(0.02, {})
		steps += 1
		if a.ball.state != "held":
			stuck += 0.02
		else:
			stuck = 0.0
		if stuck > 8.0:
			break
	check("an all-AI game runs to 21 (%s after %.0f s), the ball never stuck" % [a.score, steps * 0.02], a.over and maxi(a.score[0], a.score[1]) >= 21 and stuck <= 8.0)
	print("hoops game: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
