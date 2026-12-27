extends Node3D
## look-dev: the Dec 26 wind on its own — a flag on a mast, washing on a line, a lamp-post banner, a palm and the litter
## round a marker, in a forced gale; two frames 0.5 s apart.  OUT=x (x_a.png, x_b.png)  --fixed-fps 30
const WeatherRules := preload("res://scripts/world/weather.gd")
const WindCloth := preload("res://scripts/vfx/wind_cloth.gd")
const WindLitter := preload("res://scripts/vfx/wind_litter.gd")
const Flora := preload("res://scripts/region_flora.gd")
var _n := 0
var _w := Vector4(0.8, 0.6, 0.95, 1.0)
var litter: Node3D

func _box(sz: Vector3, at: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	mi.position = at
	add_child(mi)
	return mi

func _ready() -> void:
	if OS.get_environment("CALM") == "1":
		_w = Vector4(0.8, 0.6, 0.05, 0.3)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.6, 0.72, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.7, 0.72, 0.75)
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.shadow_enabled = true; add_child(sun)
	_box(Vector3(40, 0.1, 40), Vector3(0, -0.05, 0), Color(0.42, 0.42, 0.44))
	# a flag on a mast
	_box(Vector3(0.12, 7.0, 0.12), Vector3(-4, 3.5, -3), Color(0.75, 0.75, 0.78))
	WindCloth.apply(_box(Vector3(0.06, 1.4, 2.2), Vector3(-4, 6.2, -1.9), Color(0.1, 0.25, 0.6)), WindCloth.FLAG, Vector3(0, 0, -1))
	# washing on a line
	_box(Vector3(0.02, 0.02, 4.0), Vector3(2.5, 2.6, -2), Color(0.9, 0.9, 0.9))
	for k in 4:
		var sh := _box(Vector3(0.04, 0.7, 0.55), Vector3(2.5, 2.2, -3.4 + k * 0.95), [Color(0.85, 0.2, 0.2), Color(0.2, 0.4, 0.85), Color(0.95, 0.9, 0.8), Color(0.95, 0.75, 0.2)][k])
		WindCloth.apply(sh)
	# a banner on a post
	_box(Vector3(0.14, 5.5, 0.14), Vector3(6, 2.75, -4), Color(0.2, 0.2, 0.22))
	var ban := _box(Vector3(0.9, 2.2, 0.04), Vector3(6, 3.6, -3.4), Color(0.3, 0.1, 0.5))
	ban.rotation_degrees.y = 90
	WindCloth.apply(ban, WindCloth.TIED)
	# a palm
	var palm := (load("res://models/city/palm.glb") as PackedScene).instantiate() as Node3D
	add_child(palm)
	Flora.sway_model(palm)
	var bb := Rect2()
	palm.scale = Vector3.ONE * 2.5
	palm.position = Vector3(-8.5, 0, -6)
	# litter round a marker at the middle
	var who := Node3D.new(); add_child(who)
	litter = WindLitter.new(); add_child(litter)
	litter.wind_override = _w
	litter.setup(who, func(_x: float, _z: float) -> float: return 0.0, "street", 5)
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	cam.position = Vector3(0, 3.0, 6.0); cam.look_at(Vector3(0, 1.6, -2)); cam.fov = 70

func _process(_d: float) -> void:
	_n += 1
	WeatherRules.last_wind = _w
	RenderingServer.global_shader_parameter_set("wind", _w)
	if _n == 60:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_a.png")
	if _n == 75:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_b.png")
		get_tree().quit()
