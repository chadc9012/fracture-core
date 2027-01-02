extends SceneTree
## Destiny-style modular armour (owner, Jan 2 10:30: "Make the armor editable and character like destiny"): every armour
## slot shows its own look (armour_parts.gd) — the inventory's per-slot appearance first, then the worn piece's set, then
## the base body's; the Meshy armour bodies cut into slot regions by bone; a mixed body built on one skeleton with a
## piece from each set and a helmet over the face (hidden again with SHOW HELMET off).
##   godot --headless --script res://tests/character/armour_parts_test.gd
## With SHOT=<dir> (a display, opengl3) it also saves a front and a back view of a mixed set.

const Rig := preload("res://scripts/character/character_rig.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Parts := preload("res://scripts/character/armour_parts.gd")

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func _initialize() -> void:
	# regions by bone
	check(Parts.region_of("mixamorig:LeftForeArm") == "arms", "forearm is a gauntlet")
	check(Parts.region_of("mixamorig_RightHandIndex2") == "arms", "fingers are gauntlets")
	check(Parts.region_of("mixamorig:LeftArm") == "chest", "upper arm is the chest piece")
	check(Parts.region_of("mixamorig:LeftShoulder") == "chest", "collarbone is the chest piece")
	check(Parts.region_of("mixamorig:Hips") == "chest", "the waist stays with the chest")
	check(Parts.region_of("mixamorig:RightToeBase") == "legs", "toes are the legs")
	check(Parts.region_of("mixamorig:Spine2") == "chest", "spine is the chest")
	check(Parts.region_of("mixamorig:Head") == "head", "head is the helmet")

	# the look of each slot
	var gear := { "items": [
			{ "id": "c1", "slot": "chest", "set": "frostveil-knight" },
			{ "id": "l1", "slot": "legs", "set": "ironwatch" },          # a set with no body: falls back
			{ "id": "h1", "slot": "helmet", "set": "ghost-recon" } ],
		"equipped": { "chest": "c1", "legs": "l1", "helmet": "h1" },
		"transmog": { "gauntlets": "neon-ghost" } }
	var lk := Parts.looks(gear, "male")
	check(lk.chest == "frostveil-knight", "chest shows the worn piece's set")
	check(lk.gauntlets == "neon-ghost", "gauntlets show the chosen appearance")
	check(lk.legs == "frostveil-knight", "legs of a set with no body take the base body's")
	check(lk.helmet == "ghost-recon", "helmet shows the worn helmet's set")
	gear.transmog.legs = "desert-viper"
	gear.transmog.chest = "ironwatch"                                  # no piece: ignored
	lk = Parts.looks(gear, "male")
	check(lk.legs == "desert-viper" and lk.chest == "frostveil-knight", "appearance overrides only where the set has the piece")
	check(Parts.base_set(lk) == "frostveil-knight", "the base is the chest's set")
	var plan := Parts.plan(lk)
	check(plan.size() == 3 and (plan["frostveil-knight"] as Array) == ["chest"], "three sets, the base gives the chest")
	gear.helmet_off = true
	check(Parts.looks(gear, "male").helmet == "", "SHOW HELMET off hides it")
	gear.erase("helmet_off")
	check(Parts.sets_for("gauntlets", "male").size() >= 15, "every body set offers gauntlets")
	check(Parts.sets_for("helmet", "female").size() >= 10, "helmets on offer")
	check(Parts.sets_for("classItem", "male").is_empty(), "no class item appearance yet")

	# cutting a body into its regions
	var ps: PackedScene = load(Catalog.armour_body("frostveil-knight", "male"))
	var root_n: Node = ps.instantiate()
	var sk: Skeleton3D = root_n.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = root_n.find_children("*", "MeshInstance3D", true, false)[0]
	var whole := Parts.tri_count(mi.mesh)
	var total := 0
	for r in ["arms", "chest", "legs", "head"]:
		var n := Parts.tri_count(Parts.cut(mi.mesh, mi.skin, sk, [r]))
		if r != "head":
			check(n > whole / 20, "the %s region has triangles (%d of %d)" % [r, n, whole])
		total += n
	check(absi(total - whole) <= whole / 50, "the regions add back up to the body (%d vs %d)" % [total, whole])
	root_n.free()

	# a mixed body on one skeleton
	for body: String in ["male", "female"]:
		var look := Store.default_look()
		look.merge({ "body": body, "civ": false, "hero": false, "armour_set": "frostveil-knight",
			"armour_parts": { "chest": "frostveil-knight", "gauntlets": "neon-ghost", "legs": "desert-viper", "helmet": "ghost-recon" } }, true)
		look.head = Catalog.default_head(String(look.frame), body)
		var r := Rig.new()
		root.add_child(r)
		r.build(look)
		check(r.real_body, body + ": a real armour body")
		check(r.armour_pieces.size() == 3, body + ": gauntlets, legs and helmet pieces added (%d)" % r.armour_pieces.size())
		var on_sk := true
		for p: MeshInstance3D in r.armour_pieces:
			if String(p.name).begins_with("Helmet_"):
				on_sk = on_sk and p.get_parent() is BoneAttachment3D and p.get_aabb().size.y * p.transform.basis.get_scale().y < 0.7
			else:
				on_sk = on_sk and p.get_node_or_null(p.skeleton) == r.skeleton and p.skin != null
		var desc: Array = []
		for p: MeshInstance3D in r.armour_pieces:
			desc.append("%s %s %s" % [p.name, p.get_parent().get_class(), str(p.get_aabb().size)])
		check(on_sk, body + ": every piece bound to the body's skeleton " + str(desc))
		check(r.helmet_on and r.head_mesh != null and not r.head_mesh.visible, body + ": the helmet covers the face")
		if OS.get_environment("SHOT") != "":
			await _shots(r, body)
		r.free()
		look.armour_parts.helmet = ""
		var r2 := Rig.new()
		root.add_child(r2)
		r2.build(look)
		check(not r2.helmet_on and r2.head_mesh.visible and r2.armour_pieces.size() == 2, body + ": no helmet, the face shows")
		r2.free()
	if OS.get_environment("HELMETS") != "":
		await _helmet_gallery()
	print("armour_parts_test: %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)

func _shots(r: Node3D, body: String) -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.53, 0.58)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.35, 0.35, 0.37)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	for v in [["front", Vector3(0, 1.0, 2.6), Vector3(0, 0.9, 0)], ["back", Vector3(0, 1.0, -2.6), Vector3(0, 0.9, 0)],
			["face", Vector3(0.35, 1.6, 0.9), Vector3(0, 1.5, 0)]]:
		cam.look_at_from_position(v[1], v[2])
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/mix_%s_%s.png" % [OS.get_environment("SHOT"), body, v[0]])
	cam.free()
	sun.free()
	env.free()

