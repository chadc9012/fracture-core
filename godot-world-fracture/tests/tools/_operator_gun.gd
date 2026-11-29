extends SceneTree
## look-dev: the operator walking with each gun up, from the side, aiming at a point ahead. OUT=<png> FRAME=RIFLE|SNIPER|… CAM=x,y,z
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
var p: Node3D
var g: Node
var cam: Camera3D
var frame := 0

func _initialize() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.11, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.64, 0.75)
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	w.add_child(fl)
	p = Player.new()
	w.add_child(p)
	p.bounds = Rect2(-60, -60, 120, 120)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var boxes: Array[AABB] = [AABB(Vector3(-200, 0, 200), Vector3(1, 1, 1))]
	p.obstacles = boxes
	p.build({})
	g = Gunplay.new()
	w.add_child(g)
	g.setup(p, p.obstacles)
	var want := OS.get_environment("FRAME") if OS.has_environment("FRAME") else "RIFLE"
	for i in g.guns.size():
		if g.guns[i].frame == want:
			g.current = i
	g._show_current()
	cam = Camera3D.new()
	w.add_child(cam)
	var c := (OS.get_environment("CAM") if OS.has_environment("CAM") else "3.2,1.5,0.4").split(",")
	cam.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	cam.current = true
	cam.fov = 45.0

func _process(dt: float) -> bool:
	frame += 1
	cam.look_at(p.global_position + Vector3(0, 1.2, 0))
	# the operator walks -z (cam_yaw 0) with the gun pointed 20 m down its path
	p.set("armed_pose", true)
	if p.has_method("step"):
		pass
	g.step(1.0 / 60.0, _aim_cam(), false, false, 0.0)
	if frame == 90:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/operator_gun.png")
		quit()
	return false

## a stand-in aiming camera behind the operator looking down -z
var _ac: Camera3D
func _aim_cam() -> Camera3D:
	if not _ac:
		_ac = Camera3D.new()
		root.add_child(_ac)
		_ac.position = p.global_position + Vector3(0.6, 1.7, 3.0)
		_ac.look_at(p.global_position + Vector3(0, 1.3, -20))
		_ac.current = false
	return _ac
