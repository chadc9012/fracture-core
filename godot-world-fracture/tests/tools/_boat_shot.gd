extends Node
## Look-dev, not a test: the Sunset Sprint mid-race, shot from the chase camera (env OUT, SECS into the race, VIEW=side
## for a look from the course's side). Run with a renderer: xvfb-run godot --path . res://tests/tools/_boat_shot.tscn
const Sports := preload("res://scripts/city/sports_district.gd")
func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	s.play_boat_race(3)
	var v: Node = s.boat
	v.scripted = true
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 12.0
	var t := 0.0
	while t < secs + 3.0:
		v.input = v.game.ai(0)
		v._process(1.0 / 30.0)
		t += 1.0 / 30.0
	v.set_process(false)
	if OS.get_environment("NOWAKE") != "":
		v.wake.visible = false
	if OS.get_environment("VIEW") == "side":
		var at: Vector3 = v.boats[0][0].position
		s.cam.position = at + Vector3(-26, 7, 18)
		s.cam.look_at(at + Vector3(4, 0, 0))
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
