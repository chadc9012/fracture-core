extends SceneTree
## Ladders (owner, Dec 29: "Climb up ladders … Let players have a option to slide down ladders for quicker movement
## instead of Climbing down"): walk into a ladder's foot and take hold, climb up and get hauled onto the roof, walk back
## off the edge over it and take hold at the top, slide down far faster than climbing, land; jump off; no grab from the
## side or walking away; and the climb-without-a-ladder heights (a wall to 2.35 m is climbed, a 2.6 m container is not).
##   godot --headless --path . -s tests/player/ladder_test.gd
const Player := preload("res://scripts/player/operator_player.gd")
const Ladder := preload("res://scripts/world/ladder.gd")
const DT := 1.0 / 60.0
var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _body(at: Vector3, boxes: Array[AABB]) -> Node3D:
	var p := Player.new()
	root.add_child(p)
	p.parkour = true
	p.bounds = Rect2(-200, -200, 400, 400)
	p.obstacles = boxes
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	p.cam_yaw = 0.0
	p.heading = PI
	p.position = at
	return p

func _initialize() -> void:
	await process_frame
	# a 6 m building, its front wall at z = -4 facing +z, a ladder up it
	var roof := AABB(Vector3(-2, 0, -8), Vector3(4, 6, 4))
	var lad := Ladder.new()
	lad.height = 6.0
	lad.position = Vector3(0, 0, -3.97)
	root.add_child(lad)
	await process_frame
	var p := _body(Vector3(0, 0, -1.5), [roof] as Array[AABB])
	var t := 0.0
	while not p.on_ladder() and t < 2.0:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
		t += DT
	ok(p.on_ladder(), "walking into the foot of the ladder takes hold (%.2f s)" % t)
	t = 0.0
	var top_reached := false
	while t < 6.0:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
		t += DT
		if not p.on_ladder() and not p.traversing() and p.grounded:
			top_reached = true
			break
	ok(top_reached and absf(p.position.y - 6.0) < 0.1 and p.position.z < -4.0, "climbing up hauls the body over onto the roof (y %.2f, z %.2f, %.1f s)" % [p.position.y, p.position.z, t])
	ok(t > 1.6 and t < 3.4, "at a climber's pace (~2.6 m/s up 6 m: %.1f s)" % t)
	# back to the edge and over it onto the ladder
	t = 0.0
	while not p.on_ladder() and t < 3.0:
		p.step(DT, Vector2(0, -1), Vector2.ZERO, false, false)
		t += DT
	ok(p.on_ladder() and p.position.y > 4.5, "walking back off the edge over it takes hold at the top (y %.2f)" % p.position.y)
	# slide down: back + crouch
	t = 0.0
	var vmax := 0.0
	while p.on_ladder() and t < 4.0:
		p.step(DT, Vector2(0, -1), Vector2.ZERO, false, false, true)
		vmax = maxf(vmax, -p.velocity.y)
		t += DT
	ok(not p.on_ladder() and p.position.y < 0.05 and p.grounded, "sliding down lands at the foot")
	ok(t < 1.6 and vmax > 6.0, "and is far quicker than climbing down (%.2f s, %.1f m/s at most; climbing down takes ~2 s)" % [t, vmax])
	# climbing down without the slide is the slower way
	for i in 30:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
	ok(p.on_ladder(), "take hold again at the foot")
	for i in 60:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
	var y0: float = p.position.y
	t = 0.0
	while p.on_ladder() and t < 5.0:
		p.step(DT, Vector2(0, -1), Vector2.ZERO, false, false)
		t += DT
	ok(t > y0 / 2.6, "climbing down goes rung by rung (%.1f m in %.1f s)" % [y0, t])
	# jump off
	for i in 40:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
	ok(p.on_ladder(), "on it again")
	p.step(DT, Vector2.ZERO, Vector2.ZERO, true, false)
	ok(not p.on_ladder() and p.velocity.z > 2.0, "JUMP pushes off away from the wall (%.1f m/s)" % p.velocity.z)
	p.queue_free()
	# no grab walking past beside it or away from it
	var q := _body(Vector3(1.5, 0, -3.5), [roof] as Array[AABB])
	for i in 60:
		q.step(DT, Vector2(-1, 0), Vector2.ZERO, false, false)    # walking across in front of it, sideways
	ok(not q.on_ladder(), "walking across in front of it does not grab it")
	q.position = Vector3(0, 0, -3.5)
	for i in 30:
		q.step(DT, Vector2(0, -1), Vector2.ZERO, false, false)    # walking away from it
	ok(not q.on_ladder(), "walking away from it does not")
	q.queue_free()
	# climbing without a ladder: within reach yes, past it no
	for h: float in [1.0, 2.2, 2.6]:
		var wall := AABB(Vector3(-2, 0, -6), Vector3(4, h, 3))
		var r := _body(Vector3(0, 0, -1.6), [wall] as Array[AABB])
		var up := false
		for i in 150:
			r.step(DT, Vector2(0, 1), Vector2.ZERO, i % 20 == 0 and r.grounded, false)
			if r.position.y > h - 0.1 and r.grounded:
				up = true
				break
		if h <= 2.35:
			ok(up, "a %.1f m wall or box is climbed (vault / mantle)" % h)
		else:
			ok(not up, "a %.1f m container is too high without a ladder" % h)
		r.queue_free()
	print("ladders: %d failed" % fails)
	quit(1 if fails else 0)
