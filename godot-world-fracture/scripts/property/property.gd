extends RefCounted
## Property you can own, like GTA Online's (owner, Dec 5: "Allow buying business, bunkers, Hangers garages. Everything
## you can do in GTA V and destiny"). Four kinds, bought with Nex from the PROPERTIES screen (property_screen.gd):
##   business — makes money while you are away, as long as it has supplies; supplies run down as it works and you buy
##              them back (RESUPPLY). Upgrades: equipment (+50% output), staff (+30% output, supplies last longer),
##              security (a rival crew can't hit the stock).
##   bunker   — a business too (arms research and manufacture), dearer and richer, out in the wilds.
##   hangar   — the airports' own hangars (airport.gd): owning one is owning a hangar there (airside access, somewhere to
##              keep aircraft).
##   garage   — storage for the cars you own (dealership.gd), 10 to 50 spaces; the screen shows what's parked where.
## The money a business makes builds up on its own (real time, so it is there when you come back) to a cap: 10 hours'
## worth, so you come back to it. Collecting pays it into your Nex. An unguarded business holding a lot of stock can be
## hit by a rival crew when you collect: a share of the stock is lost (security stops it). Pure: everything is in the
## profile ("property"), so it goes with the cloud save; `now` is passed in (unix seconds) so tests can move time.

const Airport := preload("res://scripts/airport/airport.gd")

const CAP_HOURS := 10.0
const SUPPLY_HOURS := 6.0        # a full load of supplies lasts this long at base staff
const RAID_STOCK := 0.5          # an unguarded business holding over half its cap can be hit
const RAID_CHANCE := 0.25
const RAID_LOSS := 0.4

## the catalogue: id → name, kind, where, price, base income an hour (businesses) or spaces (garages), the resupply
## price for a full load, and one line for the card
const CATALOG := {
	# businesses (Nexus and Neon City)
	"club-afterglow": { "name": "Afterglow Nightclub", "kind": "business", "city": "Neon City", "price": 85000, "income": 4200, "resupply": 6000,
		"line": "A three-floor club on the Neon strip. Bigger nights, bigger takings." },
	"wash-sudline": { "name": "Sudline Car Wash", "kind": "business", "city": "Nexus City", "price": 26000, "income": 1100, "resupply": 1400,
		"line": "Six bays off the avenue. Steady, cheap to run." },
	"arcade-pixelhaus": { "name": "Pixelhaus Arcade", "kind": "business", "city": "Neon City", "price": 48000, "income": 2100, "resupply": 2800,
		"line": "Cabinets, prize machines and a back room for planning jobs." },
	"auto-torque": { "name": "Torque & Bolt Auto Shop", "kind": "business", "city": "Nexus City", "price": 62000, "income": 2900, "resupply": 3600,
		"line": "Customer cars in, tuned cars out. Your own lift in the back." },
	"cargo-pier9": { "name": "Pier 9 Cargo Warehouse", "kind": "business", "city": "Nexus City", "price": 74000, "income": 3500, "resupply": 5200,
		"line": "Containers off the harbour, sold on to whoever's buying." },
	"agency-blackline": { "name": "Blackline Security Agency", "kind": "business", "city": "Nexus City", "price": 110000, "income": 5200, "resupply": 7000,
		"line": "Contracts for the people who can afford protection. An office with a view." },
	# bunkers
	"bunker-highlands": { "name": "Highlands Bunker", "kind": "bunker", "city": "Nexus Highlands", "price": 145000, "income": 6800, "resupply": 9500,
		"line": "Cut into the ridge above Nexus. Research, manufacture, a firing range." },
	"bunker-wastes": { "name": "Wastelands Bunker", "kind": "bunker", "city": "the Wastelands", "price": 120000, "income": 5900, "resupply": 8200,
		"line": "Under the dunes past Fort Kessler. Nobody comes out here." },
	# garages
	"garage-midtown": { "name": "Midtown Garage", "kind": "garage", "city": "Nexus City", "price": 18000, "spaces": 10,
		"line": "Ten spaces under an office block on the avenue." },
	"garage-harbor": { "name": "Harbor Lock-Up", "kind": "garage", "city": "Nexus City", "price": 34000, "spaces": 20,
		"line": "Twenty spaces in a converted dock shed. Roller doors, workbench." },
	"garage-skyline": { "name": "Skyline Tower Vault", "kind": "garage", "city": "Neon City", "price": 90000, "spaces": 50,
		"line": "Fifty spaces on three floors under a Neon City tower. A car lift to the showroom." },
}

