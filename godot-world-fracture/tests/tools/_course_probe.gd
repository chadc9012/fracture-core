extends SceneTree
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
func _init():
	var n := Node3D.new()
	root.add_child(n)
	for sd in range(1, 9):
		var d: Dictionary = Sets.traverse(n, sd, "sand")
		for i in d.plats.size():
			var q: Dictionary = d.plats[i]
			var top := AABB(Vector3(q.c.x - q.h.x, q.c.y + 0.05, q.c.z - q.h.y), Vector3(q.h.x * 2, 1.7, q.h.y * 2))
			for b in d.boxes:
				if top.intersects(b) and b.size.y > 1.2:
					print(sd, " plat ", i, " ", q.get("seg", q.path), " ", q.c, q.h, " hit ", b)
		(d.root as Node).free()
	quit()