## every helmet on the same body, a close shot each (HELMETS=1 SHOT=<dir>)
func _helmet_gallery() -> void:
	var done := {}
	var trial: Array = OS.get_environment("HELMETS").split(",") if OS.get_environment("HELMETS").contains(",") else []
	var pool: Dictionary = Parts.HELMETS
	if not trial.is_empty():
		pool = {}
		for t in trial:
			pool["ghost-recon|" + t] = t
	for key: String in pool:
		var donor := String(pool[key])
		var set_id := key.get_slice("|", 0)
		if done.has(donor):
			continue
		done[donor] = true
		var look := Store.default_look()
		look.merge({ "body": "male", "civ": false, "hero": false, "armour_set": "neon-tactical",
			"armour_parts": { "chest": "neon-tactical", "gauntlets": "neon-tactical", "legs": "neon-tactical", "helmet": "" if not trial.is_empty() else set_id } }, true)
		look.head = Catalog.default_head(String(look.frame), "male")
		var r := Rig.new()
		root.add_child(r)
		r.build(look)
		if trial.is_empty():
			check(r.helmet_on, "helmet from " + donor)
		else:
			r.helmet_on = r._add_helmet(Catalog.model_path(donor))
			if r.head_mesh:
				r.head_mesh.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, 35, 0)
		root.add_child(sun)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.5, 0.53, 0.58)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.35, 0.35, 0.37)
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		root.add_child(env)
		cam.fov = 35
		cam.look_at_from_position(Vector3(0.35, 1.62, 0.95), Vector3(0, 1.5, 0))
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/helmet_%s.png" % [OS.get_environment("SHOT"), donor])
		for n in [cam, sun, env, r]:
			n.free()
