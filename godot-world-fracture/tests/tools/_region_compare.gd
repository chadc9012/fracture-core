extends Node
## Look-dev for the region-vs-reference pass (owner, Jan 2: "a still of each region next to its reference"): ArrivalView on
## REGION, the operator at the land's stand point, one still per YAWS angle (degrees, 0 = -z) at EYE metres, PITCH up.
## Not a test.   OUT=dir REGION=solara YAWS=0,120,240 xvfb-run godot --path . --fixed-fps 60 res://tests/tools/_region_compare.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const WeatherRules := preload("res://scripts/world/weather.gd")

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	# no GPU here: frames between the stills are not drawn (needs --fixed-fps; remove if the game gets GPU particles)
	RenderingServer.render_loop_enabled = false
	# the look is judged in clear weather (a fog roll milked Eldergrove's first still); WEATHER=<type> for another
	WeatherRules.forced = OS.get_environment("WEATHER") if OS.get_environment("WEATHER") != "" else "clear"
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION")
	add_child(v)
	# the arrival's white cloud-deck veil fades over 1.6 s: wait it out (at --fixed-fps 60), then hide the HUD
	await _frames(150)
	if OS.get_environment("HUD") == "":
		for cl in v.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
	if OS.get_environment("DUMPENV") != "":
		for we in v.find_children("*", "WorldEnvironment", true, false):
			var e: Environment = (we as WorldEnvironment).environment
			print("ENV tonemap ", e.tonemap_mode, " exp ", e.tonemap_exposure, " white ", e.tonemap_white, " glow ", e.glow_enabled, " ", e.glow_intensity, " fog ", e.fog_enabled, " d ", e.fog_density, " sky_aff ", e.fog_sky_affect, " col ", e.fog_light_color, " aerial ", e.fog_aerial_perspective, " hfog ", e.fog_height_density, " depthfog ", e.fog_depth_begin, " vfog ", e.volumetric_fog_enabled, " adj ", e.adjustment_enabled, " c ", e.adjustment_contrast, " s ", e.adjustment_saturation, " b ", e.adjustment_brightness, " amb ", e.ambient_light_energy, " src ", e.ambient_light_source, " sky ", e.background_mode, " mode ", e.fog_mode)
	# HIDE=<name>,<name>: hide every node whose name starts with one of them (to find which mesh a still's fault is on)
	for hn in OS.get_environment("HIDE").split(",", false):
		for nd in v.find_children(hn + "*", "Node3D", true, false):
			(nd as Node3D).visible = false
			print("HID ", nd.name)
	var op: Node3D = v.operator
	var pitch := deg_to_rad(float(OS.get_environment("PITCH")) if OS.get_environment("PITCH") != "" else 4.0)
	var eye := op.position + Vector3(0, float(OS.get_environment("EYE")) if OS.get_environment("EYE") != "" else 3.0, 0)
	for ys in OS.get_environment("YAWS").split(","):
		var yaw := deg_to_rad(float(ys))
		var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
		v.look_from(eye, eye + dir * 50.0)
		await _frames(10)
		RenderingServer.render_loop_enabled = true
		await _frames(5)
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT").path_join("%s_%s.png" % [v.region_id, ys]))
		print("SHOT ", v.region_id, " ", ys)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
