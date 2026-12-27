extends RefCounted
## ELEVATED MONORAIL as a path-instanced kit (owner's Dec 26 plan for picture 04, Compatibility renderer): girder segments, piers
## with a flared capital, cyan light strips down the beam's outer face, and truss gantries that span the avenue — each part ONE
## MultiMesh, so the whole spine is a handful of draw calls however long the avenue. Visual only (no colliders).
##   MonorailKit.build(parent, beam_x, deck_y, z_from, z_to, opts) -> { "parts": {name: MultiMeshInstance3D}, "counts": {name: n} }
## opts: seg (girder length, 10), pier_every (30), gantry_every (90), span (street width the gantries cross, 22), cyan (Color).
const SEG := 10.0

static func _box(st: SurfaceTool, size: Vector3, at: Vector3) -> void:
	var h := size * 0.5
	var c := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	var faces := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
	for f in faces:
		var a: Vector3 = c[f[0]] + at
		var b: Vector3 = c[f[1]] + at
		var cc: Vector3 = c[f[2]] + at
		var d: Vector3 = c[f[3]] + at
		var n := (b - a).cross(cc - a).normalized()
		st.set_normal(n)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(cc)
		st.add_vertex(a)
		st.add_vertex(cc)
		st.add_vertex(d)

## a trapezoid girder: wide deck on top, narrower web under it, a lip at each edge (extruded along z, centred)
static func girder_mesh(length: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(2.4, 0.34, length), Vector3(0, 0.30, 0))        # the deck
	_box(st, Vector3(1.5, 0.52, length), Vector3(0, -0.12, 0))       # the web
	_box(st, Vector3(0.9, 0.22, length), Vector3(0, -0.49, 0))       # the bottom flange
	_box(st, Vector3(0.12, 0.30, length), Vector3(-1.14, 0.62, 0))   # parapet lips
	_box(st, Vector3(0.12, 0.30, length), Vector3(1.14, 0.62, 0))
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

## the lit strip along the beam's outer face (slanted look = a thin box raised on the deck edge)
static func strip_mesh(length: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0.07, 0.10, length - 0.2), Vector3(-1.22, 0.36, 0))
	_box(st, Vector3(0.07, 0.10, length - 0.2), Vector3(1.22, 0.36, 0))
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

static func pier_mesh(height: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(1.1, height - 0.9, 1.1), Vector3(0, -(height - 0.9) * 0.5 - 0.9, 0) + Vector3(0, 0.0, 0))
	_box(st, Vector3(2.6, 0.5, 1.9), Vector3(0, -0.65, 0))           # the flared capital the girder sits on
	_box(st, Vector3(1.6, 0.4, 1.4), Vector3(0, -1.05, 0))
	_box(st, Vector3(1.5, 0.5, 1.5), Vector3(0, -height + 0.25, 0))  # the foot
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

## a truss gantry over the avenue: two chords, posts and diagonals, `span` m wide, hung below the girder's level
static func gantry_mesh(span: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 1.6
	_box(st, Vector3(span, 0.16, 0.2), Vector3(0, 0, 0))
	_box(st, Vector3(span, 0.16, 0.2), Vector3(0, -h, 0))
	var n := int(span / 1.6)
	for i in range(n + 1):
		var x := -span * 0.5 + span * float(i) / float(n)
		_box(st, Vector3(0.1, h, 0.1), Vector3(x, -h * 0.5, 0))
		if i < n:
			var x2 := -span * 0.5 + span * (float(i) + 1.0) / float(n)
			var mid := (x + x2) * 0.5
			var dx := x2 - x
			var len := sqrt(dx * dx + h * h)
			# a diagonal: a thin box tilted about z (built by rotating its corners)
			var ang := atan2(h, dx) * (1.0 if i % 2 == 0 else -1.0)
			var t := Transform3D(Basis(Vector3(0, 0, 1), ang), Vector3(mid, -h * 0.5, 0))
			var sub := SurfaceTool.new()
			sub.begin(Mesh.PRIMITIVE_TRIANGLES)
			_box(sub, Vector3(len, 0.07, 0.07), Vector3.ZERO)
			var am := sub.commit()
			st.append_from(am, 0, t)
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

static func _mmi(mesh: Mesh, xforms: Array, name: String, parent: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name != "Strips" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func build(parent: Node3D, beam_x: float, deck_y: float, z0: float, z1: float, opts := {}) -> Dictionary:
	var seg: float = float(opts.get("seg", SEG))
	var pier_every: float = float(opts.get("pier_every", 30.0))
	var gantry_every: float = float(opts.get("gantry_every", 90.0))
	var span: float = float(opts.get("span", 22.0))
	var cyan: Color = opts.get("cyan", Color(0.2, 0.9, 1.0))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.62, 0.65, 0.7)
	steel.roughness = 0.5
	steel.metallic = 0.55
	var glow := StandardMaterial3D.new()
	glow.albedo_color = cyan * 0.3
	glow.emission_enabled = true
	glow.emission = cyan
	glow.emission_energy_multiplier = 3.0
	var root := Node3D.new()
	root.name = "Monorail"
	parent.add_child(root)
	var girders: Array = []
	var z := z0 + seg * 0.5
	while z < z1:
		girders.append(Transform3D(Basis.IDENTITY, Vector3(beam_x, deck_y, z)))
		z += seg
	var piers: Array = []
	var zp := z0 + pier_every * 0.5
	while zp < z1:
		piers.append(Transform3D(Basis.IDENTITY, Vector3(beam_x, deck_y - 0.6, zp)))
		zp += pier_every
	var gantries: Array = []
	var zg := z0 + gantry_every * 0.5
	while zg < z1:
		# centred across the avenue from the pier's side: span covers the road, hung 0.4 m under the deck
		gantries.append(Transform3D(Basis.IDENTITY, Vector3(beam_x + span * 0.5 - 1.0, deck_y - 0.9, zg)))
		zg += gantry_every
	var parts := {}
	parts["Girders"] = _mmi(girder_mesh(seg, steel), girders, "Girders", root)
	parts["Strips"] = _mmi(strip_mesh(seg, glow), girders, "Strips", root)
	parts["Piers"] = _mmi(pier_mesh(deck_y - 0.6, steel), piers, "Piers", root)
	parts["Gantries"] = _mmi(gantry_mesh(span, steel), gantries, "Gantries", root)
	return { "root": root, "parts": parts, "xforms": { "girders": girders, "piers": piers, "gantries": gantries }, "counts": { "girders": girders.size(), "piers": piers.size(), "gantries": gantries.size() } }
