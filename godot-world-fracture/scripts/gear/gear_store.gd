extends RefCounted
## The operator's gear (the Dec 4 plan, phase 3): the bag and the worn slots, saved to user://inventory.json, over the web game's
## catalogues exported to data/gear.json (bun scripts/export-godot-gear.ts). Rules are the web game's (src/game/inventory.ts,
## weapon-meta.ts): an item is {id, name, slot, power, level, element, frame, cls, set?}; weapon slots primary / secondary /
## heavy / melee, armour slots helmet / chest / gauntlets / legs / classItem; a weapon's damage multiplier is
## 1 + (power − 100) / 500 capped at 1.7; operator power is the worn average plus the level. Transmog remembers which armour
## set's look a slot wears (the numbers never change). Drops come from the catalogue's loot and boss pools. Pure: the save is
## a Dictionary passed in and out, so tests/gear/gear_store_test.gd runs headless.

const PATH := "user://inventory.json"
const DATA := "res://data/gear.json"
const WEAPON_SLOTS := ["primary", "secondary", "heavy", "melee"]
const ARMOR_SLOTS := ["helmet", "chest", "gauntlets", "legs", "classItem"]
const SLOT_NAME := { "primary": "Kinetic", "secondary": "Energy", "heavy": "Power", "melee": "Melee", "helmet": "Helmet", "chest": "Chest", "gauntlets": "Gauntlets", "legs": "Legs", "classItem": "Class Item" }
const DAMAGE_CAP := 1.7
const LEVEL_POWER := 2.0

static var _data: Dictionary = {}
static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
	return _data

## a fresh save: the starting loadout worn
static func fresh() -> Dictionary:
	var items: Array = []
	var equipped := {}
	for g in data().get("starter", []):
		var it: Dictionary = (g as Dictionary).duplicate()
		items.append(it)
		equipped[it.slot] = it.id
	return { "items": items, "equipped": equipped, "transmog": {}, "outfit": "", "next_id": 1, "outfits": [], "furniture": [], "caches": {}, "chests": {} }

static func load_save() -> Dictionary:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.has("items"):
			return clean(d)
	return fresh()

static func save(d: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

## drops unknown slots and dangling equips
static func clean(d: Dictionary) -> Dictionary:
	var out := { "items": [], "equipped": {}, "transmog": {}, "outfit": str(d.get("outfit", "")), "next_id": int(d.get("next_id", 1)), "outfits": [], "furniture": [], "pending_nex": maxi(0, int(d.get("pending_nex", 0))), "caches": {}, "chests": {} }
	for kind in d.get("caches", {}):
		if CACHES.has(kind) and int(d.caches[kind]) > 0:
			out.caches[kind] = int(d.caches[kind])
	var ch: Variant = d.get("chests", {})
	if ch is Dictionary and ch.has("day"):
		out.chests = { "day": int(ch.day), "opened": (ch.get("opened", []) as Array).filter(func(x: Variant) -> bool: return x is String) }
	for o in d.get("outfits", []):
		if o is String and not outfit(o).is_empty() and o not in out.outfits:
			out.outfits.append(o)
	for fid in d.get("furniture", []):
		if fid is String and not furniture(fid).is_empty() and fid not in out.furniture:
			out.furniture.append(fid)
	if out.outfit != "" and out.outfit not in out.outfits:
		out.outfit = ""
	for it in d.get("items", []):
		if it is Dictionary and it.has("id") and (it.get("slot", "") in WEAPON_SLOTS or it.get("slot", "") in ARMOR_SLOTS):
			out.items.append(it)
	for slot in d.get("equipped", {}):
		var id: String = str(d.equipped[slot])
		var it := item(out, id)
		if not it.is_empty() and it.slot == slot:
			out.equipped[slot] = id
	for slot in d.get("transmog", {}):
		if slot in ARMOR_SLOTS and not armor_set(str(d.transmog[slot])).is_empty():
			out.transmog[slot] = str(d.transmog[slot])
	return out

static func item(d: Dictionary, id: String) -> Dictionary:
	for it in d.items:
		if it.id == id:
			return it
	return {}

static func worn(d: Dictionary, slot: String) -> Dictionary:
	return item(d, str(d.equipped.get(slot, ""))) if d.equipped.has(slot) else {}

static func in_slot(d: Dictionary, slot: String) -> Array:
	var out: Array = []
	for it in d.items:
		if it.slot == slot:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.power) > int(b.power))
	return out

