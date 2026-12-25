extends Node
## Look-dev, not a test: the Concrete Tide skatepark (env OUT; SHOT=park for the district's overview, grind for the
## skater on the flatbar, air for vert air out of the north quarter pipe, ride for rolling across the flat).
const Sports := preload("res://scripts/city/sports_district.gd")
func _ready() -> void:
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	var shot := OS.get_environment("SHOT")
	if shot == "park" or shot == "":
		s.show_view(Sports.SKATE_VIEW)
	else:
		s.play_skate(2)
		var v: Node = s.skate
		v.scripted = true
		var g = v.game
		match shot:
			"grind":
				g.pos = Vector2(-15.5, 6.05); g.state = "air"; g.z = 0.7; g.vz = -0.5; g.vel = Vector2(4.0, 0.0); g.yaw = 0.0
				for i in 30:
					v.input = { "move": Vector2(clampf(g.balance * 1.8 + g.bal_v * 0.9, -1.0, 1.0), 0.0) }
					v._process(1.0 / 60.0)
			"air":
				g.pos = Vector2(0, -2); g.vel = Vector2(0, -8.0); g.yaw = -PI * 0.5
				for i in 400:
					v.input = {}
					v._process(1.0 / 60.0)
					if g.state == "air" and g.vz < 0.6:
						break
				v.input = { "grab": true }
				for i in 6:
					v._process(1.0 / 60.0)
			_:
				g.pos = Vector2(-14, 8); g.vel = Vector2(4, 0); g.yaw = 0.0
				for i in 60:
					v.input = { "push": true }
					v._process(1.0 / 60.0)
		v.set_process(false)
	for i in 24:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
