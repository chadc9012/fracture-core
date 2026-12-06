extends SceneTree
## Thalassia's seabed dressing (scripts/thalassia_reef.gd): every land gets its dressing, it stays inside the terrain, and
## the draw count stays small (MultiMeshes + merged batches, not one node per plant).

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _init() -> void:
	var Reef := load("res://scripts/thalassia_reef.gd")
	var root := Node3D.new()
	get_root().add_child(root)
	var r = Reef.new()
	var flat := func(_x: float, _z: float) -> float: return -40.0
	r.build(root, {"bounds": {"span": 320.0}}, flat, Vector2.ZERO, 85.0)
	var c: Dictionary = r.counts
	for k in ["coral", "kelp", "seagrass", "fracture_crystal", "cave_crystal", "tube_worm", "fish", "jelly", "rays", "whales", "snow", "plumes"]:
		check(int(c.get(k, 0)) > 0, "%s placed (%d)" % [k, int(c.get(k, 0))])
	check(root.has_meta("arcology"), "arcology marked")
	check(root.get_child_count() < 140, "%d nodes under the root (merged)" % root.get_child_count())
	var Life := load("res://scripts/thalassia_life.gd")
	var root2 := Node3D.new()
	get_root().add_child(root2)
	var l = Life.new()
	l.build(root2, {"bounds": {"span": 320.0}}, flat, Vector2.ZERO, 85.0)
	for k in ["shark", "hammerhead", "dolphin", "turtle", "whale", "giant_squid", "anglerfish", "moray", "octopus", "stingray", "reef_fish", "crab", "starfish", "urchin"]:
		check(int(l.counts.get(k, 0)) > 0, "life: %s (%d)" % [k, int(l.counts.get(k, 0))])
	check(root2.get_child_count() < 120, "life: %d nodes" % root2.get_child_count())
	var Sky := load("res://scripts/thalassia_skyline.gd")
	var root3 := Node3D.new()
	get_root().add_child(root3)
	var sk = Sky.new()
	sk.build(root3, {"bounds": {"span": 320.0}}, flat, Vector2.ZERO, 85.0)
	for k in ["pylons", "tubes", "pods", "skyways", "trident", "habitats", "traffic", "subs", "pier"]:
		check(int(sk.counts.get(k, 0)) > 0, "skyline: %s (%d)" % [k, int(sk.counts.get(k, 0))])
	check(root3.get_child_count() < 90, "skyline: %d nodes" % root3.get_child_count())
	# the dome: avenues, lamps, benches and people (thalassia_streets.gd), the port's authored subs
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/maps/thalassia.json"))
	var City := load("res://scripts/thalassia_city.gd")
	var root4 := Node3D.new()
	get_root().add_child(root4)
	var city = City.new()
	var origin := Vector2(1438.2, -159.8)
	city.build(root4, m, func(x: float, z: float) -> Vector2: return Vector2(x, z) - origin, func(_x: float, _z: float) -> float: return -40.0)
	var sc: Dictionary = city.streets.counts
	for k in ["avenues", "walkers", "standing", "lamps", "benches"]:
		check(int(sc.get(k, 0)) > 0, "streets: %s (%d)" % [k, int(sc.get(k, 0))])
	for k in ["park_rides", "cinema", "theatre", "mall", "palace"]:
		check(int(city.venues.counts.get(k, 0)) > 0, "venues: %s" % k)
	var kinds := []
	for dr in city.venues.doors:
		kinds.append(String(dr.kind))
	kinds.sort()
	check(kinds == ["arcade", "bazaar", "cinema", "conservatory", "farm", "harbour", "lab", "mall", "palace", "ride-carousel", "ride-coaster", "ride-tower", "ride-wheel", "theatre"], "venues: a door each for the venues, the four rides and the five working districts %s" % str(kinds))
	var Interiors := load("res://scripts/city/interiors.gd")
	for k in ["arcade", "cinema", "palace", "theatre", "bazaar", "conservatory", "farm", "harbour", "lab", "ride-wheel", "ride-carousel", "ride-tower", "ride-coaster"]:
		check(Interiors.VENUES.has(k), "interiors: %s has a room" % k)
	check(city.venues.sites(Vector2.ZERO).size() == 3, "venues: three new sites, no casino")
	check(root4.get_child_count() < 260, "streets: %d nodes under the city" % root4.get_child_count())   # 225 with the glass pass (domes, blocks, spire: merged per material, 14 signs); 190, +25 for the retro pass (Dec 6: towers, the Loop, kiosks: merged per material, 18 neon names)
	print("reef test: %d failed" % failed)
	quit(1 if failed > 0 else 0)
