extends Node
## The Grand Casino as Las Vegas (owner, Dec 3: "i want my casino to look like las Vegas"): the floor (casino_vegas.gd)
## is packed with slots under live progressive meters, has table pits with dealers, the round bar, the sportsbook and the
## high-limit salon, and people at the machines; the street front (casino_frontage.gd) has the porte-cochère and the
## marquee cycling its messages.
##   godot --headless --path godot-world-fracture res://tests/city/casino_vegas.tscn
const Vegas := preload("res://scripts/city/casino_vegas.gd")
const Front := preload("res://scripts/city/casino_frontage.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var c = load("res://scripts/city/casino_interior.gd").new()
	c.persist = false
	add_child(c)
	await get_tree().process_frame
	# the slots: every screen is one instance of the shared screen shader (main screens and toppers)
	var screens := 0
	var screen_code: String = Vegas.SCREEN
	for mm: MultiMeshInstance3D in c.world.find_children("*", "MultiMeshInstance3D", true, false):
		var m := mm.material_override as ShaderMaterial
		if m and m.shader and m.shader.code == screen_code:
			screens += mm.multimesh.instance_count
	ok(screens >= 2 * 250, "the floor is packed with slots (%d screens)" % screens)
	# the progressive meters climb and read like money
	ok(Vegas.meters.size() >= 30, "%d progressive meters over the banks" % Vegas.meters.size())
	var m0: Array = Vegas.meters[0]
	var before := float(m0[1])
	Vegas.step(10.0)
	var txt := (m0[0] as Label3D).text
	ok(float(m0[1]) > before and txt.begins_with("$") and txt.contains(",") and txt.contains("."), "a jackpot climbs: %s" % txt)
	# people: dealers at every table, players on the stools, bartenders
	var dealers := Vegas._spots.filter(func(s: Array) -> bool: return String(s[3]) == "dealer").size()
	var sitting := Vegas._spots.filter(func(s: Array) -> bool: return String(s[2]) == "sit").size()
	ok(dealers >= 12, "%d dealers and staff at the tables and the cage" % dealers)
	ok(sitting >= 30, "%d seats taken at the machines, tables, bar and sportsbook" % sitting)
	var bodies: int = c.world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_meta("dynamic")).size()
	ok(bodies >= 16, "%d people on the floor" % bodies)
	# the views of the floor
	var names: Array = c._views.map(func(v: Array) -> String: return String(v[0]))
	for want in ["THE FLOOR", "THE FLOOR — SLOTS", "THE FLOOR — TABLES", "THE FLOOR — BAR", "THE FLOOR — SPORTSBOOK"]:
		ok(names.has(want), "a view: " + want)
	ok(not names.any(func(n: String) -> bool: return n.contains("GRAND STAIR")), "the nightclub hall's stair view is gone")
	# no nightclub violet left on the floor's lights
	var violet := 0
	for l: OmniLight3D in c.world.find_children("*", "OmniLight3D", true, false):
		if l.position.y < 20.0 and l.light_color.b > l.light_color.r:
			violet += 1
	ok(violet <= 1, "the floor's light is warm (%d cool lights, the sportsbook's)" % violet)
	c.queue_free()
	# the street front
	var w := Node3D.new()
	add_child(w)
	var f: Node3D = Front.build(w, Vector3(-15, 0, -70), 1.0, Vector3(16.6, 14.85, 27.2))
	var msgs: Array = f.get_meta("messages")
	ok(msgs.size() == 2, "the marquee has a message line each side")
	Front.step(f, 0.0)
	var a := (msgs[0] as Label3D).text
	Front.step(f, 5.5)
	ok((msgs[0] as Label3D).text != a and (msgs[1] as Label3D).text == (msgs[0] as Label3D).text, "the marquee moves on to its next message")
	# nothing solid stands in the sidewalk under the canopy: everything low sits against the wall or is carpet / rope
	var low_blocking := 0
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var p := f.to_local(mi.global_position)
		if p.y < 2.0 and p.x > 1.8 and p.x < 4.0 and absf(p.z) < 2.5 and mi.mesh is BoxMesh and (mi.mesh as BoxMesh).size.y > 0.3:
			low_blocking += 1
	ok(low_blocking == 0, "the red carpet to the doors is clear")
	w.queue_free()
	print("casino_vegas: %s" % ("PASS" if failed == 0 else "%d FAILED" % failed))
	get_tree().quit(1 if failed else 0)
