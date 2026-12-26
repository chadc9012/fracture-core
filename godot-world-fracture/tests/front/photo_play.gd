extends Node
## photo mode on a bare scene: open pauses and hides the HUD, a look changes the shader, SHOT writes a png, close restores.
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _ready() -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	add_child(mesh)
	cam.position = Vector3(0, 0, 4)
	var hud := Control.new()
	hud.name = "Hud"
	add_child(hud)
	var ph: Node = (load("res://scripts/front/photo_mode.gd") as GDScript).attach(self)
	await get_tree().process_frame
	_c("the chip is there", ph.find_child("PhotoChip", true, false) != null)
	ph.open()
	await get_tree().process_frame
	_c("open pauses the tree", get_tree().paused and ph.is_open())
	_c("open hides the HUD", not hud.visible)
	ph.cycle_look(2)
	var f := ph.get("_filter") as ColorRect
	_c("a look sets the shader (noir sat 0)", float((f.material as ShaderMaterial).get_shader_parameter("sat")) == 0.0)
	(ph.find_child("Fov", true, false) as HSlider).value = 40.0
	_c("the slider moves the camera fov", is_equal_approx(cam.fov, 40.0))
	var path: String = await ph.shoot()
	_c("SHOT wrote a png", path != "" and FileAccess.file_exists(path))
	if path != "":
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		_c("the png has pixels", img != null and img.get_width() > 10)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ph.close()
	_c("close unpauses, restores HUD and fov", not get_tree().paused and hud.visible and is_equal_approx(cam.fov, 70.0))
	print("photo_play: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
