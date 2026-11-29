extends SceneTree
## Civilians (scripts/city/civilians.gd): a budget of walkers on both sidewalks, they stroll along z, turn at the span's
## ends, hurry when scattered, and never leave the span. Run: godot --headless --path . --script res://tests/city/civilians_test.gd

const Civilians := preload("res://scripts/city/civilians.gd")
const Player := preload("res://scripts/player/operator_player.gd")

func _init() -> void:
	var ok := true
	var root := Node3D.new()
	get_root().add_child(root)
	var op := Player.new()
	root.add_child(op)
	op.position = Vector3(11.5, 0.18, 500.0)   # far away
	var civ := Civilians.new()
	root.add_child(civ)
	var boxes: Array[AABB] = [AABB(Vector3(10.5, 0, 20.0), Vector3(2.0, 3.0, 2.0))]   # a planter on the +x sidewalk
	civ.setup(op, boxes, Rect2(-20, -200, 40, 400), func(_x: float, _z: float) -> float: return 0.18, -60.0, 60.0, 6, 3)
	var r1: bool = civ.walkers.size() == 6
	var sides := 0
	for w in civ.walkers:
		sides += 1 if w.side > 0 else 0
		r1 = r1 and w.mover.rig != null and absf(absf(w.mover.position.x) - 11.5) < 1.6
	r1 = r1 and sides == 3
	print("six walkers built on the two sidewalks: ", r1)
	ok = ok and r1
	var start: Array = []
	for w in civ.walkers:
		start.append(w.mover.position)
	for i in 120:
		civ.step(1.0 / 30.0)
	var moved := true
	var inside := true
	for i in civ.walkers.size():
		var w: Walker = civ.walkers[i]
		moved = moved and absf(w.mover.position.z - (start[i] as Vector3).z) > 2.0
		inside = inside and w.mover.position.z > -61.0 and w.mover.position.z < 61.0
	var r2: bool = moved and inside
	print("after 4 s every walker has strolled on and stayed in the span: ", r2)
	ok = ok and r2
	# a walker put right at the end turns back
	var w0: Walker = civ.walkers[0]
	w0.dir = 1.0
	w0.mover.position.z = 56.0
	w0.pause = 0.0
	for i in 60:
		civ.step(1.0 / 30.0)
	var r3: bool = w0.dir < 0.0 and w0.mover.position.z < 60.0
	print("turns back at the span's end: ", r3)
	ok = ok and r3
	# gunfire nearby: they hurry away from it
	var w1: Walker = civ.walkers[1]
	w1.pause = 0.0
	civ.scatter(w1.mover.position + Vector3(0, 0, 3.0))
	var r4: bool = w1.scare > 0.0 and w1.dir < 0.0
	var z0: float = w1.mover.position.z
	for i in 30:
		civ.step(1.0 / 30.0)
	r4 = r4 and (z0 - w1.mover.position.z) > 1.8   # faster than a stroll over a second
	print("scattered walkers hurry away: ", r4, " ", z0 - w1.mover.position.z)
	ok = ok and r4
	# a busy sidewalk with lamp posts and a bench in the lanes (operators and NPCs pass, Nov 28): they pass each other
	# without walking through one another and step round the furniture instead of turning back at it
	var r5 := _busy_sidewalk()
	print("a busy sidewalk: no walking through each other, round the furniture: ", r5)
	ok = ok and r5
	# a car coming down the sidewalk: the walker in its path jumps clear
	var w2: Walker = civ.walkers[2]
	w2.pause = 0.0
	var x0: float = w2.mover.position.x
	for i in 30:
		civ.danger(w2.mover.position - Vector3(0, 0, 9.0 - i * 0.3), Vector3(0, 0, 12.0))
		civ.step(1.0 / 30.0)
	var r6: bool = absf(w2.mover.position.x - x0) > 1.0
	print("jumps clear of a car: ", r6, " ", absf(w2.mover.position.x - x0))
	ok = ok and r6
	print("Civilians test: ", ok)
	quit(0 if ok else 1)

const Walker := Civilians.Walker

func _busy_sidewalk() -> bool:
	var root := Node3D.new()
	get_root().add_child(root)
	var op := Player.new()
	root.add_child(op)
	op.position = Vector3(-11.5, 0.18, 500.0)
	var civ := Civilians.new()
	root.add_child(civ)
	var boxes: Array[AABB] = []
	for k in 6:
		boxes.append(AABB(Vector3(11.0, 0, -25.0 + k * 9.0), Vector3(0.3, 4.0, 0.3)))     # lamp posts in the lanes
	boxes.append(AABB(Vector3(12.0, 0, 3.0), Vector3(0.6, 0.5, 2.0)))                    # a bench
	civ.setup(op, boxes, Rect2(-20, -200, 40, 400), func(_x: float, _z: float) -> float: return 0.18, -35.0, 35.0, 12, 5)
	for w in civ.walkers:      # everyone on the one sidewalk
		w.side = 1.0
		w.mover.position.x = 11.5 + randf_range(-1.0, 1.0)
	var through := 0
	var frames := 0
	var turns := 0
	var dirs: Array = []
	for w in civ.walkers:
		dirs.append(w.dir)
	for i in 900:
		civ.step(1.0 / 30.0)
		for a in civ.walkers.size():
			var wa: Walker = civ.walkers[a]
			if wa.dir != dirs[a]:
				if wa.mover.position.z > -27.0 and wa.mover.position.z < 27.0:
					turns += 1
				dirs[a] = wa.dir
			for b in range(a + 1, civ.walkers.size()):
				var d: Vector3 = wa.mover.position - civ.walkers[b].mover.position
				frames += 1
				if Vector2(d.x, d.z).length() < 0.4:
					through += 1
	print("   walking through each other: %.2f%% of pair-frames, turned back mid-block %d times" % [100.0 * through / frames, turns])
	root.queue_free()
	return float(through) / frames < 0.004 and turns <= 3
