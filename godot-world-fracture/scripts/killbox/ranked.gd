extends RefCounted
## Killbox Ranked (the owner's PvP board lists "Ranked"; interfaceingame.com The Finals "Leagues" / "Ranked"): Ranked
## Points move you up six leagues — Bronze, Silver, Gold, Platinum and Diamond in four divisions each (IV → I, 250 RP
## a division), Ruby on top. A match pays for the win and for your kills, less the league's entry cost (higher leagues
## cost more to play, as The Finals and Apex do); you can't drop out of a league you've reached in the season (demotion
## protection). Seasons follow the season pass (season_pass.gd): a new one takes you down a league and a half. Pure
## rules over `profile.ranked` = {season, rp, peak, played, wins}.
const Season := preload("res://scripts/progress/season_pass.gd")

const DIV_RP := 250
const LEAGUES := [
	{ "id": "bronze", "name": "BRONZE", "rp": 0, "entry": 0, "color": Color(0.85, 0.55, 0.32) },
	{ "id": "silver", "name": "SILVER", "rp": 1000, "entry": 10, "color": Color(0.78, 0.82, 0.88) },
	{ "id": "gold", "name": "GOLD", "rp": 2000, "entry": 20, "color": Color(1.0, 0.8, 0.3) },
	{ "id": "platinum", "name": "PLATINUM", "rp": 3000, "entry": 30, "color": Color(0.4, 0.92, 0.85) },
	{ "id": "diamond", "name": "DIAMOND", "rp": 4000, "entry": 40, "color": Color(0.5, 0.72, 1.0) },
	{ "id": "ruby", "name": "RUBY", "rp": 5000, "entry": 50, "color": Color(1.0, 0.27, 0.38) },
]
const DIVS := ["IV", "III", "II", "I"]
const WIN_RP := 60
const DRAW_RP := 20
const KILL_RP := 8
const KILL_CAP := 6
const SEASON_DROP := 1500

static func league_index(rp: int) -> int:
	var i := 0
	for k in LEAGUES.size():
		if rp >= int(LEAGUES[k].rp):
			i = k
	return i

## where `rp` stands: {league, name ("GOLD II"), color, div (0 = IV … 3 = I), into (RP into the division), of (its size;
## 0 for Ruby, which has none), floor (the league's first RP)}
static func rank(rp: int) -> Dictionary:
	var li := league_index(rp)
	var l: Dictionary = LEAGUES[li]
	if String(l.id) == "ruby":
		return { "league": li, "name": "RUBY", "color": l.color, "div": 0, "into": rp - int(l.rp), "of": 0, "floor": int(l.rp) }
	var d := clampi((rp - int(l.rp)) / DIV_RP, 0, 3)
	return { "league": li, "name": "%s %s" % [String(l.name), DIVS[d]], "color": l.color, "div": d,
		"into": rp - int(l.rp) - d * DIV_RP, "of": DIV_RP, "floor": int(l.rp) }

## the profile's ranked record for this season (a new season takes it down SEASON_DROP, to a league's floor)
static func state(p: Dictionary, now_unix := -1) -> Dictionary:
	var sid := int(Season.current(now_unix).id)
	var r: Variant = p.get("ranked", {})
	if not (r is Dictionary) or (r as Dictionary).is_empty():
		r = { "season": sid, "rp": 0, "peak": 0, "played": 0, "wins": 0 }
		p.ranked = r
	elif int((r as Dictionary).get("season", sid)) != sid:
		var start := int(LEAGUES[league_index(maxi(0, int(r.rp) - SEASON_DROP))].rp)
		r = { "season": sid, "rp": start, "peak": start, "played": 0, "wins": 0 }
		p.ranked = r
	return r

## what a match is worth: the lines of the breakdown and the total (before demotion protection)
static func delta(rp: int, won: bool, draw: bool, kills: int) -> Dictionary:
	var lines: Array = []
	var total := 0
	if won:
		lines.append(["VICTORY", WIN_RP])
		total += WIN_RP
	elif draw:
		lines.append(["DRAW", DRAW_RP])
		total += DRAW_RP
	var k := mini(kills, KILL_CAP) * KILL_RP
	if k > 0:
		lines.append(["ELIMINATIONS ×%d" % mini(kills, KILL_CAP), k])
		total += k
	var entry := int(LEAGUES[league_index(rp)].entry)
	if entry > 0:
		lines.append(["ENTRY COST", -entry])
		total -= entry
	return { "lines": lines, "total": total }

## plays a match into the profile: returns {before, after, gained, lines, up (a new division or league), league_up,
## protected (a loss the league floor held)}
static func play(p: Dictionary, won: bool, draw: bool, kills: int, now_unix := -1) -> Dictionary:
	var r := state(p, now_unix)
	var before := int(r.rp)
	var d := delta(before, won, draw, kills)
	var floor_rp := int(LEAGUES[league_index(before)].rp)
	var after := maxi(floor_rp, before + int(d.total))
	r.rp = after
	r.peak = maxi(int(r.get("peak", 0)), after)
	r.played = int(r.get("played", 0)) + 1
	if won:
		r.wins = int(r.get("wins", 0)) + 1
	var rb := rank(before)
	var ra := rank(after)
	return { "before": before, "after": after, "gained": after - before, "lines": d.lines,
		"up": String(ra.name) != String(rb.name) and after > before, "league_up": int(ra.league) > int(rb.league),
		"protected": before + int(d.total) < floor_rp }
