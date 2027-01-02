extends SceneTree
## look-dev: every Effekseer effect in effects/effekseer/ on a 4x4 grid, three frames saved (EFK_OUT prefix)
var _n := 0
var names: Array = []
func _initialize() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.06, 0.08)
	e.glow_enabled = true
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.25, 0.25, 0.27)
	fl.material_override = fm
	root.add_child(fl)
	var d := DirAccess.open("res://effects/effekseer")
	for f in d.get_files():
		if f.ends_with(".efkefc"):
			names.append(f)
	names.sort()
	if OS.get_environment("EFK_ONLY") != "":
		names = Array(OS.get_environment("EFK_ONLY").split(","))   # name[@speed], a path under effects/effekseer/
	for i in names.size():
		var em: Node3D = ClassDB.instantiate("EffekseerEmitter3D")
		var nm: String = names[i].trim_suffix(".efkefc")
		var sp_at := nm.find("@")
		if sp_at > 0:
			em.set("speed", float(nm.substr(sp_at + 1)))
			nm = nm.substr(0, sp_at)
		em.set("effect", load("res://effects/effekseer/" + nm + ".efkefc"))
		em.set("autoplay", true)
		var cols := 3 if names.size() <= 9 else 4
		var sp := 8.0 if cols == 3 else 11.0
		em.position = Vector3((i % cols) * sp - sp * (cols - 1) * 0.5, 0.0, (i / cols) * sp - sp * (cols - 1) * 0.5)
		if OS.get_environment("EFK_TINT") != "" and names[i].begins_with("ef_holy"):
			em.set("color", Color(OS.get_environment("EFK_TINT")))
		root.add_child(em)
		var l := Label3D.new()
		l.text = "%d %s" % [i, names[i].trim_suffix(".efkefc").get_file()]
		l.font_size = 64
		l.position = em.position + Vector3(0, 0.1, 4.2)
		l.rotation_degrees = Vector3(-60, 0, 0)
		root.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	if names.size() <= 9:
		cam.look_at_from_position(Vector3(0, 16, 19), Vector3(0, 1, -1))
	else:
		cam.look_at_from_position(Vector3(0, 30, 26), Vector3(0, 0, -1))
	cam.current = true
	print("EFFECTS ", names)

func _process(_dt: float) -> bool:
	_n += 1
	for k in [6, 14, 26, 45]:
		if _n == k:
			root.get_viewport().get_texture().get_image().save_png(OS.get_environment("EFK_OUT") + "_%d.png" % k)
	return _n >= 46
