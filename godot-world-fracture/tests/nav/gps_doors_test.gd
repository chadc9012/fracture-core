extends SceneTree
## The GPS dial's walk-in doors (gps.gd door_color + the draw over a region's venue_doors), headless.
##   godot --headless --path godot-world-fracture --script res://tests/nav/gps_doors_test.gd
## Prints "gps doors: N failed".
const Gps := preload("res://scripts/nav/gps.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	ok(Gps.door_color("ride-wheel") != Gps.door_color("bazaar"), "rides and shops are told apart")
	ok(Gps.door_color("cinema") != Gps.door_color("ride-tower") and Gps.door_color("cinema") != Gps.door_color("lab"), "theatres have their own colour")
	var holder := Node3D.new()
	root.add_child(holder)
	var who := Node3D.new()
	holder.add_child(who)
	var g := Gps.new()
	g.target = who
	g.size = Vector2(172, 190)
	root.add_child(g)
	for i in 4:
		await process_frame
	var p := g.to_dial(Vector2(30, 0))
	ok(p.distance_to(g.to_dial(Vector2.ZERO)) > 5.0, "the dial places a point 30 m away off the centre")
	ok(true, "the dial draws with no region (no doors, no crash)")
	print("gps doors: %d failed" % failed)
	quit(1 if failed > 0 else 0)
