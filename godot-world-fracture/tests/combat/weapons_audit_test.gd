extends SceneTree
## The weapons check (owner, Jan 2: "check the weapons being used by everyone and make sure they look work the way they
## are supposed to check gun sounds reloading shooting and bullet lines lets drop the bullet line and make the gun fire
## look like call of duty bullet and shell cases drop to the ground after fired"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/combat/weapons_audit_test.gd
## The tables: every frame has a shot sound that exists (launchers included), a reload sound, a reload time and a model;
## every enemy's gun maps to its own sound; the cases are frames that exist. Then the armed street: the player's rounds
## and an enemy's draw no bullet line, throw a case that falls to the ground and is still lying there seconds later,
## and a reload is heard from the button alone.
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _sfx(name: String) -> bool:
	return ResourceLoader.exists("res://audio/sfx/%s.wav" % name)

func _initialize() -> void:
	load("res://scripts/city/street_slice.gd").force_armed = true
	_run.call_deferred()

func _run() -> void:
	_tables()
	await _stack()
	print("weapons audit: %d failed" % failed)
	quit(0 if failed == 0 else 1)

func _tables() -> void:
	var silent: Array = []
	var no_sound: Array = []
	var no_reload: Array = []
	var no_model: Array = []
	for f in Weapons.ALL:
		var cue := String(Gunplay.SHOT_CUES.get(f, "?"))
		if cue == "" and f != "HEAVY_SWORD":
			silent.append(f)
		elif cue != "" and not _sfx(cue):
			no_sound.append("%s:%s" % [f, cue])
		var rc := String(Gunplay.RELOAD_CUES.get(f, "reload"))
		if rc != "" and not _sfx(rc):
			no_sound.append("%s reload:%s" % [f, rc])
		if not f in ["HEAVY_SWORD", "GLAIVE", "BOW"] and float(Weapons.FRAMES[f].get("reload", 0.0)) <= 0.0:
			no_reload.append(f)
		var m := String(Weapons.FRAMES[f].get("model", ""))
		if m == "" and f != "BOW":      # the bow is built in code (gunplay.gd)
			no_model.append(f)
	ok(silent.is_empty(), "every gun is heard when it fires, the rocket and grenade launchers too %s" % [silent])
	ok(no_sound.is_empty(), "every shot and reload sound is a file in audio/sfx %s" % [no_sound])
	ok(no_reload.is_empty(), "every gun with a magazine has a reload time %s" % [no_reload])
	ok(no_model.is_empty(), "every frame has a model %s" % [no_model])
	ok(String(Gunplay.RELOAD_CUES.get("ROCKET", "")) == "tank_reload" and String(Gunplay.RELOAD_CUES.get("AUTO", "reload")) == "reload", "a launcher reloads with the heavy clunk, a rifle with the magazine swap")
	var bad_case: Array = []
	for f in Gunplay.CASINGS:
		if not f in Weapons.ALL:
			bad_case.append(f)
	ok(bad_case.is_empty(), "the cases belong to frames that exist %s" % [bad_case])
	for f in ["FUSION", "TRACE", "ROCKET", "GL", "BOW", "GLAIVE", "HEAVY_SWORD", "RAILGUN"]:
		ok(not Gunplay.CASINGS.has(f), "%s throws no brass" % f)
	ok(Color(Gunplay.CASINGS.SHOTGUN[2]).r > 0.5 and Color(Gunplay.CASINGS.SHOTGUN[2]).g < 0.3, "a shotgun throws a red hull, not brass")
	# every enemy's gun sounds like itself
	var unmapped: Array = []
	var f_enemies := FileAccess.get_file_as_string("res://scripts/combat/enemies.gd")
	var re := RegEx.new()
	re.compile("\"weapon\": *\"([a-z0-9-]+\\.glb)\"")
	var seen := {}
	for mt in re.search_all(f_enemies):
		seen[mt.get_string(1)] = true
	for w in seen:
		if not Gunplay.MODEL_CUES.has(w) or not _sfx(String(Gunplay.MODEL_CUES[w])):
			unmapped.append(w)
	ok(seen.size() >= 4 and unmapped.is_empty(), "each of the %d enemy guns has its own shot sound %s" % [seen.size(), unmapped])
	ok(Gunplay.MODEL_CUES.get("shotgun.glb") == "shotgun" and Gunplay.MODEL_CUES.get("heavy.glb") == "heavy" and Gunplay.MODEL_CUES.get("rifle-sniper.glb") == "sniper", "a shotgun, a heavy and a sniper no longer sound like a rifle")
	for src in ["res://scripts/combat/enemies.gd", "res://scripts/net/online_coop.gd", "res://scripts/net/online_pvp.gd",
			"res://scripts/military/fort_view.gd", "res://scripts/military/fort_ops.gd", "res://scripts/military/fort_turrets.gd",
			"res://scripts/raid/raid_view.gd"]:
		var txt := FileAccess.get_file_as_string(src)
		ok(txt.find("gunplay.tracer(") < 0, "%s draws no bullet line" % src.get_file())

