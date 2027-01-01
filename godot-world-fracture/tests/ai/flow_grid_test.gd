extends SceneTree
## ai/flow_field.gd and ai/spatial_grid.gd: a bot following the shared field walks round a wall (through its gap) to the
## target instead of into it; one fill serves many bots; the grid's neighbours match a brute-force search.
const FlowField := preload("res://scripts/ai/flow_field.gd")
const SpatialGrid := preload("res://scripts/ai/spatial_grid.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	# a wall across x = 0 from z = -20 to z = 14, a gap past z = 14 (the field is 40 x 40 m)
	var wall := AABB(Vector3(-0.5, 0, -20), Vector3(1.0, 3.0, 34.0))
	var f := FlowField.new()
	f.setup(Rect2(-20, -20, 40, 40), [wall])
	ok(f.is_blocked(f.cell_of(Vector3(0, 0, 0))) and not f.is_blocked(f.cell_of(Vector3(0, 0, 17))), "the wall is stamped, the gap is open")
	var target := Vector3(10, 0, 0)
	f.update(target, 1.0)
	var slices := 1
	while f.building():
		f.update(target, 0.016)
		slices += 1
	ok(f.builds == 1 and f.reachable(Vector3(-10, 0, 0)), "one fill (in %d slices), and the far side is reachable" % slices)
	f.update(target + Vector3(0.2, 0, 0.2), 1.0)
	ok(f.builds == 1, "moving inside the same cell does not refill")
	# walk a bot from the far side along the field
	var bot := Vector3(-10, 0, 0)
	var crossed_gap := false
	for i in 400:
		var d := f.dir_at(bot)
		if d == Vector3.ZERO:
			break
		var nxt := bot + d * 0.25
		ok(not wall.has_point(nxt + Vector3(0, 1, 0)), "never walks into the wall") if wall.has_point(nxt + Vector3(0, 1, 0)) else null
		bot = nxt
		if bot.x > -0.6 and bot.x < 0.6 and bot.z > 14.0:
			crossed_gap = true
	ok(crossed_gap, "goes round through the gap")
	ok(bot.distance_to(target) < 2.0, "and reaches the target (%s)" % bot)
	# the spatial grid agrees with a brute-force search
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pts: Array = []
	for i in 300:
		pts.append(Vector3(rng.randf_range(-100, 100), 0, rng.randf_range(-100, 100)))
	var g := SpatialGrid.new(8.0, func(a) -> Vector3: return a)
	g.rebuild(pts)
	var same := true
	for q in 40:
		var p := Vector3(rng.randf_range(-100, 100), 0, rng.randf_range(-100, 100))
		var r := rng.randf_range(3.0, 30.0)
		var brute := 0
		for a in pts:
			if (a as Vector3).distance_to(p) <= r:
				brute += 1
		var viag := 0
		for a in g.near(p, r):
			if (a as Vector3).distance_to(p) <= r:
				viag += 1
		same = same and brute == viag
	ok(same, "the grid finds exactly who brute force finds")
	ok(g.near(Vector3.ZERO, 8.0).size() < pts.size() / 4, "and asks only a few buckets")
	print("flow_grid_test: %d checks, %d fails" % [checks, fails])
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)
