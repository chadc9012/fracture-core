extends RefCounted
## The player's car on the owner's raycast-suspension controller (owner, Dec 26: "the movement with everything in the game
## looks stiff driving …", and his code for it, driving/raycast_car_controller.gd, which runs here unchanged).
##
## His controller is a RigidBody3D that reads input actions and needs ground under its four rays. The street has no
## physics ground (its height is a function, `ground_at`, and its walls are boxes), so this bridge gives it some:
##   - a ground plane under the car, moved and tilted to the street's height and slope every frame;
##   - the street's boxes near the car as static boxes (refreshed as it drives), and its edges as walls;
##   - his input actions (added to the InputMap if the project lacks them), pressed from the game's own controls — the
##     touch pad, the keys, and the game's drift kick (brake with the wheel over at speed) as his handbrake;
##   - his surface hook (`_surface_grip_mult`) fed from the weather's road grip;
##   - the car's power from its tuning (his engine_force scaled by the car's acceleration; no push past its top speed).
## Each frame the car the street draws takes the body's place, his chassis roll / squat on top, and the street's car
## (street_car.gd) reads its speed, travel, wheel and drift back from the body, so the camera, the HUD, the sound, the
## skids and the races all keep working on it.

const Controller := preload("res://scripts/driving/raycast_car_controller.gd")

const MASS := 1400.0                 # kg: what his spring (34,000 N/m), damper and grip numbers are sized for
const HALF_W := 0.85                 # m, wheel track half-width
const HALF_L := 1.4                  # m, wheelbase half-length (2.8 m)
const OBST_REACH := 26.0             # m: the street's boxes within this of the car become solid
const OBST_POOL := 48
const MAX_STEER := 0.52               # his max_steer_rad
const LOCK_FADE := 22.0               # m/s (~80 km/h) where the usable lock has halved
const DRIFT_GRIP := 6.0               # his drift_grip, in his 0.35–0.55-of-normal band (he shipped 4.2, which spun a held slide)
const DRIFT_TORQUE := 3400.0          # his drift_yaw_torque (6,200 spun the car past 70° in under a second)
const ACTIONS := {
	"accelerate": [KEY_W, KEY_UP],
	"brake_reverse": [KEY_S, KEY_DOWN],
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"handbrake": [KEY_SPACE],
}

var body: RigidBody3D
var chassis: Node3D
var ground: StaticBody3D
var walls: Array[StaticBody3D] = []
var _pool: Array[StaticBody3D] = []
var _refresh := 0.0
var _speed_was := 0.0
var _base_engine := 16500.0
var ride := 0.0                       # the body's height over the road at rest (the drawn car sits on the road)
var handbrake := false

static func ensure_actions() -> void:
	for a: String in ACTIONS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a, 0.1)
		for k: int in ACTIONS[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)

## build his car for `car` (street_car.gd) in `parent`, where the car stands now
func _init(car: RefCounted, parent: Node) -> void:
	ensure_actions()
	body = Controller.new()
	body.name = "RaycastCar"
	body.mass = MASS
	body.can_sleep = false
	body.continuous_cd = true
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.7, 4.3)
	cs.shape = box
	cs.position = Vector3(0, 0.15, 0)
	body.add_child(cs)
	var rays: Array[RayCast3D] = []
	var pivots: Array[Node3D] = []
	for p: Vector3 in [Vector3(-HALF_W, 0, -HALF_L), Vector3(HALF_W, 0, -HALF_L), Vector3(-HALF_W, 0, HALF_L), Vector3(HALF_W, 0, HALF_L)]:
		var r := RayCast3D.new()
		r.position = p
		r.exclude_parent = true
		body.add_child(r)
		rays.append(r)
		var w := Node3D.new()
		w.position = p
		body.add_child(w)
		pivots.append(w)
	chassis = Node3D.new()
	chassis.name = "ChassisVisual"
	body.add_child(chassis)
	body.wheel_rays = rays
	body.wheel_pivots = pivots
	body.chassis_visual = chassis
	var prof: Dictionary = car.profile
	_base_engine = 16500.0 * clampf(float(prof.get("acceleration", 8.0)) / 9.0, 0.6, 1.6)
	body.engine_force = _base_engine
	body.drift_grip = DRIFT_GRIP
	body.drift_yaw_torque = DRIFT_TORQUE
	# at rest each wheel carries a quarter of the weight: its spring sits that far into its travel
	var sag: float = MASS * 9.8 / 4.0 / body.spring_stiffness
	ride = float(body.rest_length) * (1.0 - sag) + float(body.wheel_radius)
	var n: Node3D = car.node
	body.transform = Transform3D(Basis(Vector3.UP, n.rotation.y), Vector3(n.position.x, float(car.ground_at.call(n.position.x, n.position.z)) + ride, n.position.z))
	ground = StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = WorldBoundaryShape3D.new()
	ground.add_child(gs)
	parent.add_child(ground)
	var b: Rect2 = car.bounds
	if b.size.x < 1500.0:
		# the street's edges as four walls
		for e: Array in [[Vector3(b.position.x - 1.0, 0, b.get_center().y), Vector3(2, 40, b.size.y + 4)], [Vector3(b.end.x + 1.0, 0, b.get_center().y), Vector3(2, 40, b.size.y + 4)], [Vector3(b.get_center().x, 0, b.position.y - 1.0), Vector3(b.size.x + 4, 40, 2)], [Vector3(b.get_center().x, 0, b.end.y + 1.0), Vector3(b.size.x + 4, 40, 2)]]:
			var wall := _solid(e[1])
			wall.position = e[0]
			parent.add_child(wall)
			walls.append(wall)
	for i in OBST_POOL:
		var s := _solid(Vector3.ONE)
		s.position = Vector3(0, -500, 0)
		parent.add_child(s)
		_pool.append(s)
	_put_at = n.position
	_put_yaw = n.rotation.y
	_put_speed = float(car.speed)
	parent.add_child(body)
	# his own fix for a car that tips (his notes: "Lowering COM … stabilizes cornering and roll"): his -0.32 m left the
	# mass 0.55 m over the tyres' contact, and his grip (11.5 per m/s of side-slip, ~2 g at a hard lock) rolled the car onto
	# its roof in a full-lock turn at 50 km/h; the mass sits 0.2 m over the contact patches instead, so it leans, never flips
	body.center_of_mass = Vector3(0.0, -(ride - 0.2), 0.0)
	_place_ground(car)
	_speed_was = 0.0

