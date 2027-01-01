extends SceneTree
## Destiny's inventory rules (gear_store.gd; owner, Dec 1: "do a inventory system like destiny"): 9 in the bag per slot,
## the Postmaster for the rest (21, oldest lost), the vault, LOCK, DISMANTLE (Nex + materials by rarity), INFUSE, and the
## cloud merge keeping a piece where the newer copy has it and never bringing back a dismantled one.
##   godot --headless --path godot-world-fracture --script res://tests/gear/inventory_test.gd
const Gear := preload("res://scripts/gear/gear_store.gd")
const Merge := preload("res://scripts/cloud/cloud_merge.gd")

var ok := true
func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _piece(d: Dictionary, slot: String, power: int, rarity := "legendary") -> Dictionary:
	var it := { "id": "t-%d" % int(d.next_id), "name": "Test %s %d" % [slot, int(d.next_id)], "slot": slot, "power": power,
		"rarity": rarity, "element": "BALLISTIC", "frame": "AUTO", "cls": "" }
	d.next_id = int(d.next_id) + 1
	d.items.append(it)
	return it

func _init() -> void:
	var d := Gear.fresh()
	var worn_primary := String(d.equipped.get("primary", ""))
	for i in 12:
		_piece(d, "primary", 100 + i)
	Gear.settle(d)
	check("a slot's bag holds 9 besides what's worn (%d)" % Gear.bag_count(d, "primary"), Gear.bag_count(d, "primary") == Gear.BAG_CAP)
	check("the rest wait at the Dead Drop (%d)" % d.postmaster.size(), d.postmaster.size() >= 3)
	check("the worn piece never moves", String(d.equipped.primary) == worn_primary and not Gear.item(d, worn_primary).is_empty())
	# the vault
	var bagged: Dictionary = Gear.in_slot(d, "primary").filter(func(it: Dictionary) -> bool: return not Gear.is_worn(d, String(it.id)))[0]
	check("a piece goes to the locker", Gear.to_vault(d, String(bagged.id)) == "" and Gear.find_any(d, String(bagged.id)).where == "vault")
	check("the worn piece can't", Gear.to_vault(d, worn_primary) != "")
	var post_one: Dictionary = (d.postmaster as Array).filter(func(it: Dictionary) -> bool: return it.slot == "primary")[0]
	check("with room again, the Dead Drop's primary comes to the bag", Gear.to_bag(d, String(post_one.id)) == "" and Gear.find_any(d, String(post_one.id)).where == "bag")
	check("the locker's one can't come back to a full bag", Gear.to_bag(d, String(bagged.id)) != "")
	# lock and dismantle
	var prof := { "nex": 0, "xp": 0 }
	Gear.set_locked(d, String(bagged.id), true)
	check("a locked piece won't dismantle", not bool(Gear.dismantle(d, prof, String(bagged.id)).ok))
	Gear.set_locked(d, String(bagged.id), false)
	var r := Gear.dismantle(d, prof, String(bagged.id))
	check("dismantling a legendary pays Nex, a module and a core (%s)" % str(r), bool(r.ok) and int(prof.nex) == 300 and Gear.material(d, "modules") == 1 and Gear.material(d, "cores") == 1)
	check("and it's gone", Gear.find_any(d, String(bagged.id)).is_empty() and String(bagged.id) in d.gone)
	check("the worn piece won't dismantle", not bool(Gear.dismantle(d, prof, worn_primary).ok))
	# infuse
	var low := _piece(d, "secondary", 90, "legendary")
	var high := _piece(d, "secondary", 140, "rare")
	Gear.settle(d)
	check("the stronger secondary can feed the weaker", Gear.infuse_fuel(d, String(low.id)).any(func(it: Dictionary) -> bool: return it.id == high.id))
	prof.nex = 100
	check("not without the Nex", not bool(Gear.infuse(d, prof, String(low.id), String(high.id)).ok))
	prof.nex = 2000
	r = Gear.infuse(d, prof, String(low.id), String(high.id))
	check("infused: the kept piece takes the power (%s)" % str(r), bool(r.ok) and int(Gear.find_any(d, String(low.id)).item.power) == 140)
	check("the fuel is used up, the module and Nex spent", Gear.find_any(d, String(high.id)).is_empty() and Gear.material(d, "modules") == 0 and int(prof.nex) == 1000)
	for i in 30:
		_piece(d, "helmet", 50)
	Gear.settle(d)
	check("the Dead Drop keeps 21 at most (oldest lost)", d.postmaster.size() == Gear.POSTMASTER_CAP)
	# save / load keeps it all
	var c := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	check("the save keeps the locker, the Dead Drop, materials and locks", c.postmaster.size() == d.postmaster.size() and Gear.material(c, "cores") == 1 and c.gone.size() == d.gone.size())
	# the cloud merge
	var older := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	var newer := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	var moving: Dictionary = Gear.in_slot(newer, "helmet").filter(func(it: Dictionary) -> bool: return not Gear.is_worn(newer, String(it.id)))[0]
	Gear.to_vault(newer, String(moving.id))
	var doomed: Dictionary = (newer.postmaster as Array)[0]
	Gear.dismantle(newer, prof, String(doomed.id))
	var m: Dictionary = Merge.merge({ "inventory": { "updated": 1, "data": older } }, { "inventory": { "updated": 2, "data": newer } })
	var md: Dictionary = m.inventory.data
	check("merged: the piece is where the newer copy put it, once", Gear.find_any(md, String(moving.id)).where == "vault"
		and md.items.filter(func(it: Dictionary) -> bool: return it.id == moving.id).is_empty())
	check("merged: the dismantled piece doesn't come back", Gear.find_any(md, String(doomed.id)).is_empty())
	# mods: unlocked for good, one per piece, the right kind only; the armour's add up into the feats
	var g2 := Gear.fresh()
	var wp := String(g2.equipped.primary)
	check("a locked mod won't go in", Gear.socket(g2, wp, "backup_mag") != "")
	check("unlocking a mod", Gear.unlock_mod(g2, "backup_mag") and not Gear.unlock_mod(g2, "backup_mag"))
	check("a weapon mod goes in a weapon", Gear.socket(g2, wp, "backup_mag") == "" and String(Gear.item(g2, wp).mod) == "backup_mag")
	Gear.unlock_mod(g2, "dampener")
	Gear.unlock_mod(g2, "resilience")
	check("an armour mod won't go in a weapon", Gear.socket(g2, wp, "dampener") != "")
	var chest := String(g2.equipped.chest)
	check("the chest takes Shock Padding", Gear.socket(g2, chest, "dampener") == "")
	var hull0 := Gear.hull_bonus(g2)
	var ci := { "id": "ci-1", "name": "Bond", "slot": "classItem", "power": 80, "mod": "resilience" }
	g2.items.append(ci)
	g2.equipped.classItem = "ci-1"
	check("Bulwark adds 15 hull to the armour's", is_equal_approx(float(Gear.armour_mods(g2).get("hull_add", 0.0)), 15.0) and Gear.hull_bonus(g2) >= 15.0)
	var feats := { "shield_delay": 1.0 }
	Gear.apply_mods(feats, g2)
	check("the dampener makes the feats take 10%% less (%s)" % str(feats), is_equal_approx(float(feats.get("taken", 1.0)), 0.9 * (1.0 - 0.012 * float(Gear.stat_totals(g2).resilience) / 10.0)))
	check("the loadout carries the gun's mod", Gear.loadout(g2)[0].mod == "backup_mag")
	var gun := preload("res://scripts/combat/weapons.gd").Gun.new("AUTO")
	gun.mag_bonus = 1.3
	check("Deep Magazine: a 32-round auto rifle holds %d" % gun.mag_max(), gun.mag_max() == 42)
	# a shop sells two mods a day
	var stock := Gear.shop_stock("apex", 100).filter(func(o: Dictionary) -> bool: return o.kind == "mod")
	check("Apex Gear has two mods today", stock.size() == 2)
	var pf := { "nex": 5000, "xp": 0 }
	var g3 := Gear.fresh()
	var said := Gear.buy_offer(g3, pf, "apex", stock[0], 100.0)
	check("buying one unlocks it (%s)" % said, Gear.owns_mod(g3, String(stock[0].id)) and int(pf.nex) == 5000 - Gear.MOD_PRICE)
	# collections
	Gear.settle(g3)
	var keys: Array = g3.collected.keys()
	check("Collections remembers what you've held (%d)" % keys.size(), keys.size() >= 5)
	var before := int(g3.next_id)
	said = Gear.pull_collection(g3, pf, String(keys[0]))
	check("a fresh copy from Collections, for Nex (%s)" % said, said == "" and int(g3.next_id) == before + 1)
	pf.nex = 0
	check("not without the Nex", Gear.pull_collection(g3, pf, String(keys[0])) != "")
	var c2 := Gear.clean(JSON.parse_string(JSON.stringify(g3)))
	check("the save keeps mods and Collections", c2.mods.size() == 1 and c2.collected.size() == g3.collected.size())
	# armour stats (owner, Dec 1: "make more like destiny")
	var g4 := Gear.fresh()
	var helm := _piece(g4, "helmet", 120)
	var r1 := Gear.piece_stats(helm)
	check("an armour piece rolls six stats (%s)" % str(r1), r1.size() == 6)
	check("the same piece always rolls the same", Gear.piece_stats(helm) == r1)
	var tot := 0
	var in_range := true
	for k in r1:
		tot += int(r1[k])
		in_range = in_range and int(r1[k]) >= 0 and int(r1[k]) <= 30
	# Armor 3.0 (Jan 1): a legendary piece with no tier of its own is Tier 4, 65..72
	check("each stat 0..30, the total in Tier 4's band (%d)" % tot, in_range and tot >= 65 and tot <= 72)
	var bands_ok := true
	for i in 200:
		var t := Gear.piece_total({ "id": "x%d" % i, "slot": "legs", "rarity": "exotic" })
		bands_ok = bands_ok and t >= 73 and t <= 75
	check("200 exotic rolls stay in Tier 5's band", bands_ok)
	check("weapons have no armour stats", Gear.piece_stats({ "id": "w", "slot": "primary" }).is_empty())
	helm.stats = { "mobility": 30, "resilience": 30, "recovery": 30, "discipline": 30, "intellect": 30, "strength": 30 }
	Gear.equip(g4, String(helm.id))
	var tot4 := Gear.stat_totals(g4)
	check("worn pieces add up, capped at 200 (%s)" % str(tot4), int(tot4.mobility) >= 30 and int(tot4.mobility) <= 200)
	check("the tens for the bars", Gear.stat_tier(47) == 4 and Gear.stat_tier(100) == 10 and Gear.stat_tier(250) == 20)
	var f4 := {}
	Gear.apply_stats(f4, g4)
	var t4 := Gear.stat_tiers(g4)
	check("Surge charges the super (%s)" % str(f4.super), is_equal_approx(float(f4.super), 1.0 + 0.04 * float(Gear.stat_totals(g4).intellect) / 10.0) and float(f4.super) > 1.0)
	check("Bulwark takes less damage", float(f4.taken) < 1.0)
	check("Stride runs faster", float(f4.speed) > 1.0)
	var f5 := {}
	Gear.apply_mods(f5, g4)
	check("apply_mods carries the stats too", is_equal_approx(float(f5.get("grenade_rate", 1.0)), float(f4.grenade_rate)))
	check("Bulwark adds hull", Gear.stat_hull(g4) > 0.0)
	# loadouts (owner, Dec 1: "start" → Loadouts)
	var g6 := Gear.fresh()
	var p1 := _piece(g6, "primary", 140)
	var p2 := _piece(g6, "primary", 150)
	Gear.unlock_mod(g6, "loader")
	Gear.equip(g6, String(p1.id))
	Gear.socket(g6, String(p1.id), "loader")
	var sub := { "id": "frost", "class_ability": "bulwark", "aspects": ["shatterpoint", "rimefang"], "fragments": ["whisper_rime"] }
	Gear.save_loadout(g6, 0, "FROST · Test", sub, "coldsnap", "goliath")
	check("six loadout slots, the first saved", Gear.loadout_slots(g6).size() == Gear.LOADOUT_CAP and String(g6.loadouts[0].name) == "FROST · Test")
	Gear.equip(g6, String(p2.id))
	Gear.socket(g6, String(p1.id), "")
	Gear.to_vault(g6, String(p1.id))
	var r6 := Gear.apply_loadout(g6, 0)
	check("putting it on brings the primary back from the locker and wears it", bool(r6.ok) and String(g6.equipped.primary) == String(p1.id) and String(Gear.find_any(g6, String(p1.id)).where) == "bag")
	check("with its mod back in", String(Gear.item(g6, String(p1.id)).get("mod", "")) == "loader")
	check("and hands back the subclass build and grenade", r6.sub == sub and r6.grenade == "coldsnap" and int(r6.missing) == 0)
	var pf6 := { "nex": 0 }
	Gear.to_vault(g6, String(p2.id))
	Gear.save_loadout(g6, 1, "Two", sub, "", "goliath")
	Gear.dismantle(g6, pf6, String((g6.vault[0] as Dictionary).id))
	Gear.equip(g6, String(Gear.in_slot(g6, "primary")[0].id))
	g6.loadouts[1].equipped.primary = String(p2.id)
	check("a piece dismantled since is counted missing", int(Gear.apply_loadout(g6, 1).missing) == 1)
	check("an empty slot does nothing", not bool(Gear.apply_loadout(g6, 4).ok))
	var c6 := Gear.clean(JSON.parse_string(JSON.stringify(g6)))
	check("the save keeps the loadouts", (c6.loadouts as Array).size() == Gear.LOADOUT_CAP and String(c6.loadouts[0].name) == "FROST · Test")
	print("Inventory test: ", ok)
	quit(0 if ok else 1)
