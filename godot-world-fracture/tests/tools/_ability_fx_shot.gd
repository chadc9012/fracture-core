extends Node
## Look-dev (owner, Jan 1: "Abilities need to look more like destiny right now they look cheap"): vfx/ability_fx.gd's
## bursts side by side — solar, void, arc, frost — a super's `blast` in front, a grenade's `burst` behind, and a thrown
## `bolt` of each across the back, photographed at a few moments. OUT=<dir>. Run with --fixed-fps 30. Not a test.
const Fx := preload("res://scripts/vfx/ability_fx.gd")
const COLS := [Color(1.0, 0.56, 0.16), Color(0.72, 0.42, 1.0), Color(0.42, 0.88, 1.0), Color(0.45, 0.58, 1.0)]
func _ready() -> void:
	var w := Node3D.new()
	add_child(w)
	var env := Environment.new()
	env.set_meta("keep_look", true)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.6)
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 0.4
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.2, 0.21, 0.23)
	fm.roughness = 0.5
	fl.material_override = fm
	w.add_child(fl)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(0, 7.5, 17)
	cam.look_at(Vector3(0, 1.2, -1), Vector3.UP)
	cam.fov = 60
	cam.current = true
	for i in 10:
		await get_tree().process_frame
	for i in 4:
		var x := -10.5 + i * 7.0
		Fx.blast(w, Vector3(x, 0.95, 2.0), 4.0, COLS[i], Color(1, 1, 1), null, Callable())
		Fx.burst(w, Vector3(x, 0.3, -5.0), 2.5, COLS[i])
		Fx.bolt(w, Vector3(x - 2.5, 1.4, -9.0), Vector3(x + 2.5, 1.0, -9.0), COLS[i])
	Engine.time_scale = 1.0
	var at := 0
	for t in [2, 5, 9, 15, 24, 40]:
		while at < t:
			await get_tree().process_frame
			Engine.time_scale = 1.0
			at += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/fx_%02d.png" % [OS.get_environment("OUT"), t])
	get_tree().quit(0)
