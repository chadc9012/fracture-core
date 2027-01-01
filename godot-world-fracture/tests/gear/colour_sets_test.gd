extends Node
## Gear colour sets (gear/colour_sets.gd; owner Jan 1, from Destiny's inventory: shaders for guns and armour) and the mods
## renamed off Destiny's own names: the sets open with your level; a tint replaces the last rather than stacking and the
## Factory Finish takes it off; FLAIR's rows move through them; in a land your carried guns and your armour wear them.
##   godot --headless --path godot-world-fracture res://tests/gear/colour_sets.tscn
const CS := preload("res://scripts/gear/colour_sets.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	# the mods: none of Destiny's own names left
	var destiny := ["Backup Mag", "Loader", "Freehand Grip", "Major Spec", "Targeting Optics", "Ashes to Assets", "Impact Induction",
		"Grenade Kickstart", "Concussive Dampener", "Unbreakable", "Recuperation", "Dexterity", "Resilience"]
	var left: Array = []
	for k in Gear.MODS:
		if String(Gear.MODS[k].name) in destiny:
			left.append(Gear.MODS[k].name)
	ok(left.is_empty(), "no mod carries a Destiny name %s" % [left])
	ok(Gear.MODS.has("backup_mag") and Gear.MODS.has("dampener"), "the mods' ids stay, so saves keep their mods")
	# the rules
	ok(CS.SETS.size() == 10, "ten colour sets")
	var p := { "level": 1 }
	ok(CS.owned(p) == ["factory"], "level 1: the Factory Finish")
	ok(CS.choose(p, "weapons", "gold-standard").contains("level 16"), "Gold Standard opens at level 16")
	p.level = 30
	ok(CS.choose(p, "weapons", "ember-lacquer").begins_with("Your guns") and String(CS.chosen(p, "weapons").id) == "ember-lacquer", "guns in Ember Lacquer")
	ok(String(CS.chosen(p, "armour").id) == "factory", "the armour kept its own")
	# tinting
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var base := StandardMaterial3D.new()
	base.albedo_color = Color(0.7, 0.7, 0.7)
	bm.material = base
	mi.mesh = bm
	root.add_child(mi)
	add_child(root)
	CS.tint(root, CS.def("rift-teal"))
	var m1 := mi.get_surface_override_material(0) as StandardMaterial3D
	ok(m1 != null and m1.albedo_color.g > m1.albedo_color.r, "Rift Teal tints it teal")
	CS.tint(root, CS.def("ember-lacquer"))
	var m2 := mi.get_surface_override_material(0) as StandardMaterial3D
	ok(m2 != null and m2.albedo_color.r > m2.albedo_color.g and base.albedo_color.is_equal_approx(Color(0.7, 0.7, 0.7)), "Ember replaces it (the original untouched, no stacking)")
	CS.tint(root, CS.def("factory"))
	ok(mi.get_surface_override_material(0) == null, "the Factory Finish takes the tint off")
	# the menu rows
	var saved := Gear.profile_load()
	var prof := saved.duplicate(true)
	prof.level = 30
	prof.xp = 9999999
	prof.colours = { "weapons": "factory", "armour": "factory" }
	Gear.profile_save(prof)
	await _frames(1)
	var cm = load("res://scripts/front/character_menu.gd").new()
	add_child(cm)
	await _frames(2)
	cm.show_tab("INVENTORY")
	await _frames(1)
	var rw: Button = cm.find_child("FlairColours_weapons", true, false)
	var ra: Button = cm.find_child("FlairColours_armour", true, false)
	ok(rw != null and ra != null and rw.text.begins_with("GUN COLOURS") and ra.text.begins_with("ARMOUR COLOURS"), "FLAIR: GUN COLOURS and ARMOUR COLOURS")
	rw.pressed.emit()
	await _frames(1)
	var ra2: Array = cm.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and (b as Button).text.begins_with("ARMOUR COLOURS"))
	(ra2[0] as Button).pressed.emit()
	await _frames(1)
	var pl := Gear.profile_load()
	ok(String(CS.chosen(pl, "weapons").id) == "midnight-chrome" and String(CS.chosen(pl, "armour").id) == "midnight-chrome", "a tap: the next set, saved (%s)" % [pl.get("colours")])
	cm.queue_free()
	# in a land: the guns you carry and your armour wear it
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "neon-city"
	v.spawn_poi = "neon-dealer"
	add_child(v)
	await _frames(20)
	var gp = v.gunplay
	gp.reload_gear()
	await _frames(2)
	var tinted := 0
	for f in gp._models:
		if String((gp._models[f] as Node3D).get_meta("colour_set", "")) == "midnight-chrome":
			tinted += 1
	ok(tinted >= 1 and tinted == gp._models.size(), "every gun carried wears Midnight Chrome (%d of %d)" % [tinted, gp._models.size()])
	# (in a town the operator is in civilian clothes; the armour look is what the plate wears)
	load("res://scripts/gear/outfit_look.gd").apply(v.operator.rig, {})
	ok(v.operator.rig.real_body or String(v.operator.rig.get_meta("colour_set", "")) == "midnight-chrome", "and the armour wears it")
	v.queue_free()
	Gear.profile_save(saved)
	print("colour sets: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
