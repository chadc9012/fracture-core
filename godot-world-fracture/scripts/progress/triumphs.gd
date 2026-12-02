extends RefCounted
## Honors & Emblems (owner, Dec 1: "Triumphs & Seals"; original names Dec 2). TRIUMPHS are lifetime goals; most ride the counters
## the game already bumps through progression.gd `event` / `grant` (kill, headshot, boss, strike, race, ring, drive_m, ops,
## …; `count` keeps the lifetime tally in the profile's `records.counts`), a few read the saves (level, Collections,
## mods). A finished triumph is CLAIMED in the character menu's TRIUMPHS sheet for its Nex and Triumph Score. A SEAL is a
## set of five; claim all five and its TITLE is yours (the profile's `titles`, which the other title sources already use),
## worn under your name (`records.title`) on the character menu and the profile.
## Pure rules over the profile (and the gear save for the gear triumphs); the profile shape:
##   records = { counts: {kind: n}, claimed: [triumph ids], title: "" }

const SEALS := [
	{ "id": "vanguard", "name": "SPEARHEAD", "title": "Spearhead", "color": Color(1.0, 0.55, 0.25), "text": "Fight on every front, and win.",
		"triumphs": ["hundreds_fall", "steady_hand", "champions_bane", "giant_slayer", "strike_team"] },
	{ "id": "pathfinder", "name": "PATHFINDER", "title": "Pathfinder", "color": Color(0.4, 0.9, 0.6), "text": "Know every road, ring and riot in the world.",
		"triumphs": ["long_road", "ring_runner", "fastest_line", "public_servant", "heroics"] },
	{ "id": "curator", "name": "CURATOR", "title": "Curator", "color": Color(0.72, 0.45, 1.0), "text": "Own the arsenal: decrypt it, keep it, tune it.",
		"triumphs": ["decrypted", "keeper", "modder", "power_climb", "big_spender"] },
	{ "id": "conqueror", "name": "CONQUEROR", "title": "Conqueror", "color": Color(1.0, 0.82, 0.3), "text": "The hardest the world has, beaten.",
		"triumphs": ["arena_victor", "unique_scenarios", "delver", "raider", "operator"] },
]
## kind: a counter `event` / `grant` moves, or one of COMPUTED (read from the saves)
const TRIUMPHS := {
	"hundreds_fall": { "name": "Hundreds Fall", "text": "Defeat 500 enemies.", "kind": "kill", "target": 500, "score": 30, "nex": 1500 },
	"steady_hand": { "name": "Steady Hand", "text": "Land 250 headshot kills.", "kind": "headshot", "target": 250, "score": 30, "nex": 1500 },
	"champions_bane": { "name": "Prime Hunter", "text": "Defeat 15 primes.", "kind": "champion", "target": 15, "score": 40, "nex": 2000 },
	"giant_slayer": { "name": "Giant Slayer", "text": "Put down 10 bosses.", "kind": "boss", "target": 10, "score": 40, "nex": 2000 },
	"strike_team": { "name": "Strike Team", "text": "Clear 10 strikes.", "kind": "strike", "target": 10, "score": 30, "nex": 1500 },
	"long_road": { "name": "Long Road", "text": "Drive 100 km.", "kind": "drive_m", "target": 100000, "score": 20, "nex": 1000 },
	"ring_runner": { "name": "Ring Runner", "text": "Fly through 50 rings.", "kind": "ring", "target": 50, "score": 20, "nex": 1000 },
	"fastest_line": { "name": "Fastest Line", "text": "Finish 10 races.", "kind": "race", "target": 10, "score": 20, "nex": 1000 },
	"public_servant": { "name": "Public Servant", "text": "Complete 15 world events.", "kind": "event", "target": 15, "score": 30, "nex": 1500 },
	"heroics": { "name": "Overdrive", "text": "Finish 5 world events as overdrive.", "kind": "heroic", "target": 5, "score": 40, "nex": 2000 },
	"decrypted": { "name": "Decrypted", "text": "Decrypt 30 ciphers.", "kind": "decrypt", "target": 30, "score": 20, "nex": 1000 },
	"keeper": { "name": "Keeper", "text": "Hold 40 different pieces in Collections.", "kind": "collected", "target": 40, "score": 30, "nex": 1500 },
	"modder": { "name": "Modder", "text": "Unlock 10 mods.", "kind": "mods", "target": 10, "score": 30, "nex": 1500 },
	"power_climb": { "name": "Power Climb", "text": "Reach level 20.", "kind": "level", "target": 20, "score": 30, "nex": 1500 },
	"big_spender": { "name": "Big Spender", "text": "Buy 25 things in the shops.", "kind": "shop", "target": 25, "score": 20, "nex": 1000 },
	"arena_victor": { "name": "Arena Victor", "text": "Win 10 Killbox matches.", "kind": "killbox_win", "target": 10, "score": 40, "nex": 2000 },
	"unique_scenarios": { "name": "Unique Scenarios", "text": "Clear 5 Unique Scenarios.", "kind": "scenario", "target": 5, "score": 40, "nex": 2000 },
	"delver": { "name": "Delver", "text": "Clear 5 dungeons.", "kind": "dungeon", "target": 5, "score": 40, "nex": 2000 },
	"raider": { "name": "Raider", "text": "Clear a raid.", "kind": "raid", "target": 1, "score": 50, "nex": 2500 },
	"operator": { "name": "Operator", "text": "Finish 15 operations.", "kind": "ops", "target": 15, "score": 30, "nex": 1500 },
}
const COMPUTED := ["collected", "mods", "level"]

