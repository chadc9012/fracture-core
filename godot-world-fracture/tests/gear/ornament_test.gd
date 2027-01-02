extends SceneTree
## Weapon ornaments (owner, Jan 1 22:02 "start"): a look per kind of gun, bought once with Nex, worn by any gun of the
## kind; the gun shows the ornament's model and, in the hand, its finish and glow.
const Gear = preload("res://scripts/gear/gear_store.gd")
const CS = preload("res://scripts/gear/colour_sets.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _init() -> void:
	var all: Array = Gear.data().get("ornaments", [])
	var missing: Array = all.filter(func(o): return not ResourceLoader.exists("res://models/weapons/" + String(o.model)))
	ok(all.size() >= 20 and missing.is_empty(), "twenty ornaments, every model there (%d, missing %s)" % [all.size(), missing.map(func(o): return o.model)])
	var hc := { "id": "hc1", "name": "Brass Verdict", "cls": "handcannon", "frame": "SIDEARM", "slot": "primary", "rarity": "common", "power": 120 }
	var fits := Gear.ornaments_for(hc).map(func(o): return String(o.id))
	ok(fits.has("street-preacher") and not fits.has("longwatch"), "a hand cannon takes the sidearm looks, not a sniper's %s" % [fits])
	var p := { "nex": 700 }
	ok(Gear.buy_ornament(p, "plasma-jacket") != "" and int(p.nex) == 700, "1200 Nex is too much with 700")
	p.nex = 900
	ok(Gear.buy_ornament(p, "street-preacher") == "" and Gear.ornament_owned(p, "street-preacher") and int(p.nex) == 100, "bought: owned, 800 Nex spent (%d)" % int(p.nex))
	p.nex = 5000
	ok(Gear.buy_ornament(p, "street-preacher") == "" and int(p.nex) == 5000, "buying it again costs nothing")
	var d := Gear.fresh()
	(d.items as Array).append(hc)
	ok(Gear.set_ornament(d, "hc1", "longwatch") != "", "a sniper ornament won't go on a hand cannon")
	ok(Gear.set_ornament(d, "hc1", "street-preacher") == "" and Gear.model_for(hc) == "revolver.glb", "worn: the ornament's model")
	Gear.set_ornament(d, "hc1", "quiet-nine")
	ok(Gear.model_for(hc) == "pistol.glb", "Quiet Nine: the hand cannon wears the pistol body")
	Gear.equip(d, "hc1")
	var lo: Array = Gear.loadout(d)
	ok(lo.any(func(w): return String(w.get("orn", "")) == "quiet-nine"), "the loadout carries it to the gun")
	Gear.set_ornament(d, "hc1", "")
	ok(not hc.has("orn") and Gear.model_for(hc) == "revolver.glb", "taken off: back to its own look")
	# the finish and glow
	var gm: Node3D = (load("res://models/weapons/smg-plasma.glb") as PackedScene).instantiate()
	var o := Gear.ornament("plasma-jacket")
	CS.tint(gm, { "id": "orn:" + String(o.id), "main": o.main, "second": o.second, "metal": o.metal, "glow": o.glow })
	var glowing := false
	for mi in gm.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(i) as StandardMaterial3D
			if m and m.emission_enabled:
				glowing = true
	ok(glowing and String(gm.get_meta("colour_set")) == "orn:plasma-jacket", "Plasma Jacket's finish glows")
	gm.free()
	print("ornaments: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
