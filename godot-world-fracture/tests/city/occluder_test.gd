extends SceneTree
## each avenue block gets an occluder box (street_slice.gd _occlude); the box is inset from the walls. "occluders: N failed"
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var Slice := load("res://scripts/city/street_slice.gd") as GDScript
	var s: Vector3 = Slice.occluder_size(Vector3(18.0, 30.0, 14.0))
	ok(s == Vector3(16.0, 27.0, 12.0), "inset 1 m from each wall, 90 percent of the height %s" % str(s))
	ok(Slice.occluder_size(Vector3(1, 1, 1)).x >= 1.0, "never collapses")
	_run.call_deferred()
func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await process_frame
	main._open_street(true, "nexus", true)
	for i in 30:
		await process_frame
	var n := 0
	for o in main.find_children("*", "OccluderInstance3D", true, false):
		n += 1
	ok(n >= 6, "the Nexus avenue has an occluder per block (%d)" % n)
	ok(main.street != null and main.street.occluders == n, "the slice counted the same")
	print("occluders: %d failed" % failed)
	quit(failed)
