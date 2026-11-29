extends SceneTree
## Look-dev: renders one episode to PNG frames + a timeline of when each voiced line starts (build a video with ffmpeg).
## SHOW=<index> EP=<index> OUT=<dir> LENGTHS=<json of clip seconds> FPS=12
## xvfb-run godot --rendering-driver opengl3 --path . --script res://tests/tools/_tv_video.gd
const Tv := preload("res://scripts/city/tv_station.gd")
func _init() -> void:
	var out := OS.get_environment("OUT")
	var si := int(OS.get_environment("SHOW"))
	var ei := int(OS.get_environment("EP"))
	var fps := float(OS.get_environment("FPS")) if OS.get_environment("FPS") != "" else 12.0
	var lens: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("LENGTHS")))
	var st := Tv.new()
	root.add_child(st)
	await process_frame
	st.set_process(false)
	st.play_episode(si, ei)
	var sid := String(st.shows[si].id)
	var clock := 0.0
	var frame := 0
	var starts: Array = []
	var last_i := -1
	var dt := 1.0 / fps
	while st.playing() and int(st._ep.ei) == ei:
		st.t = clock
		st._step_episode(dt)
		if not st.playing() or int(st._ep.ei) != ei:
			break
		var i: int = st._ep.i
		if i != last_i and i >= 0:
			last_i = i
			var f := "%s_%d_%02d.ogg" % [sid, ei + 1, i + 1]
			var ln: Dictionary = (st._ep.lines as Array)[i]
			st._ep.len = Tv.line_len(ln, float(lens.get(f, 0.0)) if not String(ln.who).is_empty() else 0.0)
			starts.append([f, clock])
		st._pic.queue_redraw()
		for k in 3:
			await process_frame
		st.get_texture().get_image().save_png("%s/f%05d.png" % [out, frame])
		frame += 1
		clock += dt
	var tl := FileAccess.open(out + "/timeline.json", FileAccess.WRITE)
	tl.store_string(JSON.stringify({ "fps": fps, "frames": frame, "starts": starts }))
	quit()
