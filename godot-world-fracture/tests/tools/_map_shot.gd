extends Node
## Look-dev for the map's director layer (region_map.gd activities) with a live public event and a waypoint set. OUT=dir,
## MAP=<id> (veridan). Run at --resolution 540x1170 and 1170x540.
const RegionMap := preload("res://scripts/region_map.gd")
const Waypoint := preload("res://scripts/nav/waypoint.gd")

func _ready() -> void:
	var id := OS.get_environment("MAP") if OS.get_environment("MAP") != "" else "veridan"
	var md: Dictionary = Data.map(id)
	var b: Dictionary = md.bounds
	var c := Vector2(float(b.x0) + float(b.span) * 0.5, float(b.z0) + float(b.span) * 0.5)
	Waypoint.set_event(id, c + Vector2(-60, 80), "FRACTURE BREACH", "running")
	Waypoint.set_here(id, c.x - 120.0, c.y + 150.0, 0.6)
	var m: Control = RegionMap.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	m.show_map(id)
	await get_tree().process_frame
	var strike: Array = m._acts.filter(func(a): return a.act == "strike")
	if strike.size():
		Waypoint.set_waypoint(id, float(strike[0].x), float(strike[0].z), String(strike[0].name))
		m._route_key = ""
		if OS.get_environment("RETICLE") == "1":
			m.fly_to(Vector2(float(strike[0].x), float(strike[0].z)) + Vector2(5, 3) / m._ppm(), 3.0)     # the reticle snaps on
		elif OS.get_environment("LEGEND") == "1":
			m.toggle_legend()
		elif OS.get_environment("PANEL") != "0":
			m.show_panel(strike[0])     # Destiny's LAUNCH panel
		m._redraw()
	for i in 50:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png("%s/map_%s_%dx%d.png" % [OS.get_environment("OUT"), id, sz.x, sz.y])
	Waypoint.clear_event()
	get_tree().quit()
