extends RefCounted
## Unique Scenarios (owner, Nov 28: "add bonus unique scenarios to games like Shangri-la"): bonus quests nobody hands you.
## Each waits, unannounced, for an odd mix of conditions — a place, an hour of the device's clock, the weather, being
## alone, being nearly dead, a run of kills without taking a hit, standing still somewhere strange, having finished the
## scenario before it — and when they line up out in the world, a banner offers it: ◆ UNIQUE SCENARIO or ◆ EX SCENARIO.
## Accept, and it is a timed fight; clear it and the first clear is yours for good (a title on the EX ones). Each can be
## cleared once per profile; declined or failed, it can come again later.
##
## Pure rules over the profile and a context dictionary (scenario_runner.gd builds it each second), node-free for
## headless tests. Not the 18 hidden encounters (encounters.gd: clues and a journal) nor Fort Kessler OPS (a board).
## Profile key `scn`: {done: {id: unix of the first clear}, cool: {id: unix it may come again}, titles via p.titles}.
##
## A row: id, name, rank (unique|ex), teaser (the banner's line), when {conditions}, goal {kind, ...}, reward.
##   when: worlds [..], hours [from, to) on the device clock (wraps midnight), weather [..] (world/weather.gd types),
##         near [poi id, metres], alone, hull_below, hull_above (fractions), streak (kills since last hit), still
##         (seconds stood in place), after (a scenario already cleared), chance (per second once the rest hold)
##   goal kinds: survive {secs, waves: [types]}, hunt {type, count, secs}, duel {type, name, hull, secs},
##               reach {metres, secs, then: goal}, boss {id, secs}

const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const COOL_DECLINED := 600     # seconds before a declined or failed scenario can come back
const OFFER_SECS := 20.0       # the banner waits this long before it takes itself away

const SCENARIOS := [
	{ "id": "elder-vigil", "name": "Vigil at the Elder Tree", "rank": "unique",
		"teaser": "Something under the roots knows you are alone. It has been waiting for a Resonant to stand here after dark.",
		"when": { "worlds": ["veridan"], "hours": [21, 4], "near": ["vf-elder-tree", 70.0], "alone": true, "chance": 0.35 },
		"goal": { "kind": "survive", "secs": 75.0, "waves": ["scout", "drone", "scout", "elite"] },
		"reward": { "nex": 900, "xp": 700 } },
	{ "id": "thornbound", "name": "The Thornbound Duel", "rank": "ex",
		"teaser": "The thing that watched the vigil walks out of the storm to settle it. One fighter. No help. No second chance.",
		"when": { "worlds": ["veridan"], "weather": ["rain", "thunderstorm", "drizzle"], "hull_above": 0.9, "after": "elder-vigil", "chance": 0.25 },
		"goal": { "kind": "duel", "type": "elite", "name": "The Thornbound", "hull": 7.0, "secs": 150.0 },
		"reward": { "nex": 2600, "xp": 1900, "title": "Thornbreaker" } },
	{ "id": "hunters-silence", "name": "Hunter's Silence", "rank": "unique",
		"teaser": "Eight down and not a scratch on you. The forest's snipers have noticed — and they are coming in quiet.",
		"when": { "worlds": ["veridan"], "streak": 8, "chance": 1.0 },
		"goal": { "kind": "hunt", "type": "marksman", "count": 6, "secs": 120.0 },
		"reward": { "nex": 1000, "xp": 750 } },
	{ "id": "drowned-bell", "name": "The Drowned Bell", "rank": "unique",
		"teaser": "Stand still long enough in this fog and you hear it: a bell, under the water, ringing for you. Find it before it stops.",
		"when": { "worlds": ["swamps"], "weather": ["fog", "drizzle", "overcast"], "still": 10.0, "chance": 0.5 },
		"goal": { "kind": "reach", "metres": 180.0, "secs": 60.0, "then": { "kind": "survive", "secs": 45.0, "waves": ["drone", "scout", "drone"] } },
		"reward": { "nex": 1100, "xp": 800 } },
	{ "id": "lantern-eater", "name": "The Lantern-Eater", "rank": "ex",
		"teaser": "Past midnight, half dead, still swinging. The bell's keeper comes out of the reeds to finish what the swamp started.",
		"when": { "worlds": ["swamps"], "hours": [0, 4], "hull_below": 0.35, "after": "drowned-bell", "chance": 1.0 },
		"goal": { "kind": "boss", "id": "rift-hound", "secs": 180.0 },
		"reward": { "nex": 2800, "xp": 2000, "title": "Lantern-Breaker" } },
	{ "id": "last-train", "name": "Last Train Out", "rank": "unique",
		"teaser": "The last train out of the underground leaves in forty-five seconds, and the Syndicate's executors are already on it.",
		"when": { "worlds": ["neon-city"], "hours": [22, 3], "near": ["neon-underground", 90.0], "chance": 0.4 },
		"goal": { "kind": "reach", "metres": 140.0, "secs": 45.0, "then": { "kind": "hunt", "type": "executor", "count": 5, "secs": 90.0 } },
		"reward": { "nex": 1200, "xp": 850 } },
	{ "id": "rain-ghost", "name": "Ghost in the Rain", "rank": "ex",
		"teaser": "Five clean kills in the neon rain. Something that hunts hunters has been counting them with you.",
		"when": { "worlds": ["neon-city"], "weather": ["rain", "thunderstorm", "drizzle"], "streak": 5, "after": "last-train", "chance": 1.0 },
		"goal": { "kind": "boss", "id": "crystal-stalker", "secs": 200.0 },
		"reward": { "nex": 3000, "xp": 2200, "title": "Raincutter" } },
	{ "id": "second-wind", "name": "Second Wind", "rank": "unique",
		"teaser": "Hull failing, still on your feet, still fighting. Whatever is out there wants to see if you break.",
		"when": { "hull_below": 0.15, "streak": 3, "chance": 1.0 },
		"goal": { "kind": "survive", "secs": 60.0, "waves": ["scout", "raider", "scout", "raider"] },
		"reward": { "nex": 800, "xp": 600, "title": "Unbroken" } },
]

