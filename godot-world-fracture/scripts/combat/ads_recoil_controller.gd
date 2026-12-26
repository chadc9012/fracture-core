extends Node3D
## The owner's ADS & recoil controller (Dec 26, docs/reference/owner-code-dec26/ads_recoil_controller.md), built as given:
## a smooth ADS blend; a deterministic per-weapon recoil pattern (yaw, pitch degrees per shot) with a little random
## jitter, so a gun's kick can be learned; the kick springs in (snappiness) and, once the trigger has rested
## (recovery_delay), returns to where the burst began (return_speed) — added on top of the player's own aim, never
## locking it, so pulling down against the climb counters it; spread that blooms per shot and settles; a lower look
## sensitivity down the sights.
##
## Fitted to this game (the only changes to his code, each marked "(game)"):
##   - gunplay.gd owns the ADS blend (each weapon's own sights time): with `ads_source` set, `ads_blend` is read from
##     it instead of the "aim_down_sights" action;
##   - the third-person chase camera is set by the mover every frame, so with `drive_camera` off gunplay adds
##     `_current_recoil` to the mover's pitch and yaw instead of the camera writing its own rotation;
##   - gunplay steps it from its own step (`step(delta)`), and `configure(frame)` loads the weapon's pattern and tuning
##     from his "Quick Tuning Checklist by Weapon Feel" (scout / lever, auto / pulse, SMG / heavy MG; the launchers and
##     shotguns kick like the scout).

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

## (game) the gunplay node whose `ads` / `aiming` drive the blend; the camera written only when this is on
var ads_source: Object = null
var drive_camera := true

var ads_blend: float = 0.0
var is_ads: bool = false
var current_spread_deg: float = 2.6

var _shot_index: int = 0
var _time_since_shot: float = 999.0
var _target_recoil := Vector2.ZERO # x = yaw deg, y = pitch deg
var _current_recoil := Vector2.ZERO
var _bloom_deg: float = 0.0
var _weapon_kick_z: float = 0.0
var _rng := RandomNumberGenerator.new()

## (game) the four feels of his checklist, by this game's weapon frames (weapons.gd FRAMES)
const FAMILY := {
	"AUTO": "auto", "PULSE": "auto", "FUSION": "auto",
	"SMG": "spray", "LMG": "spray", "MINIGUN": "spray", "TRACE": "spray", "AUTO_SHOTGUN": "spray",
	"SIDEARM": "scout", "PISTOL": "scout", "MARKSMAN": "scout", "SNIPER": "scout", "HEAVY_SNIPER": "scout",
	"RAILGUN": "scout", "BOW": "scout",
	"SHOTGUN": "heavy", "COMBAT_SHOTGUN": "heavy", "HEAVY": "heavy", "ROCKET": "heavy", "GL": "heavy",
}
## his numbers: scout / lever "strong single-shot vertical kick (2.5–3.8°), fast return_speed (10–14), very tight
## ads_spread_deg (0.05–0.15°)"; auto / pulse "steady initial climb (1.2–1.5°), subtle horizontal S-curve, moderate
## snappiness (16–20)" (his default pattern); SMG / heavy MG "faster horizontal jitter, higher bloom_per_shot_deg,
## slightly lower ads_recoil_mult to reward bursting"
const KICK_DEG := { "PISTOL": 2.5, "SIDEARM": 3.2, "MARKSMAN": 2.8, "BOW": 2.5, "SNIPER": 3.6, "HEAVY_SNIPER": 3.8,
	"RAILGUN": 3.8, "SHOTGUN": 3.4, "COMBAT_SHOTGUN": 3.0, "HEAVY": 3.6, "ROCKET": 3.8, "GL": 3.2 }

func _init() -> void:
	_rng.seed = 26

func _ready() -> void:
	# a node of the scene on its own (his use) steps itself; gunplay steps it from its own step
	set_process(ads_source == null)

