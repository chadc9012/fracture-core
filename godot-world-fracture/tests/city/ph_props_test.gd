extends SceneTree
## The Poly Haven models (owner, Dec 3: "better texture and models for the entire game"; models/ph, CC0): every one
## loads with its textures, stands on its origin at true scale, the variant packs split, and the street's rows name
## models that are in the build.
##   godot --headless --path godot-world-fracture --script res://tests/city/ph_props_test.gd
const PhProps := preload("res://scripts/city/ph_props.gd")
## the scanned outcrops (World look, the race venues' slopes): house-sized on purpose
const ROCKS := ["mountainside", "namaqualand_cliff_01"]
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _initialize() -> void:
	var dirs := DirAccess.get_directories_at("res://models/ph")
	ok(dirs.size() >= 38, "%d Poly Haven models in models/ph" % dirs.size())
	ok(FileAccess.file_exists("res://models/ph/LICENSE.md"), "with their CC0 licence note")
	for d in dirs:
		var n := PhProps.make(d)
		ok(n != null, "%s loads" % d)
		if n == null:
			continue
		var ab := PhProps.aabb(n)
		var textured := false
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			textured = textured or (m != null and m.albedo_texture != null)
		ok(textured and absf(ab.position.y) < 0.02 and ab.size.y > 0.02 and ab.size.y < (30.0 if d in ROCKS else 8.0), "%s: textured, feet on the ground, %.2f m tall" % [d, ab.size.y])
		n.free()
	# the variant packs split
	var whole := PhProps.make("fire_hydrant")
	var clean := PhProps.make("fire_hydrant", "clean")
	var aged := PhProps.make("fire_hydrant", "aged")
	ok(PhProps.aabb(clean).size.x < PhProps.aabb(whole).size.x * 0.7 and PhProps.aabb(aged).size.x < PhProps.aabb(whole).size.x * 0.7, "the hydrant pack splits into a clean one and an aged one")
	for x in [whole, clean, aged]:
		x.free()
	var can := PhProps.make("metal_trash_can", "rust")
	ok(can.find_children("*rust*", "", true, false).size() > 0 and can.find_children("metal_trash_can", "", true, false).is_empty(), "the rusty can without the clean one")
	can.free()
	# the street's rows
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	for name in ["fire_hydrant", "metal_trash_can", "utility_box_01", "utility_box_02", "korean_public_payphone_01", "planter_box_01", "exterior_aircon_unit", "security_camera_01", "water_manhole_cover"]:
		ok(src.contains('["%s"' % name) and PhProps.has(name), "the avenue places %s" % name)
	print("ph props: %d failed" % failed)
	quit(1 if failed > 0 else 0)
