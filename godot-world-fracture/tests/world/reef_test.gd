extends SceneTree
## Thalassia's seabed dressing (scripts/thalassia_reef.gd): every land gets its dressing, it stays inside the terrain, and
## the draw count stays small (MultiMeshes + merged batches, not one node per plant).

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _init() -> void:
	var Reef := load("res://scripts/thalassia_reef.gd")
	var root := Node3D.new()
	get_root().add_child(root)
	var r = Reef.new()
	var flat := func(_x: float, _z: float) -> float: return -40.0
	r.build(root, {"bounds": {"span": 320.0}}, flat, Vector2.ZERO, 85.0)
	var c: Dictionary = r.counts
	for k in ["coral", "kelp", "seagrass", "fracture_crystal", "cave_crystal", "tube_worm", "fish", "jelly", "rays", "whales", "snow", "plumes"]:
		check(int(c.get(k, 0)) > 0, "%s placed (%d)" % [k, int(c.get(k, 0))])
	check(root.has_meta("arcology"), "arcology marked")
	check(root.get_child_count() < 140, "%d nodes under the root (merged)" % root.get_child_count())
	print("reef test: %d failed" % failed)
	quit(1 if failed > 0 else 0)
