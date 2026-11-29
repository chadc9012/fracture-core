extends SceneTree
## Every vehicle the game offers has its model: the showroom (garage/catalog.gd SHOWROOM), the garage starters
## (VEHICLES), the craft you fly or sail (skyways_view.gd CRAFT) and the aircraft for sale (airport.gd AIRCRAFT). The
## Nov 28 additions (Nocturne X, Wraith AH-9, Aurora Superyacht) load textured at their real length, standing on their origin.
##   godot --headless --script res://tests/garage/fleet_models_test.gd


var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func _initialize() -> void:
	var Catalog = load("res://scripts/garage/catalog.gd")
	var Handling = load("res://scripts/driving/vehicle_handling.gd")
	var Airport = load("res://scripts/airport/airport.gd")
	var Skyways = load("res://scripts/flying/skyways_view.gd")
	for v: Dictionary in Catalog.SHOWROOM + Catalog.VEHICLES:
		check(ResourceLoader.exists(String(v.model)), "showroom/garage model for " + String(v.id))
	for id: String in Skyways.CRAFT:
		check(ResourceLoader.exists(Skyways.model_of(id)), "craft model for " + id)
	for id: String in Airport.AIRCRAFT:
		check(Skyways.CRAFT.has(id), id + " for sale is a craft you can fly")
	var fresh := { "res://models/fleet/showroom/nocturne-x.glb": 4.6, "res://models/fleet/craft/wraith-ah9.glb": 14.0, "res://models/fleet/craft/aurora-superyacht.glb": 40.0, "res://models/fleet/showroom/viper-rr.glb": 2.1, "res://models/fleet/showroom/nexus-interceptor.glb": 4.9, "res://models/fleet/craft/tidewalker-hovercraft.glb": 18.0 }
	for path: String in fresh:
		var n: Node3D = (load(path) as PackedScene).instantiate()
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var mat := mi.get_active_material(0) as BaseMaterial3D
			check(mat != null and mat.albedo_texture != null, path + " is textured")
			var xf := Transform3D.IDENTITY
			var p: Node = mi
			while p and p != n:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			var b := xf * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		check(absf(box.size.z - float(fresh[path])) < 0.15, path + " length %.2f" % box.size.z)
		check(absf(box.position.y) < 0.2, path + " stands on its origin (%.2f)" % box.position.y)
		n.free()
	check(Handling.kind_of("wraith-ah9") == "HELI" and Handling.kind_of("aurora-superyacht") == "BOAT", "the new craft fly and sail")
	check(Catalog.vehicle("nocturne-x").get("cat", "") == "hyper", "the Nocturne X is in the hypercar row")
	print("Fleet models test: ", fails == 0, " (", fails, " fails)")
	quit(0 if fails == 0 else 1)
