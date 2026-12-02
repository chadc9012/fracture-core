extends RefCounted
## THE TOWER's vendors (owner, Dec 1: "next" → "lets do 1 and 2" — a Destiny Tower hub in Nexus). Destiny's vendors, pure
## rules over the profile's `vendors` ({ id: { rep, packages, bought: {day: [stock ids]} } }):
##   REPUTATION  every payment from a vendor's activities (progression.gd `grant`'s source) adds to its reputation; each
##               RANK_PTS is a rank (RANKS' names, Destiny's Guardian → Legend); each rank up leaves a PACKAGE at the vendor
##               (a Legendary engram and Nex, collected at the counter)
##   STOCK       each day each vendor sells STOCK pieces, the same for everyone that day (seeded by day and vendor); the last
##               one asks for a rank; bought pieces go to the bag (the Postmaster when the slot is full)
## The Tower itself (the room, the counters, the Postmaster and the Vault) is interiors.gd "tower"; the screens are
## front/vendor_screen.gd.

const Gear := preload("res://scripts/gear/gear_store.gd")

const VENDORS := {
	"vanguard": { "name": "COMMANDER HALE", "title": "VANGUARD", "color": Color(0.45, 0.7, 1.0),
		"line": "Strikes, public events, the job board and the bosses. The Vanguard keeps the lands.",
		"sources": { "strike": 120, "event": 70, "ops": 80, "boss": 90, "scenario": 70, "unique": 90, "dungeon": 110, "raid": 150 } },
	"crucible": { "name": "MARSHAL VORN", "title": "CRUCIBLE", "color": Color(1.0, 0.38, 0.32),
		"line": "The Killbox and Fracture Royale. Win, and she notices.",
		"sources": { "killbox_win": 120, "killbox": 60, "royale": 100, "army": 70 } },
	"gunsmith": { "name": "IRIS KADE", "title": "GUNSMITH", "color": Color(1.0, 0.66, 0.28),
		"line": "Bounties, caches and the forge. She tests what you bring back.",
		"sources": { "bounty": 60, "cache": 50, "quest": 50, "mission": 60 } },
	"street": { "name": "DEX", "title": "STREET KING", "color": Color(0.98, 0.86, 0.2),
		"line": "Races, skates, the Skyways and the street's own life. Dex runs the meets.",
		"sources": { "race": 70, "street_race": 70, "skate": 50, "skyways": 60, "life": 30 } },
}
const ORDER := ["vanguard", "crucible", "gunsmith", "street"]
const RANK_PTS := 500
const RANKS := ["GUARDIAN I", "GUARDIAN II", "GUARDIAN III", "BRAVE I", "BRAVE II", "BRAVE III", "HEROIC I", "HEROIC II", "FABLED", "MYTHIC", "LEGEND"]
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
			out.append("%s REPUTATION · %s — a package waits at the Tower" % [String(VENDORS[id].title), String(RANKS[after])])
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
	for k in STOCK:
		var it := {}
		var rarity := "legendary" if k < STOCK - 1 else ("exotic" if r.randf() < 0.35 else "legendary")
		if k == 1 and not sets.is_empty():
			var s: Dictionary = sets[r.randi() % sets.size()]
			var slot: String = Gear.ARMOR_SLOTS[r.randi() % Gear.ARMOR_SLOTS.size()]
			it = { "name": s.pieces[slot], "slot": slot, "element": s.element, "set": s.id, "frame": "", "cls": "", "rarity": "legendary" }
			rarity = "legendary"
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
		it.source = String(VENDORS[id].title).capitalize()
		out.append({ "key": "%s-%d-%d" % [id, day, k], "name": String(it.name), "slot": String(it.slot), "rarity": rarity,
			"element": String(it.get("element", "")), "price": int(PRICE.get(rarity, 2400)), "rank": RANK_FOR_LAST if k == STOCK - 1 else -1, "item": it })
	return out

static func bought(p: Dictionary, id: String, key: String, now_unix: int = -1) -> bool:
	var b: Dictionary = _state(p, id).bought
	return (b.get(str(day_index(now_unix)), []) as Array).has(key)

## buy one of today's pieces: pays, puts it in the bag (the Postmaster when the slot is full). "" or why it can't
static func buy(p: Dictionary, gear: Dictionary, id: String, row: Dictionary, now_unix: int = -1) -> String:
	if bought(p, id, String(row.key), now_unix):
		return "Already bought today."
	if int(row.rank) >= 0 and rank(p, id) < int(row.rank):
		return "Needs %s with the %s." % [String(RANKS[int(row.rank)]), String(VENDORS[id].title).capitalize()]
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
