extends RefCounted
## Vehicle requests (owner, Dec 25: "Create a vehicle request system similar to GTA and destiny combine both"). Pure rules;
## the street (street_slice.gd `request_vehicle`) and its picker do the showing.
##   SUMMON   Destiny's sparrow: a bike or a hover bike is called to your feet in a burst of light (transmat), you are on
##            it at once, and it dissolves a few seconds after you get off. SUMMON_COOLDOWN between calls.
##   DELIVER  GTA's personal vehicle: any car you own is driven to the kerb beside you — an ETA by its class, a horn when it
##            pulls up, unlocked and yours. Ask again and the same car comes to the new spot (the old one leaves). A car
##            wrecked to 100 % damage goes to the MECHANIC: it comes back repaired, MECHANIC_EXTRA seconds later.
## The personal vehicle (the one DELIVER brings by default) rides in the profile ("personal_vehicle") with the cloud save.
## Not indoors, not while driving, not inside a race or a fight's lock (the caller says which: `blocked`).

const Catalog := preload("res://scripts/garage/catalog.gd")
const Dealership := preload("res://scripts/garage/dealership.gd")

const SUMMON_COOLDOWN := 8.0
const MECHANIC_EXTRA := 20.0
const WRECKED := 100
## delivery time by class (s): a light street car comes quick, a heavy one slower
const ETA := { "bike": 6.0, "street": 9.0, "super": 9.0, "muscle": 10.0, "offroad": 13.0, "suv": 12.0, "armored": 16.0, "tank": 22.0 }

## SUMMON for a bike or anything that hovers (the sparrow's kind), DELIVER for the rest
static func mode(id: String) -> String:
	var v := Catalog.vehicle(id)
	if v.is_empty():
		return ""
	if String(v.get("cls", "")) == "bike" or id.contains("hover"):
		return "summon"
	return "deliver"

## what you can ask for: every vehicle you own with a model on disk, the summonable ones first, then the personal car,
## then the rest by name. [{id, name, cls, mode}]
static func choices(profile: Dictionary) -> Array:
	var out: Array = []
	var personal := personal_vehicle(profile)
	for id in Dealership.owned(profile):
		var v := Catalog.vehicle(id)
		if v.is_empty() or not ResourceLoader.exists(String(v.get("model", ""))):
			continue
		out.append({ "id": id, "name": String(v.get("name", id)), "cls": String(v.get("cls", "street")), "mode": mode(id), "personal": id == personal })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := (0 if a.mode == "summon" else (1 if a.personal else 2))
		var kb := (0 if b.mode == "summon" else (1 if b.personal else 2))
		return ka < kb if ka != kb else String(a.name) < String(b.name))
	return out

## the car DELIVER brings when none is named: the one you set, else the first car (not bike) you own
static func personal_vehicle(profile: Dictionary) -> String:
	var set := String(profile.get("personal_vehicle", ""))
	if set != "" and Dealership.owns(profile, set):
		return set
	for id in Dealership.owned(profile):
		if mode(id) == "deliver":
			return id
	return ""

static func set_personal(profile: Dictionary, id: String) -> String:
	if not Dealership.owns(profile, id) or mode(id) != "deliver":
		return "Only a car you own can be your personal vehicle"
	profile["personal_vehicle"] = id
	return "%s is your personal vehicle" % String(Catalog.vehicle(id).get("name", id))

## "" if the request can go ahead, otherwise why not. `state`: {last_summon: seconds}, `now` in seconds, `blocked` the
## caller's reason ("" if none: indoors, driving, a race, a lock-down)
static func can_request(id: String, state: Dictionary, now: float, blocked: String, profile: Dictionary) -> String:
	if blocked != "":
		return blocked
	if not Dealership.owns(profile, id):
		return "You don't own that"
	var m := mode(id)
	if m == "":
		return "No such vehicle"
	if m == "summon":
		var wait := SUMMON_COOLDOWN - (now - float(state.get("last_summon", -1000.0)))
		if wait > 0.0:
			return "Summon recharging — %ds" % ceili(wait)
	return ""

## seconds until a DELIVER car pulls up: its class's time, the mechanic's on top if it was wrecked
static func eta(id: String, damage: int) -> float:
	var t := float(ETA.get(String(Catalog.vehicle(id).get("cls", "street")), 10.0))
	return t + (MECHANIC_EXTRA if damage >= WRECKED else 0.0)

## the line shown when it is on its way
static func on_its_way(id: String, damage: int) -> String:
	var name := String(Catalog.vehicle(id).get("name", id))
	if mode(id) == "summon":
		return name
	if damage >= WRECKED:
		return "The mechanic is bringing your %s back repaired — %ds" % [name, int(eta(id, damage))]
	return "Your %s is on its way — %ds" % [name, int(eta(id, damage))]
