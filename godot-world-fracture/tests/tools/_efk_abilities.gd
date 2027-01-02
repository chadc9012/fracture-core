extends SceneTree
## look-dev: each element's super blast (top row) and grenade burst (bottom row) through vfx/ability_fx.gd — with
## Effekseer layered in on a computer (EFK=0 for the built-in bursts alone). Frames EFK_OUT_<n>.png
const AbilityFx := preload("res://scripts/vfx/ability_fx.gd")
var _n := 0
var stage: Node3D
func _initialize() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.07, 0.09)
	e.glow_enabled = true
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	stage = Node3D.new()
	root.add_child(stage)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.27, 0.26)
	fl.material_override = fm
	stage.add_child(fl)
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 17, 24), Vector3(0, 1, -2))
	cam.current = true

func _process(_dt: float) -> bool:
	_n += 1
	if _n == 3:
		var els := ["solar", "arc", "frost", "void"]
		for i in els.size():
			var col: Color = AbilityFx.ELEMENTS[els[i]].col
			var x := i * 11.0 - 16.5
			AbilityFx.blast(stage, Vector3(x, 0.95, -6.0), 6.0, col, col, null, Callable())
			AbilityFx.burst(stage, Vector3(x, 0.0, 6.0), 3.0, col)
	for k in [8, 14, 22, 34]:
		if _n == k:
			root.get_viewport().get_texture().get_image().save_png(OS.get_environment("EFK_OUT") + "_%d.png" % k)
	return _n >= 35
