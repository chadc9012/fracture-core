extends SceneTree
## The owner's Dec 5 weapons (weapons.gd): the minigun only fires once spun up, the pulse rifle fires three-round bursts,
## the railgun charges, the auto shotgun out-fires the combat shotgun, each frame sits in its Destiny slot, the catalogue
## carries invented-name items of every new frame and the energy blade class, and launchers keep their own frames.
## Run: godot --headless --path . --script res://tests/combat/new_frames_test.gd
const Weapons = preload("res://scripts/combat/weapons.gd")
const Gear = preload("res://scripts/gear/gear_store.gd")

var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func held(g: RefCounted, seconds: float) -> int:
	var n := 0
	for i in int(seconds * 60.0):
		n += g.step(1.0 / 60.0, true)
	return n

func _init() -> void:
	var mg := Weapons.Gun.new("MINIGUN")
	check("the minigun is silent while it spins up (%d)" % held(mg, 0.5), true if mg.mag == 240 else false)
	var after := held(mg, 1.0)
	check("then it pours out rounds (%d in a second)" % after, after >= 15)
	for i in 120:
		mg.step(1.0 / 60.0, false)
	check("let go, the barrels spool down", mg.spin <= 0.0)
	var pr := Weapons.Gun.new("PULSE")
	var one := 0
	for i in 12:
		one += pr.step(1.0 / 60.0, i == 0)
	check("a pulse rifle pull is a three-round burst (%d)" % one, one == 3)
	var rg := Weapons.Gun.new("RAILGUN")
	var early := held(rg, 0.5)
	var full := held(rg, 0.3)
	check("the railgun charges before the slug goes (%d then %d)" % [early, full], early == 0 and full == 1)
	check("the railgun and the heavy sniper pierce", int(Weapons.FRAMES.RAILGUN.pierce) >= 3 and int(Weapons.FRAMES.HEAVY_SNIPER.pierce) >= 2)
	var cs := held(Weapons.Gun.new("COMBAT_SHOTGUN"), 1.0)
	var au := held(Weapons.Gun.new("AUTO_SHOTGUN"), 1.0)
	check("the auto shotgun out-fires the combat shotgun (%d vs %d)" % [au, cs], au > cs and cs >= 3)
	for f in ["PULSE"]:
		check("%s is a primary" % f, Gear.slot_for_frame(f) == "primary" and Weapons.ammo_of(f) == "primary")
	for f in ["COMBAT_SHOTGUN", "AUTO_SHOTGUN", "TRACE"]:
		check("%s is a special" % f, Gear.slot_for_frame(f) == "secondary" and Weapons.ammo_of(f) == "special")
	for f in ["HEAVY_SNIPER", "RAILGUN", "MINIGUN"]:
		check("%s is a heavy" % f, Gear.slot_for_frame(f) == "heavy" and Weapons.ammo_of(f) == "heavy")
	# the catalogue
	var f := FileAccess.open("res://data/gear.json", FileAccess.READ)
	var g: Dictionary = JSON.parse_string(f.get_as_text())
	var frames := {}
	var blades := 0
	for w in g.weapons:
		frames[String(w.frame)] = true
		if String(w.cls) == "energy_blade":
			blades += 1
			check("%s is a melee weapon" % w.name, String(w.slot) == "melee")
		if String(w.frame) in ["ROCKET", "GL"]:
			check("%s fires as %s" % [w.name, w.frame], Weapons.frame_for(w) == String(w.frame))
	for fr in ["COMBAT_SHOTGUN", "AUTO_SHOTGUN", "PULSE", "TRACE", "HEAVY_SNIPER", "RAILGUN", "MINIGUN", "ROCKET", "GL"]:
		check("the catalogue sells a %s" % fr, frames.has(fr))
	check("energy blades in the catalogue (%d) with their class" % blades, blades >= 3 and (g.meleeClass as Dictionary).has("energy_blade"))
	print("new frames: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