## the upgrades every business and bunker takes: one level each
const UPGRADES := {
	"equipment": { "name": "Equipment", "share": 0.35, "line": "+50% output" },
	"staff": { "name": "Staff", "share": 0.25, "line": "+30% output, supplies last 50% longer" },
	"security": { "name": "Security", "share": 0.2, "line": "No more raids on your stock" },
}

## the listing photo (textures/property/, Meshy-generated, Dec 5: "show the buildings user will be buying like Gta")
static func photo(id: String) -> Texture2D:
	var path := "res://textures/property/%s.jpg" % ("hangar" if id.begins_with("hangar-") else id)
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

static func earns(kind: String) -> bool:
	return kind in ["business", "bunker"]

## the profile's property ledger (made on first use): { owned: { id: {bought, stock, supplies, at, upgrades{}} } }
static func book(profile: Dictionary) -> Dictionary:
	if not profile.has("property") or not (profile.property is Dictionary):
		profile["property"] = { "owned": {} }
	if not profile.property.has("owned"):
		profile.property["owned"] = {}
	return profile.property

static func owns(profile: Dictionary, id: String) -> bool:
	return book(profile).owned.has(id)

## every property on the market: the catalogue and the airports' hangars ("hangar-<code>")
static func listings() -> Array:
	var out: Array = []
	for id in CATALOG:
		var c: Dictionary = (CATALOG[id] as Dictionary).duplicate()
		c["id"] = id
		out.append(c)
	for code in Airport.AIRPORTS:
		var a: Dictionary = Airport.AIRPORTS[code]
		out.append({ "id": "hangar-" + code, "name": "Hangar · " + String(a.name), "kind": "hangar", "city": String(a.city), "price": Airport.HANGAR_PRICE,
			"line": "Your own hangar at %s: airside without a ticket, room for your aircraft." % String(a.tag), "code": code })
	return out

static func listing(id: String) -> Dictionary:
	for l in listings():
		if String(l.id) == id:
			return l
	return {}

static func _ok(profile: Dictionary, id: String) -> bool:
	return owns(profile, id) or (id.begins_with("hangar-") and Airport.owns_hangar(profile, id.substr(7)))

static func owned_ids(profile: Dictionary) -> Array:
	var out: Array = []
	for l in listings():
		if _ok(profile, String(l.id)):
			out.append(String(l.id))
	return out

## buy a property; returns a line for the screen
static func buy(profile: Dictionary, id: String, now: float) -> String:
	var l := listing(id)
	if l.is_empty():
		return "Not for sale"
	if _ok(profile, id):
		return "You already own %s" % String(l.name)
	if String(l.kind) == "hangar":
		return Airport.buy_hangar(profile, String(l.code), Airport.BAYS[0])
	var price := int(l.price)
	if int(profile.get("nex", 0)) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.get("nex", 0))]
	profile.nex = int(profile.nex) - price
	book(profile).owned[id] = { "bought": now, "stock": 0.0, "supplies": 1.0 if earns(String(l.kind)) else 0.0, "at": now, "upgrades": {} }
	return "%s is yours · -%d Nex" % [String(l.name), price]

static func has_upgrade(profile: Dictionary, id: String, up: String) -> bool:
	return owns(profile, id) and bool((book(profile).owned[id].upgrades as Dictionary).get(up, false))

static func upgrade_price(id: String, up: String) -> int:
	return int(round(float(CATALOG[id].price) * float(UPGRADES[up].share) / 100.0) * 100.0)

static func buy_upgrade(profile: Dictionary, id: String, up: String, now: float) -> String:
	if not owns(profile, id) or not earns(String(CATALOG[id].kind)) or not UPGRADES.has(up):
		return "Can't upgrade that"
	if has_upgrade(profile, id, up):
		return "Already fitted"
	settle(profile, id, now)     # the old rate up to now, the new one after
	var p := upgrade_price(id, up)
	if int(profile.get("nex", 0)) < p:
		return "Needs %d Nex" % p
	profile.nex = int(profile.nex) - p
	book(profile).owned[id].upgrades[up] = true
	return "%s fitted · -%d Nex" % [String(UPGRADES[up].name), p]

