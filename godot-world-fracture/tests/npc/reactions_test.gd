extends SceneTree
## People react out loud (scripts/npc/reactions.gd, civilians.gd react / bump / danger, npc_street.gd react / bump):
## STRONG swears and CLEAN doesn't; each tone and kind has its lines; a named person always has the same two; walkers
## near gunfire run and shout, a crash stops them to stare, a car on the walk gets yelled at, a bump gets a word and the
## second bump an angry one. Run: godot --headless --path . --script res://tests/npc/reactions_test.gd

const R := preload("res://scripts/npc/reactions.gd")
const Civilians := preload("res://scripts/city/civilians.gd")
const Settings := preload("res://scripts/front/settings_store.gd")

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok:
		fails += 1

func _init() -> void:
	# the pools
	var strong_swears := 0
	var strong_n := 0
	var clean_dirty: Array = []
	for kind in R.STREET:
		for t in R.STREET[kind][0]:
			strong_n += 1
			if R.swears(String(t)):
				strong_swears += 1
		for t in R.STREET[kind][1]:
			if R.swears(String(t)):
				clean_dirty.append(t)
	for tone in R.NAMED:
		for kind in R.NAMED[tone]:
			check("%s %s: four lines each way" % [tone, kind], (R.NAMED[tone][kind][0] as Array).size() == 4 and (R.NAMED[tone][kind][1] as Array).size() == 4)
			for t in R.NAMED[tone][kind][1]:
				if R.swears(String(t)):
					clean_dirty.append(t)
	check("STRONG swears in most street lines (%d of %d)" % [strong_swears, strong_n], strong_swears * 2 > strong_n)
	check("CLEAN never swears %s" % str(clean_dirty), clean_dirty.is_empty())
	for kind in R.KINDS:
		check("the street has %s lines" % kind, R.street_pool(kind, true).size() >= 4 and R.street_pool(kind, false).size() >= 4)
	check("tones", R.tone_of("gruff") == "hard" and R.tone_of("nervous") == "soft" and R.tone_of("chatty") == "bright" and R.tone_of("warm", true) == "law")
	var a := R.own_lines("rosa", "soft", "gunfire")
	check("a person has two different lines", a.size() == 2 and a[0] != a[1])
	check("and always the same two", R.own_lines("rosa", "soft", "gunfire") == a)
	check("a crash and a blast are the same shock", R.named_kind("crash") == "shock" and R.named_kind("explosion") == "shock")
	check("the language setting: STRONG by default", R.strong())

	# the walkers
	var root := Node3D.new()
	get_root().add_child(root)
	var op := CharacterBody3D.new()
	root.add_child(op)
	op.position = Vector3(11.5, 0.18, 0)
	var c := Civilians.new()
	root.add_child(c)
	var boxes: Array[AABB] = []
	c.setup(op, boxes, Rect2(-40, -120, 80, 240), func(_x: float, _z: float) -> float: return 0.18, -100.0, 100.0, 8, 3)
	await process_frame
	for i in 10:
		c.step(0.05)
	# four of them on this block of the walk
	for i in 4:
		c.walkers[i].mover.position = Vector3(11.5 * (1.0 if i % 2 == 0 else -1.0), 0.18, -6.0 + i * 4.0)
	c.react("gunfire", Vector3(11.5, 0, 0))
	var scared := 0
	for w in c.walkers:
		if w.scare > 0.0:
			scared += 1
	check("gunfire sends the near ones running (%d)" % scared, scared >= 2)
	for i in 60:
		c.step(0.05)
	var shot_lines := c.said.filter(func(e: Array) -> bool: return e[0] == "gunfire")
	check("and some of them shout about it (%d)" % shot_lines.size(), shot_lines.size() >= 1 and shot_lines.size() <= 3)
	check("in STRONG they swear", shot_lines.any(func(e: Array) -> bool: return R.swears(String(e[1]))))
	# a crash stops the calm ones to stare
	for w in c.walkers:
		w.scare = 0.0
		w.say_cool = 0.0
		w.pause = 0.0
	var w0: Variant = c.walkers[0]
	c.react("crash", w0.mover.position + Vector3(-6, 0, 2))
	check("a crash stops them to stare", w0.stare_t > 0.0 and w0.pause > 0.0)
	# a car on the walk
	c.said.clear()
	var w1: Variant = c.walkers[1]
	for w in c.walkers:
		w.say_cool = 0.0
		w.say_in = -1.0
	w1.swerve = 0.0
	c.danger(w1.mover.position + Vector3(0, 0, -6), Vector3(0, 0, 14))
	for i in 20:
		c.step(0.05)
	check("a near miss gets yelled at", c.said.any(func(e: Array) -> bool: return e[0] == "near_miss"))
	# bumps
	c.said.clear()
	var w2: Variant = c.walkers[2]
	w2.say_cool = 0.0
	c.bump(w2, Vector3(0.3, 0, 0), 2.0)
	for i in 10:
		c.step(0.05)
	w2.say_cool = 0.0
	w2.bump_cool = 0.0
	c.bump(w2, Vector3(0.3, 0, 0), 2.0)
	for i in 10:
		c.step(0.05)
	var kinds := c.said.map(func(e: Array) -> String: return String(e[0]))
	check("a bump, then the angry second one %s" % str(kinds), kinds == ["bump", "bump_again"])
	# CLEAN
	Settings.set_value("language", "clean")
	c.said.clear()
	for w in c.walkers:
		w.say_cool = 0.0
		w.say_in = -1.0
	c.react("gunfire", Vector3(11.5, 0, 0), 8)
	for i in 60:
		c.step(0.05)
	check("CLEAN: the same reactions without the swearing (%d said)" % c.said.size(), not c.said.is_empty() and not c.said.any(func(e: Array) -> bool: return R.swears(String(e[1]))))
	Settings.set_value("language", "strong")
	# voiced: the street voices have their lines once tools/make_voices.py has run
	var Lines := preload("res://scripts/cinema/lines.gd")
	check("the street's lines are voiced", Lines.find("CIVILIAN F1", String(R.STREET.gunfire[0][0])) != "" and Lines.find("CIVILIAN M2", String(R.STREET.bump[1][2])) != "")
	print("reactions test: %d failed" % fails)
	quit(1 if fails > 0 else 0)
