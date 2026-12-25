extends SceneTree
## The Meshy armour bodies (owner, Nov 28: "i want more weapons and armor"): every set that has one
## (models/operators/bodies/real-armour-<set>-<body>.glb) builds as a real body for both builds in a fight, with the
## skeleton, idle / walk / run and the face on, and a set without one keeps the frame's body.
##   godot --headless --script res://tests/character/armour_bodies_test.gd
## With SHOT=<dir> (and a display, gl_compatibility) it also saves a front shot of each, for a look.

const Rig := preload("res://scripts/character/character_rig.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const SETS := ["nexus-enforcer", "neon-ghost", "obsidian-titan", "crimson-ronin", "verdant-warden", "frostwrought-aegis", "cinder-vanguard", "desert-viper", "void-serpent", "titan-bulwark", "ghost-recon", "solar-sentinel", "wasteland-ranger", "frostveil-knight", "neon-tactical"]

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func _initialize() -> void:
	var shot := OS.get_environment("SHOT")
	var only := OS.get_environment("ONLY")
	for set_id: String in SETS:
		if only != "" and set_id != only:
			continue
		for body: String in ["male", "female"]:
			var path := Catalog.armour_body(set_id, body)
			check(path != "", set_id + " " + body + " has a body")
			if path == "":
				continue
			var look := Store.default_look()
			look.merge({ "body": body, "civ": false, "armour_set": set_id, "hero": false }, true)
			look.head = Catalog.default_head(String(look.frame), body)
			if body == "female":
				look.beard = "clean"
			check(Catalog.body_path("goliath", body, false, set_id) == path, set_id + " " + body + " picked")
			var r := Rig.new()
			root.add_child(r)
			r.build(look)
			check(r.real_body, set_id + " " + body + " is a real body")
			check(r.skeleton != null, set_id + " " + body + " skeleton")
			check(r.anim != null and r.anim.has_animation("idle") and r.anim.has_animation("walk") and r.anim.has_animation("run"), set_id + " " + body + " clips")
			check(r.head_point.y > 1.3 and r.head_point.y < 2.1, set_id + " " + body + " head height %.2f" % r.head_point.y)
			if Catalog.armour_covers_skin(set_id, path):
				# covered hands: no skin tint over the armour (it turned Desert Viper's fatigues pink)
				var tinted := false
				for mi: MeshInstance3D in r.skeleton.find_children("*", "MeshInstance3D", true, false):
					# the owner's armour shader (operator_armor_compat.gdshader) is a ShaderMaterial too: tinted means the skin match
					# is on — the old skin shader, or the armour shader's `tone_skin`
					var om := mi.get_surface_override_material(0) if mi.name != "Head" and mi.mesh and mi.get_surface_override_material_count() > 0 else null
					if om is ShaderMaterial and (not String((om as ShaderMaterial).shader.resource_path).ends_with("operator_armor_compat.gdshader") or (om as ShaderMaterial).get_shader_parameter("tone_skin") == true):
						tinted = true
				check(not tinted, set_id + " " + body + " keeps its own colours")
			if shot != "":
				await _shot(r, shot + "/" + set_id + "-" + body + ".png")
			r.free()
	check(Catalog.armour_body("no-such-set", "male") == "", "a set without a body has none")
	check(Catalog.armour_body("nexus-enforcer", "robot") == "", "no armour body for the robot")
	print("Armour bodies test: ", fails == 0, " (", fails, " fails)")
	quit(0 if fails == 0 else 1)

func _shot(r: Node3D, file: String) -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	# CLOSE=1: a close look at the face and neck
	if OS.get_environment("CLOSE") == "1":
		var hp: Vector3 = r.head_point
		cam.look_at_from_position(hp + Vector3(0.25, -0.05, 0.75), hp - Vector3(0, 0.08, 0))
	else:
		cam.look_at_from_position(Vector3(0.6, 1.2, 2.6), Vector3(0, 0.95, 0))
	cam.current = true
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-40, 30, 0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.58, 0.62)
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	for i in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(file)
	cam.free()
	sun.free()
	env.free()
