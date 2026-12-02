extends Node
## Look-dev for the Director's world view (front/world_view.gd): the planet, then a land picked with its card. OUT=dir
func _shot(name: String, secs := 0.3) -> void:
	await get_tree().create_timer(secs).timeout
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + name)

func _ready() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	if main.title:
		main._close_title()
	main._open_director()
	var d: Control = main.director
	var sz := get_viewport().get_visible_rect().size
	await _shot("world_%d.png" % sz.x, 0.6)
	var wv: Control = d._body.get_child(0)
	wv.select("veridan")
	await _shot("world_pick_%d.png" % sz.x, 1.0)
	get_tree().quit()
