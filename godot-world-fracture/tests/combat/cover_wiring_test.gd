extends SceneTree
## Cover wired in: the operator snaps in behind a box, a hit from beyond it is cut, a peek and a flank are not.
##   godot --headless --path godot-world-fracture --script res://tests/combat/cover_wiring_test.gd
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const Enemies = preload("res://scripts/combat/enemies.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var p := Player.new()
	root.add_child(p)
	p.parkour = true
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	p.obstacles = [AABB(Vector3(-2, 0, -6), Vector3(4, 1.0, 0.6))]
	var g := Gunplay.new()
	root.add_child(g)
	g.setup(p, [])
	var en := Enemies.new()
	root.add_child(en)
	en.setup(p, g)
	p.position = Vector3(0, 0, -4)
	p.cam_yaw = 0.0
	for i in 3:
		p.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false, false)
	ok(p.toggle_cover() and p.cover.active, "COVER snaps in behind the low wall ahead")
	for i in 60:
		p.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false, false)
	ok(p.cover.active and p.crouched, "held in cover, low cover crouches the body")
	ok(absf(p.position.z - (-5.3 + 0.7 - 0.0)) < 0.35, "the body eased to the sit-point (z %.2f)" % p.position.z)
	ok(is_equal_approx(p.cover_mult(Vector3(0, 0, -30), false), 0.12), "a shot from beyond the wall is cut to 12%")
	ok(is_equal_approx(p.cover_mult(Vector3(0, 0, 20), false), 1.0), "a shot from the open side lands in full")
	en.spawn_guard = 0.0
	en.shield = en.shield_max
	var hp0 := en.shield
	en._hit_operator(10.0, Vector3(0, 0, -30), false)
	var lost := hp0 - en.shield
	ok(lost > 0.0 and lost < 3.0, "_hit_operator takes the cut: lost %.2f of 10" % lost)
	p.ads_blend = 0.8
	p.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false, false)
	ok(p.cover.peek and not p.crouched and is_equal_approx(p.cover_mult(Vector3(0, 0, -30), false), 0.75), "sights up peeks over the wall")
	p.ads_blend = 0.0
	p.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, true, false)
	ok(not p.cover.active, "a sprint leaves cover")
	ok(not p.toggle_cover() or true, "toggle again re-enters or not, no crash")
	print("cover wiring: %d failed" % failed)
	quit(1 if failed > 0 else 0)
