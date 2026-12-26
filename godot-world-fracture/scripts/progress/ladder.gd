extends RefCounted
## THE LADDER (owner's list Dec 25, step 2 of the review: "one progression spine"). The game already pays everything through
## one funnel (progression.gd `grant`: Nex, XP, level, season, vendors, triumphs, bounties); what it lacked was ONE answer to
## "what do I do next?". This is that answer, read from the profile without changing it:
##   tracks()     three bars, the only three the player has to watch: STORY (missions played), GEAR (operator power against the
##                next land's recommended power) and STANDING (level, with the season rank and triumph score on the line)
##   next_step()  the single next thing, in order: rewards waiting (vendor packages, a finished bounty, triumphs, season ranks)
##                -> a held bounty past half -> the daily goal nearest done -> pick up a bounty -> the story's next mission
## Pure: the callers pass the profile, the gear save, the story line and the zone list (so tests need no scene).

const Progression := preload("res://scripts/progress/progression.gd")
const Bounties := preload("res://scripts/progress/bounties.gd")
const Triumphs := preload("res://scripts/progress/triumphs.gd")
const Season := preload("res://scripts/progress/season.gd")
const Vendors := preload("res://scripts/progress/vendors.gd")

## the three tracks as {id, label, line, frac}; `story_total` is the number of main-story missions (0: unknown)
static func tracks(p: Dictionary, op_power: float, zones: Array, story_total := 0, now_unix := -1) -> Array:
	var done: Array = p.get("aftershock_done", []) if p.get("aftershock_done") is Array else []
	var played := done.size() + (1 if bool(p.get("m1_drop", false)) else 0)
	var s_total := maxi(story_total, played)
	var story := {"id": "story", "label": "STORY", "line": "%d of %d missions" % [played, s_total] if s_total > 0 else "not begun", "frac": float(played) / float(maxi(s_total, 1))}
	var nxt := next_zone(op_power, zones)
	var gear := {"id": "gear", "label": "GEAR", "line": "POWER %d" % int(op_power), "frac": 1.0}
	if not nxt.is_empty():
		gear.line = "POWER %d  ·  %s asks %d" % [int(op_power), String(nxt.name), int(nxt.power)]
		gear.frac = clampf(op_power / float(maxi(int(nxt.power), 1)), 0.0, 1.0)
	var lv := Progression.level_for(int(p.get("xp", 0)))
	var bar := Progression.xp_bar(p)
	var stand := {"id": "standing", "label": "STANDING", "line": "LEVEL %d  ·  season rank %d  ·  triumphs %d" % [lv, Season.rank(p), Triumphs.score(p)], "frac": clampf(float(bar.x) / float(maxi(bar.y, 1)), 0.0, 1.0)}
	return [story, gear, stand]

## the lowest land asking more power than the operator has; {} when none does
static func next_zone(op_power: float, zones: Array) -> Dictionary:
	var best := {}
	for z in zones:
		var need := int(z.get("power", 0))
		if float(need) > op_power and (best.is_empty() or need < int(best.power)):
			best = z
	return best

## {kind, label, where}: the one next thing
static func next_step(p: Dictionary, gear: Dictionary, story_line: String, now_unix := -1) -> Dictionary:
	# 1. rewards waiting
	var pk := 0
	for id in Vendors.ORDER:
		pk += Vendors.packages(p, id)
	if pk > 0:
		return {"kind": "claim", "label": "COLLECT  %d vendor package%s" % [pk, "" if pk == 1 else "s"], "where": "HIGHWATCH · the vendors"}
	var held := Bounties.held(p, now_unix)
	for b in held:
		if bool(b.done):
			return {"kind": "claim", "label": "TURN IN  %s" % String(b.label), "where": "Director · PURSUITS"}
	var tc := Triumphs.claimable(p, gear)
	if tc > 0:
		return {"kind": "claim", "label": "CLAIM  %d triumph%s" % [tc, "" if tc == 1 else "s"], "where": "Character · TRIUMPHS"}
	var sw := Season.waiting(p)
	if sw > 0:
		return {"kind": "claim", "label": "CLAIM  %d season reward%s" % [sw, "" if sw == 1 else "s"], "where": "Character · SEASON"}
	# 2. a held bounty past half
	var bb := {}
	var bf := 0.0
	for b in held:
		var f := float(b.progress) / float(maxi(int(b.target), 1))
		if f >= 0.5 and f > bf:
			bb = b
			bf = f
	if not bb.is_empty():
		return {"kind": "finish", "label": "FINISH  %s  (%d/%d)" % [String(bb.label), int(bb.progress), int(bb.target)], "where": "any mode"}
	# 3. the daily goal nearest done
	var gg := {}
	var gf := -1.0
	for g in Progression.daily(p, now_unix):
		if bool(g.done):
			continue
		var f2 := float(g.progress) / float(maxi(int(g.target), 1))
		if f2 > gf:
			gg = g
			gf = f2
	if not gg.is_empty() and gf >= 0.25:
		return {"kind": "daily", "label": "TODAY  %s  (%d/%d)" % [String(gg.label), int(gg.progress), int(gg.target)], "where": "daily goal"}
	# 4. an empty bounty hand
	if held.is_empty() and not Bounties.board(now_unix).is_empty():
		return {"kind": "pickup", "label": "PICK UP a bounty", "where": "Director · PURSUITS"}
	# 5. the story
	return {"kind": "story", "label": "STORY  %s" % story_line, "where": "Director · STORY"}
