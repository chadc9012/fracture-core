extends Node3D
## look-dev for the movement feel pass (Dec 26): the operator on a plain lit ground with the real chase camera, stepped
## at a fixed 60 fps through a walk, a run, a sprint, a hard turn, a stop, a jump and a landing, a still saved at each
## moment (env OUT = a folder). Not a test. Light enough to render on the cloud machine.
const Player := preload("res://scripts/player/operator_player.gd")
const DT := 1.0 / 60.0
var op: Node3D
var cam: Camera3D
var out := ""
var n := 0

func _ready() -> void:
	out = OS.get_environment("OUT")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.74, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.46, 0.44)
	g.material_override = gm
	add_child(g)
	# a grid of lines on the ground so the motion reads against it
	for i in range(-40, 41, 4):
		for axis in 2:
			var l := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.05, 0.01, 160) if axis == 0 else Vector3(160, 0.01, 0.05)
			l.mesh = bm
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.3, 0.31, 0.3)
			l.material_override = lm
			l.position = Vector3(i, 0.005, 0) if axis == 0 else Vector3(0, 0.005, i)
			add_child(l)
	op = Player.new()
	add_child(op)
	op.parkour = true
	op.civilian = OS.get_environment("ARMED") == ""
	op.bounds = Rect2(-150, -150, 300, 300)
	op.build()
	cam = Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.current = true
	op.attach_camera(cam)
	op.cam_yaw = 0.0
	op.heading = PI
	_run()

func _go(frames: int, move: Vector2, sprint := false, jump := false, look := Vector2.ZERO) -> void:
	for i in frames:
		op.step(DT, move, look, jump and i == 0, sprint)
		await get_tree().process_frame

func _shot(name: String) -> void:
	print("%s cam %.2f m from the feet, fov %.1f, speed %.1f" % [name, cam.position.distance_to(op.position + Vector3(0, 1.55, 0)), cam.fov, Vector2(op.velocity.x, op.velocity.z).length()])
	if out == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d-%s.png" % [out, n, name])
	n += 1

func _run() -> void:
	for i in 20:
		await get_tree().process_frame
	await _shot("stand")
	await _go(12, Vector2(0, 0.45))
	await _shot("walk-start")
	await _go(40, Vector2(0, 0.45))
	await _shot("walk")
	await _go(30, Vector2(0, 1))
	await _shot("run")
	await _go(9, Vector2(0, 1))
	await _shot("run-b")
	await _go(40, Vector2(0, 1), true)
	await _shot("sprint")
	await _go(10, Vector2(0, 1), true, false, Vector2(-30, 0))
	await _shot("sprint-turn")
	await _go(12, Vector2(0, 1), true)
	await _shot("sprint-turn-b")
	await _go(8, Vector2.ZERO)
	await _shot("stopping")
	await _go(30, Vector2.ZERO)
	await _shot("stopped")
	await _go(30, Vector2(0, 1))
	await _go(6, Vector2(0, 1), false, true)
	await _shot("jump-up")
	await _go(12, Vector2(0, 1))
	await _shot("jump-apex")
	await _go(14, Vector2(0, 1))
	await _shot("landing")
	await _go(20, Vector2(1, 0))
	await _shot("cut-right")
	get_tree().quit()
