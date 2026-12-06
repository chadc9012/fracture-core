extends Node3D
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-road-flattener-intersections.md), as given.

@export var path_3d: Path3D
@export var road_data: RoadSegmentData
@export var embankment_width: float = 8.0
@export var sample_step: float = 2.0

var _baked_points: PackedVector3Array = PackedVector3Array()

func _ready() -> void:
	rebuild_sample_cache()

func rebuild_sample_cache() -> void:
	_baked_points.clear()
	if path_3d == null or path_3d.curve == null:
		return
	var curve := path_3d.curve
	var total_len := curve.get_baked_length()
	if total_len <= 0.1:
		return

	var count := maxi(int(ceil(total_len / maxf(sample_step, 0.25))), 1)
	for i in range(count + 1):
		var dist := minf((float(i) / float(count)) * total_len, total_len)
		_baked_points.append(path_3d.to_global(curve.sample_baked(dist, true)))

func sample_target_road_height(world_pos: Vector3) -> Dictionary:
	if _baked_points.is_empty():
		rebuild_sample_cache()
	if _baked_points.is_empty():
		return {"valid": false, "height": world_pos.y, "weight": 0.0, "surface_tag": "asphalt"}

	var best_pt := _baked_points[0]
	var best_dist_sq := world_pos.distance_squared_to(best_pt)
	for pt in _baked_points:
		var d_sq := world_pos.distance_squared_to(pt)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_pt = pt

	var horiz_dist := Vector2(world_pos.x - best_pt.x, world_pos.z - best_pt.z).length()
	var half_road := (road_data.road_width * 0.5) if road_data != null else 5.0
	var shoulder := road_data.shoulder_width if road_data != null else 1.5
	var inner_radius := half_road + shoulder
	var outer_radius := inner_radius + maxf(embankment_width, 0.5)

	var weight := 0.0
	if horiz_dist <= inner_radius:
		weight = 1.0
	elif horiz_dist < outer_radius:
		var t := 1.0 - ((horiz_dist - inner_radius) / (outer_radius - inner_radius))
		weight = t * t * (3.0 - 2.0 * t) # smoothstep

	var tag := road_data.surface_tag if road_data != null else "asphalt"
	return {
		"valid": true,
		"height": best_pt.y,
		"weight": weight,
		"surface_tag": tag
	}
