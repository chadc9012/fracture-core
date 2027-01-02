extends SceneTree
## Call-down strikes (strikes.gd, owner Jan 2: Helldivers' stratagems), on the armed Nexus street, headless:
##   godot --headless --path godot-world-fracture --script res://tests/combat/strikes_test.gd
## The code (a wrong arrow clears it, the right one throws the beacon), the cooldown, each of the five coming down
## and doing its work on the street's troopers (the shell, the jet's line of bombs, the laser, the pod's refill, the
## sentry's fire), friendly fire on the operator, and the loadout of four changed and kept in the profile.
const Strikes := preload("res://scripts/combat/strikes.gd")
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
	print("strikes test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

func _rules() -> void:
	ok(Strikes.STRIKES.size() == 5, "five strikes")
	var codes := {}
	for id in Strikes.STRIKES:
		codes[Strikes.code_text(id)] = true
		for id2 in Strikes.STRIKES:
			if id2 != id:
				var a: Array = Strikes.STRIKES[id].code
				var b: Array = Strikes.STRIKES[id2].code
				ok(not (a.size() <= b.size() and b.slice(0, a.size()) == a), "%s's code isn't the start of %s's" % [id, id2])
	ok(codes.size() == 5, "each has its own code")
	# had by buying them at their level, then upgraded (owner Jan 2 06:18: "2&4")
	var Prog := load("res://scripts/progress/progression.gd")
	var p := { "xp": 0, "nex": 20000 }
	ok(Strikes.carried_in(p) == ["supply_pod"], "at the start only the Supply Pod is yours: %s" % [Strikes.carried_in(p)])
	ok(Strikes.buy(p, "sky_lance") != "" and not Strikes.owns(p, "sky_lance"), "the Sky Lance can't be bought below level 3")
	p.xp = Prog.total_for_level(6)
	ok(Strikes.buy(p, "sky_lance") == "" and int(p.nex) == 18500 and Strikes.carried_in(p).size() == 2 and Strikes.carried_in(p).has("sky_lance"), "at level 6 it's bought for 1,500 and goes in a free slot")
	ok(Strikes.buy(p, "raptor_run") == "" and Strikes.buy(p, "warden_sentry") != "", "the Raptor Run too; the Sentry waits for level 10")
	var poor := { "xp": Prog.total_for_level(20), "nex": 100 }
	ok(Strikes.buy(poor, "burning_halo") != "" and int(poor.nex) == 100, "not enough Nex: nothing bought")
	p.xp = Prog.total_for_level(20)
	Strikes.buy(p, "warden_sentry")
	Strikes.buy(p, "burning_halo")
	ok(Strikes.carried_in(p).size() == 4 and Strikes.owned(p).size() == 5, "five owned, four carried")
	var nid := Strikes.cycle_slot(p, 0)
	ok(nid == "burning_halo" and Strikes.carried_in(p)[0] == "burning_halo", "a slot swapped to the one left out (%s)" % nid)
	# upgrades
	var s0 := Strikes.spec_at("raptor_run", 0)
	p.nex = int(p.nex) + 10000
	var nex0 := int(p.nex)
	ok(Strikes.upgrade(p, "raptor_run") == "" and Strikes.mark(p, "raptor_run") == 1 and int(p.nex) == nex0 - 1000, "Mk II for 1,000 Nex")
	Strikes.upgrade(p, "raptor_run")
	Strikes.upgrade(p, "raptor_run")
	ok(Strikes.mark(p, "raptor_run") == 3 and Strikes.upgrade(p, "raptor_run") != "", "Mk IV is the top")
	var s3 := Strikes.spec_at("raptor_run", 3)
	ok(float(s3.cooldown) < float(s0.cooldown) * 0.65 and float(s3.radius) > float(s0.radius) * 1.3 and int(s3.bombs) == int(s0.bombs) + 3, "Mk IV: %ds cooldown (was %d), %.1f m blast (was %.1f), %d bombs" % [int(s3.cooldown), int(s0.cooldown), float(s3.radius), float(s0.radius), int(s3.bombs)])
	ok(Strikes.upgrade({ "xp": 0, "nex": 9999 }, "sky_lance") != "", "a strike you don't own can't be upgraded")
	ok(float(Strikes.spec_at("warden_sentry", 2).secs) == 60.0 and float(Strikes.spec_at("burning_halo", 1).secs) == 10.0, "the Sentry fires longer, the Halo burns longer")

func _nearest_enemy(en, at: Vector3):
	var best = null
	var bd := INF
	for e in en.enemies:
		if e.target.alive() and e.mover.position.distance_to(at) < bd:
			bd = e.mover.position.distance_to(at)
			best = e
	return best

func _stack() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(10)
	var st = main.street
	ok(st != null and st.armed and st.gunplay.strikes != null, "the armed street carries the strikes")
	if st == null:
		return
	st.controls.scripted = true
	var gp = st.gunplay
	var en = st.enemies
	var sk = gp.strikes
	sk.carried = Strikes.DEFAULT.duplicate()
	sk.carried[1] = "raptor_run"
	sk.carried = ["sky_lance", "raptor_run", "supply_pod", "warden_sentry", "burning_halo"]   # all five, for the test
	for id in Strikes.STRIKES:
		sk.cooldown[id] = 0.0
	en.hull = en.hull_max
	# the code
	ok(not sk.arrow("U"), "no code is taken while CALL isn't held")
	sk.calling = true
	sk.arrow("U")
	sk.arrow("L")
	ok(sk.code.is_empty() and sk.last_result == "wrong code", "a wrong arrow clears the code")
	var far: Vector3 = st.operator.position + Vector3(0, 0, -60)
	var e1 = _nearest_enemy(en, far)
	ok(e1 != null, "a trooper to call it on")
	if e1 == null:
		return
	# the Sky Lance by its code, thrown at the trooper (call_strike at a point, as the aim would)
	sk.calling = true
	var thrown := false
	for a in Strikes.STRIKES.sky_lance.code:
		thrown = sk.arrow(a) or thrown
	ok(thrown and sk.live.size() == 1 and sk.cooldown.sky_lance > 60.0, "the Sky Lance's code throws its beacon, and it cools down")
	sk.live[0].pos = e1.mover.position
	if is_instance_valid(sk.live[0].node):
		sk.live[0].node.global_position = e1.mover.position
	ok(not sk.call_strike("sky_lance"), "called again at once: still cooling down (%s)" % sk.last_result)
	var hp0: float = e1.target.hp
	var c0: int = sk.called
	for i in 80:
		sk.step(0.05)
		await process_frame
	ok(sk.called == c0 + 1 and (e1.target.hp < hp0 or not e1.target.alive()), "three seconds on it comes down on the trooper (hp %.0f → %.0f)" % [hp0, e1.target.hp])
	# friendly fire: the Raptor Run's line right over the operator
	var h0: float = en.hull + en.shield
	var ff0: int = sk.ff_hits
	sk.call_strike("raptor_run", st.operator.position)
	for i in 100:
		sk.step(0.05)
		st.operator.velocity = Vector3.ZERO
		await process_frame
	ok(sk.ff_hits > ff0 and en.hull + en.shield < h0, "the Raptor Run's bombs catch the operator standing under them (%.0f → %.0f)" % [h0, en.hull + en.shield])
	en.hull = en.hull_max
	en.down = 0.0
	# the Burning Halo follows a trooper and burns it
	var e2 = _nearest_enemy(en, far)
	if e2:
		e2.target.hp = e2.target.max_hp
		var hp2: float = e2.target.hp
		sk.call_strike("burning_halo", e2.mover.position + Vector3(3, 0, 0))
		var lasers := 0
		for i in 160:
			sk.step(0.05)
			for l in sk.live:
				if l.kind == "laser":
					lasers = 1
			await process_frame
		ok(lasers == 1 and e2.target.hp < hp2, "the Burning Halo burns the trooper near it (hp %.0f → %.0f)" % [hp2, e2.target.hp])
	# the Warden Sentry fires at foes near it
	var e3 = _nearest_enemy(en, far)
	if e3:
		e3.target.hp = e3.target.max_hp * 50.0
		var b0: int = gp.bullets
		var at3: Vector3 = e3.mover.position + Vector3(6, 0, 0)
		sk.call_strike("warden_sentry", at3)
		for i in 100:
			sk.step(0.05)
			await process_frame
		var sentry: Array = sk.live.filter(func(x): return x.kind == "sentry")
		ok(sentry.size() == 1 and int(sentry[0].get("shots", 0)) > 5 and gp.bullets > b0, "the sentry stands on its beacon and fires (%d shots)" % (int(sentry[0].get("shots", 0)) if sentry.size() else 0))
	# the Supply Pod refills when you step up to it
	for g in gp.guns:
		g.reserve = 0
	gp.grenades.pouch.charges = 0
	var pod_at: Vector3 = st.operator.position + Vector3(8, 0, 0)
	sk.call_strike("supply_pod", pod_at)
	for i in 60:
		sk.step(0.05)
		await process_frame
	var pods: Array = sk.live.filter(func(x): return x.kind == "pod")
	ok(pods.size() == 1, "the pod lands and waits")
	st.operator.position = Vector3(pod_at.x - 1.0, st.operator.position.y, pod_at.z)
	sk.step(0.05)
	var full := true
	for g in gp.guns:
		if g.reserve < int(g.def().reserve):
			full = false
	ok(full and int(gp.grenades.pouch.charges) > 0 and sk.live.filter(func(x): return x.kind == "pod").is_empty(), "stepping up to it fills every gun and the grenade pouch")
	# the loadout: the pad lists the carried four with their codes
	var h: Array = sk.hud()
	ok(h.size() == sk.carried.size() and String(h[0].code) == Strikes.code_text(sk.carried[0]), "the pad lists each strike with its code")
