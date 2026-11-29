extends Node
## A Unique Scenario played in the real Verdant Forest (descent.gd hosts scenario_runner.gd), headless: eight kills
## without a hit offers Hunter's Silence, ACCEPT starts it, its six marksmen go down, it clears, pays and never comes
## again; a second run declined goes on cooldown; one run in which the clock runs out fails.
##   godot --headless --path godot-world-fracture res://tests/mission/scenario_play.tscn
const Descent := preload("res://scripts/mission/descent.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const S := preload("res://scripts/mission/scenarios.gd")
var d: Control
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	for f in ["user://quests.json", "user://profile.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	d = Descent.new()
	add_child(d)
	for i in 10:
		await get_tree().process_frame
	# the chapter's opening scene plays first: skip it (scenarios hold off while a scene plays)
	for i in 600:
		if not d._scene_on():
			break
		d.cutscene._end()
		await get_tree().process_frame
	print("scene on: ", d._scene_on(), " boss: ", d.boss, " quest: ", d.quest.get("id", ""))
	var r: Control = d.scenarios
	ok(r != null, "the forest hosts the scenario runner")
	ok(String(d.world_id) == "veridan", "in the Verdant Forest")
	# eight kills unhit
	r.streak = 8
	r._tick = 0.0
	r._rng.seed = 1
	for i in 3:
		await get_tree().process_frame
	ok(String(r.offer.get("id", "")) == "hunters-silence", "eight kills without a hit offers Hunter's Silence (got %s)" % r.offer.get("id", "none"))
	ok(r._banner != null and r._banner.is_inside_tree(), "the banner is up")
	r._accept()
	await get_tree().process_frame
	ok(String(r.running.get("id", "")) == "hunters-silence" and r._alive() == 6, "accepted: six marksmen in the field (%d)" % r._alive())
	ok(r._line.visible and r._line.text.contains("HUNTER'S SILENCE"), "the timer line shows: " + r._line.text)
	var nex0 := int(Gear.profile_load().get("nex", 0))
	for e in r._spawned:
		e.target.take(99999.0, false)
	for i in 40:
		await get_tree().process_frame
	ok(r.running.is_empty(), "all six down: the scenario is over")
	var p := Gear.profile_load()
	ok(S.is_done(p, "hunters-silence"), "Hunter's Silence is cleared")
	ok(int(p.get("nex", 0)) >= nex0 + 1000, "and paid (%d -> %d)" % [nex0, int(p.get("nex", 0))])
	r.streak = 8
	r._tick = 0.0
	for i in 3:
		await get_tree().process_frame
	ok(r.offer.is_empty() or String(r.offer.id) != "hunters-silence", "it never comes again")
	if not r.offer.is_empty():
		r._decline()
	# Second Wind, nearly down, declined: it cools
	d.enemies.hull = d.enemies.hull_max * 0.1
	r.streak = 3
	r._tick = 0.0
	for i in 3:
		await get_tree().process_frame
	ok(String(r.offer.get("id", "")) == "second-wind", "nearly down and still fighting offers Second Wind")
	r._decline()
	p = Gear.profile_load()
	ok(int(p.scn.cool.get("second-wind", 0)) > int(Time.get_unix_time_from_system()), "declined: it cools down")
	# a timed run that runs out
	d.enemies.hull = d.enemies.hull_max
	r.offer = S.row("elder-vigil")
	r._accept()
	r.time_left = 0.01
	r.goal = { "kind": "hunt", "type": "scout", "count": 1, "secs": 1.0 }
	r._spawn("scout", 30.0)
	for i in 5:
		await get_tree().process_frame
	ok(r.running.is_empty() and not S.is_done(Gear.profile_load(), "elder-vigil"), "out of time: failed, not cleared")
	print("scenario play: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
