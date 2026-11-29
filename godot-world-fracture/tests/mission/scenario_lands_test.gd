extends Node
## Unique Scenarios in a land you fly to (arrival_view.gd hosts scenario_runner.gd): the Shattered Expanse, armed, by the
## violet gorge (frontier_land.gd) with five clean kills offers Convergence Echo; accepted, the Harbinger takes the field;
## brought down, it clears. Unarmed, nothing is ever offered.
##   godot --headless --path godot-world-fracture res://tests/mission/scenario_lands.tscn
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const StreetSlice := preload("res://scripts/city/street_slice.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const S := preload("res://scripts/mission/scenarios.gd")
var fails := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://profile.json"))
	StreetSlice.force_armed = false
	var a = Arrival.new()
	a.dest = "SHX"
	add_child(a)
	for i in 10:
		await get_tree().process_frame
	ok(String(a.world_id) == "crystal-badlands", "landed in the Shattered Expanse (%s)" % a.world_id)
	var spots: Dictionary = a.region.get_meta("board_spots", {})
	ok(spots.has("gorge"), "the violet gorge stands here")
	var g: Vector3 = spots.get("gorge", Vector3.ZERO)
	a.operator.position = Vector3(g.x + 20.0, a.region.ground(g.x + 20.0, g.z), g.z)
	var r = a.scenarios
	r.streak = 5
	r._tick = 0.0
	for i in 3:
		await get_tree().process_frame
	ok(r.offer.is_empty(), "unarmed: nothing is offered (armed=%s)" % a.armed)
	a.armed = true
	r.streak = 5
	r._tick = 0.0
	for i in 3:
		await get_tree().process_frame
	ok(String(r.offer.get("id", "")) == "convergence-echo", "armed, by the gorge, five clean kills: Convergence Echo (%s)" % r.offer.get("id", "none"))
	if r.offer.is_empty():
		get_tree().quit(1)
		return
	r._accept()
	for i in 5:
		await get_tree().process_frame
	ok(r._boss != null and is_instance_valid(r._boss), "the Harbinger takes the field")
	r._boss.killed.emit("harbinger", {})
	for i in 3:
		await get_tree().process_frame
	ok(r.running.is_empty() and S.is_done(Gear.profile_load(), "convergence-echo"), "brought down: cleared")
	ok((Gear.profile_load().get("titles", []) as Array).has("Echo-Breaker"), "and the title Echo-Breaker is yours")
	print("scenario lands: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