func _stack() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(10)
	var st = main.street
	ok(st != null and st.armed, "the street opens armed")
	if st == null:
		return
	st.controls.scripted = true
	var gp = st.gunplay
	var en = st.enemies
	en.down = 0.0
	for e in en.enemies:
		e.target.hp = 1.0e9          # the rounds fly, nobody drops
	var g = gp.gun()
	ok(Gunplay.CASINGS.has(g.frame), "the starting gun (%s) throws cases" % g.frame)
	var bolts0: int = gp.bolts
	var shots0: int = gp.shots_fired
	var cases0: int = gp.casings_thrown
	for i in 20:
		st.operator.recoil = 0.0
		gp.step(0.05, st.cam, true, false, 0.0)
		await process_frame
	ok(gp.shots_fired > shots0, "the player fired %d rounds" % (gp.shots_fired - shots0))
	ok(gp.bolts == bolts0, "and no bullet line was drawn for them")
	ok(gp.casings_thrown > cases0, "each shot throws a case (%d)" % (gp.casings_thrown - cases0))
	# the cases fall and lie on the ground
	for i in 60:
		gp.step(0.05, st.cam, false, false, 0.0)
		await process_frame
	var lying := 0
	var floor_ok := true
	for tr in gp._tracers:
		# (the street's troopers keep shooting meanwhile: their newest cases are still in the air)
		if tr.has("casing") and is_instance_valid(tr.node) and Vector3(tr.vel) == Vector3.ZERO:
			lying += 1
			if absf((tr.node as Node3D).global_position.y - float(tr.floor)) > 0.08:
				floor_ok = false
	ok(lying >= 6 and floor_ok, "three seconds on, %d cases lie at rest on the ground" % lying)
	for i in 100:
		gp.step(0.05, st.cam, false, false, 0.0)
		await process_frame
	var still := 0
	for tr in gp._tracers:
		if tr.has("casing") and is_instance_valid(tr.node):
			still += 1
	ok(still > 0, "eight seconds on they are still there (%d)" % still)
	# the reload button alone starts a reload (it is heard: _reload_seat is set with the sound) and seats the magazine
	g.mag = maxi(1, int(g.mag) - 5)
	g.reloading = 0.0
	gp._reload_seat = false
	gp.holstered = false
	gp.step(0.05, st.cam, false, true, 0.0)
	ok(g.reloading > 0.0 and gp._reload_seat, "the reload button starts a heard reload")
	for i in 80:
		gp.step(0.05, st.cam, false, false, 0.0)
		await process_frame
		if not gp._reload_seat:
			break
	ok(not gp._reload_seat and g.reloading <= 0.0, "the magazine seats at its end")
	# an ammo synth used from the character screen goes into the guns of its kind (collections.gd)
	var sg = null
	for gg in gp.guns:
		if gg.ammo == "special":
			sg = gg
	if sg:
		sg.reserve = 0
		var s0: int = gp.synthesized
		load("res://scripts/progress/collections.gd").pending.append("special")
		gp.step(0.05, st.cam, false, false, 0.0)
		ok(gp.synthesized == s0 + 1 and sg.reserve > 0, "a Special synth fills the special gun (%d rounds)" % sg.reserve)
	# an enemy's round: a flash and a case, no line
	var e0 = null
	for e in en.enemies:
		if String(e.def.get("weapon", "")) == "rifle.glb":
			e0 = e
			break
	ok(e0 != null, "a rifle trooper is on the street")
	if e0:
		bolts0 = gp.bolts
		var b0: int = gp.bullets
		cases0 = gp.casings_thrown
		for i in 3:
			en._shoot(e0)
		ok(gp.bullets == b0 + 3 and gp.bolts == bolts0, "an enemy's shots show as flashes, with no bullet line")
		ok(gp.casings_thrown >= cases0 + 3, "and their cases drop too")
