extends Node3D
## the night/day facade shader (with the world-space weathering) compiles and draws on a wall, dry and in the rain. "facade weather: ok"
const Slice := preload("res://scripts/city/street_slice.gd")
func _ready() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.75, 0.72, 0.65))
	var src := StandardMaterial3D.new()
	src.albedo_texture = ImageTexture.create_from_image(img)
	var mat: ShaderMaterial = Slice._night_facade_material(src)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10, 14, 2)
	mi.mesh = box
	mi.position = Vector3(0, 7, 0)
	mi.material_override = mat
	add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(2, 6, 18)
	add_child(cam)
	cam.look_at(Vector3(0, 6, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
	add_child(sun)
	for i in 5:
		await get_tree().process_frame
	RenderingServer.global_shader_parameter_set("wetness", 1.0)
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/facade.png")
	print("facade weather: ok")
	get_tree().quit()
