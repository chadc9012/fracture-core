extends Node
## Look check (owner, Jan 1: "the guns still need rotating"): every model in models/weapons/ as it comes out of its file,
## seen side-on from +X with an orthographic camera, so the file's -Z (where the game points the barrel) is to the RIGHT of
## the picture. A gun whose muzzle is on the left faces +Z in its file and is held backwards. OUT=<png>. Not a test.
func _ready() -> void:
	var files: Array = []
	for f in DirAccess.open("res://models/weapons").get_files():
		if f.ends_with(".glb"):
			files.append(f)
	files.sort()
	var cols := 3
	var rows := int(ceil(files.size() / float(cols)))
	for i in files.size():
		var n := (load("res://models/weapons/" + String(files[i])) as PackedScene).instantiate() as Node3D
		var col := i % cols
		var row := i / cols
		n.position = Vector3(0, -row * 0.62, -(col - 1) * 1.9)
		add_child(n)
		var l := Label3D.new()
		l.text = String(files[i]).get_basename()
		l.font_size = 48
		l.pixel_size = 0.0022
		l.modulate = Color(1, 1, 0.4)
		l.rotation.y = PI * 0.5
		l.position = n.position + Vector3(0.3, 0.26, 0)
		add_child(l)
		# a red stub at the -Z end of each slot: the way the game aims the barrel
		var arrow := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.02, 0.02, 0.18)
		arrow.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 0.1, 0.1)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		arrow.material_override = m
		arrow.position = n.position + Vector3(0.2, -0.2, -0.75)
		add_child(arrow)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 0.62 + 0.4
	cam.position = Vector3(6, -(rows - 1) * 0.31, 0)
	add_child(cam)
	cam.look_at(Vector3(0, cam.position.y, 0), Vector3.UP)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 1.2, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.set_meta("keep_look", true)
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.27, 0.32)
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy = 0.5
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment.tonemap_exposure = 1.0
	cam.environment = env.environment
	add_child(env)
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit(0)
