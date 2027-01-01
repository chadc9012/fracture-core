extends RefCounted
## Flair: Destiny's inventory slots that are about you rather than your fight (owner, Jan 1 "Start your suggested order":
## the ship and the personal ride first, then NOVA shells, then gear colour sets). Pure rules over the profile; the
## character menu's INVENTORY → FLAIR lists them and a tap moves to the next one.
##   SHIP            your jumpship: the Horizon Dropship everyone starts with, or any aircraft you own at a hangar
##                   (airport.gd) that has its model. It flies the launch card's travel (front/launch_card.gd).
##                   Saved as profile `ship`.
##   PERSONAL RIDE   the car your RIDE brings in the lands (world/land_ride.gd) and DELIVER brings in the city — any car
##                   you own (vehicle_request.gd personal_vehicle, profile `personal_vehicle`).
## No new models: the ships are the flights' own aircraft, the rides the garage's cars.
const Air := preload("res://scripts/airport/airport.gd")
const VehicleRequest := preload("res://scripts/garage/vehicle_request.gd")
const Catalog := preload("res://scripts/garage/catalog.gd")

const DEFAULT_SHIP := "horizon-dropship"

static func ship_model(id: String) -> String:
	var a: Dictionary = Air.AIRCRAFT.get(id, {})
	return "res://models/fleet/%s" % String(a.get("model", id + ".glb"))

static func ship_name(id: String) -> String:
	return String(Air.AIRCRAFT.get(id, {}).get("name", id))

## the ships you can fly: the starter, then every aircraft you own (any airport), each once, with a model on disk
static func ships(profile: Dictionary) -> Array:
	var out: Array = [DEFAULT_SHIP]
	var owned: Dictionary = Air.air(profile).aircraft
	for at in owned:
		for c in owned[at]:
			var id := String(c)
			if not out.has(id) and Air.AIRCRAFT.has(id) and ResourceLoader.exists(ship_model(id)):
				out.append(id)
	return out

static func ship(profile: Dictionary) -> String:
	var s := String(profile.get("ship", ""))
	return s if ships(profile).has(s) else DEFAULT_SHIP

static func set_ship(profile: Dictionary, id: String) -> String:
	if not ships(profile).has(id):
		return "Buy it at an airport's hangar first"
	profile["ship"] = id
	return "%s is your jumpship" % ship_name(id)

## the rides you can make personal: the cars you own (not the bikes, which are summoned anyway), by name
static func rides(profile: Dictionary) -> Array:
	var out: Array = []
	for c in VehicleRequest.choices(profile):
		if String(c.mode) == "deliver":
			out.append(String(c.id))
	return out

static func ride(profile: Dictionary) -> String:
	return VehicleRequest.personal_vehicle(profile)

static func ride_name(id: String) -> String:
	return String(Catalog.vehicle(id).get("name", id)) if id != "" else "none"

## the next one along (wrapping): what a tap on the FLAIR row does
static func next_of(list: Array, cur: String) -> String:
	if list.is_empty():
		return ""
	var i := list.find(cur)
	return String(list[(i + 1) % list.size()])
