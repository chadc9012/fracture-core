extends RefCounted
## Influence, and the open world's one rule of access (owner, Nov 28: "Make it so you don't have to do any of the
## missions if you don't want to — you could do anything you want in the game as long as you have money and the power
## to do it, also influence"). The main story still plays in order (owner, Nov 24: never backwards, no repeats) — it is
## simply not the only key. Whatever used to wait on a story mission now opens three ways:
##   STORY      the mission it waited on is done (as before)
##   INFLUENCE  your standing in the world is high enough — Mission N's gate asks for N × PER_MISSION influence
##   NEX        (side missions) buy the lead outright — Mission N's gate costs N × LEAD_NEX
##   POWER      (hidden encounters) your operator's power is high enough — 100 + N × 4
## Influence is earned by everything, not just the story: your level, missions of any kind, bosses and raids, street
## reputation, your Killbox league, triumphs, the army, the cars you own, the money you hold, your homes and family, your businesses, crew and faction.
## Pure rules over the profile (bought leads in `profile.leads`); the views call `open_*` and show `why_*`.
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

const PER_MISSION := 15
const LEAD_NEX := 120
const TIERS := [
	{ "at": 0, "name": "UNKNOWN" }, { "at": 150, "name": "NOTICED" }, { "at": 400, "name": "KNOWN" },
	{ "at": 800, "name": "RESPECTED" }, { "at": 1500, "name": "FEARED" }, { "at": 3000, "name": "LEGEND" },
]

## the parts of your influence: [[what, points]] (pass `extra` to stand in for the slow look-ups in tests)
static func parts(p: Dictionary, extra := {}) -> Array:
	var lv := int(extra.get("level", Progression.level_for(int(p.get("xp", 0)))))
	var story := (p.get("aftershock_done", []) as Array).size() + (p.get("campaign_done", []) as Array).size()
	var side := (p.get("side_done", []) as Array).size()
	var bosses := (p.get("boss_clears", {}) as Dictionary).size() if p.get("boss_clears") is Dictionary else 0
	var raids := int(extra.get("raid_clears", -1))
	if raids < 0:
		raids = int(load("res://scripts/raid/hollow_star.gd").load_save().get("clears", 0))
	var rep := int(extra.get("street_rep", -1))
	if rep < 0:
		rep = int(load("res://scripts/racing/street_career.gd").load_or_fresh().rep)
	var rp := int((p.get("ranked", {}) as Dictionary).get("rp", 0)) if p.get("ranked") is Dictionary else 0
	var cars := int(extra.get("cars", -1))
	if cars < 0:
		cars = (p.get("cars_owned", []) as Array).size()   # the cars you bought — the starter fleet is everyone's
	var army := int(extra.get("army_rank", -1))
	if army < 0:
		army = int(load("res://scripts/military/army.gd").rank(p)) if load("res://scripts/military/army.gd").enlisted(p) else 0
	var trophies := int(extra.get("triumph_score", -1))
	if trophies < 0:
		trophies = int(load("res://scripts/progress/triumphs.gd").score(p)) if ResourceLoader.exists("res://scripts/progress/triumphs.gd") else 0
	var out: Array = [
		["LEVEL", lv * 15], ["STORY MISSIONS", story * 20], ["SIDE JOBS", side * 25], ["BOSSES", bosses * 40],
		["RAIDS", raids * 150], ["STREET REPUTATION", rep / 5], ["KILLBOX LEAGUE", rp / 10], ["TRIUMPHS", trophies / 2],
		["ARMY RANK", army * 40], ["GARAGE", cars * 30], ["WEALTH", mini(int(p.get("nex", 0)) / 100, 300)],
	]
	out.append_array(load("res://scripts/life/family.gd").influence_parts(p))   # PROPERTY, FAMILY
	out.append_array(load("res://scripts/life/empire.gd").influence_parts(p))   # BUSINESSES, CREW, FACTION
	return out.filter(func(x): return int(x[1]) > 0)

static var _cache_key := ""
static var _cache_at := -1e9
static var _cache_val := 0

## your influence: the sum of its parts (cached for two seconds per profile state — gates ask it often)
static func score(p: Dictionary, extra := {}) -> int:
	var key := "%d|%d|%d|%d|%d" % [int(p.get("xp", 0)), int(p.get("nex", 0)), (p.get("aftershock_done", []) as Array).size(),
		(p.get("side_done", []) as Array).size(), int((p.get("ranked", {}) as Dictionary).get("rp", 0)) if p.get("ranked") is Dictionary else 0]
	var now := Time.get_ticks_msec() / 1000.0
	if extra.is_empty() and key == _cache_key and now - _cache_at < 2.0:
		return _cache_val
	var s := 0
	for x in parts(p, extra):
		s += int(x[1])
	if extra.is_empty():
		_cache_key = key
		_cache_at = now
		_cache_val = s
	return s

static func tier(score_: int) -> String:
	var n := "UNKNOWN"
	for t in TIERS:
		if score_ >= int(t.at):
			n = String(t.name)
	return n

## the influence a gate on story mission `mission` ("05", "18" …) asks for
static func needs(mission: String) -> int:
	return int(mission) * PER_MISSION

## the Nex a side mission's lead costs when its gate is story mission `mission`
static func lead_cost(mission: String) -> int:
	return int(mission) * LEAD_NEX

## the operator power a hidden encounter's rumours need when they waited on story mission `mission`
static func power_needs(mission: String) -> int:
	return 100 + int(mission) * 4

static func story_has(p: Dictionary, mission: String) -> bool:
	return mission == "" or (p.get("aftershock_done", []) as Array).has(mission)

# --------------------------------------------------------------------------------------------- the gates
## a gate waiting on story mission `mission`: open by the story or by influence
static func open_by_influence(p: Dictionary, mission: String, extra := {}) -> bool:
	return story_has(p, mission) or score(p, extra) >= needs(mission)

## a side mission's lead was bought
static func has_lead(p: Dictionary, id: String) -> bool:
	return (p.get("leads", []) as Array).has(id)

## buys a side mission's lead (Nex off the profile; the caller saves). False when you can't afford it.
static func buy_lead(p: Dictionary, id: String, mission: String) -> bool:
	var cost := lead_cost(mission)
	if has_lead(p, id) or int(p.get("nex", 0)) < cost:
		return false
	p.nex = int(p.get("nex", 0)) - cost
	var l: Array = p.get("leads", []).duplicate()
	l.append(id)
	p.leads = l
	return true

## a hidden encounter's rumours waiting on story mission `mission`: the story, influence, or your operator's power
static func open_encounter(p: Dictionary, mission: String, extra := {}) -> bool:
	if open_by_influence(p, mission, extra):
		return true
	var power := float(extra.get("power", -1.0))
	if power < 0.0:
		power = Gear.operator_power(Gear.load_save(), Progression.level_for(int(p.get("xp", 0))))
	return power >= power_needs(mission)

## what a closed gate on story mission `mission` asks, for the views: "after Mission 18 · or 270 influence · or ◆ 2,160"
static func why(mission: String, lead := false) -> String:
	var s := "after Mission %s · or %d influence" % [mission.trim_prefix("0"), needs(mission)]
	if lead:
		s += " · or buy the lead ◆ %s" % _comma(lead_cost(mission))
	return s

static func _comma(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
