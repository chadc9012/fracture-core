extends Node
## GTA's interaction menu (front/quick_menu.gd) and the pockets (gear/pockets.gd): a burrito and a plate patch bought TO
## GO ride in the pockets (paid, stock taken, no buff yet); holding GEAR opens the menu without pausing (the release
## doesn't open the character menu too); eating the burrito gives hull back and its buff, the plate fills the shield;
## a saved outfit goes on from it. OUT=prefix saves a picture of the inventory page.
##   godot --headless --path godot-world-fracture res://tests/front/quick_menu_play.tscn
const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Pockets := preload("res://scripts/gear/pockets.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Controls := preload("res://scripts/player/touch_controls.gd")
const Wardrobe := preload("res://scripts/character/wardrobe.gd")
const FILES := ["user://inventory.json", "user://profile.json", "user://character.json", "user://npcs.json"]

var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	var kept := {}
	for f in FILES:
		kept[f] = FileAccess.get_file_as_string(f) if FileAccess.file_exists(f) else null
	var now := int(Time.get_unix_time_from_system())
	var today := Time.get_date_string_from_system()
	# the pockets' rules
	var prof := { "nex": 500, "xp": 0 }
	var state: Dictionary = preload("res://scripts/npc/memory.gd").blank()
	var r := Pockets.to_go(state, "rosa", "burrito", today, prof, now)
	check("a burrito TO GO: paid (%d Nex left)" % int(prof.nex), bool(r.ok) and int(prof.nex) < 500)
	check("and in the pocket, not eaten yet", Pockets.count(prof, "burrito") == 1 and not (prof.get("buffs", {}) as Dictionary).has("fed"))
	var left_after := Merchants.left(state, "rosa", "burrito", today)
	check("it came off the counter's stock (%d left)" % left_after, left_after == 4)
	r = Pockets.to_go(state, "marcus", "patch-kit", today, prof, now)
	check("a plate patch TO GO", bool(r.ok) and Pockets.count(prof, "patch-kit") == 1)
	check("the pockets list snacks before armour", Pockets.list(prof).map(func(x: Dictionary) -> String: return String(x.kind)) == ["snack", "armour"])
	Gear.profile_save(prof)
	# a saved outfit to change into
	var look := Store.clean({ "frame": "nyx", "body": "female", "face": "f-nyx" }, true)
	var other := ""
	for it: Dictionary in Wardrobe.ITEMS:
		if it.kind == "outfit" and int(it.price) == 0 and String(it.id) != String(look.get("outfit", "")):
			other = String(it.id)
	look.saved_outfits = [{ "name": "Night out", "outfit": other, "hat": "none", "eyes": "none", "wear": [], "style": "" }]
	Store.save_look(look)
	# the scene: the body, guns, the roster with the hull
	var world := Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var op: Node3D = Player.new()
	op.civilian = true
	world.add_child(op)
	op.build(look)
	op.attach_camera(cam)
	var gp: Node3D = Gunplay.new()
	world.add_child(gp)
	gp.setup(op, [] as Array[AABB])
	gp.set_loadout(Gear.loadout(Gear.fresh()))
	var en: Node3D = Enemies.new()
	world.add_child(en)
	en.setup(op, gp)
	var controls: Control = Controls.new()
	add_child(controls)
	await get_tree().process_frame
	# hold GEAR
	controls._gear_down = Time.get_ticks_msec() - 1000
	controls._process(0.016)
	await get_tree().process_frame
	var qm: Node = get_tree().root.get_node_or_null("QuickMenu")
	check("holding GEAR opens the interaction menu", qm != null)
	check("and the game keeps running", not get_tree().paused)
	controls.open_character()
	await get_tree().process_frame
	check("letting go doesn't open the character menu as well", not get_tree().root.has_node("CharacterMenu"))
	if qm == null:
		_done(kept)
		return
	qm.show_page("inventory")
	await get_tree().process_frame
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "_inventory.png")
	en.hull = 40.0
	en.shield = 0.0
	qm.use("burrito")
	check("eating the burrito puts hull back (40 → %d)" % int(en.hull), is_equal_approx(en.hull, 75.0))
	var saved_prof := Gear.profile_load()
	check("and leaves you well fed", int((saved_prof.get("buffs", {}) as Dictionary).get("fed", 0)) > now)
	check("the pocket is empty of them", Pockets.count(saved_prof, "burrito") == 0)
	qm.use("patch-kit")
	check("the plate patch fills the shield (%d / %d)" % [int(en.shield), int(en.shield_max)], is_equal_approx(en.shield, en.shield_max))
	qm.show_page("effects")
	check("EFFECTS shows them running (%d rows)" % qm._list.get_child_count(), qm._list.get_child_count() >= 3)
	qm.wear(0)
	await get_tree().process_frame
	check("a saved outfit goes on from the menu (%s)" % op.rig.look.get("outfit", ""), String(op.rig.look.get("outfit", "")) == other)
	qm.close_menu()
	await get_tree().process_frame
	check("M opens it on a keyboard", controls.has_method("open_quick"))
	_done(kept)

func _done(kept: Dictionary) -> void:
	for f in FILES:
		if kept[f] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var fw := FileAccess.open(f, FileAccess.WRITE)
			fw.store_string(String(kept[f]))
	print("quick menu play: ", ok)
	get_tree().quit(0 if ok else 1)
