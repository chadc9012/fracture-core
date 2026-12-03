extends Node
## Look-dev for the Destiny × CoD HUD (feel.gd): the Nexus street armed, the kit row beside the ability tiles, a kill
## confirmed under the crosshair; SUPER=1 lands the super and saves the frame mid-moment.
##   OUT=x.png [SUPER=1] godot --path . --rendering-driver opengl3 res://tests/tools/feel_shot.tscn
var _n := 0
var _main: Node
var _st: Node

func _ready() -> void:
	load("res://scripts/city/street_slice.gd").force_armed = true
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)

func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		_main._open_street(true, "nexus", true)
	if _n == 40:
		_st = _main.street
		_st.controls.kill_confirm("ELIMINATED  RAIDER GRUNT  ·  HEADSHOT", true)
		_st.controls.hit_marker("kill")
		if OS.get_environment("ULTIMATE") == "1":
			_st.gunplay.close.abilities.energy = 999.0
			_st.gunplay.close.abilities.cast(2)
	if _n == (44 if OS.get_environment("ULTIMATE") == "1" else 46):
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		Engine.time_scale = 1.0
		get_tree().quit()
