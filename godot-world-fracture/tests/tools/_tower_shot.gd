extends Node
## Look-dev for the Tower (interiors.gd "tower"): the hall from the door, then the Vanguard's screen. OUT=dir
func _shot(name: String, n := 12) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + name)

func _ready() -> void:
	var v: Control = load("res://scripts/city/interior_view.gd").new()
	v.kind = "tower"
	v.style = "nexus"
	add_child(v)
	var w := int(get_viewport().get_visible_rect().size.x)
	v.look_from(Vector3(0, 3.2, -4.0), Vector3(0, 4.0, -30.0))
	await _shot("tower_hall_%d.png" % w, 30)
	v.look_from(Vector3(-6.0, 2.4, -20.0), Vector3(-19.0, 2.4, -26.0))
	await _shot("tower_crucible_%d.png" % w)
	v.use("v_vanguard")
	await _shot("tower_vendor_%d.png" % w)
	get_tree().quit()
