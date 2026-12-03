extends RefCounted
## LIFE — the sandbox (owner, Nov 28, for the Dec 5 beta: "no mission should be required — players can do anything with
## enough money, power and influence; start a business, a gang or a family, anywhere; join or start a faction").
## Four ventures on the one profile (gear_store PROFILE, key `life`), all of them open from the start:
##   BUSINESSES  buy a place, it fills a till by the hour (capped), collect it, upgrade it twice
##   CREW        found a crew, recruit, claim Neon City's districts as turf; turf pays protection, but a district left
##               without a patrol for two days is lost
##   FAMILY      spend time with someone, propose at full affinity, a home, children; a family dinner once a day
##   FACTION     join the FDI, the Free Operators or the Ascendancy and rise through five ranks, or found your own
## INFLUENCE ties them together: your level, deeds and everything you hold; the bigger doors want more of it.
## Pure and headless-testable: every call takes the profile and `now` (unix seconds) and returns what to toast; the view
## (life_view.gd) saves. Money moves through Progression.grant (source "life") so the ledger and daily goals see it.
## The story's own choice (a05_choice) is never touched: a faction joined here is the sandbox's.

const Progression := preload("res://scripts/progress/progression.gd")

const HOUR := 3600
const DAY := 86400

# ------------------------------------------------------------------------------------------------ businesses

## cost to buy, Nex an hour at level 1, the influence it wants, the two upgrade prices. Levels pay ×1 / ×1.6 / ×2.4 and
## the till holds 8 / 12 / 16 hours.
const BUSINESSES := [
	{ "id": "food-truck", "name": "Street food truck", "place": "Neon City · Market Grid", "cost": 4000, "per_h": 220, "inf": 0, "ups": [3000, 7000] },
	{ "id": "cafe", "name": "Corner café", "place": "Nexus City · Riverside", "cost": 9000, "per_h": 420, "inf": 10, "ups": [6000, 14000] },
	{ "id": "car-wash", "name": "Car wash", "place": "Nexus City · West End", "cost": 13000, "per_h": 560, "inf": 15, "ups": [9000, 20000] },
	{ "id": "garage", "name": "Tuning garage", "place": "Neon City · Industrial", "cost": 22000, "per_h": 900, "inf": 25, "ups": [15000, 32000] },
	{ "id": "arcade", "name": "Arcade bar", "place": "Neon City · Rooftops", "cost": 32000, "per_h": 1200, "inf": 40, "ups": [22000, 45000] },
	{ "id": "nightclub", "name": "Nightclub", "place": "Neon City · the casino strip", "cost": 60000, "per_h": 2100, "inf": 70, "ups": [40000, 85000] },
	{ "id": "security", "name": "Private security firm", "place": "Nexus City · Harbor District", "cost": 95000, "per_h": 3000, "inf": 100, "ups": [60000, 130000] },
	{ "id": "arms", "name": "Arms dealership (back room)", "place": "Neon City · the Slums", "cost": 140000, "per_h": 4300, "inf": 150, "ups": [90000, 190000] },
]
const LEVEL_PAY := [1.0, 1.6, 2.4]
const LEVEL_CAP_H := [8, 12, 16]

# ------------------------------------------------------------------------------------------------ crew

const CREW_COST := 5000
const CREW_INF := 15
const CREW_MAX := 8
const RECRUIT_BASE := 1500
const RECRUIT_STEP := 500
const TURF := ["The Slums", "Market Grid", "Industrial", "Corporate Row", "The Rooftops", "Transit Hub"]
const TURF_BASE := 3000
const TURF_PER_H := 300
const MEMBER_PER_H := 60
const TURF_CAP_H := 8
const PATROL_LAPSE := 2 * DAY     # a district not patrolled for this long is taken back
const CREW_NAMES := ["The Static Saints", "Neon Jackals", "Redline Kings", "The Gutter Choir", "Ninth Street Ghosts", "Chrome Vipers"]
const COLOURS := { "crimson": "#d8304a", "cyan": "#2fd6f0", "gold": "#f0b43a", "violet": "#9a5cf0", "green": "#3ee07a", "white": "#e8e8f0" }

# ------------------------------------------------------------------------------------------------ family

