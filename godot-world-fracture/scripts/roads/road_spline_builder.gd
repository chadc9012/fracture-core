@tool
extends Node3D
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-road-segments-spline-builder-surface-sampler.md), as given.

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

			var base_edge: Vector3 = pt + right * (side_sign * (half_w - 0.2))  # (typed: Godot 4.6 cannot infer it from the untyped loop variable)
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
