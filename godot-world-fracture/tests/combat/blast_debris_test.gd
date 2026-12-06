extends SceneTree
## A blast breaks cover (gunplay.blast_cover, fx/debris_rules.gd): the near crate comes apart into chunks thrown away from
## the blast, the far one stands, and a second blast shoves the chunks lying about.
##   godot --headless --path godot-world-fracture --script res://tests/combat/blast_debris_test.gd
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var p := Player.new()
	root.add_child(p)
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var boxes: Array[AABB] = [AABB(Vector3(4, 0, -1), Vector3(1.4, 1.2, 1.4)), AABB(Vector3(30, 0, -1), Vector3(1.4, 1.2, 1.4))]
	p.obstacles = boxes
	var g := Gunplay.new()
	root.add_child(g)
	g.setup(p, p.obstacles)
	var n1 := Node3D.new()
	var n2 := Node3D.new()
	root.add_child(n1)
	root.add_child(n2)
	var near := g.add_cover(boxes[0], n1, 60.0, 0)
	var far := g.add_cover(boxes[1], n2, 60.0, 1)
	var broke := [0]
	g.cover_broken.connect(func(_t): broke[0] += 1)
	var d0: int = g._debris_n
	g.blast_cover(Vector3(1, 0.5, 0), 8.0, 150.0)
	ok(not near.alive() and broke[0] == 1, "the crate 3 m from the blast breaks")
	ok(far.alive(), "the crate 29 m off stands")
	ok(p.obstacles[0] != boxes[0] or p.obstacles[0].size == Vector3.ZERO or not near.alive(), "its box leaves the world")
	var made: int = g._debris_n - d0
	ok(made >= 6, "it came apart into chunks (%d)" % made)
	var away := 0
	var count := 0
	for tr in g._tracers:
		if tr.has("debris"):
			count += 1
			if (tr.vel as Vector3).x > 0.0:
				away += 1
	ok(count == made and away >= made * 0.8, "the chunks fly away from the blast (%d of %d heading east)" % [away, count])
	# let them land, then a second blast shoves them
	for i in 240:
		g.step(1.0 / 60.0, null, false, false, 0.0)
	var rest := 0
	for tr in g._tracers:
		if tr.has("debris") and (tr.vel as Vector3).length() < 0.01:
			rest += 1
	ok(rest >= made * 0.5, "the chunks land and lie still (%d at rest)" % rest)
	g.blast_cover(Vector3(0, 0.3, 0), 12.0, 10.0)
	var moved := 0
	for tr in g._tracers:
		if tr.has("debris") and (tr.vel as Vector3).length() > 1.0:
			moved += 1
	ok(moved >= 1, "a second blast shoves the chunks lying about (%d moved)" % moved)
	print("blast debris: %d failed" % failed)
	quit(1 if failed > 0 else 0)
