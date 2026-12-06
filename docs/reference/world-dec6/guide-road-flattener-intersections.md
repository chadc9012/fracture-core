Here is a starter Godot 4 setup covering both:
Road & Trail Terrain Height-Flattening / Embankment Helper (road_terrain_flattener.gd) to sample a Path3D curve and compute target ground heights + blend falloff along highways, ramps, dirt roads, trails, and bridges so roads sit flush without floating or clipping.
Intersection & Traffic / Waypoint Flow Controller (road_intersection_controller.gd) to cycle signal states (GO, CAUTION, STOP) and manage connected road branches/waypoints for streets, crosswalks, and highways.
1. Road & Trail Terrain Height/Embankment Helper (res://scripts/roads/road_terrain_flattener.gd)
Attach this to a Node3D alongside a Path3D and RoadSegmentData. It provides sample_target_road_height(world_pos)—which returns the closest road elevation, blend weight (0.0 outside the road + embankment falloff, 1.0 on the roadbed), and surface tag—so your terrain shader, scatter placement, or heightmap/mesh flattener can seat roads, dirt trails, and bridge approaches cleanly.
GDScript
extends Node3D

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
2. Intersection Signal & Waypoint Route Controller (res://scripts/roads/road_intersection_controller.gd)
Attach this to a Node3D at street intersections, highway merges, or crosswalk hubs. It cycles traffic phases across approach groups (NORTH_SOUTH, EAST_WEST, PED_CROSSWALK) and exposes get_next_waypoint(...) so AI drivers or traffic/bounty markers can pick connected routes smoothly.
GDScript
extends Node3D

enum Phase {
	NS_GO,
	NS_CAUTION,
	EW_GO,
	EW_CAUTION
}

signal phase_changed(new_phase: Phase)

@export var ns_go_duration: float = 10.0
@export var caution_duration: float = 2.5
@export var ew_go_duration: float = 10.0
@export var outgoing_waypoints: Array[Marker3D] = []

var current_phase: Phase = Phase.NS_GO
var _phase_timer: float = 0.0

func _ready() -> void:
	_phase_timer = ns_go_duration

func _process(delta: float) -> void:
	_phase_timer -= delta
	if _phase_timer > 0.0:
		return

	match current_phase:
		Phase.NS_GO:
			current_phase = Phase.NS_CAUTION
			_phase_timer = caution_duration
		Phase.NS_CAUTION:
			current_phase = Phase.EW_GO
			_phase_timer = ew_go_duration
		Phase.EW_GO:
			current_phase = Phase.EW_CAUTION
			_phase_timer = caution_duration
		Phase.EW_CAUTION:
			current_phase = Phase.NS_GO
			_phase_timer = ns_go_duration

	phase_changed.emit(current_phase)

func can_approach_proceed(approach_axis: String) -> bool:
	match approach_axis.to_lower():
		"ns", "north_south":
			return current_phase == Phase.NS_GO
		"ew", "east_west":
			return current_phase == Phase.EW_GO
		_:
			return true

func pick_next_waypoint(rng: RandomNumberGenerator = null) -> Marker3D:
	if outgoing_waypoints.is_empty():
		return null
	var valid: Array[Marker3D] = []
	for wp in outgoing_waypoints:
		if wp != null:
			valid.append(wp)
	if valid.is_empty():
		return null
	if rng != null:
		return valid[rng.randi_range(0, valid.size() - 1)]
	return valid[randi() % valid.size()]
Quick Integration Tips
Flattening & Ramps: Place Path3D control points with smooth in / out tangents so highway ramps, bridges, and mountain trails transition gradually between elevations without sharp kinks.
Crosswalks & Alleys: Pair has_crosswalks = true on RoadSegmentData with road_intersection_controller.gd at city blocks, and keep alleyway Path3D curves narrow with road_width around 3.5–5.0 m.