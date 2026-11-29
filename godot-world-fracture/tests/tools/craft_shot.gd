extends Node
## Look-dev for a boat or sub in Skyways: the craft under way, a frame saved.
## Usage: godot --path . res://tests/tools/craft_shot.tscn -- out.png <craft-id> [dive-seconds]
const SkywaysView := preload("res://scripts/flying/skyways_view.gd")
var _n := 0
var _v: Control
var _out := ""
var _dive := 0.0

func _process(_d: float) -> void:
	_n += 1
	if _n == 1:
		var a := OS.get_cmdline_user_args()
		_out = a[0]
		_dive = float(a[2]) if a.size() > 2 else 0.0
		_v = SkywaysView.new()
		_v.craft_id = a[1]
		add_child(_v)
	if _n == 4:
		_v.controls.scripted = true
		_v.controls.move = Vector2(0.0, 1.0)
		for i in 60:
			_v._process(0.05)
		_v.controls.move = Vector2(0.0, 0.3)
		_v.controls._sprint_held = _dive > 0.0
		for i in int(_dive * 20.0):
			_v._process(0.05)
		_v.controls._sprint_held = false
		print("hull y %.1f water %.1f cam y %.1f" % [_v.hull.position.y, _v.region.water_level(), _v.cam.global_position.y if _v.cam else 0.0])
	if _n == 40:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
