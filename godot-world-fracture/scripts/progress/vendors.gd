extends RefCounted
## HIGHWATCH's vendors (owner, Dec 1: the Destiny-style hub; Dec 2: original names — "what is a commander hale"). Each
## vendor is a ROLE first (the big sign over the counter: SPEARHEAD COMMAND, KILLBOX, WEAPONSMITH, ARMORER, HANGAR) with a
## person behind it. Pure rules over the profile's `vendors` ({ id: { rep, packages, bought: {day: [stock ids]} } }):
##   REPUTATION  every payment from a vendor's activities (progression.gd `grant`'s source) adds to its reputation; each
##               RANK_PTS is a rank (RANKS: Recruit → Apex); each rank up leaves a PACKAGE at the counter (a Legendary
##               cipher and Nex)
##   STOCK       each day each vendor sells STOCK pieces, the same for everyone that day (seeded by day and vendor) — the
##               weaponsmith weapons, the armorer armour, the rest a mix; the last one asks for a rank; bought pieces go to
##               the bag (the Dead Drop when the slot is full)
##   THE PEDDLER sells two Relic pieces, Friday to Monday only, no rank asked (`peddler_here`)
##   THE DECODER opens every cipher you carry in one go (character menu's decrypt, all at once)
## The hub itself is interiors.gd "tower"; the screens are front/vendor_screen.gd.

const Gear := preload("res://scripts/gear/gear_store.gd")

const VENDORS := {
	"vanguard": { "name": "COMMANDER IDRIS OKAFOR", "title": "SPEARHEAD COMMAND", "color": Color(0.45, 0.7, 1.0), "stock": "mixed",
		"line": "Runs the Spearhead: the ops into the Rift, world events, the job board and the bosses. Report in, take a cut.",
		"sources": { "strike": 120, "event": 70, "ops": 80, "boss": 90, "scenario": 70, "unique": 90 } },
	"crucible": { "name": "PITMASTER RHEA VORN", "title": "KILLBOX", "color": Color(1.0, 0.38, 0.32), "stock": "mixed",
		"line": "Keeps the Killbox and Fracture Royale. Win in her pit and she pays in steel.",
		"sources": { "killbox_win": 120, "killbox": 60, "royale": 100, "army": 70 } },
	"gunsmith": { "name": "IRIS KADE", "title": "WEAPONSMITH", "color": Color(1.0, 0.66, 0.28), "stock": "weapons",
		"line": "Tests and sells weapons. Bring back bounties and caches and she opens the good racks.",
		"sources": { "bounty": 60, "cache": 50, "quest": 50, "mission": 60 } },
	"armorer": { "name": "TEO BRANDT", "title": "ARMORER", "color": Color(0.55, 0.9, 0.75), "stock": "armour",
		"line": "Fits armour off the deep runs. Dungeons, raids and the dead city's vaults keep his bench busy.",
		"sources": { "dungeon": 110, "raid": 150, "cache": 30 } },
	"street": { "name": "MAGS DELGADO", "title": "HANGAR", "color": Color(0.98, 0.86, 0.2), "stock": "mixed",
		"line": "Keeps the hangar: races, skates, the Skyways and the street's own life. She knows every engine in the city.",
		"sources": { "race": 70, "street_race": 70, "skate": 50, "skyways": 60, "life": 30 } },
}
const ORDER := ["vanguard", "crucible", "gunsmith", "armorer", "street"]
## the weekend trader (no reputation: a stock of Relics on Friday to Monday)
const PEDDLER := { "name": "THE PEDDLER", "title": "WEEKEND TRADER", "color": Color(0.85, 0.6, 1.0),
	"line": "Turns up Friday, gone by Tuesday. Never says where from. Two Relics, no questions." }
const DECODER := { "name": "NIMA SATO", "title": "CIPHER DECODER", "color": Color(0.5, 0.85, 1.0),
	"line": "Cracks ciphers. Hand them all over and she opens them at once." }
