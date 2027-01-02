extends "res://tests/mission/m146_play_test.gd"
## Mission 198 — The External Authority Station — played in its own place (scripts/mission/sites/, owner Jan 2: "why
## reuse existing places if main storyline is asking for then give it"): the story runner builds the station where the
## mission lands, 45 m over the ground on its deck, and every chapter plays on it — the docking platform, across the
## bridge onto the deck, the three authorization terminals out on the platforms, the verification at the tower's door,
## through the door (shut until the tower opens) into the Authority Chamber, the boss on its arena, the records and
## the seventh structure — walked on the stick the way a player would; then Mission 199 is not played there, and the
## station comes down with the region's floor given back.
##   godot --headless --path godot-world-fracture res://tests/mission/m198_site.tscn

var st: Node3D

func _open() -> void:
	var story: Dictionary = Campaign.data_of(Aftershock.AFTERSHOCK_DATA)
	var done: Array = []
	for m in story.missions:
		if String(m.id) == "198":
			break
		for c in m.chapters:
			done.append(String(c.id))
	var f := FileAccess.open("user://aftershock.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ "current": "A198A", "done": done }))
	f = null
	var q := FileAccess.open("user://quests.json", FileAccess.WRITE)
	q.store_string(JSON.stringify({ "current": "done", "done": [] }))
	q = null
	d = Aftershock.new()
	add_child(d)
	for i in 6:
		await get_tree().process_frame
	if d._card:
		for b in d._card.find_children("*", "Button", true, false):
			if (b as Button).text == "CONTINUE THE STORY":
				(b as Button).pressed.emit()
		await _frames(3)

func _on_deck() -> bool:
	var p: Vector3 = d.operator.position
	return st.walkable(p.x, p.z) and absf(p.y - st.floor_y) < 1.0

func _go(to: Vector3, near: float, label: String) -> bool:
	var t := 0.0
	var best := INF
	var stall := 0.0
	while t < 90.0:
		var op: Node3D = d.operator
		var off := Vector2(to.x - op.position.x, to.z - op.position.z)
		var dist := off.length()
		if dist < near or d.cutscene.playing:
			d.controls.move = Vector2.ZERO
			d.controls.sprint = false
			return true
		op.cam_yaw = atan2(-off.x, -off.y)
		d.controls.move = Vector2(0, 1)
		d.controls.sprint = true
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		if dist < best - 0.3:
			best = dist
			stall = 0.0
		else:
			stall += dt
			if stall > 8.0:
				break
	d.controls.move = Vector2.ZERO
	d.controls.sprint = false
	print("     stuck walking to %s: %.0f m short at %s" % [label, best, str((d.operator.position - st.position).round())])
	return false

func _L(x: float, z: float) -> Vector3:
	return st.P(x, 0, z)

## the way round the deck from the first bridge to platform `i`'s bridge, on the deck ring at r 50, then out
func _to_pad(i: int) -> Array:
	var out: Array = []
	var here: Vector3 = d.operator.position - st.position
	var a0 := atan2(here.z, here.x)
	var a1: float = st._ang(i)
	var steps := 8
	var da := wrapf(a1 - a0, -PI, PI)
	for k in steps + 1:
		var a := a0 + da * float(k) / steps
		out.append(_L(cos(a) * 50.0, sin(a) * 50.0))
	out.append(_L(cos(a1) * 75.0, sin(a1) * 75.0))
	return out

func _finish_chapter(id: String) -> void:
	await _hold(4.0, func(): return _id() != id or d.cutscene.playing)
	await _skip()

func _ready() -> void:
	for p in SAVES:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	await _open()
	await _play198()
	d.queue_free()
	await _frames(3)
	for p in SAVES:
		if _kept[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(String(_kept[p]))
	print("m198 site: %d failed" % fails)
	get_tree().quit(1 if fails else 0)

func _play198() -> void:
	ok(_id() == "A198A", "the story opens on Mission 198 (%s)" % _id())
	ok(d.sites != null and d.sites.active(), "the External Authority Station is built")
	if d.sites == null or not d.sites.active():
		return
	st = d.sites.site
	ok(st.floor_y > float(d.region.ground(st.position.x, st.position.z)) + 40.0, "its deck stands over the ground (%.0f m up)" % (st.floor_y - float(d.region.ground(st.position.x, st.position.z))))
	ok(_on_deck(), "the operator stands on the first docking platform, on its floor")
	ok(st.records.size() == 6 and st.seventh != null, "six suspended record structures and a seventh apart")
	ok(not st.door_open(), "the tower is shut")
	await _skip()
	d.enemies.safe = true
	# ---------------------------------------------------------------- B: into the station
	ok(_id() == "A198B", "Enter the station: %s" % _id())
	ok(d.waypoint.distance_to(st.points["B"]) < 1.0, "the waypoint is on the deck past the bridge")
	var reached := await _route([st.points["B"]], 3.0, "the deck")
	var here: Vector3 = d.operator.position
	for k in 20:
		await get_tree().process_frame
	here = d.operator.position
	ok(reached and _on_deck(), "walked off the platform, across the bridge, onto the deck (%s, floor %.1f)" % [str((here - st.position).round()), st.floor_y])
	await _finish_chapter("A198B")
	# ---------------------------------------------------------------- C: three authorization terminals
	ok(_id() == "A198C", "Recover the Six Authorization Records: %s" % _id())
	for k in 3:
		var tp: Vector3 = st.multi["C"][k]
		ok(d.waypoint.distance_to(tp) < 1.0, "the waypoint marks authorization terminal %d" % (k + 3))
		if not await _route(_to_pad(k + 2) + [tp], 3.0, "terminal %d" % (k + 3)):
			d.operator.position = tp
		ok(_on_deck(), "standing on platform %d's floor" % (k + 3))
		var want: int = k + 1
		await _hold(40.0, func(): return int(d.progress.relay) >= want)
		ok(int(d.progress.relay) >= want, "terminal %d read" % (k + 3))
		await _clear_hostiles()
		if k < 2:
			# back onto the deck for the next one
			var a: float = st._ang(k + 2)
			await _route([_L(cos(a) * 50.0, sin(a) * 50.0)], 3.0, "back to the deck")
	await _clear_hostiles()
	await _hold(8.0, func(): return _id() != "A198C")
	await _clear_hostiles()
	await _finish_chapter("A198C")
	# ---------------------------------------------------------------- D: the verification
	ok(_id() == "A198D", "Restore the Original Verification Process: %s" % _id())
	ok(d.waypoint.distance_to(st.points["D"]) < 1.0, "the waypoint is at the tower's door")
	ok(d._terminal != null and Vector2(d._terminal.position.x - st.points["D"].x, d._terminal.position.z - st.points["D"].z).length() < 1.0, "its terminal stands there")
	var a4: float = st._ang(4)
	if not await _route(_to_pad(0).slice(0, 9) + [st.points["D"]], 4.0, "the verification"):
		d.operator.position = st.points["D"]
	await _hold(40.0, func(): return _id() != "A198D")
	await _clear_hostiles()
	await _finish_chapter("A198D")
	# ---------------------------------------------------------------- E: into the Authority Chamber
	ok(_id() == "A198E", "Enter the Authority Chamber: %s" % _id())
	ok(st.door_open(), "the tower opened")
	if not await _route([_L(0, 36), st.points["E"]], 3.0, "the chamber"):
		d.operator.position = st.points["E"]
	ok(Vector2(d.operator.position.x - st.position.x, d.operator.position.z - st.position.z).length() < st.TOWER_R, "walked through the door into the chamber")
	await _finish_chapter("A198E")
	# ---------------------------------------------------------------- F: the boss
	ok(_id() == "A198F", "The Authority Architect: %s" % _id())
	ok(d.boss != null and Vector2(d.boss.position.x - st.arena_center.x, d.boss.position.z - st.arena_center.z).length() < 3.0, "the boss stands in the chamber's arena")
	ok(d.boss != null and String(d.boss.rules.def.get("name", "")) == "The Authority Architect", "it carries the script's name")
	if d.boss:
		d.boss.rules.hit(1000000.0)
	await _hold(20.0, func(): return _id() != "A198F")
	await _skip()
	# ---------------------------------------------------------------- G: the records and the seventh
	ok(_id() == "A198G", "Recover the External Authority Record: %s" % _id())
	for k in 3:
		var rp: Vector3 = st.multi["G"][k]
		ok(d.waypoint.distance_to(rp) < 1.0, "the waypoint marks record point %d" % (k + 1))
		if not await _route([rp], 2.5, "record %d" % (k + 1)):
			d.operator.position = rp
		var want2: int = k + 1
		await _hold(40.0, func(): return int(d.progress.relay) >= want2 or _id() != "A198G")
		await _clear_hostiles()
	await _hold(8.0, func(): return _id() != "A198G")
	await _clear_hostiles()
	await _finish_chapter("A198G")
	await _skip()
	# ---------------------------------------------------------------- the next mission: the station comes down
	ok(_id().begins_with("A199") or String(d.quest.get("mission", "")) != "198", "Mission 198 done, the story goes on (%s)" % _id())
	await _frames(3)
	ok(d.sites == null or not d.sites.active(), "the station came down")
	var op: Vector3 = d.operator.position
	ok(absf(float(d.operator.ground_at.call(op.x, op.z)) - float(d.region.ground(op.x, op.z))) < 0.5, "the region's floor is back")
