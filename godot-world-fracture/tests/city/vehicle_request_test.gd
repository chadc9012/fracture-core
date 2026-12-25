extends SceneTree
## Vehicle requests (owner, Dec 25: "a vehicle request system similar to GTA and destiny combine both"): the rules
## (garage/vehicle_request.gd) and the street's requests (city/vehicle_requests.gd), headless.
##   rules   a bike / hover bike is SUMMONed, a car DELIVERed; the picker lists what you own, summonable first; the
##           personal car; the summon's cooldown; the ETA by class and the mechanic's time on a wreck; blocked while
##           driving
##   street  the VEHICLES picker opens; a summoned hover bike appears at your feet and you are riding it; off it, it
##           dissolves; a delivered car drives up the avenue and stops at the kerb beside you, unlocked and yours, with
##           a marker; ENTER gets you in it
##   godot --headless --path godot-world-fracture --script res://tests/city/vehicle_request_test.gd
## Prints "vehicle requests: N failed".

const Rules := preload("res://scripts/garage/vehicle_request.gd")
const Dealership := preload("res://scripts/garage/dealership.gd")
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

func _run() -> void:
	# --- the rules
	var p := {}
	ok(Rules.mode("aether-hoverbike") == "summon", "a hover bike is summoned (Destiny)")
	ok(Rules.mode("tuner") == "deliver", "a car is delivered (GTA)")
	var ch := Rules.choices(p)
	ok(ch.size() > 2 and String(ch[0].mode) == "summon", "the picker lists what you own, the summonable first")
	ok(Rules.personal_vehicle(p) != "" and Rules.mode(Rules.personal_vehicle(p)) == "deliver", "there is a personal car by default")
	ok(Rules.set_personal(p, "tuner").contains("personal") and Rules.personal_vehicle(p) == "tuner", "the personal car can be set")
	ok(Rules.set_personal(p, "aether-hoverbike").begins_with("Only"), "a bike can't be the personal (delivered) car")
	var s := { "last_summon": 100.0 }
	ok(Rules.can_request("aether-hoverbike", s, 103.0, "", p).begins_with("Summon recharging"), "the summon recharges between calls")
	ok(Rules.can_request("aether-hoverbike", s, 100.0 + Rules.SUMMON_COOLDOWN + 0.1, "", p) == "", "and is ready again after the cooldown")
	ok(Rules.can_request("tuner", s, 0.0, "Get out first", p) == "Get out first", "blocked while driving")
	ok(Rules.eta("tuner", Rules.WRECKED) > Rules.eta("tuner", 0) + 10.0, "a wreck comes back from the mechanic, later")
	ok(Rules.eta("offroad-truck", 0) > Rules.eta("tuner", 0), "a heavy truck takes longer to bring than a tuner")
	# --- in the street
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(false, "nexus", true)
	await frames(10)
	var st = main.street
	ok(st != null and st.requests != null, "the street has vehicle requests")
	if st == null or st.requests == null:
		_done()
		return
	st.controls.scripted = true
	var rq = st.requests
	rq.open_picker()
	await frames(2)
	ok(rq._panel != null and rq._list.get_child_count() >= 3, "VEHICLES opens the picker")
	rq._close_picker()
	# SUMMON: the hover bike at your feet, riding at once
	st.operator.position = Vector3(10.0, 0.18, 0.0)
	await frames(2)
	ok(rq.request("aether-hoverbike") == "", "the summon goes ahead")
	await create_timer(0.8).timeout
	ok(st.driving_car != null and String(st.driving_car.node.get_meta("vehicle", "")) == "aether-hoverbike", "summoned: riding the hover bike")
	ok(rq.request("aether-hoverbike") != "", "no second request while riding")
	var bike: Node3D = st.driving_car.node if st.driving_car else null
	if st.driving_car:
		st.exit_car()
	await create_timer(3.6).timeout
	ok(bike == null or not is_instance_valid(bike) or bike.is_queued_for_deletion(), "off it, the summoned bike dissolves")
	# DELIVER: the car drives up and stops at the kerb beside you
	st.operator.position = Vector3(10.0, 0.18, 20.0)
	await frames(2)
	ok(rq.request("tuner") == "", "the delivery goes ahead")
	rq._delivery.dur = 7.2           # the test waits out the run-in only
	await create_timer(8.0).timeout
	var car: Node3D = rq._delivered
	ok(car != null and is_instance_valid(car), "the car arrived")
	if car:
		ok(absf(car.position.x - (st.ROAD_W * 0.5 - 1.4)) < 0.2, "at the kerb on your side of the avenue")
		ok(absf(car.position.z - st.operator.position.z) < 40.0, "beside you (%.0f m along)" % absf(car.position.z - st.operator.position.z))
		ok(not bool(car.get_meta("locked", true)) and bool(car.get_meta("yours", false)), "unlocked and yours")
		ok(st.parked.has(car) and rq._marker != null, "parked with a marker over it")
		st.enter_car(car)
		await frames(3)
		ok(st.driving_car != null and st.driving_car.node == car, "in it")
		await frames(2)
		ok(rq._marker == null, "the marker goes once you're in")
	_done()

func _done() -> void:
	print("vehicle requests: %d failed" % failed)
	quit(1 if failed > 0 else 0)
