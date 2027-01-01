extends SceneTree
## The leaf-card impostors are trimmed to their silhouette (tools/tight_cards.py, Jan 1 2027): each loads, is a few
## dozen triangles rather than 8, stays inside the tree's size.
##   godot --headless --script res://tests/world/tree_cards_test.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)
func _initialize() -> void:
	for kind in ["conifer", "broadleaf", "birch"]:
		var mesh := load("res://models/foliage/%s-cards.glb" % kind) as PackedScene
		check(mesh != null, kind + " cards load")
		if mesh == null:
			continue
		var n: Node3D = mesh.instantiate()
		var mi := n.find_children("*", "MeshInstance3D", true, false)
		check(not mi.is_empty(), kind + " has a mesh")
		var tris := 0
		var box := AABB()
		for m: MeshInstance3D in mi:
			var arr := m.mesh.surface_get_arrays(0)
			tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			box = box.merge(m.mesh.get_aabb()) if box.size != Vector3.ZERO else m.mesh.get_aabb()
		check(tris > 40 and tris < 200, "%s cards: %d triangles (trimmed strips, not 8)" % [kind, tris])
		check(box.size.y > 5.0 and box.size.x < 20.0, "%s cards size %s" % [kind, box.size])
		n.free()
	print("Tree cards test: ", fails == 0, " (", fails, " fails)")
	quit(1 if fails else 0)
