extends RefCounted
## BOUNTIES (owner, Dec 1: the Destiny loop — "no clear loop"): Destiny's pursuits. Each day the board offers BOARD
## bounties (the same for everyone that day); pick up to HOLD of them in the Director's PURSUITS, play, and turn the
## finished ones in there for Nex, XP and a Legendary engram. Pure rules over the profile's `bounties`:
##   { day, held: [ids], progress: { id: n }, done: [ids] }   — the board, what's held and its progress reset with the day.
## Counting rides the counters the game already bumps: progression.gd `event` (kill, headshot, drive_m, ring, shop,
## champion, engram, heroic) and `grant`'s source (killbox, race, boss, quest, mission, event, scenario, strike, ops) —
## both call `Bounties.event`, so no mode has to know about bounties.
const POOL := [
	{ "id": "b-kills", "label": "Drop 40 hostiles anywhere", "kind": "kill", "target": 40, "nex": 260, "xp": 220 },
	{ "id": "b-heads", "label": "Land 15 precision kills", "kind": "headshot", "target": 15, "nex": 280, "xp": 240 },
	{ "id": "b-champ", "label": "Defeat 2 champions", "kind": "champion", "target": 2, "nex": 320, "xp": 260 },
	{ "id": "b-event", "label": "Complete 2 public events", "kind": "event", "target": 2, "nex": 340, "xp": 280 },
	{ "id": "b-heroic", "label": "Complete a heroic public event", "kind": "heroic", "target": 1, "nex": 360, "xp": 300 },
	{ "id": "b-strike", "label": "Complete a Vanguard strike", "kind": "strike", "target": 1, "nex": 400, "xp": 320 },
	{ "id": "b-scenario", "label": "Clear a Unique Scenario", "kind": "scenario", "target": 1, "nex": 380, "xp": 300 },
	{ "id": "b-jobs", "label": "Finish 3 mission jobs", "kind": "ops", "target": 3, "nex": 300, "xp": 260 },
	{ "id": "b-engrams", "label": "Pick up 3 engrams", "kind": "engram", "target": 3, "nex": 240, "xp": 200 },
	{ "id": "b-killbox", "label": "Play 2 Crucible matches", "kind": "killbox", "target": 2, "nex": 300, "xp": 240 },
	{ "id": "b-race", "label": "Finish 2 races", "kind": "race", "target": 2, "nex": 260, "xp": 200 },
	{ "id": "b-boss", "label": "Clear a boss at the Rift Gate", "kind": "boss", "target": 1, "nex": 380, "xp": 300 },
	{ "id": "b-story", "label": "Finish a story mission", "kind": "mission", "target": 1, "nex": 320, "xp": 280 },
	{ "id": "b-rings", "label": "Fly 15 Skyways rings", "kind": "ring", "target": 15, "nex": 220, "xp": 180 },
]
const BOARD := 8
const HOLD := 6

static func day_index(now_unix: int = -1) -> int:
	return (now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())) / 86400

## the profile's bounty state for today (a new day clears the board, what's held and its progress)
static func state(p: Dictionary, now_unix: int = -1) -> Dictionary:
	var day := day_index(now_unix)
	var b: Dictionary = p.get("bounties", {})
	if int(b.get("day", -1)) != day:
		b = { "day": day, "held": [], "progress": {}, "done": [] }
		p.bounties = b
	return b

## today's board: BOARD rows from the pool, seeded by the day
static func board(now_unix: int = -1) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = day_index(now_unix) * 104729 + 17
	var idx: Array = range(POOL.size())
	var out: Array = []
	for i in mini(BOARD, POOL.size()):
		var k := r.randi() % idx.size()
		out.append(POOL[idx[k]])
		idx.remove_at(k)
	return out

static func row(id: String) -> Dictionary:
	for b in POOL:
		if String(b.id) == id:
			return b
	return {}

## pick one up from today's board; false when it isn't on the board, already held or the hands are full
static func pick_up(p: Dictionary, id: String, now_unix: int = -1) -> bool:
	var b := state(p, now_unix)
	if (b.held as Array).has(id) or (b.held as Array).size() >= HOLD:
		return false
	if not board(now_unix).any(func(x): return String(x.id) == id):
		return false
	(b.held as Array).append(id)
	return true

static func drop(p: Dictionary, id: String, now_unix: int = -1) -> void:
	var b := state(p, now_unix)
	(b.held as Array).erase(id)
	(b.progress as Dictionary).erase(id)
	(b.done as Array).erase(id)

## a counter moved: every held bounty of that kind moves with it. Returns the rows it finished (to toast)
static func event(p: Dictionary, kind: String, n := 1, now_unix: int = -1) -> Array:
	var b := state(p, now_unix)
	var finished: Array = []
	for id in b.held:
		var r := row(String(id))
		if r.is_empty() or String(r.kind) != kind or (b.done as Array).has(id):
			continue
		var v := int((b.progress as Dictionary).get(id, 0)) + n
		b.progress[id] = v
		if v >= int(r.target):
			(b.done as Array).append(id)
			finished.append(r)
	return finished

## the held bounties with progress, for the Director: { row…, progress, done }
static func held(p: Dictionary, now_unix: int = -1) -> Array:
	var b := state(p, now_unix)
	var out: Array = []
	for id in b.held:
		var r := row(String(id)).duplicate()
		if r.is_empty():
			continue
		r.progress = mini(int((b.progress as Dictionary).get(id, 0)), int(r.target))
		r.done = (b.done as Array).has(id)
		out.append(r)
	return out

## turn a finished one in: it pays (Progression source "bounty") and leaves the held list. Returns {ok, nex, xp, lines}
static func turn_in(p: Dictionary, id: String, now_unix: int = -1) -> Dictionary:
	var b := state(p, now_unix)
	if not (b.done as Array).has(id):
		return { "ok": false }
	var r := row(id)
	(b.held as Array).erase(id)
	(b.done as Array).erase(id)
	(b.progress as Dictionary).erase(id)
	var res: Dictionary = load("res://scripts/progress/progression.gd").grant(p, "bounty", int(r.nex), int(r.xp), String(r.label), now_unix)
	return { "ok": true, "nex": int(r.nex), "xp": int(r.xp), "lines": res.get("lines", []) }
