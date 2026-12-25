extends RefCounted
## The gym's three workouts (Iron Pulse Fitness, the Sports District), pure rules like tennis_game.gd; workout_view.gd draws
## them and the player's input feeds them. Each ends with a score 0..1 that operator_skills.gd turns into training.
##
##   treadmill   STAMINA. The belt's pace target drifts up and down through the run (a programmed interval session); hold
##               PACE to speed up, let go to ease off — keep your speed inside the target band. Score: the share of the
##               run spent in the band, more at the faster intervals.
##   bench       STRENGTH. Reps against a closing ring: press as the ring meets the green to drive the bar up. A good rep
##               adds to the set; a miss costs grip (fatigue); three misses or the set done ends it. Heavier as it goes.
##   bag         STRENGTH (and a little stamina). Combos called out on the heavy bag — JAB / CROSS / HOOK — hit the called
##               punch inside its window; a clean chain builds the combo and the power.

const KINDS := ["treadmill", "bench", "bag"]
const SKILL := { "treadmill": "stamina", "bench": "strength", "bag": "strength" }
const TITLE := { "treadmill": "TREADMILL INTERVALS", "bench": "BENCH PRESS", "bag": "HEAVY BAG COMBOS" }

# treadmill
const RUN_S := 40.0
const BAND := 0.6              # km/h either side of the target
const ACCEL := 2.6             # km/h per second holding PACE (and the same easing off)
# bench
const REPS := 12
const RING_S := 1.1            # the ring closes over this long at the first rep
const GREEN := 0.12            # the green window's half-width (of the ring's 0..1 travel)
const MISSES := 3
# bag
const PUNCHES := ["jab", "cross", "hook"]
const BAG_S := 30.0
const WINDOW := 0.75           # seconds to throw the called punch

var kind := "treadmill"
var t := 0.0
var done := false
var score := 0.0
var events: Array = []
var rng := RandomNumberGenerator.new()
# treadmill
var speed := 6.0               # km/h
var target := 7.0
var in_band := 0.0
var weight := 0.0              # in-band time weighted by pace
var _weight_max := 0.0
# bench
var reps := 0
var misses := 0
var ring := 0.0                # 0 when a rep starts, 1 when the ring has closed
var ring_s := RING_S
var bar := 0.0                 # 0 racked low .. 1 locked out (drawn)
var _press_was := false
# bag
var call := ""
var call_t := 0.0
var combo := 0
var best := 0
var hits := 0
var thrown := 0
var _held := { "jab": false, "cross": false, "hook": false }

func _init(k := "treadmill", seed := 0) -> void:
	kind = k
	rng.seed = seed if seed != 0 else 7
	if kind == "bag":
		_next_call()

## the program's target at time `at`: warm-up, then intervals between a jog and a hard run, a cool-down at the end
func pace_at(at: float) -> float:
	if at < 6.0:
		return lerpf(6.0, 8.0, at / 6.0)
	if at > RUN_S - 5.0:
		return lerpf(10.0, 7.0, (at - (RUN_S - 5.0)) / 5.0)
	var phase := fmod(at - 6.0, 10.0)
	return 8.5 if phase < 5.0 else 11.5

func tick(dt: float, input := {}) -> void:
	if done:
		return
	t += dt
	match kind:
		"treadmill": _treadmill(dt, bool(input.get("press", false)))
		"bench": _bench(dt, bool(input.get("press", false)))
		"bag": _bag(dt, input)

func _treadmill(dt: float, hold: bool) -> void:
	target = pace_at(t)
	speed = clampf(speed + (ACCEL if hold else -ACCEL) * dt, 3.0, 16.0)
	var w := 0.6 + (target - 6.0) / 10.0           # the fast intervals count for more
	_weight_max += w * dt
	if absf(speed - target) <= BAND:
		in_band += dt
		weight += w * dt
	if t >= RUN_S:
		_finish(clampf(weight / maxf(_weight_max, 0.01), 0.0, 1.0))

func _bench(dt: float, press: bool) -> void:
	ring += dt / ring_s
	bar = maxf(bar - dt * 1.8, 0.0)
	if press and not _press_was:
		if absf(ring - 1.0) <= GREEN:
			reps += 1
			bar = 1.0
			events.append({ "type": "rep", "good": true, "n": reps })
			ring_s = maxf(RING_S - reps * 0.035, 0.6)     # the set gets heavier: the ring closes faster
			ring = 0.0
		else:
			_miss()
	elif ring > 1.0 + GREEN:
		_miss()
	_press_was = press
	if reps >= REPS:
		_finish(clampf(1.0 - misses * 0.15, 0.0, 1.0))
	elif misses >= MISSES:
		_finish(clampf(float(reps) / REPS * 0.85, 0.0, 1.0))

func _miss() -> void:
	misses += 1
	ring = 0.0
	events.append({ "type": "rep", "good": false, "n": reps })

func _next_call() -> void:
	call = PUNCHES[rng.randi() % PUNCHES.size()]
	call_t = WINDOW * (1.0 - clampf(combo / 25.0, 0.0, 0.4))   # a long chain speeds the calls up

func _bag(dt: float, input: Dictionary) -> void:
	call_t -= dt
	for p in PUNCHES:
		var down := bool(input.get(p, false))
		if down and not _held[p]:
			thrown += 1
			if p == call:
				hits += 1
				combo += 1
				best = maxi(best, combo)
				events.append({ "type": "punch", "kind": p, "good": true, "combo": combo })
			else:
				combo = 0
				events.append({ "type": "punch", "kind": p, "good": false, "combo": 0 })
			_next_call()
		_held[p] = down
	if call_t <= 0.0:
		combo = 0
		events.append({ "type": "punch", "kind": call, "good": false, "late": true, "combo": 0 })
		_next_call()
	if t >= BAG_S:
		var acc := float(hits) / maxf(float(thrown), 1.0)
		var volume := clampf(hits / 38.0, 0.0, 1.0)
		_finish(clampf(volume * 0.6 + acc * 0.25 + clampf(best / 15.0, 0.0, 1.0) * 0.15, 0.0, 1.0))

func _finish(s: float) -> void:
	done = true
	score = s
	events.append({ "type": "done", "score": s })
