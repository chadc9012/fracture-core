extends Node3D
## look-dev: each captured clip (move_clips.gd) on the operator's body, a frame part-way through, saved as OUT_<clip>.png
const Player := preload("res://scripts/player/operator_player.gd")
const MoveClips := preload("res://scripts/character/move_clips.gd")
var op: Node3D
var cam: Camera3D

func _ready() -> void:
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(2.6, 1.1, 2.6)
	cam.look_at_from_position(cam.position, Vector3(0, 0.85, 0))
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
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	(floor.mesh as PlaneMesh).size = Vector2(8, 8)
	add_child(floor)
	op = Player.new()
	add_child(op)
	op.build()
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	op.parkour = true
	op.rig.rotation.y = 0.0
	_go()

func _go() -> void:
	for i in 10:
		await get_tree().process_frame
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/pose"
	var u := float(OS.get_environment("U")) if OS.has_environment("U") else 0.5
	op.rig.anim.play("idle")
	var names: Array = ["rest"] + MoveClips.CLIPS.keys()
	for n: String in names:
		if n == "rest":
			op._mocap_off(0.0)
		else:
			op.rig.action.mocap(n, MoveClips.clip(n, op.rig.skeleton), 0.0, 0.0, MoveClips.length_of(n) * u)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, n])
		print("shot ", n)
	get_tree().quit()
