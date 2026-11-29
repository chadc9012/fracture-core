extends RefCounted
## Homes and family (owner, Nov 28: "start … even a family in the woods" — then: "You can have a family anywhere not
## just the woods"). Nothing here is required; it is a life you can build on the side of everything else.
##   HOMES   for sale all over the world — a city apartment, a townhouse, a Neon City loft, a beach house, a desert
##           ranch, a cabin in the Verdant Forest, a Frostveil lodge, a Wastelands bunker, a villa, a penthouse. Bought
##           with Nex; the best ones also want influence (influence.gd). Apartment 12-04 is everyone's to begin with.
##   FAMILY  lives in whichever home you make the family home, and moves when you say. A partner is someone you've got
##           to know (npc memory.gd affinity CLOSE+) who agrees to move in; children are adopted, or come along once
##           you've been together a while; pets come home from the shelter (a horse needs land).
##   UPKEEP  each day costs a little Nex for the children and pets; paid days and visits home keep the family happy,
##           neglect wears it down — at nothing, a partner leaves (the children stay with you).
##   FAMILY counts toward influence (influence.gd parts): FAMILY and PROPERTY.
## Pure rules over the profile's `life` (the caller loads and saves the profile):
##   { "homes": [ids], "family_home": id, "family": [{id, role, name, age, kind, since, born_day}], "happy": 0..100,
##     "day": last settled day, "visited": day, "kids_named": int }
## Days are whole days since the Unix epoch (`today()`), so a test can pass its own.

const Influence := preload("res://scripts/progress/influence.gd")

const STARTER := "apt-1204"
## every home there is: where it is, what it costs, how many rooms (people besides you), the influence it wants
const HOMES := [
	{ "id": "apt-1204", "name": "Apartment 12-04", "region": "Nexus City", "kind": "apartment", "price": 0, "rooms": 2, "influence": 0, "land": false,
		"blurb": "Where it starts. Two rooms over the street, the train in the windows." },
	{ "id": "swamp-stilt", "name": "Stilt House", "region": "Swamps", "kind": "stilt house", "price": 5000, "rooms": 2, "influence": 0, "land": true,
		"blurb": "Up on stilts over the black water, a boat tied under the porch." },
	{ "id": "harrow-row", "name": "Harrow Row House", "region": "Old Harrow", "kind": "row house", "price": 7000, "rooms": 3, "influence": 0, "land": false,
		"blurb": "Brick, narrow and older than the Fracture. The neighbours look out for each other." },
	{ "id": "vrd-cabin", "name": "Eldergrove Cabin", "region": "Verdant Forest", "kind": "cabin", "price": 9000, "rooms": 4, "influence": 0, "land": true,
		"blurb": "Logs and a stone chimney at the end of a trail, a garden and a creek. A homestead, if you want one." },
	{ "id": "waste-bunker", "name": "Dust Bunker", "region": "The Wastelands", "kind": "bunker", "price": 12000, "rooms": 3, "influence": 0, "land": true,
		"blurb": "A pre-Fracture shelter dug into a mesa. Nobody gets in you don't let in." },
	{ "id": "nexus-townhouse", "name": "Ashgrove Townhouse", "region": "Nexus City", "kind": "townhouse", "price": 18000, "rooms": 4, "influence": 150, "land": false,
		"blurb": "A quiet street on the edge of the city: a yard, a school two blocks away." },
	{ "id": "gold-farm", "name": "Goldenreach Farmhouse", "region": "Goldenreach", "kind": "farmhouse", "price": 20000, "rooms": 6, "influence": 0, "land": true,
		"blurb": "Wheat to the horizon, a barn, a porch swing. Room for a big family." },
	{ "id": "sol-ranch", "name": "Mirage Ranch", "region": "Solmara Desert", "kind": "ranch", "price": 22000, "rooms": 5, "influence": 150, "land": true,
		"blurb": "Adobe walls, a corral, solar on every roof and the dunes at sunset." },
	{ "id": "neon-loft", "name": "Neon City Loft", "region": "Neon City", "kind": "loft", "price": 26000, "rooms": 2, "influence": 400, "land": false,
		"blurb": "Forty floors up, the whole city's lights through one glass wall." },
	{ "id": "frv-lodge", "name": "Frostveil Lodge", "region": "Frostveil", "kind": "lodge", "price": 28000, "rooms": 5, "influence": 400, "land": true,
		"blurb": "Timber and snow, a fire that never goes out, the glacier out back." },
	{ "id": "tha-beach", "name": "Thalassia Beach House", "region": "Thalassia", "kind": "beach house", "price": 32000, "rooms": 4, "influence": 400, "land": false,
		"blurb": "White walls on the sand, the seaplanes coming in over the reef." },
	{ "id": "azi-villa", "name": "Azure Isles Villa", "region": "Azure Isles", "kind": "villa", "price": 60000, "rooms": 6, "influence": 800, "land": true,
		"blurb": "Its own cove, its own dock, its own island, almost." },
	{ "id": "origin-penthouse", "name": "Capital Penthouse", "region": "The Origin Engine — the Capital", "kind": "penthouse", "price": 120000, "rooms": 5, "influence": 1500, "land": false,
		"blurb": "The top of the Capital. The people who run the world live on the floors below you." },
]

