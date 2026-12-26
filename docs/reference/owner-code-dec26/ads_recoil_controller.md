To make ADS (Aim Down Sights) and recoil patterns feel crisp and responsive in Godot 4—rather than stiff or robotic—decouple three things:
A smooth ADS blend (0.0 hipfire → 1.0 ADS) that interpolates weapon transform, Camera3D.fov, look sensitivity, and spread bloom.
A deterministic recoil pattern array (per-shot (yaw, pitch) steps) paired with small random jitter so players can learn a weapon's kick instead of fighting pure randomness.
Spring-damped visual kick + smooth recovery that pulls the crosshair back toward the starting point after a burst stops, while letting players manually compensate mid-spray.
How to Implement ADS & Recoil Patterns
Build the Scene Hierarchy
Keep your Camera3D separate from the weapon mesh:
Player (CharacterBody3D) → rotates yaw (rotation.y)
Head (Node3D) → rotates pitch (rotation.x)
Camera3D → applies recoil offset + FOV zoom + micro-shake
WeaponPivot (Node3D) → blends between hip_pos and ads_pos plus weapon kick/sway
Define a Per-Weapon Recoil Pattern
Store recoil as an Array[Vector2] where x = horizontal yaw kick (degrees) and y = vertical pitch kick (degrees).
Example (auto rifle / pulse feel): Early shots climb mostly straight up; mid-spray drifts slightly right, then pulls back left.
Advance shot_index on every shot and reset it after a short pause (recovery_delay).
Separate Camera Recoil From Manual Aim
Never lock the player's mouse input during recoil. Apply recoil as an additive offset (_recoil_offset) that decays back to Vector2.ZERO when not firing, so pulling the mouse down naturally counters the kick.
Scale Spread & Sensitivity in ADS
Lerp look sensitivity down (0.55–0.70x of hipfire) and tighten projectile/raycast spread bloom while ADSing so close-range hipfire stays snappy and mid-range aiming feels steady.
Drop-In ADS & Recoil Controller (ads_recoil_controller.gd)
Attach this to your Head / weapon controller node and assign camera and weapon_pivot:
GDScript
extends Node3D

@export var camera: Camera3D
@export var weapon_pivot: Node3D

@export_group("ADS Settings")
@export var hip_position: Vector3 = Vector3(0.24, -0.22, -0.45)
@export var ads_position: Vector3 = Vector3(0.0, -0.145, -0.34)
@export var hip_fov: float = 75.0
@export var ads_fov: float = 52.0
@export var ads_speed: float = 12.0
@export var ads_sens_mult: float = 0.62

@export_group("Recoil & Spread")
# Each Vector2 = (horizontal_yaw_deg, vertical_pitch_deg)
@export var recoil_pattern: Array[Vector2] = [
	Vector2(0.0, 1.35),
	Vector2(0.15, 1.45),
	Vector2(-0.20, 1.50),
	Vector2(0.35, 1.30),
	Vector2(0.55, 1.15),
	Vector2(0.40, 1.05),
	Vector2(-0.30, 1.00),
	Vector2(-0.55, 0.95),
]
@export var random_jitter_deg: Vector2 = Vector2(0.18, 0.14)
@export var ads_recoil_mult: float = 0.68
@export var snappiness: float = 18.0
@export var return_speed: float = 7.5
@export var recovery_delay: float = 0.16

@export var hip_spread_deg: float = 2.6
@export var ads_spread_deg: float = 0.35
@export var bloom_per_shot_deg: float = 0.45
@export var max_bloom_deg: float = 3.2

var ads_blend: float = 0.0
var is_ads: bool = false
var current_spread_deg: float = 2.6

var _shot_index: int = 0
var _time_since_shot: float = 999.0
var _target_recoil := Vector2.ZERO # x = yaw deg, y = pitch deg
var _current_recoil := Vector2.ZERO
var _bloom_deg: float = 0.0
var _weapon_kick_z: float = 0.0

func _process(delta: float) -> void:
	is_ads = Input.is_action_pressed("aim_down_sights")
	_time_since_shot += delta

	# 1. Smooth ADS blend (position + FOV)
	var target_blend := 1.0 if is_ads else 0.0
	ads_blend = lerpf(ads_blend, target_blend, clampf(delta * ads_speed, 0.0, 1.0))

	if weapon_pivot:
		var base_pos := hip_position.lerp(ads_position, ads_blend)
		_weapon_kick_z = lerpf(_weapon_kick_z, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		weapon_pivot.position = base_pos + Vector3(0.0, 0.0, _weapon_kick_z)

	if camera:
		camera.fov = lerpf(hip_fov, ads_fov, ads_blend)

	# 2. Spring recoil toward target, then recover after firing stops
	if _time_since_shot > recovery_delay:
		_target_recoil = _target_recoil.lerp(Vector2.ZERO, clampf(delta * return_speed, 0.0, 1.0))
		_bloom_deg = maxf(_bloom_deg - delta * 6.5, 0.0)
		if _target_recoil.length() < 0.05:
			_shot_index = 0

	_current_recoil = _current_recoil.lerp(_target_recoil, clampf(delta * snappiness, 0.0, 1.0))

	if camera:
		camera.rotation_degrees.x = _current_recoil.y
		camera.rotation_degrees.y = _current_recoil.x

	# 3. Update active spread for raycast/projectile weapons
	var base_spread := lerpf(hip_spread_deg, ads_spread_deg, ads_blend)
	current_spread_deg = base_spread + _bloom_deg

func register_shot() -> void:
	_time_since_shot = 0.0

	var step := Vector2(0.0, 1.2)
	if not recoil_pattern.is_empty():
		step = recoil_pattern[mini(_shot_index, recoil_pattern.size() - 1)]
	_shot_index += 1

	var jitter := Vector2(
		randf_range(-random_jitter_deg.x, random_jitter_deg.x),
		randf_range(-random_jitter_deg.y, random_jitter_deg.y)
	)
	var mult := lerpf(1.0, ads_recoil_mult, ads_blend)

	_target_recoil += (step + jitter) * mult
	_weapon_kick_z = clampf(_weapon_kick_z + 0.045 * mult, 0.0, 0.11)
	_bloom_deg = minf(_bloom_deg + bloom_per_shot_deg * mult, max_bloom_deg)

func get_look_sensitivity_multiplier() -> float:
	return lerpf(1.0, ads_sens_mult, ads_blend)

func get_spread_direction(forward: Vector3) -> Vector3:
	var spread_rad := deg_to_rad(current_spread_deg)
	var rx := randf_range(-spread_rad, spread_rad)
	var ry := randf_range(-spread_rad, spread_rad)
	return forward.rotated(Vector3.RIGHT, ry).rotated(Vector3.UP, rx).normalized()
Quick Tuning Checklist by Weapon Feel
Scout / Lever-Action: Strong single-shot vertical kick (2.5–3.8°), fast return_speed (10–14), very tight ads_spread_deg (0.05–0.15°).
Auto Rifle / Pulse: Steady initial climb (1.2–1.5°), subtle horizontal S-curve, moderate snappiness (16–20).
SMG / Heavy MG: Faster horizontal jitter, higher bloom_per_shot_deg, slightly lower ads_recoil_mult to reward bursting.