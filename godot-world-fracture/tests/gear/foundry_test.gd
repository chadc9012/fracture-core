extends SceneTree
## The foundry (gear/foundry.gd, owner Jan 2 11:24 "Warframe"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/gear/foundry_test.gd
## Blueprints (the basic ones had, the rest bought), a build taking its parts and Nex, the clock (not ready, then ready
## at its time), three at a time, RUSH for Nex, CLAIM (a part, a consumable, a foundry weapon as a sealed engram that
## unseals), the parts a kill drops; then on the armed street, kills' parts reach the save.
const Foundry := preload("res://scripts/gear/foundry.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var failed := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	load("res://scripts/city/street_slice.gd").force_armed = true
	_run.call_deferred()

func _run() -> void:
	var fw := (Gear.data().weapons as Array).filter(func(w): return String(w.get("via", "")) == "foundry")
	ok(fw.size() == 6, "six foundry weapons in the catalogue")
	for bp in Foundry.BLUEPRINTS:
		var mk := String(Foundry.BLUEPRINTS[bp].makes)
		if mk.begins_with("weapon:"):
			ok(fw.any(func(w): return String(w.id) == mk.get_slice(":", 1)), "%s makes a weapon that exists" % bp)
	var d := { "next_id": 1, "parts": {} }
	var p := { "nex": 10000 }
	var t := 1_000_000
	ok(Foundry.owns(p, "bp-reforge-core") and not Foundry.owns(p, "bp-forgeline"), "the basic blueprints are had; the weapons' are bought")
	ok(Foundry.build(d, p, "bp-forgeline", t) != "", "no blueprint, no build")
	ok(Foundry.buy(p, "bp-forgeline") == "" and int(p.nex) == 7500, "the Forgeline blueprint for 2,500 Nex")
	ok(Foundry.build(d, p, "bp-forgeline", t).begins_with("Needs"), "no parts, no build: %s" % Foundry.build(d, p, "bp-forgeline", t))
	for k in Foundry.PARTS:
		Foundry.add_part(d, k, 100)
	ok(Foundry.build(d, p, "bp-forgeline", t) == "" and Foundry.part(d, "alloy_plate") == 60 and Foundry.part(d, "neural_core") == 99 and int(p.nex) == 5500, "built: its parts and 2,000 Nex taken")
	ok(Foundry.claim(d, p, 0, t + 60).is_empty(), "a minute on it isn't ready")
	var gun := Foundry.claim(d, p, 0, t + 120 * 60)
	ok(String(gun.get("kind", "")) == "weapon" and String(gun.name) == "Forgeline Carbine" and (d.engrams as Array).size() == 1 and bool(d.engrams[0].sealed), "two hours on: the Forgeline Carbine, a sealed engram")
	ok(Foundry.queue(d).is_empty(), "the claimed build leaves the queue")
	for i in 3:
		Foundry.build(d, p, "bp-special-synth", t)
	ok(Foundry.build(d, p, "bp-special-synth", t) != "" and Foundry.queue(d).size() == 3, "three builds at a time")
	var n0 := int(p.nex)
	ok(Foundry.rush_cost(d.foundry[0], t + 30) == 2 * Foundry.RUSH_NEX and Foundry.rush(d, p, 0, t + 30) == "" and int(p.nex) == n0 - 2 * Foundry.RUSH_NEX, "a rush: 40 Nex a minute left")
	var c := Foundry.claim(d, p, 0, t + 30)
	ok(String(c.get("kind", "")) == "consumable" and int(p.consumables["special-synth"]) == 1, "claimed: a Special Ammo Synth among the consumables")
	Foundry.build(d, p, "bp-reforge-core", t)
	var core := Foundry.claim(d, p, Foundry.queue(d).size() - 1, t + 3600)
	ok(String(core.get("kind", "")) == "part" and Foundry.part(d, "reforge_core") == 1, "a Reforge Core for the reforge")
	ok(Foundry.kill_parts([0.1, 0.05]).size() == 2 and Foundry.kill_parts([0.9, 0.9]).is_empty() and Foundry.kill_parts([0.9, 0.9], true).has("neural_core"), "a kill's parts: plates often, braids less, a boss's core")
	ok(Foundry.time_text(0) == "READY" and Foundry.time_text(3725) == "1h 02m", "the clock reads READY / 1h 02m")
	# on the street
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(10)
	var st = main.street
	if st:
		var gp = st.gunplay
		var a0 := Foundry.part(Gear.load_save(), "alloy_plate") + Foundry.part(Gear.load_save(), "circuit_braid")
		var t0 = st.enemies.enemies[0].target
		for i in 40:
			gp._feat_kill(t0, "GUN", false)
		gp.flush_catalysts()
		var a1 := Foundry.part(Gear.load_save(), "alloy_plate") + Foundry.part(Gear.load_save(), "circuit_braid")
		ok(a1 > a0, "40 kills drop parts into the save (%d → %d)" % [a0, a1])
	print("foundry test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

