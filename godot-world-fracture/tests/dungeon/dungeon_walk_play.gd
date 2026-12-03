extends Node
## Walking a dungeon end to end (owner, Dec 3 "next"): a cleared encounter opens its way on (after WAY_OPEN_T, its ring
## lit at the stage's end); reaching it takes you into the passage — a hall down in the dungeon's look — walked on foot
## with the real mover (stick forward: it carries you down both stairs, step by step), its encounter chest opened by
## standing at it, and its far door on into the next encounter. Profile and gear are put back.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

## n frames, and at least n/60 s of game time: the view counts seconds (dt) and headless runs as fast as it renders
## (about 144 fps), so a bare frame count gave WAY_OPEN_T under half its time and the way never opened
func _frames(n: int) -> void:
	var t := 0.0
	var k := 0
	while k < n or t < float(n) / 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1

func _ready() -> void:
	var saved_p := Gear.profile_load().duplicate(true)
	var saved_g := Gear.load_save().duplicate(true)
	for id in ["arcology_vaults", "stormspire"]:
		var v := View.new()
		v.dungeon_id = id
		v.autopilot = true
		v.walk_through = 1
		add_child(v)
		await _frames(3)
		var first := String(v._st().name)
		v._clear()
		await _frames(5)
		_check("%s: cleared, no cut — still in %s" % [id, first], v.stage == 0 and not v.in_passage)
		await _frames(int(View.WAY_OPEN_T * 60) + 10)
		_check("%s: the way on opens" % id, v._way_t == 0.0 and v._way_mark != null)
		v.operator.position = v.set_d.end
		await _frames(3)
		_check("%s: through it, the passage" % id, v.in_passage and String(v.set_d.root.name) == "Passage" and v.stage == 0)
		if not v.in_passage or not v.set_d.has("chest_at"):
			v.queue_free()          # no passage: the rest can't run (and would stop the test without quitting)
			await _frames(2)
			continue
		# down the hall on foot: the first stair carries you down to the chest's landing
		var cz: float = (v.set_d.chest_at as Vector3).z
		var t := 0.0
		while v.operator.position.z > cz and t < 15.0:
			v.operator.cam_yaw = 0.0
			v.controls.move = Vector2(0, 1)
			await get_tree().process_frame
			t += get_process_delta_time()
		v.controls.move = Vector2.ZERO
		var yb: float = (v.set_d.chest_at as Vector3).y
		_check("%s: walked down the stair to the mid landing" % id, absf(v.operator.position.y - yb) < 0.2, "y %.2f want %.2f" % [v.operator.position.y, yb])
		var before := int(Gear.load_save().get("next_id", 1))
		t = 0.0
		while t < 1.5:
			v.operator.position = (v.set_d.chest_at as Vector3) + Vector3(1.3, 0, 0)
			v.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
			t += get_process_delta_time()
		_check("%s: the encounter chest opens where it stands" % id, v._pchest.get("open", false) and int(Gear.load_save().get("next_id", 1)) == before + 1)
		t = 0.0
		var s0 := v.stage
		while v.stage == s0 and t < 20.0:
			var e: Vector3 = v.set_d.end if v.in_passage else Vector3.ZERO
			var dv := e - v.operator.position
			v.operator.cam_yaw = atan2(-dv.x, -dv.z)
			v.controls.move = Vector2(0, 1)
			await get_tree().process_frame
			t += get_process_delta_time()
		v.controls.move = Vector2.ZERO
		await _frames(3)
		_check("%s: its far door, on into %s" % [id, String(v._stages()[1].name)], v.stage == 1 and not v.in_passage and String(v.set_d.root.name) != "Passage")
		v.queue_free()
		await _frames(2)
	# the old cut for autopilot runs
	var a := View.new()
	a.dungeon_id = "arcology_vaults"
	a.autopilot = true
	add_child(a)
	await _frames(3)
	a._clear()
	_check("autopilot keeps the timed cut", not a.walks() and a._end_t > 0.0)
	a.queue_free()
	await _frames(2)
	Gear.profile_save(saved_p)
	Gear.save(saved_g)
	print("Dungeon walk play: ", ok)
	get_tree().quit(0 if ok else 1)
