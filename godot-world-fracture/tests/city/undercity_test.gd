extends SceneTree
## The Deep (owner, Dec 26: "futurist sci-fi city … think Destiny and think GTA … underground city"; docs/reference/
## world-dec26 row 2, look from pictures 04 and 09; city/undercity.gd): the Deep Lift stands on Nexus City's avenue and
## takes you down to a city in a cavern — towers to the roof with lit floors and neon shop fronts, holo ads, the elevated
## rail with its cyan strips and a train at the market stop, the night market with lanterns and steam, bridges high over the
## street, wet asphalt with puddles, glowing bollards, a shaft of daylight from the avenue; the street runs clear from the
## lift to the far wall, and every ENTER answers.
##   godot --headless --path godot-world-fracture -s tests/city/undercity_test.gd
const InteriorView := preload("res://scripts/city/interior_view.gd")
const Undercity := preload("res://scripts/city/undercity.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	ok(src.contains('"id": "undercity", "label": "DEEP LIFT · THE UNDERCITY"') and src.contains('"color": Color(0.25, 0.95, 1.0), "kind": "stop", "style": "nexus" }'), "Nexus City's avenue has the Deep Lift down to the Undercity")
	ok(preload("res://scripts/city/interiors.gd").DOORS.has("undercity"), "the lift opens it")
	var v = InteriorView.new()
	v.kind = "undercity"
	v.style = "nexus"
	root.add_child(v)
	for i in 3:
		await process_frame
	ok(String(v.title).begins_with("THE DEEP"), "it's the Deep (%s)" % v.title)
	ok(int(v.data.towers) >= 16, "towers line both sides of the street (%d)" % int(v.data.towers))
	ok(int(v.data.neon) >= 16 and int(v.data.ads) >= 5, "neon shop fronts (%d) and holo ads down the towers (%d)" % [int(v.data.neon), int(v.data.ads)])
	var labels := []
	for l in v.find_children("*", "Label3D", true, false):
		labels.append((l as Label3D).text)
	ok(labels.has("DEEPLINE · MARKET STOP") and labels.has("DEEP LIFT · AVENUE LEVEL"), "the rail's market stop and the lift are signed")
	var env: Environment = (v.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	ok(env.background_mode == Environment.BG_COLOR and env.fog_enabled, "no sky down here: the cavern's dark and haze")
	var shaft := false
	for s in v.find_children("*", "SpotLight3D", true, false):
		if (s as SpotLight3D).position.y > Undercity.ROOF:
			shaft = true
	ok(shaft, "daylight falls down the shaft from the avenue")
	var cyan := 0
	for l in v.find_children("*", "OmniLight3D", true, false):
		var c: Color = (l as OmniLight3D).light_color
		if c.b > 0.9 and c.g > 0.8 and c.r < 0.4:
			cyan += 1
	ok(cyan >= 8, "the rail's cyan light along its length (%d lights)" % cyan)
	ok(v.find_children("*", "CPUParticles3D", true, false).size() >= 10, "steam off the gratings and the woks, dust in the shaft")
	var ids := {}
	for s in v.spots:
		ids[String(s.id)] = s
	for id in ["exit", "noodles", "market", "arcade", "rail"]:
		ok(ids.has(id), "the %s is there" % id)
	for id in ["noodles", "market", "arcade", "rail"]:
		ok(Undercity.use(v, id), "ENTER at the %s does something" % id)
	ok(v.room.size.y > 220.0, "a long street into the rock (%.0f m)" % v.room.size.y)
	var blocked := 0
	var z := -4.0
	while z > -Undercity.LEN + 4.0:
		for x in [-4.0, 0.0, 4.0]:
			var p := Vector3(x, 0.9, z)
			for b: AABB in v.obstacles:
				if b.grow(0.3).has_point(p):
					blocked += 1
					break
		z -= 2.0
	ok(blocked == 0, "the street runs clear from the lift to the far wall (%d blocked points)" % blocked)
	v.queue_free()
	await process_frame
	print("undercity: %d failed" % failed)
	quit(1 if failed else 0)
