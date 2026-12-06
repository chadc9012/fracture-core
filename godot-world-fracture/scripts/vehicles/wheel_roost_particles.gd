class_name WheelRoostParticles
extends GPUParticles3D
## The owner's surface-aware wheel roost / spray particles, as he sent it (Dec 6): dry sand dust, wet sand and mud clumps,
## grass flecks, water spray, by wheel speed and slip.

@export var min_emit_speed: float = 2.5
@export var max_emit_speed: float = 22.0

@export var dry_sand_color: Color = Color(0.82, 0.70, 0.46, 0.75)
@export var wet_sand_color: Color = Color(0.32, 0.25, 0.17, 0.85)
@export var mud_color: Color = Color(0.20, 0.14, 0.08, 0.90)
@export var grass_color: Color = Color(0.28, 0.42, 0.18, 0.80)
@export var water_spray_color: Color = Color(0.75, 0.94, 1.0, 0.70)

func update_roost(
	world_pos: Vector3,
	surface_normal: Vector3,
	wheel_speed: float,
	slip_ratio: float,
	surface_tag: String
) -> void:
	global_position = world_pos + surface_normal.normalized() * 0.08

	if surface_tag == "asphalt" or wheel_speed < min_emit_speed:
		emitting = false
		return

	emitting = true
	var speed_norm := clampf((wheel_speed - min_emit_speed) / maxf(max_emit_speed - min_emit_speed, 0.01), 0.0, 1.0)
	var intensity := clampf(speed_norm * 0.7 + clampf(slip_ratio, 0.0, 1.0) * 0.6, 0.15, 1.0)

	amount_ratio = clampf(0.2 + intensity * 0.8, 0.2, 1.0)

	if process_material is ParticleProcessMaterial:
		var mat := process_material as ParticleProcessMaterial
		mat.color = _color_for_tag(surface_tag)
		mat.initial_velocity_min = 1.5 * intensity
		mat.initial_velocity_max = 6.5 * intensity

func _color_for_tag(tag: String) -> Color:
	match tag:
		"wet_sand":
			return wet_sand_color
		"mud":
			return mud_color
		"submerged_sand":
			return water_spray_color
		"coastal_grass":
			return grass_color
		_:
			return dry_sand_color
