extends RigidBody3D
## The owner's raycast-suspension car (Dec 26, docs/reference/owner-code-dec26/raycast_car_controller.md), as he gave it:
## four RayCast3D springs on a RigidBody3D, Hooke + damper per wheel, drive / brake along each wheel and lateral tyre grip
## (drift_grip on the rear on the handbrake), a drift yaw assist, and the chassis rolling and squatting on its own visual
## node. The game drives it through his input actions (accelerate, brake_reverse, steer_left / steer_right, handbrake);
## driving/raycast_rig.gd builds the body for the player's car and hands its motion to the car the street draws.

@export var wheel_rays: Array[RayCast3D] = [] # Order: FL, FR, RL, RR
@export var wheel_pivots: Array[Node3D] = [] # Matching FL, FR, RL, RR
@export var chassis_visual: Node3D

@export var rest_length: float = 0.55
@export var wheel_radius: float = 0.38
@export var spring_stiffness: float = 34000.0
@export var spring_damping: float = 4200.0

@export var engine_force: float = 16500.0
@export var brake_force: float = 22000.0
@export var max_steer_rad: float = 0.52
@export var normal_grip: float = 11.5
@export var drift_grip: float = 4.2
@export var drift_yaw_torque: float = 6200.0

@export var roll_amount_rad: float = 0.085
@export var pitch_amount_rad: float = 0.055

var _steer_angle: float = 0.0
var _wheel_spin: float = 0.0
var _surface_grip_mult: float = 1.0 # Hook your mud/ice/wetness controller here

func _ready() -> void:
	# Lowering COM slightly stabilizes cornering and roll
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.32, 0.0)

func _physics_process(delta: float) -> void:
	var throttle := Input.get_axis("brake_reverse", "accelerate")
	var steer_input := Input.get_axis("steer_right", "steer_left")
	var drifting := Input.is_action_pressed("handbrake")

	_steer_angle = move_toward(_steer_angle, steer_input * max_steer_rad, delta * 3.6)

	var grounded_count := 0
	var local_vel := global_transform.basis.inverse() * linear_velocity

	for i in range(wheel_rays.size()):
		var ray := wheel_rays[i]
		if ray == null:
			continue
		ray.target_position = Vector3(0.0, -(rest_length + wheel_radius), 0.0)
		ray.force_raycast_update()

		var is_front := i < 2
		var is_rear := i >= 2

		if i < wheel_pivots.size() and wheel_pivots[i] != null:
			wheel_pivots[i].rotation.y = _steer_angle if is_front else 0.0

		if not ray.is_colliding():
			continue

		grounded_count += 1
		var hit_point := ray.get_collision_point()
		var dist := ray.global_position.distance_to(hit_point) - wheel_radius
		dist = clampf(dist, 0.0, rest_length)

		var contact_offset := hit_point - global_position
		var up_dir := global_transform.basis.y

		# Velocity at contact point
		var point_vel := linear_velocity + angular_velocity.cross(contact_offset)
		var vert_vel := point_vel.dot(up_dir)

		# Hooke spring + damper
		var compression := (rest_length - dist) / rest_length
		var spring_mag := maxf(compression * spring_stiffness - vert_vel * spring_damping, 0.0)
		apply_force(up_dir * spring_mag, contact_offset)

		# Wheel forward/right basis (front wheels turn)
		var wheel_basis := global_transform.basis
		if is_front:
			wheel_basis = wheel_basis.rotated(up_dir, _steer_angle)
		var fwd_dir := -wheel_basis.z.normalized()
		var right_dir := wheel_basis.x.normalized()

		# Forward drive / braking
		var drive_mag := throttle * (engine_force * 0.25)
		if absf(throttle) < 0.05 and local_vel.z > -1.0:
			drive_mag = -point_vel.dot(fwd_dir) * 450.0 # gentle rolling resistance
		apply_force(fwd_dir * drive_mag, contact_offset)

		# Lateral tire grip (lowered during drift)
		var lat_speed := point_vel.dot(right_dir)
		var grip := (drift_grip if drifting and is_rear else normal_grip) * _surface_grip_mult
		var lat_force := -right_dir * (lat_speed * grip * (mass * 0.25))
		apply_force(lat_force, contact_offset)

		# Visual wheel height follow
		if i < wheel_pivots.size() and wheel_pivots[i] != null:
			var target_y := -dist
			wheel_pivots[i].position.y = lerpf(wheel_pivots[i].position.y, target_y, clampf(delta * 22.0, 0.0, 1.0))

	# Drift yaw assist so slides stay controllable at speed
	if grounded_count >= 2 and drifting and absf(local_vel.z) > 4.0:
		var yaw_dir := signf(steer_input) if absf(steer_input) > 0.05 else -signf(local_vel.x)
		apply_torque(global_transform.basis.y * yaw_dir * drift_yaw_torque)

	_wheel_spin += (-local_vel.z / maxf(wheel_radius, 0.1)) * delta

func _process(delta: float) -> void:
	if chassis_visual == null:
		return
	var local_vel := global_transform.basis.inverse() * linear_velocity
	var target_roll := clampf(-local_vel.x * 0.012, -roll_amount_rad, roll_amount_rad)
	var target_pitch := clampf(local_vel.z * 0.0025, -pitch_amount_rad, pitch_amount_rad)

	chassis_visual.rotation.z = lerpf(chassis_visual.rotation.z, target_roll, clampf(delta * 9.0, 0.0, 1.0))
	chassis_visual.rotation.x = lerpf(chassis_visual.rotation.x, target_pitch, clampf(delta * 7.0, 0.0, 1.0))
