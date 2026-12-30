extends SceneTree
## each avenue block gets an occluder box (street_slice.gd _occlude); the box is inset from the walls. "occluders: N failed"
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var Slice := load("res://scripts/city/street_slice.gd") as GDScript
	var s: Vector3 = Slice.occluder_size(Vector3(18.0, 30.0, 14.0))
	ok(s == Vector3(16.0, 27.0, 12.0), "inset 1 m from each wall, 90 percent of the height %s" % str(s))
	ok(Slice.occluder_size(Vector3(1, 1, 1)).x >= 1.0, "never collapses")
	_run.call_deferred()
func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await process_frame
	main._open_street(false, "nexus", true)
	for i in 30:
		await process_frame
	var n := 0
	for o in main.find_children("*", "OccluderInstance3D", true, false):
		n += 1
	ok(n >= 6, "the Nexus avenue has an occluder per block (%d)" % n)
	ok(main.street != null and main.street.occluders == n, "the slice counted the same")
	var decals := 0
	var cables := 0
	var painted := 0
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("street_decal"):
			decals += 1
		if mi.name == "Cables":
			cables += 1
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader.resource_path.ends_with("layered_ground.gdshader"):
			painted += 1
	print("   mesh instances: ", main.find_children("*", "MeshInstance3D", true, false).size(), "  street._tile_root=", main.street._tile_root, " lamp_tops=", main.street._lamp_tops.size())
	var quads := 0
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is QuadMesh and mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_texture is ImageTexture:
			quads += 1
	print("   quad decals by texture: ", quads)
	decals = main.street.decals
	ok(decals >= 10, "contact decals lie on the avenue (%d)" % decals)
	ok(cables >= 1, "overhead cables hang between the lamp posts (%d)" % cables)
	ok(painted >= 2, "both sidewalks are vertex-painted ground (%d)" % painted)
	print("occluders: %d failed" % failed)
	quit(failed)
