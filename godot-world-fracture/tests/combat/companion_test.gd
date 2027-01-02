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
	ok(Companion.rank_of(0) == 0 and Companion.rank_of(20) == 1 and Companion.rank_of(1100) == 10 and Companion.rank_of(10_000_000) == Companion.RANK_MAX, "ranks 0 → 30 (rank 10 at 1,100 XP)")
	ok(Companion.stage_of(0) == 0 and Companion.stage_of(9) == 0 and Companion.stage_of(10) == 1 and Companion.stage_of(20) == 2 and Companion.stage_of(30) == 3, "four stages: 0, 10, 20, 30")
	ok(Companion.stage_name("wolf", 0) == "Young Ashwolf" and Companion.stage_name("wolf", 12) == "Ashwolf" and Companion.stage_name("wolf", 30) == "Apex Ashwolf", "the stage in the name")
	ok(Companion.abilities(25) == ["POUNCE", "RALLY"] and Companion.abilities(30).has("APEX"), "each stage adds its ability")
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
		# evolving: one kill short of rank 10 → the kill is the evolve moment; then POUNCE
		if cid == "hound" or cid == "drone":
			co.xp = Companion.xp_for(10) - 1
			co._stage = Companion.stage_of(Companion.rank_of(co.xp))
			var scale0: float = co._model.scale.x if co._model else 0.0
			var t2 = null
			for e in en.enemies:
				if e.target.alive():
					t2 = e
					break
			if t2:
				t2.target.hp = 1.0
				t2.target.shield = 0.0
				co._hit(t2.target, t2.target.box.get_center())
			for i in 20:
				await process_frame
			ok(co.evolved == 1 and co.has("POUNCE") and co._model.scale.x > scale0, "%s evolves at rank 10 and grows (%.3f → %.3f, rank %d)" % [cid, scale0, co._model.scale.x, Companion.rank_of(co.xp)])
			if cid == "hound":
				var t3 = null
				for e in en.enemies:
					if e.target.alive():
						t3 = e
						break
				if t3:
					t3.target.hp = t3.target.max_hp * 40.0
					co.pos = st.operator.position
					t3.mover.position = st.operator.position + Vector3(6, 0, 0)
					en.step(0.016)
					co.target = t3.target
					co.pounce_cd = 0.0
					co.step(0.05)
					ok(co.pounces == 1 and t3.target.stun > 0.0, "the grown hound pounces onto a foe 6 m off")
			# RALLY and APEX
			co.xp = Companion.xp_for(30)
			co._check_evolve()
			ok(co.has("RALLY") and co.has("APEX") and co._glow != null, "%s at rank 30: the apex, glowing" % cid)
			en.down = 0.0
			en.hull = en.hull_max * 0.2
			co.rally_cd = 0.0
			co.step(0.05)
			ok(co.rallies == 1 and en.hull > en.hull_max * 0.4, "hurt: it rallies you (%.0f%% hull)" % (en.hull / en.hull_max * 100.0))
		# off foot
		st.controls.mode = "car"
		co.step(0.05)
		ok(not co.body.visible, "%s waits out of sight while you drive" % cid)
		st.controls.mode = "foot"
		main.queue_free()
		await frames(5)
