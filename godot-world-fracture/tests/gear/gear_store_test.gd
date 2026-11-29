extends SceneTree
## gear_store.gd headless: the starter loadout, equip / unequip, power, the gun list, drops and transmog.
const Gear = preload("res://scripts/gear/gear_store.gd")

func _init() -> void:
	var ok := true
	var d := Gear.fresh()
	var r1: bool = d.items.size() == 5 and Gear.worn(d, "primary").name == "Vanguard MK-IV" and Gear.worn(d, "helmet").slot == "helmet"
	print("starter loadout worn: ", r1)
	ok = ok and r1
	var lo := Gear.loadout(d)
	var r2: bool = lo.size() == 2 and lo[0].frame == "AUTO" and absf(float(lo[0].mult) - 1.07) < 1e-3 and lo[0].name == "Vanguard MK-IV"
	print("gun list from the worn weapons: ", r2, " ", lo)
	ok = ok and r2
	var p0 := Gear.operator_power(d, 1)
	var r3: bool = absf(p0 - 92.0) < 1e-3 and absf(Gear.operator_power(d, 5) - 100.0) < 1e-3
	print("operator power: ", r3, " ", p0)
	ok = ok and r3
	# a sniper drop, worn, changes the primary's frame; unequipping empties the slot
	var it := Gear.roll_drop(d, "boss", 0.0, 150.0, 3)
	var tries := 0
	while (it.is_empty() or it.slot != "primary" or it.frame != "SNIPER") and tries < 200:
		it = Gear.roll_drop(d, "boss", 0.0, 150.0, 100 + tries)
		tries += 1
	var r4: bool = not it.is_empty() and it.frame == "SNIPER" and Gear.equip(d, it.id) and Gear.loadout(d)[0].frame == "SNIPER" and int(it.power) >= 120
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
	var apex := Gear.shop_stock("apex", 20000)
	var apex2 := Gear.shop_stock("apex", 20000)
	var apex3 := Gear.shop_stock("apex", 20001)
	var rusty := Gear.shop_stock("rusty", 20000)
	var r8: bool = apex.size() == 12 and str(apex) == str(apex2) and str(apex) != str(apex3) and rusty.size() == 4
	for o in rusty:
		r8 = r8 and o.rarity == "epic" and int(o.price) == 9750
	var prof := { "nex": 2000 }
	var dear: Dictionary = rusty[0]
	var count: int = d.items.size()
	var refused := Gear.buy_offer(d, prof, "rusty", dear, 150.0)
	r8 = r8 and d.items.size() == count and int(prof.nex) == 2000 and refused.begins_with("Needs")
	prof.nex = 20000
	Gear.buy_offer(d, prof, "rusty", dear, 150.0)
	var bought: Dictionary = d.items[d.items.size() - 1]
	r8 = r8 and int(prof.nex) == 20000 - 9750 and int(bought.power) == 165 and bought.source == "Rusty Trigger" and Gear.equip(d, bought.id)
	print("court shops (stock, prices, buying): ", r8)
	ok = ok and r8
	# the loot fixes (Nov 28): the weapon mix favours the gun slots, every drop has a rarity, scrapping pays and keeps
	# worn pieces, a full bag scraps its weakest unworn piece into pending Nex
	var dl := Gear.fresh()
	var counts := {}
	var rar_ok := true
	for i in 3000:
		var x := Gear.roll_drop(dl, "boss", 0.0, 150.0, 9000 + i)
		counts[x.slot] = int(counts.get(x.slot, 0)) + 1
		rar_ok = rar_ok and Gear.rarity(x) == str(x.get("rarity", "")).to_lower()
	var weapons := int(counts.get("primary", 0)) + int(counts.get("secondary", 0)) + int(counts.get("heavy", 0)) + int(counts.get("melee", 0))
	var r9: bool = rar_ok and float(counts.get("melee", 0)) / weapons < 0.22 and float(counts.get("secondary", 0)) / weapons > 0.18 and float(counts.get("heavy", 0)) / weapons > 0.13
	print("weapon mix and rarities: ", r9, " ", counts)
	ok = ok and r9
	var ds := Gear.fresh()
	var pf := { "nex": 0 }
	var worn_id: String = str(ds.equipped.primary)
	var spare := Gear.roll_drop(ds, "boss", 0.0, 150.0, 77)
	var paid_worn := Gear.scrap(ds, pf, worn_id)
	var paid := Gear.scrap(ds, pf, spare.id)
	var r10: bool = paid_worn == 0 and not Gear.item(ds, worn_id).is_empty() and paid == Gear.scrap_value(spare) and paid > 0 and int(pf.nex) == paid and Gear.item(ds, spare.id).is_empty()
	print("scrap pays and keeps worn pieces: ", r10, " +", paid)
	ok = ok and r10
	var db := Gear.fresh()
	for i in Gear.BAG_MAX + 10:
		Gear.roll_drop(db, "boss", 0.0, 150.0, 20000 + i)
	var still_worn := true
	for sl in db.equipped:
		still_worn = still_worn and not Gear.item(db, str(db.equipped[sl])).is_empty()
	var pend := int(db.get("pending_nex", 0))
	var pf2 := { "nex": 5 }
	var claimed := Gear.claim_pending(db, pf2)
	var kept := Gear.clean(JSON.parse_string(JSON.stringify({ "items": [], "equipped": {}, "pending_nex": 42 })))
	var r11: bool = db.items.size() == Gear.BAG_MAX and still_worn and pend > 0 and claimed == pend and int(pf2.nex) == 5 + pend and int(db.pending_nex) == 0 and int(kept.pending_nex) == 42
	print("full bag scraps its weakest piece: ", r11, " bag ", db.items.size(), " pending ", pend)
	ok = ok and r11
	# loot boxes (Nov 28): caches in the bag, earned on level-up, rolled into the bag; world chests once a day
	var dc := Gear.fresh()
	var prof2 := { "xp": 0, "nex": 0 }
	var Prog = load("res://scripts/progress/progression.gd")
	var g5: Dictionary = Prog.grant(prof2, "quest", 0, Prog.total_for_level(5), "test")
	var moved := Gear.claim_caches(dc, prof2)
	var r12: bool = g5.leveled and moved.size() == 4 and Gear.cache_count(dc, "supply") == 3 and Gear.cache_count(dc, "fracture") == 1 and (prof2.caches_earned as Dictionary).is_empty()
	var n0: int = dc.items.size()
	var opened := Gear.open_cache(dc, "fracture", 150.0, 5)
	r12 = r12 and opened.items.size() == 3 and dc.items.size() == n0 + 3 and Gear.cache_count(dc, "fracture") == 0 and int(opened.nex) >= 320 and int(opened.nex) <= 520
	for ci in opened.items:
		r12 = r12 and int(ci.power) >= 150 and ci.source == "Fracture Cache"
	r12 = r12 and Gear.open_cache(dc, "fracture", 150.0, 6).is_empty()
	var dc2 := Gear.clean(JSON.parse_string(JSON.stringify(dc)))
	r12 = r12 and Gear.cache_count(dc2, "supply") == 3
	print("caches: earned on level-up, opened into the bag: ", r12, " ", moved)
	ok = ok and r12
	var dch := Gear.fresh()
	Gear.mark_chest(dch, "street:a", 100)
	var r13: bool = Gear.chest_opened(dch, "street:a", 100) and not Gear.chest_opened(dch, "street:b", 100) and not Gear.chest_opened(dch, "street:a", 101)
	Gear.mark_chest(dch, "street:b", 101)
	r13 = r13 and not Gear.chest_opened(dch, "street:a", 101) and Gear.chest_opened(Gear.clean(JSON.parse_string(JSON.stringify(dch))), "street:b", 101)
	print("world chests refill each day: ", r13)
	ok = ok and r13
	print("Gear store test: ", ok)
	quit(0 if ok else 1)
