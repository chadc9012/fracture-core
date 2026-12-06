extends Node
## Look-dev for Fort Kessler: the view alone, frames from set camera spots.
## Usage: godot --path . res://tests/tools/fort_shot.tscn -- out_prefix
const FortView := preload("res://scripts/military/fort_view.gd")
const SHOTS := [
	["gate", Vector3(-200, 2.2, 330), Vector3(-200, 1.8, 290)],
	["soldiers", Vector3(-202, 1.7, 296), Vector3(-200, 1.3, 286)],
	["runway", Vector3(150, 6, 300), Vector3(150, 2, 100)],
	["apron", Vector3(20, 3.5, 40), Vector3(-40, 5, -150)],
	["tower", Vector3(30, 3.0, 170), Vector3(-30, 14, 110)],
	["jets", Vector3(95, 2.5, -150), Vector3(55, 2, -230)],
	["motorpool", Vector3(-150, 2.5, 95), Vector3(-200, 2, 60)],
	["aerial", Vector3(320, 160, 420), Vector3(0, 0, -120)],
]
var _n := 0
var _v: Control
var _out := ""
var _cam: Camera3D
const GATE_X_SHOT := -200.0

func _process(_d: float) -> void:
	_n += 1
	if _n == 1:
		_out = OS.get_cmdline_user_args()[0]
		_v = FortView.new()
		add_child(_v)
	if _n == 5 and OS.get_environment("WF_FORT") == "fly":
		# a stolen jet in the air, from its own chase camera: the apron jet, throttle, UP and a bank for 10 s of game time
		_v.set_process(false)
		_v.controls.scripted = true
		_v.operator.position = _v.air.parked[0].position + Vector3(0, 0, 4)
		_v.controls._enter = true
		_v._process(0.05)
		_v.controls.move = Vector2(0, 1)
		for k in 200:
			_v.controls._brake_held = k > 110 and k < 175
			_v.controls.move = Vector2(-0.5 if k > 160 else 0.0, 1)
			_v._process(0.05)
	var mode := OS.get_environment("WF_FORT")
	# NIGHT RAID (by the tower's floodlight) and HALO DROP (freefall, then under the canopy)
	if _n == 5 and mode in ["night", "halo", "chute"]:
		_v.set_process(false)
		_v.controls.scripted = true
		_v.enemies.hull = 1e9
		if mode == "night":
			_v.ops.start("night")
			_v.operator.position = _v.TOWER + Vector3(30, 0, 40)
			_v.operator.cam_yaw = atan2(30.0, 40.0)
		else:
			_v.ops.start("halo")
			for k in 60:
				_v._process(0.05)
			if mode == "chute":
				_v.operator.position = _v.ops.HALO_MARK + Vector3(60, 180, 90)
				_v.controls._jump = true
	if _n > 5 and _n < 50 and mode in ["night", "halo", "chute"]:
		_v._process(0.016)
		if OS.get_environment("WF_SIDE") != "":
			# side on: the canopy's profile
			_v.operator.cam_yaw = _v.operator.heading + PI * float(OS.get_environment("WF_SIDE"))
			_v.operator._place_camera(0.016)
	if _n == 50 and mode in ["night", "halo", "chute"]:
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [_out, mode])
		get_tree().quit()
	if _n >= 5 and mode in ["night", "halo", "chute"]:
		return
	if _n == 5 and mode in ["board", "convoy"]:
		_v.set_process(false)
		_v.controls.scripted = true
		if mode == "board":
			_v.operator.position = _v.OPS_BOARD + Vector3(-1.5, 0, 5)
			_v.operator.cam_yaw = 0.0
			_v._process(0.05)
			_v.ops.open_board()
		else:
			_v.ops.start("convoy")
			_v.enemies.hull = 1e9
			_v.operator.position = Vector3(_v.GATE_X - 14.0, 0, _v.GATE_Z - 40.0)
			for k in 200:
				_v._process(0.05)
	if _n > 5 and _n < 50 and mode in ["board", "convoy"]:
		if mode == "convoy":
			var c0: Node3D = _v.ops._convoy[0].node
			_v.operator.cam_yaw = atan2(_v.operator.position.x - c0.position.x, _v.operator.position.z - c0.position.z)
		_v._process(0.016)
	if _n == 50 and mode in ["board", "convoy"]:
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [_out, mode])
		get_tree().quit()
	if _n >= 5 and mode in ["board", "convoy"]:
		return
	# the perimeter sentries (fort_turrets.gd): the gate pair awake on a one-star trespasser, from beside the gate
	if _n == 5 and mode == "sentry":
		_v.set_process(false)
		_v.controls.scripted = true
		_v.enemies.hull = 1e9
		_v.operator.position = Vector3(-195, 0, 262)
		_v._raise(1, "look-dev")
		for k in 60:
			_v._process(0.05)
	if _n > 5 and _n < 50 and mode == "sentry":
		_v.operator.position = Vector3(-195, 0, 262)
		_v._process(0.016)
		_v.cam.global_position = Vector3(-171, 2.6, 281)
		_v.cam.look_at(Vector3(-178, 1.6, 290))
	if _n == 50 and mode == "sentry":
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [_out, mode])
		get_tree().quit()
	if _n >= 5 and mode == "sentry":
		return
	if _n == 5 and OS.get_environment("WF_FORT") == "tank":
		# the Goliath in the motor pool firing up the road toward the gate
		_v.set_process(false)
		_v.controls.scripted = true
		for c in _v.rides.parked:
			if String(c.get_meta("vehicle", "")) == "goliath-tank":
				_v.operator.position = c.position + Vector3(3, 0, 0)
				break
		_v.controls._enter = true
		_v._process(0.05)
	if _n > 5 and _n < 70 and OS.get_environment("WF_FORT") == "tank":
		var tk: Node3D = _v.rides.car.node
		_v.operator.cam_yaw = atan2(tk.position.x - GATE_X_SHOT, tk.position.z - 300.0)
		_v.controls._cannon_held = _n == 40 or _n == 58
		_v._process(0.016)
	if _n == 70 and OS.get_environment("WF_FORT") == "tank":
		get_viewport().get_texture().get_image().save_png("%s-tank.png" % _out)
		get_tree().quit()
	if _n >= 5 and OS.get_environment("WF_FORT") == "tank":
		return
	if _n == 5 and OS.get_environment("WF_FORT") == "mg":
		# the Humvee minigun at the gate, firing on the garrison
		_v.set_process(false)
		_v.controls.scripted = true
		var hv: Node3D = null
		for c in _v.rides.parked:
			if c.get_meta("minigun", false):
				hv = c
				break
		_v.operator.position = hv.position + Vector3(2, 0, 0)
		_v.controls._enter = true
		_v._process(0.05)
		_v._raise(2, "shot")
		_v.controls._cannon_held = true
	if _n > 5 and _n < 60 and OS.get_environment("WF_FORT") == "mg":
		# the camera behind the gun, toward the soldiers at the gate
		_v.controls.look_delta = Vector2.ZERO
		var tgt := Vector3(GATE_X_SHOT, 0, 300)
		var hv2: Node3D = _v.rides.car.node
		_v.operator.cam_yaw = atan2(hv2.position.x - tgt.x, hv2.position.z - tgt.z)
		_v._process(0.016)
	if _n == 60 and OS.get_environment("WF_FORT") == "mg":
		get_viewport().get_texture().get_image().save_png("%s-mg.png" % _out)
		get_tree().quit()
	if _n >= 5 and OS.get_environment("WF_FORT") == "mg":
		return
	if _n > 5 and _n < 60 and OS.get_environment("WF_FORT") == "fly":
		_v._process(0.016)
	if _n == 60 and OS.get_environment("WF_FORT") == "fly":
		get_viewport().get_texture().get_image().save_png("%s-fly.png" % _out)
		get_tree().quit()
	if _n >= 5 and OS.get_environment("WF_FORT") == "fly":
		return
	if _n == 5:
		_v.set_process(false)
		_cam = Camera3D.new()
		_cam.fov = 62.0
		_cam.far = 6000.0
		_v.world.add_child(_cam)
		_cam.current = true
	var i := (_n - 30) / 20
	if _n >= 30 and (_n - 30) % 20 == 0 and i < SHOTS.size():
		var s: Array = SHOTS[i]
		_cam.position = s[1]
		_cam.look_at(s[2])
	if _n >= 30 and (_n - 30) % 20 == 19 and i < SHOTS.size():
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [_out, SHOTS[i][0]])
		if i == SHOTS.size() - 1:
			get_tree().quit()
