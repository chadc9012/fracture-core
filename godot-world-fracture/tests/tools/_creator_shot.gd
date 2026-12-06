extends Node
## Look-dev for the operator creator (scripts/character/character_creator.gd): every step in turn, a picture of each.
##   OUT=dir/creator xvfb-run godot --resolution 1280x720 --path godot-world-fracture res://tests/tools/_creator_shot.tscn
const Creator := preload("res://scripts/character/character_creator.gd")
const Store := preload("res://scripts/character/character_store.gd")

func _ready() -> void:
	var c: Control = Creator.new()
	c.onboarding = true
	var look := Store.default_look()
	look.name = "Kestrel"
	c.look = look
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	for t in (OS.get_environment("TABS").split(",") if OS.get_environment("TABS") != "" else Creator.TABS):
		c._set_tab(t)
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), String(t).to_lower()])
		print("shot ", t)
	get_tree().quit(0)
