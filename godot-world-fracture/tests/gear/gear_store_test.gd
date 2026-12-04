extends SceneTree
## gear_store.gd headless: the starter loadout, equip / unequip, power, the gun list, drops and transmog.
const Gear = preload("res://scripts/gear/gear_store.gd")

func _init() -> void:
	var ok := true
	var d := Gear.fresh()
	var r1: bool = d.items.size() == 6 and Gear.worn(d, "heavy").name == "Field LMG" and Gear.worn(d, "primary").name == "Spearpoint MK-IV" and Gear.worn(d, "helmet").slot == "helmet"
	print("starter loadout worn: ", r1)
	ok = ok and r1
	var lo := Gear.loadout(d)
	var r2: bool = lo.size() == 3 and lo[0].frame == "AUTO" and absf(float(lo[0].mult) - 1.07) < 1e-3 and lo[0].name == "Spearpoint MK-IV"
	print("gun list from the worn weapons: ", r2, " ", lo)
	ok = ok and r2
	var p0 := Gear.operator_power(d, 1)
	var r3: bool = absf(p0 - 92.0) < 1e-3 and absf(Gear.operator_power(d, 5) - 100.0) < 1e-3
	print("operator power: ", r3, " ", p0)
	ok = ok and r3
	# a sniper drop, worn, goes in the SPECIAL slot (Destiny's three, Dec 3) and fires as a sniper; unequipping empties the slot
	var it := Gear.roll_drop(d, "boss", 0.0, 150.0, 3)
	var tries := 0
	while (it.is_empty() or it.slot != "secondary" or it.frame != "SNIPER") and tries < 200:
		it = Gear.roll_drop(d, "boss", 0.0, 150.0, 100 + tries)
		tries += 1
	var r4: bool = not it.is_empty() and it.frame == "SNIPER" and Gear.is_sealed(it) and not Gear.equip(d, it.id) and not Gear.decrypt(d, it.id).is_empty() and Gear.equip(d, it.id) and Gear.loadout(d)[1].frame == "SNIPER" and int(it.power) >= 120
	print("a sniper drop worn fires as a sniper: ", r4, " ", it.get("name", "?"), " after ", tries, " rolls")
	ok = ok and r4
	Gear.unequip(d, "primary")
	var r5: bool = Gear.worn(d, "primary").is_empty() and Gear.loadout(d)[0].slot == "secondary"
	print("unequip: ", r5)
	ok = ok and r5
	# no drop above the chance, armour pieces carry their set, transmog sticks to real sets only
	var none := Gear.roll_drop(d, "enemy", 0.5, 150.0, 1)
	var armour := {}
	for i in 60:
		var x := Gear.roll_drop(d, "elite", 0.0, 150.0, 500 + i)
		if x.get("set", "") != "":
			armour = x
			break
	var r6: bool = none.is_empty() and not armour.is_empty() and not Gear.armor_set(armour.set).is_empty() and armour.slot in Gear.ARMOR_SLOTS
	print("drop chance and armour pieces: ", r6, " ", armour.get("name", "?"))
	ok = ok and r6
	Gear.set_transmog(d, "chest", "verdant-warden")
	Gear.set_transmog(d, "legs", "no-such-set")
	var r7: bool = d.transmog.get("chest", "") == "verdant-warden" and not d.transmog.has("legs")
	var cleaned := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	r7 = r7 and cleaned.transmog.get("chest", "") == "verdant-warden" and cleaned.items.size() == d.items.size()
	print("transmog and a clean round trip: ", r7)
	ok = ok and r7
	# the Nexus court shops: a stock per day that stays put within the day and turns over, prices, a purchase into the bag
	# (Apex: 8 guns, 4 armour pieces and, since Dec 1, two mods)
	var apex := Gear.shop_stock("apex", 20000)
	var apex2 := Gear.shop_stock("apex", 20000)
	var apex3 := Gear.shop_stock("apex", 20001)
	var rusty := Gear.shop_stock("rusty", 20000)
	# Rusty Trigger (Nov 29): six boss epics, three hot rares, the week's exotic and the contraband
	var epics := rusty.filter(func(o): return o.kind == "weapon" and not o.get("hot", false) and not o.get("exotic", false))
	var hot := rusty.filter(func(o): return o.get("hot", false))
	var exo := rusty.filter(func(o): return o.get("exotic", false))
	var cb := rusty.filter(func(o): return o.kind == "contraband")
	var r8: bool = apex.size() == 14 and apex.filter(func(o): return o.kind == "mod").size() == 2 and str(apex) == str(apex2) and str(apex) != str(apex3) and epics.size() == 6 and hot.size() == 3 and exo.size() == 1 and cb.size() == Gear.CONTRABAND.size()
	for o in epics:
		r8 = r8 and o.rarity == "epic" and int(o.price) == 9750
	for o in hot:
		r8 = r8 and o.rarity == "rare" and int(o.price) == 2100
	r8 = r8 and exo[0].rarity == "exotic" and int(exo[0].price) == 30800
	# the exotic holds for the week, the epics turn over by the day
	var week := Gear.shop_stock("rusty", 20001).filter(func(o): return o.get("exotic", false))
	r8 = r8 and (int(20000 / 7) != int(20001 / 7) or week[0].name == exo[0].name)
	var dear: Dictionary = epics[0]
	var prof := { "nex": 2000 }
	var count: int = d.items.size()
	var refused := Gear.buy_offer(d, prof, "rusty", dear, 150.0)
	r8 = r8 and d.items.size() == count and int(prof.nex) == 2000 and refused.begins_with("Needs")
	prof.nex = 20000
	Gear.buy_offer(d, prof, "rusty", dear, 150.0)
	var bought: Dictionary = d.items[d.items.size() - 1]
	r8 = r8 and int(prof.nex) == 20000 - 9750 and int(bought.power) == 165 and bought.source == "Rusty Trigger" and Gear.equip(d, bought.id)
	# hot loot rolls at the operator's power, no shop bonus
	prof.nex = 5000
	Gear.buy_offer(d, prof, "rusty", hot[0], 150.0)
	r8 = r8 and int(d.items[d.items.size() - 1].power) == 150 and int(prof.nex) == 2900
	print("court shops (stock, prices, buying): ", r8)
	ok = ok and r8
	# contraband: bought once, kept, the pro skates need the street skates, a clean round trip keeps them
	var skates: Dictionary = cb.filter(func(o): return o.id == "skates")[0]
	var pro: Dictionary = cb.filter(func(o): return o.id == "skates-pro")[0]
	prof.nex = 20000
	var no_pro := Gear.buy_offer(d, prof, "rusty", pro, 150.0)
	var yes := Gear.buy_offer(d, prof, "rusty", skates, 150.0)
	var again := Gear.buy_offer(d, prof, "rusty", skates, 150.0)
	var r9: bool = no_pro.begins_with("Needs the") and yes.begins_with("Bought") and again.begins_with("You already") and int(prof.nex) == 17500
	r9 = r9 and Gear.has_contraband(d, "skates") and not Gear.has_contraband(d, "skates-pro")
	var round := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	r9 = r9 and Gear.has_contraband(round, "skates") and Gear.clean({ "contraband": ["skates", "nope"] }).contraband == ["skates"]
	print("contraband (once, needs, kept): ", r9)
	ok = ok and r9
	var ksd := Gear.fresh()
	Gear.add_keepsake(ksd, "pearls", "Pearl Jewellery", "A black pearl.", "Sunken Market")
	var ks_n := Gear.add_keepsake(ksd, "pearls", "Pearl Jewellery", "A black pearl.", "Sunken Market")
	var ks_round := Gear.clean(JSON.parse_string(JSON.stringify(ksd)))
	var r10: bool = ks_n == 2 and Gear.keepsake_count(ksd) == 2 and int(ks_round.keepsakes.pearls.count) == 2 and Gear.keepsake_count(Gear.fresh()) == 0
	r10 = r10 and Gear.clean({ "keepsakes": { "x": { "count": 0 }, "y": 5 } }).keepsakes.is_empty()
	print("keepsakes (count, survive the clean): ", r10)
	ok = ok and r10
	print("Gear store test: ", ok)
	quit(0 if ok else 1)
