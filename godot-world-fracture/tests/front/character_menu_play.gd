extends Node
## The character menu (front/character_menu.gd): opened from the on-foot controls it pauses the game, shows all four
## tabs, equips a weapon from the bag, restyles the hair and puts on owned clothes; closed, the game runs again, the saves
## hold the changes, a view's own gear copy is refreshed in place, the gun in hand is the new one and the body wears the
## new hair. OUT=dir/prefix also saves a picture of each tab (run under xvfb with a renderer).
##   godot --headless --path godot-world-fracture res://tests/front/character_menu_play.tscn
const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Controls := preload("res://scripts/player/touch_controls.gd")
const Menu := preload("res://scripts/front/character_menu.gd")
const FILES := ["user://inventory.json", "user://profile.json", "user://character.json"]

var ok := true
var gear: Dictionary = {}       # a view's own copy, as street_slice / arrival_view hold it

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	var kept := {}
	for f in FILES:
		kept[f] = FileAccess.get_file_as_string(f) if FileAccess.file_exists(f) else null
	# a bag with two primaries
	var g := Gear.fresh()
	var n := 0
	while Gear.in_slot(g, "primary").size() < 2 and n < 400:
		Gear.roll_drop(g, "elite", randf(), 120.0, n)
		n += 1
	Gear.save(g)
	Store.save_look(Store.clean({ "frame": "nyx", "body": "female", "face": "f-nyx" }, true))
	gear = Gear.load_save()
	# the scene: a body with the camera, guns from the gear, the controls
	var world := Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var op: Node3D = Player.new()
	op.civilian = true
	world.add_child(op)
	op.build()
	op.attach_camera(cam)
	var gp: Node3D = Gunplay.new()
	world.add_child(gp)
	gp.setup(op, [] as Array[AABB])
	gp.set_loadout(Gear.loadout(gear))
	var controls: Control = Controls.new()
	add_child(controls)
	await get_tree().process_frame
	check("the controls carry the GEAR button", controls.character_button != null)
	controls.open_character()
	await get_tree().process_frame
	var m: Node = get_tree().root.get_node_or_null("CharacterMenu")
	check("GEAR opens the character menu", m != null)
	if m == null:
		_done(kept)
		return
	check("offline it pauses the game", get_tree().paused)
	check("out of uniform, the preview is too (%s)" % m.civ, m.civ)
	for t in Menu.TABS:
		m.show_tab(t)
		await get_tree().process_frame
		check("%s lists something (%d rows)" % [t, m._list.get_child_count()], m._list.get_child_count() > 0)
		if OS.has_environment("OUT"):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), t.to_lower()])
	# equip the primary that isn't worn
	m.show_tab("GEAR")
	m.slot = "primary"
	var other := ""
	for it: Dictionary in Gear.in_slot(m.gear, "primary"):
		if it.id != m.gear.equipped.get("primary", ""):
			other = String(it.id)
	Gear.equip(m.gear, other)
	m._gear_saved()
	var name_of := String(Gear.worn(m.gear, "primary").get("name", ""))
	# a new hair and a pair of glasses
	var hairs: Array = Catalog.hair_for("female").map(func(h: Dictionary) -> String: return String(h.id))
	var new_hair := String(hairs[3]) if String(m.look.hair) != String(hairs[3]) else String(hairs[4])
	m.look.hair = new_hair
	m._look_saved()
	var glasses := ""
	for it: Dictionary in preload("res://scripts/character/wardrobe.gd").ITEMS:
		if it.kind == "eyes" and int(it.price) == 0:
			glasses = String(it.id)
	if glasses != "":
		m.look.eyes = glasses
		m._look_saved()
	check("the menu shows the new hair on its operator", String(m._model.rig.look.hair) == new_hair)
	m.close_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	check("closed, the game runs again", not get_tree().paused)
	check("the gear save holds the new primary", String(Gear.load_save().equipped.get("primary", "")) == other)
	check("the view's own gear copy was refreshed in place", String(gear.equipped.get("primary", "")) == other)
	check("the gun in hand is the new one (%s)" % gp.gun().label, String(gp.gun().label) == name_of)
	check("the look save holds the new hair", String(Store.load_look().hair) == new_hair)
	check("the body in the view wears it", String(op.rig.look.hair) == new_hair)
	if glasses != "":
		check("and the glasses (%s)" % op.rig.look.get("accessory", ""), String(op.rig.look.get("accessory", "")) == glasses)
	check("the body is still the player's (in the group, camera kept)", op.is_in_group("operator_body") and op.cam == cam)
	_done(kept)

func _done(kept: Dictionary) -> void:
	for f in FILES:
		if kept[f] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var fw := FileAccess.open(f, FileAccess.WRITE)
			fw.store_string(String(kept[f]))
	print("character menu play: ", ok)
	get_tree().quit(0 if ok else 1)
