extends SceneTree
## Armour to Armor 3.0 (owner, Jan 1 15:26 "Add everything we are missing"): gear tiers, archetypes, every point
## counting to 200, Tier 5 tuning, and the sets' triggered 4-piece perks.
const Gear = preload("res://scripts/gear/gear_store.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const Weapons = preload("res://scripts/combat/weapons.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _init() -> void:
	# tiers set the total
	for t in range(1, 6):
		var band: Array = Gear.TIER_TOTAL[t]
		var good := true
		for i in 60:
			var it := { "id": "t%d-%d" % [t, i], "slot": "chest", "atier": t }
			var n := Gear.piece_total(it)
			good = good and n >= int(band[0]) and n <= int(band[1])
		ok(good, "Tier %d rolls %d..%d" % [t, band[0], band[1]])
	# archetypes steer the roll
	for a in Gear.ARCHETYPES:
		var st := Gear.piece_stats({ "id": "a-" + a, "slot": "legs", "atier": 5, "arch": a })
		var arch: Dictionary = Gear.ARCHETYPES[a]
		var top := ""
		for k in st:
			if top == "" or int(st[k]) > int(st[top]):
				top = k
		ok(top == arch.primary and int(st[arch.primary]) == 30 and int(st[arch.secondary]) == 25, "%s rolls %s highest, then %s %s" % [a, arch.primary, arch.secondary, st])
	var seen := {}
	for i in 300:
		seen[Gear.archetype_of({ "id": "drop-%d" % i })] = true
	ok(seen.size() == Gear.ARCHETYPES.size(), "drops spread over all %d archetypes" % Gear.ARCHETYPES.size())
	# drop tiers by source
	var boss := {}
	var trash := {}
	for i in 100:
		boss[Gear.drop_tier("boss", i / 100.0)] = true
		trash[Gear.drop_tier("enemy", i / 100.0)] = true
	ok(boss.has(5) and not boss.has(1) and trash.keys().all(func(x): return x <= 2), "bosses drop Tiers 3-5, plain foes 1-2")
	var d := Gear.fresh()
	var armour_drop := {}
	for i in 400:
		var it := Gear.roll_drop(d, "boss", 0.0, 150.0, 7000 + i)
		if it.has("set"):
			armour_drop = it
			break
	ok(not armour_drop.is_empty() and int(armour_drop.get("atier", 0)) >= 3, "a boss's armour drop carries its tier %s" % armour_drop.get("atier", "-"))
	# every point counts, to 200
	var h := { "id": "h1", "slot": "helmet", "name": "H", "power": 100, "stats": { "mobility": 0, "resilience": 0, "recovery": 0, "discipline": 0, "intellect": 37, "strength": 0 } }
	(d.items as Array).append(h)
	Gear.equip(d, "h1")
	var f := {}
	Gear.apply_stats(f, d)
	var base_int := int(Gear.stat_totals(d).intellect)
	ok(is_equal_approx(float(f.super), 1.0 + 0.04 * float(base_int) / 10.0), "37 Surge counts all 37, not 30 (%s)" % f.super)
	ok(Gear.STAT_CAP == 200, "the cap is 200")
	# Tier 5 tuning
	var t5 := { "id": "t5", "slot": "gauntlets", "atier": 5, "arch": "brawler" }
	(d.items as Array).append(t5)
	var before := Gear.piece_stats(t5)
	ok(Gear.tune(d, "t5", "mobility", "strength") == "", "a Tier 5 piece tunes")
	var after := Gear.piece_stats(t5)
	ok(int(after.mobility) == int(before.mobility) + 5 and int(after.strength) == int(before.strength) - 5 and Gear.piece_total(t5) == Gear.piece_total({ "id": "t5", "slot": "gauntlets", "atier": 5, "arch": "brawler" }),
		"+5 Stride, -5 Impact, the total the same")
	var t3 := { "id": "t3x", "slot": "gauntlets", "atier": 3 }
	(d.items as Array).append(t3)
	ok(Gear.tune(d, "t3x", "mobility", "strength") != "", "a Tier 3 piece can't be tuned")
	# the sets' triggered 4-piece perks
	var perks: Array = Gear.data().get("setPerks", [])
	var given := 0
	for st in Gear.data().armorSets:
		var tr := String(st.get("four", {}).get("trigger", ""))
		if tr != "":
			given += 1
			ok(not Gear.set_perk(tr).is_empty(), "%s's perk %s exists" % [st.id, tr])
	ok(perks.size() >= 9 and given == (Gear.data().armorSets as Array).size(), "every set's 4-piece has a triggered perk (%d of %d)" % [given, (Gear.data().armorSets as Array).size()])
	var d2 := Gear.fresh()
	var st0: Dictionary = Gear.armor_set("cinder-vanguard")
	for i in 4:
		var slot: String = Gear.ARMOR_SLOTS[i]
		var it := { "id": "c%d" % i, "slot": slot, "name": st0.pieces[slot], "set": st0.id, "power": 120 }
		(d2.items as Array).append(it)
		Gear.equip(d2, String(it.id))
	var sf := {}
	Gear.apply_sets(sf, d2)
	ok((sf.get("set_perks", []) as Array).has(String(st0.four.trigger)), "four Cinder pieces turn on %s" % st0.four.trigger)
	# the perks fire: a gunplay with a gun in hand
	var gp = Gunplay.new()
	var g := Weapons.Gun.new("AUTO")
	gp.guns = [g]
	gp.current = 0
	gp.feats = { "set_perks": ["chain_reload", "momentum"] }
	g.mag = 0
	g.reserve = 300
	gp._set_perk_kill("GUN", false)
	ok(g.mag >= g.mag_max() / 3 and gp._momentum_t > 3.9, "Chain Load puts a third of a mag back, Momentum starts (%d/%d)" % [g.mag, g.mag_max()])
	gp.feats = { "set_perks": ["slide_reload"] }
	g.mag = 1
	gp._top_up(g, 1.0)
	ok(g.mag == g.mag_max(), "Slide Load's top-up fills the magazine")
	gp.free()
	print("armor 3.0: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
