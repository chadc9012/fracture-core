@tool
class_name PathRoadBuilder
extends Path3D

@export var target_mesh_instance: MeshInstance3D
@export var road_material: Material
@export var curb_material: Material
@export var shoulder_material: Material

@export var road_width: float = 10.0
@export var step_length: float = 1.5
@export var tile_length_meters: float = 10.0

@export_group("Curbs & Shoulders")
@export var generate_curbs: bool = true
@export var curb_width: float = 0.22
@export var curb_height: float = 0.16
@export var generate_shoulders: bool = true
@export var shoulder_width: float = 2.2
@export var shoulder_drop: float = 0.04

@export var auto_rebuild_collision: bool = true

@export var rebuild_now: bool = false:
	set(value):
		if value:
			rebuild_now = false
			build_road_mesh()

func build_road_mesh() -> void:
	if curve == null or target_mesh_instance == null:
		return

	var total_len := curve.get_baked_length()
	if total_len <= 0.01:
		return

	var distances: Array[float] = []
	var d := 0.0
	while d < total_len:
		distances.append(d)
		d += maxf(step_length, 0.1)
	if distances.is_empty() or total_len - distances[-1] > 0.01:
		distances.append(total_len)

	var half_w := road_width * 0.5
	var rings: Array[Dictionary] = []

	for dist in distances:
		var pos := curve.sample_baked(dist)
		var ahead_d := minf(dist + 0.25, total_len)
		var behind_d := maxf(dist - 0.25, 0.0)
		var tangent := (curve.sample_baked(ahead_d) - curve.sample_baked(behind_d)).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.FORWARD

		var right := tangent.cross(Vector3.UP).normalized()
		if right.length_squared() < 0.0001:
			right = Vector3.RIGHT
		var up := right.cross(tangent).normalized()

		var road_l := pos - right * half_w
		var road_r := pos + right * half_w

		var curb_l_top := road_l + up * curb_height
		var curb_l_outer := road_l - right * curb_width + up * curb_height
		var curb_l_base := road_l - right * curb_width

		var curb_r_top := road_r + up * curb_height
		var curb_r_outer := road_r + right * curb_width + up * curb_height
		var curb_r_base := road_r + right * curb_width

		var outer_start_l := curb_l_base if generate_curbs else road_l
		var outer_start_r := curb_r_base if generate_curbs else road_r

		var shoulder_l_end := outer_start_l - right * shoulder_width - up * shoulder_drop
		var shoulder_r_end := outer_start_r + right * shoulder_width - up * shoulder_drop

		rings.append({
			"v": dist / maxf(tile_length_meters, 0.01),
			"up": up,
			"right": right,
			"road_l": road_l,
			"road_r": road_r,
			"curb_l_top": curb_l_top,
			"curb_l_outer": curb_l_outer,
			"curb_l_base": curb_l_base,
			"curb_r_top": curb_r_top,
			"curb_r_outer": curb_r_outer,
			"curb_r_base": curb_r_base,
			"shoulder_l_start": outer_start_l,
			"shoulder_l_end": shoulder_l_end,
			"shoulder_r_start": outer_start_r,
			"shoulder_r_end": shoulder_r_end,
		})

	var mesh := ArrayMesh.new()

	# Surface 0: Road deck
	var st_road := SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size() - 1):
		var r0: Dictionary = rings[i]
		var r1: Dictionary = rings[i + 1]
		_add_strip_quad(
			st_road,
			r0["road_l"], r0["road_r"],
			r1["road_l"], r1["road_r"],
			r0["up"], r1["up"],
			float(r0["v"]), float(r1["v"])
		)
	st_road.generate_tangents()
	st_road.commit(mesh)

	# Surface 1: Curbs (inner riser, top cap, outer face)
	if generate_curbs:
		var st_curb := SurfaceTool.new()
		st_curb.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(rings.size() - 1):
			var r0: Dictionary = rings[i]
			var r1: Dictionary = rings[i + 1]
			var v0: float = float(r0["v"])
			var v1: float = float(r1["v"])

			# Left curb inner wall, top, outer wall
			_add_strip_quad(st_curb, r0["road_l"], r0["curb_l_top"], r1["road_l"], r1["curb_l_top"], r0["right"], r1["right"], v0, v1)
			_add_strip_quad(st_curb, r0["curb_l_top"], r0["curb_l_outer"], r1["curb_l_top"], r1["curb_l_outer"], r0["up"], r1["up"], v0, v1)
			_add_strip_quad(st_curb, r0["curb_l_outer"], r0["curb_l_base"], r1["curb_l_outer"], r1["curb_l_base"], -r0["right"], -r1["right"], v0, v1)

			# Right curb inner wall, top, outer wall
			_add_strip_quad(st_curb, r0["curb_r_top"], r0["road_r"], r1["curb_r_top"], r1["road_r"], -r0["right"], -r1["right"], v0, v1)
			_add_strip_quad(st_curb, r0["curb_r_outer"], r0["curb_r_top"], r1["curb_r_outer"], r1["curb_r_top"], r0["up"], r1["up"], v0, v1)
			_add_strip_quad(st_curb, r0["curb_r_base"], r0["curb_r_outer"], r1["curb_r_base"], r1["curb_r_outer"], r0["right"], r1["right"], v0, v1)
		st_curb.generate_tangents()
		st_curb.commit(mesh)

	# Surface 2: Left & right shoulders
	if generate_shoulders:
		var st_shoulder := SurfaceTool.new()
		st_shoulder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(rings.size() - 1):
			var r0: Dictionary = rings[i]
			var r1: Dictionary = rings[i + 1]
			var v0: float = float(r0["v"])
			var v1: float = float(r1["v"])

			_add_strip_quad(st_shoulder, r0["shoulder_l_end"], r0["shoulder_l_start"], r1["shoulder_l_end"], r1["shoulder_l_start"], r0["up"], r1["up"], v0, v1)
			_add_strip_quad(st_shoulder, r0["shoulder_r_start"], r0["shoulder_r_end"], r1["shoulder_r_start"], r1["shoulder_r_end"], r0["up"], r1["up"], v0, v1)
		st_shoulder.generate_tangents()
		st_shoulder.commit(mesh)

	target_mesh_instance.mesh = mesh
	if road_material != null and mesh.get_surface_count() > 0:
		target_mesh_instance.set_surface_override_material(0, road_material)
	if generate_curbs and curb_material != null and mesh.get_surface_count() > 1:
		target_mesh_instance.set_surface_override_material(1, curb_material)
	if generate_shoulders and shoulder_material != null:
		var shoulder_surf_idx := 2 if generate_curbs else 1
		if mesh.get_surface_count() > shoulder_surf_idx:
			target_mesh_instance.set_surface_override_material(shoulder_surf_idx, shoulder_material)
	_update_trimesh_collision(mesh)

