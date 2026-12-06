extends Area3D
## The submersible dock link from Thalassia to the Verdant Forest (owner's code, Dec 6 15:27); `radius` + `near()` added.

signal transit_requested(target_scene_or_zone: String, spawn_marker_name: String)

@export var route_id: String = "thalassia_to_verdant_forest"
@export var target_zone_id: String = "verdant_forest_dock"
@export var spawn_marker_name: String = "SubmersibleDockSpawn"
@export var requires_submersible: bool = false
@export var radius: float = 4.5

func trigger_transit(vehicle_or_player: Node3D) -> bool:
	if requires_submersible:
		var is_sub := ("is_submersible" in vehicle_or_player and bool(vehicle_or_player.is_submersible)) or ("max_boat_speed" in vehicle_or_player)
		if not is_sub:
			return false
	transit_requested.emit(target_zone_id, spawn_marker_name)
	return true

func near(body: Node3D) -> bool:
	return Vector2(body.position.x - position.x, body.position.z - position.z).length() < radius and absf(body.position.y - position.y) < 4.0
