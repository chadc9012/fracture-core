extends SceneTree
## look-dev: stills of the Deep (city/undercity.gd) next to the owner's pictures 04 and 09. OUT=dir
##   xvfb-run -a godot --path godot-world-fracture --rendering-driver opengl3 --resolution 1376x768 -s tests/tools/_undercity_stills.gd
const InteriorView := preload("res://scripts/city/interior_view.gd")
const SHOTS := [
	["street", Vector3(-3, 1.8, -20), Vector3(1, 5, -120)],
	["market", Vector3(-6, 2.2, -100), Vector3(6, 3, -125)],
	["rail", Vector3(4, 7.5, -45), Vector3(12, 9, -140)],
	["shaft", Vector3(-10, 3.0, -128), Vector3(0, 18, -160)],
]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out := OS.get_environment("OUT")
	var v = InteriorView.new()
	v.kind = "undercity"
	v.style = "nexus"
	root.add_child(v)
	for i in 5:
		await process_frame
	v.set_process(false)
	v.controls.visible = false
	var cam: Camera3D = v.cam
	cam.far = 600.0
	cam.fov = 62.0
	for s in SHOTS:
		cam.position = s[1]
		cam.look_at(s[2])
		for i in 8:
			await process_frame
		var img: Image = v._vp.get_texture().get_image()
		img.save_png(out.path_join(String(s[0]) + ".png"))
		print("shot ", s[0])
	quit()