static func _solid(size: Vector3) -> StaticBody3D:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	c.shape = bx
	s.add_child(c)
	return s

## the ground plane under the car at the street's height, tilted to its slope
func _place_ground(car: RefCounted) -> void:
	var p := body.global_position
	var g: Callable = car.ground_at
	var h := float(g.call(p.x, p.z))
	var hx := float(g.call(p.x + 1.0, p.z)) - h
	var hz := float(g.call(p.x, p.z + 1.0)) - h
	var up := Vector3(-hx, 1.0, -hz).normalized()
	ground.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), Vector3(p.x, h, p.z))

## the street's boxes near the car become solid (the nearest OBST_POOL of them)
func _place_obstacles(car: RefCounted) -> void:
	var p := body.global_position
	var near: Array = []
	var obst: Array = car.obstacles
	for bi in obst.size():
		if bi == int(car.skip):
			continue
		var bb: AABB = obst[bi]
		if bb.end.y < 0.3 or bb.size.x < 0.05:
			continue
		var c := bb.get_center()
		var d := Vector2(maxf(absf(p.x - c.x) - bb.size.x * 0.5, 0.0), maxf(absf(p.z - c.z) - bb.size.z * 0.5, 0.0)).length()
		if d < OBST_REACH:
			near.append([d, bb])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _pool.size():
		var s := _pool[i]
		if i < near.size():
			var bb: AABB = near[i][1]
			((s.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = bb.size
			s.global_position = bb.get_center()
		else:
			s.global_position = Vector3(0, -500, 0)

## the game moved the car itself (a race putting it on the grid, the drag's rev limiter, a lane car spinning it round):
## the body follows — it jumps to the car's new place, turns to its heading, takes its new speed along the nose
var _put_at := Vector3.INF
var _put_yaw := 0.0
var _put_speed := 0.0
func _adopt(car: RefCounted) -> void:
	var n: Node3D = car.node
	if _put_at == Vector3.INF:
		return
	var moved: bool = n.position.distance_to(_put_at) > 0.05 or absf(angle_difference(n.rotation.y, _put_yaw)) > 0.01
	if moved:
		var bb := Basis(Vector3.UP, n.rotation.y)
		var gy := float(car.ground_at.call(n.position.x, n.position.z))
		body.global_transform = Transform3D(bb, Vector3(n.position.x, gy + ride, n.position.z))
		body.angular_velocity = Vector3.ZERO
		body.linear_velocity = -bb.z * float(car.speed)
		body.chassis_visual.rotation = Vector3.ZERO
	elif absf(float(car.speed) - _put_speed) > 0.3:
		var bb := body.global_transform.basis
		var lv := bb.inverse() * body.linear_velocity
		lv.z = -float(car.speed)
		body.linear_velocity = bb * lv
	if moved or absf(float(car.speed) - _put_speed) > 0.3:
		_speed_was = absf(float(car.speed))

## press his actions from the game's controls (throttle -1..1, steer -1..1 left positive, brake 0..1)
func drive(car: RefCounted, dt: float, throttle: float, steer: float, brake: float) -> void:
	_adopt(car)
	# never under the road: a body that slipped below it (a teleport onto a rise, a frame's hitch) is set back on its wheels
	var bp := body.global_position
	var under := float(car.ground_at.call(bp.x, bp.z))
	if bp.y < under + 0.2:
		body.global_transform = Transform3D(Basis(Vector3.UP, body.rotation.y), Vector3(bp.x, under + ride, bp.z))
		body.linear_velocity.y = 0.0
	var prof: Dictionary = car.profile
	var fwd := forward_speed()
	var top := float(prof.get("max_speed", 30.0)) * (1.1 if car.boosting else 1.0)
	body.engine_force = _base_engine * (1.35 if car.boosting else 1.0)
	# his notes, "Speed-Sensitive Steering … Clamp high-speed steering authority so cars don't snap sideways at 180 km/h":
	# his full lock (0.52 rad) at a crawl, half of it at LOCK_FADE m/s, a fifth flat out
	body.max_steer_rad = MAX_STEER / (1.0 + pow(absf(fwd) / LOCK_FADE, 2.0))
	var gas := maxf(throttle, 0.0)
	if fwd > top:
		gas = 0.0                          # no push past the car's top speed
	var back := maxf(maxf(-throttle, 0.0), brake)
	# his handbrake on the game's controls: the brake held with the wheel over at speed (the touch pad has no handbrake
	# button; on keys, Space too) — let go and the rear grips again
	handbrake = (brake > 0.3 and absf(steer) > 0.5 and fwd > car.DRIFT_HOLD) or Input.is_physical_key_pressed(KEY_SPACE)
	if handbrake:
		back = 0.0                          # a drift's brake is the kick, not a stop
	_press("accelerate", gas)
	_press("brake_reverse", back)
	_press("steer_left", maxf(steer, 0.0))
	_press("steer_right", maxf(-steer, 0.0))
	_press("handbrake", 1.0 if handbrake else 0.0)
	body._surface_grip_mult = clampf(float(car.road_grip), 0.5, 1.0)
	_refresh -= dt
	if _refresh <= 0.0:
		_refresh = 0.2
		_place_obstacles(car)
	_place_ground(car)

func _press(a: String, v: float) -> void:
	if v > 0.01:
		Input.action_press(a, v)
	else:
		Input.action_release(a)

## his body's speed along its nose (m/s, + forward)
func forward_speed() -> float:
	return -(body.global_transform.basis.inverse() * body.linear_velocity).z

func grounded() -> bool:
	for r: RayCast3D in body.wheel_rays:
		if r.is_colliding():
			return true
	return false

## the drawn car takes the body's place (on the road below it), with his chassis roll and squat on top; the street's car
## reads the motion back
func sync(car: RefCounted, dt: float) -> void:
	var n: Node3D = car.node
	var bb := body.global_transform.basis.orthonormalized()
	var sc := n.scale
	n.global_transform = Transform3D(bb * chassis.transform.basis, body.global_position - bb.y * ride)
	n.scale = sc
	var v := body.linear_velocity
	car.speed = forward_speed()
	if Vector2(v.x, v.z).length() > 1.0:
		car.travel = atan2(-v.x, -v.z)
	else:
		car.travel = n.rotation.y
	car.steer_s = float(body._steer_angle) / maxf(float(body.max_steer_rad), 0.01)
	car.drifting = handbrake and absf(car.speed) > 3.0
	car.air = 0.0 if grounded() else maxf(0.01, body.global_position.y - ride - float(car.ground_at.call(n.position.x, n.position.z)))
	_put_at = n.position
	_put_yaw = n.rotation.y
	_put_speed = float(car.speed)
	# a knock: the speed fell away in one frame (a wall, a parked car, a lane car)
	var flat := Vector2(v.x, v.z).length()
	if dt > 0.0 and _speed_was - flat > 4.0:
		car.hits += 1
	_speed_was = flat

## off a ramp: the body is thrown up at `up` m/s
func launch(up: float) -> void:
	body.apply_central_impulse(Vector3.UP * up * body.mass)

## a lane car rammed: the body is shoved by `v` m/s
func shove(v: Vector3) -> void:
	body.apply_central_impulse(v * body.mass)

func release() -> void:
	for a: String in ACTIONS:
		Input.action_release(a)
	for s in _pool + walls:
		if is_instance_valid(s):
			s.queue_free()
	if is_instance_valid(ground):
		ground.queue_free()
	if is_instance_valid(body):
		body.queue_free()
