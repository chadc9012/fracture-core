extends RefCounted
## TRIALS — the Killbox's ranked play (owner, Jan 2 12:21: "I want trails but I want it to work like ranked in call of
## duty"). Call of Duty's Ranked Play rules, our names and numbers. Pure rules over the profile (profile.trials); the
## Killbox page (modes_hub.gd) shows it, arena_view.gd plays it and reports each match here (record).
##
##   SR         Skill Rating. A win adds (WIN_SR + your kills against deaths, + a win streak's bonus), a loss takes
##              (LOSS_SR − how well you played); Bronze and Silver lose less. Leaving a match is a forfeit: a loss and
##              FORFEIT_SR more, no protection.
##   DIVISIONS  Bronze, Silver, Gold, Platinum, Diamond, Crimson — three tiers each, wider the higher you go — then
##              Iridescent. You can fall back a tier but never out of a division you've reached this season (the
##              division floor); the match after a tier-up is protected (a loss can't drop you out of the new tier).
##   SEASONS    SEASON_WEEKS long. A new season starts everyone at Bronze I; last season's best division pays its
##              reward (Nex, and its emblem for keeps, collections.gd). Ranked wins in a season pay at WIN_REWARDS.
##   RULES      the ranked ruleset: 4 v 4; the mode rotates Lockdown (rounds, one life), Ranked (zones) and Dominion;
##              no relic weapons' perks, no heavy weapon, no call-down strikes, no companion, no Skywing
##              (arena_view.gd ranked_rules). Open from operator level LEVEL_GATE.

const WIN_SR := 42
const LOSS_SR := 32
const PERF_SR := 3                # an SR per kill over your deaths (and off a loss), up to PERF_CAP
const PERF_CAP := 24
const STREAK_SR := 10             # each win past the second in a row, up to STREAK_CAP
const STREAK_CAP := 40
const FORFEIT_SR := 30
const LOSS_SCALE := { "Bronze": 0.5, "Silver": 0.75 }
const LEVEL_GATE := 10
const TEAM_SIZE := 4
const MODES := ["lockdown", "ranked", "dominion"]
const SEASON_WEEKS := 8
const EPOCH_MONDAY := 1798416000   # Monday 28 Dec 2026: season 1 starts here
const WEEK := 604800
## [division, SR it starts at, SR a tier]
const DIVISIONS := [
	["Bronze", 0, 300], ["Silver", 900, 400], ["Gold", 2100, 500], ["Platinum", 3600, 600],
	["Diamond", 5400, 700], ["Crimson", 7500, 833], ["Iridescent", 10000, 0],
]
const TIERS := ["I", "II", "III"]
const COLORS := { "Bronze": Color(0.8, 0.5, 0.3), "Silver": Color(0.78, 0.8, 0.85), "Gold": Color(1.0, 0.8, 0.3),
	"Platinum": Color(0.55, 0.9, 0.95), "Diamond": Color(0.45, 0.7, 1.0), "Crimson": Color(0.95, 0.2, 0.3), "Iridescent": Color(0.85, 0.6, 1.0) }
## a season's reward by the best division reached in it: Nex
const SEASON_NEX := [500, 1000, 2000, 3000, 4500, 6500, 10000]
## ranked wins in a season: [wins, Nex]
const WIN_REWARDS := [[5, 500], [10, 1000], [25, 2000], [50, 3500], [75, 5000], [100, 8000]]

static func season_of(unix: int) -> int:
	return int(floor(float(unix - EPOCH_MONDAY) / float(WEEK * SEASON_WEEKS)))

static func season_ends_in(unix: int) -> int:
	var end := EPOCH_MONDAY + (season_of(unix) + 1) * WEEK * SEASON_WEEKS
	return end - unix

## the profile's ranked record, this season's (a new season rolls it over and pays the last one)
static func state(p: Dictionary, unix: int) -> Dictionary:
	if not (p.get("trials") is Dictionary):
		p.trials = {}
	var t: Dictionary = p.trials
	for k in ["sr", "best", "wins", "losses", "streak", "matches", "kills", "deaths", "protect", "paid_wins"]:
		if not t.has(k):
			t[k] = 0
	if not t.has("season"):
		t.season = season_of(unix)
	if not t.has("ever"):
		t.ever = -1           # the best division index ever (the emblems)
	if not t.has("pending"):
		t.pending = []        # season rewards waiting to be shown
	var now_s := season_of(unix)
	if int(t.season) != now_s:
		var best := division_index(int(t.best))
		var nex: int = SEASON_NEX[best]
		p.nex = int(p.get("nex", 0)) + nex
		var em := " and the %s emblem" % DIVISIONS[best][0] if best in [2, 4, 5, 6] else ""
		(t.pending as Array).append("SEASON %d REWARD · %s — +%d Nex%s" % [int(t.season) + 1, DIVISIONS[best][0].to_upper(), nex, em])
		t.ever = maxi(int(t.ever), best)
		t.season = now_s
		for k in ["sr", "best", "wins", "losses", "streak", "matches", "kills", "deaths", "protect", "paid_wins"]:
			t[k] = 0
	return t

static func division_index(sr: int) -> int:
	var i := 0
	for k in DIVISIONS.size():
		if sr >= int(DIVISIONS[k][1]):
			i = k
	return i

