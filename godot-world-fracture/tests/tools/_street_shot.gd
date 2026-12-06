extends Node
## Look-dev for the city streets (owner, Dec 4–5: "compare my game cities to other big games and fix the difference my
## buildings and streets"): main.tscn's street slice, STYLE nexus / neon / coast, NIGHT=1 for night, the operator moved
## Z metres along the avenue and turned by YAW degrees; AIR lifts the camera. Not a test.
##   OUT=x.png STYLE=nexus [NIGHT=0] [Z=0] [YAW=0] godot --path . --rendering-driver opengl3 res://tests/tools/_street_shot.tscn
var _n := 0
var _main: Node

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)

func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		var st := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "nexus"
		_main._open_street(OS.get_environment("NIGHT") == "1", st, true)
	if _n == 26:
		var s: Node = _main.street
		var op: Node3D = s.operator
		op.position.z += float(OS.get_environment("Z")) if OS.get_environment("Z") != "" else 0.0
		op.position.x += float(OS.get_environment("X")) if OS.get_environment("X") != "" else 0.0
		if OS.get_environment("YAW") != "" and "cam_yaw" in op:
			op.cam_yaw += deg_to_rad(float(OS.get_environment("YAW")))
	if _n == 60:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		print("wrote ", OS.get_environment("OUT"))
		get_tree().quit()
