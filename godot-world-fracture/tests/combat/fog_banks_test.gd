extends SceneTree
## Ground-fog banks (scripts/combat/fog_banks.gd): they form with the weather's fog, hide the operator from enemies,
## are parted by moving bodies, bullets and blasts, close again slowly, and follow the operator round.
##   godot --headless --path godot-world-fracture --script res://tests/combat/fog_banks_test.gd
const Fog = preload("res://scripts/combat/fog_banks.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var fog := Fog.new()
	root.add_child(fog)
	var me := Vector3.ZERO
	fog.setup(me, 5)
	ok(fog.banks.size() == Fog.BANKS, "%d banks form around the operator" % fog.banks.size())
	# no fog in the weather: nothing hides anyone
	fog.step(0.1, 0.0, Vector3.ZERO, me, [])
	ok(not fog.visible and fog.sight_mult(Vector3(-60, 1.4, 0), Vector3(60, 1.4, 0)) == 1.0, "a clear day has no banks")
	for i in 40:
		fog.step(0.1, 0.8, Vector3.ZERO, me, [])
	# find a long line through the thickest bank
	var best := 1.0
	var line_a := Vector3.ZERO
	var line_b := Vector3.ZERO
	for f in fog.banks:
		var c: Vector3 = f.center
		var a := c + Vector3(-30, 1.4, 0)
		var b := c + Vector3(30, 1.4, 0)
		var s: float = fog.sight_mult(a, b)
		if s < best:
			best = s
			line_a = a
			line_b = b
	ok(best < 0.6, "in thick fog a line through a bank is mostly blinded (%.2f of sight)" % best)
	# strength follows the weather: thin fog, thinner banks
	var thick: float = best
	for i in 30:
		fog.step(0.1, 0.2, Vector3.ZERO, me, [])
	ok(fog.sight_mult(line_a, line_b) > thick + 0.1, "lighter weather fog thins the banks (%.2f -> %.2f)" % [thick, fog.sight_mult(line_a, line_b)])
	for i in 40:
		fog.step(0.1, 0.8, Vector3.ZERO, me, [])
	# walk a lane through the thickest bank, then watch it close
	var before: float = fog.sight_mult(line_a, line_b)
	var steps := 60
	for i in steps:
		var at := line_a.lerp(line_b, float(i) / float(steps))
		fog.step(0.05, 0.8, Vector3.ZERO, me, [{ "pos": at, "speed": 5.0 }])
	var lane: float = fog.sight_mult(line_a, line_b)
	ok(lane > before + 0.15, "a body walked through opens a lane (%.2f -> %.2f)" % [before, lane])
	for i in 120:
		fog.step(0.5, 0.8, Vector3.ZERO, me, [])
	ok(fog.sight_mult(line_a, line_b) < lane - 0.05, "and the fog closes behind it (%.2f)" % fog.sight_mult(line_a, line_b))
	# bullets and blasts
	var f2 := Fog.new()
	root.add_child(f2)
	f2.setup(me, 5)
	for i in 40:
		f2.step(0.1, 0.9, Vector3.ZERO, me, [])
	var c0: Vector3 = f2.banks[0].center
	var a2 := c0 + Vector3(-30, 1.4, 0)
	var b2 := c0 + Vector3(30, 1.4, 0)
	var s0: float = f2.sight_mult(a2, b2)
	f2.blast(c0, 8.0)
	ok(f2.sight_mult(a2, b2) > s0 + 0.1, "a blast tears a hole (%.2f -> %.2f)" % [s0, f2.sight_mult(a2, b2)])
	# the ring follows: the operator drives 400 m on, the banks come round to stay around them
	var f3 := Fog.new()
	root.add_child(f3)
	f3.setup(me, 5)
	var pos := me
	for i in 200:
		pos += Vector3(4, 0, 0)
		f3.step(0.1, 0.9, Vector3.ZERO, pos, [])
	var near := 0
	for f in f3.banks:
		if Vector2(f.center.x - pos.x, f.center.z - pos.z).length() < Fog.EXTENT * 1.4:
			near += 1
	ok(near >= Fog.BANKS - 1, "after 800 m the banks are still round the operator (%d of %d)" % [near, Fog.BANKS])
	print("fog banks: %d failed" % failed)
	quit(1 if failed > 0 else 0)
