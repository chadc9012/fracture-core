extends Node
## look-dev: the wind (owner, Dec 26) in the Nexus street — a gale forced, two frames 0.6 s apart (OUT_a / OUT_b):
## litter skittering and lifting, the lamp-post banners, the palms.
##   OUT=x godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/tools/_wind_shot.tscn  (writes x_a.png, x_b.png)
const WeatherRules := preload("res://scripts/world/weather.gd")
var _n := 0
var _main: Node
const GALE := Vector4(0.0, -1.0, 1.0, 1.0)

func _ready() -> void:
	process_priority = 1000      # after the weather has set its wind: ours wins
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)

func _process(_d: float) -> void:
	_n += 1
	WeatherRules.last_wind = GALE
	RenderingServer.global_shader_parameter_set("wind", GALE)
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		_main._open_street(true, "nexus", true)
	if _n == 100:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_a.png")
	if _n == 118:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_b.png")
		get_tree().quit()
