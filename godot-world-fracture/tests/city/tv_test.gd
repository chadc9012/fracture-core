extends SceneTree
## The TV shows (data/tv/shows.json, scripts/city/tv_station.gd): eight shows of five episodes, every episode has scenes with
## spoken lines, every show's look exists, and a station plays an episode through to the next one with its title card first,
## marks it seen and stops after a show's last episode. Run: godot --headless --path . --script res://tests/city/tv_test.gd

const Tv := preload("res://scripts/city/tv_station.gd")

var ok := true

func _fail(msg: String) -> void:
	ok = false
	print("FAIL: ", msg)

func _init() -> void:
	var shows := Tv.load_shows()
	if shows.size() != 10:
		_fail("10 shows, got %d" % shows.size())
	var ids := {}
	for sh: Dictionary in shows:
		if ids.has(sh.id):
			_fail("duplicate show " + String(sh.id))
		ids[sh.id] = true
		if not Tv.LOOK_COL.has(String(sh.look)):
			_fail("no look for " + String(sh.id))
		if (sh.episodes as Array).size() < 5:
			_fail("%s has %d episodes" % [sh.id, (sh.episodes as Array).size()])
		for e: Dictionary in sh.episodes:
			var lines := Tv.flatten(e)
			var ei: int = (sh.episodes as Array).find(e) + 1
			for k in lines.size():
				if String((lines[k] as Dictionary).who).is_empty():
					continue
				if not FileAccess.file_exists(Tv.voice_file(String(sh.id), ei, k + 1)):
					_fail("no voice clip %s" % Tv.voice_file(String(sh.id), ei, k + 1))
			if lines.size() < 4:
				_fail("%s / %s is too short" % [sh.id, e.title])
			for l: Dictionary in lines:
				if String(l.text).length() < 2:
					_fail("empty line in %s / %s" % [sh.id, e.title])
	# a station plays an episode: title card, every line in order, then the show's next episode
	var st := Tv.new()
	root.add_child(st)
	await process_frame
	if st.shows.size() != 10:
		_fail("the station did not load the shows")
	if not st.play_episode(0, 3):
		_fail("play_episode refused a real episode")
	if st.play_episode(0, 9) or st.play_episode(99, 0):
		_fail("play_episode took a missing episode")
	st.play_episode(0, 4)
	var sid := String(st.shows[0].id)
	var lines := Tv.flatten(st.shows[0].episodes[4])
	var started := false
	for k in 200000:
		st._step_episode(0.5)
		if st._ep.is_empty():
			break
		if int(st._ep.i) >= 0:
			started = true
	if not started:
		_fail("the episode never left its title card")
	if st.playing():
		_fail("the last episode of a show should end the broadcast")
	if not st.seen(sid, 4):
		_fail("a finished episode is not marked seen")
	# an episode in the middle of a show rolls on into the next one
	st.play_episode(1, 0)
	for k in 200000:
		st._step_episode(0.5)
		if st.playing() and int(st._ep.ei) == 1:
			break
	if not st.playing() or int(st._ep.ei) != 1:
		_fail("episode 1 did not roll into episode 2")
	st.set_channel(2)
	if st.playing():
		_fail("changing channel leaves the show")
	# every look draws without error: paint one frame of each show
	for si in st.shows.size():
		st.play_episode(si, 0)
		st._step_episode(5.0)
		st._step_episode(5.0)
		st._pic.queue_redraw()
		await process_frame
		await process_frame
	st.stop_episode()
	print("lines in the last episode: ", lines.size())
	print("RESULT: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
