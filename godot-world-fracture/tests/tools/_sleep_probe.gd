extends SceneTree
## look-dev probe for the sleeper: the rig's blend shapes (eyelids?) and where its head / knees / feet land for a pose and
## a basis (godot --headless --script tests/tools/_sleep_probe.gd)
func _init() -> void:
	var Store := load("res://scripts/character/character_store.gd")
	var look: Dictionary = (Store.load_look() if Store.exists() else Store.default_look()).duplicate(true)
	look = load("res://scripts/character/wardrobe.gd").civ(look)
	var rig: Node3D = load("res://scripts/character/character_rig.gd").new()
	root.add_child(rig)
	rig.build(look)
	await process_frame
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m is ArrayMesh and (m as ArrayMesh).get_blend_shape_count() > 0:
			var names := []
			for i in (m as ArrayMesh).get_blend_shape_count():
				names.append((m as ArrayMesh).get_blend_shape_name(i))
			print("blend ", mi.name, " ", names.slice(0, 60))
	var Cin := load("res://scripts/mission/m01_cinema.gd")
	var sk: Skeleton3D = rig.action.get_parent()
	rig.action.manual = true
	if OS.get_environment("POSE") != "":
		rig.action.stance("sleep", Cin.get(OS.get_environment("POSE")))
	for k in 40:
		rig.action.apply(0.1)
	var b := Basis.IDENTITY
	if OS.get_environment("BASIS") == "side":
		b = Cin.SIDE_BASIS
	rig.basis = b
	for n in ["Head", "Hips", "RightUpLeg", "RightLeg", "RightFoot", "LeftLeg", "LeftFoot", "RightHand", "LeftHand", "Spine2"]:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).ends_with(n) and not sk.get_bone_name(i).ends_with("Top_End"):
				var w: Vector3 = rig.global_transform * (sk.global_transform.affine_inverse() * rig.global_transform).affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(i).origin)
				print("%-12s %s" % [n, (rig.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(i).origin)).snapped(Vector3.ONE * 0.01)])
				break
	quit()
