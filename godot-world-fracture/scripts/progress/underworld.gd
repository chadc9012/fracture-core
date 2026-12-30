extends RefCounted
## THE UNDERWORLD's rules (owner, Dec 29: "storyline if player chooses to not do the storyline and wants to do heist be a
## villain own a gang or a fraction"): what finishing each of its missions (data/dialogue/side_missions.json, category
## "underworld", tools/campaign/side/underworld.py) does to the player's world. Pure: every call takes the profile.
##   rank      the player's standing in the city's underworld, RANKS (Nobody … Kingpin); never goes down
##   crew      V03: LIFE's crew founded with the name picked in the back room (no fee — the crew earned it), three strong
##   turf      a district of LIFE's turf taken (no fee: it was taken, not bought)
##   recruit   members joined
##   faction   V11's choice: "seat" joins the Ascendancy as a Captain (standing 300), "crown" founds the player's own
##             syndicate under the crew's name
##   heists    V09: the three Grand Casino heists open to the underworld whatever the main story has reached
## The state lives on the profile as `underworld` = { rank, choices: {mission: option} }.
const Life := preload("res://scripts/progress/life.gd")

const RANKS := ["Nobody", "Street Hustler", "Crew Boss", "Gang Leader", "Syndicate Head", "Underboss of the City", "Kingpin of Neon City"]
const CREW_FOR := { "jackals": "Neon Jackals", "kings": "Redline Kings", "ghosts": "Ninth Street Ghosts" }
const CREW_COLOUR := { "jackals": "crimson", "kings": "gold", "ghosts": "violet" }

static func state(p: Dictionary) -> Dictionary:
	if not p.has("underworld") or typeof(p.underworld) != TYPE_DICTIONARY:
		p.underworld = { "rank": 0, "choices": {} }
	var u: Dictionary = p.underworld
	if not u.has("choices"):
		u.choices = {}
	return u

static func rank(p: Dictionary) -> int:
	return int(state(p).get("rank", 0))

static func title(p: Dictionary) -> String:
	return RANKS[clampi(rank(p), 0, RANKS.size() - 1)]

## the Grand Casino heists are open to whoever emptied the Crown (V09), story or no story
static func heists_open(p: Dictionary) -> bool:
	return bool(state(p).get("heists", false))

## a mission of the underworld finished: its effects on the profile; `choice` is what the player picked in it (if it
## had a choice). Returns the lines to toast.
static func apply(p: Dictionary, mission: String, fx: Dictionary, choice := "", now := -1) -> Array:
	var u := state(p)
	var out: Array = []
	if choice != "":
		u.choices[mission] = choice
	var l: Dictionary = Life.state(p)
	if bool(fx.get("crew", false)) and not Life.has_crew(p):
		var key := choice if CREW_FOR.has(choice) else "jackals"
		l.crew = { "name": CREW_FOR[key], "colour": String(CREW_COLOUR[key]), "members": 3, "turf": [], "since": Life._now(now), "patrol": Life._now(now) }
		out.append("%s is on the street · you run it" % CREW_FOR[key])
	if int(fx.get("recruit", 0)) > 0 and Life.has_crew(p):
		l.crew.members = mini(int(l.crew.members) + int(fx.recruit), Life.CREW_MAX)
		out.append("%d joined the crew" % int(fx.recruit))
	var d := String(fx.get("turf", ""))
	if d != "" and Life.has_crew(p) and d in Life.TURF:
		var turf: Array = l.crew.turf
		if d not in turf:
			turf.append(d)
			l.crew.patrol = Life._now(now)
			out.append("%s now runs %s" % [String(l.crew.name), d])
	if bool(fx.get("faction", false)):
		var pick := choice if choice != "" else String(u.choices.get(mission, ""))
		if pick == "seat":
			l.faction = { "id": "ascendancy", "standing": 300, "since": Life._now(now), "stipend_day": -1 }
			out.append("A Captain of the Ascendancy")
		elif pick == "crown":
			var n := (String(l.crew.get("name", "The Crew")) if Life.has_crew(p) else "The Crew") + " Syndicate"
			l.faction = { "id": "own", "own": true, "name": n, "since": Life._now(now), "stipend_day": -1 }
			out.append("%s is founded · you lead it" % n)
	if bool(fx.get("heists", false)):
		u.heists = true
		out.append("The Grand Casino heists are open to you")
	var r := int(fx.get("rank", 0))
	if r > rank(p):
		u.rank = r
		out.append("UNDERWORLD · %s" % title(p))
	l.deeds = int(l.get("deeds", 0)) + 1
	return out