const RANK_PTS := 500
const RANKS := ["RECRUIT I", "RECRUIT II", "RECRUIT III", "OPERATIVE I", "OPERATIVE II", "OPERATIVE III", "VETERAN I", "VETERAN II", "ELITE", "PARAGON", "APEX"]
const PACKAGE_NEX := 250
const STOCK := 3
const PRICE := { "epic": 1200, "legendary": 2400, "exotic": 6000 }
const RANK_FOR_LAST := 2           # the last piece of the day asks for this rank (index into RANKS)

static func day_index(now_unix: int = -1) -> int:
	return int((now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())) / 86400)

static func _state(p: Dictionary, id: String) -> Dictionary:
	if not p.has("vendors") or not (p.vendors is Dictionary):
		p.vendors = {}
	if not p.vendors.has(id):
		p.vendors[id] = { "rep": 0, "packages": 0, "bought": {} }
	return p.vendors[id]

static func rep(p: Dictionary, id: String) -> int:
	return int(_state(p, id).rep)

static func rank(p: Dictionary, id: String) -> int:
	return mini(int(rep(p, id) / RANK_PTS), RANKS.size() - 1)

static func rank_name(p: Dictionary, id: String) -> String:
	return String(RANKS[rank(p, id)])

## progress into the current rank: (points in, points per rank)
static func rank_progress(p: Dictionary, id: String) -> Vector2i:
	if rank(p, id) >= RANKS.size() - 1:
		return Vector2i(RANK_PTS, RANK_PTS)
	return Vector2i(rep(p, id) % RANK_PTS, RANK_PTS)

static func packages(p: Dictionary, id: String) -> int:
	return int(_state(p, id).packages)

## progression.gd `grant`: a payment's source moves the vendor that owns it. Returns toast lines (a rank up)
static func reputation(p: Dictionary, source: String) -> Array:
	var out: Array = []
	for id in ORDER:
		var pts := int((VENDORS[id].sources as Dictionary).get(source, 0))
		if pts <= 0:
			continue
		var st := _state(p, id)
		var before := rank(p, id)
		st.rep = int(st.rep) + pts
		var after := rank(p, id)
		if after > before:
			st.packages = int(st.packages) + (after - before)
			out.append("%s REPUTATION · %s — a package waits at Highwatch" % [String(VENDORS[id].title), String(RANKS[after])])
	return out

## collect a vendor's packages: a Legendary engram and PACKAGE_NEX each. Returns {n, nex, engrams: [items]}
static func collect(p: Dictionary, gear: Dictionary, id: String, op_power: float, rng_seed: int) -> Dictionary:
	var st := _state(p, id)
	var n := int(st.packages)
	var got: Array = []
	for k in n:
		var it := Gear.engram_of(gear, "legendary", op_power, rng_seed + k * 7919)
		if not it.is_empty():
			got.append(it)
	st.packages = 0
	p.nex = int(p.get("nex", 0)) + PACKAGE_NEX * n
	return { "n": n, "nex": PACKAGE_NEX * n, "engrams": got }

