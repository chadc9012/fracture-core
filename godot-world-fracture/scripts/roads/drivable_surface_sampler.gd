extends Node3D
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-road-segments-spline-builder-surface-sampler.md), as given.

@export var ray_length: float = 2.4
@export var collision_mask: int = 1
@export var default_surface_tag: String = "asphalt"

func sample_surface(from_pos: Vector3 = global_position) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var to_pos := from_pos + Vector3.DOWN * ray_length
	var query := PhysicsRayQueryParameters3D.create(from_pos + Vector3.UP * 0.25, to_pos, collision_mask)
	var hit := space.intersect_ray(query)

	if hit.is_empty():
		return {
			"hit": false,
			"surface_tag": default_surface_tag,
			"grip_multiplier": 1.0,
			"speed_multiplier": 1.0,
			"mud_gain_multiplier": 0.0,
			"normal": Vector3.UP
		}

	var collider: Object = hit.get("collider")
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var road_cfg := _find_road_data(collider)
	if road_cfg != null:
		return {
			"hit": true,
			"surface_tag": road_cfg.surface_tag,
			"grip_multiplier": road_cfg.grip_multiplier,
			"speed_multiplier": road_cfg.top_speed_multiplier,
			"mud_gain_multiplier": road_cfg.mud_gain_multiplier,
			"normal": normal
		}

	var tag := default_surface_tag
	if collider is Node:
		var n := collider as Node
		if n.has_meta("surface_tag"):
			tag = str(n.get_meta("surface_tag"))
		elif n.is_in_group(&"dirt_surface"):
			tag = "dirt"
		elif n.is_in_group(&"mud_surface"):
			tag = "mud"
		elif n.is_in_group(&"bridge_surface"):
			tag = "metal"

	var grip := 0.72 if tag == "dirt" else (0.52 if tag == "mud" else 1.0)
	var speed_mult := 0.88 if tag == "dirt" else (0.72 if tag == "mud" else 1.0)
	var mud_mult := 1.0 if tag == "mud" else (0.45 if tag == "dirt" else 0.0)

	return {
		"hit": true,
		"surface_tag": tag,
		"grip_multiplier": grip,
		"speed_multiplier": speed_mult,
		"mud_gain_multiplier": mud_mult,
		"normal": normal
	}

func _find_road_data(obj: Object) -> RoadSegmentData:
	if not (obj is Node):
		return null
	var cur: Node = obj as Node
	for _i in range(5):
		if cur == null:
			break
		if "road_data" in cur and cur.road_data is RoadSegmentData:
			return cur.road_data
		cur = cur.get_parent()
	return null
