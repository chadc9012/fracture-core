class_name Cover
extends RefCounted
## Take cover (Dec 5, the audit's gap 4). Pure rules, no nodes: `find` picks the face of a level box to hide behind, the
## state holds the snap point and the peek, `shield_mult` says how much of a hit still lands. Wired in by
## operator_player.gd (the COVER input) and enemies.gd `_hit_operator`.
const REACH := 2.2          # m: a box face this near the operator, in front of the aim, can be taken
const STAND_OFF := 0.7      # m: how far off the face the operator sits
const LOW_MAX := 1.3        # m: a box no taller than this is low cover (crouch behind it), taller is high (stand flat to it)
const MIN_H := 0.7          # m: lower than this is no cover
const LEAVE := 1.6          # m: dragged this far from the point, the cover lets go
const BLOCK_DOT := -0.25    # a source whose direction dots the face normal below this is behind the cover
const HIDDEN := 0.12        # share of a shot that lands on a covered operator
const PEEK := 0.75          # ... when sights-up over / round the edge
const BLIND := 0.5          # ... when firing blind (fire while hidden)

var active := false
var normal := Vector3.ZERO     # the face's outward normal (flat)
var point := Vector3.ZERO      # where the operator sits
var low := false
var peek := false
var box := AABB()

## the best cover face for an operator at `pos` facing `aim` (flat); returns { found, normal, point, low, box }
static func find(pos: Vector3, aim: Vector3, boxes: Array, reach := REACH) -> Dictionary:
	var a := Vector3(aim.x, 0, aim.z)
	a = a.normalized() if a.length() > 0.001 else Vector3(0, 0, -1)
	var best := {}
	var best_d := reach
	for b in boxes:
		var bb: AABB = b
		if bb.size.y < MIN_H:
			continue
		var c := bb.get_center()
		var hx := bb.size.x * 0.5
		var hz := bb.size.z * 0.5
		var d := Vector3(pos.x - c.x, 0, pos.z - c.z)
		# the face the operator is nearest to: the axis it sits furthest outside along
		var ox := absf(d.x) - hx
		var oz := absf(d.z) - hz
		if maxf(ox, oz) > reach or (ox < -0.2 and oz < -0.2):
			continue   # too far, or standing inside the box
		var n: Vector3
		var gap: float
		if ox > oz:
			n = Vector3(signf(d.x), 0, 0)
			gap = ox
		else:
			n = Vector3(0, 0, signf(d.z))
			gap = oz
		if n == Vector3.ZERO:
			continue
		# the box has to be ahead: the aim points into the face
		if a.dot(n) > -0.35 or gap > best_d:
			continue
		# the sit-point: off the face by STAND_OFF, the operator's own position along it, inside the face's span
		var p := pos
		if absf(n.x) > 0.5:
			p.x = c.x + n.x * (hx + STAND_OFF)
			p.z = clampf(pos.z, c.z - hz, c.z + hz)
		else:
			p.z = c.z + n.z * (hz + STAND_OFF)
			p.x = clampf(pos.x, c.x - hx, c.x + hx)
		best_d = gap
		best = { "found": true, "normal": n, "point": p, "low": bb.size.y <= LOW_MAX, "box": bb }
	if best.is_empty():
		return { "found": false }
	return best

func enter(info: Dictionary) -> bool:
	if not bool(info.get("found", false)):
		return false
	active = true
	normal = info.normal
	point = info.point
	low = bool(info.low)
	box = info.box
	peek = false
	return true

func leave() -> void:
	active = false
	peek = false

## per frame: `pos` the operator's place, `sprint`/`jump` break cover; returns false when cover ended
func update(pos: Vector3, sprint: bool, jump: bool, sights_up: bool) -> bool:
	if not active:
		return false
	var off := Vector2(pos.x - point.x, pos.z - point.z)
	if sprint or jump or off.length() > LEAVE:
		leave()
		return false
	peek = sights_up
	return true

## the share of a hit that lands: `src` the shooter's world position, `pos` the operator's; melee goes through
func shield_mult(src: Vector3, pos: Vector3, melee: bool, blind := false) -> float:
	if not active or melee or src == Vector3.INF:
		return 1.0
	var to := Vector3(src.x - pos.x, 0, src.z - pos.z)
	if to.length() < 0.01:
		return 1.0
	if to.normalized().dot(normal) >= BLOCK_DOT:
		return 1.0    # from round the side or behind: the cover does nothing
	if blind:
		return BLIND
	return PEEK if peek else HIDDEN

## low cover keeps the body crouched unless peeking over it
func forces_crouch() -> bool:
	return active and low and not peek
