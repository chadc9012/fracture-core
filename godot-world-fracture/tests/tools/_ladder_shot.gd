extends Node3D
## look-dev: the operator on a ladder (owner, Dec 29) — climbing (OUT_climb.png) and sliding down (OUT_slide.png)
const Player := preload("res://scripts/player/operator_player.gd")
const Ladder := preload("res://scripts/world/ladder.gd")
var op: Node3D
var cam: Camera3D

func _ready() -> void:
	cam = Camera3D.new(); add_child(cam); cam.fov = 50
	var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation_degrees = Vector3(-38, 35, 0); sun.shadow_enabled = true
	var env := WorldEnvironment.new(); var e := Environment.new(); var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new()
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.environment = e; add_child(env)
	var floor := MeshInstance3D.new(); floor.mesh = PlaneMesh.new(); (floor.mesh as PlaneMesh).size = Vector2(30, 30); add_child(floor)
	var wall := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4, 6, 4); wall.mesh = bm; wall.position = Vector3(0, 3, -6); add_child(wall)
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.55, 0.5, 0.45); wall.material_override = wm
	var lad := Ladder.new(); lad.height = 6.0; lad.position = Vector3(0, 0, -3.97); add_child(lad)
	op = Player.new(); add_child(op)
	op.build(preload("res://scripts/character/character_store.gd").default_look())
	op.parkour = true
	op.obstacles = [AABB(Vector3(-2, 0, -8), Vector3(4, 6, 4))] as Array[AABB]
	op.bounds = Rect2(-100, -100, 200, 200)
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	op.cam_yaw = 0.0
	op.position = Vector3(0, 0, -2.0)
	_go()

func _shot(name: String) -> void:
	cam.look_at_from_position(op.position + Vector3(2.6, 1.2, 2.2), op.position + Vector3(0, 0.9, -0.2))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), name])

func _go() -> void:
	for i in 100:
		op.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, false)
		await get_tree().process_frame
	await _shot("climb")
	for i in 30:
		op.step(1.0 / 60.0, Vector2(0, 1), Vector2.ZERO, false, false)
		await get_tree().process_frame
	for i in 10:
		op.step(1.0 / 60.0, Vector2(0, -1), Vector2.ZERO, false, false, true)
		await get_tree().process_frame
	await _shot("slide")
	get_tree().quit()
