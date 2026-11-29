extends Node3D
## repro: the operator's body plays every mocap clip under the real renderer (a crash only showed with rendering on)
const Player := preload("res://scripts/player/operator_player.gd")
const MoveClips := preload("res://scripts/character/move_clips.gd")
var op: Node3D

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.4, 4)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation_degrees = Vector3(-50, 30, 0)
	op = Player.new()
	add_child(op)
	op.build()
	op.ground_at = func(_x: float, _z: float) -> float: return 0.0
	op.obstacles = [] as Array[AABB]
	op.bounds = Rect2(-50, -50, 100, 100)
	op.parkour = true
	_go()

func _go() -> void:
	for i in 10:
		await get_tree().process_frame
	if OS.has_environment("REAL"):
		op.armed_pose = OS.get_environment("ARMED") != "0"
		for i in 40:
			op.step(1.0 / 30.0, Vector2(0, 0.45), Vector2.ZERO, false, false, false)
			await get_tree().process_frame
		print("crouch now")
		for i in 60:
			op.step(1.0 / 30.0, Vector2.ZERO, Vector2.ZERO, false, false, true)
			await get_tree().process_frame
		print("crouch walk")
		for i in 60:
			op.step(1.0 / 30.0, Vector2(0, 0.6), Vector2.ZERO, false, false, true)
			await get_tree().process_frame
		print("real path done")
		get_tree().quit()
		return
	print("mocap: ", op._mocap())
	# every clip into every other, cross-faded, over the body's walk
	op.rig.anim.play("walk")
	for n: String in MoveClips.CLIPS:
		for m: String in MoveClips.CLIPS:
			op._mocap_play(n)
			for i in 6:
				await get_tree().process_frame
			op._mocap_play(m, 1.2, 0.18)
			for i in 6:
				await get_tree().process_frame
		print("from ", n, " ok")
	print("all played")
	get_tree().quit()
