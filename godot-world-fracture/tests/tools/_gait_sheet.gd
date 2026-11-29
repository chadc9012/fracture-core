extends Node
## look-dev: a body walking / running on the spot, OUT_<pace>_<n>.png at even points through the stride, seen from the
## front (or the side, VIEW=side): OUT=dir/prefix LOOK=frame:body[:outfit] [PACES=walk,run,sprint]
const Store := preload("res://scripts/character/character_store.gd")
const Player := preload("res://scripts/player/operator_player.gd")
func _ready() -> void:
	var w := Node3D.new()
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.36, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.85)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env; w.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 20, 0); sun.light_energy = 1.3; w.add_child(sun)
	var e := (OS.get_environment("LOOK") if OS.has_environment("LOOK") else "goliath:male:street-hoodie").split(":")
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 40
	for pace in (OS.get_environment("PACES") if OS.has_environment("PACES") else "walk,run,sprint").split(","):
		var m: Node3D = Player.new()
		w.add_child(m)
		m.civilian = true
		m.build(Store.clean({"frame": e[0], "body": e[1], "outfit": e[2] if e.size() > 2 else ""}))
		m.cam_yaw = 0.0
		var ap: AnimationPlayer = m.rig.anim
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var mag := 0.55 if pace == "walk" else 1.0
		var dt := 1.0 / 60.0
		var shots := 0
		for k in 200:
			m.step(dt, Vector2(0, -mag), Vector2.ZERO, false, pace == "sprint")
			ap.advance(dt)
			var at: Vector3 = m.position
			if OS.get_environment("VIEW") == "side":
				cam.position = at + Vector3(3.2, 1.0, 0); cam.look_at(at + Vector3(0, 0.95, 0))
			else:
				cam.position = at + Vector3(0, 1.1, -3.4); cam.look_at(at + Vector3(0, 0.95, 0))
			await get_tree().process_frame
			if k >= 120 and (k - 120) % 8 == 0 and shots < 6:
				get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [OS.get_environment("OUT"), pace, shots])
				shots += 1
		m.queue_free()
	get_tree().quit()
