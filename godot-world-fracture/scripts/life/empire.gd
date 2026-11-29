extends RefCounted
## Businesses, crews and factions (owner, Nov 28: "If you want to start a business or a gang … You can even join or
## start a Fraction"). Like homes and family (family.gd), none of it is required.
##   BUSINESSES  bought anywhere — a noodle bar, a car wash, a barber, a nightclub, a scrap yard, a dive charter, a
##               solar farm … Each earns Nex a day into its till (the till holds three days), upgrades twice, and
##               the bigger ones only sell to people with influence. Some are off the books: they pay more and draw
##               heat, and a till collected at 100 heat is a police raid — the till is seized, the heat clears.
##   CREW        found your own gang (a name, a colour), hire muscle, take turf district by district. Turf pays
##               tribute every day, cools the heat on your businesses in that city, and adds room for more muscle.
##               A turf war is won on your crew's strength (muscle + your operator's power) against the turf's.
##   FACTIONS    join the Controllers, the Breakers or the Resonants (lore: the three powers of the Fracture), rise
##               through their ranks for their perk, leave when you like — or, feared enough and holding enough of
##               the map, found your own: your crew becomes a faction of its own.
## All of it adds to influence (influence.gd parts). Pure rules over the profile's `empire` (the caller saves):
##   { "biz": { id: {level, at, till, heat} }, "crew": {name, color, muscle, turf: [ids]} or {},
##     "faction": "" | "controllers" | "breakers" | "resonants" | "own", "standing": int, "joined_day": int,
##     "own_name": "" }
## Time is unix seconds (`now`), so a test passes its own.

const DAY := 86400.0
const TILL_DAYS := 3.0
const RAID_HEAT := 100.0

const BUSINESSES := [
	{ "id": "food-truck", "name": "Static Bites Food Truck", "region": "Neon City", "kind": "food truck", "price": 3500, "income": 140, "influence": 0, "legal": true,
		"blurb": "Dumplings out of a hatch under the overpass. It moves where the crowds are." },
	{ "id": "noodle-bar", "name": "Lantern Noodle Bar", "region": "Nexus City", "kind": "noodle bar", "price": 6000, "income": 230, "influence": 0, "legal": true,
		"blurb": "Eight stools and a steam window on a Warrens corner. Open till the trains stop." },
	{ "id": "barber", "name": "Fade District Barbers", "region": "Neon City", "kind": "barber shop", "price": 7000, "income": 260, "influence": 0, "legal": true,
		"blurb": "Three chairs, a sound system and everybody's news." },
	{ "id": "airboats", "name": "Black Water Airboats", "region": "Swamps", "kind": "airboat tours", "price": 8000, "income": 280, "influence": 0, "legal": true,
		"blurb": "Tours through the mangroves. Some tourists come back with stories." },
	{ "id": "car-wash", "name": "Gloss Bay Car Wash", "region": "Nexus City", "kind": "car wash", "price": 9000, "income": 320, "influence": 0, "legal": true,
		"blurb": "Foam, chrome and a cash drawer nobody asks about." },
	{ "id": "scrap-yard", "name": "Rust Hollow Scrap Yard", "region": "The Wastelands", "kind": "scrap yard", "price": 12000, "income": 420, "influence": 0, "legal": true,
		"blurb": "Every wreck in the Wastelands ends up here, one way or another." },
	{ "id": "lumber-mill", "name": "Eldergrove Mill", "region": "Verdant Forest", "kind": "lumber mill", "price": 14000, "income": 450, "influence": 0, "legal": true,
		"blurb": "A water wheel and a saw that's older than the Fracture." },
	{ "id": "gym", "name": "Iron Pulse Gym", "region": "Nexus City", "kind": "gym", "price": 15000, "income": 480, "influence": 150, "legal": true,
		"blurb": "Racks, rings and a ring. Operators train here off the record." },
	{ "id": "ice-haul", "name": "Frostline Haulage", "region": "Frostveil", "kind": "haulage", "price": 16000, "income": 520, "influence": 150, "legal": true,
		"blurb": "Tracked trucks over the glacier road. Nobody else will make the run." },
	{ "id": "dive-charter", "name": "Reefline Dive Charter", "region": "Thalassia", "kind": "dive charter", "price": 18000, "income": 560, "influence": 150, "legal": true,
		"blurb": "Two boats, a compressor and the clearest water in the world." },
	{ "id": "chop-shop", "name": "Underglow Chop Shop", "region": "Neon City", "kind": "chop shop", "price": 22000, "income": 950, "influence": 150, "legal": false, "heat": 18,
		"blurb": "Cars come in whole and leave as parts. Pays well. Draws attention." },
	{ "id": "solar-farm", "name": "Mirage Solar Array", "region": "Solmara Desert", "kind": "solar farm", "price": 26000, "income": 760, "influence": 400, "legal": true,
		"blurb": "A field of mirrors in the dunes, selling power to the desert towns." },
	{ "id": "fuel-depot", "name": "Northwest Fuel Depot", "region": "The Wastelands", "kind": "fuel depot", "price": 30000, "income": 1000, "influence": 400, "legal": true,
		"blurb": "In the Wastelands, fuel is money. You'd be the bank." },
	{ "id": "nightclub", "name": "Club Afterglow", "region": "Neon City", "kind": "nightclub", "price": 40000, "income": 1400, "influence": 400, "legal": true,
		"blurb": "Three floors, a rooftop and a line round the block every night." },
	{ "id": "arms-dealer", "name": "The Back Room", "region": "Neon City", "kind": "black-market arms", "price": 55000, "income": 2300, "influence": 800, "legal": false, "heat": 30,
		"blurb": "Guns without serial numbers for people without names. The most money. The most heat." },
]
const UPGRADE := [0.0, 0.5, 1.0]        # cost of the next level, × price (level 1 → 2, 2 → 3)
const LEVEL_INCOME := [1.0, 1.5, 2.1]

