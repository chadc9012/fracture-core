extends Node
## The owner's shaders on the race tracks on computers (Dec 6 17:07): his road shader across the Grand Prix's carriageway
## (UV.x 0..1 edge to edge, UV.y metres along), his building grime shader on the stands, pit wall and barriers (boxes
## with metre UVs), rounded spectators in everyday colours, no flat team-colour garage fronts; the night city keeps the
## kit's wet road. The phone build is untouched.
##   godot --headless --path godot-world-fracture res://tests/racing/venue_look.tscn
## Prints "venue look: N failed".

const Track := preload("res://scripts/racing/track.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
const SeriesDress := preload("res://scripts/racing/series_dress.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _shaders(n: Node, path: String) -> int:
	var c := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (m as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader and (mat as ShaderMaterial).shader.resource_path == path:
				c += 1
	return c

func _run() -> void:
	# the phone first: nothing of this
	PackVenue.force_look = 0
	SeriesDress.DESKTOP = false
	var t := Track.new("wsc-nexus-grand-prix")
	var p := PackVenue.new()
	add_child(p)
	p.build(t)
	ok(p.owner_road == null and _shaders(p, "res://shaders/building_triplanar_grime.gdshader") == 0, "the phone keeps its look")
	p.queue_free()
	# computers
	PackVenue.force_look = 1
	SeriesDress.DESKTOP = true
	var v := PackVenue.new()
	add_child(v)
	v.build(t)
	var mi: MeshInstance3D = v.road_builder.get_node_or_null("OwnerRoad") if v.road_builder else null
	var mesh: Mesh = mi.mesh if mi else null
	ok(mesh != null and mesh.get_surface_count() == 3, "the owner's road builder lays the lap: deck, curbs, shoulders (%d surfaces)" % (mesh.get_surface_count() if mesh else 0))
	ok(mi != null and mi.get_surface_override_material(0) == v.owner_road and mi.get_surface_override_material(1) is ShaderMaterial, "his road shader on the deck, his grime shader on the curbs")
	var uvs: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] if mesh else PackedVector2Array()
	var vmax := 0.0
	for u in uvs:
		vmax = maxf(vmax, u.y)
	ok(vmax > t.length * 0.95 and vmax < t.length * 1.05, "UV.y is metres along the lap (%.0f of %.0f m)" % [vmax, t.length])
	ok(mi != null and mi.get_node_or_null("RoadCollisionBody") == null, "no collision on a race venue (the race reads the track)")
	ok(float((v.owner_road as ShaderMaterial).get_shader_parameter("length_tile")) > 0.1, "its grain fine along the road")
	var grime := _shaders(v.dress, "res://shaders/building_triplanar_grime.gdshader") if v.dress else 0
	ok(grime >= 3, "the owner's grime shader on the stands, walls and garages (%d surfaces)" % grime)
	var caps := 0
	for mm in v.dress.find_children("*", "MultiMeshInstance3D", true, false):
		if (mm as MultiMeshInstance3D).multimesh.mesh is CapsuleMesh:
			caps += (mm as MultiMeshInstance3D).multimesh.instance_count
	ok(caps > 200, "rounded spectators (%d)" % caps)
	var night := PackVenue.new()
	add_child(night)
	night.build(Track.new("wsc-skyline-showdown"))
	ok(night.owner_road == null and night.kit != null, "the night city keeps the kit's wet neon road")
	# his builder on its own, collision on (his default): one body however often it rebuilds, faces from every surface
	var pb: Path3D = load("res://scripts/world/path_road_builder.gd").new()
	var cv := Curve3D.new()
	cv.add_point(Vector3.ZERO)
	cv.add_point(Vector3(0, 0, -40), Vector3(0, 0, 10), Vector3(0, 0, -10))
	cv.add_point(Vector3(20, 0, -80))
	pb.curve = cv
	var tm := MeshInstance3D.new()
	pb.add_child(tm)
	add_child(pb)
	pb.set("target_mesh_instance", tm)
	pb.call("build_road_mesh")
	pb.call("build_road_mesh")
	var bodies := tm.get_children().filter(func(c): return c.name == "RoadCollisionBody")
	var shape: Shape3D = (bodies[0].get_node("RoadCollisionShape") as CollisionShape3D).shape if bodies.size() == 1 else null
	ok(bodies.size() == 1 and shape is ConcavePolygonShape3D and (shape as ConcavePolygonShape3D).get_faces().size() == tm.mesh.get_faces().size(), "his collision: one body after two rebuilds, the deck + curbs + shoulders in it")
	PackVenue.force_look = -1
	SeriesDress.DESKTOP = RenderingServer.get_current_rendering_method() == "forward_plus"
	print("venue look: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
