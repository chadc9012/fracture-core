extends SceneTree
## The owner's coast code (Dec 6, docs/reference/coast-code-dec6) in the game: his surface sampler's bands, the pooled
## track spawner (ring buffer, spacing, fade), the per-wheel hooks, the dirt controller's build-up and wash-off, the
## traction helper's grip, the wheel rig on a real car (tracks in the sand, lower grip, roost), the footprints, and his
## ocean / shoreline shaders on the materials the coasts use.

var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	await process_frame
	var s := ShorelineSurfaceSampler.new()
	s.water_level = 0.0
	root.add_child(s)
	ok(s.get_shoreline_surface(Vector3(0, -0.5, 0)).tag == "submerged_sand", "under the water: submerged sand")
	ok(s.get_shoreline_surface(Vector3(0, 0.6, 0)).tag == "wet_sand", "just above: wet sand")
	ok(s.get_shoreline_surface(Vector3(0, 3.0, 0)).tag == "dry_sand", "higher: dry sand")
	ok(s.get_shoreline_surface(Vector3(0, 9.0, 0)).tag == "coastal_grass", "above the sand: coastal grass")
	ok(s.get_shoreline_surface(Vector3(0, 3.0, 0), Vector3(0.8, 0.5, 0).normalized()).tag == "rock", "a steep face: rock")
	var sp := SurfaceTrackSpawner.new()
	sp.track_texture = load("res://textures/tracks/tyre_tread.png")
	sp.max_tracks = 10
	root.add_child(sp)
	for i in 30:
		sp.try_spawn_track("w", Vector3(i * 1.0, 0, 0), Vector3.UP, Vector3.RIGHT, "dry_sand")
	ok(sp._tracks.size() == 10 and sp.get_child_count() == 10, "the spawner recycles its pool at max_tracks (%d tracks, %d decals)" % [sp._tracks.size(), sp.get_child_count()])
	var before := sp._tracks.size()
	sp.try_spawn_track("w", Vector3(29.2, 0, 0), Vector3.UP, Vector3.RIGHT)
	ok(sp._tracks.size() == before and (sp._tracks[-1].node as Decal).global_position.x > 28.0, "closer than min_spacing: no new stamp")
	sp._process(sp.fade_time + 1.0)
	ok(sp._tracks.is_empty(), "the tracks fade out")
	var hook := TrackEmitterHook.new()
	hook.spawner = sp
	hook.shoreline_sampler = s
	root.add_child(hook)
	var info: Dictionary = hook.emit_at(Vector3(0, 0.4, 0), Vector3.UP, Vector3(4, 0, 0))
	ok(info.tag == "wet_sand" and sp._tracks.size() == 1, "a wheel on wet sand leaves a track")
	ok((sp._tracks[0].node as Decal).modulate.is_equal_approx(sp.wet_sand_albedo_tint), "tinted the wet sand's darker tone")
	var dc := VehicleWheelDirtController.new()
	dc.shoreline_sampler = s
	root.add_child(dc)
	for i in 120:
		dc.update_wheel_contact(0, Vector3(0, 3.0, 0), Vector3.UP, Vector3(10, 0, 0), 0.05)
	ok(dc.dirt_amount > 0.3 and dc.active_surface_tag == "dry_sand", "driving on dry sand dirties the car (%.2f)" % dc.dirt_amount)
	var was := dc.dirt_amount
	for i in 20:
		dc.update_wheel_contact(0, Vector3(0, -0.4, 0), Vector3.UP, Vector3(5, 0, 0), 0.05)
	ok(dc.dirt_amount < was - 0.2, "through the water it washes off (%.2f)" % dc.dirt_amount)
	var th := WheelTractionHelper.new()
	th.dirt_controller = dc
	root.add_child(th)
	dc.current_grip_multiplier = 0.55
	var g := 1.0
	for i in 60:
		g = th.step_grip(0.05)
	ok(absf(g - 0.55) < 0.02, "the traction helper eases the grip to the surface's (%.2f)" % g)
	# the rig on a real car
	var StreetCar := preload("res://scripts/driving/street_car.gd")
	var body := Node3D.new()
	root.add_child(body)
	await process_frame
	var car = StreetCar.new(body, "raider-buggy", { "max_speed": 30.0, "acceleration": 8.0, "steering": 1.2, "braking": 10.0 })
	car.ground_at = func(_x: float, _z: float) -> float: return 2.0
	var Rig := preload("res://scripts/vehicles/wheel_surface_rig.gd")
	var rig = Rig.new(root, car, 0.0)
	for i in 90:
		car.step(1.0 / 30.0, 1.0, 0.0, 0.0)
		rig.step(1.0 / 30.0)
	ok(rig.spawner._tracks.size() > 20, "driving across the sand lays tyre tracks (%d)" % rig.spawner._tracks.size())
	ok(car.road_grip < 0.8, "the sand's grip reaches the car (%.2f)" % car.road_grip)
	ok(rig.roost[2].emitting or rig.roost[3].emitting, "the rear wheels throw roost")
	ok(rig.mud.amount > 0.0, "his dirt drives the mud overlay (%.2f)" % rig.mud.amount)
	var road = Rig.new(root, StreetCar.new(Node3D.new(), "x", {}), 0.0, func(_p: Vector3) -> bool: return false)
	road.car.node.free()
	ok(true, "a road rig builds")
	# footprints
	var op := preload("res://scripts/player/operator_player.gd").new()
	root.add_child(op)
	var fp: SurfaceTrackSpawner = preload("res://scripts/world/footprints.gd").attach(root, op, 0.0, func(p: Vector3) -> bool: return p.x > 0.0)
	for i in 6:
		op.on_step.call(Vector3(1.0 + i * 0.7, 1.0, 0), "step_sand", PI * 0.5, i % 2 == 0)
	op.on_step.call(Vector3(-5, 1.0, 0), "step", 0.0, true)
	ok(fp._tracks.size() == 6, "footprints on the sand only (%d)" % fp._tracks.size())
	# the shaders on the materials
	var CW := preload("res://scripts/world/coast_water.gd")
	var wm: ShaderMaterial = CW.material()
	ok(wm.shader.resource_path == "res://shaders/ocean_shoreline_water.gdshader", "the sea is his ocean shader")
	ok((wm.get_shader_parameter("shallow_color") as Color).is_equal_approx(Color(0.05, 0.78, 0.86)), "with his shallow colour")
	ok(wm.get_shader_parameter("wave_normal_a") != null, "and wave normals")
	var nc: ShaderMaterial = CW.material("neon-city")
	ok((nc.get_shader_parameter("shallow_color") as Color).is_equal_approx(Color(0.06, 0.80, 0.82)), "a land with his preset takes the preset")
	ok(CW.sand_material(-1.45).shader.resource_path == "res://shaders/beach_shoreline_terrain.gdshader", "the beach is his shoreline terrain shader")
	ok(String(load("res://shaders/terrain3d.gdshader").code).contains("mix(0.88, 0.12, wetv)"), "the lands' ground carries his wet / dry roughness")
	print("coast_code_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
