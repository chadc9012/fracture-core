extends Node
## Everything with its sound (owner, Dec 29: "Sounds and audio need clean up should feel and sound like a movie. Guns
## sounds, animal sounds, different car engine, sounds car tires, wind blowing leafs on the ground, kicking a can,
## everything in the game needs a corresponding sound"):
##   every species has its calls and every cue it names exists; an animal spotting you, a predator charging, one shot —
##   each heard; idle calls keep to their time of day; the woods never all call in one frame
##   a kicked can sounds and clatters, a crate thumps; leaves skitter in a gust and are silent in calm air
##   a round's sound follows what it hit (car metal, a trunk's wood, a body, a machine, the ground)
##   every car's engine loop exists, the special engines go to their vehicles, no two classmates sound the same
##   the new cues are real sound: not silent, not clipped
##       godot --headless --path godot-world-fracture res://tests/audio/world_sound.tscn
const AnimalVoices := preload("res://scripts/audio/animal_voices.gd")
const Wildlife := preload("res://scripts/wildlife/wildlife.gd")
const LooseProps := preload("res://scripts/world/loose_props.gd")
const WindLitter := preload("res://scripts/vfx/wind_litter.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const EngineBank := preload("res://scripts/audio/engine_bank.gd")

var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func cue_exists(c: String) -> bool:
	return c == "" or ResourceLoader.exists("res://audio/sfx/%s.wav" % c)

func _ready() -> void:
	await get_tree().process_frame
	# ---- the animals
	var missing: Array = []
	for sp in Wildlife.SPECIES:
		if not AnimalVoices.VOICES.has(sp):
			missing.append(sp)
	ok(missing.is_empty(), "every species has a voice entry %s" % [missing])
	var bad: Array = []
	for sp in AnimalVoices.VOICES:
		var v: Dictionary = AnimalVoices.VOICES[sp]
		for c in (v.get("idle", []) as Array) + [v.get("alarm", ""), v.get("attack", ""), v.get("hurt", "")]:
			if not cue_exists(String(c)):
				bad.append("%s:%s" % [sp, c])
	ok(bad.is_empty(), "every animal cue exists %s" % [bad])
	var silent := 0
	for sp in Wildlife.SPECIES:
		var v: Dictionary = AnimalVoices.voice(sp)
		if (v.get("idle", []) as Array).is_empty() and String(v.get("alarm", "")) == "":
			silent += 1
	ok(silent <= 2, "only the silent ones say nothing (the shark, the vulture): %d" % silent)

	var av := AnimalVoices.new(5)
	var deer := Wildlife.Critter.new()
	deer.species = "DEER"
	deer.pos = Vector2(10, 0)
	deer.state = Wildlife.St.GRAZE
	var crits: Array = [deer]
	av.listen(crits, Vector3.ZERO, 0.016, false)
	deer.state = Wildlife.St.FLEE
	var h: Array = av.listen(crits, Vector3.ZERO, 0.016, false)
	ok(h.size() == 1 and String(h[0][0]) == "deer_snort", "a deer bolting snorts (%s)" % [h])
	var wolf := Wildlife.Critter.new()
	wolf.species = "WOLF"
	wolf.pos = Vector2(20, 0)
	wolf.state = Wildlife.St.STALK
	crits = [wolf]
	av.listen(crits, Vector3.ZERO, 0.3, true)
	wolf.state = Wildlife.St.CHASE
	h = av.listen(crits, Vector3.ZERO, 0.016, true)
	ok(h.size() == 1 and String(h[0][0]) == "dog_growl", "a wolf breaking into the chase growls (%s)" % [h])
	var bear := Wildlife.Critter.new()
	bear.species = "BEAR"
	bear.pos = Vector2(15, 0)
	bear.state = Wildlife.St.WANDER
	crits = [bear]
	av.listen(crits, Vector3.ZERO, 0.016, false)
	bear.down = 0.0
	h = av.listen(crits, Vector3.ZERO, 0.016, false)
	ok(h.size() == 1 and String(h[0][0]) == "bear_roar", "a shot bear roars (%s)" % [h])
	# time of day: an owl over a long day says nothing; over a night it hoots
	var owl := Wildlife.Critter.new()
	owl.species = "OWL"
	owl.pos = Vector2(5, 0)
	owl.state = Wildlife.St.IDLE
	var by_day := 0
	var by_night := 0
	var av2 := AnimalVoices.new(9)
	for i in 1200:
		by_day += av2.listen([owl], Vector3.ZERO, 0.1, false).size()
	for i in 1200:
		by_night += av2.listen([owl], Vector3.ZERO, 0.1, true).size()
	ok(by_day == 0 and by_night >= 2, "an owl hoots by night, not by day (%d / %d)" % [by_day, by_night])
	# a flock: never more than two calls start in one frame, and they spread out
	var flock: Array = []
	for i in 40:
		var b := Wildlife.Critter.new()
		b.species = "SONGBIRD"
		b.pos = Vector2(i * 0.5, 3)
		b.state = Wildlife.St.GRAZE
		flock.append(b)
	var av3 := AnimalVoices.new(2)
	var most := 0
	var total := 0
	for i in 600:
		var f: Array = av3.listen(flock, Vector3.ZERO, 0.05, false)
		most = maxi(most, f.size())
		total += f.size()
	ok(most <= 2 and total > 20, "forty birds sing, but never a wall: at most %d a frame, %d in 30 s" % [most, total])
	var far := Wildlife.Critter.new()
	far.species = "SQUIRREL"
	far.pos = Vector2(200, 0)
	far.state = Wildlife.St.GRAZE
	var av4 := AnimalVoices.new(4)
	var far_n := 0
	for i in 2000:
		far_n += av4.listen([far], Vector3.ZERO, 0.1, false).size()
	ok(far_n == 0, "a squirrel 200 m off is not heard")

	# ---- loose things
	var who := Node3D.new()
	add_child(who)
	var lp = LooseProps.new()
	add_child(lp)
	lp.setup(who, func(_x: float, _z: float) -> float: return 0.0)
	lp.wind_override = Vector4(1, 0, 0, 0)
	var can = lp.spawn("soda_can", Vector3(1.0, 0, 0))
	var crate = lp.spawn("wooden_crate", Vector3(-3.0, 0, 6.0))
	if can == null:
		ok(false, "the soda can model is there")
	else:
		who.position = Vector3(0, 0, 0)
		await get_tree().process_frame
		for i in 40:
			who.position.x += 0.2
			await get_tree().process_frame
		var cues: Array = lp.sounded.map(func(x): return String(x[0]))
		ok("can_kick" in cues, "kicking the can sounds (%s)" % [cues])
		ok(cues.count("can_kick") <= 2, "one kick, one sound — not one a frame (%d)" % cues.count("can_kick"))
		ok(can.node.position.x > 1.5, "and the can went (%.1f m)" % can.node.position.x)
		if crate:
			lp.sounded.clear()
			who.position = Vector3(-3.0, 0, 4.6)
			await get_tree().process_frame
			for i in 20:
				who.position.z += 0.15
				await get_tree().process_frame
			var c2: Array = lp.sounded.map(func(x): return String(x[0]))
			ok("box_thud" in c2, "shoving a crate thumps (%s)" % [c2])

	# ---- leaves
	var wl = WindLitter.new()
	add_child(wl)
	wl.wind_override = Vector4(0, 0, 0.0, 0.0)
	wl.setup(who, func(_x: float, _z: float) -> float: return 0.0, "forest", 3)
	for i in 300:
		wl.step(1.0 / 30.0)
	ok(wl.skitters == 0, "calm air: the leaves lie quiet")
	wl.wind_override = Vector4(1, 0, 0.75, 0.8)
	for i in 300:
		wl.step(1.0 / 30.0)
	ok(wl.skitters >= 3, "a stiff wind: the leaves skitter (%d)" % wl.skitters)
	ok(wl.canopy_db > -20.0, "and the canopy hisses with it (%.0f dB)" % wl.canopy_db)

	# ---- impacts
	var g := Gunplay.new()
	ok(Gunplay.surface_by_shape(AABB(Vector3.ZERO, Vector3(1.9, 1.4, 4.6)), Vector3.RIGHT, "concrete") == "metal", "a car-sized box rings metal")
	ok(Gunplay.surface_by_shape(AABB(Vector3.ZERO, Vector3(0.4, 6.0, 0.4)), Vector3.RIGHT, "dirt") == "wood", "a trunk in the wild is wood")
	ok(Gunplay.surface_by_shape(AABB(Vector3.ZERO, Vector3(0.3, 7.0, 0.3)), Vector3.RIGHT, "concrete") == "metal", "a post in the city is metal")
	ok(Gunplay.surface_by_shape(AABB(Vector3.ZERO, Vector3(12, 8, 10)), Vector3.RIGHT, "concrete") == "concrete", "a building is concrete")
	var t := Gunplay.Target.new(AABB(), 10.0)
	ok(g.impact_surface(t, AABB(), Vector3.ZERO, Vector3.UP) == "flesh", "a body: flesh")
	t.set_meta("blood", Color(0.2, 0.8, 1.0))
	ok(g.impact_surface(t, AABB(), Vector3.ZERO, Vector3.UP) == "metal", "a machine: metal")
	t.set_meta("material", "glass")
	ok(g.impact_surface(t, AABB(), Vector3.ZERO, Vector3.UP) == "glass", "a target's own material wins")
	for m in ["concrete", "metal", "wood", "dirt", "water", "glass", "flesh"]:
		ok(cue_exists("impact_" + m), "impact_%s exists" % m)
	g.free()

	# ---- engines
	var engines := {}
	var lost: Array = []
	var ids: Array = []
	for line in FileAccess.get_file_as_string("res://scripts/garage/catalog.gd").split("\n"):
		var at := line.find("\"id\": \"")
		var cl := line.find("\"cls\": \"")
		if at >= 0 and cl >= 0:
			var id := line.substr(at + 7, line.find("\"", at + 7) - at - 7)
			var cls := line.substr(cl + 8, line.find("\"", cl + 8) - cl - 8)
			var ct := ""
			var ca := line.find("\"cat\": \"")
			if ca >= 0:
				ct = line.substr(ca + 8, line.find("\"", ca + 8) - ca - 8)
			ids.append([id, cls, ct])
	var same := 0
	var seen := {}
	for v in ids:
		var b: Dictionary = EngineBank.for_vehicle(v[0], v[1], v[2])
		if not cue_exists(String(b.sample)):
			lost.append(b.sample)
		# alike = the same loop within half a percent of pitch and a third of a dB
		for o in seen:
			var ob: Dictionary = seen[o]
			if String(ob.sample) == String(b.sample) and absf(float(ob.idle) / float(b.idle) - 1.0) < 0.005 and absf(float(ob.db) - float(b.db)) < 0.33:
				same += 1
				print("  same engine: ", v[0], " and ", o)
		seen[v[0]] = b
		engines[b.sample] = true
	ok(ids.size() > 40 and lost.is_empty(), "every vehicle's engine loop exists (%d vehicles) %s" % [ids.size(), lost])
	ok(engines.size() >= 9, "nine or more engine voices across the garage (%d: %s)" % [engines.size(), engines.keys()])
	ok(same == 0, "no two vehicles sound exactly alike (%d pairs)" % same)
	ok(String(EngineBank.for_vehicle("metro-bus", "offroad", "heavy").sample) == "engine_truck", "the bus runs the truck diesel")
	ok(String(EngineBank.for_vehicle("volt-hatch", "street", "underground").sample) == "engine_electric", "the Volt Hatch hums electric")
	ok(String(EngineBank.for_vehicle("sandstalker-atv", "offroad", "offroad").sample) == "engine_small", "the ATV buzzes")

	# ---- the new cues are real sound
	var names := ["bird_chirp", "crow_caw", "owl_hoot", "wolf_howl", "coyote_howl", "dog_bark", "cat_meow", "bear_roar",
		"big_cat_growl", "gator_bellow", "monkey_chatter", "horse_whinny", "can_kick", "leaves_skitter", "leaves_wind",
		"impact_metal", "tyre_gravel", "car_crash", "shell_drop", "crickets", "birds_day", "engine_v12", "engine_truck"]
	var dead: Array = []
	for n in names:
		# the file itself (the imported stream is compressed)
		var raw := FileAccess.get_file_as_bytes("res://audio/sfx/%s.wav" % n)
		if raw.size() < 100:
			dead.append(n + "?")
			continue
		var d: PackedByteArray = raw.slice(44)
		var peak := 0
		var clip := 0
		for i in range(0, d.size() - 1, 2):
			var v := absi(d.decode_s16(i))
			peak = maxi(peak, v)
			if v >= 32700:
				clip += 1
		if peak < 4000 or clip > 20:
			dead.append("%s(%d,%d)" % [n, peak, clip])
	ok(dead.is_empty(), "the new cues sound, none clipped %s" % [dead])

	print("world sound: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