## turf, by city: what it pays a day and how hard it is to take
const TURF := [
	{ "id": "neon-slums", "name": "A-Slums", "region": "Neon City", "tribute": 180, "defense": 30 },
	{ "id": "neon-market", "name": "B-Market Grid", "region": "Neon City", "tribute": 300, "defense": 55 },
	{ "id": "neon-industrial", "name": "C-Industrial", "region": "Neon City", "tribute": 260, "defense": 50 },
	{ "id": "neon-transit", "name": "F-Transit", "region": "Neon City", "tribute": 340, "defense": 70 },
	{ "id": "neon-rooftops", "name": "E-Rooftops", "region": "Neon City", "tribute": 420, "defense": 90 },
	{ "id": "nexus-warrens", "name": "The Warrens", "region": "Nexus City", "tribute": 200, "defense": 40 },
	{ "id": "nexus-docks", "name": "Southern Docks", "region": "Nexus City", "tribute": 320, "defense": 65 },
	{ "id": "nexus-bazaar", "name": "Scrapyard Bazaar", "region": "Nexus City", "tribute": 280, "defense": 60 },
	{ "id": "waste-outpost", "name": "Scrap-Outpost Alpha", "region": "The Wastelands", "tribute": 380, "defense": 85 },
	{ "id": "waste-highway", "name": "Grid-Iron Highway", "region": "The Wastelands", "tribute": 450, "defense": 110 },
	{ "id": "swamp-hub", "name": "Airboat Transit Hub", "region": "Swamps", "tribute": 240, "defense": 45 },
]
const FOUND_CREW := 5000
const FOUND_CREW_INFLUENCE := 150
const MUSCLE_COST := 800
const MUSCLE_BASE := 4                  # muscle you can keep with no turf (each turf adds 2)
const COLORS := ["crimson", "cyan", "violet", "gold", "lime", "white"]

