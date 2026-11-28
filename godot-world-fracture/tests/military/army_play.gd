extends Node
## Joining the army (army.gd, the ARMY side missions R01-R06): enlisting is a choice, each mission needs the rank before
## it, promotions pay, DISCHARGE takes you out; and Fort Kessler (fort_view.gd) lets a soldier in without a warning,
## lets them fire on the range, signs out the tank from Sergeant and the jets from Lieutenant — and a soldier put down is
## still a soldier put down.
##   godot --headless --path godot-world-fracture res://tests/military/army_play.tscn
const Army := preload("res://scripts/military/army.gd")
const FortView := preload("res://scripts/military/fort_view.gd")
const SideMission := preload("res://scripts/mission/side_mission.gd")
var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	_rules()
	await _fort()
	print("army play test: " + str(ok))
	get_tree().quit(0 if ok else 1)

func _rules() -> void:
	var line: Array = []
	for m in SideMission.missions():
		if String(m.get("category", "")) == "army":
			line.append(m)
	check("six army missions, R01 to R06", line.size() == 6 and String(line[0].id) == "R01" and String(line[5].id) == "R06")
	var p := { "nex": 0, "xp": 0 }
	check("a civilian: the recruiting desk is open, Basic Training is not", Army.mission_open(line[0], p) and not Army.mission_open(line[1], p))
	check("a civilian can't sign out a truck", not Army.cleared(p, "truck"))
	var l := Army.promote(p, 1, "R01")
	check("enlisting makes a Recruit and pays", Army.rank(p) == 1 and Army.title(p) == "Recruit" and int(p.nex) == 250 and not l.is_empty())
	check("enlisted: the desk closes, Basic Training opens", not Army.mission_open(line[0], p) and Army.mission_open(line[1], p) and not Army.mission_open(line[2], p))
	check("a promotion is never a demotion", Army.promote(p, 1).is_empty() and Army.rank(p) == 1)
	for i in range(1, 6):
		Army.promote(p, int(line[i].army.rank), String(line[i].id))
		check("%s makes a %s" % [line[i].id, Army.RANKS[int(line[i].army.rank)]], Army.rank(p) == int(line[i].army.rank))
		if i < 5:
			check("  and opens %s" % line[i + 1].id, Army.mission_open(line[i + 1], p))
	check("a Captain signs out jets, the tank and trucks", Army.cleared(p, "jet") and Army.cleared(p, "tank") and Army.cleared(p, "truck"))
	var q := { "army": { "rank": 4 } }
	check("a Sergeant: the tank, not the jets", Army.cleared(q, "tank") and not Army.cleared(q, "jet"))
	Army.discharge(p)
	check("discharged: a civilian, and the desk is open again", Army.rank(p) == 0 and Army.mission_open(line[0], p))

func _fort() -> void:
	var v := FortView.new()
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.set_process(false)
	v.controls.scripted = true
	v.soldier = { "army": { "rank": 4 } }     # a Sergeant
	for i in 200:
		v.operator.position = Vector3(-200, 0, 240)
		v._process(0.05)
	check("a Sergeant walks the base: no warning, no stars", v.stars == 0 and v._warn == 0.0 and v._welcomed)
	v.controls.fire = true
	for i in 10:
		v._process(0.05)
	v.controls.fire = false
	check("and fires on the range without a star", v.stars == 0)
	var tk: Node3D = null
	for c in v.rides.parked:
		if String(c.get_meta("vehicle", "")) == "goliath-tank":
			tk = c
	if tk:
		v.operator.position = tk.position + Vector3(3, 0, 0)
		v.controls._enter = true
		v._process(0.05)
		check("the tank is signed out to a Sergeant: no stars", v.rides.driving() and v.stars == 0)
		v.controls._enter = true
		v._process(0.05)
	var jet: Node3D = v.air.parked[0]
	v.operator.position = jet.position + Vector3(0, 0, 4)
	v.controls._enter = true
	v._process(0.05)
	check("a jet is not: three stars for a Sergeant", v.air.flying() and v.stars >= 3)
	v.queue_free()
	await get_tree().process_frame
	var w := FortView.new()
	add_child(w)
	for i in 3:
		await get_tree().process_frame
	w.set_process(false)
	w.controls.scripted = true
	w.soldier = { "army": { "rank": 5 } }
	var jet2: Node3D = w.air.parked[0]
	w.operator.position = jet2.position + Vector3(0, 0, 4)
	w.controls._enter = true
	w._process(0.05)
	check("a Lieutenant takes a jet with the tower's blessing", w.air.flying() and w.stars == 0)
	var sol: RefCounted = null
	for e in w.enemies.enemies:
		if e.type == "soldier" and e.target.alive():
			sol = e
			break
	w.enemies._last_hitter.erase(sol)
	sol.target.take(9999.0)
	for i in 4:
		w._process(0.05)
	check("but a soldier put down still sets the base on you (%d)" % w.stars, w.stars >= 2)
