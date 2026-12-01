extends SceneTree
## look-dev helper: the course's step count, meshes and lights per seed; with WORN=1, where its worn tops are
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
func _init():
	var n := Node3D.new()
	root.add_child(n)
	for sd in range(1, 9):
		var d: Dictionary = Sets.traverse(n, sd, "sand")
		print(sd, " steps ", d.steps, " meshes ", (d.root as Node).find_children("*", "MeshInstance3D", true, false).size(), " lights ", (d.root as Node).find_children("*", "OmniLight3D", true, false).size())
		if OS.get_environment("WORN") != "" and sd == 1:
			for k in d.main.size():
				var q: Dictionary = d.plats[d.main[k]]
				if q.has("notch") or (q.get("rubble", []) as Array).size() > 0:
					print("  main ", k, " ", q.c, q.h, " notch ", q.get("notch", ""), " rubble ", (q.get("rubble", []) as Array).size())
		(d.root as Node).free()
	quit()
