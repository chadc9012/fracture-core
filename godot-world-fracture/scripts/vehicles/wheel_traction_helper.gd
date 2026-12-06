class_name WheelTractionHelper
extends Node
## The owner's wheel traction helper, as he sent it (Dec 6): the surface's grip multiplier, smoothed, scales side grip
## and drive / brake force.

@export var dirt_controller: VehicleWheelDirtController
@export var base_lateral_stiffness: float = 28.0
@export var base_forward_grip: float = 16.0
@export var slip_blend_speed: float = 12.0

var _smoothed_grip: float = 1.0

func step_grip(delta: float) -> float:
	var target_grip := 1.0
	if dirt_controller != null:
		target_grip = dirt_controller.current_grip_multiplier
	_smoothed_grip = lerpf(_smoothed_grip, target_grip, clampf(delta * slip_blend_speed, 0.0, 1.0))
	return _smoothed_grip

## Computes lateral counter-force impulse/acceleration for a wheel at contact point
func compute_lateral_traction_accel(
	wheel_right: Vector3,
	wheel_world_vel: Vector3,
	delta: float
) -> Vector3:
	var grip := step_grip(delta)
	var lat_speed := wheel_world_vel.dot(wheel_right)
	return -wheel_right * (lat_speed * base_lateral_stiffness * grip)

## Scales longitudinal acceleration/braking force by current surface grip
func scale_drive_force(raw_force: float, delta: float) -> float:
	return raw_force * step_grip(delta)
