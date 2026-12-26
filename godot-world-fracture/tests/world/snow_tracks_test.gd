extends SceneTree
## Snow tire tracks (world/snow_tracks.gd): no stamps without snow; a car stamps its four wheels as it rolls, a patch
## every 0.35 m; a stamp stays on its world spot as the origin follows the car; the road materials get the texture.
const Tracks := preload("res://scripts/world/snow_tracks.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _shown(t) -> int:
	var n := 0
	for s in t._stamp_pool:
		if s.visible:
			n += 1
	return n

func _initialize() -> void:
	var car := Node3D.new()
	root.add_child(car)
	var rm := ShaderMaterial.new()
	rm.shader = load("res://scripts/world/road_kit.gd").shader()
	var t = Tracks.new()
	t.road_materials.append(rm)
	t.follow_target = car
	t.on_wheels = true
	root.add_child(t)
	await process_frame
	ok(rm.get_shader_parameter("has_tracks") == 1.0 and rm.get_shader_parameter("track_tex") != null, "the road reads the track texture")
	t.snow_amount = 0.0
	t._process(0.016)
	ok(_shown(t) == 0, "no snow, no tracks")
	t.snow_amount = 0.8
	t._process(0.016)
	ok(_shown(t) == 4, "four wheels stamp (%d)" % _shown(t))
	t._process(0.016)
	ok(_shown(t) == 4, "standing still stamps nothing new")
	car.position.z += 0.5
	t._process(0.016)
	ok(_shown(t) == 8, "rolling half a metre stamps again (%d)" % _shown(t))
	var first: Vector2 = t._stamp_world[0]
	var px_before: Vector2 = t._stamp_pool[0].position
	car.position.z += 20.0
	t._process(0.016)
	var expect: Vector2 = ((first - t.track_origin) / t.track_world_size + Vector2(0.5, 0.5)) * 1024.0
	ok(t._stamp_pool[0].position.distance_to(expect) < 0.01 and t._stamp_pool[0].position.distance_to(px_before) > 100.0, "an old stamp stays on its world spot as the origin moves")
	ok(absf(rm.get_shader_parameter("track_origin").y - car.position.z) < 0.2, "the origin follows the car")
	print("snow_tracks_test: %d checks, %d fails" % [checks, fails])
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)
