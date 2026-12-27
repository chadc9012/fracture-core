extends Node
## Wind moves everything loose (owner, Dec 26: "Wind or a breeze that moves loose clothing trees leafs grass hair trash
## on the street if any and any loose item that a breeze can move"): flags, banners and washing turned into blowing
## cloth; the street and beach palms on the trees' swaying shader; litter and leaves still in calm air, skittering in a
## breeze, lifted in a gale and carried downwind, the ground never left bare; light loose props shoved by a storm's
## gusts and not by a breeze; the hair shader's wind.   godot --headless --path . res://tests/world/wind_test.tscn
const WindCloth := preload("res://scripts/vfx/wind_cloth.gd")
const WindLitter := preload("res://scripts/vfx/wind_litter.gd")
const Flora := preload("res://scripts/region_flora.gd")
const LooseProps := preload("res://scripts/world/loose_props.gd")
const Rig := preload("res://scripts/character/character_rig.gd")

var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _litter_run(kind: String, wind: Vector4, secs: float) -> Dictionary:
	var who := Node3D.new()
	add_child(who)
	var l = WindLitter.new()
	add_child(l)
	l.wind_override = wind
	l.setup(who, func(_x: float, _z: float) -> float: return 0.0, kind, 3)
	var moved_down := 0.0
	var dir := Vector3(wind.x, 0, wind.y).normalized()
	var air_seen := 0
	var n := int(secs * 30.0)
	for i in n:
		var was: Array = l.pieces.map(func(p) -> Vector3: return p.pos)
		l.step(1.0 / 30.0)
		air_seen = maxi(air_seen, int(l.census().air))
		# the drift each step (a piece put back upwind of the player is not counted)
		for j in l.pieces.size():
			var d: Vector3 = l.pieces[j].pos - was[j]
			if d.length() < 3.0:
				moved_down += d.dot(dir)
	var out := { "census": l.census(), "down": moved_down / l.pieces.size(), "air_max": air_seen, "count": l.pieces.size(),
		"in_ring": l.pieces.all(func(p) -> bool: return Vector2(p.pos.x, p.pos.z).length() < WindLitter.RADIUS * 1.2) }
	l.queue_free()
	who.queue_free()
	return out

