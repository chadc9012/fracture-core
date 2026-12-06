extends Node
## The Dec 5 environment pass: trees lean (palms 5-15°, broadleaf up to 4°) and their foot stays put; the rock materials
## take the land's moss and waterline; waterfalls get their sheet, plunge (spray, mist, foam ring, soaked ground) and
## lip spray; mud builds on a car off-road, dries on the road and washes off in water, drawn as one overlay over its
## meshes. Run (a scene: region_flora needs the autoloads): godot --headless --path . res://tests/vfx/nature_polish_test.tscn
const Flora := preload("res://scripts/region_flora.gd")
const WaterfallFX := preload("res://scripts/vfx/waterfall_fx.gd")
const CarMud := preload("res://scripts/driving/car_mud.gd")

var fails := 0
func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1

func _ready() -> void:
	# lean
	var list: Array[Transform3D] = []
	for i in 40:
		list.append(Transform3D(Basis().scaled(Vector3.ONE * 1.2), Vector3(i * 13.0, 2.0, i * 7.0)))
	var palms := Flora._lean(list, 5.0, 15.0)
	var lo := 90.0
	var hi := 0.0
	var feet_ok := true
	for i in palms.size():
		var up := palms[i].basis.y.normalized()
		var deg := rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0)))
		lo = minf(lo, deg)
		hi = maxf(hi, deg)
		if Vector2(palms[i].origin.x - list[i].origin.x, palms[i].origin.z - list[i].origin.z).length() > 0.001 or palms[i].origin.y > list[i].origin.y:
			feet_ok = false
	ok(lo >= 4.9 and hi <= 15.1 and hi - lo > 5.0, "palms lean 5-15 degrees, each its own (%.1f-%.1f)" % [lo, hi])
	ok(feet_ok, "the foot stays where it stood (a touch lower, never lifted)")
	ok(Flora._lean(list, 5.0, 15.0)[3] == palms[3], "and the same every visit")
	ok(is_equal_approx(palms[0].basis.y.length(), 1.2), "the size is kept")
	# rock dressing
	Flora.moss = 0.8
	Flora.water_y = 3.0
	var rm := Flora.rock_material(Color(0.5, 0.5, 0.45))
	ok(is_equal_approx(float(rm.get_shader_parameter("moss")), 0.8) and is_equal_approx(float(rm.get_shader_parameter("water_y")), 3.0), "the rock material takes the land's moss and waterline")
	ok(rm.shader.code.contains("void dress(") and rm.shader.code.contains("dress(a, rgh, wn, wpos)"), "and dresses its colour with them")
	var bm := Flora.boulder_material(Color(0.6, 0.5, 0.4))
	ok(bm.get_shader_parameter("albedo_tex") != null and float(bm.get_shader_parameter("moss")) > 0.0, "the boulder: its own granite texture, the moss")
	Flora.moss = 0.0
	Flora.water_y = -100000.0
	# waterfalls
	var root := Node3D.new()
	add_child(root)
	var foot := WaterfallFX.foot(root, Vector3(5, 1, 5), 4.0)
	ok(foot.get_node_or_null("Splash") is GPUParticles3D and foot.get_node_or_null("Mist") is GPUParticles3D, "the plunge throws up spray and mist")
	ok(foot.get_node_or_null("FoamRing") is MeshInstance3D and foot.get_node_or_null("Soaked") is MeshInstance3D, "with a ring of foam and the ground soaked round it")
	ok(WaterfallFX.lip(root, Vector3(5, 20, 5), 4.0) is GPUParticles3D, "and spray at the lip")
	ok(WaterfallFX.sheet() != WaterfallFX.sheet(true) and bool(WaterfallFX.sheet(true).get_shader_parameter("spray")), "a fall that lands, and one that thins to spray")
	ok(WaterfallFX.sheet() == WaterfallFX.sheet(), "one material for every fall that lands")
	# mud
	var car := Node3D.new()
	root.add_child(car)
	var body := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(2.0, 1.5, 4.5)
	body.mesh = bx
	body.position.y = 0.75
	car.add_child(body)
	var mud := CarMud.new(car)
	mud.dry(1.0)
	ok(body.material_overlay == null, "a clean car carries no mud pass")
	for i in 60:
		mud.soil(0.1, 0.05)
	ok(absf(mud.amount - 0.3) < 0.01 and body.material_overlay is ShaderMaterial, "six seconds on dirt: mud on it (%.2f), one overlay on its meshes" % mud.amount)
	ok(absf(float(mud.mat.get_shader_parameter("body_h")) - 1.5) < 0.01, "measured to the body's height")
	for i in 10:
		mud.soil(0.1, 0.6)
	ok(mud.amount > 0.85, "a wallow cakes it (%.2f)" % mud.amount)
	var was := mud.amount
	mud.dry(5.0)
	ok(mud.amount < was and mud.amount > was - 0.1, "on the road it dries off slowly (%.2f)" % mud.amount)
	for i in 30:
		mud.wash(0.1)
	ok(mud.amount < 0.01, "through water it washes off (%.2f)" % mud.amount)
	print("nature polish test: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
