extends SceneTree
## Aim assist in the real gunplay (Dec 3): the player's camera, an armed operator and a trooper-sized target strafing
## across the view 15 m out. Open ground: the look slows over it and the view follows its strafe while the player looks;
## an idle player is never turned. The same target behind a wall: nothing at all. The ADS snap lands the sights on it.
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const DT := 1.0 / 60.0

var ok := true
## the real touch controls; the test holds their ADS (the controller's left trigger)
const Controls = preload("res://scripts/player/touch_controls.gd")
var _pad: Node

func _make_pad() -> Node:
	var n := Controls.new()
	root.add_child(n)
	n.mode = "foot"
	n.weapons_out = true
	return n

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _rig(wall: bool) -> Array:
	var p := Player.new()
	root.add_child(p)
	p.bounds = Rect2(-60, -120, 120, 240)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var boxes: Array[AABB] = [AABB(Vector3(-200, 0, 200), Vector3(1, 1, 1))]
	if wall:
		boxes.append(AABB(Vector3(-6, 0, -9), Vector3(12, 4, 0.5)))
	p.obstacles = boxes
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 70.0
	p.attach_camera(cam)
	p.cam_yaw = 0.0
	p.cam_pitch = 0.0
	var g := Gunplay.new()
	root.add_child(g)
	g.setup(p, p.obstacles)
	g.assist_s = 1.0
	_pad = _make_pad()
	g.controls = _pad
	g.assist_deg = 7.0
	var t := Gunplay.Target.new(AABB(Vector3(-0.35, 0, -15.35), Vector3(0.7, 1.85, 0.7)), 100.0)
	g.targets.append(t)
	return [p, g, cam, t]

## steps the operator and the gun one frame; the target moves `dx` m sideways first
func _frame(p: Node3D, g: Node, cam: Camera3D, t, dx: float, look: Vector2, ads := false) -> void:
	t.box.position.x += dx
	p.step(DT, Vector2.ZERO, look, false, false, false)
	_pad._pad_ads = ads
	g.step(DT, cam, false, false, 0.0)

## turns the view onto the target's chest (the over-the-shoulder camera aims a little off the mover's yaw)
func _aim_at(p: Node3D, cam: Camera3D, t) -> void:
	for i in 30:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
		var to: Vector3 = t.box.get_center() + Vector3(0, t.box.size.y * 0.15, 0) - cam.global_position
		var fwd := -cam.global_transform.basis.z
		p.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
		p.cam_pitch += asin(to.normalized().y) - asin(fwd.normalized().y)

var _ran := false

func _process(_dt: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run()
	return false

func _run() -> void:
	# --- open ground
	var r := _rig(false)
	var p: Node3D = r[0]
	var g: Node = r[1]
	var cam: Camera3D = r[2]
	var t = r[3]
	_aim_at(p, cam, t)
	_frame(p, g, cam, t, 0.0, Vector2.ZERO)
	_frame(p, g, cam, t, 0.0, Vector2.ZERO)
	_check("the look slows over a target in the open", p.look_scale < 0.9, "look x%.2f" % p.look_scale)
	# the target strafes right 1 m over half a second (~3.8° at 15 m); the player tracks it but under-turns (a thumb
	# turning ~60 % of the way): the assist's follow must leave the crosshair nearer the target than the thumb alone would
	var thumb := Vector2(0.3, 0)
	for i in 30:
		_frame(p, g, cam, t, 1.0 / 30.0, thumb)
	var c0: Vector3 = t.box.get_center() + Vector3(0, t.box.size.y * 0.15, 0)
	var miss: float = (-cam.global_transform.basis.z).angle_to(c0 - cam.global_position)
	var thumb_alone: float = atan2(1.0, 15.0) - 0.3 * 0.0045 * 30.0 * 0.74
	_check("the view follows a strafe while the player tracks", miss < thumb_alone * 0.8, "off %.4f rad, thumb alone ~%.4f" % [miss, thumb_alone])
	# idle: the target strafes back, the player does nothing — the view must not move
	var yaw1: float = p.cam_yaw
	for i in 30:
		_frame(p, g, cam, t, -1.0 / 30.0, Vector2.ZERO)
	_check("an idle player is never turned", absf(p.cam_yaw - yaw1) < 1e-4, "%.5f rad" % absf(p.cam_yaw - yaw1))
	# the ADS snap: look 5° off, raise the sights
	p.cam_yaw += 0.045
	for i in 2:
		_frame(p, g, cam, t, 0.0, Vector2.ZERO)
	var fwd := -cam.global_transform.basis.z
	var c: Vector3 = t.box.get_center() + Vector3(0, t.box.size.y * 0.15, 0)
	var off0: float = fwd.angle_to(c - cam.global_position)
	for i in 24:
		_frame(p, g, cam, t, 0.0, Vector2.ZERO, true)
	fwd = -cam.global_transform.basis.z
	var off1: float = fwd.angle_to(c - cam.global_position)
	_check("raising the sights snaps onto the target", off1 < off0 * 0.35, "%.3f → %.3f rad" % [off0, off1])

	# --- the same target behind a wall
	r = _rig(true)
	p = r[0]; g = r[1]; cam = r[2]; t = r[3]
	_aim_at(p, cam, t)
	for i in 3:
		_frame(p, g, cam, t, 0.0, Vector2.ZERO)
	_check("no slowdown on a target behind a wall", is_equal_approx(p.look_scale, 1.0), "look x%.2f" % p.look_scale)
	var yaw2: float = p.cam_yaw
	for i in 30:
		_frame(p, g, cam, t, 1.0 / 30.0, Vector2(2.0, 0))
	var expect := -2.0 * 0.0045 * 30.0
	_check("no follow through a wall", absf((p.cam_yaw - yaw2) - expect) < 0.003, "turned %.4f, thumb %.4f" % [p.cam_yaw - yaw2, expect])

	print("Aim assist play: ", ok)
	quit(0 if ok else 1)
