extends SceneTree
## Take cover (scripts/combat/cover.gd): the face picked, the sit-point, low vs high, who it shields from.
##   godot --headless --path godot-world-fracture --script res://tests/combat/cover_test.gd
const Cover = preload("res://scripts/combat/cover.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var low_wall := AABB(Vector3(-2, 0, -6), Vector3(4, 1.0, 0.6))     # a crate row 1 m high, 4 m wide, at z -6
	var high_wall := AABB(Vector3(10, 0, -6), Vector3(4, 3.0, 0.6))
	var kerb := AABB(Vector3(-2, 0, 0), Vector3(4, 0.4, 0.6))
	var boxes := [low_wall, high_wall, kerb]
	# facing -z, 1.5 m from the wall's near face (z -5.4): found, low
	var f := Cover.find(Vector3(0, 0, -3.9), Vector3(0, 0, -1), boxes)
	ok(bool(f.found) and f.normal == Vector3(0, 0, 1) and bool(f.low), "a low wall ahead is found, its normal facing the operator")
	ok(absf(f.point.z - (-5.4 + Cover.STAND_OFF)) < 0.01 and absf(f.point.x) < 0.01, "the sit-point is off the face by STAND_OFF, in line")
	# facing away: nothing
	ok(not bool(Cover.find(Vector3(0, 0, -3.9), Vector3(0, 0, 1), boxes).found), "cover behind the aim is not taken")
	# too far
	ok(not bool(Cover.find(Vector3(0, 0, 4), Vector3(0, 0, -1), boxes).found), "cover out of reach is not taken")
	# a kerb is no cover
	ok(not bool(Cover.find(Vector3(0, 0, 1.5), Vector3(0, 0, -1), [kerb]).found), "a 0.4 m kerb is no cover")
	# high wall: not low
	var h := Cover.find(Vector3(12, 0, -4.0), Vector3(0, 0, -1), boxes)
	ok(bool(h.found) and not bool(h.low), "a tall wall is high cover")
	# the point clamps to the wall's span
	var e := Cover.find(Vector3(5, 0, -4.2), Vector3(-0.3, 0, -1), [low_wall])
	ok(not bool(e.found) or e.point.x <= 2.001, "the sit-point stays within the wall's span")
	# state and shielding
	var c := Cover.new()
	ok(c.enter(f) and c.active, "entering cover")
	var pos: Vector3 = f.point
	var far_src := Vector3(0, 0, -20)     # beyond the wall: covered
	var open_src := Vector3(0, 0, 10)     # on the operator's own side: open
	ok(is_equal_approx(c.shield_mult(far_src, pos, false), Cover.HIDDEN), "a shot from behind the wall is cut to HIDDEN")
	ok(is_equal_approx(c.shield_mult(open_src, pos, false), 1.0), "a shot from the open side is not shielded")
	ok(is_equal_approx(c.shield_mult(Vector3(30, 0, pos.z), pos, false), 1.0), "a shot from the flank is not shielded")
	ok(is_equal_approx(c.shield_mult(far_src, pos, true), 1.0), "melee goes through")
	ok(is_equal_approx(c.shield_mult(far_src, pos, false, true), Cover.BLIND), "blind-fire shows more of you than hiding")
	ok(c.forces_crouch(), "low cover keeps you crouched")
	ok(c.update(pos, false, false, true) and c.peek, "sights up peeks")
	ok(is_equal_approx(c.shield_mult(far_src, pos, false), Cover.PEEK) and not c.forces_crouch(), "a peek is hit harder and stands up")
	ok(c.update(pos, false, false, false) and not c.peek, "sights down ducks again")
	ok(not c.update(pos, true, false, false) and not c.active, "a sprint breaks cover")
	c.enter(f)
	ok(not c.update(pos + Vector3(0, 0, 3), false, false, false), "dragged away, the cover lets go")
	ok(is_equal_approx(c.shield_mult(far_src, pos, false), 1.0), "no cover, no shield")
	print("cover: %d failed" % failed)
	quit(1 if failed > 0 else 0)
