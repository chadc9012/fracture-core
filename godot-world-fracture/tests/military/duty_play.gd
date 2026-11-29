extends Node
## Serving at Fort Kessler (fort_duty.gd): an enlisted operator wears the garrison's uniform, the DUTY ROSTER gives three
## duties with a fire team of two that falls in, raiders are fair game (no stars), each clear pays army pay by rank and
## counts on the profile; a civilian gets no roster.
##   godot --headless --path godot-world-fracture res://tests/military/duty_play.tscn
const FortView := preload("res://scripts/military/fort_view.gd")
const FortDuty := preload("res://scripts/military/fort_duty.gd")
var ok := true
var v: Control

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

var _kept: Variant = null

func _ready() -> void:
	# the duties pay into a profile: keep the machine's own and put it back after
	_kept = FileAccess.get_file_as_string("user://profile.json") if FileAccess.file_exists("user://profile.json") else null
	v = FortView.new()
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.set_process(false)
	v.controls.scripted = true
	v.soldier = { "army": { "rank": 3 }, "nex": 0, "xp": 0 }
	# a civilian gets no roster
	v.soldier = {}
	v.duty.start("range")
	check("a civilian can't take a duty", not v.duty.active())
	v.soldier = { "army": { "rank": 3 }, "nex": 0, "xp": 0 }
	v.duty.uniform()
	v.operator.position = FortDuty.BOARD + Vector3(0, 0, 2)
	v._process(0.05)
	check("by the barracks: the DUTY ROSTER prompt (%s)" % v._near, v._near == "DUTY ROSTER")
	# the range
	v.duty.start("range")

	var tags: Array = []
	for e in v.duty.squad:
		var l: Label3D = e.mover.get_node_or_null("Callsign")
		tags.append(l.text if l else "")
	check("the fire team by name: %s" % str(tags), tags == ["PVT TEO MARSH", "PVT DANA KIM"])
	var Lines := load("res://scripts/cinema/lines.gd")
	var unvoiced := []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/duty_lines.json"))
	for l in d.lines:
		if not Lines.has(String(l.id)):
			unvoiced.append(l.id)
	check("every bark is voiced (%d)" % d.lines.size(), unvoiced.is_empty() and d.lines.size() >= 20)
	check("RANGE QUALIFICATION: on the line, a fire team of two on your side", v.duty.active() and v.duty.squad.size() == 2 and v.duty.squad.all(func(e): return e.team == v.enemies.operator_team))
	var guard := 0
	while v.duty.active() and guard < 4000:
		guard += 1
		v._process(0.05)
		for tg in v.duty.range_up():
			tg.take(999.0)
	check("ten targets down: qualified (%s %s, %d hits, %d guard)" % [v.duty.result, v.duty.why, v.duty._hits, guard], v.duty.result == "won" and FortDuty.clears(v.soldier, "range") == 1)
	check("army pay by rank (%d Nex)" % int(v.soldier.get("nex", 0)), int(v.soldier.get("nex", 0)) == FortDuty.pay(v.soldier, FortDuty.row("range"))[0])
	check("the fire team is dismissed", v.duty.squad.is_empty())
	# the patrol
	v.duty.start("patrol")
	var team: Array = v.duty.squad.duplicate()
	for i in 20:
		v._process(0.05)
	var near := 0
	for e in team:
		if e.goal != null and (e.goal as Vector3).distance_to(v.operator.position) < 5.0 or e.mover.position.distance_to(v.operator.position) < 5.0:
			near += 1
	check("the fire team falls in beside you (%d of 2)" % near, near == 2)
	# walk off: they follow
	v.operator.position += Vector3(0, 0, -30.0)
	for i in 160:
		v._process(0.05)
	var close := 0
	for e in team:
		if e.mover.position.distance_to(v.operator.position) < 8.0:
			close += 1
	check("walk thirty metres and they keep up (%d of 2)" % close, close == 2)
	for c in FortDuty.PATROL:
		for i in 20:
			v.operator.position = c
			v._process(0.05)
	check("four checkpoints walked: the fence is cut (%d raiders)" % v.duty._alive_raiders(), v.duty._breach and v.duty._alive_raiders() == 6)
	for r in v.duty._raiders:
		v.enemies._last_hitter.erase(r)
		r.target.take(9999.0)
	for i in 6:
		v._process(0.05)
	check("raiders down: patrol complete, and no star for them (%d)" % v.stars, v.duty.result == "won" and v.stars == 0)
	# the gate
	v.duty.start("gate")
	guard = 0
	var waves := 0
	while v.duty.active() and guard < 3000:
		guard += 1
		v._process(0.05)
		if v.duty._alive_raiders() > 0:
			waves = v.duty._wave
			for r in v.duty._raiders:
				if r.target.alive():
					r.target.take(9999.0)
	check("three waves held at the gate (%s, wave %d)" % [v.duty.result, waves], v.duty.result == "won" and waves == 3 and v.stars == 0)
	check("each duty counted on the profile", FortDuty.clears(v.soldier, "patrol") == 1 and FortDuty.clears(v.soldier, "gate") == 1)
	v.soldier["army"]["rank"] = 6
	check("a Captain's Teo is a Corporal", v.duty.rank_of("teo") == "CPL" and v.duty.rank_of("kim") == "PVT")
	# wasted fails it
	v.duty.start("range")
	v.duty.on_wasted()
	check("WASTED fails a duty", v.duty.result == "failed" and not v.duty.active())
	if _kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://profile.json"))
	else:
		var w := FileAccess.open("user://profile.json", FileAccess.WRITE)
		w.store_string(String(_kept))
		w.close()
	print("duty play test: " + str(ok))
	get_tree().quit(0 if ok else 1)