## [division index, tier index (0-2; Iridescent 0)]
static func rank_of(sr: int) -> Array:
	var d := division_index(sr)
	var per := int(DIVISIONS[d][2])
	if per <= 0:
		return [d, 0]
	return [d, mini(2, (sr - int(DIVISIONS[d][1])) / per)]

static func tier_floor(sr: int) -> int:
	var r := rank_of(sr)
	return int(DIVISIONS[r[0]][1]) + int(r[1]) * int(DIVISIONS[r[0]][2])

static func rank_name(sr: int) -> String:
	var r := rank_of(sr)
	var d: String = DIVISIONS[r[0]][0]
	return d if int(DIVISIONS[r[0]][2]) <= 0 else "%s %s" % [d, TIERS[r[1]]]

static func color(sr: int) -> Color:
	return COLORS[DIVISIONS[division_index(sr)][0]]

## the share of the way through the tier (Iridescent: 1)
static func progress(sr: int) -> float:
	var r := rank_of(sr)
	var per := int(DIVISIONS[r[0]][2])
	if per <= 0:
		return 1.0
	return clampf(float(sr - tier_floor(sr)) / float(per), 0.0, 1.0)

static func open(p: Dictionary) -> bool:
	return int(load("res://scripts/progress/progression.gd").level_for(int(p.get("xp", 0)))) >= LEVEL_GATE

## a match's SR: {delta, sr, lines, nex, tier_up, division_up, protected}
static func record(p: Dictionary, won: bool, kills: int, deaths: int, unix: int, forfeit := false) -> Dictionary:
	var t := state(p, unix)
	var sr := int(t.sr)
	var before := rank_of(sr)
	var perf := clampi((kills - deaths) * PERF_SR, -PERF_CAP, PERF_CAP)
	var out := { "delta": 0, "sr": sr, "lines": [], "nex": 0, "tier_up": false, "division_up": false, "protected": false }
	var delta := 0
	if won and not forfeit:
		t.wins = int(t.wins) + 1
		t.streak = int(t.streak) + 1
		var streak := mini(STREAK_CAP, STREAK_SR * maxi(0, int(t.streak) - 2))
		delta = WIN_SR + maxi(perf, -WIN_SR / 2) + streak
		if streak > 0:
			out.lines.append("WIN STREAK ×%d · +%d SR" % [int(t.streak), streak])
	else:
		t.losses = int(t.losses) + 1
		t.streak = 0
		var scale := float(LOSS_SCALE.get(DIVISIONS[before[0]][0], 1.0))
		delta = -roundi(maxf(6.0, float(LOSS_SR - maxi(perf, 0))) * scale)
		if forfeit:
			delta -= FORFEIT_SR
	t.matches = int(t.matches) + 1
	t.kills = int(t.kills) + kills
	t.deaths = int(t.deaths) + deaths
	var new_sr := maxi(0, sr + delta)
	if delta < 0:
		# the division floor; the tier-up's protected match
		var floor_sr := int(DIVISIONS[before[0]][1])
		if int(t.protect) > 0 and not forfeit:
			floor_sr = maxi(floor_sr, tier_floor(sr))
			if new_sr < floor_sr:
				out.protected = true
		new_sr = maxi(new_sr, floor_sr)
	t.protect = maxi(0, int(t.protect) - 1)
	var after := rank_of(new_sr)
	if after[0] > before[0] or (after[0] == before[0] and after[1] > before[1]):
		out.tier_up = true
		t.protect = 1
		out.lines.append("RANK UP · %s" % rank_name(new_sr).to_upper())
	if after[0] > before[0]:
		out.division_up = true
		out.nex += 250 * after[0]
		out.lines.append("NEW DIVISION · %s — +%d Nex" % [String(DIVISIONS[after[0]][0]).to_upper(), 250 * after[0]])
	if out.protected:
		out.lines.append("TIER PROTECTED · the loss can't drop you out of %s" % rank_name(new_sr))
	t.sr = new_sr
	t.best = maxi(int(t.best), new_sr)
	t.ever = maxi(int(t.ever), division_index(int(t.best)))
	out.delta = new_sr - sr
	out.sr = new_sr
	out.lines.push_front("SR %s%d · %s  (%d)" % ["+" if out.delta >= 0 else "", int(out.delta), rank_name(new_sr).to_upper(), new_sr])
	if forfeit:
		out.lines.append("FORFEIT · −%d SR more for leaving" % FORFEIT_SR)
	# ranked wins this season
	for wr in WIN_REWARDS:
		if int(t.wins) >= int(wr[0]) and int(t.paid_wins) < int(wr[0]):
			t.paid_wins = int(wr[0])
			out.nex += int(wr[1])
			out.lines.append("%d RANKED WINS · +%d Nex" % [int(wr[0]), int(wr[1])])
	p.nex = int(p.get("nex", 0)) + int(out.nex)
	return out

## the season rewards waiting to be shown (taken)
static func take_pending(p: Dictionary, unix: int) -> Array:
	var t := state(p, unix)
	var out: Array = (t.pending as Array).duplicate()
	t.pending = []
	return out

## the mode for the next match: the rotation by the matches played
static func next_mode(p: Dictionary, unix: int) -> String:
	return MODES[int(state(p, unix).matches) % MODES.size()]
