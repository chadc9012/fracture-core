extends SceneTree
## The Emberlands (owner, Dec 26: "Mad Max feel in the desert environment, districts in both Nexus and in Neon City";
## docs/reference/world-dec26 picture 16; city/wasteland.gd): the Ember Run stop stands on Neon City's avenue, and the
## district it takes you to reads like the picture — black basalt stacks and spires, lava glowing in the cracks, embers and
## smoke, a dusk sky with dust — with the Mad Max outpost at its mouth (scrap walls, a gate of wrecks, the war rig, fires);
## a long walk out to the canyon's lip, and every ENTER answering; the way out is the convoy.
##   godot --headless --path godot-world-fracture -s tests/city/wasteland_test.gd
const InteriorView := preload("res://scripts/city/interior_view.gd")
const Wasteland := preload("res://scripts/city/wasteland.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	ok(src.contains('"id": "wasteland", "label": "THE EMBER RUN · THE EMBERLANDS"') and src.contains('"kind": "stop", "style": "neon" }'), "Neon City's avenue has the Ember Run out to the Emberlands")
	ok(preload("res://scripts/city/interiors.gd").DOORS.has("wasteland"), "the stop opens the district")
	var v = InteriorView.new()
	v.kind = "wasteland"
	v.style = "neon"
	root.add_child(v)
	for i in 3:
		await process_frame
	ok(String(v.title).begins_with("THE EMBERLANDS"), "it's the Emberlands (%s)" % v.title)
	ok(int(v.data.spires) >= 25, "basalt stacks and spires across the badlands (%d)" % int(v.data.spires))
	ok(int(v.data.fissures) >= 10, "lava glowing in the cracks (%d fissures)" % int(v.data.fissures))
	ok(int(v.data.scrap) >= 20, "the outpost's scrap walls (%d sheets)" % int(v.data.scrap))
	var fires := int(v.data.get("fires", 0))
	var wrecks := int(v.data.get("wrecks", 0))
	ok(fires >= 4 and wrecks >= 6, "burn barrels alight (%d) and burnt-out wrecks (%d), the gate built of them" % [fires, wrecks])
	var parts := v.find_children("*", "CPUParticles3D", true, false).size()
	ok(parts >= 15, "embers, dust and smoke in the air (%d emitters)" % parts)
	var env: Environment = (v.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	ok(env.fog_enabled and env.sky != null, "a dusk sky and dust in the air")
	var lava := 0
	for l in v.find_children("*", "OmniLight3D", true, false):
		if (l as OmniLight3D).light_color.r > 0.9 and (l as OmniLight3D).light_color.b < 0.25:
			lava += 1
	ok(lava >= 15, "the lava and fires light the ground orange (%d lights)" % lava)
	var ids := {}
	for s in v.spots:
		ids[String(s.id)] = s
	for id in ["exit", "fuel", "rig", "lookout"]:
		ok(ids.has(id), "the %s is there" % id)
	ok(v.room.size.y > 250.0, "a long walk out to the canyon's lip (%.0f m)" % v.room.size.y)
	for id in ["fuel", "rig", "lookout"]:
		ok(Wasteland.use(v, id), "ENTER at the %s does something" % id)
	# the trail out stays clear of rock: the operator can walk from the convoy to the lip
	var blocked := 0
	var z := -4.0
	while z > Wasteland.END + 6.0:
		var p := Vector3(Wasteland._trail_x(z), 0.9, z)
		for b: AABB in v.obstacles:
			if b.grow(0.3).has_point(p):
				blocked += 1
				break
		z -= 2.0
	ok(blocked == 0, "the trail runs clear from the convoy to the lip (%d blocked points)" % blocked)
	v.queue_free()
	await process_frame
	print("wasteland: %d failed" % failed)
	quit(1 if failed else 0)
