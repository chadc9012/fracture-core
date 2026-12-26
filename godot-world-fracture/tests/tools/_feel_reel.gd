extends Node
## look-dev for the movement feel pass (owner, Dec 26: "the movement with everything in the game looks stiff driving
## walking shooting"): the Nexus street by day, armed — walk off from a stand, run, sprint, swing the camera hard right at
## a sprint, let go and stop, reverse at a run, strafe firing, a running jump; then into a parked car: pull away, a long
## right-hander, brake, a left. Recorded with Godot's movie writer:
##   xvfb-run godot --path . --rendering-driver opengl3 --resolution 960x540 --write-movie out.avi --fixed-fps 30
##     res://tests/tools/_feel_reel.tscn
## Not a test. TRACE=1 prints the body's speed, heading and lean each few frames.
const StreetSlice := preload("res://scripts/city/street_slice.gd")
var st: Control
var op: Node3D
var c: Control
var _n := 0

func _ready() -> void:
	StreetSlice.force_armed = true
	st = StreetSlice.new()
	st.night = false
	st.style = "nexus"
	st.walk = true
	add_child(st)
	_run()

func _frames(n: int, look := Vector2.ZERO) -> void:
	for i in n:
		c.look_delta = look
		await get_tree().process_frame
		_n += 1
		if OS.has_environment("SHOTS") and _n in [95, 135, 160, 205, 300, 350, 480, 560, 600]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/f%03d.png" % [OS.get_environment("SHOTS"), _n])
		if OS.has_environment("TRACE") and (_n % 5 == 0 or (_n > 270 and _n < 330)) and op:
			var car: RefCounted = st.driving_car
			if car:
				print("%d car v %.1f yaw %.2f pitch %.3f roll %.3f" % [_n, car.speed, car.yaw(), car.body_pitch, car.body_roll])
			else:
				print("%d foot v %.2f head %.2f cam %.2f lean %s clip %s hold %.2f fh %.2f ads %.2f" % [_n, Vector2(op.velocity.x, op.velocity.z).length(), op.heading, op.cam_yaw, op._lean, op._clip, op.combat_hold, op.fire_hold, op.ads_blend])

func _run() -> void:
	for i in 45:
		await get_tree().process_frame
	op = st.operator
	c = st.controls
	c.scripted = true
	op.position = Vector3(12.6, 0.18, 34.0)
	op.cam_yaw = 0.0
	op.heading = PI
	op.cam_pitch = -0.16
	await _frames(20)
	print("mark walk ", _n)
	c.move = Vector2(0, 0.45)
	await _frames(40)
	print("mark run ", _n)
	c.move = Vector2(0, 1.0)
	await _frames(40)
	print("mark sprint ", _n)
	c.sprint = true
	await _frames(40)
	print("mark swing ", _n)
	await _frames(15, Vector2(-14, 0))
	await _frames(25)
	print("mark stop ", _n)
	c.sprint = false
	c.move = Vector2.ZERO
	await _frames(35)
	print("mark reverse ", _n)
	c.move = Vector2(0, 1.0)
	await _frames(25)
	c.move = Vector2(0, -1.0)
	await _frames(35)
	print("mark strafe-fire ", _n)
	c.move = Vector2(-1.0, 0)
	c.fire = true
	await _frames(45)
	c.fire = false
	c.move = Vector2.ZERO
	await _frames(15)
	print("mark jump ", _n)
	c.move = Vector2(0, 1.0)
	await _frames(20)
	c._jump = true
	await _frames(40)
	c.move = Vector2.ZERO
	await _frames(20)
	# into the nearest parked car
	var best: Node3D = null
	for p: Node3D in st.parked:
		if best == null or p.global_position.distance_to(op.global_position) < best.global_position.distance_to(op.global_position):
			best = p
	if best:
		print("mark car ", _n, " ", best.name)
		st.enter_car(best)
		await _frames(30)
		c.move = Vector2(0, 1.0)
		await _frames(75)
		print("mark car-turn ", _n)
		c.move = Vector2(0.8, 1.0)
		await _frames(50)
		print("mark car-brake ", _n)
		c.move = Vector2(0, -1.0)
		await _frames(35)
		print("mark car-left ", _n)
		c.move = Vector2(-0.8, 1.0)
		await _frames(45)
	print("reel done ", _n)
	get_tree().quit()