## Nex an hour while supplied, with the upgrades
static func rate(profile: Dictionary, id: String) -> float:
	var r := float(CATALOG[id].get("income", 0))
	if has_upgrade(profile, id, "equipment"):
		r *= 1.5
	if has_upgrade(profile, id, "staff"):
		r *= 1.3
	return r

static func cap(profile: Dictionary, id: String) -> float:
	return rate(profile, id) * CAP_HOURS

## bring a business up to `now`: stock builds while there are supplies, supplies run down, both stop at their limits
static func settle(profile: Dictionary, id: String, now: float) -> void:
	if not owns(profile, id) or not earns(String(CATALOG[id].kind)):
		return
	var o: Dictionary = book(profile).owned[id]
	var hours := maxf(0.0, now - float(o.at)) / 3600.0
	o.at = now
	if hours <= 0.0:
		return
	var last := SUPPLY_HOURS * (1.5 if has_upgrade(profile, id, "staff") else 1.0)
	var working := minf(hours, float(o.supplies) * last)
	o.supplies = maxf(0.0, float(o.supplies) - working / last)
	o.stock = minf(cap(profile, id), float(o.stock) + working * rate(profile, id))

## what's waiting to collect at `now`
static func ready(profile: Dictionary, id: String, now: float) -> int:
	settle(profile, id, now)
	return int(book(profile).owned[id].stock) if owns(profile, id) and earns(String(CATALOG[id].kind)) else 0

static func supplies(profile: Dictionary, id: String, now: float) -> float:
	settle(profile, id, now)
	return float(book(profile).owned[id].supplies) if owns(profile, id) else 0.0

## pay out the stock. `roll` (0..1) decides a raid on an unguarded business holding a lot; returns a line
static func collect(profile: Dictionary, id: String, now: float, roll: float) -> String:
	var n := ready(profile, id, now)
	if n <= 0:
		return "Nothing to collect yet"
	var o: Dictionary = book(profile).owned[id]
	var line := ""
	if not has_upgrade(profile, id, "security") and float(n) > cap(profile, id) * RAID_STOCK and roll < RAID_CHANCE:
		var lost := int(float(n) * RAID_LOSS)
		n -= lost
		line = "A rival crew hit %s and got away with %d Nex of stock — fit Security. " % [String(CATALOG[id].name), lost]
	profile.nex = int(profile.get("nex", 0)) + n
	o.stock = 0.0
	return line + "+%d Nex collected" % n

static func resupply_price(profile: Dictionary, id: String, now: float) -> int:
	var need := 1.0 - supplies(profile, id, now)
	return int(ceil(float(CATALOG[id].resupply) * need / 100.0) * 100.0)

static func resupply(profile: Dictionary, id: String, now: float) -> String:
	if not owns(profile, id) or not earns(String(CATALOG[id].kind)):
		return "Nothing to resupply"
	var p := resupply_price(profile, id, now)
	if p <= 0:
		return "Supplies are full"
	if int(profile.get("nex", 0)) < p:
		return "Needs %d Nex" % p
	profile.nex = int(profile.nex) - p
	book(profile).owned[id].supplies = 1.0
	return "Supplies topped up · -%d Nex" % p

## garage spaces you own in all, and the cars you own (dealership.gd's list)
static func spaces(profile: Dictionary) -> int:
	var n := 0
	for id in book(profile).owned:
		if CATALOG.has(id) and String(CATALOG[id].kind) == "garage":
			n += int(CATALOG[id].spaces)
	return n

static func cars(profile: Dictionary) -> Array:
	return Array(profile.get("cars_owned", []))

## your cars across your garages, in order of purchase: [{garage, cars[]}]; cars past the spaces stay "on the street"
static func parking(profile: Dictionary) -> Array:
	var out: Array = []
	var left := cars(profile).duplicate()
	for id in book(profile).owned:
		if CATALOG.has(id) and String(CATALOG[id].kind) == "garage":
			var n := int(CATALOG[id].spaces)
			out.append({ "garage": String(CATALOG[id].name), "spaces": n, "cars": left.slice(0, n) })
			left = left.slice(n)
	if not left.is_empty():
		out.append({ "garage": "On the street", "spaces": 0, "cars": left })
	return out

## the money every business has waiting (for the screen's header)
static func total_ready(profile: Dictionary, now: float) -> int:
	var n := 0
	for id in book(profile).owned:
		if CATALOG.has(id) and earns(String(CATALOG[id].kind)):
			n += ready(profile, id, now)
	return n
