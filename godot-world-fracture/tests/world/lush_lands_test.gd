extends SceneTree
## The green lands' look pass (owner, Jan 2 13:48 "Do what you can do", after a lush fantasy clip; against the Eldergrove
## key art), headless:   godot --headless --path godot-world-fracture --script res://tests/world/lush_lands_test.gd
## Eldergrove and Veridan stay in leaf (no calendar winter greying the meadow, no bare brown oaks); the green lands'
## fields are fuller and greener; wildflowers grow in drifts through the grass, the same drifts every visit, none in a
## plain land's field.
const Region := preload("res://scripts/region_3d.gd")
const Grass := preload("res://scripts/vfx/grass_field.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _field(lush: float, flowers: PackedColorArray) -> Node:
	var g = Grass.new()
	g.lush = lush
	g.flowers = flowers
	root.add_child(g)
	g.setup(func(_x, _z): return true, func(_x, _z): return 0.0, Color(0.2, 0.3, 0.1), Color(0.5, 0.6, 0.3))
	return g

func _initialize() -> void:
	for m in ["eldergrove", "veridan"]:
		ok(m in Region.EVERGREEN and m in Region.NO_WINTER, "%s stays in leaf all year (its board is high summer)" % m)
	ok(Region.LUSH.has("eldergrove") and float(Region.LUSH.eldergrove.lush) == 1.0 and (Region.LUSH.eldergrove.flowers as Array).size() >= 4, "Eldergrove: the fullest field, red, pink, white, blue and orange flowers")
	var plain := _field(0.0, PackedColorArray())
	var lush := _field(1.0, PackedColorArray([Color.RED, Color.PINK, Color.WHITE]))
	ok(lush.spacing < plain.spacing and lush.radius > plain.radius, "a lush field packs its clumps closer (%.2f vs %.2f m) and reaches further" % [lush.spacing, plain.spacing])
	ok(plain.flower_field == null and lush.flower_field != null, "flowers only where a land has them")
	var c := Vector3(500, 0, 500)
	plain._fill(c)
	lush._fill(c)
	ok(plain.flowers_drawn == 0 and lush.flowers_drawn > 50 and lush.flower_field.multimesh.instance_count == lush.flowers_drawn, "a field round the camera: %d wildflowers among %d clumps" % [lush.flowers_drawn, lush.multimesh.instance_count])
	ok(lush.multimesh.instance_count > plain.multimesh.instance_count, "and more grass than a plain land's (%d vs %d)" % [lush.multimesh.instance_count, plain.multimesh.instance_count])
	# the drifts: clustered, and the same every visit
	var inside := 0
	var pts: PackedVector3Array = lush.flower_points
	for o in pts:
		if Grass._drift(o.x - 0.11, o.z + 0.07) > 0.5:     # (a flower stands a hand off its clump)
			inside += 1
	ok(pts.size() == lush.flowers_drawn and inside == pts.size(), "every flower stands in a drift (%d of %d)" % [inside, pts.size()])
	var n1: int = lush.flowers_drawn
	lush._fill(c)
	ok(lush.flowers_drawn == n1, "the same drifts every visit")
	print("lush lands test: %d failed" % failed)
	quit(0 if failed == 0 else 1)
