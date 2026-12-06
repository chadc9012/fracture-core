extends SceneTree
## look-dev: the operator holding every weapon model in data/weapon_models.json, side on, aiming down -z (the barrel
## should point right in the picture). OUT=<dir>
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
var p: Node3D
var g: Node
var cam: Camera3D
var frame := 0
var files: Array = []
var idx := 0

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
	var wm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/weapon_models.json"))
	_collect(wm)
	if OS.has_environment("ONLY"):
		files = Array(OS.get_environment("ONLY").split(","))
	print("models: ", files)
	cam = Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(2.4, 1.5, -0.3)
	cam.current = true
	cam.fov = 40.0

func _collect(v: Variant) -> void:
	if v is Dictionary:
		for k in v:
			_collect(v[k])
	elif v is Array:
		for x in v:
			_collect(x)
	elif v is String and String(v).ends_with(".glb") and not files.has(v):
		files.append(v)

func _process(_dt: float) -> bool:
	frame += 1
	cam.look_at(p.global_position + Vector3(0, 1.3, -0.3))
	if idx >= files.size():
		quit()
		return false
	var f: String = files[idx]
	var gun = g.gun()
	if gun.model != f:
		gun.model = f
		g._ensure_item_model(gun)
		g._show_current()
	# first half: the body turned away from the crosshair, just holding (the gun goes with the chest, low ready); second
	# half: squared up to the crosshair and firing (combat_hold), the gun on the crosshair
	var firing := (frame % 80) >= 40
	p.rig.rotation.y = PI if firing else 0.0
	p.set("combat_hold", 1.5 if firing else 0.0)
	g.step(1.0 / 60.0, _aim_cam(), false, false, 0.0)
	if frame % 40 == 39:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + f.get_basename() + ("_fire" if firing else "_hold") + ".png")
		if firing:
			idx += 1
	return false

var _ac: Camera3D
func _aim_cam() -> Camera3D:
	if not _ac:
		_ac = Camera3D.new()
		root.add_child(_ac)
		_ac.position = p.global_position + Vector3(0.6, 1.7, 3.0)
		_ac.look_at(p.global_position + Vector3(0, 1.3, -20))
		_ac.current = false
	return _ac
