extends Node
## Look-dev for the city streets (owner, Dec 4–5: "compare my game cities to other big games and fix the difference my
## buildings and streets"): main.tscn's street slice, STYLE nexus / neon / coast, NIGHT=1 for night, the operator moved
## Z metres along the avenue and turned by YAW degrees; AIR lifts the camera. Not a test.
##   OUT=x.png STYLE=nexus [NIGHT=0] [Z=0] [YAW=0] godot --path . --rendering-driver opengl3 res://tests/tools/_street_shot.tscn
var _n := 0
var _main: Node

func _ready() -> void:
	# WEATHER=clear (default) holds the sky for a fair frame (weather.gd's look-dev override)
	load("res://scripts/world/weather.gd").forced = OS.get_environment("WEATHER") if OS.get_environment("WEATHER") != "" else "clear"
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
	if _n == 27 and OS.get_environment("CAM") != "":
		# a fixed camera: CAM="x,y,z,lx,ly,lz" (from, looking at) — the street's own look-dev hook (_look_pts)
		var v := OS.get_environment("CAM").split(",")
		_main.street._look_pts = [Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5]))]
	if _n == 59:
		for nm in ["Beach", "Sea"]:
			for n in _main.street.find_children(nm, "", true, false):
				print("found ", nm, " at ", (n as Node3D).global_position, " vis ", (n as Node3D).is_visible_in_tree())
	if _n == 60:
		var img: Image = (_main.street._vp as SubViewport).get_texture().get_image() if OS.get_environment("RAW") == "1" else get_viewport().get_texture().get_image()
		img.save_png(OS.get_environment("OUT"))
		print("wrote ", OS.get_environment("OUT"))
		get_tree().quit()
