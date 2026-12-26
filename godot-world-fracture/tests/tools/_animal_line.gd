extends Node3D
## look-dev: the Dec 26 animals as the game draws them (wildlife_view._body), each with a thin red rod pointing the way
## it faces (+z); SPECIES=A,B,... OUT=file.png VIEW=side|top
const WV := preload("res://scripts/wildlife/wildlife_view.gd")
var _n := 0
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.75); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-55, 40, 0); add_child(sun)
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 30); floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.42, 0.4, 0.36); floor.material_override = fm; add_child(floor)
	var wv: Node3D = WV.new(); add_child(wv)
	wv.setup(null, null, func(_x: float, _z: float) -> float: return 0.0, func(_x: float, _z: float) -> bool: return false, 1)
	var list: PackedStringArray = OS.get_environment("SPECIES").split(",")
	var x := 0.0
	for sp in list:
		var p: Dictionary = WV.Wildlife.profile(sp)
		var w: float = maxf((p.body as Vector3).z, (p.body as Vector3).x) * 1.25 + 0.6
		x += w * 0.5
		var c = wv.rules.spawn(sp, Vector2(x, 0))
		c.pos = Vector2(x, 0); c.heading = 0.0; c.size = 1.0; c.alt = 0.0
		wv._body(c)
		var root: Node3D = wv.bodies[c]
		root.position = Vector3(x, 0, 0)
		var rod := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.03, 0.03, 0.6); rod.mesh = bm
		var rm := StandardMaterial3D.new(); rm.albedo_color = Color.RED; rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rod.material_override = rm
		rod.position = Vector3(x, 0.02, (p.body as Vector3).z * 0.5 + 0.4); add_child(rod)
		x += w * 0.5
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	var mid := x * 0.5
	if OS.get_environment("VIEW") == "top":
		cam.position = Vector3(mid, maxf(x * 0.75, 4.0), 0.01); cam.look_at(Vector3(mid, 0, 0))
	else:
		cam.position = Vector3(mid, 1.6, maxf(x * 0.62, 4.0)); cam.look_at(Vector3(mid, 0.5, 0))
	cam.fov = 50
func _process(_d: float) -> void:
	_n += 1
	if _n == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
