extends SceneTree
## The planet's cube-sphere (scripts/world/cube_sphere.gd): unit-radius vertices, every triangle faces outwards, triangle sizes
## stay even from the face centres to the corners (a UV sphere's do not toward the poles), and the baked cube map loads as six faces.
##   godot --headless --path godot-world-fracture --script res://tests/world/cube_sphere_test.gd
const CS := preload("res://scripts/world/cube_sphere.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var m := CS.mesh(1.0, 16)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	ok(v.size() == 6 * 17 * 17 and idx.size() == 6 * 16 * 16 * 6, "6 faces of 16 x 16 cells")
	var unit := true
	for p in v:
		if absf(p.length() - 1.0) > 0.0001:
			unit = false
	ok(unit, "every vertex on the unit sphere")
	var out := 0
	var lo := INF
	var hi := 0.0
	for t in range(0, idx.size(), 3):
		var p0 := v[idx[t]]
		var n := (v[idx[t + 1]] - p0).cross(v[idx[t + 2]] - p0)
		if n.dot(p0) < 0.0:   # Godot's front face is clockwise: the cross product points inwards
			out += 1
		lo = minf(lo, n.length())
		hi = maxf(hi, n.length())
	ok(out == idx.size() / 3, "all triangles face outwards")
	ok(hi / lo < 2.2, "triangle areas even (largest / smallest = %.2f)" % (hi / lo))
	ok(CS.has_cube(), "the baked cube map is there")
	var cm := CS.cubemap()
	ok(cm != null and cm.get_layers() == 6 if cm else false, "cube map has six faces")
	print("cube sphere test: %d failed" % fails)
	quit(fails)
