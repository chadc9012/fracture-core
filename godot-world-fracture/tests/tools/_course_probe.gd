extends SceneTree
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
func _init():
	var n := Node3D.new()
	root.add_child(n)
	for sd in range(1, 9):
		var d: Dictionary = Sets.traverse(n, sd, "sand")
		print(sd, " steps ", d.steps, " meshes ", (d.root as Node).find_children("*", "MeshInstance3D", true, false).size(), " lights ", (d.root as Node).find_children("*", "OmniLight3D", true, false).size())
		(d.root as Node).free()
	quit()
