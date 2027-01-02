extends "res://tests/mission/descent_play_test.gd"
const Tutor := preload("res://scripts/front/tutor.gd")   # the tutorial lessons are marked done: these tests drive the story, not the controls
## The beta run-through (owner, Nov 28: "i want my beta test to have 20 missions available … a great experience for the
## people testing it"). Plays, from a fresh save, the 20 beta missions of the main story — Mission 01 is m01_play's, then
## the Aftershock line's Missions 02–20 (over the Fracture Descent hand-over after Mission 10) — and then the original
## campaign (02–25) to its closing panel, chapter after chapter, through the runner's own objective loop: the operator is
## put on each waypoint (walking is campaign_play's job), the hostiles each chapter sends are downed through gunplay's real
## hit path, survive / hack timers are wound on, bosses are broken through the same hits, choices are picked, scenes skipped,
## chapter cards continued, and a story race is handed a win. Each mission must be toasted complete and land in the profile,
## on the right world, with no chapter stalled.
##   godot --headless --path godot-world-fracture res://tests/mission/beta_run.tscn   (LINE=main|original for one)
const Campaign := preload("res://scripts/mission/campaign.gd")
const Aftershock := preload("res://scripts/mission/aftershock.gd")
const STALL := 120.0      # seconds of game time a chapter may take before it counts as stuck
const BETA_LAST := "22"   # the main story's 20th mission (the Canon Bible, Jan 2 2027: Mission 20 is a side mission now)
var _line: GDScript = Campaign

