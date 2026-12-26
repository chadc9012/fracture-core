extends Node
## Look-dev against the owner's quality bar (docs/reference/quality-bar/01): the Nexus avenue at golden hour from a chase
## camera on the road's centre line, looking down the street. Not a test.
##   CITY_HOUR=17 OUT=/tmp/bar.png [YAW=0] xvfb-run godot --rendering-driver opengl3 --resolution 1344x756 --path . res://tests/tools/_bar_shot.tscn
var _n := 0
var _main: Node
var _cam: Camera3D
var _at := Vector3.ZERO
var _look := Vector3.ZERO
func _ready() -> void:
	process_priority = 10000          # after the street and the operator have placed their camera: ours wins the frame
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		_main._open_street(false, "nexus", true)
	if _n == 40:
		var st: Node = _main.street
		if st.get("controls"):
			(st.controls as CanvasItem).visible = false
		for cl in st.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		_cam = st.cam
		_cam.fov = 58
		var yaw := deg_to_rad(float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 0.0)
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var at := Vector3(float(OS.get_environment("X")) if OS.get_environment("X") != "" else 1.6, 1.9, -40.0)
		_at = at
		_look = at + fwd * 50.0 + Vector3(0, 4.0, 0)
	if _n >= 40 and _cam:
		_cam.global_position = _at
		_cam.look_at(_look)
	if _n == 52:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
