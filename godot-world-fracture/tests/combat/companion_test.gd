extends SceneTree
## Companions (companion.gd, owner Jan 2: Warframe's companions), on the armed Nexus street, headless:
##   godot --headless --path godot-world-fracture --script res://tests/combat/companion_test.gd
## The rules (opened by level, ranks to 30, the cycle on the character sheet), then each companion on the street:
## it keeps at your heel, runs down a trooper and hurts it (the drone shoots), ranks from its kills into the profile,
## gets you up early when you go down, and waits out of sight while you drive.
const Companion := preload("res://scripts/combat/companion.gd")
const Progression := preload("res://scripts/progress/progression.gd")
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
	load("res://scripts/city/street_slice.gd").force_armed = true
	_run.call_deferred()

func _run() -> void:
	_rules()
	await _stack()
	print("companion test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

func _rules() -> void:
	var p := { "xp": 0 }
	ok(Companion.worn(p) == "hound", "everyone starts with the hound")
	ok(not Companion.unlocked(p, "drone") and Companion.cycle(p) == "none", "at level 1 the sheet goes hound → none")
	ok(Companion.cycle(p) == "hound", "and back")
	p.xp = Progression.total_for_level(15)
	ok(Companion.cycle(p) == "drone" and Companion.cycle(p) == "wolf" and Companion.cycle(p) == "fox", "at level 15 all four open, in turn")
	ok(Companion.rank_of(0) == 0 and Companion.rank_of(100) == 1 and Companion.rank_of(10_000_000) == Companion.RANK_MAX, "ranks 0 → 30")
	for cid in Companion.COMPANIONS:
		ok(ResourceLoader.exists(String(Companion.COMPANIONS[cid].model)), "%s's model is in the game" % cid)

func _stack() -> void:
	for cid in ["hound", "drone", "wolf", "fox"]:
		var pr := Gear.profile_load()
		pr.xp = Progression.total_for_level(15)
		pr.companion = cid
		Gear.profile_save(pr)
		load("res://scripts/progress/feats.gd").forget()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await frames(20)
		if main.creator:
			main._close_creator()
		main._open_street(true, "nexus", true)
		await frames(10)
		var st = main.street
		if st == null:
			ok(false, "the street opens")
			return
		st.controls.scripted = true
		var gp = st.gunplay
		var en = st.enemies
		var co = gp.companion
		ok(co != null and co.id == cid and co.body != null and co.body.get_child_count() > 0, "%s: at your side with its model" % cid)
		# at heel
		for i in 40:
			co.step(0.05)
			await process_frame
		var near: float = Vector2(co.pos.x - st.operator.position.x, co.pos.z - st.operator.position.z).length()
		# a trooper close by, tough enough to watch it work
		var tgt = null
		for e in en.enemies:
			if e.target.alive():
				tgt = e
				break
		if tgt:
			tgt.mover.position = st.operator.position + Vector3(6, 0, 0)
			tgt.target.hp = tgt.target.max_hp * 40.0
			tgt.target.since = 0.0
			en.step(0.016)
		ok(near < 6.0 or co.target != null, "%s keeps near you (%.1f m)" % [cid, near])
		var h0: int = co.hits
		for i in 120:
			co.step(0.05)
			await process_frame
		ok(co.hits > h0, "%s hurts the trooper (%d hits)" % [cid, co.hits - h0])
		# ranks from a kill, into the profile
		if tgt and co.target:
			co.target.hp = 1.0
			for i in 60:
				co.step(0.05)
				await process_frame
				if co.kills > 0:
					break
		var pr2 := Gear.profile_load()
		ok(co.kills > 0 and co.save_xp(pr2) and int(pr2.companion_xp[cid]) == co.xp, "%s's kill counts toward its rank (%d xp)" % [cid, co.xp])
		# the revive
		en.hull = 0.0
		en.down = 5.0
		co.revive_cd = 0.0
		co.step(0.05)
		ok(co.revived == 1 and en.down <= 1.2, "%s gets you up early" % cid)
		# off foot
		st.controls.mode = "car"
		co.step(0.05)
		ok(not co.body.visible, "%s waits out of sight while you drive" % cid)
		st.controls.mode = "foot"
		main.queue_free()
		await frames(5)
