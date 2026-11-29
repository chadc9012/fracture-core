extends SceneTree
## look-dev: FILES (comma list of res:// glbs) side by side in a studio, shot to OUT (a png). SPACING metres apart.
func _init() -> void:
	var files := OS.get_environment("FILES").split(",")
	var out := OS.get_environment("OUT")
	var sp := float(OS.get_environment("SPACING")) if OS.get_environment("SPACING") != "" else 6.0
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 35, 0); sun.light_energy = 1.6; root.add_child(sun)
	var x := -sp * (files.size() - 1) * 0.5
	for f in files:
		var n := (load(f) as PackedScene).instantiate() as Node3D
		root.add_child(n)
		n.position.x = x
		n.rotation.y = deg_to_rad(float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else -35.0)
		if OS.get_environment("VINYL") != "":
			# garage look-dev: the vinyl in the decal colour (and the paint left as the model has it)
			load("res://scripts/garage/garage_kit.gd").apply(n, { "vinyl": OS.get_environment("VINYL") }, "#808080", { "decal_color": OS.get_environment("VCOL") if OS.get_environment("VCOL") != "" else "#e8eaec" })
		x += sp
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	var w := sp * files.size()
	cam.position = Vector3(0, w * 0.12, w * 0.6)
	cam.look_at(Vector3(0, sp * 0.12, 0))
	cam.current = true
	for i in 20:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	quit()
