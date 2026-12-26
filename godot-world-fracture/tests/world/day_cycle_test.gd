extends SceneTree
## world/day_cycle.gd: the light climbs through the morning and sinks through the afternoon on the owner's curve, swings
## 15° an hour, and the night sky's moon moves with it.
const Cycle := preload("res://scripts/world/day_cycle.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	ok(Cycle.elevation_at(12.0) > 0.99 and absf(Cycle.elevation_at(6.0)) < 0.01 and Cycle.elevation_at(0.0) < -0.99, "his curve: noon high, 6 on the horizon, midnight low")
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-30, 200, 0)
	var c = Cycle.new()
	root.add_child(c)
	c.setup(sun, null, 9.0)
	c.speed = 3600.0                 # an hour a second
	c._process(1.0)
	ok(sun.rotation_degrees.x < -30.0 and absf(sun.rotation_degrees.y - 215.0) < 0.01, "an hour into the morning: higher, 15° round (%s)" % sun.rotation_degrees)
	var c2 = Cycle.new()
	root.add_child(c2)
	var sun2 := DirectionalLight3D.new()
	root.add_child(sun2)
	sun2.rotation_degrees = Vector3(-30, 200, 0)
	c2.setup(sun2, null, 15.0)
	c2.speed = 3600.0
	c2._process(2.0)
	ok(sun2.rotation_degrees.x > -30.0, "two hours into the afternoon: lower (%s)" % sun2.rotation_degrees)
	# the night sky's moon goes with the light
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/city/night_fx.gd").sky().shader
	sm.set_shader_parameter("moon_dir", Vector3(0.1, 0.36, -0.93))
	var moonlight := DirectionalLight3D.new()
	root.add_child(moonlight)
	moonlight.rotation_degrees = Vector3(-38, 120, 0)
	var c3 = Cycle.new()
	root.add_child(c3)
	c3.setup(moonlight, sm, 23.0)
	var m0: Vector3 = sm.get_shader_parameter("moon_dir")
	c3.speed = 3600.0
	c3._process(1.0)
	var m1: Vector3 = sm.get_shader_parameter("moon_dir")
	ok(m1.distance_to(m0.normalized()) > 0.05 and absf(m1.length() - 1.0) < 0.01, "the moon moves with the night light")
	print("day_cycle_test: %d checks, %d fails" % [checks, fails])
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)