## pets from the shelter (a horse needs a home with land)
const PETS := {
	"dog": { "name": "Dog", "fee": 300, "upkeep": 10, "land": false, "names": ["Bolt", "Rook", "Juno", "Biscuit", "Ash", "Diesel"] },
	"cat": { "name": "Cat", "fee": 200, "upkeep": 6, "land": false, "names": ["Static", "Miso", "Pixel", "Smoke", "Nova", "Pepper"] },
	"husky": { "name": "Husky", "fee": 600, "upkeep": 14, "land": false, "names": ["Frost", "Kodiak", "Luna", "Storm"] },
	"horse": { "name": "Horse", "fee": 2500, "upkeep": 30, "land": true, "names": ["Dune", "Ember", "Ghost", "Copper"] },
}
const KID_NAMES := ["Mira", "Theo", "Ayo", "Lena", "Kai", "Zuri", "Eli", "Noor", "Sol", "Ivy", "Remy", "Tavi"]
const ADOPT_FEE := 2500
const CHILD_UPKEEP := 25
const CLOSE := 60              # memory.gd: 60+ is a close friend — someone who would move in with you
const TOGETHER_DAYS := 7       # together this long and a child can come along
const GROW_DAYS := 7           # a child is a year older every week of real days
const HAPPY_START := 70
const VISIT_HAPPY := 8
const PAID_HAPPY := 2
const NEGLECT := 6             # a day you couldn't pay costs this much happiness

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

static func first(m: Dictionary) -> String:
	return String(m.get("name", "")).get_slice(" ", 0)

static func home(id: String) -> Dictionary:
	for h in HOMES:
		if String(h.id) == id:
			return h
	return {}

static func life(p: Dictionary) -> Dictionary:
	var l: Dictionary = p.get("life", {}) if p.get("life") is Dictionary else {}
	if not l.has("homes"):
		l.homes = [STARTER]
	if not (l.homes as Array).has(STARTER):
		(l.homes as Array).push_front(STARTER)
	if not l.has("family_home"):
		l.family_home = STARTER
	if not l.has("family"):
		l.family = []
	if not l.has("happy"):
		l.happy = HAPPY_START
	if not l.has("day"):
		l.day = -1
	if not l.has("visited"):
		l.visited = -1
	if not l.has("kids_named"):
		l.kids_named = 0
	p.life = l
	return l

static func owns(p: Dictionary, id: String) -> bool:
	return (life(p).homes as Array).has(id)

static func members(p: Dictionary, role := "") -> Array:
	return (life(p).family as Array).filter(func(m): return role == "" or String(m.role) == role)

static func partner(p: Dictionary) -> Dictionary:
	var ps := members(p, "partner")
	return ps[0] if not ps.is_empty() else {}

## the people living in the family home (pets don't take a room)
static func room_used(p: Dictionary) -> int:
	return members(p).filter(func(m): return String(m.role) != "pet").size()

static func rooms(p: Dictionary) -> int:
	return int(home(String(life(p).family_home)).get("rooms", 0))

static func has_room(p: Dictionary) -> bool:
	return room_used(p) < rooms(p)

# --------------------------------------------------------------------------------------------- homes
## why a home can't be bought now ("" when it can)
static func cant_buy(p: Dictionary, id: String, influence := -1) -> String:
	var h := home(id)
	if h.is_empty():
		return "No such home."
	if owns(p, id):
		return "It's yours."
	var inf := influence if influence >= 0 else Influence.score(p)
	if inf < int(h.influence):
		return "They'll only sell to someone with %d influence (you have %d)." % [int(h.influence), inf]
	if int(p.get("nex", 0)) < int(h.price):
		return "◆ %d — you have ◆ %d." % [int(h.price), int(p.get("nex", 0))]
	return ""

