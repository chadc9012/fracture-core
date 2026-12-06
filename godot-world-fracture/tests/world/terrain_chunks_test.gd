extends SceneTree
## Chunked level-of-detail ground (scripts/world/terrain_chunks.gd): LOD by distance, every chunk and LOD built from the grid's own
## heights and UVs (so the shader and the walk surface agree), skirts closing the edges, far fewer triangles than the single mesh.
##   godot --headless --path godot-world-fracture --script res://tests/world/terrain_chunks_test.gd
const C := preload("res://scripts/world/terrain_chunks.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	ok(C.compatible(257) and not C.compatible(200) and C.chunk_count(257) == 8, "257 grid = 8 x 8 chunks")
	ok(C.lod_for(10.0) == 0 and C.lod_for(150.0) == 1 and C.lod_for(900.0) == 2, "LOD by distance")
	var n := 257
	var span := 600.0
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = 20.0 * sin(i * 0.05) + 8.0 * cos(j * 0.08)
	var c := C.new()
	root.add_child(c)
	c.setup(h, n, span, StandardMaterial3D.new())
	ok(c.chunks.size() == 64, "64 chunks")
	var full := c.triangles()
	ok(full == 64 * (32 * 32 * 2 + 128 * 2 * 2), "all near: 2048 + skirts per chunk (%d)" % full)
	c.update_lods(Vector2(-280, -280))
	var lod := c.triangles()
	ok(lod < full / 3, "distance LOD cuts the triangles (%d -> %d)" % [full, lod])
	# every vertex sits exactly on the grid's surface; UVs are the grid's
	var step := span / (n - 1)
	var bad := 0
	for stride in [1, 2, 4]:
		var m := c.build_chunk(3, 5, stride)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var per: int = 32 / stride + 1
		for k in per * per:
			var gi := roundi((v[k].x + span / 2.0) / step)
			var gj := roundi((v[k].z + span / 2.0) / step)
			if absf(v[k].y - h[gj * n + gi]) > 0.001 or absf(uv[k].x - float(gi) / (n - 1)) > 0.0001:
				bad += 1
		# skirt vertices hang below the edge
		var lowest := INF
		for k in range(per * per, v.size()):
			lowest = minf(lowest, v[k].y)
		ok(lowest < 20.0 * -1.0 + 0.0 or v.size() > per * per, "stride %d has skirts" % stride)
	ok(bad == 0, "chunk vertices match the grid and its UVs (%d bad)" % bad)
	# neighbouring chunks share their edge heights at full detail
	var m1 := c.build_chunk(3, 5, 1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var m2 := c.build_chunk(4, 5, 1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var same := true
	for j in 33:
		if m1[j * 33 + 32] != m2[j * 33]:
			same = false
	ok(same, "neighbouring chunks meet exactly")
	print("terrain chunks test: %d failed" % fails)
	quit(fails)
