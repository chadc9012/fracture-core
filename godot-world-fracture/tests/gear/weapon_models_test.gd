extends SceneTree
## The worn-weapon models (data/weapon_models.json, gear_store.gd model_for): every file listed that is in
## models/weapons loads with a textured mesh at hand size (fit_weapon_glb.py: barrel down -Z, metres), the frames with
## a second model use it for some names, and Hollow Star Lens / exotic rifles take the relic rifle.
##   godot --headless --script res://tests/gear/weapon_models_test.gd

const Gear := preload("res://scripts/gear/gear_store.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const DIR := "res://models/weapons/"

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func _initialize() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/weapon_models.json"))
	var files := {}
	for list: Array in (d.frames as Dictionary).values():
		for f: String in list:
			files[f] = true
	files[String(d.exotic.file)] = true
	var have := 0
	for f: String in files:
		if not ResourceLoader.exists(DIR + f):
			print("not yet: ", f)
			continue
		have += 1
		var n: Node3D = (load(DIR + f) as PackedScene).instantiate()
		root.add_child(n)
		var meshes := n.find_children("*", "MeshInstance3D", true, false)
		check(not meshes.is_empty(), f + " has a mesh")
		var box: AABB = Gunplay._model_box(n)
		for mi: MeshInstance3D in meshes:
			var mat := mi.get_active_material(0) as BaseMaterial3D
			check(mat != null and mat.albedo_texture != null, f + " is textured")
		var length := box.size.z
		check(length > 0.2 and length < 3.0, f + " length %.2f m" % length)
		check(box.size.z >= box.size.x and box.size.z >= box.size.y, f + " lies along its barrel")
		n.free()
	check(have >= 12, "at least twelve weapon models (%d)" % have)
	for f in ["shotgun-combat.glb", "smg-plasma.glb", "relic-rifle.glb"]:
		check(ResourceLoader.exists(DIR + f), f + " installed")
	# the second model of a frame is worn by some names
	var seen := {}
	for i in 40:
		seen[Gear.model_for({ "name": "Test Shotgun %d" % i, "frame": "SHOTGUN", "slot": "primary", "rarity": "rare" })] = true
	check(seen.has("shotgun-combat.glb") and seen.has("shotgun.glb"), "shotguns use both models " + str(seen.keys()))
	check(Gear.model_for({ "name": "Hollow Star Lens", "frame": "SNIPER", "slot": "primary" }) == "relic-rifle.glb", "Hollow Star Lens is the relic rifle")
	# every melee weapon shows its own class's blade, exotics too (never the relic rifle)
	for w in Gear.data().weapons:
		if str(w.slot) == "melee":
			var mf := Gear.model_for(w)
			var want := { "sword": "sword.glb", "greatsword": "sword.glb", "katana": "katana.glb", "dagger": "katana.glb", "axe": "axe.glb", "warhammer": "axe.glb", "polearm": "spear.glb" }
			if want.has(str(w.cls)):
				check(mf == want[str(w.cls)], "%s (%s) shows %s, not %s" % [w.name, w.cls, want[str(w.cls)], mf])
	print("Weapon models test: ", fails == 0, " (", have, " models, ", fails, " fails)")
	quit(0 if fails == 0 else 1)
