extends Node
## look-dev: the movement pass in the real Nexus street by day, armed — walk, crouch (rifle), crouched aim, crouch walk,
## sprint → slide, a sprint over a planter, a climb onto a kiosk's roof. Record it with Godot's movie writer:
##   xvfb-run godot --path godot-world-fracture --rendering-driver opengl3 --resolution 1280x720 --write-movie out.avi
##     --fixed-fps 30 res://tests/tools/_moves_reel.tscn
## Not a test. The spots are the Nexus hub tile's own props (the planter row at x 11.6..13.6, the kiosk at x 13.3..14.3, z 17.1..18.4).
const StreetSlice := preload("res://scripts/city/street_slice.gd")
var st: Control
var op: Node3D
var c: Control

func _ready() -> void:
	StreetSlice.force_armed = true
	st = StreetSlice.new()
	st.night = false
	st.style = "nexus"
	st.walk = true
	add_child(st)
	_run()

var _seen := {}
var _n := 0
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		if op:
			var tag: String = (op.traverse if op.traverse != "" else ("slide" if op.sliding() else ("crouch" if op.crouched else "")))
			_n += 1
			if OS.has_environment("TRACE") and (_n % 8 == 0 or OS.get_environment("TRACE") == "2"):
				print("  z ", snappedf(op.position.z, 0.01), " g ", op.grounded, " v ", snappedf(Vector2(op.velocity.x, op.velocity.z).length(), 0.1), " slide ", snappedf(op.slide_t, 0.01), " tr ", op.traverse, " lock ", op.locked, " dodge ", op.dodge_t, " move ", c.move, " spr ", c.sprint)
			if tag != "" and not _seen.has(tag + str(op._tr_clip)):
				_seen[tag + str(op._tr_clip)] = true
				print("move: ", tag, " clip ", op._tr_clip if op._tr_clip != "" else op._clip, " at ", op.position.snappedf(0.1))

func _until(cond: Callable, max_frames: int) -> void:
	for i in max_frames:
		if cond.call():
			return
		await _frames(1)

func _face(yaw: float) -> void:
	op.cam_yaw = yaw
	op.heading = yaw + PI
	op.cam_pitch = -0.16

func _run() -> void:
	await _frames(45)
	op = st.operator
	c = st.controls
	c.scripted = true
	st._look_pts = []
	# 1. walk down the pavement toward the planters
	op.position = Vector3(12.6, 0.18, 30.0)
	_face(0.0)
	await _frames(20)
	c.move = Vector2(0, 0.45)
	await _frames(35)
	# 2. crouch with the rifle, then aim from the crouch, then crouch-walk on
	c.move = Vector2.ZERO
	c.crouch = true
	await _frames(45)
	op.combat_hold = 1.6
	await _frames(45)
	c.move = Vector2(0, 1)
	await _frames(60)
	# 3. stand, sprint, slide up to the raised platform
	c.crouch = false
	c.sprint = true
	await _frames(35)
	c.crouch = true
	c.sprint = false
	await _until(func(): return not op.sliding(), 40)
	await _frames(8)
	# 4. up onto the platform (1.27 m: a jump hauls the body up), sprint across it, drop off the end and go straight over
	# the planters beyond
	c.crouch = false
	c._jump = true
	await _until(func(): return op.traversing(), 10)
	await _until(func(): return not op.traversing(), 90)
	c.sprint = true
	await _until(func(): return op.position.z < -1.5, 150)
	c.sprint = false
	c.move = Vector2.ZERO
	await _frames(20)
	# 5. a cut to the kiosk on the pavement (1.9 m): walk up to it, jump, haul up onto its roof, step off the far side
	op.position = Vector3(13.8, 0.18, 22.0)
	op.velocity = Vector3.ZERO
	_face(0.0)
	await _frames(15)
	c.move = Vector2(0, 0.7)
	await _until(func(): return op.position.z < 18.44 + 0.36 + 0.3, 90)
	c._jump = true
	await _until(func(): return op.traversing(), 10)
	await _until(func(): return not op.traversing(), 120)
	c.move = Vector2.ZERO
	await _frames(25)
	c.move = Vector2(0, 0.4)
	await _frames(45)
	c.move = Vector2.ZERO
	await _frames(25)
	print("reel done at ", op.position)
	get_tree().quit()
