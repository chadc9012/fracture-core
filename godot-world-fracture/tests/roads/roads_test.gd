extends Node
## The owner's road code (Dec 6, docs/reference/world-dec6/guide-*.md; scripts/roads/) working in the game: a road
## segment per kind to his guidelines, his spline builder laying a ribbon with crosswalks and bridge rails, his surface
## sampler reading grip / mud off what's underfoot, his flattener seating ground to a road, his intersection controller
## cycling its phases — and driving the avenue's crossing lights (infrastructure.gd step).
##   godot --headless --path godot-world-fracture res://tests/roads/roads.tscn
## Prints "roads: N failed".

const Presets := preload("res://scripts/roads/road_presets.gd")
const Spline := preload("res://scripts/roads/road_spline_builder.gd")
const Sampler := preload("res://scripts/roads/drivable_surface_sampler.gd")
const Flattener := preload("res://scripts/roads/road_terrain_flattener.gd")
const Intersection := preload("res://scripts/roads/road_intersection_controller.gd")
const Infra := preload("res://scripts/city/infrastructure.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _straight(length: float) -> Path3D:
	var p := Path3D.new()
	var c := Curve3D.new()
	c.add_point(Vector3(0, 0, 0))
	c.add_point(Vector3(0, 0, -length * 0.5), Vector3.ZERO, Vector3(0, 0, -10))
	c.add_point(Vector3(8, 0, -length))
	p.curve = c
	add_child(p)
	return p

func _run() -> void:
	# his guidelines
	var K := RoadSegmentData.RoadKind
	var hw := Presets.make(K.HIGHWAY)
	ok(hw.road_width >= 14.0 and hw.road_width <= 22.0 and hw.bank_angle_deg >= 3.0 and hw.bank_angle_deg <= 6.0, "a highway: %.0f m, banked %.0f deg" % [hw.road_width, hw.bank_angle_deg])
	var ramp := Presets.make(K.RAMP_ON_OFF)
	ok(ramp.road_width >= 7.0 and ramp.road_width <= 9.0 and ramp.has_bridge_rails, "a ramp: %.0f m with rails" % ramp.road_width)
	var street := Presets.make(K.CITY_STREET)
	ok(street.road_width >= 8.0 and street.road_width <= 12.0 and street.has_crosswalks, "a city street: %.0f m with crosswalks" % street.road_width)
	var alley := Presets.make(K.ALLEYWAY)
	ok(alley.road_width >= 3.5 and alley.road_width <= 5.0, "an alley: %.1f m" % alley.road_width)
	var dirt := Presets.make(K.DIRT_ROAD)
	var trail := Presets.make(K.TRAIL)
	ok(dirt.grip_multiplier >= 0.55 and dirt.grip_multiplier <= 0.85 and dirt.mud_gain_multiplier > 0.0 and trail.grip_multiplier < dirt.grip_multiplier, "dirt and trails grip less and gather mud")
	ok(Presets.make(K.BRIDGE).has_bridge_rails and hw.road_material is ShaderMaterial and float((hw.road_material as ShaderMaterial).get_shader_parameter("unit_uv")) == 1.0, "bridges have rails; every road wears the road kit, reading his builder's UV")

	# his spline builder
	var p := _straight(120.0)
	var b: Node3D = Spline.new()
	b.path_3d = p
	b.road_data = street
	b.step_length = 4.0
	add_child(b)
	await get_tree().process_frame
	var ribbon := b.get_node_or_null("RoadRibbonMesh") as MeshInstance3D
	var tris := 0
	if ribbon and ribbon.mesh:
		tris = ribbon.mesh.get_faces().size() / 3
	ok(tris >= 50 and ribbon.material_override == street.road_material, "the builder lays the ribbon (%d triangles) in the road's material" % tris)
	var props := b.get_node_or_null("RoadProps")
	var walks := props.get_child_count() if props else 0
	ok(walks >= 1 and walks <= 4, "crosswalks every %.0f m along it (%d)" % [street.crosswalk_spacing, walks])
	var p2 := _straight(60.0)
	var b2: Node3D = Spline.new()
	b2.path_3d = p2
	b2.road_data = Presets.make(K.BRIDGE)
	add_child(b2)
	await get_tree().process_frame
	ok(b2.get_node("RoadProps").get_child_count() == 2, "a bridge gets its two rails")

	# his surface sampler: a body tagged mud underfoot, then one under a road that carries its data
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(10, 1, 10)
	cs.shape = bx
	body.add_child(cs)
	body.set_meta("surface_tag", "mud")
	body.position = Vector3(500, -0.5, 0)
	add_child(body)
	var s: Node3D = Sampler.new()
	add_child(s)
	s.global_position = Vector3(500, 1.0, 0)
	for i in 3:
		await get_tree().physics_frame
	var r: Dictionary = s.sample_surface()
	ok(bool(r.hit) and String(r.surface_tag) == "mud" and float(r.grip_multiplier) < 0.6 and float(r.mud_gain_multiplier) == 1.0, "the sampler reads mud underfoot (grip %.2f)" % float(r.grip_multiplier))
	var holder := Node3D.new()
	holder.set_script(load("res://tests/roads/road_holder.gd"))
	holder.road_data = dirt
	add_child(holder)
	var body2 := body.duplicate()
	body2.position = Vector3(600, -0.5, 0)
	body2.remove_meta("surface_tag")
	holder.add_child(body2)
	s.global_position = Vector3(600, 1.0, 0)
	for i in 3:
		await get_tree().physics_frame
	var r2: Dictionary = s.sample_surface()
	ok(String(r2.surface_tag) == "dirt" and absf(float(r2.grip_multiplier) - dirt.grip_multiplier) < 0.001, "on a road it reads the road's own data (dirt, grip %.2f)" % float(r2.grip_multiplier))

	# his flattener
	var f: Node3D = Flattener.new()
	f.path_3d = p
	f.road_data = street
	add_child(f)
	await get_tree().process_frame
	var on: Dictionary = f.sample_target_road_height(Vector3(0.5, 3.0, -30.0))
	var near: Dictionary = f.sample_target_road_height(Vector3(street.road_width * 0.5 + street.shoulder_width + 4.0, 3.0, -30.0))
	var far: Dictionary = f.sample_target_road_height(Vector3(200.0, 3.0, -30.0))
	ok(float(on.weight) == 1.0 and float(near.weight) > 0.0 and float(near.weight) < 1.0 and float(far.weight) == 0.0, "the flattener seats the ground: on the road 1, the embankment %.2f, far away 0" % float(near.weight))

	# his intersection controller
	var ctl: Node3D = Intersection.new()
	add_child(ctl)
	var seen: Array = []
	ctl.phase_changed.connect(func(ph): seen.append(int(ph)))
	ok(ctl.can_approach_proceed("ns") and not ctl.can_approach_proceed("ew"), "north-south goes first")
	for i in 30:
		ctl._process(1.0)
	ok(seen.slice(0, 4) == [1, 2, 3, 0], "its phases run NS_GO, NS_CAUTION, EW_GO, EW_CAUTION (%s)" % str(seen.slice(0, 4)))

	# the avenue's crossings run on it: infrastructure.step reads each crossing's controller
	var stub := RefCounted.new()
	stub.set_script(load("res://tests/roads/slice_stub.gd"))
	var lamps := {}
	for n in ["red", "amber", "green"]:
		var mi := MeshInstance3D.new()
		add_child(mi)
		lamps[n] = { "node": mi, "on": StandardMaterial3D.new(), "off": StandardMaterial3D.new() }
	var c2: Node3D = Intersection.new()
	add_child(c2)
	var phases: Array = []
	c2.phase_changed.connect(func(ph): phases.append(int(ph)))
	stub.signals = [{ "k": 0, "z": 0.0, "heads": [{ "kind": "car", "lamps": lamps }], "state": "", "ctl": c2 }]
	Infra.step(stub, 20.0)
	ok(String(stub.signals[0].state) == "red" and lamps.red.node.material_override == lamps.red.on and int(c2.current_phase) == 2 and not c2.can_approach_proceed("ns"), "red on the avenue: the controller is at EW_GO, NS may not proceed")
	Infra.step(stub, 1.0)
	ok(String(stub.signals[0].state) == "green" and int(c2.current_phase) == 0 and c2.can_approach_proceed("ns") and phases == [2, 0], "green: NS_GO, and it told its listeners (%s)" % str(phases))

	print("roads: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
