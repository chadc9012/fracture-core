extends SceneTree
## Fracture Isle (scripts/royale/island_gen.gd): sea all round the edge, every named spot on land and graded flat,
## roads joining them on land, buildings in every spot that has them and none in the sea or on a road, trees out of the
## spots, the same island from the same seed. Run: godot --headless --path . --script res://tests/royale/island_test.gd

const Gen := preload("res://scripts/royale/island_gen.gd")
var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var g := Gen.new(7)
	var ms := Time.get_ticks_msec() - t0
	check("generated in %d ms" % ms, ms < 20000)
	var half := Gen.SPAN * 0.5
	var edge_sea := true
	for k in 64:
		var a := TAU * k / 64.0
		if not g.is_sea(cos(a) * half * 0.97, sin(a) * half * 0.97):
			edge_sea = false
	check("sea all round the edge", edge_sea)
	for s in g.spots:
		var p: Vector2 = s.p
		var flat: bool = absf(g.height(p.x + 20, p.y) - g.height(p.x - 20, p.y)) < 2.5 or s.kind == "hill"
		check("%s on land at %.1f m, graded flat" % [s.name, g.height(p.x, p.y)], not g.is_sea(p.x, p.y) and g.height(p.x, p.y) > 0.5 and flat)
	var dry := true
	for rd in g.roads:
		for q in rd:
			if g.is_sea(q.x, q.y):
				dry = false
	check("%d roads, all on land" % g.roads.size(), g.roads.size() >= 10 and dry)
	var per := {}
	for l in g.lots:
		per[l.spot] = int(per.get(l.spot, 0)) + 1
	print("     lots: ", per)
	check("Port Veyra is a city (%d buildings, %d towers)" % [int(per.get("port-veyra", 0)), g.lots.filter(func(l): return l.kind == "tower" and l.spot == "port-veyra").size()], int(per.get("port-veyra", 0)) >= 25)
	check("every spot but the hill has buildings", g.spots.all(func(s): return s.kind == "hill" or int(per.get(s.id, 0)) >= 2))
	check("no building in the sea or on a road", g.lots.all(func(l): return not g.is_sea(l.p.x, l.p.y) and not g.near_road(l.p, 4.0)))
	check("trees: %d, none in a spot" % g.trees.size(), g.trees.size() > 800 and g.trees.all(func(t): return g.spot_at(Vector2(t.x, t.z)).is_empty()))
	var g2 := Gen.new(7)
	check("the same seed makes the same island", g2.lots.size() == g.lots.size() and g2.trees.size() == g.trees.size() and is_equal_approx(g2.height(100, 100), g.height(100, 100)))
	print("island: %d failed" % fails)
	quit(0 if fails == 0 else 1)
