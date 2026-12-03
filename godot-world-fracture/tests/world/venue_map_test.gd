extends Node
## Thalassia's park, cinema and theatre on the Map page (region_map.gd activities "place"), headless:
##   godot --headless --path godot-world-fracture res://tests/world/venue_map.tscn
## Prints "venue map: N failed".
const RegionMap := preload("res://scripts/region_map.gd")
const Venues := preload("res://scripts/thalassia_venues.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _ready() -> void:
	var md: Dictionary = Data.map("thalassia")
	var acts := RegionMap.activities("thalassia", md)
	var places := acts.filter(func(a): return a.act == "place")
	ok(places.size() == 3, "three attractions on Thalassia's map (%s)" % [places.map(func(a): return a.name)])
	var dome := Vector2.ZERO
	for r in md.get("rings", []):
		if r.size() > 3 and r[3] == "dome":
			dome = Vector2(float(r[0]), float(r[1]))
	var sites: Dictionary = Venues.sites(dome)
	var park: Array = places.filter(func(a): return a.name == "TIDEWATER PARK")
	ok(park.size() == 1 and Vector2(float(park[0].x), float(park[0].z)).distance_to(sites["th-park"]) < 0.01, "the park stands where the 3D city puts it")
	ok(places.all(func(a): return Vector2(float(a.x), float(a.z)).distance_to(dome) < 80.0), "and all three inside the dome")
	ok(RegionMap.ACT_KINDS.has("place"), "the map's key knows ATTRACTION")
	ok(RegionMap.activities("veridan", Data.map("veridan")).filter(func(a): return a.act == "place").is_empty(), "no attractions on other lands")
	# every land's Map page runs the atlas look (shaders/atlas_map.gdshader): the data image and the height grid both load
	var rm: Control = RegionMap.new()
	rm.size = Vector2(540, 1000)
	add_child(rm)
	await get_tree().process_frame
	var bad := []
	var ids: Array = ["aurora-gate", "azure-isles", "crystal-badlands", "eldergrove", "ember", "frostspire", "frostveil", "goldenreach", "horizon-gate", "neon-city", "nexus", "old-harrow", "riverdale", "shattered-reefs", "skyhaven", "solara", "storm", "swamps", "thalassia", "veridan", "wastelands"]
	for id in ids:
		rm.show_map(String(id))
		if not (rm._atlas_on() and rm._ground.material == rm._atlas_mat):
			bad.append(String(id))
	ok(bad.is_empty(), "the atlas look is on for %d lands %s" % [ids.size(), str(bad)])
	rm.set_satellite(true)
	ok(rm._ground.material == rm._sat_mat, "SAT still switches to the satellite")
	rm.set_satellite(false)
	ok(rm._ground.material == rm._atlas_mat, "and back to the atlas")
	print("venue map: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
