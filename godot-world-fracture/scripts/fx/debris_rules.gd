extends RefCounted
## What a breaking prop throws (Dec 5, "debris"). Pure rules: how many chunks a box of this size comes apart into, how big
## they are, where each starts, how hard and which way it flies (away from a blast, or out of the box's heart when it just
## gives way), and how a blast shoves chunks already lying about. Used by gunplay.gd `_break_cover`, `_debris`, `blast_cover`.
const MIN_N := 6
const MAX_N := 22
const BLAST_SPEED := 14.0     # m/s at the blast's centre
const SELF_SPEED := 3.5       # m/s when a box simply gives way

## chunks from a box: more for a bigger one
static func count(size: Vector3) -> int:
	return clampi(int(round(4.0 + size.x * size.y * size.z * 1.6 + size.length() * 1.5)), MIN_N, MAX_N)

## one chunk's edge from the box's size, scaled by the share of volume it takes
static func chunk_edge(size: Vector3, n: int) -> float:
	var vol := maxf(size.x * size.y * size.z, 0.001)
	return clampf(pow(vol / float(maxi(n, 1)), 1.0 / 3.0) * 0.9, 0.06, 0.35)

## where chunk `i` of `n` starts inside the box (a loose grid with jitter `j` in [-.5,.5]^3)
static func start_in(box: AABB, i: int, n: int, j: Vector3) -> Vector3:
	var g := int(ceil(pow(float(n), 1.0 / 3.0)))
	var cx := i % g
	var cy := (i / g) % g
	var cz := i / (g * g)
	var f := Vector3((cx + 0.5 + j.x * 0.6) / g, (cy + 0.5 + j.y * 0.6) / g, (cz + 0.5 + j.z * 0.6) / g)
	return box.position + box.size * Vector3(clampf(f.x, 0.02, 0.98), clampf(f.y, 0.02, 0.98), clampf(f.z, 0.02, 0.98))

## the launch velocity of a chunk at `pos`: away from `origin` (a blast) with a power that falls with distance and a lift;
## `origin` INF (no blast) means out from the box's `centre` gently
static func launch(pos: Vector3, centre: Vector3, origin: Vector3, radius: float, rnd: Vector3) -> Vector3:
	if origin == Vector3.INF:
		var out := pos - centre
		out.y = 0.0
		var dir := out.normalized() if out.length() > 0.02 else Vector3(rnd.x, 0, rnd.z).normalized()
		return dir * SELF_SPEED * (0.5 + absf(rnd.x)) + Vector3(0, 1.5 + absf(rnd.y) * 2.5, 0)
	var away := pos - origin
	var d := away.length()
	var k := clampf(1.0 - d / maxf(radius, 0.5), 0.0, 1.0)
	var ad := away.normalized() if d > 0.02 else Vector3(rnd.x, 0.5, rnd.z).normalized()
	return ad * BLAST_SPEED * (0.25 + k * 0.75) * (0.7 + absf(rnd.z) * 0.6) + Vector3(0, 2.0 + 5.0 * k + absf(rnd.y) * 2.0, 0)

## a blast's push on a chunk at rest (or moving): added velocity, none beyond the radius
static func shove(pos: Vector3, vel: Vector3, origin: Vector3, radius: float) -> Vector3:
	var away := pos - origin
	var d := away.length()
	if d >= radius:
		return vel
	var k := 1.0 - d / radius
	var ad := away.normalized() if d > 0.02 else Vector3.UP
	return vel + ad * BLAST_SPEED * 0.6 * k + Vector3(0, 3.0 * k, 0)

## one step of a chunk: gravity, bounce off the floor, settle; returns { pos, vel, rest }
static func step(pos: Vector3, vel: Vector3, floor_y: float, dt: float) -> Dictionary:
	vel.y -= 9.8 * dt
	pos += vel * dt
	var rest := false
	if pos.y <= floor_y and vel.y < 0.0:
		pos.y = floor_y
		if absf(vel.y) > 1.0:
			vel = Vector3(vel.x * 0.55, -vel.y * 0.35, vel.z * 0.55)
		else:
			vel = Vector3.ZERO
			rest = true
	return { "pos": pos, "vel": vel, "rest": rest }
