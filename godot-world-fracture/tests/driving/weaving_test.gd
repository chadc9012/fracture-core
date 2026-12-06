extends SceneTree
## Traffic weaving (driving/weaving.gd + weaving_view.gd; owner, Dec 5 list: "cutting through traffic works only if the
## player drives it well (near-miss scoring, crashes for sloppy lines)"). The rules on their own, then on Neon City's
## street: a close fast pass scores, a wide or slow one doesn't, the chain banks into Nex, a clip loses it and spins the
## car, and a lane car with your car bearing down eases to the kerb, brakes and honks.
##   godot --headless --path godot-world-fracture --script res://tests/driving/weaving_test.gd
const Weave := preload("res://scripts/driving/weaving.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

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

## drive a box past a still car at x offset `gap` m of daylight and `speed` m/s; the events
func _pass(w: Weave, gap: float, speed: float) -> Array:
	var other := AABB(Vector3(-1.0, 0, -2.3), Vector3(2.0, 1.5, 4.6))
	var evs: Array = []
	var z := 10.0
	while z > -10.0:
		var me := AABB(Vector3(1.0 + gap, 0, z - 2.3), Vector3(2.0, 1.5, 4.6))
		evs.append_array(w.step(0.02, me, speed, -speed, [{ "id": 0, "box": other, "vz": 0.0 }]))
		z -= speed * 0.02
	return evs

func _run() -> void:
	# ---- the rules
	var w := Weave.new()
	var e := _pass(w, 0.5, 25.0)
	ok(e.size() == 1 and String(e[0].kind) == "near" and w.chain == 1, "a pass with half a metre at 25 m/s: a near miss")
	ok(_pass(w, 3.0, 25.0).is_empty(), "three metres wide: nothing")
	ok(_pass(w, 0.5, 9.0).is_empty(), "close but slow: nothing")
	var w2 := Weave.new()
	ok(w2.worth(0.2, 25.0) > w2.worth(1.3, 25.0) and w2.worth(0.5, 35.0) > w2.worth(0.5, 20.0), "closer and faster pay more")
	_pass(w, 0.5, 25.0)
	_pass(w, 0.5, 25.0)
	ok(w.chain == 3 and w.mult() == 1.75, "a chain of three: x1.75")
	var pts := w.points
	var b: Array = w.step(5.0, AABB(Vector3(50, 0, 50), Vector3(1, 1, 1)), 25.0, -25.0, [])
	ok(b.size() == 1 and String(b[0].kind) == "bank" and int(b[0].nex) == pts / Weave.NEX_PER and w.chain == 0, "the chain lapses: banked as %d Nex" % (pts / Weave.NEX_PER))
	_pass(w, 0.5, 25.0)
	var c := w.clip()
	ok(int(c.lost) > 0 and w.chain == 0 and w.points == 0, "a clip: the chain is lost, unbanked")

	# ---- on the street
	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	ok(st != null and st.weaving != null and st.traffic != null and not st.traffic.cars.is_empty(), "the street weaves through its traffic")
	if st == null or st.weaving == null:
		_done(kept)
		return
	st.controls.scripted = true
	var road: Node3D = null
	for pc in st.parked:
		if is_instance_valid(pc) and pc.visible and not bool(pc.get_meta("locked", false)):
			road = pc
			break
	ok(road != null, "a car to drive")
	if road == null:
		_done(kept)
		return
	st.enter_car(road)
	await frames(3)
	var car = st.driving_car
	var wv = st.weaving
	var tc = st.traffic.cars[0]
	tc.sc.node.visible = true
	tc.sc.speed = 0.0
	var tb: AABB = tc.sc.box()
	# a close pass at 25 m/s, the car moved by hand (no frame runs between the steps)
	car.node.rotation = Vector3.ZERO
	car.speed = 25.0
	var x: float = tb.end.x + 0.5 + car.box().size.x * 0.5
	var z: float = tb.get_center().z + 12.0
	var nex0 := int(Gear.profile_load().get("nex", 0))
	for i in 60:
		car.node.position = Vector3(x, 0, z)
		wv.step(0.02)
		z -= 25.0 * 0.02
	ok(wv.rules.chain == 1 and wv.hud.visible, "on the street: a close pass at speed is a near miss on the HUD")
	wv.step(5.0)
	ok(wv.rules.chain == 0 and int(Gear.profile_load().get("nex", 0)) > nex0, "the chain banks: paid (+%d Nex)" % (int(Gear.profile_load().get("nex", 0)) - nex0))
	# a clip at speed: the chain goes and the car spins
	for i in 60:
		car.node.position = Vector3(x, 0, z + 24.0 - i * 0.5)
		wv.step(0.02)
	car.node.position = Vector3(tb.end.x + car.box().size.x * 0.5 + 0.1, 0, tb.get_center().z)
	car.node.rotation = Vector3.ZERO
	car.speed = 25.0
	var chain_was: int = wv.rules.chain
	ok(wv.clipped(car, 25.0) and wv.rules.chain == 0 and absf(car.node.rotation.y) > 0.3 and float(car.speed) < 12.0, "a clip at 25 m/s: the chain (×%d) is lost and the car spins out" % chain_was)
	car.node.position = Vector3(40.0, 0, tb.get_center().z)
	ok(not wv.clipped(car, 25.0), "a hit with no lane car near isn't a clip")
	# traffic that reads you: your car bearing down in its lane
	var honks := [0]
	st.traffic.honked.connect(func(_at: Vector3) -> void: honks[0] += 1)
	var tn: Node3D = tc.sc.node
	tc.honk_cool = 0.0
	tc.shy = 0.0
	var behind := -float(tc.dir) * 12.0
	st.traffic.watch_box = AABB(Vector3(tc.lane_x - 1.0, 0, tn.position.z + behind - 2.3), Vector3(2.0, 1.5, 4.6))
	st.traffic.watch_vel = Vector3(0, 0, float(tc.dir) * 30.0)
	var x0: float = tn.position.x
	for i in 30:
		st.traffic._drive(tc, 0.05)
	ok(tc.shy > 0.0 and honks[0] >= 1, "your car coming up its tail at 30 m/s: it shies and honks")
	ok(absf(tn.position.x) > absf(x0) + 0.2 or absf(tn.position.x) > absf(tc.lane_x) + 0.2, "it eases toward the kerb (%.2f → %.2f)" % [x0, tn.position.x])
	_done(kept)

func _done(kept: Variant) -> void:
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Weaving test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
