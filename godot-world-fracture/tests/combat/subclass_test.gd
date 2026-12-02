extends SceneTree
## Subclasses, aspects and fragments (combat/subclass.gd; owner, Dec 1: "make more like destiny" → Subclass screen, then
## "next" → Aspects & Fragments): the defaults, two aspects at a time, the fragment slots they open, the effects baked into
## the kit and folded into the feats, the fragments' armour-stat bonuses and costs, and each light keeping its own build.
##   godot --headless --path godot-world-fracture --script res://tests/combat/subclass_test.gd
const Sub := preload("res://scripts/combat/subclass.gd")
const Abilities := preload("res://scripts/combat/abilities.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var ok := true
func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _init() -> void:
	var kept: Variant = FileAccess.get_file_as_string(Sub.SAVE) if FileAccess.file_exists(Sub.SAVE) else null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sub.SAVE))
	var c := Sub.load_choice("goliath")
	check("goliath starts on Solar with Bulwark", c.id == "solar" and c.class_ability == "bulwark")
	check("with the light's first two aspects and no fragments (%s)" % str(c.aspects), c.aspects == ["everburn", "kindling"] and (c.fragments as Array).is_empty())
	check("three aspects and six fragments a light", Sub.aspects_of("void").size() == 3 and Sub.fragments_of("arc").size() == 6)
	check("Everburn + Kindling Fist open three slots", Sub.slots_for(c.aspects) == 3)
	# aspects: two at a time, the earlier one comes off
	check("Sunwell in", Sub.pick_aspect(c, "sunwell") == "" and c.aspects == ["kindling", "sunwell"])
	check("another light's aspect won't go in", Sub.pick_aspect(c, "veilwalk") != "")
	# fragments: as many as the slots
	for f in ["ember_resolve", "ember_char", "ember_walls"]:
		check("%s in" % f, Sub.toggle_fragment(c, f) == "")
	check("no fourth with three slots", Sub.toggle_fragment(c, "ember_ash") != "")
	check("tapping one takes it out", Sub.toggle_fragment(c, "ember_walls") == "" and "ember_walls" not in c.fragments)
	Sub.toggle_fragment(c, "ember_walls")
	Sub.pick_aspect(c, "everburn")      # sunwell + everburn: four slots
	Sub.pick_aspect(c, "kindling")      # everburn + kindling: three
	check("an aspect with fewer slots takes the extra fragments off (%s)" % str(c.fragments), (c.fragments as Array).size() <= Sub.slots_for(c.aspects))
	# the effects
	var fx := Sub.build_fx(c)
	check("Everburn: the super 1.5× as long", is_equal_approx(float(fx.super_time), 1.5))
	check("Kindling Fist: the melee 40% harder", is_equal_approx(float(fx.melee_dmg), 1.4))
	var jug := Sub.tuned(Abilities.by_id("juggernaut"), "super", fx)
	check("the Juggernaut runs 18 s (%s)" % str(jug.seconds), is_equal_approx(float(jug.seconds), 18.0))
	var slam := Sub.tuned(Abilities.by_id("slam"), "melee", fx)
	check("Seismic Slam 84 damage, back in 11.2 s", is_equal_approx(float(slam.dmg), 84.0) and is_equal_approx(float(slam.cool), 11.2))
	check("the tables themselves untouched", is_equal_approx(float(Abilities.by_id("slam").dmg), 60.0))
	var st := Sub.stat_bonus(c)
	check("Cinder Grit +10 Resilience, Cinder Scorch -10 Mobility (%s)" % str(st), int(st.get("resilience", 0)) == 10 and int(st.get("mobility", 0)) == -10)
	var feats := {}
	Sub.apply_feats(feats, c)
	check("Cinder Scorch into the feats: grenades 15% faster", is_equal_approx(float(feats.get("grenade_rate", 1.0)), 1.15))
	check("kit keys stay out of the feats", not feats.has("super_time") and not feats.has("melee_dmg"))
	# the stats take the fragments
	var g := Gear.fresh()
	var plain := Gear.stat_totals(g, {})
	var with := Gear.stat_totals(g, st)
	check("the armour stats take the bonus and the cost", int(with.resilience) == mini(100, int(plain.resilience) + 10) and int(with.mobility) == maxi(0, int(plain.mobility) - 10))
	# Void: Veilwalk and Nightblades
	var v := { "id": "void", "class_ability": "shadow_step", "aspects": ["veilwalk", "nightblades"], "fragments": [] }
	var vf := Sub.build_fx(v)
	check("Phantom Waltz: eight dashes", int(Sub.tuned(Abilities.by_id("blade_dance"), "super", vf).count) == 8)
	check("Phantom Blades: five", int(Sub.tuned(Abilities.by_id("blades"), "melee", vf).count) == 5)
	# FROST: the fourth light, open to every class
	check("four lights", Sub.ORDER == ["solar", "void", "arc", "frost"])
	check("Frost has three aspects and six fragments", Sub.aspects_of("frost").size() == 3 and Sub.fragments_of("frost").size() == 6)
	var fr := { "id": "frost", "class_ability": "bulwark", "aspects": ["shatterpoint", "rimefang"], "fragments": [] }
	check("Frost throws its own grenades (%s)" % str(preload("res://scripts/combat/grenades.gd").kinds_for(Sub.grenade_frame(fr))),
		preload("res://scripts/combat/grenades.gd").kinds_for(Sub.grenade_frame(fr)) == ["glacier", "coldsnap", "frostfield"])
	var ff := Sub.build_fx(fr)
	check("Rimefang: five shards", int(Sub.tuned(Abilities.by_id("frost_shard"), "melee", ff).count) == 5)
	check("Shatterpoint: the Tempest 11.25 m", is_equal_approx(float(Sub.tuned(Abilities.by_id("glacial_tempest"), "super", ff).radius), 11.25))
	# saved per light
	c.class_ability = "gravity_well"
	Sub.save_choice("goliath", c)
	Sub.save_choice("goliath", { "id": "arc", "class_ability": "gravity_well" })
	var arc := Sub.load_choice("goliath")
	check("switching to Volt starts Volt's own build (%s)" % str(arc.aspects), arc.id == "arc" and arc.aspects == ["overcharge", "forked"] and (arc.fragments as Array).is_empty())
	Sub.save_choice("goliath", { "id": "solar", "class_ability": "gravity_well" })
	var back := Sub.load_choice("goliath")
	check("and Solar's build is still there on the way back (%s / %s)" % [str(back.aspects), str(back.fragments)], back.aspects == c.aspects and back.fragments == c.fragments)
	# the kit a class casts
	var ab: Node = Abilities.new()
	ab.cls = "goliath"
	var ids: Array = ab.kit().map(func(a: Dictionary) -> String: return String(a.id))
	check("the kit: Gravity Well, Seismic Slam, Juggernaut (%s)" % str(ids), ids == ["gravity_well", "slam", "juggernaut"])
	check("with the aspects in its numbers", is_equal_approx(float(ab.kit()[2].seconds), 18.0) and is_equal_approx(float(ab.kit()[1].dmg), 84.0))
	ab.free()
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Sub.SAVE))
	else:
		FileAccess.open(Sub.SAVE, FileAccess.WRITE).store_string(String(kept))
	print("Discipline test: ", ok)
	quit(0 if ok else 1)