## today's stock for a vendor: STOCK pieces, the same for everyone that day. [{key, name, slot, rarity, element, price,
## rank (needed, -1 none), item (the piece as it would be given)}]
static func stock(id: String, op_power: float, now_unix: int = -1) -> Array:
	var day := day_index(now_unix)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s:%d" % [id, day])
	var weapons: Array = Gear.data().get("weapons", [])
	var sets: Array = Gear.data().get("armorSets", [])
	var out: Array = []
	for k in (2 if id == "peddler" else STOCK):
		var it := {}
		var rarity := "legendary" if k < STOCK - 1 else ("exotic" if r.randf() < 0.35 else "legendary")
		if id == "peddler":
			rarity = "exotic"
		var kind := String(VENDORS[id].stock) if VENDORS.has(id) else ("armour" if k == 1 else "weapons")
		var armour := kind == "armour" or (kind == "mixed" and k == 1)
		if armour and not sets.is_empty():
			var s: Dictionary = sets[r.randi() % sets.size()]
			var slot: String = Gear.ARMOR_SLOTS[r.randi() % Gear.ARMOR_SLOTS.size()]
			it = { "name": s.pieces[slot], "slot": slot, "element": s.element, "set": s.id, "frame": "", "cls": "", "rarity": rarity }
		else:
			var want := "exotic" if rarity == "exotic" else "epic"
			var pool: Array = weapons.filter(func(w: Dictionary) -> bool: return String(w.rarity) == want)
			if pool.is_empty():
				pool = weapons
			if pool.is_empty():
				continue
			var w: Dictionary = pool[r.randi() % pool.size()]
			it = { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": w.rarity }
			rarity = String(w.rarity) if String(w.rarity) == "exotic" else "legendary"
		it.power = int(clampf(op_power + 5.0 + r.randf_range(0.0, 10.0), 80.0, 500.0))
		it.level = 1
		it.source = String((VENDORS[id] if VENDORS.has(id) else PEDDLER).title).capitalize()
		out.append({ "key": "%s-%d-%d" % [id, day, k], "name": String(it.name), "slot": String(it.slot), "rarity": rarity,
			"element": String(it.get("element", "")), "price": int(PRICE.get(rarity, 2400)), "rank": RANK_FOR_LAST if k == STOCK - 1 and id != "peddler" else -1, "item": it })
	return out

static func bought(p: Dictionary, id: String, key: String, now_unix: int = -1) -> bool:
	var b: Dictionary = _state(p, id).bought
	return (b.get(str(day_index(now_unix)), []) as Array).has(key)

## buy one of today's pieces: pays, puts it in the bag (the Postmaster when the slot is full). "" or why it can't
static func buy(p: Dictionary, gear: Dictionary, id: String, row: Dictionary, now_unix: int = -1) -> String:
	if bought(p, id, String(row.key), now_unix):
		return "Already bought today."
	if int(row.rank) >= 0 and rank(p, id) < int(row.rank):
		return "Needs %s with %s." % [String(RANKS[int(row.rank)]), String(VENDORS[id].title).capitalize()]
	if int(p.get("nex", 0)) < int(row.price):
		return "Not enough Nex (%d)." % int(row.price)
	p.nex = int(p.nex) - int(row.price)
	var it: Dictionary = (row.item as Dictionary).duplicate(true)
	it.id = "buy-%d" % int(gear.get("next_id", 1))
	gear.next_id = int(gear.get("next_id", 1)) + 1
	gear.items.append(it)
	Gear.settle(gear)
	var st := _state(p, id)
	var day := str(day_index(now_unix))
	# only today's purchases are kept
	var keep: Array = (st.bought.get(day, []) as Array).duplicate()
	keep.append(String(row.key))
	st.bought = { day: keep }
	return ""

## the Postmaster's pieces into the bag, as many as fit. Returns how many moved
static func postmaster_collect(gear: Dictionary) -> int:
	var n := 0
	for it in (gear.get("postmaster", []) as Array).duplicate():
		if Gear.to_bag(gear, String(it.id)) == "":
			n += 1
	return n

## the time to the daily reset (seconds)
static func reset_in(now_unix: int = -1) -> int:
	var t := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	return 86400 - t % 86400

## the Peddler keeps Friday to Monday (UTC days of the week: Friday 5 … Monday 1)
static func peddler_here(now_unix: int = -1) -> bool:
	var t := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var wd := (int(t / 86400) + 4) % 7      # 1970-01-01 was a Thursday (4); Sunday 0
	return wd == 5 or wd == 6 or wd == 0 or wd == 1

## the Decoder: every cipher you carry opened at once. Returns the pieces (each to the bag, or the Dead Drop when full)
static func decode_all(gear: Dictionary) -> Array:
	var out: Array = []
	for it in Gear.sealed(gear):
		var got := Gear.decrypt(gear, String(it.id))
		if not got.is_empty():
			out.append(got)
	return out
