extends SceneTree
## Interactive smoke (scripts/combat/smoke_field.gd): density, sight through it, being parted, refilling, drifting, fading.
##   godot --headless --path godot-world-fracture --script res://tests/combat/smoke_field_test.gd
const SmokeField = preload("res://scripts/combat/smoke_field.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var f = SmokeField.make(Vector3.ZERO, 6.0, 24)
	var a := Vector3(-14, 1.4, 0)
	var b := Vector3(14, 1.4, 0)
	var thick: float = f.sight_mult(a, b)
	ok(thick < 0.5, "sight across a fresh cloud is cut hard (%.2f)" % thick)
	ok(f.sight_mult(Vector3(-14, 1.4, 30), Vector3(14, 1.4, 30)) == 1.0, "sight past the cloud is clear")
	ok(f.density_at(Vector3(0, 1.5, 0)) > f.density_at(Vector3(5.5, 1.5, 0)), "denser at the heart than the edge")
	# walk a lane through it
	f.part_line(a, b, 1.6, 1.0)
	var lane: float = f.sight_mult(a, b)
	ok(lane > thick + 0.2, "a body pushed through opens a lane (%.2f -> %.2f)" % [thick, lane])
	# refills
	for i in 600:
		f.step(1.0 / 60.0)
	ok(f.sight_mult(a, b) < lane - 0.1, "the lane fills back in over time (%.2f)" % f.sight_mult(a, b))
	# a blast clears more than a bullet
	var g1 = SmokeField.make(Vector3.ZERO, 6.0, 24)
	var g2 = SmokeField.make(Vector3.ZERO, 6.0, 24)
	g1.part(Vector3(0, 1.5, 0), 2.0, 0.5)
	g2.part(Vector3(0, 1.5, 0), 10.0, 1.0)
	ok(g2.sight_mult(a, b) > g1.sight_mult(a, b) + 0.1 and g2.sight_mult(a, b) > 0.8, "a blast blows it nearly clear, a small part only dents it (%.2f vs %.2f)" % [g2.sight_mult(a, b), g1.sight_mult(a, b)])
	# wind drift
	var w = SmokeField.make(Vector3.ZERO, 6.0)
	for i in 120:
		w.step(1.0 / 60.0, Vector3(8, 0, 0))
	ok(w.center.x > 2.0 and absf(w.puffs[0].pos.x - w.center.x) < 8.0, "wind carries the cloud (%.1f m in 2 s)" % w.center.x)
	# fading
	var d = SmokeField.make(Vector3.ZERO, 6.0)
	d.step(0.0, Vector3.ZERO, 0.0)
	ok(d.sight_mult(a, b) == 1.0, "a spent cloud blocks nothing")
	# a cloud carved to nothing is thin
	var t = SmokeField.make(Vector3.ZERO, 6.0, 10)
	t.part(Vector3(0, 2, 0), 12.0, 1.0)
	ok(t.thin(), "a cloud cleared out reads as thin")
	print("smoke field: %d failed" % failed)
	quit(1 if failed > 0 else 0)