static func records(p: Dictionary) -> Dictionary:
	var r: Variant = p.get("records")
	if not (r is Dictionary):
		r = {}
		p.records = r
	var rd: Dictionary = r
	if not (rd.get("counts") is Dictionary):
		rd.counts = {}
	if not (rd.get("claimed") is Array):
		rd.claimed = []
	if not rd.has("title"):
		rd.title = ""
	return rd

static func seal(id: String) -> Dictionary:
	for s in SEALS:
		if String(s.id) == id:
			return s
	return {}

## the lifetime tally (progression.gd `event` calls it); returns the triumphs this pushed over their target, as rows
## {label, triumph: true} for the toast
static func count(p: Dictionary, kind: String, n := 1) -> Array:
	var c: Dictionary = records(p).counts
	var was := int(c.get(kind, 0))
	c[kind] = was + n
	var out: Array = []
	for id in TRIUMPHS:
		var t: Dictionary = TRIUMPHS[id]
		if String(t.kind) == kind and was < int(t.target) and was + n >= int(t.target):
			out.append({ "id": id, "label": String(t.name), "triumph": true })
	return out

## where a triumph stands (capped at its target); `gear` is the gear save (the gear triumphs read it)
static func progress(p: Dictionary, gear: Dictionary, id: String) -> int:
	var t: Dictionary = TRIUMPHS.get(id, {})
	if t.is_empty():
		return 0
	var v := 0
	match String(t.kind):
		"collected":
			v = (gear.get("collected", {}) as Dictionary).size()
		"mods":
			v = (gear.get("mods", []) as Array).size()
		"level":
			v = int(p.get("level", 1))
		_:
			v = int((records(p).counts as Dictionary).get(String(t.kind), 0))
	return mini(v, int(t.target))

static func is_done(p: Dictionary, gear: Dictionary, id: String) -> bool:
	return progress(p, gear, id) >= int(TRIUMPHS[id].target)

static func is_claimed(p: Dictionary, id: String) -> bool:
	return id in records(p).claimed

## claims a finished triumph (Nex into the profile, the score); "" or why not. The seal's last one makes its title yours.
static func claim(p: Dictionary, gear: Dictionary, id: String) -> String:
	if not TRIUMPHS.has(id):
		return "No such triumph."
	if is_claimed(p, id):
		return "Already claimed."
	if not is_done(p, gear, id):
		return "Not finished yet."
	(records(p).claimed as Array).append(id)
	p.nex = int(p.get("nex", 0)) + int(TRIUMPHS[id].nex)
	for s in SEALS:
		if id in s.triumphs and seal_done(p, String(s.id)):
			var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
			if String(s.title) not in titles:
				titles.append(String(s.title))
			p["titles"] = titles
	return ""

static func seal_done(p: Dictionary, id: String) -> bool:
	var s := seal(id)
	if s.is_empty():
		return false
	for t in s.triumphs:
		if not is_claimed(p, String(t)):
			return false
	return true

static func seal_claimed(p: Dictionary, id: String) -> int:
	var n := 0
	for t in seal(id).get("triumphs", []):
		if is_claimed(p, String(t)):
			n += 1
	return n

## the Triumph Score: every claimed triumph's score
static func score(p: Dictionary) -> int:
	var n := 0
	for id in records(p).claimed:
		n += int(TRIUMPHS.get(String(id), {}).get("score", 0))
	return n

## how many are finished and waiting to be claimed
static func claimable(p: Dictionary, gear: Dictionary) -> int:
	var n := 0
	for id in TRIUMPHS:
		if not is_claimed(p, id) and is_done(p, gear, id):
			n += 1
	return n

## wears a title you hold under your name ("" takes it off); false when it isn't yours
static func wear_title(p: Dictionary, title: String) -> bool:
	if title != "" and title not in (p.get("titles", []) as Array):
		return false
	records(p).title = title
	return true

static func worn_title(p: Dictionary) -> String:
	var t: Variant = p.get("records", {}).get("title", "") if p.get("records") is Dictionary else ""
	return String(t) if String(t) in (p.get("titles", []) as Array) else ""
