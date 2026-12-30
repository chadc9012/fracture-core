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
## the engines a class alone can't tell apart (owner, Dec 29: "different car engine"): the class's bank is the start,
## these are whole engines of their own — the small four of a quad and a hatch, a bus's or a hauler's diesel, an electric
## drive, a chopper's V-twin, a hypercar's V12 (tools/make_world_sfx.py)
const ENGINES := {
	"small":    { "sample": "engine_small",    "idle": 0.70, "span": 0.85, "lift": 0.08, "db": -2.0 },
	"truck":    { "sample": "engine_truck",    "idle": 0.85, "span": 0.40, "lift": 0.03, "db": 2.0 },
	"electric": { "sample": "engine_electric", "idle": 0.35, "span": 1.40, "lift": 0.0,  "db": -4.0 },
	"vtwin":    { "sample": "engine_vtwin",    "idle": 0.80, "span": 0.55, "lift": 0.05, "db": 0.0 },
	"v12":      { "sample": "engine_v12",      "idle": 0.62, "span": 1.00, "lift": 0.07, "db": -1.0 },
}
## which vehicle has which (garage/catalog.gd ids); a catalog `cat` of heavy / truck / van takes the truck's
const VEHICLES := {
	"sandstalker-atv": "small", "dune-stalker-trike": "small", "civic-rover": "small", "nightshade": "small",
	"volt-hatch": "electric", "aether-bike": "electric", "warden-mech": "electric",
	"ravager-chopper": "vtwin",
	"zenith-v12": "v12", "nocturne-x": "v12", "void-chaser": "v12", "eclipse-gtr": "v12",
}
const CAT_ENGINE := { "heavy": "truck", "truck": "truck", "van": "truck" }

static func for_class(cls: String) -> Dictionary:
	return BANKS.get(cls, BANKS[DEFAULT])

## the engine of one vehicle: its own if it has one, else its class's — and every model a touch apart from its
## classmates (its idle and its level nudged by its id), so no two cars in a garage sound the same
static func for_vehicle(id: String, cls: String, cat := "") -> Dictionary:
	var key := String(VEHICLES.get(id, CAT_ENGINE.get(cat, "")))
	var b: Dictionary = (ENGINES[key] if ENGINES.has(key) else for_class(cls)).duplicate()
	var hv := absi(hash(id))
	var h := float(hv % 10007) / 10006.0             # 0..1, fixed per vehicle: its pitch
	var h2 := float((hv / 10007) % 997) / 996.0      # and, apart from it, its level
	b.idle = float(b.idle) * (0.92 + 0.16 * h)
	b.db = float(b.db) + (h2 - 0.5) * 3.0
	b.engine = key if key != "" else cls
	return b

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
