extends Node
## Look-dev for the Director (front/director.gd): every tab, a system page and a LAUNCH screen.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path godot-world-fracture res://tests/tools/_director_shot.tscn
##   OUT=<dir> (default /tmp)
func _shot(name: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/" + name)

func _ready() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	if main.title:
		main._close_title()
	main._open_director()
	var d: Control = main.director
	await _shot("dir_destinations.png")
	d.system = "wilds"
	d._show("DESTINATIONS")
	await _shot("dir_system.png")
	d._launch_screen({ "name": "PATROL · VERDANT FOREST", "kind": "PATROL", "desc": String(d.BLURB.veridan) + " Free roam on foot. Unique Scenarios wake on their own conditions.", "power": 120, "action": "patrol", "arg": "veridan" }, d.SYSTEMS[1].color)
	await _shot("dir_launch.png")
	d._close_modal()
	for t in ["PLAYLISTS", "STORY", "CHARACTER"]:
		d._show(t)
		await _shot("dir_%s.png" % t.to_lower())
	get_tree().quit()
