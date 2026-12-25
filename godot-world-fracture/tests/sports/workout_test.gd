extends SceneTree
## The gym (workout_game.gd, operator_skills.gd): the three workouts score a good session high and a poor one low, the
## skills grow with shrinking gains and a daily cap, and they reach the sprint and the melee.

const Workout := preload("res://scripts/sports/workout_game.gd")
const Skills := preload("res://scripts/sports/operator_skills.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func run_treadmill(good: bool) -> float:
	var g = Workout.new("treadmill", 3)
	var dt := 1.0 / 30.0
	while not g.done:
		var hold: bool = g.speed < g.target if good else (int(g.t) % 7 < 2)
		g.tick(dt, { "press": hold })
	return g.score

func run_bench(good: bool) -> Array:
	var g = Workout.new("bench", 3)
	var dt := 1.0 / 60.0
	var press := false
	var steps := 0
	while not g.done and steps < 60 * 120:
		steps += 1
		var want: bool = absf(g.ring - 1.0) < 0.05 if good else (steps % 50 == 0)
		g.tick(dt, { "press": want and not press })
		press = want and not press
	return [g.score, g.reps, g.misses]

func run_bag(good: bool) -> Array:
	var g = Workout.new("bag", 5)
	var dt := 1.0 / 60.0
	var steps := 0
	var cool := 0
	while not g.done:
		steps += 1
		var inp := {}
		cool -= 1
		if cool <= 0 and (good or steps % 40 == 0):
			var p: String = g.call if good else ["jab", "cross", "hook"][steps % 3]
			if good and g.call_t > Workout.WINDOW * 0.75:
				p = ""
			if p != "":
				inp[p] = true
				cool = 2
		g.tick(dt, inp)
	return [g.score, g.best]

func _initialize() -> void:
	var good := run_treadmill(true)
	var bad := run_treadmill(false)
	ok(good > 0.75 and bad < 0.4, "treadmill: keeping to the pace scores high (%.2f), wandering low (%.2f)" % [good, bad])
	var g = Workout.new("treadmill")
	ok(g.pace_at(12.0) != g.pace_at(17.0), "the belt runs intervals")
	var bg: Array = run_bench(true)
	var bb: Array = run_bench(false)
	ok(bg[1] == Workout.REPS and bg[0] > 0.8, "bench: pressing on the green finishes the set (%d reps, %.2f)" % [bg[1], bg[0]])
	ok(bb[2] == Workout.MISSES and bb[0] < 0.4, "bench: mistimed presses fail the set (%d misses, %.2f)" % [bb[2], bb[0]])
	var kg: Array = run_bag(true)
	var kb: Array = run_bag(false)
	ok(kg[0] > 0.7 and kg[1] >= 10, "bag: hitting the calls scores high with a long combo (%.2f, best %d)" % [kg[0], kg[1]])
	ok(kb[0] < 0.4, "bag: wild punches score low (%.2f)" % kb[0])
	# the skills
	Skills.reset(true)
	ok(Skills.level("stamina") == 0.0 and Skills.sprint_mult() == 1.0, "a new operator starts untrained")
	var g1 := Skills.train("stamina", 1.0, "2026-12-25")
	var g2 := Skills.train("stamina", 1.0, "2026-12-25")
	var g3 := Skills.train("stamina", 1.0, "2026-12-25")
	ok(g1 > 5.0 and g1 + g2 + g3 <= Skills.DAY_CAP + 0.001, "a day's training is capped (%.1f + %.1f + %.1f)" % [g1, g2, g3])
	var next := Skills.train("stamina", 1.0, "2026-12-26")
	ok(next > 0.0, "the next day it grows again (+%.1f)" % next)
	for d in 40:
		Skills.train("stamina", 1.0, "2027-01-%02d" % (d % 28 + 1) + str(d))
	ok(Skills.level("stamina") <= 100.0 and Skills.level("stamina") > 60.0, "trained for weeks it nears the top (%.0f)" % Skills.level("stamina"))
	ok(Skills.sprint_mult() > 1.03 and Skills.sprint_mult() <= 1.06, "stamina lifts the sprint (x%.3f)" % Skills.sprint_mult())
	Skills.train("strength", 1.0, "2026-12-25")
	ok(Skills.melee_mult() > 1.0, "strength lifts the melee (x%.3f)" % Skills.melee_mult())
	Skills.reset()
	ok(Skills.level("stamina") > 60.0, "the skills are saved")
	var ab = preload("res://scripts/combat/abilities.gd").new()
	ok(absf(ab.melee_mult() - Skills.melee_mult()) < 0.001, "the abilities' melee carries the strength")
	Skills.reset(true)
	print("workout_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
