extends Node
## Look-dev for the character screen (front/character_menu.gd) over the globe. OUT=<dir>
func _shot(name: String) -> void:
	for i in 20:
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
	var m: Node = load("res://scripts/front/character_menu.gd").open(get_tree())
	await _shot("char_main.png")
	m.slot = "primary"
	m.picking = true
	m._refresh()
	await _shot("char_pick.png")
	get_tree().quit()
