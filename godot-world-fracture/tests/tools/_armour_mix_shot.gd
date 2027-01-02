extends SceneTree
## look-dev: Destiny-style modular armour (character/armour_parts.gd) — four operators side by side, each slot from a
## different set, with and without helmets. OUT=<file.png>
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x900 --script res://tests/tools/_armour_mix_shot.gd
const Rig := preload("res://scripts/character/character_rig.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const MIXES := [
	["male", { "chest": "frostveil-knight", "gauntlets": "neon-ghost", "legs": "frostveil-knight", "helmet": "frostveil-knight" }],
	["female", { "chest": "neon-tactical", "gauntlets": "cinder-vanguard", "legs": "desert-viper", "helmet": "nexus-enforcer" }],
	["male", { "chest": "crimson-ronin", "gauntlets": "void-serpent", "legs": "ghost-recon", "helmet": "" }],
	["female", { "chest": "verdant-warden", "gauntlets": "verdant-warden", "legs": "wasteland-ranger", "helmet": "ghost-recon" }],
]

func _initialize() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 34
	cam.look_at_from_position(Vector3(0, 1.15, 6.2), Vector3(0, 0.95, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.44, 0.5)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	(floor.mesh as PlaneMesh).size = Vector2(20, 20)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.22, 0.23, 0.26)
	floor.material_override = fm
	root.add_child(floor)
	for i in MIXES.size():
		var look := Store.default_look()
		var parts: Dictionary = MIXES[i][1]
		look.merge({ "body": MIXES[i][0], "civ": false, "hero": false, "armour_set": parts.chest, "armour_parts": parts }, true)
		look.head = Catalog.default_head(String(look.frame), String(MIXES[i][0]))
		if MIXES[i][0] == "female":
			look.beard = "clean"
		var r := Rig.new()
		root.add_child(r)
		r.build(look)
		r.position = Vector3(-2.4 + i * 1.6, 0, 0)
		r.rotation.y = deg_to_rad(12 - i * 8)
	for f in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/armour_mix.png")
	quit()
