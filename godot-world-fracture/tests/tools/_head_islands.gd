extends SceneTree
## look-dev probe: the scanned head's triangle islands after _trim_collar (HEAD=<catalog head id>)
const Rig := preload("res://scripts/character/character_rig.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
func _init() -> void:
	var id := OS.get_environment("HEAD")
	var hs: PackedScene = load(Catalog.head_path(id))
	var hroot: Node3D = hs.instantiate()
	var hsk: Skeleton3D = hroot.find_children("*", "Skeleton3D", true, false)[0]
	var src: MeshInstance3D = hroot.find_children("*", "MeshInstance3D", true, false)[0]
	var hi := Rig._bone(hsk, "Head")
	var ti := Rig._bone(hsk, "HeadTop_End")
	var hr := hsk.get_bone_global_rest(hi)
	var unit := hsk.get_bone_global_rest(ti).origin.distance_to(hr.origin) / 0.18
	for s in src.mesh.get_surface_count():
		var arr := src.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c := PackedFloat32Array(); c.resize(vs.size() * 4)
		for k in vs.size():
			var p := (vs[k] - hr.origin) / unit
			c[k*4] = p.x; c[k*4+1] = p.y; c[k*4+2] = p.z
		Rig._trim_collar(arr, c, src.mesh.surface_get_material(s))
		var isl: Array = Rig._islands(arr[Mesh.ARRAY_INDEX], vs)
		print("surface ", s, " tris ", arr[Mesh.ARRAY_INDEX].size() / 3, " islands ", isl.size())
		for i in isl:
			var lo := Vector3(INF, INF, INF); var hi2 := -lo
			for t in i:
				for a in 3:
					var k: int = arr[Mesh.ARRAY_INDEX][t * 3 + a]
					var p := Vector3(c[k*4], c[k*4+1], c[k*4+2])
					lo = lo.min(p); hi2 = hi2.max(p)
			if i.size() < 400:
				print("  ", i.size(), " lo ", lo.snapped(Vector3.ONE*0.001), " hi ", hi2.snapped(Vector3.ONE*0.001))
			else:
				print("  BIG ", i.size())
	quit()
