extends SceneTree
## The road kit (owner, Dec 6: roads "as clean as ... need for speed gta forza midnight club"; the shared kit), headless:
## every style makes a material with its markings set (lanes, centre line, edge lines), a night road's paint glows and
## its wet smears are on, the dirt style reads the trail texture and drives looser, and the dressing builds (studs,
## gantries with their signs, crosswalks, stop lines). On the race venues: every environment wears the kit's road
## (the water lane excepted), the highways get studs and sign gantries, the dirt tracks get no paint or studs.
##   godot --headless --path godot-world-fracture --script res://tests/world/road_kit_test.gd
## Prints "road kit: N failed".

const RoadKit := preload("res://scripts/world/road_kit.gd")
const Track := preload("res://scripts/racing/track.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for style in RoadKit.STYLES:
		var m := RoadKit.material(String(style), { "half_width": 8.0 })
		ok(m is ShaderMaterial and m.shader.code.contains("void fragment()") and float(m.get_shader_parameter("half_w")) == 8.0, "%s: a road material" % style)
	var city := RoadKit.material("city", { "half_width": 8.0, "lanes": 2 })
	ok(int(city.get_shader_parameter("centre_mode")) == 2 and int(city.get_shader_parameter("lanes")) == 2 and float(city.get_shader_parameter("edge_lines")) == 1.0, "a city street: double yellow, two lanes each way, edge lines")
	var hw := RoadKit.material("highway", { "half_width": 9.0, "lanes": 4 })
	ok(int(hw.get_shader_parameter("centre_mode")) == 3, "a highway's lanes run one way across it")
	ok(hw.shader.code.contains("x > 0.0) { yel"), "a carriageway's inside edge line is yellow")
	var gp := RoadKit.material("circuit")
	ok(float(gp.get_shader_parameter("racing")) == 1.0 and int(gp.get_shader_parameter("centre_mode")) == 0, "a circuit: a racing line, no lanes")
	ok(float(RoadKit.material("city", { "night": true, "wet": 0.5 }).get_shader_parameter("night")) == 1.0 and RoadKit.shader().code.contains("EMISSION = paint_col * paint * night"), "night paint catches the headlights; the neon smears in the wet")
	var dirt := RoadKit.material("dirt")
	ok(float(dirt.get_shader_parameter("dirt")) == 1.0 and String((dirt.get_shader_parameter("grain") as Texture2D).resource_path).contains("rocky_trail"), "a dirt road wears the trail's own ground")
	ok(RoadKit.surface_of("dirt").tag == "dirt" and float(RoadKit.surface_of("dirt").grip) < 1.0 and RoadKit.surface_of("city").tag == "asphalt", "dirt drives looser than asphalt")
	ok(RoadKit.material("city", { "half_width": 8.0 }) == RoadKit.material("city", { "half_width": 8.0 }), "materials are shared")
	var w := RoadKit.material_world("city", { "half_width": 6.0, "centre_x": 12.0 })
	ok(float(w.get_shader_parameter("use_world")) == 1.0 and float(w.get_shader_parameter("centre_x")) == 12.0, "a box road can use world coordinates")

	var g := RoadKit.gantry(Transform3D(), 18.0, [["NEON CITY", "3 km"], ["AIRPORT  EXIT 12", "6 km"]])
	var labels := g.find_children("*", "Label3D", true, false).map(func(l): return (l as Label3D).text)
	ok(labels.has("NEON CITY") and labels.has("6 km") and g.get_child_count() > 8, "a sign gantry with its two signs")
	var studs := RoadKit.studs([Vector3.ZERO, Vector3(0, 0, 12)], [Vector3.FORWARD, Vector3.FORWARD])
	ok(studs.multimesh.instance_count == 2 and (studs.multimesh.mesh.surface_get_material(0) as StandardMaterial3D).emission_enabled, "road studs, lit at night")
	var cw := RoadKit.crosswalk(Transform3D(), 12.0)
	ok(cw.mesh.get_faces().size() / 6 >= 10, "a crosswalk's zebra bars (%d)" % (cw.mesh.get_faces().size() / 6))
	ok(RoadKit.stop_line(Transform3D(), 6.0).mesh is BoxMesh, "a stop line")
	for n in [g, studs, cw]:
		n.free()

	# on the race venues
	var seen := {}
	for id in ["wsc-neon-rush", "wsc-skyline-showdown", "wsc-mountain-king", "glass-flats-rally", "azure-hover-challenge", "wsc-nexus-grand-prix"]:
		var t := Track.new(id)
		var v := PackVenue.new()
		root.add_child(v)
		v.build(t)
		var style: String = PackVenue.ROAD_STYLE.get(v.env_id, "")
		seen[id] = [style, v.studs, v.gantries]
		if v.env_id == "water":
			ok(v.kit == null, "%s: the water lane keeps its buoys" % t.def.name)
		else:
			ok(v.kit is ShaderMaterial, "%s wears the kit's %s road" % [t.def.name, style])
		v.queue_free()
		await process_frame
	ok(int(seen["wsc-skyline-showdown"][1]) > 0 and int(seen["wsc-skyline-showdown"][2]) >= 2, "the expressway has studs and %d sign gantries" % int(seen["wsc-skyline-showdown"][2]))
	ok(int(seen["wsc-neon-rush"][1]) > 0, "Neon City's night streets have studs")
	ok(seen["glass-flats-rally"][0] == "dirt" and int(seen["glass-flats-rally"][1]) == 0, "the desert rally is a dirt road, no studs")
	ok(seen["wsc-nexus-grand-prix"][0] == "circuit" and int(seen["wsc-mountain-king"][1]) == 0, "the Grand Prix is a circuit; no studs on a day mountain road")

	print("road kit: %d failed" % failed)
	quit(1 if failed > 0 else 0)
