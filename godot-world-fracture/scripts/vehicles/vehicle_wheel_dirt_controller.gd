class_name VehicleWheelDirtController
extends Node3D
## The owner's wheel & dirt/mud controller, as he sent it (Dec 6).

signal surface_changed(new_surface_tag: String, grip_multiplier: float)

@export var vehicle_body: Node3D
@export var hull_mesh: MeshInstance3D
@export var hull_shader_material: ShaderMaterial
@export var shoreline_sampler: ShorelineSurfaceSampler
@export var wheel_hooks: Array[TrackEmitterHook] = []

@export_group("Dirt & Mud Accumulation")
@export_range(0.0, 1.0, 0.01) var dirt_amount: float = 0.0:
	set(v):
		dirt_amount = clampf(v, 0.0, 1.0)
		_apply_dirt_to_material()

@export var base_dirt_rate: float = 0.08
@export var wash_rate_in_water: float = 0.35
@export var mud_tint: Color = Color(0.22, 0.16, 0.10, 1.0)
@export var dry_sand_tint: Color = Color(0.68, 0.56, 0.36, 1.0)

var active_surface_tag: String = "asphalt"
var current_grip_multiplier: float = 1.0
var _accumulated_dirt_tint: Color = Color(0.22, 0.16, 0.10, 1.0)

func _ready() -> void:
	_apply_dirt_to_material()

## Call this per wheel from your suspension/raycast update when grounded
func update_wheel_contact(
	wheel_index: int,
	contact_pos: Vector3,
	contact_normal: Vector3,
	wheel_velocity: Vector3,
	delta: float
) -> Dictionary:
	var hook: TrackEmitterHook = null
	if wheel_index >= 0 and wheel_index < wheel_hooks.size():
		hook = wheel_hooks[wheel_index]

	var info: Dictionary
	if hook != null:
		info = hook.emit_at(contact_pos, contact_normal, wheel_velocity)
	elif shoreline_sampler != null:
		info = shoreline_sampler.get_shoreline_surface(contact_pos, contact_normal)
	else:
		info = {"tag": "dirt", "wetness": 0.0, "grip_mult": 0.75, "dirt_rate": 0.8}

	var tag: String = str(info.get("tag", "dirt"))
	var grip: float = float(info.get("grip_mult", 0.75))
	var rate: float = float(info.get("dirt_rate", 0.8))
	var wetness: float = float(info.get("wetness", 0.0))

	if tag != active_surface_tag:
		active_surface_tag = tag
		current_grip_multiplier = grip
		surface_changed.emit(active_surface_tag, current_grip_multiplier)

	var speed_factor := clampf(wheel_velocity.length() / 12.0, 0.15, 1.5)
	if tag == "submerged_sand":
		dirt_amount = maxf(dirt_amount - wash_rate_in_water * delta, 0.0)
	else:
		dirt_amount = minf(dirt_amount + base_dirt_rate * rate * speed_factor * delta, 1.0)

	var target_tint := dry_sand_tint.lerp(mud_tint, clampf(wetness + (0.45 if tag == "mud" else 0.0), 0.0, 1.0))
	_accumulated_dirt_tint = _accumulated_dirt_tint.lerp(target_tint, clampf(delta * 3.0, 0.0, 1.0))
	_apply_dirt_to_material()

	return info

## Call from your service/wash pad (like vehicle_bay_pad.gd) to clear buildup
func clean_vehicle(amount: float = 1.0) -> void:
	dirt_amount = maxf(dirt_amount - amount, 0.0)

func _apply_dirt_to_material() -> void:
	if hull_shader_material != null:
		hull_shader_material.set_shader_parameter("dirt_amount", dirt_amount)
		hull_shader_material.set_shader_parameter("dirt_color", _accumulated_dirt_tint)
	elif hull_mesh != null and hull_mesh.material_override is StandardMaterial3D:
		var mat := hull_mesh.material_override as StandardMaterial3D
		# Subtle darkening/roughness shift fallback if using a basic StandardMaterial3D
		mat.roughness = lerpf(0.32, 0.86, dirt_amount)
