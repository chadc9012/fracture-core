extends Node
## Look-dev for HIGHWATCH (interiors.gd "tower"): from the elevator, the bazaar, Spearhead Command at the rail with the
## Fracture in the sky, then a vendor's screen. OUT=dir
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
	v.controls.visible = false
	var w := int(get_viewport().get_visible_rect().size.x)
	v.look_from(Vector3(0, 3.0, -5.0), Vector3(0, 5.0, -40.0))
	await _shot("hw_entry_%d.png" % w, 30)
	v.look_from(Vector3(-14.0, 2.6, -40.0), Vector3(-33.0, 2.2, -26.0))
	await _shot("hw_bazaar_%d.png" % w)
	v.look_from(Vector3(6.0, 3.0, -40.0), Vector3(-30.0, 60.0, -400.0))
	await _shot("hw_fracture_%d.png" % w)
	v.look_from(Vector3(14.0, 2.4, -36.0), Vector3(31.0, 1.5, -26.0))
	await _shot("hw_hangar_%d.png" % w)
	v.use("v_vanguard")
	await _shot("hw_vendor_%d.png" % w)
	get_tree().quit()
