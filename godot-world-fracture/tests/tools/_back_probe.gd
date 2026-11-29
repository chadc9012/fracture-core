extends SceneTree
## look-dev probe: where the civ body's back is in the head's space (for hair that lies on it): BODY=female FRAME=nyx
const Store := preload("res://scripts/character/character_store.gd")
const Player := preload("res://scripts/player/operator_player.gd")
func _init() -> void:
	var m: Node3D = Player.new()
	root.add_child(m)
	m.build(Store.clean({"frame": OS.get_environment("FRAME"), "body": OS.get_environment("BODY"), "outfit": "street-hoodie"}))
	await process_frame
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var hb := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Head"):
			hb = i
	var H := sk.global_transform * sk.get_bone_global_rest(hb)
	# hair is built in head space scaled by `unit` (character_rig): undo the head bone's own scale
	H = H.orthonormalized()
	print("head rest up ", H.basis.y.snapped(Vector3.ONE * 0.01), " fwd ", H.basis.z.snapped(Vector3.ONE * 0.01))
	for k in 30:
		m.step(0.05, Vector2.ZERO, Vector2.ZERO, false, false)
		await process_frame
	var P := (sk.global_transform * sk.get_bone_global_pose(hb)).orthonormalized()
	print("head idle up ", P.basis.y.snapped(Vector3.ONE * 0.01), " fwd ", P.basis.z.snapped(Vector3.ONE * 0.01))
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Piece_") or mi.name in ["Head", "Neck"]:
			continue
		var vs: PackedVector3Array = (mi as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for band in [[-0.05, 0.0], [-0.12, -0.05], [-0.2, -0.12], [-0.3, -0.2], [-0.4, -0.3]]:
			var lo := INF; var hi := -INF; var wx := 0.0
			for v in vs:
				var p := H.affine_inverse() * ((mi as Node3D).global_transform * v)
				if p.y > band[0] and p.y < band[1]:
					if absf(p.x) < 0.04:
						lo = minf(lo, p.z); hi = maxf(hi, p.z)
					wx = maxf(wx, absf(p.x))
			print(mi.name, " y", band, " back z ", snappedf(lo, 0.001), " front z ", snappedf(hi, 0.001), " half width ", snappedf(wx, 0.001))
	quit()
