extends Node3D
## look-dev: one model on a grey floor from four sides (MODEL=res://..., OUT=prefix) — checks a texture edit in-engine
var _n := 0
var _cam: Camera3D
var _m: Node3D
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY; env.environment.sky = Sky.new(); env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); add_child(sun)
	_m = (load(OS.get_environment("MODEL")) as PackedScene).instantiate(); add_child(_m)
	_cam = Camera3D.new(); add_child(_cam); _cam.current = true
func _process(_d: float) -> void:
	_n += 1
	var k := _n / 8
	if _n % 8 == 1 and k < 4:
		var a := deg_to_rad(90.0 * k + 20.0)
		_cam.position = Vector3(sin(a), 0.35, cos(a)) * float(OS.get_environment("DIST") if OS.get_environment("DIST") != "" else "9") + Vector3(0, 0.4, 0)
		_cam.look_at(Vector3(0, 0.4, 0))
	if _n % 8 == 7:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + str(k) + ".png")
		if k == 3: get_tree().quit()
