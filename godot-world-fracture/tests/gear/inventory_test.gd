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
		"rarity": rarity, "element": "KINETIC", "frame": "AUTO", "cls": "" }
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
	check("the rest wait at the Postmaster (%d)" % d.postmaster.size(), d.postmaster.size() >= 3)
	check("the worn piece never moves", String(d.equipped.primary) == worn_primary and not Gear.item(d, worn_primary).is_empty())
	# the vault
	var bagged: Dictionary = Gear.in_slot(d, "primary").filter(func(it: Dictionary) -> bool: return not Gear.is_worn(d, String(it.id)))[0]
	check("a piece goes to the vault", Gear.to_vault(d, String(bagged.id)) == "" and Gear.find_any(d, String(bagged.id)).where == "vault")
	check("the worn piece can't", Gear.to_vault(d, worn_primary) != "")
	var post_one: Dictionary = (d.postmaster as Array).filter(func(it: Dictionary) -> bool: return it.slot == "primary")[0]
	check("with room again, the Postmaster's primary comes to the bag", Gear.to_bag(d, String(post_one.id)) == "" and Gear.find_any(d, String(post_one.id)).where == "bag")
	check("the vault's one can't come back to a full bag", Gear.to_bag(d, String(bagged.id)) != "")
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
	check("the Postmaster keeps 21 at most (oldest lost)", d.postmaster.size() == Gear.POSTMASTER_CAP)
	# save / load keeps it all
	var c := Gear.clean(JSON.parse_string(JSON.stringify(d)))
	check("the save keeps the vault, the Postmaster, materials and locks", c.postmaster.size() == d.postmaster.size() and Gear.material(c, "cores") == 1 and c.gone.size() == d.gone.size())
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
	print("Inventory test: ", ok)
	quit(0 if ok else 1)
