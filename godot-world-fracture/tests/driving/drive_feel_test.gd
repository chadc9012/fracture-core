extends SceneTree
## The driving feel pass (owner, Dec 4: "driving flying the whole works nothing can be basic"), street_car.gd headless:
## a brake-tap drift any car can do (the tail steps out, it holds on the throttle, scrubs less than a skid and ends when
## the wheel straightens); the body leans on its springs (nose dips braking, squats on launch, rolls out of a turn) and
## settles; the gears climb and shift; a parked car is level.
const Car = preload("res://scripts/driving/street_car.gd")
const DT := 1.0 / 60.0

var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _car() -> Array:
	var n := Node3D.new()
	root.add_child(n)
	var car := Car.new(n, "tuner", { "max_speed": 40.0, "acceleration": 10.0, "steering": 1.2, "braking": 16.0 })
	car.bounds = Rect2(-2000, -2000, 4000, 4000)
	return [n, car]

func _init() -> void:
	# --- launch squat, cruising level, braking dive
	var r := _car()
	var n: Node3D = r[0]
	var car = r[1]
	var squat := 0.0
	for i in 20:
		car.step(DT, 1.0, 0.0, 0.0)
		squat = minf(squat, car.body_pitch)
	_check("the nose lifts (squats) pulling away", squat < -0.01, "%.3f rad" % squat)
	for i in 240:
		car.step(DT, 1.0, 0.0, 0.0)
	var cruise_speed: float = car.speed
	var dive := 0.0
	for i in 25:
		car.step(DT, 0.0, 0.0, 1.0)
		dive = maxf(dive, car.body_pitch)
	_check("the nose dips under braking", dive > 0.02 and dive <= Car.LEAN_MAX * 1.6, "%.3f rad" % dive)
	_check("the lean shows on the node's pitch, never its heading", absf(n.rotation.x + car.body_pitch) < 1e-5 and absf(n.rotation.y) < 1e-4)

	# --- cornering roll: out of the turn, then settles on a straight
	r = _car()
	n = r[0]; car = r[1]
	for i in 240:
		car.step(DT, 1.0, 0.0, 0.0)
	var roll := 0.0
	for i in 40:
		car.step(DT, 0.6, 1.0, 0.0)       # wheel full left (steer +1 = left)
		roll = car.body_roll if absf(car.body_roll) > absf(roll) else roll
	_check("the body rolls in a hard turn", absf(roll) > 0.02, "%.3f rad" % roll)
	for i in 120:
		car.step(DT, 0.5, 0.0, 0.0)
	_check("…and settles back on the straight", absf(car.body_roll) < 0.006, "%.4f rad" % car.body_roll)

	# --- the drift: same entry speed, a plain hard turn vs a brake-tap drift
	var drift_car := _car()
	var plain_car := _car()
	for c in [drift_car[1], plain_car[1]]:
		for i in 300:
			c.step(DT, 1.0, 0.0, 0.0)
	var dc = drift_car[1]
	var pc = plain_car[1]
	var v_in: float = dc.speed
	dc.step(DT, 0.0, 1.0, 1.0)            # the kick: brake + full lock
	_check("a brake tap with the wheel over kicks a drift", dc.drifting, "at %.0f km/h" % (v_in * 3.6))
	pc.step(DT, 0.0, 1.0, 0.0)
	var slip_max := 0.0
	for i in 70:
		dc.step(DT, 1.0, 1.0, 0.0)        # held on the throttle with the wheel over
		pc.step(DT, 1.0, 1.0, 0.0)
		slip_max = maxf(slip_max, dc.slip_angle())
	_check("the tail steps out and it holds on the throttle", dc.drifting and slip_max > 0.25, "slip %.0f°" % rad_to_deg(slip_max))
	_check("the drift turns the car further than plain steering", absf(angle_difference(0.0, dc.node.rotation.y)) > absf(angle_difference(0.0, pc.node.rotation.y)) + 0.2)
	_check("the drift keeps most of its speed", dc.speed > v_in * 0.6, "%.0f → %.0f km/h" % [v_in * 3.6, dc.speed * 3.6])
	for i in 20:
		dc.step(DT, 1.0, 0.0, 0.0)        # straighten up
	_check("straightening the wheel ends the drift", not dc.drifting)
	# no drift from a crawl, or with a straight wheel
	var slow := _car()
	for i in 30:
		slow[1].step(DT, 1.0, 0.0, 0.0)
	slow[1].step(DT, 0.0, 1.0, 1.0)
	var straight := _car()
	for i in 300:
		straight[1].step(DT, 1.0, 0.0, 0.0)
	straight[1].step(DT, 0.0, 0.0, 1.0)
	_check("no drift from a crawl or a straight stop", not slow[1].drifting and not straight[1].drifting)

	# --- gears: climb 1 → 6 through a full run, the needle resets on each shift
	r = _car()
	car = r[1]
	var seen := {}
	var shifts := 0
	var rpm_drop := false
	var rpm_was := 0.0
	for i in 2400:
		car.step(DT, 1.0, 0.0, 0.0)
		seen[car.gear] = true
		if car.shifted:
			shifts += 1
			rpm_drop = rpm_drop or car.rpm < rpm_was - 0.3
		rpm_was = car.rpm
	_check("the gears climb through all six", seen.size() == Car.GEARS and car.gear == Car.GEARS, "gears %s" % str(seen.keys()))
	_check("each shift drops the needle", shifts == Car.GEARS - 1 and rpm_drop)

	# --- a crash knock, then parked level
	car.jolt(0.8)
	car.step(DT, 0.0, 0.0, 0.0)
	car.step(DT, 0.0, 0.0, 0.0)
	_check("a crash knocks the body", absf(car.body_pitch) > 0.005 or absf(car.body_roll) > 0.005)
	car.settle()
	_check("a parked car sits level", car.node.rotation.x == 0.0 and car.node.rotation.z == 0.0)

	print("Drive feel test: ", ok)
	quit(0 if ok else 1)
