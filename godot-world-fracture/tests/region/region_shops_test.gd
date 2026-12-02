extends SceneTree
## The other regions' walk-in shops (region_shops.gd): every region map with a settlement-type place gets shopfronts with an
## ENTER door whose kind is a room the interiors know, at most a handful each; and a region opened in 3D carries its doors.
##   godot --headless --path . --script res://tests/region/region_shops_test.gd
const Shops := preload("res://scripts/region_shops.gd")
const Interiors := preload("res://scripts/city/interiors.gd")
var failed := 0

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var total := 0
	var regions := 0
	for f in DirAccess.get_files_at("res://generated/maps"):
		if not f.ends_with(".json") or f == "index.json":
			continue
		var m = JSON.parse_string(FileAccess.get_file_as_string("res://generated/maps/" + f))
		if not (m is Dictionary):
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		var doors: Array = Shops.new().build(holder, m, func(x, z): return Vector2(x, z), func(_x, _z): return 0.0)
		var want := 0
		for p in m.get("pois", []):
			if Shops.kind_of(String(p.get("cat", ""))) != "":
				want += 1
		check("%s: %d settlement places -> %d doors" % [f, want, doors.size()], doors.size() == mini(want, Shops.MAX_PER_REGION))
		var bad := 0
		for d in doors:
			if not Interiors.VENUES.has(String(d.kind)):
				bad += 1
		check("%s: every door opens a known room" % f, bad == 0)
		total += doors.size()
		regions += 1 if doors.size() > 0 else 0
		holder.queue_free()
	check("the regions have shops: %d doors in %d regions" % [total, regions], total >= 25 and regions >= 10)
	# a real region opened in 3D carries its doors
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	if main.creator:
		main.creator.confirmed.emit(main.creator.look)
	main._open_map("goldenreach")
	main._open_3d("goldenreach", null, false)
	for i in 4:
		await process_frame
	check("Goldenreach in 3D has shop doors (%d)" % main.region_3d.venue_doors.size(), main.region_3d.venue_doors.size() >= 2)
	print("region shops: %d failed" % failed)
	quit(1 if failed > 0 else 0)
