extends SceneTree
## Bosses that learn the player (scripts/combat/player_habits.gd + boss.gd "it learns you"; owner list Dec 5): nothing is
## concluded before MIN_SECONDS; camping, brawling, a favoured dodge side, jumping, parrying and a favourite weapon are each
## noticed, announced once, and countered; a changed habit is forgotten.
##   godot --headless --path godot-world-fracture --script res://tests/combat/boss_learning_test.gd
const Boss := preload("res://scripts/combat/boss.gd")
const H := preload("res://scripts/combat/player_habits.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

## watch a fight: `secs` of the operator at `dist`, `covered` or not
func watch(b: Boss, secs: float, dist: float, covered := false) -> void:
	var t := 0.0
	while t < secs:
		b.observe(0.1, dist, covered)
		b.tick(0.1, dist)
		t += 0.1

func attacks_of(b: Boss, secs: float, dist: float) -> Array:
	var got := []
	var t := 0.0
	while t < secs:
		b.observe(0.1, dist, false)
		b.tick(0.1, dist)
		for e in b.drain():
			if e.kind == "attack":
				got.append(String(e.attack))
		t += 0.1
	return got

func _init() -> void:
	var h := H.new()
	h.observe(5.0, 40.0, true)
	ok(h.counters(10.0).is_empty(), "nothing concluded after 5 s")
	h.observe(5.0, 40.0, true)
	ok(h.counters(10.0).has("camper"), "10 s at 40 m behind cover is a camper")
	var br := H.new()
	br.observe(12.0, 3.0, false)
	ok(br.counters(10.0).has("brawler") and not br.counters(10.0).has("camper"), "12 s in its face is a brawler")
	var sd := H.new()
	sd.observe(10.0, 8.0, false)
	for i in 2:
		sd.note_dodge(1)
	ok(sd.favoured_side() == 0, "two dodges are not yet a habit")
	for i in 2:
		sd.note_dodge(1)
	ok(sd.favoured_side() == 1 and sd.counters(10.0).has("side"), "four dodges to the right: the right is a habit")
	sd.note_dodge(-1)
	sd.note_dodge(-1)
	sd.note_dodge(-1)
	ok(sd.favoured_side() == 0, "evenly split: no habit")
	# a changed habit is forgotten
	var cm := H.new()
	cm.observe(10.0, 40.0, false)
	ok(cm.counters(10.0).has("camper"), "camping seen")
	cm.observe(400.0, 3.0, false)
	ok(not cm.counters(10.0).has("camper") and cm.counters(10.0).has("brawler"), "400 s in its face and the camper is forgotten")

	# the boss: a camper is closed on with ranged-or-gap attacks, announced once
	var b := Boss.new("rift-hound")
	var rng := float(b.def.range)
	var told := 0
	var attacks := []
	var t := 0.0
	while t < 40.0:
		b.observe(0.1, rng * 3.0, true)
		b.tick(0.1, rng * 3.0 if t < 12.0 else 3.0)
		for e in b.drain():
			if e.kind == "adapt" and e.counter == "camper":
				told += 1
			if e.kind == "attack" and t > 14.0:
				attacks.append(String(e.attack))
		t += 0.1
	ok(told == 1, "the boss says it noticed the camping exactly once (%d)" % told)
	ok(b.counters.has("camper"), "camper counter active")
	# a jumper meets non-jumpable attacks
	var j := Boss.new("rift-hound")
	j.def = j.def.duplicate(true)
	j.def.attacks = ["SWEEP", "SLAM", "LUNGE"]
	j.observe(10.0, 6.0, false)
	for i in 4:
		j.note_jump()
	j.tick(5.1, 6.0)
	j.drain()
	ok(j.counters.has("jumper"), "jumping noticed")
	ok(j._choose("SWEEP") == "LUNGE" and j._choose("SLAM") == "LUNGE" and j._choose("LUNGE") == "LUNGE", "jumpable attacks swapped for one a jump does not clear")
	# a brawler eats wide strikes
	var w := Boss.new("rift-hound")
	w.def = w.def.duplicate(true)
	w.def.attacks = ["LUNGE", "SLAM", "SWEEP"]
	w.observe(12.0, 1.0, false)
	w.tick(5.1, 1.0)
	w.drain()
	ok(w._choose("LUNGE") == "SLAM", "a brawler gets the wide attacks (%s)" % w._choose("LUNGE"))
	# a parrier meets a feint, every other parryable attack
	var p := Boss.new("rift-hound")
	p.def = p.def.duplicate(true)
	p.def.attacks = ["LUNGE"]
	p.observe(20.0, 5.0, false)
	for i in 3:
		p.habits.note_parry()
	p.tick(5.1, 5.0)
	p.drain()
	ok(p.counters.has("parrier"), "parrying noticed")
	var feints := 0
	var teles := 0
	var secs: Array[float] = []
	for k in 400:
		p.observe(0.1, 3.0, false)
		p.tick(0.1, 3.0)
		for e in p.drain():
			if e.kind == "telegraph":
				teles += 1
				if bool(e.feint):
					feints += 1
				secs.append(float(e.seconds))
	ok(teles >= 4 and feints >= 1 and feints <= (teles + 1) / 2, "feints on every other parryable attack (%d of %d)" % [feints, teles])
	# the dodge side is led
	var l := Boss.new("rift-hound")
	l.observe(10.0, 8.0, false)
	for i in 5:
		l.note_dodge(-1)
	l.tick(5.1, 8.0)
	l.drain()
	var lead := 0
	for k in 120:
		l.tick(0.1, 2.0)
		for e in l.drain():
			if e.kind == "telegraph":
				lead = int(e.lead)
	ok(lead == -1, "telegraphs carry the learned dodge side (%d)" % lead)
	# the favourite weapon is resisted, others are not
	var r := Boss.new("rift-hound")
	r.observe(10.0, 6.0, false)
	for i in 10:
		r.hit(10.0, "BALLISTIC")
	r.hit(10.0, "MELEE")
	r.tick(5.1, 6.0)
	r.drain()
	ok(r.counters.has("weapon") and r.resist_mult("BALLISTIC") < 0.95 and r.resist_mult("BALLISTIC") >= 1.0 - Boss.RESIST_MAX, "the favourite weapon is resisted (%.2f)" % r.resist_mult("BALLISTIC"))
	ok(r.resist_mult("MELEE") == 1.0, "other weapons are not")
	# intensity: the last phase no longer slows down
	ok(float(Boss.PHASES[2].cooldown) < 1.0 and float(Boss.PHASES[1].cooldown) < float(Boss.PHASES[0].cooldown), "phases recover faster as they escalate")
	print("boss learning test: %d failed" % fails)
	quit(fails)
