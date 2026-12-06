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
	ok(v.owner_road is ShaderMaterial and _shaders(v, "res://shaders/road_asphalt_markings.gdshader") > 0, "the Grand Prix road wears the owner's road shader (%d pieces)" % _shaders(v, "res://shaders/road_asphalt_markings.gdshader"))
	ok(is_equal_approx(float((v.owner_road as ShaderMaterial).get_shader_parameter("length_tile")), 0.5 / t.width), "its grain as long as it is wide")
	var road_mi: MeshInstance3D
	for m in v.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh and (m as MeshInstance3D).mesh.get_surface_count() > 0 and (m as MeshInstance3D).mesh.surface_get_material(0) == v.owner_road:
			road_mi = m
			break
	var uvs: PackedVector2Array = road_mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] if road_mi else PackedVector2Array()
	var umin := 9.0
	var umax := -9.0
	var vspan := 0.0
	for u in uvs:
		umin = minf(umin, u.x)
		umax = maxf(umax, u.y if false else u.x)
		vspan = maxf(vspan, u.y)
	ok(not uvs.is_empty() and is_equal_approx(umin, 0.0) and is_equal_approx(umax, 1.0) and vspan > 100.0, "UV.x 0..1 across, UV.y metres along (%.0f m)" % vspan)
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
	PackVenue.force_look = -1
	SeriesDress.DESKTOP = RenderingServer.get_current_rendering_method() == "forward_plus"
	print("venue look: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
