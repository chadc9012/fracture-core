extends Node
## The GTA / Midnight Club upgrade menu (owner, Dec 30 08:50: "options like GTA and midnight club to upgrade my vehicles
## spoilers front bumpers rear bumpers side skirts interior under glow sound systems rims tires engine transmissions nitro
## suspension"): every street shop sells the whole list in tiers; the sound system lifts the car radio's bass, tyre
## smoke colours the slide; bikes and trucks have theirs; a build goes on and saves.
##   godot --headless --path godot-world-fracture res://tests/garage/mod_menu.tscn
const Catalog := preload("res://scripts/garage/catalog.gd")
const State := preload("res://scripts/garage/garage_state.gd")
const Order := preload("res://scripts/garage/garage_order.gd")
const DriveProfile := preload("res://scripts/driving/drive_profile.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const Sound := preload("res://scripts/audio/sound.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var want := { "spoiler": 2, "front": 2, "rear": 2, "skirts": 2, "interior": 3, "underglow": 5, "audio": 3, "wheels": 9,
		"tyres": 5, "smoke": 6, "engine": 4, "gearbox": 3, "nitrous": 3, "suspension": 6 }
	for slot in want:
		var n := Catalog.items_for_slot(slot).size()
		ok(n >= int(want[slot]), "%s: %d choices" % [Catalog.SLOTS[slot][1], n])
	ok("SOUND SYSTEM" in Catalog.GROUPS, "the shops have a SOUND SYSTEM section")
	# every street shop: the whole list
	var full := ["front", "rear", "skirts", "spoiler", "wheels", "tyres", "suspension", "interior", "audio", "underglow"]
	for sid in ["nexus-customs", "neon-performance"]:
		var miss := full.filter(func(x): return not x in Catalog.shop(sid).slots)
		ok(miss.is_empty(), "%s sells the whole body / wheels / interior / sound list %s" % [sid, miss])
	for sid in ["nexus-customs", "neon-performance", "ironworks"]:
		var perf_miss := ["engine", "gearbox", "nitrous", "suspension"].filter(func(x): return not x in Catalog.shop(sid).slots)
		ok(perf_miss.is_empty(), "%s does engine, transmission, nitro, suspension %s" % [sid, perf_miss])
	# bikes and trucks have their tiers
	for cls in ["bike", "offroad", "armored"]:
		var slots_with := {}
		for slot in ["engine", "gearbox", "nitrous", "wheels", "suspension", "audio"]:
			for it in Catalog.items_for_slot(slot):
				if Catalog.fits(it, cls):
					slots_with[slot] = int(slots_with.get(slot, 0)) + 1
		ok(slots_with.size() >= 5, "a %s has parts in %d of the six performance / wheel / sound slots %s" % [cls, slots_with.size(), slots_with])
	# a build: buy, install, the drive changes
	var s := State.fresh()
	s.credits = 200000
	s.street_rep = 99999        # the street-gated parts (the show build is STREET RACER)
	s.rep["neon-performance"] = 3
	var vid := "tuner"
	var cls := String(Catalog.vehicle(vid).get("cls", ""))
	ok(cls != "", "the test car (%s) is in the catalogue" % cls)
	var o := Order.new("neon-performance", vid)
	var picks := ["audio-show", "gearbox-race", "engine-2", "smoke-violet", "susp-sport", "rims-candy", "nos-shot"]
	var added := 0
	for p in picks:
		if Catalog.fits(Catalog.item(p), cls) and o.add(s, p):
			added += 1
	ok(added >= 5, "a full build goes in the order (%d of %d)" % [added, picks.size()])
	var before := DriveProfile.performance(s, vid)
	var why := o.checkout(s)
	ok(why == "", "checkout goes through (%s)" % why)
	var after := DriveProfile.performance(s, vid)
	ok(float(after.acceleration) > float(before.acceleration), "engine and transmission pull harder (%.2f → %.2f)" % [before.acceleration, after.acceleration])
	ok(float(after.get("bass", 0.0)) >= 1.0, "the show build's bass reaches the drive profile (%.1f)" % float(after.get("bass", 0.0)))
	ok(Catalog.smoke_color(after).is_equal_approx(Catalog.SMOKE_COLORS[3]), "violet tyre smoke chosen")
	# the smoke on the car
	var car := Node3D.new()
	add_child(car)
	var sc := StreetCar.new(car, vid, after)
	sc.drive_fx(0.016)
	var smokes := car.get_children().filter(func(x): return x.has_meta("smoke"))
	ok(smokes.size() == 2 and (smokes[0].get_meta("smoke") as Color).is_equal_approx(Catalog.SMOKE_COLORS[3]), "the slide's smoke is violet")
	# the sound system on the radio
	Sound.radio_bass(1.0)
	var bi := AudioServer.get_bus_index("CarStereo")
	ok(bi >= 0 and (AudioServer.get_bus_effect(bi, 0) as AudioEffectEQ6).get_band_gain_db(0) > 8.0, "the radio's low end comes up 9 dB through the sound system")
	ok(String(Sound.inst._music.bus) == "CarStereo", "the radio plays through it")
	Sound.radio_bass(0.0)
	ok(String(Sound.inst._music.bus) != "CarStereo", "out of the car, the plain radio")
	# saved
	var path := "user://_mod_menu_test.json"
	s.save(path)
	var s2 := State.load_or_fresh(path)
	ok(String(s2.installed(vid).get("audio", "")) == "audio-show", "the build saves (%s)" % [s2.installed(vid)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("mod menu: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