static func equip(d: Dictionary, id: String) -> bool:
	var it := item(d, id)
	if it.is_empty():
		return false
	d.equipped[it.slot] = id
	return true

static func unequip(d: Dictionary, slot: String) -> void:
	d.equipped.erase(slot)

## the look an armour slot wears: a set id, or "" for the piece's own
static func set_transmog(d: Dictionary, slot: String, set_id: String) -> void:
	if set_id == "" or armor_set(set_id).is_empty():
		d.transmog.erase(slot)
	else:
		d.transmog[slot] = set_id

static func armor_set(id: String) -> Dictionary:
	for s in data().get("armorSets", []):
		if s.id == id:
			return s
	return {}

## a weapon's damage multiplier from its power (inventory.ts weaponDamageMultiplier)
static func damage_mult(power: float) -> float:
	return minf(DAMAGE_CAP, 1.0 + maxf(0.0, power - 100.0) / 500.0)

## operator power: the worn average (90 with nothing on) plus 2 a level (weapon-meta.ts operatorPower)
static func operator_power(d: Dictionary, level := 1) -> float:
	var ps: Array = []
	for slot in d.equipped:
		var it := worn(d, slot)
		if not it.is_empty():
			ps.append(float(it.power))
	var avg := 90.0
	if not ps.is_empty():
		avg = 0.0
		for p in ps:
			avg += p
		avg /= ps.size()
	return avg + LEVEL_POWER * (maxi(1, level) - 1)

## hull bonus from the worn armour: +1 hull for every 5 power the average piece has over 75
static func hull_bonus(d: Dictionary) -> float:
	var ps: Array = []
	for slot in ARMOR_SLOTS:
		var it := worn(d, slot)
		if not it.is_empty():
			ps.append(float(it.power))
	if ps.is_empty():
		return 0.0
	var avg := 0.0
	for p in ps:
		avg += p
	avg /= ps.size()
	return maxf(0.0, (avg - 75.0) / 5.0)

