extends Node
## look-dev: the owner's Dec 26 HUD in the Nexus street — a burst's bloom spreading the crosshair, a gold kill mark over
## it, a damage arc on the ring from a shooter off to the left.
##   OUT=x.png godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tests/tools/_hud_feel_shot.tscn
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
	if _n >= 34 and _n <= 40 and _main.street:
		_st = _main.street
		_st.gunplay.recoil_ctl.register_shot()
	if _n == 40:
		var p: Node3D = _st.gunplay.player
		var yaw: float = p.cam_yaw
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		_st.controls.damage_from(p.position - right * 18.0 + fwd * 6.0, 30.0)
		_st.controls.hit_marker("kill")
	if _n == 43:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
