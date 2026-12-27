extends Node3D
## look-dev: the player operator up close (front, three-quarter, face) under a daylight sky — OUT_<view>.png. LOOK=hero
## for the armoured hero suit; HAIR=<style id> for a hairstyle; GALE=1 a gale blowing from the left (the hair's wind)
const _CS := preload("res://scripts/character/character_store.gd")
const Player := preload("res://scripts/player/operator_player.gd")
var op: Node3D
var cam: Camera3D

func _ready() -> void:
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 40
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.shadow_enabled = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	(floor.mesh as PlaneMesh).size = Vector2(20, 20)
	add_child(floor)
	op = Player.new()
	add_child(op)
	var look: Dictionary = preload("res://scripts/character/character_store.gd").default_look()
	if OS.get_environment("LOOK") == "hero":
		look.hero = true
		look.frame = "goliath"
	if OS.has_environment("HAIR"):
		look.hair = OS.get_environment("HAIR")
	op.build(look)
	op.parkour = true
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	_go()

func _go() -> void:
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/op"
	for i in 30:
		op.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false, false, false)
		if OS.get_environment("GALE") == "1":
			RenderingServer.global_shader_parameter_set("wind", Vector4(1.0, 0.0, 1.0, 1.0))
		else:
			RenderingServer.global_shader_parameter_set("wind", Vector4(1.0, 0.0, 0.0, 0.0))
		await get_tree().process_frame
	var views := { "front": [Vector3(0, 1.0, 3.4), Vector3(0, 0.95, 0)], "three": [Vector3(2.2, 1.3, 2.4), Vector3(0, 0.95, 0)],
		"face": [Vector3(0.25, 1.68, 0.75), Vector3(0, 1.62, 0)] }
	for v in views:
		cam.look_at_from_position(views[v][0], views[v][1])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, v])
	get_tree().quit()
