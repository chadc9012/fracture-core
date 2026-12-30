extends SceneTree
const L := preload("res://scripts/vfx/light_lod.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var k: Array = L.pick([50.0, 5.0, 30.0, 10.0, 80.0, 20.0], 3)
	ok(k == [false, true, false, true, false, true], "the 3 nearest keep a shadow %s" % str(k))
	ok(L.pick([], 4) == [] and L.pick([3.0], 4) == [true], "empty and short lists are fine")
	# hysteresis: a light that had a shadow at 12 m beats one without at 10 m (needs to be 4 m farther to lose it)
	var h: Array = L.pick([12.0, 10.0], 1, [true, false])
	ok(h == [true, false], "no flicker at the boundary %s" % str(h))
	var h2: Array = L.pick([20.0, 10.0], 1, [true, false])
	ok(h2 == [false, true], "…but a clearly nearer light takes over")
	var mgr: Node = L.new()
	root.add_child(mgr)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var ls: Array = []
	for i in 8:
		var s := SpotLight3D.new()
		s.shadow_enabled = true
		s.position = Vector3(0, 0, -5.0 * (i + 1))
		root.add_child(s)
		mgr.register(s)
		ls.append(s)
	await process_frame
	mgr.update_now()
	ok(mgr.shadowed == 4 and ls[0].shadow_enabled and ls[3].shadow_enabled and not ls[4].shadow_enabled and not ls[7].shadow_enabled, "8 headlights in a row: only the 4 nearest cast shadows (%d)" % mgr.shadowed)
	cam.position = Vector3(0, 0, -40)
	mgr.update_now()
	ok(ls[7].shadow_enabled and not ls[0].shadow_enabled, "the shadows follow the camera")
	print("light lod: %d failed" % failed)
	quit(failed)
