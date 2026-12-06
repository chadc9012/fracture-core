extends SceneTree
## Free-flow rules (scripts/combat/freeflow.gd): target switching along the stick, the counter prompt, the chain.
##   godot --headless --path godot-world-fracture --script res://tests/combat/freeflow_test.gd
const FreeFlow = preload("res://scripts/combat/freeflow.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var f := FreeFlow.new()
	var o := Vector3.ZERO
	var foes := [{ "pos": Vector3(0, 0, -3) }, { "pos": Vector3(6, 0, 0) }, { "pos": Vector3(-7, 0, 0) }]
	ok(f.pick(o, Vector3.ZERO, foes) == 0, "no push: the nearest foe")
	ok(f.pick(o, Vector3(1, 0, 0), foes) == -1, "no chain: a foe 6 m off is out of reach")
	f.hit(1)
	ok(f.pick(o, Vector3(1, 0, 0), foes) == 1, "chain running: the push to the right flows to the foe 6 m off")
	ok(f.pick(o, Vector3(-1, 0, 0), foes) == 2, "the push left flows to the foe at -7")
	ok(f.pick(o, Vector3(0, 0, -1), foes) == 0, "the push ahead keeps the foe ahead")
	ok(f.pick(o, Vector3(0, 0, 1), foes) == -1, "a push with nobody that way picks nobody")
	# a foe along the push beats a nearer one off to the side
	var two := [{ "pos": Vector3(2, 0, -2) }, { "pos": Vector3(0, 0, -4) }]
	ok(f.pick(o, Vector3(0, 0, -1), two) == 1, "along the push beats nearer-but-off-axis")
	# the counter prompt
	var th := [{ "pos": Vector3(0, 0, -2), "windup": 0.3, "melee": true }, { "pos": Vector3(0, 0, -2), "windup": 0.9, "melee": true }, { "pos": Vector3(1, 0, 0), "windup": 0.2, "melee": false }, { "pos": Vector3(0, 0, -9), "windup": 0.2, "melee": true }]
	ok(FreeFlow.threat(o, th) == 0, "the melee foe about to land (0.3 s left, near) is the threat")
	ok(FreeFlow.threat(o, [th[1], th[2], th[3]]) == -1, "too early, not melee and too far: no prompt")
	# the chain
	var c := FreeFlow.new()
	ok(is_equal_approx(c.mult(), 1.0), "no chain: ×1")
	c.hit(5)
	ok(is_equal_approx(c.mult(), 1.4), "five blows: ×1.4")
	c.hit(30)
	ok(is_equal_approx(c.mult(), 1.0 + 0.08 * FreeFlow.CAP), "the bonus caps")
	c.tick(FreeFlow.GRACE + 0.1)
	ok(c.chain == 0, "the chain lapses after the grace")
	c.hit(3)
	c.broken()
	ok(c.chain == 0 and is_equal_approx(c.mult(), 1.0), "a hit taken breaks it")
	print("freeflow: %d failed" % failed)
	quit(1 if failed > 0 else 0)
