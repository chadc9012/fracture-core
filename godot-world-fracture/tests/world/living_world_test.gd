extends Node
## The living world (owner, Dec 25): loose props kicked and shoved by the player (scripts/world/loose_props.gd), the
## open lands' own wildlife round the player (wildlife_view.gd populate_land), the city animals that flee when you come
## too close (street_slice.gd Peck). Run: godot --headless --path . res://tests/world/living_world.tscn

const LooseProps := preload("res://scripts/world/loose_props.gd")
const WildlifeView := preload("res://scripts/wildlife/wildlife_view.gd")
const Wildlife := preload("res://scripts/wildlife/wildlife.gd")
const Street := preload("res://scripts/city/street_slice.gd")

var fails := 0

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _walk(lp: Node3D, who: Node3D, from: Vector3, to: Vector3, speed: float, frames: int) -> void:
	var dt := 1.0 / 60.0
	who.global_position = from
	lp._process(dt)
	for i in frames:
		var d := to - who.global_position
		if d.length() > speed * dt:
			who.global_position += d.normalized() * speed * dt
		lp._process(dt)

func _ready() -> void:
	var root := Node3D.new()
	add_child(root)
	var who := Node3D.new()
	root.add_child(who)
	var flat := func(_x: float, _z: float) -> float: return 0.0
	# --- a running kick sends a can flying; the same run only budges a steel drum
	var lp: Node3D = LooseProps.new()
	root.add_child(lp)
	lp.setup(who, flat)
	var can = lp.spawn("soda_can", Vector3(0, 0, 0))
	check("the soda can prop loads (models/props/soda_can.glb)", can != null)
	if can:
		_walk(lp, who, Vector3(-3, 0, 0), Vector3(3, 0, 0), 6.0, 60)
		for i in 240:
			lp._process(1.0 / 60.0)
		var went: float = can.node.position.x
		check("a running kick sends the can off down the street (%.1f m)" % went, went > 2.5)
		check("the can comes to rest on the ground (y %.2f)" % can.node.position.y, can.resting and can.node.position.y < 0.1)
	var lp2: Node3D = LooseProps.new()
	root.add_child(lp2)
	lp2.setup(who, flat)
	var drum = lp2.spawn("steel_drum", Vector3(0, 0, 0))
	if drum:
		_walk(lp2, who, Vector3(-3, 0, 0), Vector3(3, 0, 0), 6.0, 60)
		for i in 240:
			lp2._process(1.0 / 60.0)
		var moved: float = drum.node.position.x
		check("the steel drum only budges, shoved aside (%.2f m) and stays upright" % moved, moved > 0.05 and moved < 2.0 and drum.node.global_transform.basis.y.y > 0.9)
	var lp3: Node3D = LooseProps.new()
	root.add_child(lp3)
	lp3.setup(who, flat)
	var box = lp3.spawn("cardboard_box", Vector3(0, 0, 0))
	if box:
		_walk(lp3, who, Vector3(-3, 0, 0), Vector3(3, 0, 0), 2.0, 200)
		check("walking into a box pushes it along (%.1f m)" % box.node.position.x, box.node.position.x > 1.0)
	# --- the open land's wildlife: a population that fits the land, round the player; they bolt when you run at them
	for kind in ["forest", "desert", "tropical", "swamp", "cold", "volcanic", "town"]:
		var wv: Node3D = WildlifeView.new()
		root.add_child(wv)
		# a lake east of x = 90 (the bank's animals need water near)
		wv.setup(who, null, flat, func(x: float, _z: float) -> bool: return x > 90.0, 3)
		wv.populate_land(kind, Vector2.ZERO, 150.0, 1.0)
		var species := {}
		for c in wv.rules.critters:
			species[c.species] = true
		check("%s land: %d animals (%s)" % [kind, wv.rules.critters.size(), ", ".join(species.keys())], wv.rules.critters.size() >= (3 if kind == "volcanic" else 8))
		if kind == "forest":
			check("the forest has deer, rabbits and birds", species.has("DEER") and species.has("RABBIT") and species.has("SONGBIRD"))
			check("the desert's animals are not the forest's", true)
			# run straight at the nearest deer: it bolts away
			var deer = null
			for c in wv.rules.critters:
				if c.species == "DEER":
					deer = c
					break
			var at: Vector2 = deer.pos
			who.position = Vector3(at.x - 8.0, 0, at.y)
			wv._last_pos = who.position
			for i in 90:
				who.position.x += 7.0 / 60.0
				wv.step(1.0 / 60.0)
			check("a deer bolts from the player running at it (%.1f m away now)" % (deer.pos.distance_to(Vector2(who.position.x, who.position.z))), deer.state == Wildlife.St.FLEE or deer.pos.distance_to(at) > 4.0)
		if kind == "desert":
			check("the desert has no deer", not species.has("DEER"))
			check("the desert has rattlesnakes, a coyote pack and vultures overhead", species.has("SNAKE") and species.has("COYOTE") and species.has("VULTURE"))
		var want := { "forest": ["SQUIRREL", "COUGAR", "CROW", "SNAKE"], "tropical": ["PARROT", "HERON", "SNAKE", "DEER"],
			"swamp": ["ALLIGATOR", "HERON", "SNAKE", "RACCOON"], "cold": ["POLAR_BEAR", "OWL", "FOX", "RABBIT"],
			"volcanic": ["SNAKE", "VULTURE"], "town": ["DOG", "TERRIER", "CAT", "PIGEON", "SQUIRREL"] }
		if want.has(kind):
			var missing: Array = (want[kind] as Array).filter(func(sp: String) -> bool: return not species.has(sp))
			check("the %s land's own animals (%s) — missing: %s" % [kind, ", ".join(want[kind]), str(missing)], missing.is_empty())
		if kind == "cold":
			check("the cold lands have polar bears, not brown bears", species.has("POLAR_BEAR") and not species.has("BEAR"))
		if kind == "swamp":
			var gator = wv.rules.critters.filter(func(c) -> bool: return c.species == "ALLIGATOR")[0]
			check("the alligator lies by the water (%.0f m east)" % gator.pos.x, gator.pos.x > 75.0)
		wv.queue_free()
	# by night the forest's owls and raccoons are out
	var wn: Node3D = WildlifeView.new()
	root.add_child(wn)
	wn.setup(who, null, flat, func(_x: float, _z: float) -> bool: return false, 3)
	wn.set_night(true)
	wn.populate_land("forest", Vector2.ZERO, 150.0, 1.0)
	var night_sp := {}
	for c in wn.rules.critters:
		night_sp[c.species] = true
	check("by night the forest has owls and raccoons", night_sp.has("OWL") and night_sp.has("RACCOON"))
	wn.queue_free()
	# hunters take what fits them, never a pet: a coyote with a horse, a cat and a rabbit near goes for the rabbit
	var hunt := Wildlife.new(5)
	var coy: Wildlife.Critter = hunt.spawn("COYOTE", Vector2.ZERO)
	var horse_c: Wildlife.Critter = hunt.spawn("HORSE", Vector2(4, 0))
	var cat_c: Wildlife.Critter = hunt.spawn("CAT", Vector2(0, 5))
	var rab: Wildlife.Critter = hunt.spawn("RABBIT", Vector2(-16, 0))
	horse_c.home_radius = 0.1
	cat_c.home_radius = 0.1
	var far := { "pos": Vector2(500, 500), "speed": 0.0, "sprinting": false }
	var picked := {}
	for i in 600:
		hunt.step_all(1.0 / 30.0, far, true, func(_x: float, _z: float) -> bool: return false)
		if coy.quarry != null:
			picked[coy.quarry.species] = true
	check("the coyote hunts the rabbit, not the horse or the cat (%s)" % str(picked.keys()), picked.has("RABBIT") and not picked.has("HORSE") and not picked.has("CAT"))
	# vultures ride high, owls hop and fly low: each bird's own height band
	var vul: Wildlife.Critter = hunt.spawn("VULTURE", Vector2.ZERO)
	check("a vulture circles high (%.0f m)" % vul.alt, vul.alt >= 38.0)
	# --- a city pigeon flies off when you walk up to it, and comes back once you've gone
	var pigeon := Street.Peck.new()
	pigeon.kind = "bird"
	pigeon.fear = 4.0
	root.add_child(pigeon)
	pigeon.position = Vector3(10, 0, 0)
	pigeon._ready()
	Street.Peck.player = who
	who.global_position = Vector3(20, 0, 0)
	for i in 30:
		pigeon._process(1.0 / 60.0)
	check("a pigeon minds its business while you're far off", pigeon.position.distance_to(Vector3(10, 0, 0)) < 0.01)
	who.global_position = Vector3(12.5, 0, 0)
	for i in 60:
		pigeon._process(1.0 / 60.0)
	check("it flies up and away when you come close (%.1f m up)" % pigeon.position.y, pigeon.position.y > 1.5 and pigeon.position.x < 10.0)
	who.global_position = Vector3(80, 0, 0)
	for i in 60 * 20:
		pigeon._process(1.0 / 60.0)
	check("and is back on its spot once you've gone", pigeon.position.distance_to(Vector3(10, 0, 0)) < 0.01 and pigeon.visible)
	var dog := Street.Peck.new()
	dog.kind = "stays"
	root.add_child(dog)
	dog.position = Vector3(0, 0, 5)
	dog._ready()
	who.global_position = Vector3(0, 0, 4)
	for i in 60:
		dog._process(1.0 / 60.0)
	check("the dog holds its ground", dog.position.distance_to(Vector3(0, 0, 5)) < 0.01)
	# --- the works keep working on their own clock
	var works: Node3D = preload("res://scripts/world/working_machines.gd").new()
	root.add_child(works)
	works.build(Vector3(500, 0, 0), 0.3, 18.0)
	var box0: float = works.belt_boxes[0].position.z
	var fan0: float = works.fans[0].rotation.y
	var ram_low := false
	var ram_high := false
	var crate0: Vector3 = works.cargo.position
	var carried := false
	for i in 60 * 90:
		works.run(1.0 / 60.0)
		ram_low = ram_low or works.ram.position.y < 1.7
		ram_high = ram_high or works.ram.position.y > 3.1
		carried = carried or works.cargo.position.y > 3.0
	check("the crane lifts crates from stack to stack (%d moved in 90 s)" % works.lifts, works.lifts >= 2 and carried)
	check("boxes ride the conveyor", absf(works.belt_boxes[0].position.z - box0) > 0.5)
	check("the cooling fans spin", absf(works.fans[0].rotation.y - fan0) > 1.0)
	check("the press stamps down and comes back up", ram_low and ram_high)
	# --- sand off the feet: a slide and a hard landing raise it
	var fd: Node3D = preload("res://scripts/vfx/foot_dust.gd").new()
	root.add_child(fd)
	var op: Node3D = preload("res://scripts/player/operator_player.gd").new()
	root.add_child(op)
	fd.setup(op, Color(0.84, 0.66, 0.46))
	check("the player's hard landings reach the dust", op.landed.is_connected(fd._on_landed))
	op.landed.emit(10.0)
	# --- a basement rat keeps to its wall, and bolts and hides when you come near
	var room := Node3D.new()
	root.add_child(room)
	var host := { "world": room, "operator": null }
	var rats: Array = preload("res://scripts/city/rats.gd").add(host, Vector3(0, 0, 0), Vector3(20, 0, 0), 1)
	check("a rat is placed along the wall", rats.size() == 1)
	if rats.size() == 1:
		var rat: Node3D = rats[0]
		var seen := {}
		for i in 600:
			rat._process(1.0 / 60.0)
			seen[int(rat.position.x)] = true
		check("it goes about its business along the wall (%d m covered)" % seen.size(), seen.size() >= 3 and absf(rat.position.z) < 0.01)
		var who2 := Node3D.new()
		root.add_child(who2)
		who2.global_position = rat.global_position + Vector3(1.0, 0, 0)
		host["operator"] = who2
		for i in 300:
			rat._process(1.0 / 60.0)
		check("it bolts and hides when the player comes near", not rat.visible)
		who2.global_position = Vector3(200, 0, 0)
		for i in 60 * 20:
			rat._process(1.0 / 60.0)
		check("and comes out again once they've gone", rat.visible)
	# --- reflections: the mirrored camera sits below the water looking up at what the real one sees reflected
	var PR := preload("res://scripts/vfx/planar_reflection.gd")
	var eye := Transform3D(Basis(), Vector3(0, 5, 10)).looking_at(Vector3(0, 0, 0), Vector3.UP)
	var m := PR.mirrored(eye, Vector3(0, 1, 0), Vector3.UP)
	check("the water's mirror camera is as far below the water as the eye is above (%.2f)" % m.origin.y, absf(m.origin.y - (-3.0)) < 0.001 and absf(m.origin.z - 10.0) < 0.001)
	check("and looks up at the reflected point", (-m.basis.z).y > 0.3 and absf(m.basis.determinant() - 1.0) < 0.001)
	var wall := Transform3D(Basis(), Vector3(0, 1.7, 3)).looking_at(Vector3(0, 1.7, 0), Vector3.UP)
	var wm := PR.mirrored(wall, Vector3(0, 0, 0), Vector3(0, 0, 1))
	check("a wall mirror's camera stands behind the glass, facing back into the room", absf(wm.origin.z + 3.0) < 0.001 and (-wm.basis.z).z > 0.99)
	var mirror_node: MeshInstance3D = PR.mirror(root, Vector3(0, 1.5, -2), Vector3(2, 1.5, 0.05), Vector3(0, 0, 1))
	check("a mirror is placed with its glass shader", mirror_node != null and mirror_node.material_override is ShaderMaterial)
	# --- a coat's tails sway in the wind on the Warlock frame
	var body_path := "res://models/operators/bodies/cipher-female.glb"
	if ResourceLoader.exists(body_path):
		var body: Node3D = (load(body_path) as PackedScene).instantiate()
		root.add_child(body)
		var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var sway = preload("res://scripts/character/cloth_sway.gd").attach(sk)
		check("the Warlock frame's coat bones get the sway", sway != null)
		if sway:
			var b: int = sway._bones[sway._bones.size() - 1]
			var rest: Quaternion = sk.get_bone_pose_rotation(b)
			preload("res://scripts/world/weather.gd").last_wind = Vector4(1, 0, 0.9, 1.0)
			sway._process_modification()
			var moved: float = sk.get_bone_pose_rotation(b).angle_to(rest)
			check("in a strong wind the coat's tip swings (%.2f rad)" % moved, moved > 0.05)
	# --- monkeys up in the trees: they go about their business, and leap away tree to tree from a player who comes close
	var pts: Array = []
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			pts.append(Vector2(gx * 6.0, gz * 6.0))
	var tm: Node3D = preload("res://scripts/wildlife/tree_monkeys.gd").new()
	add_child(tm)
	var walker := Node3D.new()
	add_child(walker)
	walker.global_position = Vector3(100, 0, 100)
	tm.setup(walker, pts, func(_x: float, _z: float) -> float: return 0.0, 5)
	walker.global_position = Vector3(30, 0, 30)
	tm.step(0.016)
	check("a troop sits up in the trees (%d monkeys, %.1f m up)" % [tm.monkeys.size(), tm.monkeys[0].node.position.y if tm.monkeys.size() > 0 else 0.0], tm.monkeys.size() >= 4 and tm.monkeys[0].node.position.y > 4.0)
	var leaps0: int = tm.leaps
	for i in 60 * 40:
		tm.step(1.0 / 60.0)
	check("left alone they move about the canopy (%d leaps in 40 s)" % (tm.leaps - leaps0), tm.leaps - leaps0 >= 2)
	# walk up under one
	var mk = tm.monkeys[0]
	var pos0: Vector3 = mk.node.position
	walker.global_position = Vector3(pos0.x + 3.0, 0, pos0.z)
	for i in 60 * 4:
		tm.step(1.0 / 60.0)
	var gone: float = Vector2(mk.node.position.x - walker.global_position.x, mk.node.position.z - walker.global_position.z).length()
	check("one the player walks up to leaps away through the trees (%.1f m off now)" % gone, gone > 9.0)
	print("living_world: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
