extends SceneTree
## The Grand Tidal Theatre's shows (scripts/city/theatre_shows.gd), headless: the programme holds classical and modern
## shows (more than two), every cast name, beat and set is valid, and each show plays through — tickets sold, the cast on the
## stage, every line said as a subtitle, the set up for its show only, the bow, and the programme turning to the next show.
##   godot --headless --path godot-world-fracture --script res://tests/city/theatre_shows_test.gd
## Prints "theatre shows: N failed".

const InteriorView := preload("res://scripts/city/interior_view.gd")
const Shows := preload("res://scripts/city/theatre_shows.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# the programme
	var classical := 0
	var modern := 0
	var ids := {}
	for s in Shows.SHOWS:
		ids[String(s.id)] = true
		if String(s.era) == "classical":
			classical += 1
		else:
			modern += 1
	ok(Shows.SHOWS.size() >= 5 and classical >= 2 and modern >= 2, "the programme: %d shows, %d classical, %d modern" % [Shows.SHOWS.size(), classical, modern])
	ok(ids.size() == Shows.SHOWS.size(), "every show has its own id")
	ok(Shows.by_id("romeo").title == "ROMEO AND JULIET", "Romeo and Juliet is on")

	var v = InteriorView.new()
	v.kind = "theatre"
	v.style = "thalassia"
	root.add_child(v)
	await frames(3)
	v.profile.nex = 5000
	var sets: Dictionary = v.data.sets
	var dir = v.data.director
	for s in Shows.SHOWS:
		var names := {}
		for c in s.cast:
			names[String(c.n)] = true
		var lines := 0
		var bad := []
		for b in s.beats:
			var kind := String(b[1])
			if kind in ["at", "walk", "face"] and not names.has(String(b[2])):
				bad.append("%s %s" % [kind, String(b[2])])
			if kind == "line":
				lines += 1
				if not (names.has(String(b[2])) or String(b[2]) == "ALL"):
					bad.append("line by %s" % String(b[2]))
		ok(bad.is_empty() and lines >= 5, "%s: %d lines, every name is in the cast %s" % [String(s.title), lines, str(bad)])
		ok(sets.has(String(s.set)) and (sets[String(s.set)] as Array).size() > 3, "%s: its set (%s) is built" % [String(s.title), String(s.set)])
		ok(Shows.length_of(s) < 130.0 and Shows.length_of(s) > 30.0, "%s runs %d s" % [String(s.title), int(Shows.length_of(s))])
		ok(int(s.price) > 0 and String(s.by) != "", "%s: priced and credited" % String(s.title))

	# play every show through, fast: ticket, seat, the beats, the bow
	for k in Shows.SHOWS.size():
		var s: Dictionary = Shows.SHOWS[k]
		ok(int(v.data.sel) == k, "the programme stands at %s" % String(s.title))
		v.use("seat")
		ok(not dir.running, "%s: no ticket, no show" % String(s.title))
		var nex0: int = int(v.profile.nex)
		v.use("ticket")
		ok(int(v.profile.nex) == nex0 - int(s.price), "%s: the ticket costs %d Nex" % [String(s.title), int(s.price)])
		v.use("seat")
		ok(dir.running and v.actors.size() == s.cast.size(), "%s: curtain up, %d performers" % [String(s.title), v.actors.size()])
		var set_up := true
		for n in sets:
			for node in sets[n]:
				if (node as Node3D).visible != (String(n) == String(s.set)):
					set_up = false
		ok(set_up, "%s: only its own set is on the stage" % String(s.title))
		var steps := 0
		var saw_caption := false
		while dir.running and steps < 800:
			for f in v.animate:
				f.call(0.5)
			if v._cap and v._cap.visible and v._cap.text != "":
				saw_caption = true
			steps += 1
		ok(not dir.running and steps < 800, "%s plays through in %d s" % [String(s.title), int(steps * 0.5)])
		ok(dir.lines_said >= 5 and saw_caption, "%s: %d lines said as subtitles" % [String(s.title), dir.lines_said])
		ok(v.actors.is_empty(), "%s: the company has left the stage" % String(s.title))
		var none_up := true
		for n in sets:
			for node in sets[n]:
				if (node as Node3D).visible:
					none_up = false
		ok(none_up, "%s: the stage is cleared" % String(s.title))
		ok(int(v.data.sel) == (k + 1) % Shows.SHOWS.size(), "the programme turns to the next show")

	# one performer really walks: Macbeth enters at stage right and crosses
	v.data.sel = 1
	v.use("ticket")
	v.use("seat")
	for i in 36:
		for f in v.animate:
			f.call(0.5)        # to the dagger scene: Macbeth is on and walking
	var mac: Dictionary = dir.cast.get("MACBETH", {})
	ok(not mac.is_empty() and (mac.mover as Node3D).visible, "Macbeth is on the stage")
	var x0: float = (mac.mover as Node3D).position.x
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500:
		await process_frame
	ok((mac.mover as Node3D).position.x < x0 - 0.5 or absf((mac.mover as Node3D).position.x - 2.5) < 0.6, "Macbeth crosses the stage (%.1f -> %.1f)" % [x0, (mac.mover as Node3D).position.x])
	print("theatre shows: %d failed" % failed)
	quit(1 if failed > 0 else 0)
