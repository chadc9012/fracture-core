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
	var solid: int = b.pieces.filter(func(p): return not p.get("rail", false)).size()
	check("a 3-storey building: %d pieces, every one but the rails a box for the movers (%d)" % [b.pieces.size(), b.obstacles.size()], b.pieces.size() > 60 and b.obstacles.size() == solid)
	# the way in and up: a stair up the +x side, steps no higher than a step, a door on each storey above the ground
	var steps: Array = b.pieces.filter(func(p): return p.t == "stair" and float(p.size.y) < 0.3 and float(p.size.z) < 0.5)
	var rises := []
	for p in steps:
		rises.append(snappedf(float(p.pos.y) + float(p.size.y) * 0.5, 0.01))
	rises.sort()
	var worst := 0.0
	for i in range(1, rises.size()):
		worst = maxf(worst, rises[i] - rises[i - 1])
	check("a stair (%s) of %d steps, none higher than %.2f m (the body steps %.2f)" % [b.climb, steps.size(), worst, 0.35], b.climb == "stair" and steps.size() >= 20 and worst <= 0.35 and rises[-1] >= 3.4 * 3 - 0.01)
	for f in [1, 2]:
		var side1: int = b.pieces.filter(func(p): return p.floor == f and p.t in ["wall", "window"] and absf(float(p.pos.x) - 8.0) < 0.5).size()
		check("storey %d has a door onto the stair (%d of 3 panels on that side)" % [f + 1, side1], side1 == 2)
	check("the floors are walkable: every storey has its slab boxes", b.pieces.filter(func(p): return p.t == "slab" and p.box != null).size() == 12)
	var shed: Node3D = D.new()
	shed.kind = "warehouse"
	shed.w = 24.0
	shed.d = 16.0
	shed.floors = 2
	shed.storey = 5.0
	shed.build(false)
	check("a warehouse has a ladder to its roof (%.1f m)" % (float(shed.ladders[0].top) if not shed.ladders.is_empty() else 0.0), shed.climb == "ladder" and shed.ladders.size() == 1 and float(shed.ladders[0].top) >= 10.0)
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