## people of the city you can spend time with (people.gd ids; all adults)
const PARTNERS := ["rosa", "nina", "elena", "tasha", "hana", "marcus", "kai", "dex", "lin", "samuel"]
const DATE_COST := 150
const DATE_GAIN := 12
const DATE_GAP := 4 * HOUR
const RING := 5000
## `tower` / `kind` / `style`: homes you can walk through (owner, Dec 2: condos and penthouses in the casino, in Nexus City
## and in Neon City) — condo_view.gd shows the "skyline" and "heights" towers' units, casino_interior.gd the "casino" ones
const HOMES := [
	{ "id": "apartment", "name": "Apartment 12-04", "place": "Nexus City Residences", "cost": 0, "rooms": 1 },
	{ "id": "townhouse", "name": "Riverside townhouse", "place": "Nexus City · Riverside", "cost": 40000, "rooms": 3 },
	{ "id": "villa", "name": "Azure Keys villa", "place": "Nexus Region · Azure Keys", "cost": 120000, "rooms": 4 },
	{ "id": "penthouse", "name": "Grand Casino penthouse", "place": "Neon City · Grand Casino", "cost": 250000, "rooms": 4, "tower": "casino", "kind": "grand" },
	# Skyline Residences, Nexus City (the avenue's condo tower)
	{ "id": "skyline-studio", "name": "Skyline studio 18-07", "place": "Nexus City · Skyline Residences", "cost": 18000, "rooms": 1, "tower": "skyline", "kind": "studio", "style": "nexus", "floor": 18 },
	{ "id": "skyline-condo", "name": "Skyline condo 27-02", "place": "Nexus City · Skyline Residences", "cost": 52000, "rooms": 3, "tower": "skyline", "kind": "condo", "style": "nexus", "floor": 27 },
	{ "id": "skyline-penthouse", "name": "Skyline penthouse", "place": "Nexus City · Skyline Residences", "cost": 150000, "rooms": 5, "tower": "skyline", "kind": "penthouse", "style": "nexus", "floor": 48 },
	# Neon Heights, Neon City
	{ "id": "heights-loft", "name": "Neon Heights loft 21-11", "place": "Neon City · Neon Heights", "cost": 24000, "rooms": 1, "tower": "heights", "kind": "studio", "style": "neon", "floor": 21 },
	{ "id": "heights-condo", "name": "Neon Heights condo 33-05", "place": "Neon City · Neon Heights", "cost": 60000, "rooms": 3, "tower": "heights", "kind": "condo", "style": "neon", "floor": 33 },
	{ "id": "heights-penthouse", "name": "Neon Heights penthouse", "place": "Neon City · Neon Heights", "cost": 170000, "rooms": 5, "tower": "heights", "kind": "penthouse", "style": "neon", "floor": 55 },
	# the Grand Casino's residence floors, under the Grand penthouse
	{ "id": "casino-condo", "name": "Grand Casino residence 41-A", "place": "Neon City · Grand Casino", "cost": 90000, "rooms": 3, "tower": "casino", "kind": "condo", "style": "casino", "floor": 41 },
	{ "id": "casino-sky-penthouse", "name": "Grand Casino sky penthouse 52", "place": "Neon City · Grand Casino", "cost": 200000, "rooms": 5, "tower": "casino", "kind": "penthouse", "style": "casino", "floor": 52 },
]

## the homes in one tower ("skyline", "heights", "casino"), in the order they're listed
static func homes_in(tower: String) -> Array:
	return HOMES.filter(func(h): return String(h.get("tower", "")) == tower)

static func owns_home(p: Dictionary, id: String) -> bool:
	return id == "apartment" or id in (state(p).family.get("homes", ["apartment"]) as Array)

static func home_now(p: Dictionary) -> String:
	return String(state(p).family.get("home", "apartment"))
const CHILD_NAMES := ["Ari", "Maya", "Noah", "Zuri", "Leo", "Iris", "Kofi", "Sol", "Juno", "Rex"]
const CHILD_GAP := DAY
const DINNER_XP := 150            # per head at the table, once a day

# ------------------------------------------------------------------------------------------------ faction

const FACTIONS := {
	"fdi": { "name": "Frontier Defense Initiative", "short": "FDI" },
	"free": { "name": "Free Operators", "short": "FREE" },
	"ascendancy": { "name": "The Ascendancy", "short": "ASC" },
}
const RANKS := [["Recruit", 0], ["Associate", 50], ["Lieutenant", 150], ["Captain", 300], ["Commander", 600]]
const SERVE_NEX := 1000           # a donation of this much is +10 standing
const STIPEND := 200              # a day, × rank (1–5)
const FOUND_COST := 25000
const FOUND_INF := 120
const FACTION_NAMES := ["The Quiet Accord", "Children of the Fracture", "The Iron Wake", "The Resonant Order", "House of Embers"]

