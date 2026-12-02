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
		v.camera().position = view[1]
		v.camera().look_at(view[2])
		for i in 8:
			await RenderingServer.frame_post_draw
		var img: Image = v._vp.get_texture().get_image()
		img.save_png(dir + "/" + String(view[0]) + ".png")
		print("shot ", view[0])
	get_tree().quit()
