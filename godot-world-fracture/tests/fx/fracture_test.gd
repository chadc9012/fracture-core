extends SceneTree
## Control-style pre-fractured cover (fx/fracture.gd) and its wiring in gunplay.gd: the grid of chunks, a hit breaking the
## chunks near it and not the far ones, chunks with no support falling, the cover box shrinking to what is left, the rest
## giving way when too little is left, the materials' different toughness and effects; then in gunplay: a street barrier
## shot at its foot loses chunks, drops what stood on them, swaps to its chunk look, keeps marks, narrows the movers' box,
## and finally breaks.
##   godot --headless --path godot-world-fracture --script res://tests/fx/fracture_test.gd
const Fracture := preload("res://scripts/fx/fracture.gd")
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _initialize() -> void:
	# a street concrete barrier: 0.65 x 0.95 x 2.6 m
	var bar := AABB(Vector3(-0.325, 0, -1.3), Vector3(0.65, 0.95, 2.6))
	var f := Fracture.new(bar, 220.0, "concrete")
	ok(f.n == Vector3i(2, 3, 9) and f.total == 54, "a barrier is cut into 2 x 3 x 9 chunks (%s)" % str(f.n))
	ok(f.bounds().is_equal_approx(bar), "whole, its cover box is the barrier")
	# a hard round on one end at the top: the chunks there break, the far end does not
	var broke := f.hit(Vector3(0.325, 0.9, -1.2), 60.0)
	ok(broke.size() >= 1, "a hard round breaks the chunk it hits (%d loose)" % broke.size())
	var far := f.idx(0, 0, f.n.z - 1)
	ok(f.alive(far), "the far end of the barrier is untouched")
	ok(f.unsupported().is_empty(), "a bite out of the top leaves everything else supported")
	# shoot away the end column under its top row, and the whole next column: the end's top chunks hang on nothing
	var g := Fracture.new(bar, 220.0, "concrete")
	var top := g.n.y - 1
	for x in g.n.x:
		for y in top:
			g.hp[g.idx(x, y, 0)] = 0.0
	ok(g.unsupported().is_empty(), "a top chunk over a hole still joined to its neighbours stays up")
	for x in g.n.x:
		for y in g.n.y:
			g.hp[g.idx(x, y, 1)] = 0.0
	var fell := g.unsupported()
	ok(fell.size() == g.n.x and not g.alive(g.idx(0, top, 0)) and not g.alive(g.idx(1, top, 0)), "cut off from the ground, the end's top chunks fall (%d)" % fell.size())
	var b := g.bounds()
	ok(b.position.z > bar.position.z + 0.5 and b.size.y > 0.9, "the cover box shrinks to what is left (from z %.2f)" % b.position.z)
	ok(not g.gone(), "most of it left: it stands")
	for i in g.total:
		if i % 4 != 0:
			g.hp[i] = 0.0
	ok(g.gone(), "under a third left: it gives way")
	# materials
	var wood := Fracture.new(AABB(Vector3.ZERO, Vector3(1.2, 1.05, 1.2)), 90.0, "wood")
	var metal := Fracture.new(AABB(Vector3.ZERO, Vector3(1.2, 1.05, 1.2)), 90.0, "metal")
	ok(metal.hp[0] > wood.hp[0] * 2.0, "metal chunks are far tougher than wood")
	ok(Fracture.mat("wood").long > 2.0 and Fracture.mat("metal").sparks > 5 and Fracture.mat("concrete").dust > 0.5 and Fracture.mat("glass").hp_k < 0.5,
		"wood splinters, metal sparks, concrete raises dust, glass is weak")
	ok(Fracture.new(bar, 100.0, "rubber").material == "concrete", "an unknown material reads as concrete")
	await _wired()
	print("fracture: %s" % ("true" if failed == 0 else "false (%d)" % failed))
	quit(1 if failed else 0)

## gunplay with a street barrier, as street_slice.gd builds it
func _wired() -> void:
	var p := Player.new()
	root.add_child(p)
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var bar := AABB(Vector3(-0.325, 0, -11.3), Vector3(0.65, 0.95, 2.6))
	var boxes: Array[AABB] = [bar]
	p.obstacles = boxes
	var gp := Gunplay.new()
	root.add_child(gp)
	await process_frame
	gp.setup(p, p.obstacles)
	var node := Node3D.new()
	root.add_child(node)
	var t = gp.add_cover(bar, node, 220.0, 0, Color(0.5, 0.5, 0.48), "concrete")
	t.set_meta("bands", [[0.95 * 0.72, 0.12, Color(0.95, 0.7, 0.1)]])
	ok(Gunplay.cover_material(t) == "concrete", "the barrier is concrete")
	# rounds into the foot of its near end: loose chunks, the look swaps to the chunks, the movers' box narrows
	for k in 4:
		gp.fracture_hit(t, Vector3(0.0, 0.2, -10.75), 30.0, Fracture.SPLASH, Vector3(0, 0, -1))
		gp.material_hit("concrete", Vector3(0.0, 0.2, -10.7), Vector3(0, 0, 1), Color(0.5, 0.5, 0.48))
	var f = t.get_meta("fracture")
	ok(f.alive_count() < f.total, "rounds at the foot break chunks loose (%d of %d left)" % [f.alive_count(), f.total])
	ok(t.has_meta("chunks_mm") and not node.visible, "the barrier is drawn as its chunks once one comes away")
	ok(p.obstacles[0].position.z > bar.position.z + 0.2, "the movers' box narrows to what is left (starts at z %.2f, was %.2f)" % [p.obstacles[0].position.z, bar.position.z])
	ok(t.box.is_equal_approx(p.obstacles[0]), "the target's box matches, so rounds pass where the chunks went")
	# marks
	for k in 25:
		gp._mark(t, Vector3(0.325, 0.5, -11.0 + k * 0.01), Vector3(1, 0, 0))
	ok((t.get_meta("marks") as Array).size() == Gunplay.MARKS_MAX, "marks stay, twenty at most (%d)" % (t.get_meta("marks") as Array).size())
	# props read their material from their kind
	var prop := Gunplay.Target.new(AABB(Vector3.ZERO, Vector3.ONE), 50.0, null)
	prop.set_meta("prop", "crate")
	ok(Gunplay.cover_material(prop) == "wood", "a Killbox crate is wood")
	prop.set_meta("prop", "container")
	ok(Gunplay.cover_material(prop) == "metal", "a Killbox container is metal")
	# wear it down: it gives way, its box leaves the world, its marks go
	var broke := [false]
	gp.cover_broken.connect(func(_x) -> void: broke[0] = true)
	for k in 60:
		if not t.alive():
			break
		t.take(12.0, false, 1.0)
		if t.alive():
			gp.fracture_hit(t, t.box.get_center(), 12.0, 1.2)
		else:
			gp._break_cover(t)
	ok(broke[0] and not t.alive(), "worn down, the barrier breaks")
	ok(p.obstacles[0] == Gunplay.GONE_BOX, "its box is out of the world")
	ok((t.get_meta("marks") as Array).is_empty(), "its marks went with it")