static func row(id: String) -> Dictionary:
	for s in SCENARIOS:
		if String(s.id) == id:
			return s
	return {}

static func _state(p: Dictionary) -> Dictionary:
	if not p.has("scn") or not (p.scn is Dictionary):
		p["scn"] = { "done": {}, "cool": {} }
	var s: Dictionary = p.scn
	if not s.has("done"):
		s["done"] = {}
	if not s.has("cool"):
		s["cool"] = {}
	return s

static func is_done(p: Dictionary, id: String) -> bool:
	return _state(p).done.has(id)

static func _hour_in(h: int, span: Array) -> bool:
	var a := int(span[0])
	var b := int(span[1])
	return (h >= a and h < b) if a <= b else (h >= a or h < b)

## every condition of a row except chance, true when they all hold in ctx
static func conditions_met(p: Dictionary, s: Dictionary, ctx: Dictionary) -> bool:
	var w: Dictionary = s.when
	if w.has("worlds") and not (w.worlds as Array).has(String(ctx.get("world", ""))):
		return false
	if w.has("hours") and not _hour_in(int(ctx.get("hour", 12)), w.hours):
		return false
	if w.has("weather") and not (w.weather as Array).has(String(ctx.get("weather", ""))):
		return false
	if w.has("near"):
		var d: Dictionary = ctx.get("poi_dist", {})
		if not d.has(String(w.near[0])) or float(d[String(w.near[0])]) > float(w.near[1]):
			return false
	if w.get("alone", false) and not bool(ctx.get("alone", true)):
		return false
	if w.has("hull_below") and float(ctx.get("hull", 1.0)) >= float(w.hull_below):
		return false
	if w.has("hull_above") and float(ctx.get("hull", 1.0)) < float(w.hull_above):
		return false
	if w.has("streak") and int(ctx.get("streak", 0)) < int(w.streak):
		return false
	if w.has("still") and float(ctx.get("still", 0.0)) < float(w.still):
		return false
	if w.has("after") and not is_done(p, String(w.after)):
		return false
	if float(ctx.get("hull", 1.0)) <= 0.0:
		return false
	return true

## the scenario this second offers, or {}: the first row (in table order) not cleared, not cooling down, whose conditions
## hold and whose chance comes up on `roll` (0..1)
static func check(p: Dictionary, ctx: Dictionary, now_unix: int, roll: float) -> Dictionary:
	var st := _state(p)
	for s in SCENARIOS:
		var id := String(s.id)
		if st.done.has(id) or int(st.cool.get(id, 0)) > now_unix:
			continue
		if conditions_met(p, s, ctx) and roll < float(s.when.get("chance", 1.0)):
			return s
	return {}

## declined or failed: it may come again after COOL_DECLINED
static func cool(p: Dictionary, id: String, now_unix: int) -> void:
	_state(p).cool[id] = now_unix + COOL_DECLINED

## cleared: pays through Progression (source "scenario"), adds the title, marks the first clear. Returns lines to toast.
static func clear(p: Dictionary, id: String, now_unix: int) -> Array:
	var s := row(id)
	if s.is_empty() or is_done(p, id):
		return []
	var st := _state(p)
	st.done[id] = now_unix
	st.cool.erase(id)
	var lines: Array = ["%s CLEARED — FIRST CLEAR" % ("EX SCENARIO" if s.rank == "ex" else "UNIQUE SCENARIO")]
	var res: Dictionary = Progression.grant(p, "scenario", int(s.reward.nex), int(s.reward.xp), String(s.name), now_unix)
	lines.append_array(res.get("lines", []))
	if s.reward.has("title"):
		var titles: Array = p.get("titles", [])
		if not titles.has(String(s.reward.title)):
			titles.append(String(s.reward.title))
		p["titles"] = titles
		lines.append("Title earned: %s" % s.reward.title)
	return lines

## how many are cleared, of how many (the profile's line)
static func tally(p: Dictionary) -> Vector2i:
	return Vector2i(_state(p).done.size(), SCENARIOS.size())
