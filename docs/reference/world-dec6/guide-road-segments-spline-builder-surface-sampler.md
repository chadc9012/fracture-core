Here is a starter Godot 4 setup for designing every drivable surface—city streets, crosswalks, alleyways, highways, on/off-ramps, dirt roads, trails, and bridges—using a shared RoadSegmentResource definition, a Path3D ribbon & prop/crosswalk/bridge builder, and a surface-query helper that ties into your player_foot_controller.gd, vehicle_arcade_controller.gd, surface_audio_fx.gd, and vehicle_surface_state.gd.
1. Drivable Surface & Road Segment Resource (res://scripts/roads/road_segment_data.gd)
Use one resource per road archetype (CITY_STREET, HIGHWAY, RAMP_ON_OFF, ALLEYWAY, DIRT_ROAD, TRAIL, BRIDGE) so width, banking/cant, lane count, grip/drag modifiers, mud rate, and surface tag ("asphalt", "dirt", "mud", "metal", "wood") stay consistent across geometry, physics, and audio.
GDScript
class_name RoadSegmentData
extends Resource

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
2. Spline Road, Bridge, Crosswalk & Guardrail Builder (res://scripts/roads/road_spline_builder.gd)
Attach this to a Node3D with a Path3D child. It generates a clean, smooth ribbon mesh along the Curve3D (supporting highways, ramps, dirt roads, trails, and bridges), and places crosswalk quads or bridge side-rails/piers along baked distances.
GDScript
@tool
extends Node3D

@export var path_3d: Path3D
@export var road_data: RoadSegmentData
@export var step_length: float = 4.0
@export var rebuild_now: bool = false:
	set(value):
		if value:
			rebuild_now = false
			rebuild_road()

var _road_mesh_inst: MeshInstance3D
var _props_root: Node3D

func _ready() -> void:
	if not Engine.is_editor_hint():
		rebuild_road()

func rebuild_road() -> void:
	if path_3d == null or path_3d.curve == null or road_data == null:
		return
	var curve := path_3d.curve
	var length := curve.get_baked_length()
	if length < 0.5:
		return

	_ensure_containers()
	_clear_children(_props_root)

	var segments := maxi(int(ceil(length / maxf(step_length, 0.5))), 1)
	var half_w := road_data.road_width * 0.5
	var bank_rad := deg_to_rad(road_data.bank_angle_deg)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var dist := t * length
		var local_pt := curve.sample_baked(dist, true)
		var xf := path_3d.transform * curve.sample_baked_with_rotation(dist, true)
		var center := local_pt

		var tangent := xf.basis.z.normalized()
		var right := Vector3.UP.cross(tangent).normalized()
		if right.length_squared() < 0.001:
			right = Vector3.RIGHT
		right = right.rotated(tangent, bank_rad).normalized()
		var up := right.cross(tangent).normalized()

		var left_pt := center - right * half_w
		var right_pt := center + right * half_w

		var v_coord := dist / maxf(road_data.road_width, 1.0)
		st.set_uv(Vector2(0.0, v_coord))
		st.set_normal(up)
		st.add_vertex(left_pt)

		st.set_uv(Vector2(1.0, v_coord))
		st.set_normal(up)
		st.add_vertex(right_pt)

	for i in range(segments):
		var row := i * 2
		var next_row := (i + 1) * 2
		st.add_index(row)
		st.add_index(next_row)
		st.add_index(row + 1)

		st.add_index(row + 1)
		st.add_index(next_row)
		st.add_index(next_row + 1)

	st.generate_tangents()
	var mesh := st.commit()
	_road_mesh_inst.mesh = mesh
	_road_mesh_inst.material_override = road_data.road_material

	if road_data.has_crosswalks:
		_build_crosswalks(curve, length, half_w, bank_rad)
	if road_data.has_bridge_rails:
		_build_bridge_rails(curve, length, half_w, bank_rad)

func _build_crosswalks(curve: Curve3D, length: float, half_w: float, bank_rad: float) -> void:
	var cw_len := 3.2
	var d := maxf(road_data.crosswalk_spacing * 0.5, 8.0)
	while d < length - 6.0:
		var pt := curve.sample_baked(d, true)
		var xf := path_3d.transform * curve.sample_baked_with_rotation(d, true)
		var tangent := xf.basis.z.normalized()
		var right := Vector3.UP.cross(tangent).normalized().rotated(tangent, bank_rad).normalized()
		var up := right.cross(tangent).normalized()

		var quad_inst := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(road_data.road_width * 0.92, cw_len)
		quad_inst.mesh = plane
		if road_data.crosswalk_material != null:
			quad_inst.material_override = road_data.crosswalk_material

		var basis := Basis(right, up, tangent)
		quad_inst.transform = Transform3D(basis, pt + up * 0.03)
		_props_root.add_child(quad_inst)
		d += maxf(road_data.crosswalk_spacing, 12.0)

func _build_bridge_rails(curve: Curve3D, length: float, half_w: float, bank_rad: float) -> void:
	var rail_h := 1.05
	var step := maxf(step_length, 3.0)
	var count := maxi(int(ceil(length / step)), 1)
	for side_sign in [-1.0, 1.0]:
		var rail_st := SurfaceTool.new()
		rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(count + 1):
			var dist := (float(i) / float(count)) * length
			var pt := curve.sample_baked(dist, true)
			var xf := path_3d.transform * curve.sample_baked_with_rotation(dist, true)
			var tangent := xf.basis.z.normalized()
			var right := Vector3.UP.cross(tangent).normalized().rotated(tangent, bank_rad).normalized()
			var up := right.cross(tangent).normalized()

			var base_edge := pt + right * (side_sign * (half_w - 0.2))
			rail_st.set_normal(right * -side_sign)
			rail_st.add_vertex(base_edge)
			rail_st.add_vertex(base_edge + up * rail_h)

		for i in range(count):
			var r := i * 2
			var nr := (i + 1) * 2
			rail_st.add_index(r)
			rail_st.add_index(nr)
			rail_st.add_index(r + 1)
			rail_st.add_index(r + 1)
			rail_st.add_index(nr)
			rail_st.add_index(nr + 1)

		var rail_mesh := MeshInstance3D.new()
		rail_mesh.mesh = rail_st.commit()
		_props_root.add_child(rail_mesh)

func _ensure_containers() -> void:
	if _road_mesh_inst == null:
		_road_mesh_inst = get_node_or_null("RoadRibbonMesh") as MeshInstance3D
	if _road_mesh_inst == null:
		_road_mesh_inst = MeshInstance3D.new()
		_road_mesh_inst.name = "RoadRibbonMesh"
		add_child(_road_mesh_inst)

	if _props_root == null:
		_props_root = get_node_or_null("RoadProps") as Node3D
	if _props_root == null:
		_props_root = Node3D.new()
		_props_root.name = "RoadProps"
		add_child(_props_root)

func _clear_children(parent: Node) -> void:
	for c in parent.get_children():
		c.queue_free()
3. Surface Sampler for Grip, Mud, Footsteps & Audio (res://scripts/roads/drivable_surface_sampler.gd)
Attach this to a Node3D on a player or vehicle to raycast downward (ray_length = 2.4), resolve either a RoadSegmentData parent or a surface metadata/group tag ("asphalt", "dirt", "mud", "gravel", "wood", "metal"), and return traction/mud/audio values cleanly.
GDScript
extends Node3D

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
Design Guidelines by Drivable Type
Highways & On/Off-Ramps: Keep curve control handles long and smooth (bank_angle_deg = 3°–6° on sweeping curves), use wider road_width (14–22 m) for highways and 7–9 m for ramps, and ensure ramp entry/exit heights match the highway/street elevation smoothly.
City Streets, Crosswalks & Alleyways: Use 8–12 m width for streets (has_crosswalks = true near intersections), narrow 3.5–5 m width with tight building/wall clearances for alleyways, and keep curb heights low (0.12–0.18 m) so vehicles can mount curbs or sidewalks cleanly.
Dirt Roads, Trails & Bridges: Lower grip_multiplier (0.55–0.85) and raise mud_gain_multiplier on trails/dirt roads so off-roaders and dirt bikes feel distinct from pavement, while bridges (has_bridge_rails = true) keep clear span approaches so vehicles don't snag on deck ends.