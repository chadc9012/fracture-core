extends Node
## Look-dev for the main menu (title.gd): run with its own XDG_DATA_HOME — it writes an operator (FRAME, NAME) unless
## FRESH=1 (the first launch). OUT=x.png; W x H from the window.
##   OUT=x.png [FRESH=1] [FRAME=nyx] godot --path . --rendering-driver opengl3 res://tests/tools/title_shot.tscn
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var _n := 0

func _ready() -> void:
	if OS.get_environment("FRESH") != "1":
		var look := CharacterStore.default_look()
		look.name = OS.get_environment("NAME") if OS.get_environment("NAME") != "" else "Kestrel"
		look.frame = OS.get_environment("FRAME") if OS.get_environment("FRAME") != "" else "goliath"
		CharacterStore.save_look(look)
		var p := Gear.profile_load()
		p.xp = 5200
		p.nex = 12830
		p.m1_drop = true
		p.aftershock_done = ["02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12", "13"]
		Gear.profile_save(p)
		var q := FileAccess.open("user://quests.json", FileAccess.WRITE)
		q.store_string(JSON.stringify({ "current": "done", "done": [] }))
	if OS.get_environment("FACE") != "":
		load("res://scripts/front/title.gd").face_override = float(OS.get_environment("FACE"))
	add_child(load("res://scenes/main.tscn").instantiate())

func _process(_d: float) -> void:
	_n += 1
	if _n == int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else _n == 60:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
