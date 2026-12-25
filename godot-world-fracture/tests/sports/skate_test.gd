extends SceneTree
## Skating rules (scripts/sports/skate_game.gd): the park's surface, pushing, the ollie, getting up on the funbox and
## slamming into it, flip tricks (landed and under-rotated), spins and fakie, vert air out of a quarter pipe, grinds
## (held on balance, lost without it, the handrail goal), the manual, combos multiplied and banked, bails losing them,
## and the session clock.
##   godot --headless --path godot-world-fracture -s tests/sports/skate_test.gd

const Skate := preload("res://scripts/sports/skate_game.gd")
const DT := 1.0 / 60.0

var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func step(g, n: int, inp := {}) -> void:
	for i in n:
		g.tick(DT, inp)

## a skater set rolling at a point, a heading and a speed
func rolling(at: Vector2, dir: Vector2, speed: float, seed := 1):
	var g = Skate.new(seed)
	g.pos = at
	g.vel = dir.normalized() * speed
	g.yaw = dir.angle()
	g.z = g.height(at)
	return g

func names(g) -> Array:
	return g.events.filter(func(e): return e.type == "trick").map(func(e): return String(e.name))

## keeps a grind or a manual on balance, the way a player does: lean against the needle
func balanced(g, mv_y := 0.0) -> Dictionary:
	var x := clampf((g.balance * 1.8 + g.bal_v * 0.9), -1.0, 1.0)
	if g.state == "manual":
		return { "move": Vector2(0, clampf(0.8 - g.balance * 0.35 - g.bal_v * 0.25, 0.61, 1.0)) }
	return { "move": Vector2(x, mv_y) }