# ------------------------------------------------------------------------------------------------ the state

static func state(p: Dictionary) -> Dictionary:
	if not p.has("life") or typeof(p.life) != TYPE_DICTIONARY:
		p.life = {}
	var l: Dictionary = p.life
	for k in ["biz", "crew", "family", "faction"]:
		if not l.has(k) or typeof(l[k]) != TYPE_DICTIONARY:
			l[k] = {}
	if not l.has("deeds"):
		l.deeds = 0
	return l

static func _now(now: int) -> int:
	return now if now >= 0 else int(Time.get_unix_time_from_system())

static func _ok(msg: String) -> Dictionary:
	return { "ok": true, "msg": msg }

static func _no(msg: String) -> Dictionary:
	return { "ok": false, "msg": msg }

static func _spend(p: Dictionary, n: int) -> bool:
	if int(p.get("nex", 0)) < n:
		return false
	p.nex = int(p.get("nex", 0)) - n
	return true

static func _pay(p: Dictionary, nex: int, xp: int, note: String, now: int) -> Dictionary:
	return Progression.grant(p, "life", nex, xp, note, now)

## what you weigh in the city: your level, deeds, and everything you hold
static func influence(p: Dictionary) -> int:
	var l := state(p)
	var n := 2 * Progression.level_for(int(p.get("xp", 0))) + int(l.deeds)
	for id in l.biz:
		n += 5 * (int(l.biz[id].lvl) + 1)
	var c: Dictionary = l.crew
	if not c.is_empty():
		n += 10 + 4 * int(c.get("members", 0)) + 10 * (c.get("turf", []) as Array).size()
	var f: Dictionary = l.family
	if String(f.get("spouse", "")) != "":
		n += 15
	n += 5 * (f.get("kids", []) as Array).size()
	var fa: Dictionary = l.faction
	if String(fa.get("id", "")) != "":
		n += 10 * rank_of(p)
	return n

# ------------------------------------------------------------------------------------------------ businesses

static func business(id: String) -> Dictionary:
	for b in BUSINESSES:
		if String(b.id) == id:
			return b
	return {}

## the till of one owned business now (Nex waiting)
static func till(p: Dictionary, id: String, now := -1) -> int:
	var l := state(p)
	if not l.biz.has(id):
		return 0
	var o: Dictionary = l.biz[id]
	var b := business(id)
	var lv := int(o.lvl)
	var h := minf(float(_now(now) - int(o.since)) / HOUR, float(LEVEL_CAP_H[lv]))
	return int(h * float(b.per_h) * float(LEVEL_PAY[lv]))

static func buy(p: Dictionary, id: String, now := -1) -> Dictionary:
	var l := state(p)
	var b := business(id)
	if b.is_empty():
		return _no("No such business")
	if l.biz.has(id):
		return _no("You already own it")
	if influence(p) < int(b.inf):
		return _no("Needs %d influence" % int(b.inf))
	if not _spend(p, int(b.cost)):
		return _no("Needs %d Nex" % int(b.cost))
	l.biz[id] = { "lvl": 0, "since": _now(now) }
	return _ok("Bought %s · %s" % [String(b.name), String(b.place)])

static func upgrade(p: Dictionary, id: String, now := -1) -> Dictionary:
	var l := state(p)
	if not l.biz.has(id):
		return _no("You don't own it")
	var o: Dictionary = l.biz[id]
	var b := business(id)
	if int(o.lvl) >= 2:
		return _no("Fully upgraded")
	var price := int(b.ups[int(o.lvl)])
	if not _spend(p, price):
		return _no("Needs %d Nex" % price)
	collect(p, id, now)      # the till is emptied at the old rate first
	o.lvl = int(o.lvl) + 1
	return _ok("%s is now level %d · %d Nex an hour" % [String(b.name), int(o.lvl) + 1, int(float(b.per_h) * float(LEVEL_PAY[int(o.lvl)]))])

static func collect(p: Dictionary, id: String, now := -1) -> Dictionary:
	var l := state(p)
	if not l.biz.has(id):
		return _no("You don't own it")
	var n := till(p, id, now)
	l.biz[id].since = _now(now)
	if n <= 0:
		return _no("The till is empty")
	l.deeds = int(l.deeds) + n / 5000
	var r := _pay(p, n, n / 50, String(business(id).name), now)
	r.ok = true
	r.msg = "Collected %d Nex · %s" % [n, String(business(id).name)]
	return r

