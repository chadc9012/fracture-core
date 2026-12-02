extends SceneTree
## Buildings that come down (scripts/royale/destructible.gd), without drawing: a building is walls, windows, columns
## and slabs storey by storey with its ground floor's walls in the movers' boxes and a door left open; a small blast
## breaks a panel and opens its gap; a blast on one upper storey's wall leaves the building standing; enough breaks on
## the ground floor bring the whole building down (crushed fires over its footprint, every box gone); a blast that
## hits nothing changes nothing. Run: godot --headless --path . --script res://tests/royale/destructible_test.gd

const D := preload("res://scripts/royale/destructible.gd")
var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _make(floors := 3) -> Node3D:
	var b: Node3D = D.new()
	b.w = 16.0
	b.d = 12.0
	b.floors = floors
	b.material = "brick"
	b.build(false)
	return b

func _init() -> void:
	var b := _make()
	var walls: int = b.pieces.filter(func(p): return p.floor == 0 and p.t == "wall").size()
	check("a 3-storey building: %d pieces, %d ground-floor boxes for the movers" % [b.pieces.size(), b.obstacles.size()], b.pieces.size() > 60 and b.obstacles.size() == walls + 4)
	check("the ground floor has a door (one front panel open)", b.pieces.filter(func(p): return p.floor == 0 and p.t == "wall").size() == 13)
	var boxes0: int = b.obstacles.size()
	check("a blast far away breaks nothing", b.blast(Vector3(100, 1, 100), 5.0, 500.0) == 0)
	var n: int = b.blast(Vector3(-6.0, 1.7, 6.3), 2.0, 220.0)     # a rocket on the front wall, ground floor
	check("a rocket breaks the panels it hits (%d) and opens their gap (%d → %d boxes)" % [n, boxes0, b.obstacles.size()], n >= 1 and b.obstacles.size() < boxes0)
	check("one hole doesn't bring it down", b.standing() and b.collapsed_from == -1)
	var hits := [null]
	b.crushed.connect(func(box: AABB): hits[0] = box)
	var c := _make()
	c.crushed.connect(func(box: AABB): hits[0] = box)
	c.blast(Vector3(0, 7.5, 6.3), 3.0, 400.0)                       # the third storey's front
	check("a blast high up takes panels but the building stands (%.2f held on storey 3)" % c.support(2), c.standing() and c.collapsed_from == -1)
	var k := 0
	while c.standing() and k < 12:
		c.blast(Vector3(randf_range(-8, 8), 1.7, [-6.3, 6.3][k % 2]), 4.0, 400.0)
		c.blast(Vector3([-8.0, 8.0][k % 2], 1.7, randf_range(-6, 6)), 4.0, 400.0)
		k += 1
	check("breaking the ground floor brings it all down (after %d blasts, from storey %d)" % [k * 2, c.collapsed_from], c.collapsed_from == 0 and not c.standing())
	check("whoever is in the footprint is crushed (%s)" % str(hits[0]), hits[0] is AABB and (hits[0] as AABB).has_point(Vector3(0, 2, 0)))
	check("every box it had is gone", c.obstacles.is_empty() and c.alive_count() == 0)
	check("a heap doesn't take more blasts", c.blast(Vector3.ZERO, 10.0, 999.0) == 0)
	var tall := _make(8)
	for i in 6:
		tall.blast(Vector3(randf_range(-8, 8), 3.4 * 4 + 1.7, 6.3), 4.0, 500.0)
		tall.blast(Vector3(randf_range(-8, 8), 3.4 * 4 + 1.7, -6.3), 4.0, 500.0)
		tall.blast(Vector3(8.0, 3.4 * 4 + 1.7, randf_range(-6, 6)), 4.0, 500.0)
		tall.blast(Vector3(-8.0, 3.4 * 4 + 1.7, randf_range(-6, 6)), 4.0, 500.0)
	check("a tower blown out round its 5th storey comes down from there (storey %d), the storeys below stand" % (tall.collapsed_from + 1), tall.collapsed_from in [3, 4] and tall.support(0) > 0.9 and tall.support(1) > 0.9)
	print("destructible: %d failed" % fails)
	quit(0 if fails == 0 else 1)
