extends Node
## Look-check shots of Fracture Isle (scripts/royale/island_view.gd): env SHOTS_DIR, one PNG per view.
const IslandView := preload("res://scripts/royale/island_view.gd")
const VIEWS := [
	["overview", Vector3(0, 700, 950), Vector3(0, 0, 50)],
	["port-veyra", Vector3(-60, 60, 600), Vector3(40, 10, 400)],
	["port-street", Vector3(20, 6, 470), Vector3(40, 8, 400)],
	["fort", Vector3(300, 40, 160), Vector3(420, 5, 30)],
	["saltmarsh", Vector3(-380, 30, 260), Vector3(-450, 3, 140)],
	["forest-north", Vector3(-200, 70, -200), Vector3(-40, 40, -460)],
	["dam", Vector3(420, 40, -300), Vector3(320, 5, -370)],
	["skyline", Vector3(-20, 30, 620), Vector3(40, 40, 400)],
	["thornwood", Vector3(-150, 0, -215), Vector3(-110, 0, -260)],
	["docks", Vector3(400, 25, 250), Vector3(430, 3, 330)],
	["city-cover", Vector3(30, 0, 455), Vector3(60, 0, 420)],
]
func _ready() -> void:
	var v := IslandView.new()
	add_child(v)
	v.show_region()
	var dir := OS.get_environment("SHOTS_DIR")
	var only := OS.get_environment("ONLY")
	for view in VIEWS:
		if only != "" and view[0] != only:
			continue
		var at: Vector3 = view[1]
		var to: Vector3 = view[2]
		if at.y == 0.0:
			at.y = v.ground(at.x, at.z) + 1.7      # eye height on the ground
			to.y = v.ground(to.x, to.z) + 1.5
		v.camera().position = at
		v.camera().look_at(to)
		for i in 8:
			await RenderingServer.frame_post_draw
		var img: Image = v._vp.get_texture().get_image()
		img.save_png(dir + "/" + String(view[0]) + ".png")
		print("shot ", view[0])
	get_tree().quit()