static func buy_home(p: Dictionary, id: String, influence := -1) -> String:
	var why := cant_buy(p, id, influence)
	if why != "":
		return why
	var h := home(id)
	p.nex = int(p.get("nex", 0)) - int(h.price)
	(life(p).homes as Array).append(id)
	return "The keys to %s, %s. −◆ %d" % [String(h.name), String(h.region), int(h.price)]

## moves the family to another home you own (it needs the rooms, and a horse needs land)
static func move_family(p: Dictionary, id: String) -> String:
	if not owns(p, id):
		return "You don't own it."
	var h := home(id)
	if room_used(p) > int(h.rooms):
		return "%s has %d rooms; your family needs %d." % [String(h.name), int(h.rooms), room_used(p)]
	if not bool(h.land) and members(p, "pet").any(func(m): return bool((PETS.get(String(m.kind), {}) as Dictionary).get("land", false))):
		return "The horse needs land."
	life(p).family_home = id
	return "The family is moving to %s." % String(h.name) if not members(p).is_empty() else "%s is home now." % String(h.name)

# --------------------------------------------------------------------------------------------- family
## why `person` (a people.gd person) won't move in ("" when they would). `affinity` from npc memory.gd.
static func cant_ask(p: Dictionary, person: Dictionary, affinity: int) -> String:
	if not partner(p).is_empty():
		return "You already share a home with %s." % first(partner(p))
	if int(person.get("age", 0)) < 18:
		return "No."
	if bool(person.get("unique", false)) or String(person.get("job", "")).contains("police"):
		return "%s's life doesn't have room for that." % String(person.get("name", "They"))
	if affinity < CLOSE:
		return "You'd need to be close first (%d / %d)." % [affinity, CLOSE]
	if not has_room(p):
		return "There's no room at %s." % String(home(String(life(p).family_home)).name)
	return ""

static func ask_to_move_in(p: Dictionary, person: Dictionary, affinity: int, day := -1) -> String:
	var why := cant_ask(p, person, affinity)
	if why != "":
		return why
	var d := day if day >= 0 else today()
	(life(p).family as Array).append({ "id": String(person.id), "role": "partner", "name": String(person.name),
		"age": int(person.get("age", 30)), "kind": String(person.get("job", "")), "since": d, "born_day": -1 })
	life(p).happy = mini(100, int(life(p).happy) + 10)
	return "%s moves into %s." % [String(person.name), String(home(String(life(p).family_home)).name)]

static func _kid_name(p: Dictionary) -> String:
	var l := life(p)
	var n := String(KID_NAMES[int(l.kids_named) % KID_NAMES.size()])
	l.kids_named = int(l.kids_named) + 1
	return n

## adopts a child (any age 2-12 the agency has; `age` picks one). Alone or together, with a room for them.
static func adopt(p: Dictionary, age := 6, day := -1) -> String:
	if not has_room(p):
		return "There's no room for a child at %s." % String(home(String(life(p).family_home)).name)
	if int(p.get("nex", 0)) < ADOPT_FEE:
		return "The agency's fee is ◆ %d." % ADOPT_FEE
	var d := day if day >= 0 else today()
	p.nex = int(p.get("nex", 0)) - ADOPT_FEE
	var n := _kid_name(p)
	(life(p).family as Array).append({ "id": "kid-%d" % int(life(p).kids_named), "role": "child", "name": n,
		"age": clampi(age, 2, 12), "kind": "adopted", "since": d, "born_day": d - clampi(age, 2, 12) * GROW_DAYS })
	life(p).happy = mini(100, int(life(p).happy) + 8)
	return "%s comes home. Age %d." % [n, clampi(age, 2, 12)]

## why a baby can't come along yet ("" when it can)
static func cant_have_child(p: Dictionary, day := -1) -> String:
	var pt := partner(p)
	if pt.is_empty():
		return "That's a thing for two."
	var d := day if day >= 0 else today()
	if d - int(pt.since) < TOGETHER_DAYS:
		return "You and %s have been together %d days — give it a week." % [first(pt), d - int(pt.since)]
	for m in members(p, "child"):
		if String(m.kind) == "born" and d - int(m.born_day) < TOGETHER_DAYS:
			return "%s is only %d days old." % [String(m.name), d - int(m.born_day)]
	if int(life(p).happy) < 60:
		return "Things at home aren't good enough for that right now."
	if not has_room(p):
		return "You'd need a bigger home."
	return ""

