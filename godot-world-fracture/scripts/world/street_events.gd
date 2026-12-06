extends RefCounted
## STREET EVENTS (owner, Dec 3: "open world" → "do all 4", part 2): things happening on the street around you, GTA's
## random events. One at a time, every so often while you're on foot and not wanted, somewhere up or down the street;
## step in and it pays, walk on and it ends without you.
##   mugging   a thug has a walker cornered: put him down before he gets away with it
##   robbery   armed robbers at a shopfront: drop them all
##   fight     two crews brawling in the road: break it up (down the brawlers)
##   crash     two cars in a smash, a driver hurt: stay with them till the paramedics come
##   collapse  someone down on the sidewalk: stay with them till the paramedics come
## The hostiles are enemies.gd's street types (thug, brawler) — shooting them is no crime (they count as hostiles); the
## helping kinds need you within HELP_M for HELP_S. Pure rules; world/street_events_view.gd runs them on the street.

const KINDS := {
	"mugging": { "title": "MUGGING", "line": "Someone's being mugged up the street!", "foes": [["thug", 1]], "time": 40.0, "nex": 180, "xp": 60, "done": "The mugger's down. \"Thank you — thank you!\"", "fail": "The mugger got away with it." },
	"robbery": { "title": "ROBBERY", "line": "Armed robbery at a shopfront!", "foes": [["thug", 3]], "time": 75.0, "nex": 420, "xp": 120, "done": "The robbers are down. The owner owes you one.", "fail": "The robbers got away." },
	"fight": { "title": "STREET FIGHT", "line": "Two crews are brawling in the road!", "foes": [["brawler", 2], ["brawler", 2]], "time": 60.0, "nex": 220, "xp": 80, "done": "Fight's over.", "fail": "The crews scattered." },
	"crash": { "title": "CAR CRASH", "line": "A smash up the street — someone's hurt.", "foes": [], "time": 60.0, "nex": 150, "xp": 70, "done": "The paramedics have them. \"You stayed — thank you.\"", "fail": "The paramedics got there without you." },
	"collapse": { "title": "SOMEONE NEEDS HELP", "line": "Someone's collapsed on the sidewalk!", "foes": [], "time": 50.0, "nex": 120, "xp": 50, "done": "They're breathing. The paramedics take it from here.", "fail": "Someone else stopped to help." },
}
const ORDER := ["mugging", "robbery", "fight", "crash", "collapse"]
const EVERY := Vector2(70.0, 130.0)     # seconds between events, at random
const FIRST := 25.0                      # the first one after arriving
const HELP_M := 3.5
const HELP_S := 4.0
const SPAWN_M := Vector2(35.0, 55.0)     # how far up or down the street it happens

## which kind comes next (never the same twice running)
static func pick(rng: RandomNumberGenerator, last: String) -> String:
	var k := last
	while k == last:
		k = String(ORDER[rng.randi() % ORDER.size()])
	return k

static func def_of(kind: String) -> Dictionary:
	return KINDS.get(kind, {})

static func helping(kind: String) -> bool:
	return (KINDS.get(kind, {}).get("foes", []) as Array).is_empty()

## one running event's state, advanced by `step`: "" while it runs, "done" or "failed" when it ends
class Run:
	var kind := ""
	var left := 0.0
	var foes_total := 0
	var foes_down := 0
	var help := 0.0
	var result := ""

	func _init(k: String) -> void:
		kind = k
		left = float(KINDS[k].time)
		for f in KINDS[k].foes:
			foes_total += int(f[1])

	## dt, the hostiles down so far, and whether you're with the one who needs help
	func step(dt: float, down: int, with_them: bool) -> String:
		if result != "":
			return result
		foes_down = down
		if foes_total > 0 and foes_down >= foes_total:
			result = "done"
			return result
		if foes_total == 0:
			help = (help + dt) if with_them else maxf(0.0, help - dt * 0.5)
			if help >= HELP_S:
				result = "done"
				return result
		left -= dt
		if left <= 0.0:
			result = "failed"
		return result

	func status() -> String:
		var d: Dictionary = KINDS[kind]
		if foes_total > 0:
			return "%s · %d / %d down · %ds" % [d.title, foes_down, foes_total, int(ceil(left))]
		if help > 0.0:
			return "%s · helping %d%%" % [d.title, int(help / HELP_S * 100.0)]
		return "%s · get to them · %ds" % [d.title, int(ceil(left))]