func _init() -> void:
	# the park's surface
	var g = Skate.new(1)
	ok(is_equal_approx(g.height(Vector2(0, 0)), 0.6), "the funbox's top stands 0.6 m")
	ok(is_equal_approx(g.height(Vector2(15, -8)), 1.2), "the deck 1.2 m")
	ok(g.height(Vector2(-6.6, 0)) > 0.9 and g.height(Vector2(-9.4, 0)) < 0.1, "the kicker rises toward the funbox")
	ok(g.height(Vector2(0, -11.3)) < 0.1 and g.height(Vector2(0, -13.3)) > 1.4, "the north quarter pipe's transition curls up to the wall")
	ok(is_zero_approx(g.height(Vector2(0, 8))), "the flat is flat")

	# pushing builds speed to the push limit
	g = rolling(Vector2(-18, 8), Vector2(1, 0), 0.0)
	step(g, 60 * 4, { "push": true })
	ok(g.vel.length() > Skate.PUSH_MAX * 0.95 and g.vel.length() <= Skate.PUSH_MAX + 0.01, "four seconds of pushing: %.1f m/s, the push limit" % g.vel.length())
	var v0: float = g.vel.length()
	step(g, 60)
	ok(g.vel.length() < v0 and g.vel.length() > v0 - 1.0, "a second's coasting slows it a little (%.1f)" % g.vel.length())

	# the ollie: up about 0.7 m, down clean, banked as an Ollie
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 5.0)
	g.tick(DT, { "ollie": true })
	ok(g.state == "air", "OLLIE pops you into the air")
	var peak := 0.0
	for i in 120:
		g.tick(DT, {})
		peak = maxf(peak, g.z)
	ok(peak > 0.65 and peak < 0.9, "about 0.7 m of pop (%.2f)" % peak)
	ok(g.state == "roll" and g.score == 50, "landed and rolled away: the Ollie banked, 50 (%d)" % g.score)

	# up onto the funbox with an ollie; into its side without one, a slam
	g = rolling(Vector2(-6.4, 0.3), Vector2(1, 0), 5.0)
	g.vel = Vector2(5, 0)
	step(g, 1)
	var up_on := false
	for i in 180:
		var inp := { "ollie": g.pos.x > -5.8 and g.pos.x < -5.6 }
		g.tick(DT, inp)
		if g.state == "roll" and g.pos.x > -3.5 and g.pos.x < 3.5:
			up_on = is_equal_approx(g.z, 0.6)
			break
	ok(up_on, "ollie before the funbox (mid-box, clear of its ledges) and you land on top of it")
	# and along its edge the same ollie drops you onto the ledge: a grind
	var lg = rolling(Vector2(-6.4, 1.35), Vector2(1, 0), 5.0)
	var ledge := false
	for i in 120:
		lg.tick(DT, { "ollie": lg.pos.x > -5.8 and lg.pos.x < -5.6 })
		if lg.state == "grind":
			ledge = true
			break
	ok(ledge, "ollie up along its edge: you lock onto the ledge")
	var sl = rolling(Vector2(-6, 1.3), Vector2(1, 0), 5.0)
	sl.yaw = 0.0
	var slammed := false
	for i in 120:
		sl.tick(DT, {})
		if sl.state == "bail":
			slammed = true
			break
	ok(slammed, "roll into its side at speed and you slam")

	# a kickflip: in the air long enough it comes round and counts; the combo multiplies
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 5.0)
	g.tick(DT, { "ollie": true })
	g.tick(DT, { "ollie": true, "flip": true })
	for i in 120:
		g.tick(DT, {})
	ok(names(g).has("Kickflip"), "OLLIE then FLIP: a Kickflip (%s)" % [names(g)])
	ok(g.score == (50 + 100) * 2, "the combo: (Ollie 50 + Kickflip 100) × 2 tricks = %d" % g.score)
	# too late: still flipping when the board comes down
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 5.0)
	g.tick(DT, { "ollie": true })
	for i in 30:
		g.tick(DT, {})
	g.tick(DT, { "flip": true, "move": Vector2(0, 1) })
	for i in 120:
		g.tick(DT, {})
		if g.state == "bail":
			break
	ok(g.state == "bail" and g.score == 0, "a 360 flip started too late: you come down on it, bail, nothing banked")

	# spins: a 180 off flat lands fakie and counts
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 4.0)
	g.tick(DT, { "ollie": true })
	var t := 0
	while g.state == "air" and t < 200:
		g.tick(DT, { "move": Vector2(1, 0) if g.spun < PI else Vector2.ZERO })
		t += 1
	ok(g.state == "roll" and g.fakie, "spin a half turn in the air: you ride away fakie")
	ok(names(g).has("Fakie 180"), "and the 180 counts (%s)" % [names(g)])
	# a quarter turn lands sideways: a bail
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 4.0)
	g.tick(DT, { "ollie": true })
	t = 0
	while g.state == "air" and t < 200:
		g.tick(DT, { "move": Vector2(1, 0) if g.spun < PI * 0.5 else Vector2.ZERO })
		t += 1
	ok(g.state == "bail", "land a quarter turn round, sideways: bail")

	# vert: full speed into the north quarter pipe, up over the coping, back down into it and away
	g = rolling(Vector2(0, -2), Vector2(0, -1), Skate.PUSH_MAX)
	var went_vert := false
	var air_peak := 0.0
	t = 0
	while t < 60 * 6:
		g.tick(DT, {})
		if g.state == "air" and g.qp == 0:
			went_vert = true
			air_peak = maxf(air_peak, g.z)
		if went_vert and g.state == "roll" and g.pos.y > -10.0:
			break
		t += 1
	ok(went_vert, "into the quarter pipe at full push: up and out over the coping")
	ok(air_peak > 2.4 + 0.3, "air above the coping (%.2f m over the 2.4 m wall)" % (air_peak - 2.4))
	ok(names(g).has("Vert Air"), "Vert Air counts")
	ok(g.state == "roll" and g.vel.y > 2.0, "back down the wall and rolling away from it (%.1f m/s)" % g.vel.y)
	# pumping between the two quarter pipes: start up the south wall and ride it out across the park, faster on the way
	g = rolling(Vector2(0, 13.3), Vector2(0, -1), 0.3)
	g.z = g.height(g.pos)
	var top_speed := 0.0
	for i in 60 * 3:
		g.tick(DT, {})
		top_speed = maxf(top_speed, g.vel.length())
	ok(top_speed > 5.0, "dropping in from the top of the wall: %.1f m/s across the flat (gravity, not pushing)" % top_speed)

	# grinds: down onto the flatbar lined up, held on balance to its end
	g = rolling(Vector2(-15.5, 6.05), Vector2(1, 0), 4.0)
	g.state = "air"
	g.z = 0.7
	g.vz = -0.5
	g.vel = Vector2(4.0, 0.0)
	g.tick(DT, {})
	ok(g.state == "grind", "dropping onto the flatbar lined up: a grind")
	ok(names(g).any(func(n): return n.contains("flatbar")), "named for the rail (%s)" % [names(g)])
	t = 0
	while g.state == "grind" and t < 60 * 5:
		g.tick(DT, balanced(g))
		t += 1
	ok(g.state == "air" and g.pos.x > -11.5, "held on balance all the way off its end")
	for i in 120:
		g.tick(DT, {})
	ok(g.score > 0 and g.state == "roll", "landed off it and banked (%d)" % g.score)
	# no balance: the needle falls and you bail
	g = rolling(Vector2(-15.5, 6.05), Vector2(1, 0), 2.0)
	g.state = "air"
	g.z = 0.6
	g.vz = -0.5
	g.vel = Vector2(2.0, 0.0)
	g.tick(DT, {})
	var lean := 0
	while g.state == "grind" and lean < 60 * 6:
		g.tick(DT, { "move": Vector2(-1, 0) })
		lean += 1
	ok(g.state == "bail", "lean the wrong way on a grind and you fall off it")
	# the handrail goal: ollie off the deck onto the rail down the bank
	g = rolling(Vector2(15.05, -9.5), Vector2(0, 1), 5.0)
	var railed := false
	for i in 120:
		var inp := { "ollie": g.pos.y > -6.9 and g.pos.y < -6.6 }
		g.tick(DT, inp)
		if g.state == "grind":
			railed = true
			break
	ok(railed and g.done.get("handrail", false), "ollie off the deck onto the handrail: grinding it, the goal ticked")

	# the manual: pull back on the flat, keep it balanced, then roll away and it banks
	g = rolling(Vector2(-15, 9), Vector2(1, 0), 4.0)
	g.tick(DT, { "move": Vector2(0, 0.85) })
	ok(g.state == "manual", "pull back on the flat: a manual")
	for i in 90:
		g.tick(DT, balanced(g))
	ok(g.state == "manual", "held on balance for a second and a half")
	for i in 60:
		g.tick(DT, {})
	ok(g.score > 0 and g.state == "roll", "let go and roll away: banked (%d)" % g.score)
	# a manual links an ollie into a kickflip: one combo of three
	g = rolling(Vector2(-17, 9), Vector2(1, 0), 4.5)
	g.tick(DT, { "ollie": true })
	for i in 60:
		g.tick(DT, {})
		if g.state == "roll":
			break
	g.tick(DT, { "move": Vector2(0, 0.85) })
	for i in 40:
		g.tick(DT, balanced(g))
	g.tick(DT, { "ollie": true, "move": Vector2(0, 0.85) })
	g.tick(DT, { "flip": true })
	for i in 120:
		g.tick(DT, {})
	ok(g.best_combo > 0 and g.events.filter(func(e): return e.type == "banked").size() == 1, "Ollie, manual, Kickflip: linked into one combo")

	# the session clock
	g = Skate.new(2)
	step(g, int(Skate.SESSION * 60) + 10)
	ok(g.over and g.events.any(func(e): return e.type == "over"), "the session ends after %d s" % int(Skate.SESSION))
	ok(g.goal_list().size() == Skate.GOALS.size(), "with its goals listed")

	print("skate: %d failed" % fails)
	quit(1 if fails else 0)
