extends RefCounted
## Thalassia's seabed (owner, Nov 29: "Work on both underwater terrain and underwater city"): the seven lands of the
## Thalassia region board's map — Coralreef Range, Abyssal Trench, Kelpwood Valley, Leviathan Basin, Crystal Caverns,
## Sunken Ruins and the Research Arcology — laid round the dome as bearing sectors, and the height shaping that carves each
## one into the seabed. Pure: positions are local metres from the dome's centre (x east, z south, so north is -z), no
## nodes, so tests/world/seabed_test.gd runs headless and thalassia_reef.gd places its dressing from the same rules.
##
## The dome's own ground stays as region_3d.gd levels it (`_flatten_city_dome`); the shaping fades in over FADE metres
## past the rim and never lifts or digs the ground inside it.

## id, name, compass bearing in degrees (0 = north, clockwise), what grows there
const SECTORS := [
	{"id": "coral", "name": "Coralreef Range", "bearing": 315.0, "kind": "reef"},
	{"id": "ruins", "name": "Sunken Ruins", "bearing": 45.0, "kind": "ruin"},
	{"id": "arcology", "name": "Research Arcology", "bearing": 90.0, "kind": "lab"},
	{"id": "caverns", "name": "Crystal Caverns", "bearing": 135.0, "kind": "cave"},
	{"id": "basin", "name": "Leviathan Basin", "bearing": 180.0, "kind": "bone"},
	{"id": "kelp", "name": "Kelpwood Valley", "bearing": 225.0, "kind": "kelp"},
	{"id": "trench", "name": "Abyssal Trench", "bearing": 270.0, "kind": "trench"},
]
## a sector reaches this many degrees either side of its bearing at full weight, then fades over BLEND more
const HALF := 22.0
const BLEND := 14.0
## the shaping starts this far past the dome's rim and is full FADE metres later
const GAP := 6.0
const FADE := 30.0
## the ground never goes lower than this under the surrounding seabed, nor higher than RISE over it
const MAX_DROP := 36.0
const MAX_RISE := 16.0

static func bearing_of(rel: Vector2) -> float:
	# compass degrees: north (-z) is 0, east (+x) is 90
	return fposmod(rad_to_deg(atan2(rel.x, -rel.y)), 360.0)

static func _ang(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)

## how much of a sector a bearing is in: 1 inside HALF, falling to 0 over BLEND
static func weight(sector: Dictionary, bearing: float) -> float:
	var d := _ang(bearing, float(sector.bearing))
	return clampf(1.0 - (d - HALF) / BLEND, 0.0, 1.0)

## the sector a point belongs to ("" in the gaps between sectors) and how strongly
static func sector_at(rel: Vector2) -> Dictionary:
	var b := bearing_of(rel)
	var best := {"id": "", "w": 0.0}
	for s in SECTORS:
		var w := weight(s, b)
		if w > float(best.w):
			best = {"id": String(s.id), "w": w}
	return best

static func sector(id: String) -> Dictionary:
	for s in SECTORS:
		if String(s.id) == id:
			return s
	return {}

# ---------------------------------------------------------------- noise (a hash, so it is the same everywhere)

static func _hash(ix: int, iz: int, seed_v: int) -> float:
	var h := ix * 374761393 + iz * 668265263 + seed_v * 2147483647
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0

static func noise(x: float, z: float, seed_v := 7) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - ix
	var fz := z - iz
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var a := _hash(ix, iz, seed_v)
	var b := _hash(ix + 1, iz, seed_v)
	var c := _hash(ix, iz + 1, seed_v)
	var d := _hash(ix + 1, iz + 1, seed_v)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)

static func fbm(x: float, z: float, seed_v := 7) -> float:
	return noise(x, z, seed_v) * 0.55 + noise(x * 2.1, z * 2.1, seed_v + 3) * 0.3 + noise(x * 4.3, z * 4.3, seed_v + 5) * 0.15

## sharp ridges: 1 on a crest, falling to 0 either side
static func ridged(x: float, z: float, seed_v := 11) -> float:
	return 1.0 - absf(noise(x, z, seed_v) * 2.0 - 1.0)

# ---------------------------------------------------------------- shaping

