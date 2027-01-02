extends SceneTree
## The Skywing flight suit (combat/skywing.gd, owner Jan 2 11:24 "Warframe": Warframe's Archwing), headless:
##   godot --headless --path godot-world-fracture --script res://tests/combat/skywing_test.gd
## Built once in the foundry (the blueprint, the build, the claim sets profile.skywing; a second build refused); then on
## the armed street: not owned, nothing; owned, the toggle puts the player in the air flying, the wings and the meter
## show, guns still fire, and in a car it comes off.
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

func _open(own: bool):
	var pr := Gear.profile_load()
	pr.skywing = own
	Gear.profile_save(pr)
	load("res://scripts/progress/feats.gd").forget()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(10)
	return main

func _run() -> void:
	var d := { "next_id": 1, "parts": { "alloy_plate": 200, "circuit_braid": 100, "neural_core": 10, "fracture_shard": 10 } }
	var p := { "nex": 20000 }
	ok(Foundry.build(d, p, "bp-skywing", 100) != "", "the Skywing's blueprint must be bought")
	Foundry.buy(p, "bp-skywing")
	ok(Foundry.build(d, p, "bp-skywing", 100) == "", "built with its parts and 5,000 Nex")
	ok(Foundry.build(d, p, "bp-skywing", 100) != "", "one at a time: a second build is refused")
	var got := Foundry.claim(d, p, 0, 100 + 240 * 60)
	ok(String(got.get("kind", "")) == "gear" and bool(p.get("skywing", false)), "four hours on: claimed, the suit is yours")
	ok(Foundry.build(d, p, "bp-skywing", 100).begins_with("You have"), "and you don't build it twice")
	var main = await _open(false)
	var st = main.street
	var sk = st.gunplay.skywing
	ok(sk != null and not sk.owned and not sk.toggle(), "not built: no flying")
	main.queue_free()
	await frames(5)
	main = await _open(true)
	st = main.street
	st.controls.scripted = true
	sk = st.gunplay.skywing
	var op = st.operator
	ok(sk.owned, "built: the suit is carried")
	var y0: float = op.position.y
	ok(sk.toggle() and op.flying, "it goes on")
	for i in 60:
		op.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, i % 20 == 0, false)
		sk.step(1.0 / 60.0)
		await process_frame
	ok(op.position.y > y0 + 2.0 and op.flying, "in the air (%.1f m up)" % (op.position.y - y0))
	ok(sk.wings != null and sk.wings.visible and sk.wings.scale.x > 0.5, "the wings are out")
	ok(sk.meter != null and sk.meter.visible and sk.meter.value < 100.0, "the meter shows the energy (%.0f)" % (sk.meter.value if sk.meter else -1.0))
	var shots: int = st.gunplay.shots_fired
	for i in 10:
		st.gunplay.step(0.05, st.cam, true, false, 0.0)
		await process_frame
	ok(st.gunplay.shots_fired > shots, "the guns fire in flight")
	st.controls.mode = "car"
	sk.step(0.05)
	ok(not op.flying, "in a car it comes off")
	st.controls.mode = "foot"
	print("skywing test: %d failed" % failed)
	quit(0 if failed == 0 else 1)
