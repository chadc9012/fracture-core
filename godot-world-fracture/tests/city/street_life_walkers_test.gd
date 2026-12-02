extends SceneTree
## The street's walkers living there (civilians.gd street life, owner Dec 1: "more realistic pedestrians like GTA"):
## some are out jogging; they stop to take a call or text, sit on a bench, stop and talk to someone coming the other
## way, and cross at the crossing only on WALK with the cars waiting; gunfire close puts some down in a cower and,
## once it's over, some film it and some call the police.
##   godot --headless --path . --script res://tests/city/street_life_walkers_test.gd

const Civilians := preload("res://scripts/city/civilians.gd")
const Traffic := preload("res://scripts/driving/traffic.gd")

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok:
		fails += 1

func _run(c: Node, secs: float) -> void:
	for i in int(secs / 0.05):
		c.step(0.05)

func _init() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var op := CharacterBody3D.new()
	root.add_child(op)
	op.position = Vector3(-11.5, 0.18, 90.0)     # out of the way
	var c := Civilians.new()
	root.add_child(c)
	var boxes: Array[AABB] = []
	var walk := { "left": -1.0 }
	c.benches = func() -> Array: return [[Vector3(13.65, 0.18, 6.0), 1.0]]
	c.crossings = func() -> Array: return [-20.0]
	c.walk_signal = func(_z: float) -> float: return float(walk.left)
	c.setup(op, boxes, Rect2(-40, -120, 80, 240), func(_x: float, _z: float) -> float: return 0.18, -100.0, 100.0, 24, 11)
	await process_frame
	var joggers := c.walkers.filter(func(w) -> bool: return w.jogger)
	check("a few of them are out jogging (%d of 24), at a run" % joggers.size(), joggers.size() >= 1 and joggers.size() <= 8 and joggers.all(func(w) -> bool: return w.speed > 3.2))
	for w in c.walkers:
		w.next_act = 999.0
	# a call: stood, phone to the ear
	var w0: Variant = c.walkers[0]
	check("takes a call", c.begin_act(w0, "phone"))
	_run(c, 1.0)
	check("stood on the walk with the phone to the ear", w0.activity == "phone" and w0.mover.idle_clip == "wait" and Vector2(w0.mover.velocity.x, w0.mover.velocity.z).length() < 0.2)
	c._end_act(w0)
	# a bench
	var w1: Variant = c.walkers[1]
	w1.side = 1.0
	w1.dir = 1.0
	w1.jogger = false
	w1.mover.position = Vector3(11.5, 0.18, -2.0)
	check("heads for the bench ahead", c.begin_act(w1, "sit"))
	_run(c, 8.0)
	check("and sits on it facing the road (%s, %s)" % [str(w1.mover.position.round()), w1.mover.idle_clip], w1.activity == "sit" and w1.stage == 1 and w1.mover.idle_clip == "sit" and w1.mover.position.distance_to(Vector3(13.65, 0.18, 6.0)) < 0.7)
	c._end_act(w1)
	# a chat with someone coming the other way
	var a: Variant = c.walkers[2]
	var b: Variant = c.walkers[3]
	for x in [a, b]:
		x.jogger = false
		x.side = -1.0
		x.scare = 0.0
		x.pause = 0.0
	a.dir = 1.0
	b.dir = -1.0
	a.mover.position = Vector3(-11.5, 0.18, 30.0)
	b.mover.position = Vector3(-11.3, 0.18, 31.8)
	check("stops to talk with someone coming the other way", c.begin_act(a, "chat") and b.activity == "chat" and a.partner == b)
	c.said.clear()
	_run(c, 6.0)
	var clips := [a.mover.idle_clip, b.mover.idle_clip]
	check("one talks, the other listens %s" % str(clips), clips.has("chat"))
	c._end_act(a)
	c._end_act(b)
	# the crossing: wait for WALK, then over, with the cars waiting for them
	var w4: Variant = c.walkers[4]
	w4.jogger = false
	w4.side = 1.0
	w4.dir = -1.0
	w4.scare = 0.0
	w4.pause = 0.0
	w4.mover.position = Vector3(11.5, 0.18, -12.0)
	check("goes to cross at the crossing ahead", c.begin_act(w4, "cross"))
	_run(c, 10.0)
	check("waits at the kerb on DON'T WALK (%s, stage %d)" % [str(w4.mover.position), w4.stage], w4.stage == 1 and absf(w4.mover.position.x - 8.4) < 0.8)
	walk.left = 10.0
	_run(c, 1.5)
	check("on WALK steps out, and the traffic sees them", w4.stage == 2 and c.on_road().size() == 1)
	var t := Traffic.new()
	root.add_child(t)
	var tb: Array[AABB] = []
	t.setup(root, tb, Rect2(-15, -130, 30, 260), func(_x: float, _z: float) -> float: return 0.0, 260.0, 2, 3)
	var car = t.cars[0]
	car.sc.node.position = Vector3(car.lane_x, 0, w4.mover.position.z - car.dir * 14.0)
	t.walker_boxes = [AABB(Vector3(car.lane_x - 0.6, 0, w4.mover.position.z - 0.6), Vector3(1.2, 1.9, 1.2))]
	check("a car in the lane holds back for a walker on the crossing", t.clear_ahead(car) < 13.0)
	_run(c, 16.0)
	check("over the road and walking on along the other side (%s)" % str(w4.mover.position.round()), w4.activity == "" and w4.side == -1.0 and w4.mover.position.x < -7.0)
	# gunfire up close: some cower, and when it's over some film it or call it in
	var cowered := 0
	var after := { "film": 0, "call": 0 }
	c.called_police.connect(func(_at: Vector3) -> void: after.call += 1)
	for round in 4:
		for i in 8:
			var w: Variant = c.walkers[i]
			c._end_act(w)
			w.scare = 0.0
			w.pause = 0.0
			w.spooked = false
			w.mover.position = Vector3(11.5, 0.18, -40.0 - i * 1.0)
		op.position = Vector3(11.5, 0.18, -44.0)
		c.react("gunfire", op.position)
		for i in 8:
			if c.walkers[i].activity == "cower":
				cowered += 1
		_run(c, 9.0)
		for i in 8:
			if c.walkers[i].activity == "film":
				after.film += 1
	check("gunfire up close puts some down in a cower (%d of 32)" % cowered, cowered >= 4 and cowered <= 24)
	check("after it some film it and some call the police (film %d, calls %d)" % [after.film, after.call], after.film >= 1 and after.call >= 1)
	# a gun pointed at someone: hands up and a word, then they run once it's off them
	var w5: Variant = c.walkers[5]
	c._end_act(w5)
	w5.scare = 0.0
	w5.pause = 0.0
	w5.mover.position = Vector3(11.5, 0.18, 60.0)
	c.said.clear()
	for i in 10:
		c.aimed(Vector3(11.5, 1.5, 70.0), (w5.mover.position + Vector3(0, 1.2, 0) - Vector3(11.5, 1.5, 70.0)).normalized())
		c.step(0.05)
	check("aimed at: hands up and begging (%s)" % str(c.said), w5.activity == "hands_up" and w5.mover.idle_clip == "hands_up" and c.said.any(func(e: Array) -> bool: return e[0] == "aimed_at"))
	_run(c, 2.5)
	check("and away once the gun's off them", w5.activity != "hands_up" and (w5.scare > 0.0 or w5.activity in ["film", "phone"]))
	var Lines := preload("res://scripts/cinema/lines.gd")
	var R := preload("res://scripts/npc/reactions.gd")
	check("the new lines are voiced", ["film", "call_cops", "chatter", "aimed_at"].all(func(k: String) -> bool: return Lines.find("CIVILIAN M2", String(R.STREET[k][0][0])) != "" and Lines.find("CIVILIAN F1", String(R.STREET[k][1][1])) != ""))
	print("street life walkers test: %d failed" % fails)
	quit(1 if fails > 0 else 0)
