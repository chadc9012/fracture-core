extends Node
## Apartment 12-04 as home after Mission 1 (owner, Nov 28 — GTA's sleep and save): the door opens the apartment with no
## alarm and no story; SLEEP on the bed until morning or until night saves the game and tells the street the hour; the
## front door goes back out. The sleeper lies on the bed's surface, head on its pillow.
##   godot --headless --path godot-world-fracture res://tests/mission/home_sleep.tscn
const Mission := preload("res://scripts/mission/mission_01.gd")
const Cinema := preload("res://scripts/mission/m01_cinema.gd")
var m: Control
var fails := 0
var _kept := {}

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	for p in ["user://mission01.json", "user://profile.json"]:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
	var w := FileAccess.open("user://mission01.json", FileAccess.WRITE)
	w.store_string(JSON.stringify({ "phase": "DONE", "done": ["dress", "breakfast", "phone", "mail", "news"] }))
	w.close()
	ok(Mission.done_before(), "Mission 1 counts as played")
	Mission.skip_cinema = true
	Mission.home = true
	m = Mission.new()
	add_child(m)
	await m.built
	ok(m.room == "apt" and m._home and not m._alarm_lit, "home: in 12-04, no alarm")
	var tags := []
	for it: Dictionary in m._interacts:
		if it.room == "apt" and (it.cond as Callable).call():
			tags.append(it.tag)
	ok(tags.has("sleep") and tags.has("home_out") and not tags.has("to_hall"), "the bed to sleep in and the door out (%s)" % str(tags))
	# the sleeper: on the bed, head by the pillow
	var sl: Node3D = m._cine_props.get("sleeper")
	var head: Vector3 = Cinema.sleep_head_at(m)
	var bed: Dictionary = Cinema.BEDS[Cinema.bed_kind(m)]
	ok(sl != null and head.y > float(bed.pillow) and head.y < float(bed.pillow) + 0.25, "the sleeper's head rests on the pillow (%.2f over %.2f)" % [head.y, float(bed.pillow)])
	await m._sleep(true)
	var p := FileAccess.open("user://profile.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(p.get_as_text())
	ok(m.wake_night == true and String(d.get("home_time", "")) == "night" and int(d.get("slept", 0)) >= 1, "slept until night: saved, the street will be at night")
	await m._sleep(false)
	ok(m.wake_night == false, "slept until morning: the street by day")
	ok(not (m._cine_props.get("sleeper") as Node3D).visible and m.op.visible, "up again by the bed")
	for k in _kept:
		if _kept[k] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(k))
		else:
			var f2 := FileAccess.open(k, FileAccess.WRITE)
			f2.store_string(String(_kept[k]))
	print("home sleep test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)
