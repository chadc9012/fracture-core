extends Node
## The flight feel pass (owner, Dec 4: "driving flying the whole works nothing can be basic"), skyways_view.gd headless
## with the frame stepped by hand: a jet's BURN button lights the afterburner off its own tank (faster, then it burns out
## and refills), the view widens with speed and more on the burner, the horizon banks with a hard turn, the frame shakes
## in a hard turn at speed; a helicopter has no burner but its rotor beats in the camera.
## Run: godot --headless --path . res://tests/flying/flight_feel_play.tscn

const SkywaysView := preload("res://scripts/flying/skyways_view.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://profile.json"))
	var v := SkywaysView.new()
	v.craft_id = "vanguard-jet"
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	var gb: Button = v.controls._gas_button
	check("a jet gets the BURN button", v.controls.has_burner and (gb == null or (gb.visible and gb.text == "BURN")))
	var fov0: float = v.cam.fov
	# take off and climb out
	v.controls.scripted = true
	v.controls.move = Vector2(0.0, 1.0)
	v.controls._brake_held = true
	var t := 0.0
	while not v.state.airborne and t < 30.0:
		v._process(0.05)
		t += 0.05
	for i in 120:
		v._process(0.05)
	v.controls._brake_held = false
	for i in 200:
		v._process(0.05)
	var cruise: float = v.state.speed
	var fov_cruise: float = v.cam.fov
	check("the view widens with speed (%.1f° → %.1f°)" % [fov0, fov_cruise], fov_cruise > fov0 + 4.0)
	# light the burner for 3 s
	v.controls._gas_held = true
	for i in 60:
		v._process(0.05)
	check("BURN lights the burner and the jet runs faster (%.0f → %.0f m/s)" % [cruise, v.state.speed], v.burning and v.state.speed > cruise + 8.0)
	check("…the view widens further on it (%.1f°)" % v.cam.fov, v.cam.fov > fov_cruise + 3.0)
	check("…and its tank drains (%d%%)" % int(v.burn * 100.0), v.burn < 0.7 and v._hud.text.contains("BURN"))
	for i in 120:
		v._process(0.05)
	check("the burner burns out on an empty tank and stays out while BURN is held (%d%%)" % int(v.burn * 100.0), not v.burning and v.burn < 0.25 and v._burn_lock)
	v.controls._gas_held = false
	for i in 60:
		v._process(0.05)
	check("…and it refills off the burner", v.burn > 0.2)
	# a hard turn at speed: the horizon banks and the frame shakes
	v.controls.move = Vector2(1.0, 1.0)
	for i in 40:
		v._process(0.05)
	var bank: float = absf(v._cam_roll)
	check("a hard turn banks the horizon (%.1f°)" % rad_to_deg(bank), bank > deg_to_rad(4.0))
	check("…and the G shakes the frame", v._shake > 0.2 and (absf(v.cam.h_offset) > 0.0 or absf(v.cam.v_offset) > 0.0))
	v.controls.move = Vector2(0.0, 1.0)
	for i in 80:
		v._process(0.05)
	check("level again, the horizon comes back (%.2f°)" % rad_to_deg(v._cam_roll), absf(v._cam_roll) < deg_to_rad(1.0))
	v.queue_free()
	await get_tree().process_frame
	# a helicopter: no burner, the rotor beats once it lifts
	var h := SkywaysView.new()
	h.craft_id = "rift-helicopter"
	add_child(h)
	for i in 3:
		await get_tree().process_frame
	var hb: Button = h.controls._gas_button
	check("a helicopter has no BURN", not h.controls.has_burner and (hb == null or not hb.visible))
	h.controls.scripted = true
	h.controls._brake_held = true
	for i in 80:
		h._process(0.05)
	check("the rotor beats in the camera once it lifts", h.state.airborne and h._shake > 0.08)
	print("flight feel: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