const FACTIONS := {
	"controllers": { "name": "The Controllers", "line": "Control the Fracture, control the world.", "story": "fdi",
		"perk": "Police look the other way: heat builds half as fast", "ranks": ["Asset", "Enforcer", "Warden", "Overseer", "Director"] },
	"breakers": { "name": "The Breakers", "line": "The Fracture is evolution.", "story": "ascendancy",
		"perk": "Off-the-books businesses pay 25% more", "ranks": ["Spark", "Splinter", "Shatterer", "Rift Captain", "Breaker Prime"] },
	"resonants": { "name": "The Resonants", "line": "Balance is power.", "story": "free",
		"perk": "Every business pays 10% more and turf tribute 10% more", "ranks": ["Listener", "Tuner", "Harmonic", "Chorus", "Keynote"] },
}
const RANK_AT := [0, 150, 400, 800, 1500]
const STANDING_DAY := 15                # each day in a faction
const TITHE := 1000                     # Nex given to the faction …
const TITHE_STANDING := 25              # … for this much standing
const STORY_HEADSTART := 100            # standing a story choice (Mission 05) brings to its faction
const FOUND_FACTION := 50000
const FOUND_FACTION_INFLUENCE := 1500
const FOUND_FACTION_TURF := 3

static func now_s() -> float:
	return Time.get_unix_time_from_system()

static func state(p: Dictionary) -> Dictionary:
	var e: Dictionary = p.get("empire", {}) if p.get("empire") is Dictionary else {}
	var blank := { "biz": {}, "crew": {}, "faction": "", "standing": 0, "joined_at": 0.0, "dues_at": 0.0, "own_name": "" }
	for k in blank:
		if not e.has(k):
			e[k] = blank[k]
	p.empire = e
	return e

static func business(id: String) -> Dictionary:
	for b in BUSINESSES:
		if String(b.id) == id:
			return b
	return {}

static func turf(id: String) -> Dictionary:
	for t in TURF:
		if String(t.id) == id:
			return t
	return {}

static func owns(p: Dictionary, id: String) -> bool:
	return (state(p).biz as Dictionary).has(id)

static func _inf(p: Dictionary, influence: int) -> int:
	return influence if influence >= 0 else int(load("res://scripts/progress/influence.gd").score(p))

# --------------------------------------------------------------------------------------------- businesses
static func cant_buy(p: Dictionary, id: String, influence := -1) -> String:
	var b := business(id)
	if b.is_empty():
		return "No such business."
	if owns(p, id):
		return "It's yours."
	var inf := _inf(p, influence)
	if inf < int(b.influence):
		return "The owner only sells to someone with %d influence (you have %d)." % [int(b.influence), inf]
	if int(p.get("nex", 0)) < int(b.price):
		return "◆ %d — you have ◆ %d." % [int(b.price), int(p.get("nex", 0))]
	return ""

static func buy(p: Dictionary, id: String, now := -1.0, influence := -1) -> String:
	var why := cant_buy(p, id, influence)
	if why != "":
		return why
	var b := business(id)
	p.nex = int(p.get("nex", 0)) - int(b.price)
	(state(p).biz as Dictionary)[id] = { "level": 1, "at": now if now >= 0.0 else now_s(), "till": 0.0, "heat": 0.0 }
	return "%s is yours. −◆ %d" % [String(b.name), int(b.price)]

## what `id` earns a day now: its level, your faction's perk
static func income(p: Dictionary, id: String) -> int:
	var b := business(id)
	var s: Dictionary = (state(p).biz as Dictionary).get(id, {})
	var lv := clampi(int(s.get("level", 1)), 1, 3)
	var k: float = LEVEL_INCOME[lv - 1]
	var f := String(state(p).faction)
	if f == "breakers" and not bool(b.legal):
		k *= 1.25
	if f == "resonants" or f == "own":
		k *= 1.1
	return int(round(float(b.income) * k))

