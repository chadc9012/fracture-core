@tool
class_name PathRoadBuilder
extends Path3D

@export var target_mesh_instance: MeshInstance3D
@export var road_material: Material
@export var road_width: float = 10.0
@export var step_length: float = 1.5
@export var tile_length_meters: float = 10.0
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
		var normal := right.cross(tangent).normalized()

		rings.append({
			"left": pos - right * half_w,
			"right": pos + right * half_w,
			"normal": normal,
			"v": dist / maxf(tile_length_meters, 0.01)
		})

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(rings.size() - 1):
		var r0: Dictionary = rings[i]
		var r1: Dictionary = rings[i + 1]

		var l0: Vector3 = r0["left"]
		var r0_p: Vector3 = r0["right"]
		var n0: Vector3 = r0["normal"]
		var v0: float = r0["v"]

		var l1: Vector3 = r1["left"]
		var r1_p: Vector3 = r1["right"]
		var n1: Vector3 = r1["normal"]
		var v1: float = r1["v"]

		# Triangle 1: l0 -> l1 -> r0
		st.set_normal(n0)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(l0)

		st.set_normal(n1)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(l1)

		st.set_normal(n0)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(r0_p)

		# Triangle 2: r0 -> l1 -> r1
		st.set_normal(n0)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(r0_p)

		st.set_normal(n1)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(l1)

		st.set_normal(n1)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(r1_p)

	st.generate_tangents()
	var mesh := st.commit()
	target_mesh_instance.mesh = mesh
	if road_material != null:
		target_mesh_instance.material_override = road_material
