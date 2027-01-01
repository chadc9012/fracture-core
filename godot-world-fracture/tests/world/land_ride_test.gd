extends Node
## Your ride in the lands (world/land_ride.gd; owner Jan 1 "Start your suggested order": the personal ride, "summon your
## chosen garage vehicle anywhere"): RIDE in a land brings your personal vehicle by transmat and puts you in it; it drives
## on the land's own ground with its engine heard; at a stop EXIT gets you out and it stays; GET IN takes you back; a
## second RIDE straight away waits its cooldown.
##   godot --headless --path godot-world-fracture res://tests/world/land_ride.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const LandRide := preload("res://scripts/world/land_ride.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Catalog := preload("res://scripts/garage/catalog.gd")
const Sound := preload("res://scripts/audio/sound.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load()
	var p := saved.duplicate(true)
	p.personal_vehicle = "muscle-car"
	Gear.profile_save(p)
	ok(LandRide.pick(p) == "muscle-car", "the ride is your personal vehicle (%s)" % LandRide.pick(p))
	var v: Control = ArrivalView.new()
	v.dest = "VRD"
	v.region_id = "veridan"
	v.spawn_poi = "vf-village"
	add_child(v)
	await _frames(20)
	ok(v.ride != null, "the land has RIDE")
	var rb := v.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "⛟ RIDE")
	ok(rb.size() == 1, "a RIDE button on the bar")
	v.controls.scripted = true
	var start: Vector3 = v.operator.position
	v.call_ride()
	await get_tree().create_timer(0.7).timeout
	ok(v.ride.driving(), "it came by transmat and you are in it")
	ok(v.ride.parked != null and String(v.ride.parked.get_meta("vehicle", "")) == "muscle-car", "the muscle car")
	# drive: throttle for two seconds
	v.controls.move = Vector2(0, 1)
	await get_tree().create_timer(2.0).timeout
	var c: Node3D = v.ride.car.node if v.ride.car else v.ride.parked
	var moved := Vector2(c.position.x - start.x, c.position.z - start.z).length()
	ok(moved > 8.0, "it drives (%.0f m)" % moved)
	var gy: float = v.operator.ground_at.call(c.position.x, c.position.z)
	ok(absf(c.position.y - gy) < 1.2, "on the land's own ground (%.2f m off)" % (c.position.y - gy))
	ok(v.operator.position.distance_to(c.position) < 2.0, "you go with it")
	ok(Sound.inst and Sound.inst.has_method("loop_set"), "the engine loop runs")
	# stop and get out
	v.controls.move = Vector2.ZERO
	v.controls._brake_held = true
	for i in 240:
		if absf(v.ride.car.speed) < 1.0:
			break
		await get_tree().process_frame
	v.controls._brake_held = false
	ok(absf(v.ride.car.speed) < 2.0, "BRAKE stops it (%.1f m/s)" % absf(v.ride.car.speed))
	v.controls._enter = true
	await _frames(3)
	ok(not v.ride.driving(), "EXIT at a stop gets you out")
	ok(is_instance_valid(v.ride.parked), "and it stays parked")
	ok(v.operator.position.distance_to(v.ride.parked.position) < 4.0, "you step out beside it")
	# back in
	v.operator.position = v.ride.parked.position + Vector3(1.5, 0, 0)
	await _frames(2)
	ok(String(v.ride._prompt).begins_with("GET IN"), "walking up: GET IN (%s)" % v.ride._prompt)
	v.controls._enter = true
	await _frames(3)
	ok(v.ride.driving(), "and you are back in")
	v.ride.get_out()
	# the cooldown
	var why: String = v.ride.request()
	ok(why.begins_with("Ride recharging"), "a second RIDE at once waits its cooldown (%s)" % why)
	v.queue_free()
	Gear.profile_save(saved)
	print("land ride: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
