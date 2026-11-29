extends SceneTree
## Look-dev: one frame of every show into OUT (a directory). godot --rendering-driver opengl3 --path . --script res://tests/tools/_tv_shots.gd
const Tv := preload("res://scripts/city/tv_station.gd")
func _init() -> void:
	var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/tvshots"
	var st := Tv.new()
	root.add_child(st)
	await process_frame
	for si in st.shows.size():
		for tag in ["title", "line"]:
			st.play_episode(si, 1)
			if tag == "line":
				st._step_episode(5.0)
				st._step_episode(0.1)
			st._pic.queue_redraw()
			for k in 4:
				await process_frame
			st.get_texture().get_image().save_png("%s/%s_%s.png" % [out, String(st.shows[si].id), tag])
	quit()
