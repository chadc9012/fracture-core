extends RefCounted
## The Killbox as its own mode, like Destiny's Crucible (owner, Dec 1: "Killbox should be its own separate game mode like
## the crucible in destiny"). Pure rules, no nodes; the Killbox page in scripts/modes/modes_hub.gd draws them and
## arena_view.gd reports each match here (`record`). Tests: tests/killbox/crucible_test.gd.
##
##   Playlists  QUICKPLAY (Clash / Dominion, Valor) · RUMBLE (Freefall, every one for themselves, Valor) · COMPETITIVE
##              (Lockdown / Ranked, Glory) · the WEEKLY ROTATOR (one of Ascendancy, Shard Harvest, Convoy, Extraction a
##              week, Valor) · the FRACTURE BANNER (Friday to Monday: Dominion, Valor x1.5 and a bigger purse) · PRIVATE
##              MATCH (any arena, any mode, no rank)
##   Valor      the Quickplay rank: Rookie → Scrapper → Contender → Veteran → Elite → Apex, three tiers each. Only climbs;
##              a win gives more than a loss, a win streak more again. Each new rank pays Nex and an elite drop.
##   Glory      the Competitive rank: Copper → Bronze → Silver → Gold → Platinum → Adept, three tiers each. A win
##              climbs (more on a streak), a loss falls back — never below the start of the rank you've reached.
##   Challenges three a week (they reset Monday): win matches, score eliminations, play Competitive. Each pays once.
##
## Everything lives in the profile (Gear.profile_load) under "killbox".

const VALOR_RANKS := ["Rookie", "Scrapper", "Contender", "Veteran", "Elite", "Apex"]
const GLORY_RANKS := ["Copper", "Bronze", "Silver", "Gold", "Platinum", "Adept"]
const TIERS := ["I", "II", "III"]
## points to climb one tier
const VALOR_TIER := 250
const GLORY_TIER := 100
const VALOR_WIN := 100
const VALOR_LOSS := 40
const GLORY_WIN := 60
const GLORY_LOSS := 40
## each match in a row won adds this much (Valor and Glory), up to STREAK_MAX in a row
const STREAK_STEP := 15
const STREAK_MAX := 5
## a new rank's purse: Nex x the rank's number (Brave 1, Heroic 2 …)
const RANK_NEX := 500
const BANNER_VALOR := 1.5

const PLAYLISTS := [
	{ "id": "quickplay", "name": "QUICKPLAY", "modes": ["clash", "dominion"], "rank": "valor", "online": true,
	  "sub": "6 v 6 · Clash and Dominion", "blurb": "The Killbox's front door. Every elimination scores; hold the zones in Dominion. Grit." },
	{ "id": "rumble", "name": "RUMBLE", "modes": ["freefall"], "rank": "valor", "online": false,
	  "sub": "Free-for-all · Freefall", "blurb": "No team, no friends. Top three on the board win. Grit." },
	{ "id": "competitive", "name": "COMPETITIVE", "modes": ["lockdown", "ranked"], "rank": "glory", "online": true,
	  "sub": "Lockdown · Ranked zones · Renown", "blurb": "Rounds and zones for keeps. Win to climb, lose and you fall back. Renown." },
	{ "id": "trials", "name": "TRIALS", "modes": ["lockdown", "ranked", "dominion"], "rank": "sr", "online": false,
	  "sub": "Ranked · 4 v 4 · SR and divisions", "blurb": "Call of Duty's ranked play: win to climb, lose and drop. Bronze to Iridescent. No relics, no heavies, no strikes." },
	{ "id": "rotator", "name": "WEEKLY ROTATOR", "modes": [], "rank": "valor", "online": false,
	  "sub": "A new mode every week", "blurb": "This week's mode from the Killbox's own rotation. Grit." },
	{ "id": "banner", "name": "FRACTURE BANNER", "modes": ["dominion"], "rank": "valor", "online": false,
	  "sub": "Friday to Monday · Dominion", "blurb": "The weekend event. Grit x1.5 and a bigger purse for every match." },
	{ "id": "private", "name": "PRIVATE MATCH", "modes": [], "rank": "", "online": true,
	  "sub": "Any arena · any mode", "blurb": "Pick the arena and the mode yourself. Practice: no rank, no challenges." },
]
const ROTATION := ["ascendancy", "harvest", "convoy", "extraction"]

