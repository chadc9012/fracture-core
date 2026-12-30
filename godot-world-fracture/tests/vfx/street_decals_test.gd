extends SceneTree
## street_decals.gd: textures drawn, quads lie flat just above the road, scatter keeps off the crossings. "street decals: N failed"
const D := preload("res://scripts/vfx/street_decals.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	for k in D.KINDS:
		var img: Image = (D.material(k).albedo_texture as ImageTexture).get_image()
		var mid := img.get_pixel(64, 64).a
		var corner := img.get_pixel(1, 1).a
		ok(img.get_width() == 128 and corner < 0.05 and (mid > 0.2 or k == "patch" or k == "manhole"), "%s texture: clear corners (%.2f), body present (%.2f)" % [k, corner, mid])
	ok(D.material("manhole") == D.material("manhole") and D.material("oil").roughness < 0.2, "one shared material per kind, oil is glossy")
	var host := Node3D.new()
	root.add_child(host)
	var out: Array = D.scatter(host, 42, 7.0, -70.0, 70.0, 24, [-62.0, 0.0])
	ok(out.size() >= 18, "scatter laid %d of 24 decals" % out.size())
	var bad := 0
	for mi in out:
		var p: Vector3 = (mi as MeshInstance3D).position
		if absf(p.z - -62.0) < 7.0 or absf(p.z) < 7.0 or absf(p.x) > 7.0 or absf(p.y - D.LIFT) > 0.001:
			bad += 1
			print('   off: ', p)
		var up: Vector3 = (mi as MeshInstance3D).transform.basis.z
		if up.y < 0.99:
			bad += 1
			print('   not flat: ', up)
	ok(bad == 0, "all on the road, clear of the crossings, flat face-up, 1.2 cm up")
	var again: Array = D.scatter(Node3D.new(), 42, 7.0, -70.0, 70.0, 24, [-62.0, 0.0])
	ok(again.size() == out.size() and (again[0] as MeshInstance3D).position == (out[0] as MeshInstance3D).position, "same seed, same road")
	print("street decals: %d failed" % failed)
	quit(failed)
