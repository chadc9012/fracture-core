extends SceneTree
## The baked terrain detail (tools/bake_terrain.py -> data/terrain/<id>.bake.pngb, scripts/world/terrain_bake.gd): every land
## that has map data has a bake; it is 1024 px RGBA; its normals are unit, point up and agree with the walking surface's
## own slope (the bake adds gullies, it never moves the land); silt and flow exist where natural ground is.
##   godot --headless --path godot-world-fracture --script res://tests/world/terrain_bake_test.gd
const TB := preload("res://scripts/world/terrain_bake.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var lands := 0
	for f in DirAccess.get_files_at("res://generated/maps"):
		if not f.ends_with(".json") or f == "index.json":
			continue
		var id := f.trim_suffix(".json")
		lands += 1
		ok(TB.has(id), "%s has a bake" % id)
		var img := TB.image(id)
		if img == null:
			ok(false, "%s bake loads" % id)
			continue
		ok(img.get_width() == 1024 and img.get_height() == 1024, "%s is 1024 px" % id)
		var md: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/maps/%s.json" % id))
		var hi := Image.new()
		hi.load_png_from_buffer(FileAccess.get_file_as_bytes("res://generated/maps/%s.height.pngb" % id))
		hi.convert(Image.FORMAT_RGB8)
		var hd: Dictionary = md.heights
		var n := int(hd.n)
		var span := float(md.bounds.span)
		var raw := hi.get_data()
		var lo := float(hd.lo)
		var rng := float(hd.hi) - lo
		var cell := span / (n - 1)
		var agree := 0.0
		var cnt := 0
		var up := 0
		var silt := 0.0
		var flow := 0.0
		for j in range(2, n - 2, 6):
			for i in range(2, n - 2, 6):
				var hl := lo + rng * float((raw[(j * n + i - 1) * 3] << 8) | raw[(j * n + i - 1) * 3 + 1]) / 65535.0
				var hr := lo + rng * float((raw[(j * n + i + 1) * 3] << 8) | raw[(j * n + i + 1) * 3 + 1]) / 65535.0
				var hu := lo + rng * float((raw[((j - 1) * n + i) * 3] << 8) | raw[((j - 1) * n + i) * 3 + 1]) / 65535.0
				var hdn := lo + rng * float((raw[((j + 1) * n + i) * 3] << 8) | raw[((j + 1) * n + i) * 3 + 1]) / 65535.0
				var mesh_n := Vector3(hl - hr, 2.0 * cell, hu - hdn).normalized()
				var bn := TB.normal_at(img, float(i) / (n - 1), float(j) / (n - 1))
				agree += mesh_n.dot(bn)
				cnt += 1
				if bn.y > 0.0:
					up += 1
				var c := img.get_pixel(int(float(i) / (n - 1) * 1023), int(float(j) / (n - 1) * 1023))
				silt += c.b
				flow += c.a
		ok(up == cnt, "%s normals all point up" % id)
		ok(agree / cnt > 0.9, "%s bake agrees with the walk surface (%.3f)" % [id, agree / cnt])
		ok(silt > 0.0 or flow > 0.0 or id == "thalassia", "%s has silt / flow" % id)
	ok(lands >= 21, "all %d lands checked" % lands)
	print("terrain bake test: %d failed" % fails)
	quit(fails)
