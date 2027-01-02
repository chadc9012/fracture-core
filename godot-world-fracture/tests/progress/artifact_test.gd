extends SceneTree
## The season artifact (owner, Jan 1 20:18 "next"): points from season ranks, columns that open, perks that reach the
## feats, power past the last point.
const A = preload("res://scripts/progress/artifact.gd")
const Season = preload("res://scripts/progress/season.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _at(rank: int) -> Dictionary:
	var p := {}
	Season.state(p).xp = rank * Season.XP_PER_RANK
	return p

func _init() -> void:
	var cols := {}
	for id in A.PERKS:
		cols[int(A.PERKS[id].col)] = int(cols.get(int(A.PERKS[id].col), 0)) + 1
	ok(A.PERKS.size() == 25 and cols.values().all(func(n): return n == 5), "five columns of five")
	ok(A.points(_at(3)) == 0 and A.points(_at(4)) == 1 and A.points(_at(48)) == 12 and A.points(_at(100)) == 12, "a point every 4 ranks, twelve at most")
	ok(A.power_bonus(_at(48)) == 0 and A.power_bonus(_at(53)) == 5 and A.power_bonus(_at(100)) == 20, "power past rank 48, +20 at most")
	var p := _at(40)
	ok(A.pick(p, "rifle_tuning") == "" and A.pick(p, "long_eye") != "", "column 2 shut after one pick")
	ok(A.pick(p, "close_work") == "" and A.pick(p, "long_eye") == "", "two picks open column 2")
	ok(A.pick(p, "spark_plug") != "", "column 3 needs four before it")
	A.pick(p, "blade_sync")
	ok(A.pick(p, "spark_plug") == "" and A.pick(p, "iron_fist") == "", "four open column 3")
	A.unpick(p, "rifle_tuning")
	ok(not A.picks(p).has("spark_plug") and not A.picks(p).has("iron_fist") and A.picks(p).has("close_work"), "taking one back drops what it held open %s" % [A.picks(p)])
	A.reset(p)
	ok(A.picks(p).is_empty(), "reset clears the Lens")
	var full := _at(48)
	for id in ["rifle_tuning", "close_work", "long_eye", "blade_sync", "spark_plug", "iron_fist", "hard_shell", "second_step", "lens_momentum"]:
		A.pick(full, id)
	ok(A.picks(full).size() == 9, "nine picks down the columns (%s)" % [A.picks(full)])
	ok(A.pick(full, "nope") != "" and A.pick(_at(0), "rifle_tuning") != "", "no points, no pick")
	var f := { "melee": 1.0 }
	A.apply(f, full)
	ok(is_equal_approx(float(f.frame_damage.AUTO), 1.1) and is_equal_approx(float(f.frame_damage.GLAIVE), 1.15) and is_equal_approx(float(f.melee), 1.2)
		and is_equal_approx(float(f.taken), 0.92) and int(f.dodge) == 1 and (f.set_perks as Array).has("momentum"), "the picks reach the feats %s" % f)
	# a gun loaded under the Lens
	var gp = load("res://scripts/combat/gunplay.gd").new()
	gp.feats = { "frame_reload": { "SIDEARM": 0.75 } }
	gp.set_loadout([{ "id": "hc", "name": "Brass Verdict", "frame": "SIDEARM", "cls": "handcannon", "slot": "primary", "mult": 1.0, "rarity": "common" }])
	ok(is_equal_approx(gp.guns[0].reload_bonus, 0.75), "Quick Cylinder: a hand cannon reloads 25% faster")
	gp.free()
	print("artifact: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
