extends Area3D
## A transparent pressure tunnel / airlock threshold (owner's code, Dec 6 15:27): crossing it switches the district and the
## water. Added `radius` + `step(pos)` because the on-foot operator is not a physics body, so body_entered never fires for it.

signal habitat_state_changed(in_water: bool, tunnel_id: String)

@export var tunnel_id: String = "central_to_harbor_tunnel"
@export var target_district_id: String = "abyssal_harbor"
const _Districts := preload("res://scripts/world/thalassia_district_manager.gd")
@export var district_manager: _Districts
@export var sets_open_water_physics: bool = false
@export var fog_density_override: float = 0.012
@export var water_tint_override: Color = Color(0.03, 0.28, 0.42, 1.0)
@export var world_environment: WorldEnvironment
@export var radius: float = 4.0
var _inside := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if district_manager != null and target_district_id != "":
		district_manager.enter_district(target_district_id)

	if "in_water" in body:
		body.in_water = sets_open_water_physics

	if world_environment != null and world_environment.environment != null:
		var env := world_environment.environment
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = fog_density_override
		env.volumetric_fog_albedo = water_tint_override

	habitat_state_changed.emit(sets_open_water_physics, tunnel_id)

## called each frame with the operator: fires once per crossing
func step(body: Node3D) -> void:
	var d := Vector2(body.position.x - position.x, body.position.z - position.z).length()
	var near := d < radius and absf(body.position.y - position.y) < 4.0
	if near and not _inside:
		_on_body_entered(body)
	_inside = near
