extends SceneTree
## Water racing rules (scripts/sports/boat_race_game.gd): the buoy course, the countdown, how a boat handles, gates
## counted and missed, buoys and wakes, laps and the finish, and whole races on the AI that every boat completes.
##   godot --headless --path godot-world-fracture -s tests/sports/boat_race_test.gd

const Race := preload("res://scripts/sports/boat_race_game.gd")

var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func run(g, secs: float, inp := {}) -> void:
	for i in int(secs * 60.0):
		g.tick(1.0 / 60.0, inp)

func _init() -> void:
	# the course
	var g = Race.new(1)
	ok(g.gates.size() == Race.GATES, "a course of %d buoy gates" % Race.GATES)
	var close := INF
	for i in Race.GATES:
		close = minf(close, (g.gates[i].at as Vector2).distance_to(g.gates[(i + 1) % Race.GATES].at))
	ok(close > 40.0, "the gates stand well apart (closest %.0f m)" % close)
	var bb: Array = g.buoys(3)
	ok(absf((bb[0] as Vector2).distance_to(bb[1]) - Race.GATE_W) < 0.01, "each gate is two buoys %.0f m apart" % Race.GATE_W)
	ok(g.boats.size() == 6 and g.boats.all(func(b): return int(b.gate) == 1 and int(b.lap) == 0), "six boats on the grid, the start gate behind them")
	var g0: Dictionary = g.gates[0]
	ok(g.boats.all(func(b): return ((b.pos as Vector2) - (g0.at as Vector2)).dot(g0.dir) < 0.0), "the grid sits behind the start line")

	# the countdown: nobody moves until GO
	var calls: Array = []
	var p0: Vector2 = g.boats[0].pos
	var still := true
	for i in int(3.2 * 60):
		g.tick(1.0 / 60.0, { "throttle": 1.0 })
		if g.phase == "count":
			still = still and g.boats[0].pos == p0
		for e in g.events:
			if e.type == "call":
				calls.append(e.text)
		g.events.clear()
	ok(calls == ["3", "2", "1", "GO!"], "the countdown calls 3, 2, 1, GO! (%s)" % [calls])
	ok(g.phase == "race" and still, "nobody moves before GO; then the race is on")

	# handling: full throttle runs up toward the top speed; the helm turns the bow to the right with steer > 0
	var h = Race.new(2)
	h.phase = "race"
	h.clock = 0.0
	for b in h.boats:
		b.pos = Vector2(0, -400)       # (far off the course's buoys, the others parked out of the way)
	h.boats[0].pos = Vector2(0, 0)
	for k in range(1, 6):
		h.boats[k].pos = Vector2(-120 + k * 5, 40)
		h.boats[k].skill = 0.0
	h.boats[0].head = 0.0
	h.boats[0].track = 0.0
	var b0: Dictionary = h.boats[0]
	for i in 600:
		h._drive(0, b0, { "throttle": 1.0, "steer": 0.0 }, 1.0 / 60.0)
	ok(float(b0.speed) > Race.CRAFT.speedboat.vmax * 0.85, "ten seconds of throttle: near the top speed (%.1f m/s)" % b0.speed)
	var head0 := float(b0.head)
	for i in 30:
		h._drive(0, b0, { "throttle": 1.0, "steer": 1.0 }, 1.0 / 60.0)
	ok(float(b0.head) > head0 + 0.2, "steer right turns the bow round to the right")
	ok(absf(wrapf(float(b0.track) - float(b0.head), -PI, PI)) > 0.02, "and at speed the hull's track lags the bow (it slides)")
	var slow := Race.new(2)
	var sb: Dictionary = slow.boats[0]
	sb.speed = 0.0
	var sh := float(sb.head)
	slow.phase = "race"
	for i in 30:
		slow._drive(0, sb, { "throttle": 0.0, "steer": 1.0 }, 1.0 / 60.0)
	ok(absf(float(sb.head) - sh) < 0.2, "a boat at a standstill hardly turns")

	# gates: through between the buoys counts it (and fills boost); outside is a miss that counts nothing
	var t = Race.new(3)
	t.phase = "race"
	var gt: Dictionary = t.gates[1]
	var tb: Dictionary = t.boats[0]
	tb.pos = (gt.at as Vector2) - (gt.dir as Vector2) * 1.0
	t._gate(0, tb, (gt.at as Vector2) - (gt.dir as Vector2) * 3.0)
	tb.pos = (gt.at as Vector2) + (gt.dir as Vector2) * 1.0
	t._gate(0, tb, (gt.at as Vector2) - (gt.dir as Vector2) * 1.0)
	ok(int(tb.gate) == 2 and float(tb.boost) > 0.2, "through gate 1 between its buoys: on to gate 2, boost filling")
	var gm: Dictionary = t.gates[2]
	var side: Vector2 = (gm.at as Vector2) + (gm.n as Vector2) * (float(gm.half) + 6.0)
	tb.pos = side + (gm.dir as Vector2) * 1.0
	t._gate(0, tb, side - (gm.dir as Vector2) * 1.0)
	ok(int(tb.gate) == 2 and tb.missed, "round the outside of gate 2: MISSED, it still waits to be run")
	tb.pos = (gm.at as Vector2) + (gm.dir as Vector2) * 1.0
	t._gate(0, tb, (gm.at as Vector2) - (gm.dir as Vector2) * 1.0)
	ok(int(tb.gate) == 3 and not tb.missed, "come back through it and the race goes on")

	# a buoy struck kills the speed
	var u = Race.new(4)
	u.phase = "race"
	var ub: Dictionary = u.boats[0]
	ub.pos = (u.buoys(4)[0] as Vector2) + Vector2(0.5, 0)
	ub.speed = 20.0
	u._contacts()
	ok(float(ub.speed) < 10.0 and (ub.pos as Vector2).distance_to(u.buoys(4)[0]) >= Race.BUOY_R + Race.HULL_R, "a buoy hit at speed: thrown clear and the speed halved")
	ok(u.events.any(func(e): return e.type == "buoy"), "with a buoy event for the splash")

	# a whole race on the AI (you on the rivals' helm too): every boat runs its laps and gets home
	var w = Race.new(7)
	var done_at := -1.0
	for i in int(420 * 30):
		w.tick(1.0 / 30.0, w.ai(0))
		w.events.clear()
		if w.boats.all(func(b): return b.done):
			done_at = w.clock
			break
	ok(done_at > 0.0, "every boat finishes %d laps (all home at %.0f s)" % [Race.LAPS, done_at])
	var lap_len := 0.0
	for i in Race.GATES:
		lap_len += (w.gates[i].at as Vector2).distance_to(w.gates[(i + 1) % Race.GATES].at)
	var best := INF
	for b in w.boats:
		best = minf(best, float(b.time))
	ok(best > lap_len * Race.LAPS / Race.CRAFT.speedboat.vmax / Race.BOOST_X, "no boat beats what its top speed allows (%.0f s for %.0f m)" % [best, lap_len * Race.LAPS])
	var places: Array = w.boats.map(func(b): return int(b.place))
	places.sort()
	ok(places == [1, 2, 3, 4, 5, 6], "the places are 1 to 6")
	var order: Array = w.standings()
	var times_ok := true
	for i in range(1, order.size()):
		times_ok = times_ok and float(w.boats[order[i - 1]].time) <= float(w.boats[order[i]].time)
	ok(times_ok, "and they run in finishing order")
	ok(w.phase == "over", "your finish ends the race")

	# more races, other draws of the rivals: none leaves a boat out on the water
	var all_home := true
	for sd in [13, 23, 31]:
		var r2 = Race.new(sd)
		for i in int(260 * 30):
			r2.tick(1.0 / 30.0, r2.ai(0))
			r2.events.clear()
			if r2.boats.all(func(b): return b.done):
				break
		all_home = all_home and r2.boats.all(func(b): return b.done)
	ok(all_home, "three more races: every boat gets home in each")

	# a lazy player: no throttle, the rivals pull away and lead
	var l = Race.new(8)
	run(l, 3.0 + 20.0, { "throttle": 0.0 })
	ok(int(l.boats[0].place) == 6, "sit at the start and you are last")

	print("boat race: %d failed" % fails)
	quit(1 if fails else 0)
