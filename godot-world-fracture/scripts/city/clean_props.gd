extends RefCounted
## Clean street props in place of Meshy ones that came out broken (owner, Nov 28: "some street poles … don't render"):
## the street lamp's texture was grey with white flecks and its mesh lumpy, so from a few metres the posts read as black
## static. street_slice.gd and stage.gd place these instead.

## a street lamp post built clean (Nov 28): the Meshy lamp's mesh itself is lumpy (its silhouette frays into holes), so
## no finish could save it. A tapered steel pole on a plinth, a slim arm out over the road and an LED head whose lens
## glows warm at night — one mesh of two surfaces, built once. +X is the arm's side; 6.6 m tall.
static var _lamp: ArrayMesh
static var _lens_day: StandardMaterial3D
static var _lens_night: StandardMaterial3D

static func lamp_mesh() -> ArrayMesh:
	if _lamp:
		return _lamp
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.21, 0.23)
	steel.metallic = 0.55
	steel.roughness = 0.38
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.075
	pole.bottom_radius = 0.11
	pole.height = 6.4
	pole.radial_segments = 12
	st.append_from(pole, 0, Transform3D(Basis(), Vector3(0, 3.2 + 0.45, 0)))
	var plinth := CylinderMesh.new()
	plinth.top_radius = 0.16
	plinth.bottom_radius = 0.2
	plinth.height = 0.5
	plinth.radial_segments = 12
	st.append_from(plinth, 0, Transform3D(Basis(), Vector3(0, 0.25, 0)))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.1
	collar.bottom_radius = 0.1
	collar.height = 0.18
	collar.radial_segments = 12
	st.append_from(collar, 0, Transform3D(Basis(), Vector3(0, 2.6, 0)))
	# the arm: rises a little as it reaches out, 1.7 m
	var arm := CylinderMesh.new()
	arm.top_radius = 0.045
	arm.bottom_radius = 0.06
	arm.height = 1.75
	arm.radial_segments = 8
	st.append_from(arm, 0, Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.12), Vector3(0.85, 6.72, 0)))
	var head := BoxMesh.new()
	head.size = Vector3(0.78, 0.12, 0.3)
	st.append_from(head, 0, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(1.72, 6.86, 0)))
	st.generate_normals()
	_lamp = st.commit()
	_lamp.surface_set_material(0, steel)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lens := BoxMesh.new()
	lens.size = Vector3(0.62, 0.02, 0.22)
	st2.append_from(lens, 0, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(1.73, 6.79, 0)))
	st2.commit(_lamp)
	_lens_day = StandardMaterial3D.new()
	_lens_day.albedo_color = Color(0.85, 0.85, 0.8)
	_lens_day.roughness = 0.2
	_lens_night = StandardMaterial3D.new()
	_lens_night.albedo_color = Color(1.0, 0.9, 0.75)
	_lens_night.emission_enabled = true
	_lens_night.emission = Color(1.0, 0.74, 0.45)
	_lens_night.emission_energy_multiplier = 6.0
	_lamp.surface_set_material(1, _lens_day)
	return _lamp

## a lamp post node: the arm reaches toward `toward_x` (the road's side), lens lit at night
static func lamp_post(night: bool, arm_dir_x: float) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = lamp_mesh()
	mi.set_surface_override_material(1, _lens_night if night else _lens_day)
	mi.rotation.y = 0.0 if arm_dir_x >= 0.0 else PI
	return mi
