extends SceneTree
## look-dev probe: each whole-character model's clips and height
func _init() -> void:
	for f in DirAccess.get_files_at("res://models/characters"):
		if not f.ends_with(".glb"):
			continue
		var r: Node3D = load("res://models/characters/" + f).instantiate()
		var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0] if r.find_children("*", "AnimationPlayer", true, false).size() else null
		var sk = r.find_children("*", "Skeleton3D", true, false)
		print(f, " clips ", ap.get_animation_list() if ap else [], " bones ", (sk[0] as Skeleton3D).get_bone_count() if sk.size() else 0)
		r.free()
	quit()
