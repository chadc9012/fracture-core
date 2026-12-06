class_name FreeFlow
extends RefCounted
## Free-flow melee (Dec 5, the audit's gap 6). Pure rules: which foe the next strike flows to (the stick's direction, over a
## longer reach once a chain is running), which foe's wind-up can be countered, and the chain's streak and damage bonus.
## Wired into close_combat.gd.
const RANGE := 3.4           # m: lunge reach with no chain
const FLOW_RANGE := 8.5      # m: with a chain running a strike flows on to a foe this far off
const CONE := 75.0           # degrees either side of the pushed direction a foe can be picked
const COUNTER_REACH := 3.6   # m: a wind-up this near can be countered
const WINDOW := 0.5          # s: a melee wind-up with no more than this left is "about to land"
const GRACE := 3.0           # s: a chain lapses this long after the last blow
const STEP := 0.08           # damage bonus per chained blow
const CAP := 12              # chained blows that count

var chain := 0
var since := 99.0

## `foes`: [{ "pos": Vector3 }]; `dir` the pushed direction (flat; ZERO: nearest). Returns the index, or -1.
func pick(pos: Vector3, dir: Vector3, foes: Array) -> int:
	var reach := FLOW_RANGE if chain > 0 else RANGE
	var d0 := Vector3(dir.x, 0, dir.z)
	var best := -1
	var best_score := INF
	for i in foes.size():
		var to: Vector3 = foes[i].pos - pos
		to.y = 0.0
		var d := to.length()
		if d > reach:
			continue
		var score := d
		if d0.length() > 0.2 and d > 1.2:
			var ang := rad_to_deg(d0.angle_to(to))
			if ang > CONE:
				continue
			score = d * (1.0 + ang / 45.0)     # a foe along the push beats a nearer one off to the side
		if score < best_score:
			best_score = score
			best = i
	return best

## `foes`: [{ "pos", "windup", "melee" }]. The foe about to land a melee blow, or -1.
static func threat(pos: Vector3, foes: Array) -> int:
	var best := -1
	var best_w := INF
	for i in foes.size():
		var f: Dictionary = foes[i]
		if not bool(f.melee):
			continue
		var w := float(f.windup)
		if w <= 0.0 or w > WINDOW:
			continue
		var to: Vector3 = f.pos - pos
		to.y = 0.0
		if to.length() > COUNTER_REACH:
			continue
		if w < best_w:
			best_w = w
			best = i
	return best

func hit(n: int) -> void:
	chain = mini(chain + n, 99)
	since = 0.0

func tick(dt: float) -> void:
	since += dt
	if chain > 0 and since > GRACE:
		chain = 0

func broken() -> void:
	chain = 0

## damage multiplier from the streak
func mult() -> float:
	return 1.0 + STEP * float(mini(chain, CAP))