func _clean() -> void:
	for f in ["user://campaign.json", "user://aftershock.json", "user://profile.json", "user://quests.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Tutor.mark_all_done()

func _open() -> void:
	d = _line.new()
	add_child(d)
	for i in 5:
		await get_tree().process_frame

func _ready() -> void:
	var only := OS.get_environment("LINE")
	if only != "original":
		await _run(Aftershock, BETA_LAST)
		await _run_descent()
	if only != "main":
		await _run(Campaign, "")
	print("beta run test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)

## one story line from a fresh save, up to the end of mission `last` ("" = to its closing panel)
func _run(line: GDScript, last: String) -> void:
	_line = line
	_clean()
	var from := OS.get_environment("START")   # look-dev: begin the main story at a chapter (its earlier ones counted done)
	if from != "" and line == Aftershock:
		var ids: Array = Aftershock.new().chapters.map(func(c): return String(c.id))
		var f := FileAccess.open("user://aftershock.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({ "done": ids.slice(0, ids.find(from)), "current": from, "kills": 0, "relay": 0, "timer": 0.0, "wave": 0, "stage": 0 }))
		f = null
	await _open()
	var name := "main story" if line == Aftershock else "original campaign"
	var missions: Array = []
	var chapters := 0
	for c in d.chapters:
		if not missions.has(String(c.mission)):
			if last != "" and missions.has(last):
				break
			missions.append(String(c.mission))
		chapters += 1
	var stuck := ""
	var seen := {}
	var t0 := Time.get_ticks_msec()
	var toasted: Array = []
	var hook := func(t: String) -> void:
		if t.begins_with("MISSION "):
			toasted.append(t.split(" ")[1])
	while d and d._done_panel == null:
		d.controls.toast_hook = hook
		await _cards()
		var id := String(d.quest.get("id", ""))
		if id == "" or String(d.progress.current) == d.ACT_END:
			break
		var m := String(d._quest_def(id).get("mission", ""))
		if last != "" and not missions.has(m):
			break
		var world_ok: bool = d.world_id == String(d._quest_def(id).get("world", d.world_id))
		if not world_ok:
			ok(false, "%s plays on %s, not %s" % [id, d.world_id, String(d._quest_def(id).world)])
		var done: bool = await _play_chapter(id)
		if not done:
			stuck = id
			break
		seen[id] = true
	var credited: Array = Campaign._profile().get(d._done_key(), [])
	ok(stuck == "", "%s: no chapter stalls%s" % [name, "" if stuck == "" else ": stuck on %s (%s)" % [stuck, _state()]])
	ok(seen.size() == chapters, "%s: every chapter played: %d of %d" % [name, seen.size(), chapters])
	for m in missions:
		# the toast shows the Canon Bible's number (campaign.gd number_of), the profile keeps the id
		var shown := Campaign.number_of(m, d._story())
		ok(toasted.has(shown) and credited.has(m), "%s: Mission %s complete (toasted %s) and in the profile (%s)" % [name, m, str(toasted.has(shown)), str(credited.has(m))])
	if last == "":
		ok(d != null and d._done_panel != null, "%s: ends on its closing panel" % name)
	print("     %s: %d missions, %d chapters in %.0f s" % [name, missions.size(), seen.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	await _close()

## the Fracture Descent (fd-02 to fd-07), the road out of Nexus the main story hands over to after Mission 10: every quest
## through the same objective loop, to its end card
func _run_descent() -> void:
	_line = Descent
	_clean()
	await _open()
	var ids: Array = Descent.QUESTS.map(func(q): return String(q.id))
	var stuck := ""
	var t0 := Time.get_ticks_msec()
	while d and String(d.progress.current) != d.ACT_END:
		var id := String(d.quest.get("id", ""))
		if id == "":
			break
		if not await _play_chapter(id):
			stuck = id
			break
	ok(stuck == "", "Fracture Descent: no quest stalls%s" % ("" if stuck == "" else ": stuck on %s (%s)" % [stuck, _state()]))
	ok(d != null and (d.progress.done as Array) == ids, "Fracture Descent: every quest done in order: %s" % str(d.progress.done if d else []))
	ok(Descent.chapter_cleared(), "Fracture Descent: cleared, so the story goes on to Chapter 2")
	print("     Fracture Descent: %d quests in %.0f s" % [ids.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	await _close()

## a chapter's title card: CONTINUE THE STORY; the Fracture Descent's card (after Mission 10) hands over to the Descent,
## which descent_play plays: here it is marked cleared and the story comes back for Chapter 2, as the game does
func _cards() -> void:
	if not ("_card" in d) or d._card == null:
		return
	var label := (d._card.find_children("*", "Label", true, false)[0] as Label).text
	if label.contains("FRACTURE DESCENT"):
		var qf := FileAccess.open("user://quests.json", FileAccess.WRITE)
		qf.store_string(JSON.stringify({ "current": "done", "done": [] }))
		qf = null
		d._card.queue_free()
		d._card = null
		d._card_for = ""
		d._begin(String(d.progress.current))
		await _frames(2)
		if d._card == null:
			return
	for b in d._card.find_children("*", "Button", true, false):
		if (b as Button).text == "CONTINUE THE STORY":
			(b as Button).pressed.emit()
			break
	await _frames(2)

func _state() -> String:
	if d == null:
		return "no runner"
	return "card %s, kind %s, progress %s, waypoint %s, op %s, boss %s, scene %s, alive %d, spawn_t %.1f, enemies %d" % [str("_card" in d and d._card != null), String(d.quest.get("kind_real", d.quest.kind)), str(d.progress.current), str(d.waypoint.round()), str(d.operator.position.round()), str(d.boss != null and not d.boss.rules.dead), str(d.cutscene.playing), d._alive(), d._spawn_t, d.enemies.enemies.size()]

## drives the chapter `id` until the runner moves on; false when it never does
func _play_chapter(id: String) -> bool:
	var picked := false
	var t := 0.0
	while t < STALL:
		t += minf(get_process_delta_time(), 0.05)
		if d == null or d._done_panel != null or String(d.quest.get("id", "")) != id or String(d.progress.current) == d.ACT_END:
			return true
		if "_card" in d and d._card != null:
			return true   # a chapter card: _cards() takes it
		if d.cutscene and d.cutscene.playing:
			d.cutscene._end()
			await _frames(2)
			continue
		if "choice_view" in d and d.choice_view and d.choice_view.visible and not picked:
			picked = true
			var def: Dictionary = d._quest_def(id)
			var opts: Array = def.get("options", [])
			ok(not opts.is_empty(), "%s offers its choice" % id)
			d.choice_view.chosen.emit(String(opts[0][0]) if not opts.is_empty() else "a")
			await _frames(2)
			continue
		if "race_view" in d and d.race_view:
			# a story race: race_play / racing tests drive the race itself; here the grid is handed the win
			ok(d.race_view.track_id != "", "%s opens its race on %s" % [id, d.race_view.track_id])
			d._raced = id
			d.race_view.queue_free()
			d.race_view = null
			d._complete()
			await _frames(2)
			continue
		var kind := String(d.quest.get("kind", ""))
		match kind:
			"reach", "trace", "hack", "core":
				if d.waypoint != Vector3.ZERO and Vector2(d.waypoint.x - d.operator.position.x, d.waypoint.z - d.operator.position.z).length() > 4.0:
					d.operator.position = d._on_ground(d.waypoint) + Vector3(0, 0.1, 0)
					d.operator.velocity = Vector3.ZERO
			"survive":
				if int(d.progress.stage) == 0:
					d.progress.timer = float(d.quest.amount)
				elif d.waypoint != Vector3.ZERO:
					d.operator.position = d._on_ground(d.waypoint) + Vector3(0, 0.1, 0)
		if kind == "hack":
			d.progress.timer = maxf(float(d.progress.timer), float(d.quest.amount))
		_down_hostiles()
		if d.boss and not d.boss.rules.dead and d.boss.target and d.boss.target.alive():
			d.gunplay.grenade_hit(d.boss.target, 5000.0, d.boss.target.box.get_center())
		# the operator stays alive through it (the tester's own skill is not under test)
		d.enemies.hull = d.enemies.hull_max
		await get_tree().process_frame
	return false

func _down_hostiles() -> void:
	for e in d.enemies.enemies:
		if e.team != d.enemies.operator_team and e.state != Enemies.State.DOWN and e.target.alive():
			d.gunplay.grenade_hit(e.target, 99999.0, e.target.box.get_center())