## how far past the dome's rim a point is, 0 at the edge of the shaping and 1 once it is full
static func ramp(rel: Vector2, dome_r: float) -> float:
	var d := rel.length() - dome_r - GAP
	return clampf(d / FADE, 0.0, 1.0)

## the trench's centre line: a curve that wanders with the bearing, as a radius from the dome
static func trench_radius(bearing: float) -> float:
	return 132.0 + 9.0 * sin(deg_to_rad(bearing) * 7.0)

## the trench's depth below the seabed at a point (0 off it): steep walls, a flat floor, a ragged lip
static func trench_depth(rel: Vector2) -> float:
	var b := bearing_of(rel)
	var w := weight(sector("trench"), b)
	if w <= 0.0:
		return 0.0
	var lat := absf(rel.length() - trench_radius(b))
	var wall := 1.0 - smoothstep(7.0, 15.0 + 3.0 * noise(b * 0.4, 0.5), lat)
	return w * wall * (26.0 + 8.0 * fbm(rel.x * 0.05, rel.y * 0.05, 21))

## the shaped height at a point: `base` is the level seabed the region exported, `dome_r` the dome's radius
static func shape(rel: Vector2, base: float, dome_r: float) -> float:
	var t := ramp(rel, dome_r)
	if t <= 0.0:
		return base
	var b := bearing_of(rel)
	var d := rel.length()
	var h := 0.0
	# the open seabed everywhere: long swells and sand ripples
	h += (fbm(rel.x * 0.025, rel.y * 0.025, 5) - 0.5) * 5.0
	for s in SECTORS:
		var w := weight(s, b)
		if w <= 0.0:
			continue
		match String(s.id):
			"coral":
				# the range: crests with spurs running off them, taller further out
				var crest := ridged(rel.x * 0.022, rel.y * 0.022, 13)
				h += w * (3.0 + 9.0 * pow(crest, 1.6) * clampf((d - 80.0) / 70.0, 0.25, 1.0))
			"ruins":
				# a terraced plain: the seabed steps in 1.6 m treads, the way a quarter of stairs and plazas lies
				var terr := floorf((base + h) / 1.6) * 1.6 + 1.4
				h = lerpf(h, terr - base, w * 0.75)
			"caverns":
				# humps of rock the caves are cut into, and rubble between
				var hump := pow(clampf(noise(rel.x * 0.045, rel.y * 0.045, 17) * 1.4 - 0.15, 0.0, 1.0), 1.5)
				h += w * (2.0 + 12.0 * hump)
			"basin":
				# a wide bowl with a rim, the creature's bones lie in it
				var ring := 1.0 - smoothstep(0.0, 55.0, absf(d - 118.0))
				h += w * (-9.0 * ring + 1.5 * fbm(rel.x * 0.06, rel.y * 0.06, 23))
			"kelp":
				# a gentle valley: a basin with soft banks, wet sand ripples
				h += w * (-3.0 + 3.0 * (noise(rel.x * 0.03, rel.y * 0.03, 29) - 0.5))
			"arcology":
				# the research quarter keeps a level apron: no swell near the arcology's dome
				h *= 1.0 - w * 0.85
	var k := smoothstep(0.0, 1.0, t)
	h = clampf(h * k - trench_depth(rel) * k, -MAX_DROP, MAX_RISE)
	return base + h

## `count` points in one sector, spread by a seeded generator: inside the sector's bearings, past the dome's rim, inside the
## terrain square (`half` metres from its centre). `min_r` / `max_r` clip the distance from the dome's centre.
static func spots(id: String, count: int, seed_v: int, dome_r: float, half: float, min_r := 0.0, max_r := 1.0e9) -> Array[Vector2]:
	var s := sector(id)
	var out: Array[Vector2] = []
	if s.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var tries := 0
	while out.size() < count and tries < count * 40:
		tries += 1
		var bear := float(s.bearing) + rng.randf_range(-HALF, HALF) * 0.92
		var d := rng.randf_range(maxf(dome_r + GAP + 8.0, min_r), minf(half * 1.42, max_r))
		var a := deg_to_rad(bear)
		var p := Vector2(sin(a), -cos(a)) * d
		if absf(p.x) > half - 3.0 or absf(p.y) > half - 3.0:
			continue
		out.append(p)
	return out
