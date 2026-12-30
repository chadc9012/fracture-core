extends SceneTree
const C := preload("res://scripts/vfx/street_cables.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	ok(C.sag_at(0.0, 1.0) == 0.0 and C.sag_at(1.0, 1.0) == 0.0 and absf(C.sag_at(0.5, 1.0) - -1.0) < 0.001, "zero at the poles, the full sag mid-span")
	var m: ArrayMesh = C.mesh([[Vector3(0, 6, 0), Vector3(0, 6, 20)], [Vector3(-8, 7, 4), Vector3(8, 7, 4)]], 0.9)
	ok(m.get_surface_count() == 1 and m.get_faces().size() == 2 * C.SEGMENTS * 6, "two runs, %d verts" % m.get_faces().size())
	var bb := m.get_aabb()
	ok(bb.position.y < 6.2 and bb.end.y > 6.99, "the cable hangs below its poles (y %.2f..%.2f)" % [bb.position.y, bb.end.y])
	var cols: PackedColorArray = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var first := cols[0].r
	var maxr := 0.0
	for c in cols:
		maxr = maxf(maxr, c.r)
	ok(first < 0.01 and maxr > 0.95, "painted 0 at a pole and 1 mid-span, so the ends never sway")
	ok(C.material().shader != null, "the sway material builds")
	print("street cables: %d failed" % failed)
	quit(failed)