## does your crew hold turf in `region`
static func holds_in(p: Dictionary, region: String) -> bool:
	var c: Dictionary = state(p).crew
	if c.is_empty():
		return false
	for t in c.get("turf", []):
		if String(turf(String(t)).get("region", "")) == region:
			return true
	return false

## heat a day on an off-the-books business (0 for a legal one): halved by turf in its city, halved by the Controllers
static func heat_rate(p: Dictionary, id: String) -> float:
	var b := business(id)
	if bool(b.legal):
		return 0.0
	var h := float(b.get("heat", 0))
	if holds_in(p, String(b.region)):
		h *= 0.5
	if String(state(p).faction) == "controllers":
		h *= 0.5
	return h

## brings every till and every heat up to `now`
static func accrue(p: Dictionary, now := -1.0) -> void:
	var t := now if now >= 0.0 else now_s()
	for id in (state(p).biz as Dictionary):
		var s: Dictionary = state(p).biz[id]
		var days := maxf(0.0, (t - float(s.at)) / DAY)
		s.till = minf(float(s.till) + days * income(p, String(id)), TILL_DAYS * income(p, String(id)))
		s.heat = float(s.heat) + days * heat_rate(p, String(id))
		s.at = t

static func till(p: Dictionary, id: String, now := -1.0) -> int:
	accrue(p, now)
	return int((state(p).biz[id] as Dictionary).till)

## empties a till into your Nex — unless the heat is up: then the police take it and the heat clears
static func collect(p: Dictionary, id: String, now := -1.0) -> String:
	if not owns(p, id):
		return "Not yours."
	accrue(p, now)
	var s: Dictionary = state(p).biz[id]
	var n := int(s.till)
	s.till = 0.0
	if float(s.heat) >= RAID_HEAT:
		s.heat = 0.0
		return "Police raid on %s — they seized the till (◆ %d). The heat's off, for now." % [String(business(id).name), n]
	p.nex = int(p.get("nex", 0)) + n
	return "+◆ %d from %s." % [n, String(business(id).name)]

static func collect_all(p: Dictionary, now := -1.0) -> Array:
	var out: Array = []
	for id in (state(p).biz as Dictionary).keys():
		out.append(collect(p, String(id), now))
	return out

static func upgrade_cost(p: Dictionary, id: String) -> int:
	var lv := int((state(p).biz.get(id, {}) as Dictionary).get("level", 1))
	return -1 if lv >= 3 else int(float(business(id).price) * UPGRADE[lv])

static func upgrade(p: Dictionary, id: String, now := -1.0) -> String:
	if not owns(p, id):
		return "Not yours."
	var c := upgrade_cost(p, id)
	if c < 0:
		return "%s is as big as it gets." % String(business(id).name)
	if int(p.get("nex", 0)) < c:
		return "◆ %d to expand." % c
	accrue(p, now)
	p.nex = int(p.get("nex", 0)) - c
	var s: Dictionary = state(p).biz[id]
	s.level = int(s.level) + 1
	return "%s expands (level %d): ◆ %d a day. −◆ %d" % [String(business(id).name), int(s.level), income(p, id), c]

# --------------------------------------------------------------------------------------------- crew
static func crew(p: Dictionary) -> Dictionary:
	return state(p).crew

static func cant_found_crew(p: Dictionary, influence := -1) -> String:
	if not crew(p).is_empty():
		return "You already run %s." % String(crew(p).name)
	var inf := _inf(p, influence)
	if inf < FOUND_CREW_INFLUENCE:
		return "Nobody follows someone they've never heard of: %d influence (you have %d)." % [FOUND_CREW_INFLUENCE, inf]
	if int(p.get("nex", 0)) < FOUND_CREW:
		return "◆ %d to set up." % FOUND_CREW
	return ""

