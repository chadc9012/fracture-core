extends SceneTree
## Relic armour (owner, Jan 1: the Destiny gaps, "Start" — exotic armour): the pieces, the one-at-a-time rule, their
## perks in the feats, where they drop, and Collections keeping them relic.
const Gear = preload("res://scripts/gear/gear_store.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _add(d: Dictionary, e: Dictionary) -> Dictionary:
	var it := Gear.exotic_piece(e)
	it.id = "t-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = 150
	it.level = 1
	(d.items as Array).append(it)
	return it

func _init() -> void:
	var ex: Array = Gear.data().get("exoticArmor", [])
	var slots := {}
	for e in ex:
		slots[String(e.slot)] = true
		ok(String(e.perk) != "" and String(e.text) != "" and not (e.effects as Dictionary).is_empty(), "%s has a perk that does something" % e.name)
	ok(ex.size() >= 10 and slots.size() == 5, "ten or more relic pieces across all five armour slots (%d, %s)" % [ex.size(), slots.keys()])

	var d := Gear.fresh()
	var cowl := _add(d, Gear.exotic_armor("longsight-cowl"))
	var treads := _add(d, Gear.exotic_armor("slipstream-striders"))
	ok(Gear.equip(d, cowl.id) and Gear.worn_exotic(d).get("id", "") == "longsight-cowl", "the cowl goes on")
	ok(Gear.equip(d, treads.id) and Gear.worn(d, "helmet").is_empty() and Gear.worn_exotic(d).get("id", "") == "slipstream-striders",
		"a second relic piece takes the first off")
	var feats := { "speed": 1.0 }
	Gear.apply_exotic(feats, d)
	ok(is_equal_approx(float(feats.speed), 1.08) and int(feats.get("dodge", 0)) == 1, "the striders: 8% faster, one more dodge %s" % feats)
	Gear.equip(d, cowl.id)
	var f2 := {}
	Gear.apply_exotic(f2, d)
	ok(is_equal_approx(float(f2.get("head", 1.0)), 1.2) and is_equal_approx(float(f2.get("ads_spread", 1.0)), 0.8) and not f2.has("dodge"), "the cowl: headshots and a steady aim, the striders' perk gone %s" % f2)
	Gear.unequip(d, "helmet")
	var f3 := {}
	Gear.apply_exotic(f3, d)
	ok(f3.is_empty(), "no relic piece worn, no perk")
	var tr := _add(d, Gear.exotic_armor("ghostwalk-treads"))
	Gear.equip(d, tr.id)
	var f4 := {}
	Gear.apply_exotic(f4, d)
	ok(f4.get("dodge_refund", false) == true and is_equal_approx(float(f4.dodge_cool), 0.65), "a flag perk and a multiplier %s" % f4)

	# where they come from: half the relic engrams, a boss's armour now and then
	var relic_engrams := 0
	for i in 200:
		var it := Gear.engram_of(d, "exotic", 150.0, 5000 + i)
		if Gear.exo_of(it) != "":
			relic_engrams += 1
			ok(String(it.rarity) == "exotic" and Gear.ARMOR_SLOTS.has(String(it.slot)), "a relic engram piece is relic armour")
	ok(relic_engrams > 60 and relic_engrams < 140, "about half the relic engrams are relic armour (%d of 200)" % relic_engrams)
	var boss := 0
	var trash := 0
	for i in 600:
		if Gear.exo_of(Gear.roll_drop(d, "boss", 0.0, 150.0, 9000 + i)) != "":
			boss += 1
		if Gear.exo_of(Gear.roll_drop(d, "enemy", 0.0, 150.0, 9000 + i)) != "":
			trash += 1
	ok(boss > 10 and trash == 0, "bosses drop relic armour now and then, plain foes never (%d, %d)" % [boss, trash])

	# Collections hands it back as relic armour
	Gear.collect(d)
	var key := Gear.collect_key(cowl)
	var prof := { "nex": 100000 }
	ok(Gear.pull_collection(d, prof, key) == "", "the cowl can be pulled from Collections")
	var back: Dictionary = (d.items as Array).filter(func(x): return String(x.get("source", "")) == "Collections").back()
	ok(Gear.exo_of(back) == "longsight-cowl", "and comes back with its perk")

	print("relic armour: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
