class_name TrackEmitterHook
extends Node3D
## The owner's track emitter hook, as he sent it (Dec 6): one per wheel or foot.

@export var spawner: SurfaceTrackSpawner
@export var shoreline_sampler: ShorelineSurfaceSampler
@export var emitter_id: String = "wheel_fl"
@export var track_scale_override: Vector3 = Vector3.ZERO
@export var allowed_surfaces: PackedStringArray = PackedStringArray([
	"wet_sand", "dry_sand", "submerged_sand", "coastal_grass", "dirt", "mud"
])

func emit_at(world_pos: Vector3, ground_normal: Vector3, move_velocity: Vector3) -> Dictionary:
	var surface_info := {
		"tag": "dry_sand",
		"wetness": 0.0,
		"grip_mult": 0.75,
		"dirt_rate": 0.8
	}
	if shoreline_sampler != null:
		surface_info = shoreline_sampler.get_shoreline_surface(world_pos, ground_normal)

	var tag: String = str(surface_info.get("tag", "dry_sand"))
	if spawner != null and allowed_surfaces.has(tag) and move_velocity.length_squared() > 0.25:
		spawner.try_spawn_track(
			emitter_id,
			world_pos,
			ground_normal,
			move_velocity.normalized(),
			tag,
			track_scale_override
		)

	return surface_info
