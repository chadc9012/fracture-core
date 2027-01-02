extends SceneTree
## Fault Mods (gear/rivens.gd: Warframe's rivens, owner Jan 2 11:24 "Warframe"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/gear/rivens_test.gd
## A veiled one's challenge, the unveil, its rolls (two or three good, sometimes a bad one), the reroll for Fracture
## Shards (dearer each time), attaching (its type only, Mastery Rank gate, one weapon at a time); then on the armed
## street: kills with the gun in hand unveil one of its type, and attached, the gun's numbers take its rolls.
const Rivens := preload("res://scripts/gear/rivens.gd")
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
	var d := { "next_id": 1, "items": [], "parts": { "fracture_shard": 20 } }
	var f := Rivens.grant(d, 12345, "SHOTGUN")
	ok(bool(f.veiled) and f.rolls.is_empty() and String(f.frame) == "SHOTGUN", "it drops veiled, for one type")
	var t := Rivens.text(f)
	ok(t.begins_with("VEILED SHOTGUN FAULT MOD") and t.contains("/ %d" % int(f.goal)), "the challenge shows: %s" % t)
	for i in int(f.goal) - 1:
		Rivens.note_kill(d, "SHOTGUN", true)
	Rivens.note_kill(d, "AUTO", true)
	ok(bool(f.veiled), "one short, and a rifle's kill doesn't count")
	var un := Rivens.note_kill(d, "SHOTGUN", true)
	ok(un == [String(f.id)] and not bool(f.veiled), "the last kill unveils it")
	var good := (f.rolls as Array).filter(func(r): return float(r.v) > 0.0).size()
	ok(good >= 2 and good <= 3 and f.rolls.size() <= 4, "its rolls: %s" % Rivens.text(f))
	# the odds over many: a bad roll about a third of the time, never a stat twice
	var bad := 0
	var twice := false
	for s in 300:
		var g := Rivens.grant(d, 1000 + s, "AUTO")
		Rivens.unveil(g)
		var seen := {}
		for r in g.rolls:
			if seen.has(r.stat):
				twice = true
			seen[r.stat] = true
			if float(r.v) < 0.0:
				bad += 1
	ok(bad > 70 and bad < 130 and not twice, "a bad roll %d times in 300, no stat twice" % bad)
	var r0: Array = (f.rolls as Array).duplicate(true)
	ok(Rivens.reroll(d, f.id, 99) == "" and int(d.parts.fracture_shard) == 18 and f.rerolls == 1, "a reroll for 2 shards")
	ok(Rivens.reroll_cost(f) == 4 and Rivens.reroll(d, f.id, 98) == "" and int(d.parts.fracture_shard) == 14, "the next for 4")
	d.parts.fracture_shard = 1
	ok(Rivens.reroll(d, f.id, 97) != "", "not enough shards, no reroll")
	var sg := { "id": "sg1", "slot": "primary", "frame": "SHOTGUN", "name": "Test Shotgun" }
	var ar := { "id": "ar1", "slot": "primary", "frame": "AUTO", "name": "Test Rifle" }
	d.items = [sg, ar]
	var p0 := { "mastery": {} }
	ok(Rivens.attach(d, p0, f.id, sg).begins_with("Fault Mods open"), "Mastery Rank 0: not yet")
	var p1 := { "mastery": { "x": 25 } }
	ok(Rivens.attach(d, p1, f.id, ar).begins_with("It's for a"), "not on a rifle")
	ok(Rivens.attach(d, p1, f.id, sg) == "" and String(sg.fault) == f.id, "on the shotgun")
	var b := Rivens.bonus(d, sg)
	ok(not is_equal_approx(float(b.damage) * float(b.mag) * float(b.reload), 1.0) or float(b.handling) != 0.0, "its rolls are the shotgun's: %s" % str(b))
	# the street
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
		var sv := Gear.load_save()
		var fm := Rivens.grant(sv, 4242, g.frame)
		fm.kind = "kills"
		fm.goal = 10
		Gear.save(sv)
		var tgt = st.enemies.enemies[0].target
		for i in 10:
			gp._feat_kill(tgt, "GUN", false)
		gp.flush_catalysts()
		sv = Gear.load_save()
		var fm2 := Rivens.find(sv, String(fm.id))
		ok(gp.unveiled >= 1 and not bool(fm2.veiled), "10 kills with the gun in hand unveil its Fault Mod: %s" % Rivens.text(fm2))
		# attach with rolls that are all good, and the gun takes them
		fm2.rolls = [{ "stat": "damage", "v": 0.2 }, { "stat": "mag", "v": 0.4 }]
		var pr := Gear.profile_load()
		pr.mastery = { "a": 30 }
		Gear.profile_save(pr)
		var item: Dictionary = Gear.find_any(sv, g.item_id).item
		ok(Rivens.attach(sv, pr, String(fm2.id), item) == "", "attached to the gun in hand")
		Gear.save(sv)
		var dmg0: float = g.damage_bonus
		var mag0: int = g.mag_max()
		gp.reload_gear()
		await frames(2)
		var g2 = gp.gun()
		ok(g2.damage_bonus > dmg0 * 1.15 and g2.mag_max() > mag0, "the gun takes its rolls: damage ×%.2f, magazine %d → %d" % [g2.damage_bonus / dmg0, mag0, g2.mag_max()])
	print("rivens test: %d failed" % failed)
	quit(0 if failed == 0 else 1)
