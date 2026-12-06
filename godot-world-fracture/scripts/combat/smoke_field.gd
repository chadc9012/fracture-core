extends RefCounted
## A smoke cloud with a density you can move through (Dec 5, "interactive smoke"). Pure rules, no nodes: a cloud is a set
## of puffs; each puff has a density that anything moving through it, a blast or a bullet carves out, that refills slowly,
## and the whole cloud drifts with the wind and thins as its life runs out. `sight_mult` is what's left of an enemy's sight
## through it. Drawn by grenades.gd (the Shroud's puffs follow the field).
const REFILL := 0.12          # density per second a carved puff gets back
const WIND_DRIFT := 0.15      # share of the wind's speed the cloud moves at
const OPTICAL := 3.0          # metres of full-density smoke that block sight entirely
const FLOOR := 0.15           # the least of its sight an enemy keeps (grenades.gd SMOKE_SIGHT)
const PUSH := 0.6             # how far (m) a part shoves a puff off

var center := Vector3.ZERO
var radius := 5.0
var refill := REFILL          # density per second a carved puff gets back (fog banks refill slower)
var optical := OPTICAL        # metres of full-density cloud that blind it (fog banks are far thinner than a Shroud)
var fade := 1.0               # 1 fresh .. 0 gone (the grenade's life left)
var puffs: Array = []         # { "pos": Vector3 (world), "r": float, "d": float }

static func make(c: Vector3, r: float, count := 14, seed := 7) -> RefCounted:
	var f = new()
	f.center = c
	f.radius = r
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * r * 0.8
		f.puffs.append({ "pos": c + Vector3(cos(a) * rr, 0.9 + rng.randf() * 2.0, sin(a) * rr), "r": 1.6 + rng.randf() * 0.8 + r * 0.16, "d": 1.0 })
	return f

func step(dt: float, wind := Vector3.ZERO, life_k := 1.0) -> void:
	fade = clampf(life_k, 0.0, 1.0)
	var drift := Vector3(wind.x, 0, wind.z) * WIND_DRIFT * dt
	center += drift
	for p in puffs:
		p.pos += drift
		p.d = minf(1.0, float(p.d) + refill * dt)

## density of the cloud at a world point, 0..1
func density_at(at: Vector3) -> float:
	var s := 0.0
	for p in puffs:
		var d: float = (p.pos as Vector3).distance_to(at)
		var r: float = p.r
		if d < r:
			var k := 1.0 - d / r
			s += float(p.d) * k * (2.0 - k) * 0.9
	return minf(1.0, s) * fade

## something moves through / bursts at `at`, `r` metres wide, `strength` 0..1 of the density it clears
func part(at: Vector3, r: float, strength := 0.8) -> int:
	var n := 0
	for p in puffs:
		var off: Vector3 = (p.pos as Vector3) - at
		var d := off.length()
		if d < r + float(p.r) * 0.5:
			p.d = maxf(0.0, float(p.d) - strength * clampf(1.4 - d / (r + float(p.r) * 0.5), 0.0, 1.0))
			if d > 0.05:
				p.pos += off.normalized() * PUSH * strength
			n += 1
	return n

## a bullet or a body crossing from `a` to `b`
func part_line(a: Vector3, b: Vector3, r: float, strength := 0.5) -> int:
	var n := 0
	var steps := maxi(1, int(a.distance_to(b) / maxf(r, 0.5)))
	for i in steps + 1:
		n += part(a.lerp(b, float(i) / float(steps)), r, strength)
	return n

## the share of an enemy's sight left looking from `a` to `b` through the cloud (1 = clear, FLOOR = blind)
func sight_mult(a: Vector3, b: Vector3) -> float:
	var len := a.distance_to(b)
	if len < 0.01:
		return 1.0
	var n := clampi(int(len / 1.0), 4, 40)
	var depth := 0.0
	for i in n:
		depth += density_at(a.lerp(b, (float(i) + 0.5) / float(n))) * len / float(n)
	return clampf(1.0 - depth / optical, FLOOR, 1.0)

## the cloud has been cleared to nothing worth drawing
func thin() -> bool:
	var s := 0.0
	for p in puffs:
		s += float(p.d)
	return s < 0.5