static func found_crew(p: Dictionary, crew_name: String, color: String, influence := -1) -> String:
	var why := cant_found_crew(p, influence)
	if why != "":
		return why
	var n := crew_name.strip_edges().substr(0, 24)
	if n == "":
		return "A crew needs a name."
	p.nex = int(p.get("nex", 0)) - FOUND_CREW
	state(p).crew = { "name": n, "color": color if COLORS.has(color) else COLORS[0], "muscle": 2, "turf": [], "tribute_at": now_s() }
	return "%s is on the street. Two of your own to start." % n

static func muscle_cap(p: Dictionary) -> int:
	return MUSCLE_BASE + (crew(p).get("turf", []) as Array).size() * 2

static func hire(p: Dictionary) -> String:
	var c := crew(p)
	if c.is_empty():
		return "Found a crew first."
	if int(c.muscle) >= muscle_cap(p):
		return "%d is all you can keep without more turf." % muscle_cap(p)
	if int(p.get("nex", 0)) < MUSCLE_COST:
		return "◆ %d to bring someone on." % MUSCLE_COST
	p.nex = int(p.get("nex", 0)) - MUSCLE_COST
	c.muscle = int(c.muscle) + 1
	return "%s grows to %d." % [String(c.name), int(c.muscle)]

## your side of a turf war: muscle, and you (operator power)
static func strength(p: Dictionary, power: float) -> int:
	return int(crew(p).get("muscle", 0)) * 12 + int(power / 6.0)

## takes a district: won when your strength beats its defense (half again for a turf next door in the same city);
## lost, it costs you two of your muscle
static func take_turf(p: Dictionary, id: String, power: float) -> String:
	var c := crew(p)
	var t := turf(id)
	if c.is_empty():
		return "Found a crew first."
	if t.is_empty():
		return "No such turf."
	if (c.turf as Array).has(id):
		return "It's already yours."
	var def := int(t.defense)
	if holds_in(p, String(t.region)):
		def = int(def * 0.75)
	if strength(p, power) >= def:
		(c.turf as Array).append(id)
		return "%s takes %s, %s. ◆ %d a day in tribute." % [String(c.name), String(t.name), String(t.region), tribute_of(p, id)]
	c.muscle = maxi(0, int(c.muscle) - 2)
	return "%s held. You lost two of your own (strength %d against %d)." % [String(t.name), strength(p, power), def]

static func tribute_of(p: Dictionary, id: String) -> int:
	var f := String(state(p).faction)
	return int(round(float(turf(id).tribute) * (1.1 if f == "resonants" else (1.5 if f == "own" else 1.0))))

## collects the turf's tribute since last time (up to three days)
static func collect_tribute(p: Dictionary, now := -1.0) -> String:
	var c := crew(p)
	if c.is_empty() or (c.turf as Array).is_empty():
		return ""
	var t := now if now >= 0.0 else now_s()
	var days := clampf((t - float(c.get("tribute_at", t))) / DAY, 0.0, TILL_DAYS)
	c.tribute_at = t
	var n := 0
	for id in c.turf:
		n += tribute_of(p, String(id))
	n = int(n * days)
	if n <= 0:
		return ""
	p.nex = int(p.get("nex", 0)) + n
	return "+◆ %d tribute from the turf." % n

# --------------------------------------------------------------------------------------------- factions
static func faction(p: Dictionary) -> String:
	return String(state(p).faction)

static func faction_name(p: Dictionary) -> String:
	var f := faction(p)
	if f == "own":
		return String(state(p).own_name)
	return String((FACTIONS.get(f, {}) as Dictionary).get("name", ""))

static func rank_of(standing: int) -> int:
	var r := 0
	for i in RANK_AT.size():
		if standing >= RANK_AT[i]:
			r = i
	return r

static func rank_name(p: Dictionary) -> String:
	var f := faction(p)
	if f == "own":
		return "Founder"
	if f == "":
		return ""
	return String(FACTIONS[f].ranks[rank_of(int(state(p).standing))])