## every till and the crew's protection in one go
static func collect_all(p: Dictionary, now := -1) -> Dictionary:
	var l := state(p)
	var total := 0
	for id in l.biz.keys():
		var r := collect(p, id, now)
		if bool(r.get("ok", false)):
			total += int(r.nex)
	var c := collect_turf(p, now)
	if bool(c.get("ok", false)):
		total += int(c.nex)
	return _ok("Collected %d Nex in all" % total) if total > 0 else _no("Nothing to collect yet")

static func sell(p: Dictionary, id: String, now := -1) -> Dictionary:
	var l := state(p)
	if not l.biz.has(id):
		return _no("You don't own it")
	collect(p, id, now)
	var b := business(id)
	var worth := int(b.cost) / 2
	for i in int(l.biz[id].lvl):
		worth += int(b.ups[i]) / 2
	l.biz.erase(id)
	p.nex = int(p.get("nex", 0)) + worth
	return _ok("Sold %s for %d Nex" % [String(b.name), worth])

# ------------------------------------------------------------------------------------------------ crew

static func has_crew(p: Dictionary) -> bool:
	return not state(p).crew.is_empty()

static func found_crew(p: Dictionary, name: String, colour: String, now := -1) -> Dictionary:
	var l := state(p)
	if has_crew(p):
		return _no("You already run a crew")
	if influence(p) < CREW_INF:
		return _no("Needs %d influence" % CREW_INF)
	name = name.strip_edges()
	if name.length() < 3 or name.length() > 28:
		return _no("A name of 3 to 28 letters")
	if not _spend(p, CREW_COST):
		return _no("Needs %d Nex" % CREW_COST)
	l.crew = { "name": name, "colour": colour if COLOURS.has(colour) else "crimson", "members": 1, "turf": [], "since": _now(now), "patrol": _now(now) }
	return _ok("%s is on the street" % name)

static func recruit_cost(p: Dictionary) -> int:
	return RECRUIT_BASE + RECRUIT_STEP * (int(state(p).crew.get("members", 1)) - 1)

static func recruit(p: Dictionary, now := -1) -> Dictionary:
	var c: Dictionary = state(p).crew
	if c.is_empty():
		return _no("Found a crew first")
	if int(c.members) >= CREW_MAX:
		return _no("The crew is full")
	var price := recruit_cost(p)
	if not _spend(p, price):
		return _no("Needs %d Nex" % price)
	collect_turf(p, now)
	c.members = int(c.members) + 1
	return _ok("%s is %d strong" % [String(c.name), int(c.members)])

static func turf_cost(p: Dictionary) -> int:
	return TURF_BASE * ((state(p).crew.get("turf", []) as Array).size() + 1)

## a district wants as many members as districts you'd then hold, and 10 influence a district
static func claim(p: Dictionary, district: String, now := -1) -> Dictionary:
	var c: Dictionary = state(p).crew
	if c.is_empty():
		return _no("Found a crew first")
	if district not in TURF:
		return _no("No such district")
	var turf: Array = c.turf
	if district in turf:
		return _no("It's already yours")
	if int(c.members) < turf.size() + 1:
		return _no("Needs %d members" % (turf.size() + 1))
	if influence(p) < 10 * (turf.size() + 1) + CREW_INF:
		return _no("Needs %d influence" % (10 * (turf.size() + 1) + CREW_INF))
	var price := turf_cost(p)
	if not _spend(p, price):
		return _no("Needs %d Nex" % price)
	collect_turf(p, now)
	turf.append(district)
	c.patrol = _now(now)
	return _ok("%s now runs %s" % [String(c.name), district])

## the protection money waiting now
static func protection(p: Dictionary, now := -1) -> int:
	var c: Dictionary = state(p).crew
	if c.is_empty() or (c.turf as Array).is_empty():
		return 0
	var h := minf(float(_now(now) - int(c.since)) / HOUR, float(TURF_CAP_H))
	return int(h * float(TURF_PER_H * (c.turf as Array).size() + MEMBER_PER_H * int(c.members)))

static func collect_turf(p: Dictionary, now := -1) -> Dictionary:
	var c: Dictionary = state(p).crew
	if c.is_empty():
		return _no("No crew")
	lapse(p, now)
	var n := protection(p, now)
	c.since = _now(now)
	if n <= 0:
		return _no("No protection money yet")
	var r := _pay(p, n, n / 50, String(c.name) + " · protection", now)
	r.ok = true
	r.msg = "Protection: %d Nex" % n
	return r

