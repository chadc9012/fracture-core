extends SceneTree
## look-dev probe: the apartment bed's top surface heights (bed.glb at the apartment's 1.15 m), sampled on a grid, so the
## opening's sleeper can lie on it (godot --headless --script tests/tools/_bed_probe.gd)
func _init() -> void:
	var node := (load("res://models/city/bed.glb") as PackedScene).instantiate() as Node3D
	root.add_child(node)
	var verts: Array = []
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		var m: Mesh = (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			for v in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w: Vector3 = xf * v
				verts.append(w)
				lo = lo.min(w)
				hi = hi.max(w)
	var size := hi - lo
	var sc := 1.15 / size.y
	print("size m ", size * sc)
	# top height per cell, bed-local metres, centred in x and z (as street_slice.prop places it)
	var nx := 9
	var nz := 14
	var grid := []
	for i in nz:
		grid.append([])
		for j in nx:
			grid[i].append(-1.0)
	for w: Vector3 in verts:
		var x := ((w.x - lo.x) / size.x)
		var z := ((w.z - lo.z) / size.z)
		var i := clampi(int(z * nz), 0, nz - 1)
		var j := clampi(int(x * nx), 0, nx - 1)
		grid[i][j] = maxf(grid[i][j], (w.y - lo.y) * sc)
	for i in nz:
		var row := "z %+.2f: " % ((float(i) + 0.5) / nz * size.z * sc - size.z * sc * 0.5)
		for j in nx:
			row += "%.2f " % grid[i][j]
		print(row)
	quit()
