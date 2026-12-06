extends SceneTree
## The turf war (world/turf_war.gd + turf_war_view.gd; owner, Dec 3: "open world" → part 4). The rules on their own:
## six districts a city, the war moving on in real time along its fronts, districts changing hands, your side by your
## faction or crew, a won battle paying and growing your standing or your crew's turf; then on Neon City's avenue: the
## banners, the district call-out, a battle in a contested district with your side beside you, the winner taking it.
##   godot --headless --path godot-world-fracture --script res://tests/world/turf_war_test.gd
const War := preload("res://scripts/world/turf_war.gd")
const Life := preload("res://scripts/progress/life.gd")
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
	var p := { "nex": 0 }
	var t0 := 1_800_000_000
	var w := War.state(p, "neon", t0)
	ok(w.districts.size() == 6 and War.owner_of(p, "neon", "The Slums") == "free", "six districts in Neon City, held from the start")
	var span := Vector2(-900, 900)
	ok(War.district_at("neon", span, -899.0) == "The Slums" and War.district_at("neon", span, 899.0) == "Transit Hub", "the street runs from the Slums to the Transit Hub")
	ok(War.tick(p, "neon", t0 + 60).is_empty(), "nothing moves inside ten minutes")
	var lines := War.tick(p, "neon", t0 + War.TICK_S * 3)
	ok(lines.size() == 3, "three ticks later: three moves (%s)" % str(lines))
	var contested := 0
	for k in w.districts:
		if bool(w.districts[k].contested):
			contested += 1
	ok(contested >= 1, "a district under attack is contested")
	var flipped := false
	var t := t0 + War.TICK_S * 3
	for i in 30:
		t += War.TICK_S * 12
		for l in War.tick(p, "neon", t):
			flipped = flipped or String(l).contains(" took ")
	ok(flipped, "given time, districts change hands")
	ok(War.tick(p, "neon", t + War.TICK_S * 1000).size() <= War.MAX_TICKS, "a long absence catches up at most twelve moves")
	# sides
	ok(War.side_of({}) == "", "no faction, no crew: no side")
	var q := { "nex": 0 }
	Life.state(q).faction = { "id": "fdi", "standing": 0 }
	ok(War.side_of(q) == "fdi", "a faction member fights for the faction")
	var r := War.settle(q, "neon", "Market Grid", "fdi")
	ok(int(r.nex) == War.WIN_NEX and int(Life.state(q).faction.standing) == War.WIN_STANDING and War.owner_of(q, "neon", "Market Grid") == "fdi", "your side wins: paid, standing up, the district is theirs")
	var c := { "nex": 0 }
	Life.state(c).crew = { "name": "Neon Jackals", "members": 3, "turf": [], "since": 0, "patrol": 0 }
	ok(War.side_of(c) == "crew", "a crew boss fights for the crew")
	War.settle(c, "neon", "Industrial", "crew")
	ok("Industrial" in (Life.state(c).crew.turf as Array) and War.owner_of(c, "neon", "Industrial") == "crew", "the crew takes it by force: it's crew turf now")
	ok(int(War.settle(c, "neon", "Industrial", "fdi").nex) == 0, "the other side wins: nothing for you")

	# ---- on Neon City's avenue
	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	var pr := Gear.profile_load()
	pr.erase("turf_war")
	Life.state(pr).faction = { "id": "fdi", "standing": 0, "since": 0, "stipend_day": -1 }
	pr.nex = 1000
	Gear.profile_save(pr)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	var tw = st.turf_war if st else null
	ok(tw != null and tw.banners.size() == 6, "the street flies a banner pair at each district")
	if tw == null:
		_done(kept)
		return
	st.controls.scripted = true
	for e in st.enemies.enemies.duplicate():
		st.enemies.remove(e)
	await frames(3)
	ok(tw.here != "" and tw.news.any(func(l: String) -> bool: return l.contains("held by")), "walking in says whose district it is (%s)" % tw.here)
	# a battle where we stand: FDI (yours) attacking whoever holds it
	var dname: String = tw.here
	var p2 := Gear.profile_load()
	var dd: Dictionary = War.state(p2, "neon").districts[dname]
	if String(dd.owner) == "fdi":
		dd.owner = "ascendancy"
	dd.contested = true
	dd.attacker = "fdi"
	Gear.profile_save(p2)
	ok(tw.start_battle(dname), "a contested district: the battle's on")
	await frames(3)
	var allies := 0
	var foes := 0
	for e in tw.battle.sides.fdi.units:
		if e.team == st.enemies.operator_team:
			allies += 1
	var owner_side := String(dd.owner)
	for e in tw.battle.sides[owner_side].units:
		if e.team != st.enemies.operator_team:
			foes += 1
	ok(allies == 3 and foes == 3, "your faction's squad beside you (%d), the holders against you (%d)" % [allies, foes])
	ok(tw.hud.visible and tw.hud.text.contains("TURF WAR"), "the battle's count at the top: %s" % tw.hud.text)
	var nex0 := int(Gear.profile_load().nex)
	for i in 6000:
		for e in tw.battle.sides[owner_side].units:
			e.target.hp = 0.0
		await process_frame
		if String(tw.battle.get("over", "")) != "":
			break
	ok(String(tw.battle.get("over", "")) == "fdi" and War.owner_of(Gear.profile_load(), "neon", dname) == "fdi", "the holders all down: FDI takes %s" % dname)
	ok(int(Gear.profile_load().nex) == nex0 + War.WIN_NEX, "and your side's win pays")
	var b: Dictionary = tw.banners.filter(func(x: Dictionary) -> bool: return String(x.dname) == dname)[0]
	ok(((b.mats[0][1]) as Label3D).text.contains("FDI"), "the banners change to the new holder")
	tw._clear_t = 0.01
	await frames(3)
	ok(tw.battle.is_empty(), "a few seconds on, the street's clear")
	_done(kept)

func _done(kept: Variant) -> void:
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Turf war test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
