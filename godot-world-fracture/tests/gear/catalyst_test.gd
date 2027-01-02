extends SceneTree
## Relic weapon catalysts (owner, Jan 1 19:54 "no continue"): kills with a relic gun fill its catalyst; full, the gun
## gains a second relic perk and is masterworked; a relic blade's catalyst makes its strikes harder.
const Gear = preload("res://scripts/gear/gear_store.gd")
const Weapons = preload("res://scripts/combat/weapons.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _init() -> void:
	var relics: Array = (Gear.data().weapons as Array).filter(func(w): return String(w.get("rarity", "")) == "exotic")
	var bad: Array = []
	for w in relics:
		var it: Dictionary = w.duplicate()
		it.id = "r-" + String(w.id)
		if not Gear.has_catalyst(it) or (String(it.slot) != "melee" and Gear.catalyst_perk(it) == ""):
			bad.append(w.name)
		elif String(it.slot) != "melee":
			var sig := Weapons.item_perks(String(it.id), Weapons.frame_for(it), "exotic", String(it.name))
			if sig.has(Gear.catalyst_perk(it)):
				bad.append(String(w.name) + " (same perk)")
	ok(bad.is_empty() and relics.size() > 40, "every relic weapon (%d) has a catalyst with a new relic perk %s" % [relics.size(), bad])
	ok(not Gear.has_catalyst(Gear.exotic_piece(Gear.exotic_armor("longsight-cowl"))), "relic armour has no catalyst")
	ok(not Gear.has_catalyst({ "id": "x", "name": "Plain", "slot": "primary", "rarity": "rare" }), "a non-relic gun has none")

	var d := Gear.fresh()
	var relic: Dictionary = (relics.filter(func(w): return String(w.slot) == "primary")[0] as Dictionary).duplicate()
	relic.id = "relic-1"
	relic.power = 150
	relic.level = 1
	(d.items as Array).append(relic)
	Gear.equip(d, "relic-1")
	ok(not Gear.add_catalyst_kills(d, "relic-1", 149) and not Gear.catalyzed(relic), "149 of 150: not yet")
	ok(Gear.add_catalyst_kills(d, "relic-1", 5) and Gear.catalyzed(relic) and int(relic.cat_kills) == 150, "the 150th kill completes it (and no further)")
	ok(not Gear.add_catalyst_kills(d, "relic-1", 1), "a finished catalyst doesn't complete twice")

	# in play: kills with the relic counted, written every ten, the finished catalyst's perk on the gun
	Gear.save(d)
	var gp = load("res://scripts/combat/gunplay.gd").new()
	gp.set_loadout(Gear.loadout(Gear.load_save()))
	var g = gp.guns.filter(func(x): return x.item_id == "relic-1")
	ok(not g.is_empty() and g[0].perks.has(Gear.catalyst_perk(relic)) and g[0].handling_bonus >= 15.0, "the loaded relic carries its catalyst perk, masterworked %s" % [str(g[0].perks) if not g.is_empty() else "-"])
	# a fresh relic counting up in play
	var d2 := Gear.load_save()
	var r2: Dictionary = (relics.filter(func(w): return String(w.slot) == "secondary")[0] as Dictionary).duplicate()
	r2.id = "relic-2"
	r2.power = 150
	r2.level = 1
	(d2.items as Array).append(r2)
	Gear.equip(d2, "relic-2")
	Gear.save(d2)
	gp.set_loadout(Gear.loadout(Gear.load_save()))
	for i in gp.guns.size():
		if gp.guns[i].item_id == "relic-2":
			gp.current = i
	for k in 23:
		gp._catalyst_kill("GUN")
	gp.flush_catalysts()
	var back := Gear.find_any(Gear.load_save(), "relic-2")
	ok(not back.is_empty() and int(back.item.get("cat_kills", 0)) == 23, "23 kills with it are saved (%s)" % (back.item.get("cat_kills", 0) if not back.is_empty() else "-"))
	gp.free()

	# a relic blade
	var blade: Dictionary = (relics.filter(func(w): return String(w.slot) == "melee")[0] as Dictionary).duplicate()
	blade.id = "blade-1"
	blade.power = 150
	blade.level = 1
	blade.cat_kills = 100
	var d3 := Gear.fresh()
	(d3.items as Array).append(blade)
	Gear.equip(d3, "blade-1")
	var f := {}
	Gear.apply_mods(f, d3)
	ok(float(f.get("melee", 1.0)) >= 1.19, "a finished relic blade's catalyst: strikes 20%% harder (%s)" % f.get("melee", 1.0))
	print("catalysts: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
