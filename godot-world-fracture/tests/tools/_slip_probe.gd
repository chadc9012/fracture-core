extends SceneTree
## look-dev probe: foot slip while moving — the planted (lower) foot's world speed, median over a few strides, at each
## pace (m/s; 0 is planted). LOOKS=frame:body,…
const Store := preload("res://scripts/character/character_store.gd")
const Player := preload("res://scripts/player/operator_player.gd")
func _init() -> void:
	var looks := (OS.get_environment("LOOKS") if OS.has_environment("LOOKS") else "goliath:male,nyx:female").split(",")
	for l in looks:
		var e := l.split(":")
		var out := "%s %s:" % [e[0], e[1]]
		for pace in [[0.59, false, "stroll"], [0.55, false, "walk"], [1.0, false, "run"], [1.0, true, "sprint"]]:
			var m: Node3D = Player.new()
			root.add_child(m)
			m.civilian = true
			m.build(Store.clean({"frame": e[0], "body": e[1], "outfit": "street-hoodie"}))
			m.cam_yaw = 0.0
			await process_frame
			var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var feet := []
			for i in sk.get_bone_count():
				var n := String(sk.get_bone_name(i))
				if n.ends_with("LeftFoot") or n.ends_with("RightFoot"):
					feet.append(i)
			var mag: float = pace[0]
			if pace[2] == "stroll":
				mag = 1.35 / Player.WALK
			var slips: Array[float] = []
			var track := {}
			var dt := 1.0 / 60.0
			var ap: AnimationPlayer = m.rig.anim
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL   # the clip advances with the body's dt
			var v := 0.0
			for k in 240:
				m.step(dt, Vector2(0, -mag), Vector2.ZERO, false, pace[1])
				ap.advance(dt)
				sk.force_update_all_bone_transforms()
				if k > 90:
					for f in feet:
						if not track.has(f):
							track[f] = []
						track[f].append(sk.global_transform * sk.get_bone_global_pose(f).origin)
				v = Vector2(m.velocity.x, m.velocity.z).length()
			# a foot is down within 2 cm of its lowest: its speed over the ground then is the slip
			for f in feet:
				var ps: Array = track[f]
				var lo := INF
				for p: Vector3 in ps:
					lo = minf(lo, p.y)
				for k in range(1, ps.size()):
					if ps[k].y < lo + 0.02 and ps[k - 1].y < lo + 0.02:
						slips.append(Vector2(ps[k].x - ps[k - 1].x, ps[k].z - ps[k - 1].z).length() / dt)
			slips.sort()
			out += "  %s %.1f m/s slip %.2f" % [pace[2], v, slips[slips.size() / 2]]
			m.queue_free()
			await process_frame
		print(out)
	quit()
