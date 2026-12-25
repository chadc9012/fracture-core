extends Node
## Look-dev for the tabbed pause menu (front/pause_menu.gd) and the global theme, over the Nexus street. Not a test.
##   OUT=/tmp/p xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/tools/_pause_shot.tscn
var _n := 0
var _main: Node
var _p: Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # the menu pauses the tree: this still has to take the shots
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
		_p = load("res://scripts/front/pause_menu.gd").open(get_tree())
	for k in 4:
		if _n == 46 + k * 4:
			if k > 0:
				_p.tabs.current_tab = k
		if _n == 49 + k * 4:
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_%d.png" % k)
	if _n == 62:
		get_tree().quit()