const CHALLENGES := [
	{ "id": "wins", "name": "Win 3 Killbox matches", "goal": 3, "nex": 600, "xp": 400 },
	{ "id": "kills", "name": "Score 40 eliminations", "goal": 40, "nex": 500, "xp": 350 },
	{ "id": "competitive", "name": "Play 2 Competitive matches", "goal": 2, "nex": 400, "xp": 300 },
]

## Monday 5 Jan 1970 00:00 UTC: weeks count from a Monday
const EPOCH_MONDAY := 345600
const WEEK := 604800

static func playlist(id: String) -> Dictionary:
	for pl in PLAYLISTS:
		if pl.id == id:
			return pl
	return {}

static func week_of(unix: int) -> int:
	return int(floor(float(unix - EPOCH_MONDAY) / WEEK))

## the rotator's mode this week
static func rotator_mode(unix: int) -> String:
	return ROTATION[posmod(week_of(unix), ROTATION.size())]

## Friday, Saturday, Sunday or Monday (UTC)
static func banner_live(unix: int) -> bool:
	var day := posmod(int(floor(float(unix - EPOCH_MONDAY) / 86400.0)), 7)   # 0 Monday … 6 Sunday
	return day == 0 or day >= 4

## days until the next banner opens (0 while it is live)
static func banner_in(unix: int) -> int:
	if banner_live(unix):
		return 0
	var day := posmod(int(floor(float(unix - EPOCH_MONDAY) / 86400.0)), 7)
	return 4 - day

## the modes a playlist plays now (the rotator's changes by the week)
static func modes_of(id: String, unix: int) -> Array:
	if id == "rotator":
		return [rotator_mode(unix)]
	return playlist(id).get("modes", [])

## the arenas that play one of these modes
static func arenas_for(modes: Array, arenas: Array) -> Array:
	var out := []
	for a in arenas:
		for m in a.get("modes", []):
			if m in modes:
				out.append(a.id)
				break
	return out

## a match to play: [arena id, mode id] picked by `roll` (0..1), or [] if nothing plays it
static func pick_match(id: String, arenas: Array, unix: int, roll: float, online := false) -> Array:
	var modes: Array = modes_of(id, unix)
	if online:
		modes = ["clash"]     # online matches are Clash between players (online_pvp.gd)
	var ids := arenas_for(modes, arenas)
	if ids.is_empty():
		return []
	var aid: String = ids[mini(int(roll * ids.size()), ids.size() - 1)]
	var playable: Array = []
	for a in arenas:
		if a.id == aid:
			for m in modes:
				if m in a.get("modes", []):
					playable.append(m)
	var mid: String = playable[mini(int(fposmod(roll * 7919.0, 1.0) * playable.size()), playable.size() - 1)]
	return [aid, mid]

# --------------------------------------------------------------------------------------------- the record
static func state(p: Dictionary) -> Dictionary:
	if not (p.get("killbox") is Dictionary):
		p.killbox = {}
	var k: Dictionary = p.killbox
	for key in ["valor", "glory", "streak", "wins", "losses", "kills", "resets", "week"]:
		if not k.has(key):
			k[key] = 0
	if not (k.get("challenges") is Dictionary):
		k.challenges = {}
	if not (k.get("claimed") is Array):
		k.claimed = []
	return k

## [rank index, tier index, points into the tier] for a rank's points
static func rank_of(points: int, per_tier: int, ranks: Array) -> Array:
	var top := ranks.size() * TIERS.size() - 1
	var step := mini(int(points / per_tier), top)
	return [int(step / TIERS.size()), step % TIERS.size(), points - step * per_tier if step < top else per_tier]

static func rank_name(points: int, glory := false) -> String:
	var r := rank_of(points, GLORY_TIER if glory else VALOR_TIER, GLORY_RANKS if glory else VALOR_RANKS)
	return "%s %s" % [(GLORY_RANKS if glory else VALOR_RANKS)[r[0]], TIERS[r[1]]]

## 0..1 through the current tier
static func tier_progress(points: int, glory := false) -> float:
	var per := GLORY_TIER if glory else VALOR_TIER
	var r := rank_of(points, per, GLORY_RANKS if glory else VALOR_RANKS)
	return clampf(float(r[2]) / per, 0.0, 1.0)

## the weekly challenges' progress, cleared when the week turns
static func _roll_week(k: Dictionary, unix: int) -> void:
	var w := week_of(unix)
	if int(k.week) != w:
		k.week = w
		k.challenges = {}
		k.claimed = []

