extends SceneTree
## The road grammar (world/road_grammar.gd + region_3d.gd `_build_road_grammar`; owner, Dec 5 list: "Roads: highways
## with on- and off-ramps, dividers, dirt roads, side roads, alleys, sidewalks — read as real"). The rules, then every
## land with roads built: town roads get kerbed sidewalks (never across another road), wide town mains a divider,
## the paint follows the kind, the tracks stay dirt and the highways keep their ramps.
##   godot --headless --path . --script res://tests/region/road_grammar_test.gd
const G := preload("res://scripts/world/road_grammar.gd")

var failed := 0
func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# ---- the rules
	ok(G.kind("main", 10.8, true) == "avenue" and G.kind("main", 6.5, true) == "main" and G.kind("main", 10.8, false) == "country", "mains: an avenue in town when wide, a two-way main, a country road out of town")
	ok(G.kind("street", 8.0, true) == "side" and G.kind("street", 4.4, true) == "alley" and G.kind("street", 4.4, false) == "lane", "streets: side streets, alleys in town, lanes out of it")
	ok(G.kind("track", 5.0, false) == "dirt" and G.kind("highway", 14.4, false) == "highway", "tracks are dirt roads, highways keep their own build")
	var av := G.profile("avenue", 10.8)
	ok(float(av.median) > 0.0 and float(av.sidewalk) > 0.0 and String(av.centre) == "", "an avenue: a divider, sidewalks, no centre line")
	ok(String(G.profile("main", 6.5).centre) == "double" and String(G.profile("side", 8.0).centre) == "dash", "a double centre line on a main, a dash on a side street")
	var al := G.profile("alley", 4.4)
	ok(float(al.sidewalk) == 0.0 and String(al.centre) == "" and not bool(al.edges), "an alley: no sidewalks, no paint")
	ok(float(G.profile("country", 10.8).sidewalk) == 0.0, "a country road: no sidewalks")
	var blds := [[Vector2(0, 0), 5.0]]
	ok(G.is_town([Vector2(10, 0), Vector2(20, 0), Vector2(200, 0)], blds) and not G.is_town([Vector2(200, 0), Vector2(300, 0)], blds), "a town road runs mostly near buildings")

	# ---- the lands
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	if main.creator:
		main.creator.confirmed.emit(main.creator.look)
	var totals := { "sidewalk": 0, "median": 0 }
	var kinds_seen := {}
	var crossed := 0
	var off_town := 0
	for id in ["goldenreach", "eldergrove", "aurora-gate", "azure-isles", "crystal-badlands", "riverdale", "old-harrow"]:
		if not FileAccess.file_exists("res://generated/maps/%s.json" % id):
			continue
		main._open_map(id)
		main._open_3d(id, null, false)
		for i in 3:
			await process_frame
		var r: Node = main.region_3d
		var kinds: Array = r.road_kinds
		ok(kinds.size() == r.m.roads.size(), "%s: every road has a kind (%d)" % [id, kinds.size()])
		for k in kinds:
			kinds_seen[k] = int(kinds_seen.get(k, 0)) + 1
		totals.sidewalk += int(r.grammar_counts.sidewalk)
		totals.median += int(r.grammar_counts.median)
		# no sidewalk on a road that isn't a town road, and every sidewalk strip clear of the other roads
		for ri in r.m.roads.size():
			var prof: Dictionary = G.profile(String(kinds[ri]), float(r.m.roads[ri].get("w", 4.0)))
			if float(prof.sidewalk) > 0.0 and String(kinds[ri]) in ["country", "lane", "dirt"]:
				off_town += 1
		var gm: Node = r._world.get_node_or_null("RoadGrammar")
		if gm and int(r.grammar_counts.sidewalk) > 0:
			var mesh: Mesh = (gm as MeshInstance3D).mesh
			var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			# the slabs' caps: every 6th triangle-pair start; test cap centres against the other roads with no pad
			var decks: Array = []
			for rd: Dictionary in r.m.roads:
				if String(rd.cls) in ["highway", "bridge"]:
					var pts: Array = rd.pts
					for j in pts.size() - 1:
						decks.append([r._loc(pts[j][0], pts[j][1]), r._loc(pts[j + 1][0], pts[j + 1][1]), float(rd.get("w", 4.0)) * 0.5])
			var i2 := 0
			while i2 + 5 < verts.size():
				var c := (verts[i2] + verts[i2 + 1] + verts[i2 + 2]) / 3.0
				var q := Vector2(c.x, c.z)
				var inside := 0
				for seg: Array in decks:
					var a: Vector2 = seg[0]
					var ab: Vector2 = seg[1] - a
					var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					if q.distance_to(a + ab * t) < float(seg[2]) - 0.3:
						inside = 1
						break
				crossed += inside
				i2 += 18
		main._close_3d()
		main._close_map()
		await process_frame
	print("kinds: ", kinds_seen, "  built: ", totals)
	ok(totals.sidewalk > 50, "the lands' town roads have sidewalks (%d strips)" % totals.sidewalk)
	ok(kinds_seen.has("dirt") and (kinds_seen.has("side") or kinds_seen.has("main") or kinds_seen.has("avenue")), "the lands have dirt roads and town roads")
	ok(off_town == 0, "no sidewalks out of town")
	ok(crossed == 0, "no sidewalk or divider laid across a highway or a bridge (%d)" % crossed)
	print("Road grammar test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
