extends Node
## Look-dev for the weather (scripts/world/weather.gd, region_weather.gd): a region on foot behind the operator in a
## forced weather. Not a test.
##   OUT=wx.png REGION=veridan WX=rain [YAW=deg] [FRAMES=90] xvfb-run godot --rendering-driver opengl3 --resolution 960x540 \
##     --path godot-world-fracture res://tests/tools/_weather_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const W := preload("res://scripts/world/weather.gd")

func _ready() -> void:
	W.forced = OS.get_environment("WX")
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "veridan"
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	if OS.get_environment("YAW") != "":
		v.operator.cam_yaw = deg_to_rad(float(OS.get_environment("YAW")))
	var n := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 90
	for i in n:
		await get_tree().process_frame
	print("weather: ", v.region.weather_line())
	var wn = v.region._weather
	print("  sun ", wn.sun, " ", wn.sun.light_energy if wn.sun else -1.0, " base ", wn._base)
	print("  env fog ", wn.env.fog_density, " sky_aff ", wn.env.fog_sky_affect, " amb ", wn.env.ambient_light_energy, " shown ", wn.shown)
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("wrote ", OS.get_environment("OUT"))
	get_tree().quit(0)
