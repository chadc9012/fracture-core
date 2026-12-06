extends SceneTree
## look check: the police interceptor with its light bar lit and the surveillance drone with its lights, at dusk. OUT=<png>
const StreetLife := preload("res://scripts/racing/street_life.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
var f := 0
func _initialize() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.38)
	env.glow_enabled = true
	we.environment = env
	w.add_child(we)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.22, 0.22, 0.24)
	fl.material_override = fm
	w.add_child(fl)
	var sl = StreetLife.new()
	var car: Node3D = (load("res://models/fleet/showroom/nexus-interceptor.glb") as PackedScene).instantiate()
	w.add_child(car)
	StreetCar.face_forward(car)
	sl._beacon(car, Color(1.0, 0.08, 0.06), -0.3)
	sl._beacon(car, Color(0.12, 0.35, 1.0), 0.3)
	var en = Enemies.new()
	var dn := Node3D.new()
	w.add_child(dn)
	dn.position = Vector3(3.5, 2.2, 0)
	var m: Node3D = (load("res://models/military/nexus-drone.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * 0.62
	m.rotation.y = PI / 2
	dn.add_child(m)
	en._drone_lights(dn, Vector3(1.15, 0.55, 1.15))
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(5.5, 2.6, 6.5)
	cam.current = true
	cam.look_at_from_position(cam.position, Vector3(1.5, 1.0, 0))

func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
