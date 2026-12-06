extends Node3D
## look-dev: the captured locomotion on the operator's body — a side view after 1.2 s of each gait, saved as OUT_<gait>.png
const Player := preload("res://scripts/player/operator_player.gd")
var op: Node3D
var cam: Camera3D

func _ready() -> void:
	cam = Camera3D.new()
	add_child(cam)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation_degrees = Vector3(-45, 30, 0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.58, 0.62)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	op = Player.new()
	add_child(op)
	op.build()
	op.parkour = true
	op.bounds = Rect2(-500, -500, 1000, 1000)
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	op.cam_yaw = 0.0
	op.armed_pose = OS.get_environment("ARMED") == "1"
	_go()

func _go() -> void:
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/loco"
	var gaits := [["idle", Vector2.ZERO, false], ["walk", Vector2(0, 0.45), false], ["run", Vector2(0, 1), false],
		["sprint", Vector2(0, 1), true], ["strafe", Vector2(1, 0), false], ["back", Vector2(0, -0.45), false]]
	for g in gaits:
		for i in 72:
			op.step(1.0 / 60.0, g[1], Vector2.ZERO, false, g[2], false)
			await get_tree().process_frame
		var at: Vector3 = op.global_position
		cam.look_at_from_position(at + Vector3(2.4, 1.0, 0.6), at + Vector3(0, 0.9, 0))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, g[0]])
		print("shot ", g[0])
	get_tree().quit()