static func join(p: Dictionary, f: String, now := -1.0) -> String:
	if not FACTIONS.has(f):
		return "No such faction."
	if faction(p) == "own":
		return "You lead %s. Dissolve it first." % faction_name(p)
	if faction(p) == f:
		return "You're one of them already."
	var e := state(p)
	e.faction = f
	e.standing = STORY_HEADSTART if String(p.get("a05_choice", "")) == String(FACTIONS[f].story) else 0
	e.joined_at = now if now >= 0.0 else now_s()
	e.dues_at = e.joined_at
	return "You've joined %s. %s" % [String(FACTIONS[f].name), "They remember whose side you took at Mission 5." if int(e.standing) > 0 else ""]

static func leave(p: Dictionary) -> String:
	var e := state(p)
	if faction(p) == "":
		return ""
	var n := faction_name(p)
	e.faction = ""
	e.standing = 0
	e.own_name = ""
	return "You've walked away from %s." % n

## standing grows a little each day you're in
static func accrue_standing(p: Dictionary, now := -1.0) -> void:
	var e := state(p)
	if not FACTIONS.has(faction(p)):
		return
	var t := now if now >= 0.0 else now_s()
	var days := int((t - float(e.dues_at)) / DAY)
	if days > 0:
		e.standing = int(e.standing) + days * STANDING_DAY
		e.dues_at = float(e.dues_at) + days * DAY

static func tithe(p: Dictionary) -> String:
	if not FACTIONS.has(faction(p)):
		return "You're not in a faction."
	if int(p.get("nex", 0)) < TITHE:
		return "◆ %d." % TITHE
	p.nex = int(p.get("nex", 0)) - TITHE
	var before := rank_of(int(state(p).standing))
	state(p).standing = int(state(p).standing) + TITHE_STANDING
	var after := rank_of(int(state(p).standing))
	return ("You rise to %s." % rank_name(p)) if after > before else "%s notes your contribution." % faction_name(p)

static func cant_found_faction(p: Dictionary, influence := -1) -> String:
	if faction(p) == "own":
		return "You lead %s." % faction_name(p)
	if crew(p).is_empty():
		return "A faction starts as a crew."
	if (crew(p).turf as Array).size() < FOUND_FACTION_TURF:
		return "Hold %d turf first (you hold %d)." % [FOUND_FACTION_TURF, (crew(p).turf as Array).size()]
	var inf := _inf(p, influence)
	if inf < FOUND_FACTION_INFLUENCE:
		return "The powers only answer to the FEARED: %d influence (you have %d)." % [FOUND_FACTION_INFLUENCE, inf]
	if int(p.get("nex", 0)) < FOUND_FACTION:
		return "◆ %d." % FOUND_FACTION
	return ""

static func found_faction(p: Dictionary, faction_name_: String, influence := -1) -> String:
	var why := cant_found_faction(p, influence)
	if why != "":
		return why
	var n := faction_name_.strip_edges().substr(0, 28)
	if n == "":
		n = String(crew(p).name)
	p.nex = int(p.get("nex", 0)) - FOUND_FACTION
	var e := state(p)
	e.faction = "own"
	e.own_name = n
	e.standing = 0
	return "%s stands beside the Controllers, the Breakers and the Resonants. Tribute rises by half." % n

# --------------------------------------------------------------------------------------------- influence
static func influence_parts(p: Dictionary) -> Array:
	if not p.get("empire") is Dictionary:
		return []
	var e := state(p)
	var biz := 0
	for id in (e.biz as Dictionary):
		biz += int(business(String(id)).get("price", 0)) * int((e.biz[id] as Dictionary).get("level", 1)) / 500
	var c: Dictionary = e.crew
	var cr := 0 if c.is_empty() else 40 + (c.get("turf", []) as Array).size() * 50 + int(c.get("muscle", 0)) * 5
	var fac := 300 if faction(p) == "own" else (rank_of(int(e.standing)) * 40 + (20 if faction(p) != "" else 0))
	return [["BUSINESSES", biz], ["CREW", cr], ["FACTION", fac]]
