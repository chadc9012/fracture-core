extends Node
## The owner's reference pictures the lead built from (Dec 6, docs/reference/world-dec6): 06 jungle ruins — the land's
## growth, vines, glyph monoliths and glow plants on the cave mouths and dungeon gateways (explore/ruin_dress.gd);
## 05 + 09 — Fort Kessler's lit gunship pad and its dusk beacons (military/fort_pad.gd); 18 — Ember's basalt stacks and
## lava cracks (region_flora.gd badlands).
##   godot --headless --path godot-world-fracture res://tests/world/ref_pictures_test.tscn
const Dress := preload("res://scripts/explore/ruin_dress.gd")
const FortPad := preload("res://scripts/military/fort_pad.gd")
const Flora := preload("res://scripts/region_flora.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var root := Node3D.new()
	# 06: what grows on the stone, by land
	var moss := Dress.stone("veridan", Color(0.6, 0.54, 0.44)) as ShaderMaterial
	var snow := Dress.stone("frostspire", Color(0.72, 0.82, 0.92)) as ShaderMaterial
	ok(moss.get_shader_parameter("top_col") == Dress.TOP.veridan and snow.get_shader_parameter("top_col") == Dress.TOP.frostspire, "moss tops the stone in Veridan, snow in Frostspire")
	ok(Dress.stone("neon-city", Color.GRAY).get_shader_parameter("top_col") == Dress.TOP[""], "a land with no growth of its own gets plain grime")
	var box := Dress.monolith(root, Vector3(3, 0, 1), 6.0, 0.2, moss, rng)
	var mono := root.get_node("Monolith")
	var lit := mono.find_children("*", "MeshInstance3D", false, false).filter(func(m): return (m as MeshInstance3D).material_override is ShaderMaterial and ((m as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("col") == Dress.GLYPH)
	ok(lit.size() >= 8, "a monolith carries a column of glowing glyphs (%d strokes)" % lit.size())
	ok(box.size.y > 6.0 and box.has_point(Vector3(3, 1, 1)), "its footprint box stands round it, as tall as it")
	var v := Dress.vines(root, Vector3(-3, 4, 0), Vector3(3, 4, 0), 10, 2.5, "veridan", rng)
	ok(v != null and v.mesh.get_surface_count() == 1 and v.get_aabb().position.y < 3.0 and v.get_aabb().end.y < 4.3, "vines hang down from the ledge they grow off")
	ok(Dress.vines(root, Vector3.ZERO, Vector3.ONE, 4, 2.0, "ember", rng) == null and Dress.vines(root, Vector3.ZERO, Vector3.ONE, 4, 2.0, "frostspire", rng) == null, "no vines on the lava or the ice")
	ok(Dress.glow_plants(root, Vector3.ZERO, 1.0, 3, "swamps", rng) != null and Dress.glow_plants(root, Vector3.ZERO, 1.0, 3, "solara", rng) == null, "glow plants only where things grow")
	# 05: the lit gunship pad; 09: the beacons
	var fort := Node3D.new()
	var pad := FortPad.build(fort, Vector3(10, 0, 120), Vector3(-8, 0, 112))
	var studs := pad.find_children("*Stud*", "MeshInstance3D", false, false)
	var lamps := pad.find_children("*", "OmniLight3D", false, false)
	ok(studs.size() == 28 and lamps.size() == 4, "the pad: lit studs down its four edges (%d), a cyan lamp at each corner" % studs.size())
	var top := 0.0
	for m: MeshInstance3D in pad.find_children("*", "MeshInstance3D", false, false):
		# (the deck itself: what lies inside its square, not the lamp posts round it or the conduit off its side)
		if absf(m.position.x) < FortPad.SIZE * 0.5 and absf(m.position.z) < FortPad.SIZE * 0.5:
			top = maxf(top, m.position.y)
	ok(top < 0.3, "its deck lies flat on the apron (the gunship stands on it, %.2f m)" % top)
	var b := FortPad.beacons(fort, [Vector3(0, 30, 0), Vector3(5, 14, 5)])
	ok(b.size() == 2 and (b[0] as Node3D).get_child(0) is OmniLight3D, "a red beacon on each point given, lit")
	# 18: Ember's stacks and cracks
	var sm := Flora.stack_mesh()
	ok(sm.get_aabb().size.y > 3.0 and sm.get_aabb().size.y < 5.5, "a basalt stack: four slabs piled about 4 m high (%.1f)" % sm.get_aabb().size.y)
	var cm := Flora.crack_mesh()
	ok(cm.get_aabb().size.y < 0.01 and cm.get_aabb().size.x > 5.0, "a lava crack lies flat, a few metres long")
	root.free()
	fort.free()
	print("ref pictures: %d failed" % failed)
	get_tree().quit(1 if failed else 0)
