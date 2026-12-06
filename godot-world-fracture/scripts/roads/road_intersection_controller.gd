extends Node3D
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-road-flattener-intersections.md), as given.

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
