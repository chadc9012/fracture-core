extends SceneTree
## Street events (world/street_events.gd + street_events_view.gd; owner, Dec 3: "open world" → part 2). The rules on
## their own, then on Neon City's avenue: a mugging puts a thug and a cornered walker up the street with a beacon,
## downing him pays; a fight puts two crews at each other; someone collapsed needs you beside them; walking on lets it
## end; nothing starts on its own while you're wanted or driving.
##   godot --headless --path godot-world-fracture --script res://tests/world/street_events_test.gd
const Events := preload("res://scripts/world/street_events.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var failed := 0
func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	ok(Events.ORDER.size() == 5 and Events.ORDER.all(func(k: String) -> bool: return Events.KINDS.has(k)), "five kinds of street event")
	var rng := RandomNumberGenerator.new()
	var never_twice := true
	var last := ""
	for i in 50:
		var k := Events.pick(rng, last)
		never_twice = never_twice and k != last
		last = k
	ok(never_twice, "never the same kind twice running")
	var r := Events.Run.new("robbery")
	ok(r.foes_total == 3 and r.step(1.0, 1, false) == "" and r.step(1.0, 3, false) == "done", "a robbery's done when all three are down")
	var r2 := Events.Run.new("mugging")
	ok(r2.step(41.0, 0, false) == "failed", "too slow: the mugger gets away")
	var r3 := Events.Run.new("collapse")
	var t := 0.0
	var res := ""
	while res == "" and t < 10.0:
		res = r3.step(0.5, 0, true)
		t += 0.5
	ok(res == "done" and t <= Events.HELP_S + 0.5, "staying with someone who collapsed: done in %.1f s" % t)
	ok(r3.status().contains("SOMEONE NEEDS HELP"), "the status names it")

	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	var ev = st.street_events if st else null
	ok(ev != null, "the street runs street events")
	if ev == null:
		_done(kept)
		return
	st.controls.scripted = true
	for e in st.enemies.enemies.duplicate():
		st.enemies.remove(e)
	st.operator.position = Vector3(0, 0.18, -40.0)
	await frames(3)
	ev.next_in = 0.0
	await frames(5)
	ok(ev.run == null, "nothing starts on its own while a test holds the controls")
	# a mugging
	ok(ev.start("mugging"), "a mugging starts")
	await frames(3)
	ok(ev.foes.size() == 1 and String(ev.foes[0].type) == "thug" and ev.at.distance_to(st.operator.position) > 30.0, "a thug up the street (%.0f m)" % ev.at.distance_to(st.operator.position))
	ok(ev.victim != null and String(ev.victim.activity) == "cower", "and a walker cornered, down in a cower")
	ok(ev.hud.visible and ev.hud.text.contains("MUGGING"), "the status at the top: %s" % ev.hud.text)
	var nex0 := int(Gear.profile_load().get("nex", 0))
	ev.foes[0].target.hp = 0.0
	await frames(3)
	ok(ev.run.result == "done" and int(Gear.profile_load().nex) == nex0 + 180, "the mugger down: done, +180 Nex")
	ok(st.wanted_view.wanted.level == 0, "and no stars for it")
	for i in int(Events.KINDS.mugging.time) + 1:
		pass
	ev._clear_t = 0.01
	await frames(3)
	ok(ev.run == null and ev.foes.is_empty() and ev.props.is_empty() and not ev.hud.visible, "a few seconds on, the street's clear")
	# a fight: two crews on their own teams
	ev.start("fight")
	await frames(2)
	var teams := {}
	for e in ev.foes:
		teams[e.team] = true
	ok(ev.foes.size() == 4 and teams.size() == 2 and not teams.has(0), "a fight: two crews of two, on two sides")
	ok(st.enemies.hostile_near(ev.at, 10.0), "brawlers count as hostiles (shooting them is no crime)")
	for e in ev.foes:
		e.target.hp = 0.0
	await frames(3)
	ok(ev.run.result == "done", "all four down: fight's over")
	ev._clear_t = 0.01
	await frames(3)
	# someone collapsed: stand with them
	ev.start("collapse")
	await frames(2)
	st.operator.position = ev.at + Vector3(1.0, 0, 0)
	for i in 4000:
		await process_frame
		if ev.run.result != "":
			break
	ok(ev.run.result == "done", "standing with someone who collapsed: the paramedics come (+120)")
	ev._clear_t = 0.01
	await frames(3)
	# walking on: it ends without you
	ev.start("robbery")
	ev.run.left = 0.05
	for i in 200:
		await process_frame
		if ev.run.result != "":
			break
	ok(ev.run.result == "failed", "walk on and it ends without you")
	ev._clear_t = 0.01
	await frames(3)
	# a crash: two cars
	ev.start("crash")
	await frames(2)
	ok(ev.props.size() >= 2, "a crash: the beacon and the cars (%d)" % ev.props.size())
	ev._clear_t = 0.01
	await frames(3)
	# not while wanted
	st.controls.scripted = false
	st.wanted_view.wanted.start(2)
	ev.next_in = 0.0
	await frames(4)
	ok(ev.run == null, "nothing starts while you're wanted")
	st.wanted_view.wanted.level = 0
	st.controls.scripted = true
	_done(kept)

func _done(kept: Variant) -> void:
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Street events test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
