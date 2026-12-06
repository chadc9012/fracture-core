extends SceneTree
## The wanted level (world/wanted.gd + wanted_view.gd; owner, Dec 3: "open world" → a GTA wanted level). The rules on
## their own: crimes and the stars they give, who comes on foot, the escape, the bust, wasted; then on Neon City's avenue:
## shots in public draw a star and a cruiser, officers on foot come from two stars and fight, downing one climbs it, the
## practice range is no crime, a locked car's alarm is, and being downed while wanted bills the hospital and clears it.
##   godot --headless --path godot-world-fracture --script res://tests/world/wanted_test.gd
const Wanted := preload("res://scripts/world/wanted.gd")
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
	var w := Wanted.new()
	ok(w.crime("gunfire", false) == "" and w.level == 0, "an unseen crime gives nothing")
	ok(w.crime("gunfire").begins_with("WANTED") and w.level == 1 and w.stars_text() == "★☆☆☆☆", "shots in public: one star")
	ok(w.crime("reported") == "" and w.level == 1, "another one-star crime doesn't climb it")
	w.crime("hit_police")
	ok(w.level == 2, "shooting at the police: two stars")
	w.crime("hit_police")
	ok(w.level == 3, "and again: three")
	w.crime("down_police")
	ok(w.level == 4, "an officer down climbs it")
	for i in 5:
		w.crime("down_police")
	ok(w.level == 5, "five stars at most")
	ok(w.foot_squad() == { "police": 0, "swat": 4, "heavy": 2, "drone": 2 }, "five stars: SWAT, heavies and drones")
	var w2 := Wanted.new()
	w2.crime("down_police")
	ok(w2.level == 3 and w2.foot_squad().swat == 2, "an officer down from nothing: three stars, SWAT")
	ok(Wanted.new().foot_squad().police == 0, "no stars, nobody")
	var w3 := Wanted.new()
	w3.crime("gunfire")
	ok(w3.foot_squad().police == 0, "one star: the cruisers alone")
	var t := 0.0
	var got := ""
	while got == "" and t < 60.0:
		got = w3.step(0.5, false, false, false)
		t += 0.5
	ok(got == "escaped" and w3.level == 0, "out of sight long enough: escaped (%.0f s)" % t)
	var w4 := Wanted.new()
	w4.crime("gunfire")
	var b := ""
	for i in 10:
		b = w4.step(0.5, true, true, false)
		if b != "":
			break
	ok(b == "busted", "held still with a unit alongside: busted")
	var w5 := Wanted.new()
	w5.crime("down_police")
	ok(w5.wasted_bill(10000) == 250 + 150 * 3 and w5.level == 0, "wasted at three stars: a 700 Nex bill, the stars clear")
	ok(Wanted.new().wasted_bill(500) == 0, "wasted with no stars: no bill")
	var w6 := Wanted.new()
	w6.crime("down_police")
	ok(w6.wasted_bill(100) == 100, "the bill never takes more than you hold")

	# ---- on Neon City's avenue
	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	var wv = st.wanted_view if st else null
	ok(wv != null and st.life.heat == wv.wanted, "the street has a wanted level, and it is the racing police's heat")
	if wv == null:
		_done(kept)
		return
	st.controls.scripted = true
	# clear the block's troopers out of the way, so shots here are shots in public
	for e in st.enemies.enemies.duplicate():
		st.enemies.remove(e)
	st.operator.position = Vector3(0, 0.18, -40.0)
	await frames(3)
	var near_walker := false
	for wk in st.civilians.walkers:
		if wk.mover.visible:
			wk.mover.position = st.operator.position + Vector3(4, 0, 2)
			near_walker = true
			break
	ok(near_walker, "a walker close by to see it")
	st.gunplay.shots_fired += 1
	await frames(3)
	ok(wv.wanted.level == 1, "a shot in public with people about: one star (%d)" % wv.wanted.level)
	await frames(6)
	ok(st.life.units.size() >= 1, "a cruiser comes")
	ok(st.range_spots.size() == 2, "the practice range is marked (shooting there is no crime)")
	wv.wanted.crime("hit_police")
	await frames(4)
	var officers := 0
	for i in 40:
		await process_frame
		officers = wv.squad.size()
		if officers >= 2:
			break
	ok(wv.wanted.level == 2 and officers >= 2, "two stars: officers on foot come (%d)" % officers)
	var sq: Dictionary = wv.squad[0]
	ok(String(sq.e.type) == "police" and sq.e.stays_down and sq.e.mover.position.distance_to(st.operator.position) > 30.0, "Nexus PD officers, arriving from down the street")
	ok(wv.officer_sees(sq.e.mover.position), "an officer on foot counts as eyes on you")
	# down one: the stars climb
	st.enemies.bot_down.emit(sq.e, 1, true)
	await frames(2)
	ok(wv.wanted.level == 3, "an officer down: three stars (%d)" % wv.wanted.level)
	for i in 60:
		await process_frame
		if wv.squad.any(func(s: Dictionary) -> bool: return s.kind == "swat"):
			break
	ok(wv.squad.any(func(s: Dictionary) -> bool: return s.kind == "swat"), "three stars: SWAT")
	# wasted
	var p := Gear.profile_load()
	p.nex = 5000
	Gear.profile_save(p)
	st.enemies.operator_down.emit()
	await frames(3)
	ok(wv.wanted.level == 0 and int(Gear.profile_load().nex) == 5000 - (250 + 150 * 3), "wasted: the hospital bills %d and the stars clear" % (250 + 150 * 3))
	for i in 20:
		await process_frame
	ok(wv.squad.is_empty() and st.life.units.is_empty(), "and the police stand down")
	# a locked car's alarm in front of people
	var locked: Node3D = null
	for pc in st.parked:
		if is_instance_valid(pc) and pc.visible and bool(pc.get_meta("locked", false)):
			locked = pc
			break
	if locked:
		wv._last.clear()
		st.operator.position = locked.global_position + Vector3(2.5, 0, 0)
		for wk in st.civilians.walkers:
			if wk.mover.visible:
				wk.mover.position = locked.global_position + Vector3(-3, 0, 3)
				break
		await frames(3)
		st.controls._enter = true
		await frames(4)
		ok(wv.wanted.level == 1 and wv.wanted.crimes_log.any(func(c: Array) -> bool: return c[0] == "steal_car"), "a locked car broken into in front of people: its alarm, and a star")
	else:
		ok(false, "a locked car on the avenue")
	_done(kept)

func _done(kept: Variant) -> void:
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Wanted test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
