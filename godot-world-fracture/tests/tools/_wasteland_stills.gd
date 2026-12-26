extends SceneTree
## look-dev: stills of the Emberlands (city/wasteland.gd) next to the owner's picture 16. OUT=dir
##   xvfb-run -a godot --path godot-world-fracture --rendering-driver opengl3 --resolution 1376x768 -s tests/tools/_wasteland_stills.gd
const InteriorView := preload("res://scripts/city/interior_view.gd")
const SHOTS := [
	["badlands", Vector3(-6, 7.0, -95), Vector3(10, 2, -230)],
	["outpost", Vector3(10, 3.2, 6), Vector3(-4, 2.5, -40)],
	["lip", Vector3(-4, 4.5, -235), Vector3(30, 0, -270)],
	["fissures", Vector3(30, 5, -120), Vector3(0, 0, -170)],
]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out := OS.get_environment("OUT")
	var v = InteriorView.new()
	v.kind = "wasteland"
	v.style = "neon"
	root.add_child(v)
	for i in 5:
		await process_frame
	v.set_process(false)
	v.controls.visible = false
	var cam: Camera3D = v.cam
	cam.far = 1600.0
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
