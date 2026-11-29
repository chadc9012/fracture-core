extends SceneTree
## Influence and no mission walls (scripts/progress/influence.gd, owner Nov 28): the score and its tiers; a side job
## waiting on the story opens by influence or a bought lead; a rumour opens by influence or power; a city character
## waiting on a story mission comes out for whoever has the influence.
const Influence := preload("res://scripts/progress/influence.gd")
const SideMission := preload("res://scripts/mission/side_mission.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
var fails := 0
const X := { "level": 1, "raid_clears": 0, "street_rep": 0, "cars": 0, "army_rank": 0, "triumph_score": 0 }

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	ok(Influence.tier(0) == "UNKNOWN" and Influence.tier(150) == "NOTICED" and Influence.tier(3200) == "LEGEND", "tiers")
	var fresh := {}
	ok(Influence.score(fresh, X) == 15, "a fresh operator has only their level (%d)" % Influence.score(fresh, X))
	var rich := { "nex": 50000 }
	ok(Influence.score(rich, X) == 15 + 300, "money counts, to a cap")
	var big := X.duplicate()
	big.street_rep = 2000
	big.cars = 3
	ok(Influence.score({}, big) == 15 + 400 + 90, "street rep and the garage count")
	ok(Influence.needs("18") == 270 and Influence.lead_cost("18") == 2160, "Mission 18's gate: 270 influence or ◆2,160")
	ok(Influence.why("18", true) == "after Mission 18 · or 270 influence · or buy the lead ◆ 2,160", "the why line")
	# the gates
	ok(not Influence.open_by_influence({}, "05", X), "no story, no influence: closed")
	ok(Influence.open_by_influence({ "aftershock_done": ["05"] }, "05", X), "the story still opens it")
	ok(Influence.open_by_influence({ "nex": 30000 }, "05", X), "influence opens it with no mission done")
	var p := { "nex": 1000 }
	ok(not Influence.buy_lead(p, "sm_x", "18"), "can't buy a lead you can't afford")
	p.nex = 5000
	ok(Influence.buy_lead(p, "sm_x", "18") and int(p.nex) == 5000 - 2160 and Influence.has_lead(p, "sm_x"), "a lead bought takes the Nex")
	ok(not Influence.buy_lead(p, "sm_x", "18"), "and isn't bought twice")
	ok(Influence.open_encounter({}, "20", { "power": 200.0 }.merged(X)), "power opens a rumour (100 + 20×4 = 180)")
	ok(not Influence.open_encounter({}, "20", { "power": 150.0 }.merged(X)), "too little power doesn't")
	# side missions, through side_mission.gd
	var m := { "id": "sm_test", "after": "12" }
	ok(not SideMission.is_open(m, [], ""), "a side job on Mission 12, the story alone: closed")
	ok(SideMission.is_open(m, ["12"], ""), "…open once Mission 12 is done")
	ok(SideMission.is_open(m, [], "", { "leads": ["sm_test"] }), "…or with its lead bought")
	ok(SideMission.gate(m, [], "") == "12" and SideMission.gate(m, ["12"], "") == "", "gate() names the mission in front")
	var gone := { "id": "sm_g", "after": "", "until": "10" }
	ok(not SideMission.is_open(gone, ["10"], "", { "leads": ["sm_g"] }) and SideMission.gate(gone, ["10"], "") == "", "a job the story passed by stays gone")
	# encounters
	var e := { "after": "30" }
	ok(Encounters.is_open({ "aftershock_done": ["30"] }, e), "a rumour opens by the story")
	ok(Encounters.is_open({ "nex": 30000, "xp": 999999999 }, { "after": "05" }), "…or by influence, no mission done")
	print("influence: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)
