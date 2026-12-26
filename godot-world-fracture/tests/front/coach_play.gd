extends Node
## The coach on a real scene (arrival_view): it shows MOVE first, ticks it off when the stick moves, remembers it, and SKIP ends it.
##   godot --path godot-world-fracture res://tests/front/coach_play.tscn   (xvfb-run or headless)
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true
func _check(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _ready() -> void:
	var saved := Gear.profile_load()
	var p := saved.duplicate(true)
	p.erase("coached")
	p.erase("coach_off")
	Gear.profile_save(p)
	var v := Arrival.new()
	v.region_id = "thalassia"
	add_child(v)
	for i in 8:
		await get_tree().process_frame
	var coach: Node = null
	for c in v.controls.get_children():
		pass
	for n in v.get_children():
		if n.get_script() and String(n.get_script().resource_path).ends_with("coach.gd"):
			coach = n
	_check("the coach is attached", coach != null)
	coach._gap = 0.0
	await get_tree().process_frame
	_check("it shows MOVE first", coach._label.visible and coach._label.text.begins_with("MOVE"))
	v.controls.move = Vector2(0.0, -1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("a pushed stick ticks MOVE off", coach.done.has("move") and coach._label.text.begins_with("✓"))
	_check("and it is remembered in the profile", (Gear.profile_load().get("coached", []) as Array).has("move"))
	coach.skip_all()
	_check("SKIP ends the lessons", coach._finished and not coach._label.visible and (Gear.profile_load().get("coached", []) as Array).size() == 11)
	Gear.profile_save(saved)
	print("coach play: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
