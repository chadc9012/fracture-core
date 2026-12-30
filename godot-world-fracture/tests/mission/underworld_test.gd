extends Node
## THE UNDERWORLD (owner, Dec 29: a storyline for a player who skips the main story — heists, a villain, a gang, a
## faction):   godot --headless --path godot-world-fracture res://tests/mission/underworld.tscn
## its twelve missions are in side_missions.json, open from the first night in order, and finishing them
## founds the crew, takes turf, seats you with the Ascendancy or crowns your own syndicate, and opens the casino heists.
const Underworld := preload("res://scripts/progress/underworld.gd")
const Life := preload("res://scripts/progress/life.gd")
var SideMission: GDScript

var fails := 0

func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _ready() -> void:
	SideMission = load("res://scripts/mission/side_mission.gd")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/side_missions.json"))
	var uw: Array = []
	var heists: Array = []
	for m in data.missions:
		if String(m.get("category", "")) == "underworld":
			uw.append(m)
		if String(m.get("category", "")) == "heist":
			heists.append(m)
	ok(uw.size() == 12, "twelve underworld missions (%d)" % uw.size())
	ok(String(uw[0].id) == "V01" and String(uw[0].get("after", "")) == "" and String(uw[0].get("needs", "")) == "", "V01 needs nothing: open from the start")
	var chain := true
	for i in range(1, uw.size()):
		chain = chain and String(uw[i].get("needs", "")) == String(uw[i - 1].id)
	ok(chain, "each mission needs the one before")
	ok(heists.size() >= 3, "the casino heists are there (%d)" % heists.size())

	# openness with an empty profile (no story done): V01 open, V02 locked; heists locked
	var p0: Dictionary = SideMission._profile()
	ok(SideMission.is_open(uw[0], [], ""), "V01 open with no story done")
	ok(not SideMission.is_open(uw[1], [], ""), "V02 locked until V01")

	# the rules, on a fresh profile
	var p := {}
	var fx := {}
	for m in uw:
		if String(m.id) == "V03":
			fx = m.underworld
	Underworld.apply(p, "V03", fx, "kings", 1000)
	ok(Life.has_crew(p) and String(p.life.crew.name) == "Redline Kings", "V03 founds the crew with the name picked, no fee")
	ok(int(p.get("nex", 0)) == 0, "it cost nothing")
	Underworld.apply(p, "V04", { "rank": 2, "turf": "Market Grid", "recruit": 2 }, "", 1000)
	ok("Market Grid" in (p.life.crew.turf as Array), "V04 takes Market Grid")
	ok(int(p.life.crew.members) == 5, "recruits join (%d)" % int(p.life.crew.members))
	ok(Underworld.title(p) == "Crew Boss", "rank climbs (%s)" % Underworld.title(p))
	Underworld.apply(p, "V03", { "rank": 1 }, "", 1000)
	ok(Underworld.rank(p) >= 2, "rank never goes down")
	ok(not Underworld.heists_open(p), "heists not yet open")
	Underworld.apply(p, "V09", { "rank": 4, "heists": true }, "", 1000)
	ok(Underworld.heists_open(p), "V09 opens the casino heists")
	var seat := p.duplicate(true)
	Underworld.apply(seat, "V11", { "rank": 5, "faction": true }, "seat", 1000)
	ok(String(seat.life.faction.id) == "ascendancy" and Life.rank_name(seat) == "Captain", "the seat: an Ascendancy Captain (%s)" % Life.rank_name(seat))
	Underworld.apply(p, "V11", { "rank": 5, "faction": true }, "crown", 1000)
	ok(bool(p.life.faction.get("own", false)) and Life.faction_name(p) == "Redline Kings Syndicate", "the crown: a syndicate of your own (%s)" % Life.faction_name(p))
	Underworld.apply(p, "V12", { "rank": 6, "turf": "Corporate Row" }, "", 1000)
	ok(Underworld.title(p) == "Kingpin of Neon City", "the end: Kingpin")

	# heists open to an underworld player whatever the story: write a profile with V09 done and the flag set
	var pv: Dictionary = p0.duplicate(true)
	pv.underworld = { "rank": 4, "choices": {}, "heists": true }
	pv.side_done = ["V01", "V02", "V03", "V04", "V05", "V06", "V07", "V08", "V09"]
	SideMission._profile_save(pv)
	ok(SideMission.is_open(heists[0], [], ""), "a casino heist is open to the underworld with no story done")
	ok(SideMission.is_open(uw[9], [], ""), "V10 open after V09")
	SideMission._profile_save(p0)

	print("underworld: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
