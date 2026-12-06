extends SceneTree
## Debris rules (scripts/fx/debris_rules.gd): chunk counts and sizes, launch away from a blast, shoving, bounce and settle.
##   godot --headless --path godot-world-fracture --script res://tests/combat/debris_rules_test.gd
const D = preload("res://scripts/fx/debris_rules.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var small := Vector3(0.5, 0.5, 0.5)
	var big := Vector3(3, 2, 1.5)
	ok(D.count(small) == D.MIN_N and D.count(big) > D.count(small) and D.count(Vector3(20, 6, 20)) == D.MAX_N, "bigger props make more chunks, within bounds (%d / %d)" % [D.count(small), D.count(big)])
	ok(D.chunk_edge(big, D.count(big)) > D.chunk_edge(small, D.count(small)), "and bigger chunks")
	# starts lie inside the box
	var box := AABB(Vector3(2, 0, 2), big)
	var inside := true
	var n := D.count(big)
	for i in n:
		inside = inside and box.grow(0.001).has_point(D.start_in(box, i, n, Vector3(0.4, -0.4, 0.2)))
	ok(inside, "every chunk starts inside the box")
	var c := box.get_center()
	# a blast to the west throws a chunk east, harder when close
	var blast := Vector3(-4, 0.5, c.z)
	var near := D.launch(Vector3(2.2, 1, c.z), c, blast, 12.0, Vector3(0.1, 0.1, 0.5))
	var far := D.launch(Vector3(2.2, 1, c.z), c, Vector3(-9, 0.5, c.z), 12.0, Vector3(0.1, 0.1, 0.5))
	ok(near.x > 3.0 and near.y > 2.0, "a blast to the west throws chunks east and up (%.1f, %.1f)" % [near.x, near.y])
	ok(near.length() > far.length() * 1.3, "closer to the blast is harder (%.1f vs %.1f)" % [near.length(), far.length()])
	var self_v := D.launch(Vector3(3.5, 1, c.z), c, Vector3.INF, 0, Vector3(0.3, 0.3, 0.3))
	ok(self_v.x > 0.0 and self_v.length() < near.length(), "no blast: a gentle slump out from the centre")
	# shoving resting chunks
	var s := D.shove(Vector3(1, 0.1, 0), Vector3.ZERO, Vector3(-1, 0, 0), 6.0)
	ok(s.x > 3.0 and s.y > 1.0, "a blast shoves a chunk at rest away and up")
	ok(D.shove(Vector3(30, 0, 0), Vector3.ZERO, Vector3.ZERO, 6.0) == Vector3.ZERO, "out of range it is not moved")
	# a chunk falls, bounces lower and lower, and comes to rest
	var pos := Vector3(0, 2, 0)
	var vel := Vector3(4, 3, 0)
	var peaks: Array[float] = []
	var prev_y := pos.y
	var rest := false
	var up := true
	var t := 0.0
	while not rest and t < 10.0:
		var r := D.step(pos, vel, 0.0, 1.0 / 60.0)
		pos = r.pos
		vel = r.vel
		rest = r.rest
		if up and vel.y < 0.0:
			peaks.append(pos.y)
			up = false
		elif vel.y > 0.0:
			up = true
		t += 1.0 / 60.0
	ok(rest and pos.y == 0.0 and pos.x > 4.0, "it lands and comes to rest (x %.1f after %.1f s)" % [pos.x, t])
	ok(peaks.size() >= 2 and peaks[1] < peaks[0] * 0.5, "each bounce is lower (%s)" % str(peaks.map(func(q): return snappedf(q, 0.01))))
	print("debris rules: %d failed" % failed)
	quit(1 if failed > 0 else 0)
