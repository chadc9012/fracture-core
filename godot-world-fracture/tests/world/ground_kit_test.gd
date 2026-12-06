extends Node
## The world look (owner, Dec 6: "roads and game still doesnt look nothing like reference images"), headless: every
## environment's photographed sky is there and loads as a panorama, every ground look makes a material from its real
## textures, the rock and cliff scans load light enough for a phone (under 9k triangles), and the race venues wear
## them: the sky, the textured ground, scanned rocks, full trees near the road.
## A scene test (the model loader needs the game's autoloads):
##   godot --headless --path godot-world-fracture res://tests/world/ground_kit.tscn
## Prints "ground kit: N failed".

const GroundKit := preload("res://scripts/world/ground_kit.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
const Track := preload("res://scripts/racing/track.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	for env in PackVenue.WORLD:
		var w: Array = PackVenue.WORLD[env]
		var s := GroundKit.sky(String(w[0]), float(w[1]))
		ok(s != null and (s.sky_material as PanoramaSkyMaterial).panorama != null, "%s: the photographed sky %s" % [env, w[0]])
		if String(w[2]) != "":
			ok(GroundKit.material(String(w[2])) is ShaderMaterial, "%s: the %s ground" % [env, w[2]])
	for look in GroundKit.LOOKS:
		var m := GroundKit.material(String(look))
		ok(m != null and m.get_shader_parameter("flat_diff") != null and m.get_shader_parameter("steep_nor") != null, "the %s look has its textures" % look)
	var rocks := {}
	for env in PackVenue.ROCKS:
		for r in PackVenue.ROCKS[env]:
			rocks[r] = true
	for r in rocks.keys() + ["mountainside", "namaqualand_cliff_01"]:
		var m := GroundKit.rock(String(r), 1.0)
		var tris := 0
		if m:
			for i in m.get_surface_count():
				tris += (m as ArrayMesh).surface_get_array_index_len(i) / 3
		ok(m != null and tris > 500 and tris < 9000 and absf(m.get_aabb().size.y - 1.0) < 0.05, "the %s scan: %d triangles, 1 m tall" % [r, tris])

	for id in ["wsc-mountain-king", "glass-flats-rally", "wsc-nexus-grand-prix", "wsc-coastal-pursuit"]:
		var t := Track.new(id)
		var v := PackVenue.new()
		get_tree().root.add_child(v)
		v.build(t)
		var env: Environment = (v.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		ok(env.sky.sky_material is PanoramaSkyMaterial, "%s: under a photographed sky" % t.def.name)
		if v.env_id != "mountain" and v.env_id != "coast":
			ok(v.ground.material_override is ShaderMaterial, "%s: on textured ground" % t.def.name)
		if v.env_id == "mountain":
			ok(v.trees_full > 300, "the mountain's pines are full trees near the road (%d)" % v.trees_full)
		v.queue_free()
		await get_tree().process_frame

	print("ground kit: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