## a walk round the turf: it stays yours for another two days (a deed every six hours of it)
static func patrol(p: Dictionary, now := -1) -> Dictionary:
	var l := state(p)
	var c: Dictionary = l.crew
	if c.is_empty():
		return _no("No crew")
	lapse(p, now)
	if _now(now) - int(c.patrol) >= 6 * HOUR:
		l.deeds = int(l.deeds) + 1
	c.patrol = _now(now)
	return _ok("The crew walks the turf · held for two more days")

## turf left two days without a patrol goes back to the street, the newest first, a district per lapsed span
static func lapse(p: Dictionary, now := -1) -> Array:
	var c: Dictionary = state(p).crew
	var lost: Array = []
	if c.is_empty():
		return lost
	var t := _now(now)
	while not (c.turf as Array).is_empty() and t - int(c.patrol) > PATROL_LAPSE:
		lost.append((c.turf as Array).pop_back())
		c.patrol = int(c.patrol) + PATROL_LAPSE
	return lost

static func disband(p: Dictionary) -> Dictionary:
	var l := state(p)
	if l.crew.is_empty():
		return _no("No crew")
	var n := String(l.crew.name)
	l.crew = {}
	return _ok("%s is no more" % n)

# ------------------------------------------------------------------------------------------------ family

static func affinity(p: Dictionary, who: String) -> int:
	return int((state(p).family.get("affinity", {}) as Dictionary).get(who, 0))

static func date(p: Dictionary, who: String, now := -1) -> Dictionary:
	var f: Dictionary = state(p).family
	if who not in PARTNERS:
		return _no("They aren't seeing anyone")
	var spouse := String(f.get("spouse", ""))
	if spouse != "" and spouse != who:
		return _no("You're married")
	var last := int(f.get("last_date", 0))
	if _now(now) - last < DATE_GAP:
		return _no("Next date in %d h" % ceili(float(DATE_GAP - (_now(now) - last)) / HOUR))
	if not _spend(p, DATE_COST):
		return _no("Needs %d Nex for dinner" % DATE_COST)
	if not f.has("affinity"):
		f.affinity = {}
	f.affinity[who] = mini(100, affinity(p, who) + DATE_GAIN)
	f.last_date = _now(now)
	return _ok("A good evening · affinity %d" % affinity(p, who))

static func propose(p: Dictionary, who: String, now := -1) -> Dictionary:
	var f: Dictionary = state(p).family
	if String(f.get("spouse", "")) != "":
		return _no("You're married")
	if affinity(p, who) < 100:
		return _no("Not yet · affinity %d / 100" % affinity(p, who))
	if not _spend(p, RING):
		return _no("Needs %d Nex for the ring" % RING)
	f.spouse = who
	f.wed = _now(now)
	if not f.has("home"):
		f.home = "apartment"
	return _ok("They said yes")

static func home(id: String) -> Dictionary:
	for h in HOMES:
		if String(h.id) == id:
			return h
	return {}

static func move(p: Dictionary, id: String) -> Dictionary:
	var f: Dictionary = state(p).family
	var h := home(id)
	if h.is_empty():
		return _no("No such home")
	var owned: Array = f.get("homes", ["apartment"])
	if id not in owned:
		if not _spend(p, int(h.cost)):
			return _no("Needs %d Nex" % int(h.cost))
		owned.append(id)
		f.homes = owned
	f.home = id
	return _ok("Home: %s" % String(h.name))

## a child needs a spouse and a room for them (the apartment's one room is yours)
static func child(p: Dictionary, now := -1) -> Dictionary:
	var f: Dictionary = state(p).family
	if String(f.get("spouse", "")) == "":
		return _no("Married first")
	var kids: Array = f.get("kids", [])
	var rooms := int(home(String(f.get("home", "apartment"))).get("rooms", 1))
	if kids.size() >= rooms - 1:
		return _no("No room · move somewhere bigger")
	if _now(now) - int(f.get("last_child", 0)) < CHILD_GAP:
		return _no("Give it a day")
	var name: String = CHILD_NAMES[(kids.size() * 3 + absi(hash(String(f.spouse)))) % CHILD_NAMES.size()]
	kids.append({ "name": name, "born": _now(now) })
	f.kids = kids
	f.last_child = _now(now)
	return _ok("Welcome, %s" % name)

