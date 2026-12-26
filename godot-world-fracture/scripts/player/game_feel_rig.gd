extends Node3D
## The owner's spring recoil / sway / FOV punch / trauma-shake rig (Dec 26, docs/reference/owner-code-dec26/game_feel_rig.md),
## as he gave it. The operator (player/operator_player.gd) keeps one: each shot calls add_shot_recoil (gunplay.gd _kick),
## blasts and hard landings add trauma, and every frame update_feel springs it back. Its `camera` and `weapon_pivot` are
## the operator's stand-ins — his rig moves them as he wrote it, and the operator lays their offsets onto the real chase
## camera (shake, roll, the sprint FOV) and onto the gun in hand (kick back, muzzle up, the walk / sprint bob).

@export var camera: Camera3D
@export var weapon_pivot: Node3D
@export var base_fov: float = 75.0
@export var sprint_fov_add: float = 9.0

var _recoil_pos := Vector3.ZERO
var _recoil_rot := Vector3.ZERO # x = pitch kick, y = yaw, z = roll
var _shake_trauma: float = 0.0
var _move_sway_time: float = 0.0

func add_shot_recoil(kick_back: float = 0.06, pitch_up: float = 0.045, yaw_jitter: float = 0.015, trauma: float = 0.18) -> void:
	_recoil_pos.z += kick_back
	_recoil_rot.x += pitch_up
	_recoil_rot.y += randf_range(-yaw_jitter, yaw_jitter)
	_recoil_rot.z += randf_range(-yaw_jitter * 0.6, yaw_jitter * 0.6)
	_shake_trauma = clampf(_shake_trauma + trauma, 0.0, 1.0)

func update_feel(delta: float, move_speed_ratio: float, grounded: bool, is_sprinting: bool) -> void:
	# 1. Spring recoil back to rest
	var return_t := clampf(delta * 14.0, 0.0, 1.0)
	_recoil_pos = _recoil_pos.lerp(Vector3.ZERO, return_t)
	_recoil_rot = _recoil_rot.lerp(Vector3.ZERO, return_t)

	# 2. Subtle walk/sprint bob on weapon pivot
	var bob_amp := (0.018 if is_sprinting else 0.007) * clampf(move_speed_ratio, 0.0, 1.2) * (1.0 if grounded else 0.15)
	_move_sway_time += delta * (13.0 if is_sprinting else 8.5)
	var bob := Vector3(cos(_move_sway_time * 0.5) * bob_amp, absf(sin(_move_sway_time)) * bob_amp, 0.0)

	if weapon_pivot:
		weapon_pivot.position = _recoil_pos + bob
		weapon_pivot.rotation = _recoil_rot

	# 3. Camera FOV punch + decaying trauma shake
	if camera:
		var target_fov := base_fov + (sprint_fov_add * clampf(move_speed_ratio, 0.0, 1.0) if is_sprinting else 0.0)
		camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 8.0, 0.0, 1.0))

		if _shake_trauma > 0.001:
			var shake := _shake_trauma * _shake_trauma
			var t := Time.get_ticks_msec() * 0.04
			camera.rotation.z = sin(t * 2.3) * 0.03 * shake
			camera.position = Vector3(cos(t * 1.9), sin(t * 2.7), 0.0) * 0.04 * shake
			_shake_trauma = maxf(_shake_trauma - delta * 1.9, 0.0)
		else:
			camera.position = Vector3.ZERO
			camera.rotation.z = lerpf(camera.rotation.z, 0.0, return_t)
