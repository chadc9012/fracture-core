extends SceneTree
## painted_ground.gd: the paint rule (dirt along the edges, puddles only when wet) and the slab mesh. "painted ground: N failed"
const P := preload("res://scripts/world/painted_ground.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	var size := Vector2(7, 40)
	var edge: Color = P.paint_at(-3.5, 0.0, size, noise, false)
	var mid: Color = P.paint_at(0.0, 0.0, size, noise, false)
	ok(edge.r > 0.6 and mid.r < edge.r, "dirt builds up at the slab's edge (%.2f) over the middle (%.2f)" % [edge.r, mid.r])
	var any_pud := 0.0
	for i in 200:
		any_pud = maxf(any_pud, P.paint_at(randf_range(-3, 3), randf_range(-18, 18), size, noise, false).g)
	ok(any_pud == 0.0, "a dry slab never paints a puddle")
	var wet_max := 0.0
	for i in 600:
		wet_max = maxf(wet_max, P.paint_at(randf_range(-3, 3), randf_range(-18, 18), size, noise, true).g)
	ok(wet_max > 0.5, "a wet slab has puddles (max %.2f)" % wet_max)
	var m: ArrayMesh = P.slab(size, 0.0, 1.0, 5, true)
	ok(m.get_surface_count() == 1 and m.get_faces().size() == 7 * 40 * 6, "7 x 40 cells of 1 m, two triangles each (%d verts)" % m.get_faces().size())
	var arr := m.surface_get_arrays(0)
	ok(arr[Mesh.ARRAY_COLOR] != null and (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() == m.get_faces().size(), "every vertex is painted")
	var bb := m.get_aabb()
	ok(absf(bb.size.x - 7.0) < 0.01 and absf(bb.size.z - 40.0) < 0.01 and bb.size.y < 0.001, "flat, 7 m by 40 m")
	print("painted ground: %d failed" % failed)
	quit(failed)
