extends RefCounted
## Engine banks and the traffic doppler (owner list Dec 5, "Sound: tyres and engines"). Pure rules, so they can be tested:
## each car class (garage/catalog.gd `cls`) has its own engine loop, idle note, rev range, gear lift and level, and a car
## passing the listener is pitched by its closing speed and swells at the pass. Drawn by street_slice.gd.
const BANKS := {
	# sample: the loop in audio/sfx; idle: pitch at idle; span: pitch added through the rev range; lift: pitch per gear;
	# db: level; shift_dip: how far the note drops on a shift
	"street":  { "sample": "engine",        "idle": 0.62, "span": 0.62, "lift": 0.06, "db": 0.0 },
	"muscle":  { "sample": "engine_v8",     "idle": 0.70, "span": 0.55, "lift": 0.05, "db": 1.0 },
	"super":   { "sample": "engine_super",  "idle": 0.60, "span": 0.95, "lift": 0.07, "db": -1.0 },
	"bike":    { "sample": "engine_bike",   "idle": 0.75, "span": 0.85, "lift": 0.08, "db": -2.0 },
	"offroad": { "sample": "engine_diesel", "idle": 0.80, "span": 0.45, "lift": 0.04, "db": 1.5 },
	"armored": { "sample": "engine_diesel", "idle": 0.60, "span": 0.40, "lift": 0.04, "db": 2.0 },
}
const DEFAULT := "street"

static func for_class(cls: String) -> Dictionary:
	return BANKS.get(cls, BANKS[DEFAULT])

## the loop's pitch for a gear and a needle position 0..1
static func note(bank: Dictionary, gear: int, rpm: float) -> float:
	return float(bank.idle) + float(gear) * float(bank.lift) + clampf(rpm, 0.0, 1.0) * float(bank.span)

## ---- doppler: the speed of sound is scaled down (a game street is slow) so a 20 m/s car is audibly bent
const SOUND_SPEED := 110.0
const MIN_PITCH := 0.72
const MAX_PITCH := 1.38

## `rel_pos`: source minus listener; `rel_vel`: source velocity minus listener velocity. >1 closing, <1 receding.
static func doppler(rel_pos: Vector3, rel_vel: Vector3) -> float:
	var d := rel_pos.length()
	if d < 0.5:
		return 1.0
	var radial := rel_vel.dot(rel_pos / d)     # positive: moving apart
	return clampf(SOUND_SPEED / (SOUND_SPEED + radial), MIN_PITCH, MAX_PITCH)

## level for a passing car: falls with distance and swells in the last few metres of the pass
static func pass_db(dist: float, speed: float) -> float:
	var swell := 5.0 * clampf(1.0 - dist / 12.0, 0.0, 1.0) * clampf(speed / 14.0, 0.0, 1.0)
	return -18.0 - dist * 0.55 + clampf(speed / 14.0, 0.0, 1.0) * 4.0 + swell
