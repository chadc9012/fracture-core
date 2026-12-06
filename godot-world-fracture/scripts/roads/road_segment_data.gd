class_name RoadSegmentData
extends Resource
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-road-segments-spline-builder-surface-sampler.md), as given.

enum RoadKind {
	CITY_STREET,
	HIGHWAY,
	RAMP_ON_OFF,
	ALLEYWAY,
	DIRT_ROAD,
	TRAIL,
	BRIDGE
}

@export var id: String = "city_street_01"
@export var road_kind: RoadKind = RoadKind.CITY_STREET
@export var surface_tag: String = "asphalt"
@export var road_width: float = 10.0
@export var shoulder_width: float = 1.5
@export var lane_count: int = 2
@export var bank_angle_deg: float = 0.0
@export var grip_multiplier: float = 1.0
@export var top_speed_multiplier: float = 1.0
@export var mud_gain_multiplier: float = 0.0
@export var has_crosswalks: bool = false
@export var crosswalk_spacing: float = 55.0
@export var has_bridge_rails: bool = false
@export var road_material: Material
@export var crosswalk_material: Material
