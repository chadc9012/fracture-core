extends Node
## NOVA shells (gear/nova_shells.gd; owner Jan 1, from Destiny's inventory: "looks for NOVA, each with a small perk"):
## the shells open with your level; each one's perk does its work — more ciphers, more Nex for dismantling, clues from
## further, RIDE sooner; the menu's FLAIR row moves through the ones you have; NOVA wears it in the story's scenes.
##   godot --headless --path godot-world-fracture res://tests/gear/nova_shells.tscn
const Shells := preload("res://scripts/gear/nova_shells.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const Progression := preload("res://scripts/progress/progression.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	ok(Shells.SHELLS.size() == 5, "five shells")
	var p := { "level": 1 }
	ok(Shells.owned(p) == ["standard"], "at level 1: the Standard Interface only")
	ok(Shells.equip(p, "cipherglass").contains("level 5"), "Cipherglass opens at level 5")
	p.level = 20
	ok(Shells.owned(p).size() == 5, "at level 20: all five")
	# each perk
	var d := { "next_id": 1, "engrams": [] }
	Shells.equip(p, "standard")
	ok(Gear.roll_drop(d, "enemy", 0.2, 150, 1).is_empty(), "a roll of 0.2 on a plain foe drops nothing (18%)")
	Shells.equip(p, "cipherglass")
	ok(not Gear.roll_drop(d, "enemy", 0.2, 150, 1).is_empty(), "with Cipherglass the same roll drops a cipher (22.5%)")
	Shells.equip(p, "salvage")
	ok(Gear.dismantle_bonus == 1.25 and Gear.drop_bonus == 1.0, "Salvage Lattice: dismantling pays a quarter more, the drop chance back to plain")
	Shells.equip(p, "seeker")
	ok(Encounters.sense_mult == 1.5, "Seeker's Lantern: clues sensed from 50% further")
	Shells.equip(p, "wayfinder")
	ok(Shells.perk(p) == "wayfinder" and Encounters.sense_mult == 1.0, "Wayfinder Prism on (and the Lantern's reach back)")
	Shells.equip(p, "standard")
	ok(Gear.drop_bonus == 1.0 and Gear.dismantle_bonus == 1.0 and Encounters.sense_mult == 1.0, "the Standard Interface: no perk")
	# the menu: the row, and a tap moves through what you have
	var saved := Gear.profile_load()
	var prof := saved.duplicate(true)
	prof.level = 12
	prof.xp = 999999
	prof.nova_shell = "standard"
	Gear.profile_save(prof)
	await _frames(1)
	var cm = load("res://scripts/front/character_menu.gd").new()
	add_child(cm)
	await _frames(2)
	cm.show_tab("INVENTORY")
	await _frames(1)
	var row: Button = cm.find_child("FlairShell", true, false)
	ok(row != null and row.text.begins_with("NOVA SHELL   Standard Interface"), "FLAIR → NOVA SHELL (%s)" % (row.text if row else "-"))
	if row:
		row.pressed.emit()
		await _frames(1)
	var now := String(Gear.profile_load().get("nova_shell", ""))
	ok(now != "standard" and Shells.owned(Gear.profile_load()).has(now), "a tap: the next shell you have, saved (%s)" % now)
	cm.queue_free()
	# NOVA in a scene wears it: an orb for Cipherglass
	var pr := Gear.profile_load()
	Shells.equip(pr, "cipherglass")
	Gear.profile_save(pr)
	var st = load("res://scripts/mission/stage.gd").new()
	add_child(st)
	var root := Node3D.new()
	add_child(root)
	var op := Node3D.new()
	root.add_child(op)
	st._root = root
	st.operator = op
	st.right = Vector3.RIGHT
	st.fwd = Vector3.FORWARD
	st._make_nova()
	var nova: Node3D = st._nova
	ok(nova != null and nova.get_node_or_null("NovaOrb") != null, "NOVA wears the Cipherglass orb in the story's scenes")
	var lights := nova.find_children("*", "OmniLight3D", true, false) if nova else []
	ok(lights.size() >= 1 and (lights[0] as OmniLight3D).light_color.is_equal_approx(Shells.shell_def("cipherglass").color), "in its violet")
	Shells.apply({ "level": 1 })
	Gear.profile_save(saved)
	print("nova shells: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