## once a day, everyone at the table: XP for each
static func dinner(p: Dictionary, now := -1) -> Dictionary:
	var f: Dictionary = state(p).family
	if String(f.get("spouse", "")) == "":
		return _no("Dinner for one")
	var day := _now(now) / DAY
	if int(f.get("dinner_day", -1)) == day:
		return _no("Already had dinner today")
	f.dinner_day = day
	var heads := 1 + (f.get("kids", []) as Array).size()
	var r := _pay(p, 0, DINNER_XP * heads, "Family dinner", now)
	r.ok = true
	r.msg = "Family dinner · +%d XP" % (DINNER_XP * heads)
	return r

# ------------------------------------------------------------------------------------------------ faction

static func rank_of(p: Dictionary) -> int:
	var fa: Dictionary = state(p).faction
	if String(fa.get("id", "")) == "":
		return 0
	if bool(fa.get("own", false)):
		return RANKS.size()
	var s := int(fa.get("standing", 0))
	var r := 1
	for i in RANKS.size():
		if s >= int(RANKS[i][1]):
			r = i + 1
	return r

static func rank_name(p: Dictionary) -> String:
	var fa: Dictionary = state(p).faction
	if bool(fa.get("own", false)):
		return "Founder"
	var r := rank_of(p)
	return String(RANKS[r - 1][0]) if r > 0 else ""

static func faction_name(p: Dictionary) -> String:
	var fa: Dictionary = state(p).faction
	if bool(fa.get("own", false)):
		return String(fa.get("name", ""))
	return String(FACTIONS.get(String(fa.get("id", "")), {}).get("name", ""))

static func join(p: Dictionary, id: String, now := -1) -> Dictionary:
	var l := state(p)
	if not FACTIONS.has(id):
		return _no("No such faction")
	if String(l.faction.get("id", "")) == id:
		return _no("You're already with them")
	var leaving := String(l.faction.get("id", "")) != ""
	l.faction = { "id": id, "standing": 0, "since": _now(now), "stipend_day": -1 }
	return _ok(("You turned your coat · " if leaving else "") + "Welcome to the %s" % String(FACTIONS[id].name))

## a donation: +10 standing a thousand Nex
static func serve(p: Dictionary, now := -1) -> Dictionary:
	var fa: Dictionary = state(p).faction
	if String(fa.get("id", "")) == "" or bool(fa.get("own", false)):
		return _no("Join a faction first")
	if not _spend(p, SERVE_NEX):
		return _no("Needs %d Nex" % SERVE_NEX)
	var before := rank_of(p)
	fa.standing = int(fa.get("standing", 0)) + 10
	state(p).deeds = int(state(p).deeds) + 1
	var up := rank_of(p) > before
	return _ok(("PROMOTED · %s" % rank_name(p)) if up else "Standing %d" % int(fa.standing))

static func stipend(p: Dictionary, now := -1) -> Dictionary:
	var l := state(p)
	var fa: Dictionary = l.faction
	if String(fa.get("id", "")) == "":
		return _no("Join a faction first")
	var day := _now(now) / DAY
	if int(fa.get("stipend_day", -1)) == day:
		return _no("Already paid today")
	fa.stipend_day = day
	var n := STIPEND * rank_of(p)
	if bool(fa.get("own", false)):
		n = 400 + 100 * (l.crew.get("turf", []) as Array).size() + 50 * l.biz.size()
	var r := _pay(p, n, n / 10, faction_name(p) + " · stipend", now)
	r.ok = true
	r.msg = "Stipend: %d Nex" % n
	return r

static func found_faction(p: Dictionary, name: String, now := -1) -> Dictionary:
	var l := state(p)
	if bool(l.faction.get("own", false)):
		return _no("You lead one already")
	if not has_crew(p):
		return _no("Needs a crew behind you")
	if influence(p) < FOUND_INF:
		return _no("Needs %d influence" % FOUND_INF)
	name = name.strip_edges()
	if name.length() < 3 or name.length() > 32:
		return _no("A name of 3 to 32 letters")
	if not _spend(p, FOUND_COST):
		return _no("Needs %d Nex" % FOUND_COST)
	l.faction = { "id": "own", "own": true, "name": name, "since": _now(now), "stipend_day": -1 }
	return _ok("%s is founded · you lead it" % name)

static func leave(p: Dictionary) -> Dictionary:
	var l := state(p)
	if String(l.faction.get("id", "")) == "":
		return _no("You're with no one")
	var n := faction_name(p)
	l.faction = {}
	return _ok("You left %s" % n)
