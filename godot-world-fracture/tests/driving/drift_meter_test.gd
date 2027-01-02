extends SceneTree
## Free driving's drift counter (driving/drift_meter.gd): a slide scores, the multiplier climbs while the chain holds,
## a clean end banks after the grace second, a hit loses the chain, cornering does not count, a race hides it, and the
## HUD shows the count, the multiplier and the grace bar.
##   godot --headless --path godot-world-fracture --script res://tests/driving/drift_meter_test.gd
const DriftMeter := preload("res://scripts/driving/drift_meter.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _initialize() -> void:
	var r := DriftMeter.Rules.new()
	var dt := 1.0 / 30.0
	for i in 30:
		r.step(dt, deg_to_rad(8.0), 20.0, 0)
	ok(r.pts == 0.0, "8° at speed is cornering, not a drift")
	for i in 30:
		r.step(dt, deg_to_rad(35.0), 4.0, 0)
	ok(r.pts == 0.0, "sideways at walking pace scores nothing")
	# a 3-second slide at 35° and 20 m/s
	for i in 90:
		r.step(dt, deg_to_rad(35.0), 20.0, 0)
	ok(r.pts > 1000.0, "a 3 s slide scores (%d)" % int(r.pts))
	ok(absf(r.multiplier() - 2.5) < 0.05, "the multiplier has climbed to ×2.5 after 3 s (×%.2f)" % r.multiplier())
	ok(r.grace_left() == 1.0, "the grace bar is full while sliding")
	var chain := r.pts
	var what := ""
	for i in 15:
		what = r.step(dt, 0.0, 20.0, 0)
	ok(what == "" and r.pts == chain and r.grace_left() < 0.6, "half a second straight: the chain waits, the bar drains")
	for i in 20:
		var w := r.step(dt, 0.0, 20.0, 0)
		if w != "":
			what = w
	ok(what == "banked" and is_equal_approx(r.total, chain) and is_equal_approx(r.best, chain) and r.pts == 0.0, "after the grace second it banks (%d)" % int(r.total))
	# a slide that ends in a hit
	for i in 60:
		r.step(dt, deg_to_rad(40.0), 18.0, 0)
	ok(r.step(dt, deg_to_rad(40.0), 18.0, 1) == "lost" and r.pts == 0.0 and is_equal_approx(r.total, chain), "a hit loses the chain; the bank keeps what was banked")
	ok(r.multiplier() == 1.0, "and the multiplier starts again")
	ok(DriftMeter._commas(1559) == "1,559" and DriftMeter._commas(1234567) == "1,234,567" and DriftMeter._commas(12) == "12", "the count reads with commas")
	# the HUD
	var m := DriftMeter.new()
	root.add_child(m)
	await process_frame
	for i in 60:
		m.drive(dt, deg_to_rad(35.0), 20.0, 0, true)
	ok(m.visible and m._score.text != "" and m._mult.text.begins_with("×"), "sliding: the counter shows the count (%s) and the multiplier (%s)" % [m._score.text, m._mult.text])
	for i in 40:
		m.drive(dt, 0.0, 20.0, 0, true)
	ok(m._flash.visible and m._flash.text.begins_with("+"), "banked: the points fly up (%s)" % m._flash.text)
	for i in 80:
		m.drive(dt, 0.0, 20.0, 0, true)
	ok(not m.visible, "then it clears")
	for i in 30:
		m.drive(dt, deg_to_rad(35.0), 20.0, 3, false)
	ok(not m.visible and m.rules.pts == 0.0, "in a race (or off the road's free drive) it is hidden and scores nothing")
	m.drive(dt, deg_to_rad(35.0), 20.0, 3, true)
	ok(m.rules.hits_seen == 3 and m.rules.pts > 0.0, "back in free drive, old hits do not cost the new chain")
	print("drift meter: %s" % ("true" if failed == 0 else "false (%d)" % failed))
	quit(1 if failed else 0)