func _add_strip_quad(
	st: SurfaceTool,
	a0: Vector3, b0: Vector3,
	a1: Vector3, b1: Vector3,
	n0: Vector3, n1: Vector3,
	v0: float, v1: float
) -> void:
	st.set_normal(n0)
	st.set_uv(Vector2(0.0, v0))
	st.add_vertex(a0)

	st.set_normal(n1)
	st.set_uv(Vector2(0.0, v1))
	st.add_vertex(a1)

	st.set_normal(n0)
	st.set_uv(Vector2(1.0, v0))
	st.add_vertex(b0)

	st.set_normal(n0)
	st.set_uv(Vector2(1.0, v0))
	st.add_vertex(b0)

	st.set_normal(n1)
	st.set_uv(Vector2(0.0, v1))
	st.add_vertex(a1)

	st.set_normal(n1)
	st.set_uv(Vector2(1.0, v1))
	st.add_vertex(b1)

func _update_trimesh_collision(mesh: ArrayMesh) -> void:
	if not auto_rebuild_collision or target_mesh_instance == null or mesh == null:
		return

	var faces := mesh.get_faces()
	if faces.is_empty():
		return

	var body := target_mesh_instance.get_node_or_null("RoadCollisionBody") as StaticBody3D
	if body == null:
		body = StaticBody3D.new()
		body.name = "RoadCollisionBody"
		target_mesh_instance.add_child(body)
		_set_editor_owner(body)

	var shape_node := body.get_node_or_null("RoadCollisionShape") as CollisionShape3D
	if shape_node == null:
		shape_node = CollisionShape3D.new()
		shape_node.name = "RoadCollisionShape"
		body.add_child(shape_node)
		_set_editor_owner(shape_node)

	var trimesh := shape_node.shape as ConcavePolygonShape3D
	if trimesh == null:
		trimesh = ConcavePolygonShape3D.new()
		shape_node.shape = trimesh

	trimesh.set_faces(faces)

func _set_editor_owner(node: Node) -> void:
	if Engine.is_editor_hint() and is_inside_tree():
		var root := get_tree().edited_scene_root
		if root != null:
			node.owner = root
