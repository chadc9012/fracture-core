extends SceneTree
## The weather that matters (owner, Dec 5: "no wet road look unless it has rained that day; rain, wind and fog persist and
## change driving and visibility"). The rules (world/weather.gd `wetness`, `grip`, `crosswind`, `sight`), then on Neon
## City's street: a dry day leaves the pavers matte and the mirror overlays off, rain soaks them, the car loses grip in
## the wet and is shoved by a gale, the troopers see less in fog.
##   godot --headless --path godot-world-fracture --script res://tests/world/weather_effects_test.gd
const W := preload("res://scripts/world/weather.gd")

var failed := 0
func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _rained(region: String, slot: int, back: int) -> bool:
	for s in range(slot - back, slot + 1):
		if W.rains(W.pick(region, s)):
			return true
	return false

func _run() -> void:
	W.forced = ""
	var region := "neon-city"
	var slot_len := W.SLOT
	# ---- the rules: a day with no rain is dry, a rain soaks it, the dry hours after it dry it
	var dry_slot := -1
	var rain_then_dry := -1
	for s in range(100000, 110000):
		if dry_slot < 0 and not _rained(region, s, 26):
			dry_slot = s
		if rain_then_dry < 0 and W.rains(W.pick(region, s)) and W.pick(region, s) in ["rain", "thunderstorm"]:
			var dry_after := true
			for k in range(1, 27):
				if W.rains(W.pick(region, s + k)):
					dry_after = false
			if dry_after:
				rain_then_dry = s
		if dry_slot >= 0 and rain_then_dry >= 0:
			break
	ok(dry_slot >= 0 and W.wetness(region, (dry_slot + 0.5) * slot_len) == 0.0, "no rain for the last eight hours and more: the road is dry")
	ok(rain_then_dry >= 0, "a rain followed by a dry spell to test with")
	if rain_then_dry >= 0:
		var end := (rain_then_dry + 1) * slot_len
		var w0 := W.wetness(region, end - 1.0)
		var w2 := W.wetness(region, end + 2.0 * 3600.0)
		var w4 := W.wetness(region, end + 4.0 * 3600.0)
		var w12 := W.wetness(region, end + 8.5 * 3600.0)
		ok(w0 > 0.5, "at the end of the rain: soaked (%.2f)" % w0)
		ok(w2 < w0 and w2 > 0.0 and w4 < w2, "it dries over hours: %.2f, 2 h %.2f, 4 h %.2f" % [w0, w2, w4])
		ok(w12 == 0.0, "eight and a half dry hours later: dry (%.2f)" % w12)
	ok(W.wetness(region, 1e9, true) >= 0.0, "winter: snow, not rain, so it never adds wet")
	W.forced = "rain"
	ok(W.wetness(region, 1e9) > 0.9, "held rain: soaked")
	W.forced = "fog"
	ok(W.wetness(region, 1e9) == 0.0, "fog never wets the road")
	W.forced = ""
	var clear := W.state(region, 1e9).merged({ "fog": 0.0, "rain": 0.0, "snow": 0.0, "wind": 2.0 }, true)
	var rainy := clear.merged({ "rain": 0.75, "fog": 0.25 }, true)
	var snowy := clear.merged({ "snow": 1.0 }, true)
	ok(W.grip(clear, 0.0) == 1.0 and W.grip(rainy, 1.0) < 0.8 and W.grip(snowy, 0.0) < W.grip(rainy, 1.0), "grip: dry 1, wet %.2f, snow %.2f" % [W.grip(rainy, 1.0), W.grip(snowy, 0.0)])
	ok(W.crosswind(clear) == Vector2.ZERO and W.crosswind(clear.merged({ "wind": 18.0 }, true)).length() > 1.0, "a breeze doesn't push; a gale does")
	ok(W.sight(clear) == 1.0 and W.sight(clear.merged({ "fog": 1.0 }, true)) < 0.5, "fog: they see under half as far")

	# ---- on the street
	W.forced = "clear"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	ok(st != null and st.weather != null, "the street has its weather")
	if st == null:
		_done()
		return
	st.controls.scripted = true
	var pave: ShaderMaterial = st._pavings[0]
	ok(st.road_wet == 0.0 and float(pave.get_shader_parameter("wet")) == 0.0, "a dry day: the pavers are matte (wet %.2f)" % float(pave.get_shader_parameter("wet")))
	ok(st._wet_overlays.all(func(o: Array) -> bool: return not (o[0] as Node3D).visible), "a dry day: no mirror film on the road")
	W.forced = "rain"
	st.weather._refresh(true)
	st._wet_check = 0.0
	await frames(3)
	ok(st.wet_target > 0.9, "rain: the road is soaking (target %.2f)" % st.wet_target)
	st._apply_wet(st.wet_target)
	ok(float(pave.get_shader_parameter("wet")) > 0.9 and (st._wet_overlays.is_empty() or st._wet_overlays.all(func(o: Array) -> bool: return (o[0] as Node3D).visible)), "rain: wet pavers, puddles and reflections")
	# driving: grip in the wet, a gale's shove
	var road: Node3D = null
	for pc in st.parked:
		if is_instance_valid(pc) and pc.visible and not bool(pc.get_meta("locked", false)):
			road = pc
			break
	ok(road != null, "a car to drive")
	if road:
		st.enter_car(road)
		await frames(3)
		var car = st.driving_car
		ok(car.road_grip < 0.8, "in the rain the car grips less (%.2f)" % car.road_grip)
		W.forced = "blizzard"
		st.weather._refresh(true)
		await frames(3)
		ok(car.wind_push.length() > 0.5, "a blizzard's gale pushes the car (%.1f m/s)" % car.wind_push.length())
		# straight down the road at 20 m/s for a second: the crosswind carries it sideways, calm it doesn't
		var start: Vector3 = Vector3(0, 0, 0)
		car.node.position = start
		car.node.rotation = Vector3.ZERO
		car.travel = 0.0
		car.speed = 20.0
		for i in 20:
			car.step(0.05, 0.0, 0.0, 0.0)
		var windy_at: Vector3 = car.node.position
		car.wind_push = Vector2.ZERO
		car.road_grip = 1.0
		car.node.position = start
		car.node.rotation = Vector3.ZERO
		car.travel = 0.0
		car.speed = 20.0
		for i in 20:
			car.step(0.05, 0.0, 0.0, 0.0)
		var drift := windy_at.distance_to(car.node.position)
		ok(drift > 0.3, "the gale carries the car %.2f m off its calm line in a second" % drift)
	# visibility
	W.forced = "fog"
	st.weather._refresh(true)
	await frames(3)
	ok(st.enemies.sight_mult < 0.6, "fog: the troopers see less (%.2f of their sight)" % st.enemies.sight_mult)
	W.forced = "clear"
	st.weather._refresh(true)
	await frames(3)
	ok(st.enemies.sight_mult > 0.95, "clear: full sight again")
	_done()

func _done() -> void:
	W.forced = ""
	print("Weather effects test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