## (game) load a weapon frame's pattern and feel; `hip_deg` / `ads_deg` are the gun's own spread cone in degrees
func configure(frame: String, hip_deg := -1.0, ads_deg := -1.0) -> void:
	var fam := String(FAMILY.get(frame, "auto"))
	match fam:
		"scout", "heavy":
			var k: float = float(KICK_DEG.get(frame, 3.0))
			recoil_pattern = [Vector2(0.0, k), Vector2(0.25, k * 0.95), Vector2(-0.25, k * 0.9)]
			random_jitter_deg = Vector2(0.22, 0.18)
			snappiness = 20.0
			return_speed = 12.0
			recovery_delay = 0.12
			ads_recoil_mult = 0.68
			bloom_per_shot_deg = 0.6 if fam == "heavy" else 0.3
			max_bloom_deg = 2.4
		"spray":
			recoil_pattern = [Vector2(0.0, 0.95), Vector2(0.35, 1.0), Vector2(-0.45, 1.05), Vector2(0.55, 0.9),
				Vector2(-0.6, 0.85), Vector2(0.5, 0.8), Vector2(-0.5, 0.75), Vector2(0.45, 0.7)]
			random_jitter_deg = Vector2(0.4, 0.16)
			snappiness = 18.0
			return_speed = 7.5
			recovery_delay = 0.16
			ads_recoil_mult = 0.55
			bloom_per_shot_deg = 0.65
			max_bloom_deg = 3.6
		_:
			recoil_pattern = [Vector2(0.0, 1.35), Vector2(0.15, 1.45), Vector2(-0.20, 1.50), Vector2(0.35, 1.30),
				Vector2(0.55, 1.15), Vector2(0.40, 1.05), Vector2(-0.30, 1.00), Vector2(-0.55, 0.95)]
			random_jitter_deg = Vector2(0.18, 0.14)
			snappiness = 18.0
			return_speed = 7.5
			recovery_delay = 0.16
			ads_recoil_mult = 0.68
			bloom_per_shot_deg = 0.45
			max_bloom_deg = 3.2
	if hip_deg >= 0.0:
		hip_spread_deg = hip_deg
	if ads_deg >= 0.0:
		ads_spread_deg = ads_deg
	_shot_index = 0
	_bloom_deg = 0.0

func _process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	# (game) the blend from the gun's own sights when gunplay drives it
	if ads_source != null:
		is_ads = bool(ads_source.get("aiming"))
	elif InputMap.has_action("aim_down_sights"):
		is_ads = Input.is_action_pressed("aim_down_sights")
	_time_since_shot += delta

	# 1. Smooth ADS blend (position + FOV)
	var target_blend := 1.0 if is_ads else 0.0
	if ads_source != null:
		ads_blend = float(ads_source.get("ads"))
	else:
		ads_blend = lerpf(ads_blend, target_blend, clampf(delta * ads_speed, 0.0, 1.0))

	if weapon_pivot:
		var base_pos := hip_position.lerp(ads_position, ads_blend)
		_weapon_kick_z = lerpf(_weapon_kick_z, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		weapon_pivot.position = base_pos + Vector3(0.0, 0.0, _weapon_kick_z)
	else:
		_weapon_kick_z = lerpf(_weapon_kick_z, 0.0, clampf(delta * 16.0, 0.0, 1.0))

	if camera and drive_camera:
		camera.fov = lerpf(hip_fov, ads_fov, ads_blend)

	# 2. Spring recoil toward target, then recover after firing stops
	if _time_since_shot > recovery_delay:
		_target_recoil = _target_recoil.lerp(Vector2.ZERO, clampf(delta * return_speed, 0.0, 1.0))
		_bloom_deg = maxf(_bloom_deg - delta * 6.5, 0.0)
		if _target_recoil.length() < 0.05:
			_shot_index = 0

	_current_recoil = _current_recoil.lerp(_target_recoil, clampf(delta * snappiness, 0.0, 1.0))

	if camera and drive_camera:
		camera.rotation_degrees.x = _current_recoil.y
		camera.rotation_degrees.y = _current_recoil.x

	# 3. Update active spread for raycast/projectile weapons
	var base_spread := lerpf(hip_spread_deg, ads_spread_deg, ads_blend)
	current_spread_deg = base_spread + _bloom_deg

func register_shot() -> void:
	_time_since_shot = 0.0

	var step_v := Vector2(0.0, 1.2)
	if not recoil_pattern.is_empty():
		step_v = recoil_pattern[mini(_shot_index, recoil_pattern.size() - 1)]
	_shot_index += 1

	var jitter := Vector2(
		_rng.randf_range(-random_jitter_deg.x, random_jitter_deg.x),
		_rng.randf_range(-random_jitter_deg.y, random_jitter_deg.y)
	)
	var mult := lerpf(1.0, ads_recoil_mult, ads_blend)

	_target_recoil += (step_v + jitter) * mult
	_weapon_kick_z = clampf(_weapon_kick_z + 0.045 * mult, 0.0, 0.11)
	_bloom_deg = minf(_bloom_deg + bloom_per_shot_deg * mult, max_bloom_deg)

func get_look_sensitivity_multiplier() -> float:
	return lerpf(1.0, ads_sens_mult, ads_blend)

func get_spread_direction(forward: Vector3) -> Vector3:
	var spread_rad := deg_to_rad(current_spread_deg)
	var rx := _rng.randf_range(-spread_rad, spread_rad)
	var ry := _rng.randf_range(-spread_rad, spread_rad)
	return forward.rotated(Vector3.RIGHT, ry).rotated(Vector3.UP, rx).normalized()

## (game) the bloom alone, in degrees (gunplay widens the gun's own spread by it)
func bloom_deg() -> float:
	return _bloom_deg