static func challenges(p: Dictionary, unix: int) -> Array:
	var k := state(p)
	_roll_week(k, unix)
	var out := []
	for c in CHALLENGES:
		out.append({ "id": c.id, "name": c.name, "goal": c.goal, "nex": c.nex, "xp": c.xp,
			"have": mini(int(k.challenges.get(c.id, 0)), int(c.goal)), "done": c.id in k.claimed })
	return out

## One match played in a playlist. Returns { lines, nex, xp, drops, valor, glory, rank_up } — the caller pays the Nex and
## XP (Progression.grant) and rolls `drops` elite drops; the profile's Killbox record is updated in place.
static func record(p: Dictionary, playlist_id: String, won: bool, kills: int, unix: int) -> Dictionary:
	var k := state(p)
	_roll_week(k, unix)
	var pl := playlist(playlist_id)
	var out := { "lines": [], "nex": 0, "xp": 0, "drops": 0, "valor": 0, "glory": 0, "rank_up": "" }
	if pl.is_empty() or String(pl.rank) == "":
		return out     # private matches: practice
	k.kills = int(k.kills) + kills
	if won:
		k.wins = int(k.wins) + 1
		k.streak = mini(int(k.streak) + 1, 99)
	else:
		k.losses = int(k.losses) + 1
		k.streak = 0
	var bonus := STREAK_STEP * mini(maxi(int(k.streak) - 1, 0), STREAK_MAX) if won else 0
	if String(pl.rank) == "sr":
		pass      # Trials' SR: trials.gd (arena_view.gd records it there)
	elif String(pl.rank) == "valor":
		var before := rank_of(int(k.valor), VALOR_TIER, VALOR_RANKS)
		var gain := (VALOR_WIN + bonus) if won else VALOR_LOSS
		if playlist_id == "banner":
			gain = int(round(gain * BANNER_VALOR))
			out.nex += 150
		k.valor = int(k.valor) + gain
		out.valor = gain
		out.lines.append("VALOR +%d · %s" % [gain, rank_name(int(k.valor))])
		var after := rank_of(int(k.valor), VALOR_TIER, VALOR_RANKS)
		if after[0] > before[0]:
			out.rank_up = VALOR_RANKS[after[0]]
			out.nex += RANK_NEX * after[0]
			out.drops += 1
			out.lines.append("RANK UP · %s — +%d Nex and an elite drop" % [VALOR_RANKS[after[0]].to_upper(), RANK_NEX * after[0]])
	else:
		var before := rank_of(int(k.glory), GLORY_TIER, GLORY_RANKS)
		var floor_pts: int = before[0] * TIERS.size() * GLORY_TIER
		var delta := (GLORY_WIN + bonus) if won else -GLORY_LOSS
		k.glory = maxi(int(k.glory) + delta, floor_pts)
		out.glory = delta
		out.lines.append("GLORY %s%d · %s" % ["+" if delta >= 0 else "", delta, rank_name(int(k.glory), true)])
		var after := rank_of(int(k.glory), GLORY_TIER, GLORY_RANKS)
		if after[0] > before[0]:
			out.rank_up = GLORY_RANKS[after[0]]
			out.nex += RANK_NEX * after[0]
			out.drops += 1
			out.lines.append("RANK UP · %s — +%d Nex and an elite drop" % [GLORY_RANKS[after[0]].to_upper(), RANK_NEX * after[0]])
	# the week's challenges
	var ch: Dictionary = k.challenges
	if won:
		ch.wins = int(ch.get("wins", 0)) + 1
	ch.kills = int(ch.get("kills", 0)) + kills
	if playlist_id == "competitive":
		ch.competitive = int(ch.get("competitive", 0)) + 1
	for c in CHALLENGES:
		if not (c.id in k.claimed) and int(ch.get(c.id, 0)) >= int(c.goal):
			k.claimed.append(c.id)
			out.nex += int(c.nex)
			out.xp += int(c.xp)
			out.lines.append("CHALLENGE · %s — +%d Nex  +%d XP" % [c.name, int(c.nex), int(c.xp)])
	if int(k.streak) >= 2 and won:
		out.lines.append("WIN STREAK · %d" % int(k.streak))
	return out

## Apex III and full: start Grit again from Rookie, the reset counted
static func can_reset(p: Dictionary) -> bool:
	return int(state(p).valor) >= VALOR_RANKS.size() * TIERS.size() * VALOR_TIER

static func reset_valor(p: Dictionary) -> bool:
	if not can_reset(p):
		return false
	var k := state(p)
	k.valor = 0
	k.resets = int(k.resets) + 1
	return true