func _ready() -> void:
	await get_tree().process_frame
	# --- cloth
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.08, 2.4, 3.6)
	mi.mesh = b
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.08, 0.2, 0.42)
	mi.material_override = sm
	add_child(mi)
	WindCloth.apply(mi, WindCloth.FLAG, Vector3(0, 0, -1))
	var cm := mi.material_override as ShaderMaterial
	ok(cm != null and (mi.mesh as BoxMesh).subdivide_depth >= 8, "a flag becomes blowing cloth, finely cut along its length")
	ok(cm != null and (cm.get_shader_parameter("free_axis") as Vector3).is_equal_approx(Vector3(0, 0, 1)) and is_equal_approx(float(cm.get_shader_parameter("free_len")), 3.6),
		"held at the mast, free to the far edge 3.6 m out")
	ok(cm != null and (cm.get_shader_parameter("albedo") as Vector3).is_equal_approx(Vector3(0.08, 0.2, 0.42)), "it keeps its colour")
	ok(mi.has_meta("dynamic"), "and stays out of the static batcher (merged, it would lose its shape)")
	var shirt := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.5, 0.7, 0.04)
	shirt.mesh = sb
	WindCloth.apply(shirt)
	var shm := shirt.material_override as ShaderMaterial
	ok(shm != null and (shm.get_shader_parameter("free_axis") as Vector3).is_equal_approx(Vector3(0, -1, 0)) and (shm.get_shader_parameter("thin_axis") as Vector3).is_equal_approx(Vector3(0, 0, 1)),
		"washing hangs from its top edge, blowing out across its face")
	shirt.free()
	# --- palms
	var palm := (load("res://models/city/palm.glb") as PackedScene).instantiate()
	Flora.sway_model(palm)
	var swayed := 0
	var total := 0
	for p: MeshInstance3D in palm.find_children("*", "MeshInstance3D", true, false):
		for i in p.mesh.get_surface_count():
			total += 1
			var m := p.mesh.surface_get_material(i) as ShaderMaterial
			if m and m.shader.code.contains("wind_push"):
				swayed += 1
	ok(total > 0 and swayed == total, "the palm's every surface sways in the wind (%d of %d)" % [swayed, total])
	palm.free()
	# --- litter and leaves
	var calm := _litter_run("street", Vector4(1, 0, 0.08, 0.3), 8.0)
	ok(int(calm.census.moving) == 0 and int(calm.census.air) == 0, "calm air: the street's litter lies still (%s)" % str(calm.census))
	var breeze := _litter_run("street", Vector4(1, 0, 0.45, 0.6), 8.0)
	ok(float(breeze.down) > 1.0 and int(breeze.air_max) <= int(breeze.count) / 4, "a breeze: it skitters downwind, mostly along the ground (%.1f m on average, at most %d of %d in the air)" % [breeze.down, breeze.air_max, breeze.count])
	var gale := _litter_run("street", Vector4(0.6, 0.8, 0.95, 1.0), 8.0)
	ok(int(gale.air_max) >= 4 and float(gale.down) > float(breeze.down), "a gale: scraps lifted and carried (%d in the air at once, %.1f m on average)" % [gale.air_max, gale.down])
	ok(bool(gale.in_ring) and int(gale.count) == int(breeze.count), "and the ground round the player is never left bare (all %d kept within the ring)" % gale.count)
	var woods := _litter_run("forest", Vector4(1, 0, 0.3, 0.5), 2.0)
	ok(int(woods.air_max) >= 8, "in the woods leaves come down out of the canopy (%d falling)" % woods.air_max)
	# --- loose props
	var lp = LooseProps.new()
	add_child(lp)
	lp.setup(null, func(_x: float, _z: float) -> float: return 0.0)
	var box = lp.spawn("cardboard_box", Vector3(0, 0, 0))
	var can = lp.spawn("soda_can", Vector3(5, 0, 0))
	var crate = lp.spawn("wooden_crate", Vector3(10, 0, 0))
	var b0: Vector3 = box.node.position
	lp.wind_override = Vector4(1, 0, 0.45, 0.6)
	for i in 60:
		lp._process(1.0 / 30.0)
	ok(box.node.position.distance_to(b0) < 0.05, "a breeze leaves a cardboard box where it is")
	lp.wind_override = Vector4(1, 0, 1.0, 1.0)
	var c0: Vector3 = can.node.position
	var k0: Vector3 = crate.node.position
	for i in 90:
		lp._process(1.0 / 30.0)
	ok(box.node.position.x - b0.x > 0.5 and box.node.position.x - b0.x < 6.0, "a storm's gusts slide it downwind at a walk (%.1f m in 3 s)" % (box.node.position.x - b0.x))
	ok(can.node.position.distance_to(c0) < 0.05, "an upright can stands")
	ok(crate.node.position.distance_to(k0) < 0.01, "a crate never stirs")
	can.on_side = true
	can.resting = false
	var c1: Vector3 = can.node.position
	for i in 90:
		lp._process(1.0 / 30.0)
	ok(can.node.position.x - c1.x > 0.3 and can.node.position.x - c1.x < 9.0, "a can lying on its side rolls along (%.1f m in 3 s)" % (can.node.position.x - c1.x))
	lp.queue_free()
	# --- hair
	var hm: ShaderMaterial = Rig.hair_material(Color(0.1, 0.07, 0.05))
	ok(hm.shader.code.contains("hair_wind") and hm.shader.code.contains("global uniform vec4 wind"), "built hair moves in the wind (the hair shader takes it)")
	var hs: ShaderMaterial = Rig.hair_shell_material(Color(0.1, 0.07, 0.05), false, 0.5)
	ok(hs.shader.code.contains("hair_wind"), "and its loose-strand shells move with it")
	print("wind: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
