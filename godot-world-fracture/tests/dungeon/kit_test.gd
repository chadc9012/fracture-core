extends SceneTree
## dungeon_kit.bevel_box: every triangle has area, faces outward and winds clockwise seen from outside (Godot's front
## face); the surface comes to about the box's own area. Two bugs it guards: the x / z faces came out with no area (the
## blocks had no sides) and the faces wound the other way (the renderer drew the inside: black floors).
const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")

func _init() -> void:
	var ok := true
	for sz in [Vector3(2.2, 9.0, 2.2), Vector3(30, 1, 12), Vector3(0.7, 0.9, 40.0)]:
		var m: ArrayMesh = Kit.bevel_box(sz, 0.1)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bad := 0
		var area := 0.0
		for i in range(0, v.size(), 3):
			var c := (v[i + 1] - v[i]).cross(v[i + 2] - v[i])
			area += c.length() * 0.5
			if c.length() < 1e-6 or n[i].dot((v[i] + v[i + 1] + v[i + 2]) / 3.0) < 0.0 or c.dot(n[i]) > 0.0:
				bad += 1
		var box: float = 2.0 * (sz.x * sz.y + sz.y * sz.z + sz.x * sz.z)
		var good: bool = bad == 0 and area > box * 0.9 and area <= box
		ok = ok and good
		print(sz, ": ", good, "  bad tris %d, area %.1f of %.1f" % [bad, area, box])
	print("Dungeon kit: ", ok)
	quit(0 if ok else 1)
