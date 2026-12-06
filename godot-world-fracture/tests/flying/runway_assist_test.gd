extends SceneTree
## runway_assist.gd: the approach numbers against a runway (either end), the HUD cue (distance, turn, glide), and the
## assist window (wings levelled, the nose eased on only with the stick centred, nothing outside the window)
const RA := preload("res://scripts/flying/runway_assist.gd")
const Handling := preload("res://scripts/driving/vehicle_handling.gd")
var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _init() -> void:
	# Fort Kessler's runway: x = 150, z -500 .. 260
	var a := Vector3(150, 0, -500)
	var b := Vector3(150, 0, 260)
	# 2 km short of the south end, on the centre line, nose north (-z: yaw 0), on a 3° path
	var m := RA.metrics(Vector3(150, 105, 2260), 0.0, a, b)
	check("lands toward the end the nose points at (threshold the south end: %.0f m)" % m.to_threshold, m.valid and absf(m.to_threshold - 2000.0) < 1.0)
	check("on the centre line, on the heading", absf(m.lateral) < 0.01 and absf(m.heading_err) < 1e-4)
	check("cue: 2.0 km, on heading, on glide (%s)" % RA.cue(m), RA.cue(m) == "RWY 2.0 km   ON HDG   ON GLIDE")
	check("high above the path", RA.cue(RA.metrics(Vector3(150, 320, 2260), 0.0, a, b)).ends_with("HIGH"))
	check("low under it", RA.cue(RA.metrics(Vector3(150, 20, 2260), 0.0, a, b)).ends_with("LOW"))
	# nose 10° right of the runway (yaw -10°): turn left
	var r := RA.metrics(Vector3(150, 105, 2260), deg_to_rad(-10.0), a, b)
	check("10° right of heading: the cue says turn left (%s)" % RA.cue(r), RA.cue(r).contains("◄ 10°"))
	var l := RA.metrics(Vector3(150, 105, 2260), deg_to_rad(10.0), a, b)
	check("10° left of heading: the cue says turn right (%s)" % RA.cue(l), RA.cue(l).contains("10° ►"))
	# east of the centre line looking north: right of it
	check("east of the line reads as right of it", RA.metrics(Vector3(170, 50, 1000), 0.0, a, b).lateral > 0.0)
	# from the north, nose south (yaw PI): the north end is the threshold
	var n := RA.metrics(Vector3(150, 60, -1500), PI, a, b)
	check("from the other end: the north end is the threshold (%.0f m)" % n.to_threshold, absf(n.to_threshold - 1000.0) < 1.0 and absf(n.heading_err) < 1e-4)
	check("over the strip", RA.cue(RA.metrics(Vector3(150, 5, 0), 0.0, a, b)).begins_with("RWY · OVER THE STRIP"))
	check("far off: no cue", RA.cue(RA.metrics(Vector3(150, 500, 9000), 0.0, a, b)) == "")
	# the assist: inside the window, rolled 0.5 and 8° off with the stick centred
	var st := Handling.State.new()
	st.airborne = true
	st.roll = 0.5
	st.yaw = deg_to_rad(-8.0)
	for i in 60:
		var mm := RA.metrics(Vector3(150, 40, 800), st.yaw, a, b)
		RA.assist(st, mm, 0.0, 1.0 / 30.0)
	check("two seconds in the window: wings near level (%.3f)" % st.roll, absf(st.roll) < 0.01)
	check("and the nose eased toward the heading (%.1f°)" % rad_to_deg(st.yaw), rad_to_deg(st.yaw) > -5.5 and rad_to_deg(st.yaw) < 0.0)
	var held := Handling.State.new()
	held.airborne = true
	held.yaw = deg_to_rad(-8.0)
	for i in 60:
		RA.assist(held, RA.metrics(Vector3(150, 40, 800), held.yaw, a, b), 0.8, 1.0 / 30.0)
	check("stick held: the nose stays the pilot's", absf(rad_to_deg(held.yaw) + 8.0) < 1e-3)
	var high := Handling.State.new()
	high.airborne = true
	high.roll = 0.5
	check("outside the window (600 m up): no help", not RA.assist(high, RA.metrics(Vector3(150, 600, 800), 0.0, a, b), 0.0, 0.1) and high.roll == 0.5)
	var ground := Handling.State.new()
	ground.roll = 0.5
	check("on the ground: no help", not RA.assist(ground, RA.metrics(Vector3(150, 0, 800), 0.0, a, b), 0.0, 0.1))
	print("runway assist: %s" % ok)
	quit(0 if ok else 1)