static func have_child(p: Dictionary, day := -1) -> String:
	var why := cant_have_child(p, day)
	if why != "":
		return why
	var d := day if day >= 0 else today()
	var n := _kid_name(p)
	(life(p).family as Array).append({ "id": "kid-%d" % int(life(p).kids_named), "role": "child", "name": n,
		"age": 0, "kind": "born", "since": d, "born_day": d })
	life(p).happy = mini(100, int(life(p).happy) + 15)
	return "%s is born. You and %s are parents." % [n, first(partner(p))]

static func adopt_pet(p: Dictionary, kind: String, day := -1) -> String:
	var pet: Dictionary = PETS.get(kind, {})
	if pet.is_empty():
		return "The shelter doesn't have one."
	if bool(pet.land) and not bool(home(String(life(p).family_home)).land):
		return "A %s needs land — a ranch, a farm, a cabin." % String(pet.name).to_lower()
	if int(p.get("nex", 0)) < int(pet.fee):
		return "◆ %d to take one home." % int(pet.fee)
	p.nex = int(p.get("nex", 0)) - int(pet.fee)
	var names: Array = pet.names
	var n := String(names[members(p, "pet").size() % names.size()])
	(life(p).family as Array).append({ "id": "pet-%s-%d" % [kind, members(p, "pet").size()], "role": "pet", "name": n,
		"age": 1, "kind": kind, "since": day if day >= 0 else today(), "born_day": -1 })
	return "%s the %s comes home." % [n, String(pet.name).to_lower()]

## a child's age on `day`
static func age_of(m: Dictionary, day := -1) -> int:
	if String(m.role) != "child" or int(m.get("born_day", -1)) < 0:
		return int(m.get("age", 0))
	var d := day if day >= 0 else today()
	return mini(18, (d - int(m.born_day)) / GROW_DAYS)

# --------------------------------------------------------------------------------------------- days
static func upkeep(p: Dictionary) -> int:
	var n := 0
	for m in members(p):
		match String(m.role):
			"child": n += CHILD_UPKEEP
			"pet": n += int((PETS.get(String(m.kind), {}) as Dictionary).get("upkeep", 0))
	return n

## settles the days since the last: upkeep paid from Nex (happier) or not (less happy); a partner leaves at 0.
## Returns the lines to show ([] when nothing happened).
static func settle(p: Dictionary, day := -1) -> Array:
	var l := life(p)
	var d := day if day >= 0 else today()
	var out: Array = []
	if int(l.day) < 0 or members(p).is_empty():
		l.day = d
		return out
	var days := clampi(d - int(l.day), 0, 30)
	l.day = d
	var cost := upkeep(p)
	var paid := 0
	for i in days:
		if int(p.get("nex", 0)) >= cost:
			p.nex = int(p.get("nex", 0)) - cost
			paid += cost
			l.happy = mini(100, int(l.happy) + PAID_HAPPY)
		else:
			l.happy = maxi(0, int(l.happy) - NEGLECT)
		if d - int(l.visited) > 3:
			l.happy = maxi(0, int(l.happy) - 1)   # they miss you
	if paid > 0:
		out.append("Home: −◆ %d for the family (%d days)." % [paid, days])
	if int(l.happy) <= 0 and not partner(p).is_empty():
		var pt := partner(p)
		l.family = (l.family as Array).filter(func(m): return String(m.role) != "partner")
		l.happy = 30
		out.append("%s has moved out." % first(pt))
	return out

## going home: once a day it lifts the family
static func visit(p: Dictionary, day := -1) -> String:
	var l := life(p)
	var d := day if day >= 0 else today()
	if int(l.visited) == d:
		return ""
	l.visited = d
	if members(p).is_empty():
		return ""
	l.happy = mini(100, int(l.happy) + VISIT_HAPPY)
	return "Home. %s." % mood(p)

static func mood(p: Dictionary) -> String:
	var h := int(life(p).happy)
	return "Everyone's happy" if h >= 80 else ("Things are good" if h >= 55 else ("It's been tense" if h >= 30 else "They barely see you"))

## the influence a family and property bring (influence.gd parts)
static func influence_parts(p: Dictionary) -> Array:
	if not p.get("life") is Dictionary:
		return []
	var prop := 0
	for id in life(p).homes:
		prop += int(home(String(id)).get("price", 0)) / 400
	var fam := members(p).filter(func(m): return String(m.role) != "pet").size() * 25
	return [["PROPERTY", prop], ["FAMILY", fam]]
