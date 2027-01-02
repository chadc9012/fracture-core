extends SceneTree
## Weapon ranks, reforges and Mastery Rank (gear/mastery.gd, owner Jan 2 11:24 "Warframe"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/gear/mastery_test.gd
## The curve, the damage, kills into a weapon, the reforge (at 30 only, a core or Nex, back to 0, stronger, at most 5),
## mastery counted once per weapon name; then on the armed street: kills with the gun in hand rank it in the save and
## its damage rises in hand at once.
const Mastery := preload("res://scripts/gear/mastery.gd")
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
	ok(Mastery.rank_of(0) == 0 and Mastery.rank_of(15) == 1 and Mastery.rank_of(13_500) == 30 and Mastery.rank_of(99_999_999) == 30, "ranks 0 → 30 (30 at 13,500)")
	var gun := { "id": "g1", "name": "Test Rifle", "slot": "primary", "rxp": 0 }
	var d := { "items": [gun, { "id": "a1", "name": "Plate", "slot": "chest" }], "parts": {} }
	var p := { "nex": 20000 }
	ok(is_equal_approx(Mastery.damage_mult(gun), 1.0), "rank 0: no bonus")
	var r := Mastery.add_kills(d, p, "g1", 100)
	ok(int(r.rank) == 11 and int(gun.rxp) == 2000 and int(p.mastery["Test Rifle"]) == 11, "100 kills: rank 11, its mastery noted")
	ok(Mastery.add_kills(d, p, "a1", 10).is_empty(), "armour doesn't rank")
	ok(Mastery.reforge(d, p, "g1") != "", "not at 30: no reforge")
	r = Mastery.add_kills(d, p, "g1", 1000)
	ok(int(r.rank) == 30 and r.maxed and absf(Mastery.damage_mult(gun) - 1.15) < 0.001, "rank 30: +15%, maxed")
	ok(Mastery.reforge(d, p, "g1") == "" and int(p.nex) == 15000 and Mastery.rank(gun) == 0 and int(gun.reforged) == 1, "reforged for 5,000 Nex: rank 0")
	ok(absf(Mastery.damage_mult(gun) - 1.03) < 0.001, "and +3% for good")
	d.parts.reforge_core = 1
	Mastery.add_kills(d, p, "g1", 700)
	ok(Mastery.reforge(d, p, "g1") == "" and int(p.nex) == 15000 and int(d.parts.reforge_core) == 0, "a Reforge Core is spent before Nex")
	for i in 3:
		Mastery.add_kills(d, p, "g1", 700)
		p.nex = 20000
		Mastery.reforge(d, p, "g1")
	Mastery.add_kills(d, p, "g1", 700)
	ok(int(gun.reforged) == 5 and Mastery.reforge(d, p, "g1") != "", "five reforges at most")
	ok(Mastery.mastery_points(p) == 3000, "mastery counts the rifle once: 30 ranks, 3,000")
	var p2 := { "mastery": {} }
	for i in 21:
		p2.mastery["gun%d" % i] = 30
	ok(Mastery.mastery_rank({ "mastery": { "a": 24 } }) == 0 and Mastery.mastery_rank({ "mastery": { "a": 25 } }) == 1 and Mastery.mastery_rank(p2) == 5, "Mastery Rank 1 at 25 ranks, 5 at 21 weapons maxed")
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
		var g = gp.gun()
		ok(g.item_id != "", "the gun in hand is a gear item (%s)" % g.item_id)
		var before := int(Gear.find_any(Gear.load_save(), g.item_id).item.get("rxp", 0))
		var dmg0: float = g.damage_bonus
		for i in 30:
			gp._catalyst_kill("GUN")
		gp.flush_catalysts()
		var after := int(Gear.find_any(Gear.load_save(), g.item_id).item.get("rxp", 0))
		ok(after == before + 30 * Mastery.KILL_XP and gp.rank_ups >= 1, "30 kills rank it in the save (%d → %d xp)" % [before, after])
		ok(g.damage_bonus > dmg0, "and its damage rises in hand at once (×%.3f)" % (g.damage_bonus / dmg0))
		ok(int(Gear.profile_load().get("mastery", {}).get(String(Gear.find_any(Gear.load_save(), g.item_id).item.name), 0)) > 0, "its mastery is in the profile")
	print("mastery test: %d failed" % failed)
	quit(0 if failed == 0 else 1)