## the model a weapon item shows (data/weapon_models.json): its own by name, the exotic model for an exotic rifle, else
## one of its frame's models picked by its name (the same item always looks the same); "" = the frame's default
const WEAPON_MODELS := "res://data/weapon_models.json"
const WEAPON_DIR := "res://models/weapons/"
static var _wm: Dictionary = {}
static func model_for(it: Dictionary) -> String:
	if _wm.is_empty():
		var f := FileAccess.open(WEAPON_MODELS, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_wm = d if d is Dictionary else { "frames": {} }
	var name := str(it.get("name", ""))
	var pick := ""
	if (_wm.get("names", {}) as Dictionary).has(name):
		pick = str(_wm.names[name])
	elif rarity(it) == "exotic" and str(it.get("frame", "")) in (_wm.get("exotic", {}).get("frames", []) as Array):
		pick = str(_wm.exotic.file)
	else:
		var key := "melee" if str(it.get("slot", "")) == "melee" else str(it.get("frame", ""))
		var list: Array = (_wm.get("frames", {}) as Dictionary).get(key, [])
		var have: Array = list.filter(func(m: Variant) -> bool: return ResourceLoader.exists(WEAPON_DIR + str(m)))
		if not have.is_empty():
			pick = str(have[absi(hash(name)) % have.size()])
	return pick if pick != "" and ResourceLoader.exists(WEAPON_DIR + pick) else ""

## the worn weapons the gun list carries: [{slot, name, frame, power, mult, cls}] in slot order
static func loadout(d: Dictionary) -> Array:
	var out: Array = []
	for slot in ["primary", "secondary", "heavy"]:
		var it := worn(d, slot)
		if not it.is_empty():
			out.append({ "slot": slot, "id": it.id, "name": it.name, "frame": str(it.get("frame", "AUTO")), "power": float(it.power), "mult": damage_mult(float(it.power)), "cls": str(it.get("cls", "")), "model": model_for(it) })
	return out

## a drop from the catalogue: enemies roll the loot pool, elites and bosses the boss pool too; `roll` is one uniform 0..1.
## Chance 18% / 40% / 100%; the power band sits around the operator's own. A third of drops are armour; a weapon drop picks
## its slot first by WEAPON_WEIGHT (the catalogue's loot pool is half melee and has only three Energy / Power guns, so
## picking straight from it left the gun slots that matter in a fight almost never upgraded — Nov 28 loot check). Every
## drop carries a rarity. A full bag (BAG_MAX) scraps its weakest unworn piece for Nex (pending_nex, paid on the next
## inventory visit). Returns the item added, or {} for no drop.
const WEAPON_WEIGHT := { "primary": 40.0, "secondary": 25.0, "heavy": 20.0, "melee": 15.0 }
const BAG_MAX := 150
const RARITY_ORDER := ["common", "uncommon", "rare", "epic", "exotic"]
const RARITY_COLOR := { "common": Color(0.82, 0.84, 0.86), "uncommon": Color(0.45, 0.85, 0.5), "rare": Color(0.4, 0.65, 1.0), "epic": Color(0.75, 0.45, 1.0), "exotic": Color(1.0, 0.82, 0.3) }
static func roll_drop(d: Dictionary, source: String, roll: float, op_power: float, rng_seed: int) -> Dictionary:
	var chance := 1.0 if source == "boss" else (0.4 if source == "elite" else 0.18)
	if roll >= chance:
		return {}
	var by_slot := {}
	for w in data().get("weapons", []):
		if w.via == "loot" or (source != "enemy" and w.via == "boss"):
			if not by_slot.has(w.slot):
				by_slot[w.slot] = []
			by_slot[w.slot].append(w)
	var sets: Array = data().get("armorSets", [])
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var it: Dictionary
	if (r.randf() < 0.33 or by_slot.is_empty()) and not sets.is_empty():
		var s: Dictionary = sets[r.randi() % sets.size()]
		var slot: String = ARMOR_SLOTS[r.randi() % ARMOR_SLOTS.size()]
		var rar := "epic" if source == "boss" else ("rare" if source == "elite" or r.randf() < 0.5 else "uncommon")
		it = { "name": s.pieces[slot], "slot": slot, "element": s.element, "set": s.id, "frame": "", "cls": "", "rarity": rar }
	elif not by_slot.is_empty():
		var total := 0.0
		for sl in by_slot:
			total += float(WEAPON_WEIGHT.get(sl, 10.0))
		var pick := r.randf() * total
		var slot := ""
		for sl in by_slot:
			slot = sl
			pick -= float(WEAPON_WEIGHT.get(sl, 10.0))
			if pick < 0.0:
				break
		var pool: Array = by_slot[slot]
		var w: Dictionary = pool[r.randi() % pool.size()]
		it = { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": str(w.get("rarity", "rare")) }
	else:
		return {}
	it.id = "drop-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = int(clampf(op_power + r.randf_range(-15.0, 25.0) + (20.0 if source == "boss" else 0.0), 80.0, 500.0))
	it.level = 1
	it.source = "Drop"
	d.items.append(it)
	_trim_bag(d, it.id)
	return it

## a piece's rarity, lower case ("" items from older saves count as rare)
static func rarity(it: Dictionary) -> String:
	var r := str(it.get("rarity", "")).to_lower()
	return r if r in RARITY_ORDER else "rare"

static func rarity_color(it: Dictionary) -> Color:
	return RARITY_COLOR[rarity(it)]

## what scrapping a piece pays: 10 Nex + a fifth of its power, doubled for epic, four times for exotic
static func scrap_value(it: Dictionary) -> int:
	var mult := { "common": 1.0, "uncommon": 1.0, "rare": 1.25, "epic": 2.0, "exotic": 4.0 }
	return int(round((10.0 + float(it.get("power", 0)) / 5.0) * float(mult[rarity(it)])))

static func is_worn(d: Dictionary, id: String) -> bool:
	for slot in d.equipped:
		if str(d.equipped[slot]) == id:
			return true
	return false

## scraps an unworn piece into the profile's Nex; returns the Nex paid (0: worn or unknown, kept)
static func scrap(d: Dictionary, profile: Dictionary, id: String) -> int:
	var it := item(d, id)
	if it.is_empty() or is_worn(d, id):
		return 0
	d.items.erase(it)
	var nex := scrap_value(it)
	profile.nex = int(profile.get("nex", 0)) + nex
	return nex

## the bag past BAG_MAX: the weakest unworn non-exotic piece (never `keep`) goes, its scrap value banked in pending_nex
static func _trim_bag(d: Dictionary, keep: String) -> void:
	while d.items.size() > BAG_MAX:
		var worst: Dictionary = {}
		for x in d.items:
			if x.id == keep or is_worn(d, x.id) or rarity(x) == "exotic":
				continue
			if worst.is_empty() or int(x.power) < int(worst.power):
				worst = x
		if worst.is_empty():
			return
		d.items.erase(worst)
		d.pending_nex = int(d.get("pending_nex", 0)) + scrap_value(worst)

## pays the bag's auto-scrap Nex into the profile; returns what it paid
static func claim_pending(d: Dictionary, profile: Dictionary) -> int:
	var n := int(d.get("pending_nex", 0))
	if n > 0:
		profile.nex = int(profile.get("nex", 0)) + n
		d.pending_nex = 0
	return n

# --------------------------------------------------------------------------------------------- caches and chests
## Loot boxes (owner, Nov 28: "Make loot boxes" → world chests + earned caches; no real money, nothing sold): a cache is a
## sealed box in the bag (`caches` in inventory.json: kind → count) opened from the inventory, or the contents of a world
## chest (scripts/loot/loot_chests.gd) opened where it stands. Opening rolls `items` pieces through roll_drop (the first
## from `best`, the rest from `pool`) at `bonus` power over the operator, plus a Nex purse the caller pays through
## Progression.grant(…, "cache", …). Earned: a Supply Cache every level, a Fracture Cache every fifth (Progression.grant
## banks them in the profile's `caches_earned`, claim_caches moves them into the bag), an Elite Cache per quest.
const CACHES := {
	"supply": { "name": "Supply Cache", "items": 2, "pool": "enemy", "best": "elite", "bonus": 0.0, "nex": [60, 120], "color": Color(0.4, 0.65, 1.0) },
	"elite": { "name": "Elite Cache", "items": 3, "pool": "elite", "best": "boss", "bonus": 5.0, "nex": [150, 260], "color": Color(0.75, 0.45, 1.0) },
	"fracture": { "name": "Fracture Cache", "items": 3, "pool": "boss", "best": "boss", "bonus": 15.0, "nex": [320, 520], "color": Color(1.0, 0.82, 0.3) },
}
const CACHE_ORDER := ["fracture", "elite", "supply"]

static func cache_count(d: Dictionary, kind: String) -> int:
	return int((d.get("caches", {}) as Dictionary).get(kind, 0))

static func add_cache(d: Dictionary, kind: String, n := 1) -> void:
	if not CACHES.has(kind):
		return
	var c: Dictionary = d.get("caches", {})
	c[kind] = maxi(0, int(c.get(kind, 0)) + n)
	d.caches = c

## the boxes Progression banked in the profile (level-ups) move into the bag; returns [kind, …] moved
static func claim_caches(d: Dictionary, profile: Dictionary) -> Array:
	var moved: Array = []
	var earned: Dictionary = profile.get("caches_earned", {})
	for kind in earned:
		var n := int(earned[kind])
		if n > 0 and CACHES.has(kind):
			add_cache(d, kind, n)
			for i in n:
				moved.append(kind)
	profile.caches_earned = {}
	return moved

## rolls a box's contents into the bag: { name, kind, items: [item…], nex } ({} for an unknown kind). Does not spend a
## cache from the bag: open_cache does that.
static func roll_cache(d: Dictionary, kind: String, op_power: float, rng_seed: int) -> Dictionary:
	if not CACHES.has(kind):
		return {}
	var c: Dictionary = CACHES[kind]
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var got: Array = []
	for i in int(c.items):
		var src := String(c.best) if i == 0 else String(c.pool)
		var it := roll_drop(d, src, 0.0, op_power + float(c.bonus), r.randi())
		if not it.is_empty():
			it.source = String(c.name)
			got.append(it)
	return { "name": String(c.name), "kind": kind, "items": got, "nex": r.randi_range(int(c.nex[0]), int(c.nex[1])) }

## opens one of the bag's caches of `kind`: {} when there is none
static func open_cache(d: Dictionary, kind: String, op_power: float, rng_seed: int) -> Dictionary:
	if cache_count(d, kind) <= 0:
		return {}
	add_cache(d, kind, -1)
	return roll_cache(d, kind, op_power, rng_seed)

## world chests refill each day: `chests` = { day, opened: [id…] } in inventory.json
static func chest_opened(d: Dictionary, id: String, day: int) -> bool:
	var c: Dictionary = d.get("chests", {})
	return int(c.get("day", -1)) == day and id in (c.get("opened", []) as Array)

static func mark_chest(d: Dictionary, id: String, day: int) -> void:
	var c: Dictionary = d.get("chests", {})
	if int(c.get("day", -1)) != day:
		c = { "day": day, "opened": [] }
	var o: Array = c.get("opened", [])
	if id not in o:
		o.append(id)
	c.opened = o
	d.chests = c

# --------------------------------------------------------------------------------------------- shops (the mall)
const PROFILE := "user://profile.json"
## Haven Home's catalogue: furnishings for Apartment 12-04, by the room slot each fills
const FURNITURE := [
	{ "id": "sofa-loft", "name": "Loft Sofa", "slot": "sofa", "price": 650, "blurb": "Low grey three-seater." },
	{ "id": "sofa-velvet", "name": "Velvet Chesterfield", "slot": "sofa", "price": 1400, "blurb": "Deep green, brass studs." },
	{ "id": "table-glass", "name": "Glass Coffee Table", "slot": "table", "price": 380, "blurb": "Smoked glass on steel." },
	{ "id": "table-oak", "name": "Oak Slab Table", "slot": "table", "price": 720, "blurb": "Live edge, waxed." },
	{ "id": "lamp-arc", "name": "Arc Floor Lamp", "slot": "lamp", "price": 240, "blurb": "Brushed steel, warm white." },
	{ "id": "lamp-neon", "name": "Neon Tube Lamp", "slot": "lamp", "price": 310, "blurb": "Nexus pink, dimmable." },
	{ "id": "rug-wool", "name": "Wool Rug", "slot": "rug", "price": 290, "blurb": "Oatmeal, hand-loomed." },
	{ "id": "rug-circuit", "name": "Circuit Rug", "slot": "rug", "price": 420, "blurb": "Black with cyan traces." },
	{ "id": "art-skyline", "name": "Nexus Skyline Print", "slot": "art", "price": 180, "blurb": "The towers at night." },
	{ "id": "art-fracture", "name": "First Light", "slot": "art", "price": 560, "blurb": "The Fracture in oils." },
	{ "id": "plant-fern", "name": "Tree Fern", "slot": "plant", "price": 140, "blurb": "Veridan Forest stock." },
	{ "id": "bed-platform", "name": "Platform Bed", "slot": "bed", "price": 980, "blurb": "Walnut, linen." },
]

static func outfit(id: String) -> Dictionary:
	for o in data().get("outfits", []):
		if o.id == id:
			return o
	return {}

static func furniture(id: String) -> Dictionary:
	for f in FURNITURE:
		if f.id == id:
			return f
	return {}

static func profile_load() -> Dictionary:
	var p := { "xp": 0, "nex": 0, "level": 1 }
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			p.merge(d, true)
	return p

static func profile_save(p: Dictionary) -> void:
	var f := FileAccess.open(PROFILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p))

## buys an outfit with the profile's Nex and wears it; returns a line for the shop. Already owned: just wears it.
static func buy_outfit(d: Dictionary, profile: Dictionary, id: String) -> String:
	var o := outfit(id)
	if o.is_empty():
		return "No such outfit"
	if id in d.outfits:
		d.outfit = id
		return "Wearing " + String(o.name)
	if o.price == null:
		return "%s isn't for sale: %s" % [o.name, o.source]
	var price := int(o.price)
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	d.outfits.append(id)
	d.outfit = id
	return "Bought %s · -%d Nex" % [o.name, price]

static func wear_outfit(d: Dictionary, id: String) -> bool:
	if id == "":
		d.outfit = ""
		return true
	if id not in d.outfits:
		return false
	d.outfit = id
	return true

static func buy_furniture(d: Dictionary, profile: Dictionary, id: String) -> String:
	var f := furniture(id)
	if f.is_empty():
		return "No such piece"
	if id in d.furniture:
		return "%s is already in the apartment" % f.name
	var price := int(f.price)
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	d.furniture.append(id)
	return "Bought %s · -%d Nex · delivered to Apartment 12-04" % [f.name, price]

# --------------------------------------------------------------------------------------------- the Nexus court shops
## Apex Gear (the Nexus avenue's gear shop) and Rusty Trigger (the black market in the alley off tile 1): weapons from the
## catalogue and armour pieces from the sets, a stock that turns over each day. Apex sells shop and loot weapons up to
## rare plus armour; Rusty Trigger a few boss-pool epics at a mark-up and a better power roll. An item bought is a new
## item in the bag at the operator's power plus the shop's bonus, like a drop.
const RARITY_PRICE := { "common": 600, "uncommon": 1400, "rare": 3000, "epic": 6500, "exotic": 14000 }
const ARMOR_PRICE := 1800
const SHOPS := {
	"apex": { "name": "Apex Gear", "weapons": 8, "armor": 4, "rarities": ["common", "uncommon", "rare"], "via": ["shop", "loot"], "markup": 1.0, "bonus": 5 },
	"rusty": { "name": "Rusty Trigger", "weapons": 4, "armor": 0, "rarities": ["epic"], "via": ["boss"], "markup": 1.5, "bonus": 15 },
}

static func _daily_order(ids: Array, day: int, salt: String) -> Array:
	var keyed: Array = []
	for i in ids.size():
		keyed.append([hash("%s|%d|%s" % [salt, day, str(ids[i])]), i])
	keyed.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for kv in keyed:
		out.append(ids[kv[1]])
	return out

## today's offers: [{offer, name, slot, rarity, element, price, kind, …}]
static func shop_stock(shop: String, day: int) -> Array:
	var spec: Dictionary = SHOPS.get(shop, {})
	if spec.is_empty():
		return []
	var pool: Array = []
	for w in data().get("weapons", []):
		if String(w.rarity) in spec.rarities and String(w.via) in spec.via:
			pool.append(w)
	var out: Array = []
	for w in _daily_order(pool, day, shop).slice(0, int(spec.weapons)):
		out.append({ "offer": "w:" + String(w.id), "kind": "weapon", "name": w.name, "slot": w.slot, "rarity": w.rarity, "element": w.element, "frame": w.frame, "cls": w.cls,
			"price": int(round(float(RARITY_PRICE.get(String(w.rarity), 3000)) * float(spec.markup))) })
	if int(spec.armor) > 0:
		var pieces: Array = []
		for st in data().get("armorSets", []):
			for slot in ARMOR_SLOTS:
				pieces.append([st, slot])
		for pc in _daily_order(pieces, day, shop + "-armor").slice(0, int(spec.armor)):
			var st: Dictionary = pc[0]
			out.append({ "offer": "a:%s:%s" % [st.id, pc[1]], "kind": "armor", "name": st.pieces[pc[1]], "slot": pc[1], "rarity": "rare", "element": st.element, "set": st.id,
				"price": int(round(ARMOR_PRICE * float(spec.markup))) })
	return out

## buys one offer with the profile's Nex: the item lands in the bag at the operator's power + the shop's bonus
static func buy_offer(d: Dictionary, profile: Dictionary, shop: String, offer: Dictionary, op_power: float) -> String:
	var spec: Dictionary = SHOPS.get(shop, {})
	if spec.is_empty() or offer.is_empty():
		return "Not for sale"
	var price := int(offer.price)
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	var it := { "name": offer.name, "slot": offer.slot, "element": offer.element, "frame": str(offer.get("frame", "")), "cls": str(offer.get("cls", "")) }
	if offer.has("set"):
		it.set = offer.set
	if offer.kind == "weapon":
		it.rarity = offer.rarity
	it.id = "shop-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = int(clampf(op_power + float(spec.bonus), 80.0, 500.0))
	it.level = 1
	it.source = String(spec.name)
	d.items.append(it)
	return "Bought %s · %d power · -%d Nex" % [offer.name, int(it.power), price]

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)
