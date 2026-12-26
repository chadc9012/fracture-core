extends SceneTree
## traffic.gd headless: the cars run their lanes, keep a gap, stop for the operator and loop round the block.
const Traffic = preload("res://scripts/driving/traffic.gd")

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var t := Traffic.new()
	world.add_child(t)
	var boxes: Array[AABB] = []
	t.setup(world, boxes, Rect2(-15, -130, 30, 260), func(_x: float, _z: float) -> float: return 0.0, 260.0, 6, 3)
	var ok := true
	var r1: bool = t.cars.size() == 6 and boxes.size() == 6
	print("six cars, six boxes: ", r1)
	ok = ok and r1
	for i in 60 * 6:
		t.step(1.0 / 60.0)
	var lanes := true
	var moving := 0
	for c in t.cars:
		var n: Node3D = c.sc.node
		lanes = lanes and absf(n.position.x - c.lane_x) < 1.2
		if c.sc.speed > 3.0:
			moving += 1
	var r2: bool = lanes and moving >= 4
	print("hold their lanes and move: ", r2, " moving ", moving)
	ok = ok and r2
	# no two cars in a lane closer than the gap allows
	var closest := 1000.0
	for a in t.cars:
		for b in t.cars:
			if a != b and a.dir == b.dir:
				closest = minf(closest, absf(a.sc.node.position.z - b.sc.node.position.z))
	var r3: bool = closest > 4.5
	print("keep apart: ", r3, " ", closest)
	ok = ok and r3
	# the operator stands in the near lane ahead of a car: it stops short, and the driver leans on the horn
	var c0: Traffic.Car = t.cars[0]
	var n0: Node3D = c0.sc.node
	var honks: Array = []
	t.honked.connect(func(at: Vector3) -> void: honks.append(at))
	t.watch_point = n0.position + Vector3(0, 0, c0.dir * 14.0)
	for i in 60 * 5:
		t.step(1.0 / 60.0)
	var rh: bool = honks.size() >= 1 and honks.size() <= 2
	print("held up, the driver honks: ", rh, " ", honks.size())
	ok = ok and rh
	var gap := (t.watch_point.z - n0.position.z) * c0.dir
	var r4: bool = c0.sc.speed < 0.5 and gap > 2.5 and gap < 14.5
	print("stops for the operator: ", r4, " speed ", c0.sc.speed, " gap ", gap)
	ok = ok and r4
	# boxes follow the cars
	var r5: bool = boxes[0].has_point(n0.position + Vector3(0, 0.5, 0))
	print("boxes move with them: ", r5)
	ok = ok and r5
	# gunfire (owner, Dec 26: his traffic panic): a car held at a red light is floored through it after a shot nearby,
	# and leans on the horn; a car beyond GUNSHOT_R is left alone
	t.watch_point = Vector3(0, -100, 0)
	var c1: Traffic.Car = t.cars[1]
	var n1: Node3D = c1.sc.node
	t.red_lines = [n1.position.z + c1.dir * 12.0]
	for i in 60 * 4:
		t.step(1.0 / 60.0)
	var held_z := n1.position.z
	var rr: bool = c1.sc.speed < 0.5
	print("held at the red: ", rr, " speed ", c1.sc.speed)
	ok = ok and rr
	var before := honks.size()
	var far_cars := 0
	for c in t.cars:
		if c.sc.node.position.distance_to(n1.position + Vector3(0, 0, 3)) > Traffic.GUNSHOT_R:
			far_cars += 1
	var hit := t.gunshot(n1.position + Vector3(0, 0, 3))
	var rp: bool = hit >= 1 and hit == t.cars.size() - far_cars and c1.panic > 0.0 and honks.size() > before
	print("a shot panics the cars in reach and the horn goes: ", rp, " ", hit, " of ", t.cars.size())
	ok = ok and rp
	for i in 60 * 2:
		t.step(1.0 / 60.0)
	var ran := (n1.position.z - held_z) * c1.dir
	var rf: bool = ran > 8.0 and c1.sc.speed > Traffic.CRUISE
	print("floored through the red: ", rf, " ran ", ran, " m at ", c1.sc.speed)
	ok = ok and rf
	for i in 60 * 7:
		t.step(1.0 / 60.0)
	var rc: bool = c1.panic <= 0.0
	print("calms after six seconds: ", rc)
	ok = ok and rc
	print("Traffic test: ", ok)
	quit(0 if ok else 1)
