extends SceneTree
## Skate races (Nov 29, scripts/racing/skate_race.gd), headless: the course, the par times and the pay on their own, then
## on Nexus's avenue: the meet stands on the sidewalk as a door, no skates says where to get them, with skates the
## countdown and the GO, a jump by a rail locks onto the grind and JUMP pops off it, a tag takes time off and sprays a
## piece, the gates in order finish it, the prize lands in the profile and the best time saves; the black market sells
## the skates.
##   godot --headless --path godot-world-fracture --script res://tests/racing/skate_race_test.gd
## Prints "skate race: N failed".

const Skate := preload("res://scripts/racing/skate_race.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _keep(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func _put(path: String, text: String) -> void:
	if text == "":
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)

func _run() -> void:
	# ---- the rules
	var pts := Skate.course(22.0)
	ok(pts.size() == Skate.GATES * 2, "the course has %d gates, both legs" % pts.size())
	ok(pts[0].x > 0.0 and pts[Skate.GATES].x < 0.0 and absf(pts[-1].z - 22.0) < 0.1, "down the east sidewalk, back up the west, finishing level with the meet")
	ok(absf(pts[Skate.GATES - 1].z - (22.0 - Skate.LEG)) < 0.1, "the turn is %d m down the avenue" % int(Skate.LEG))
	var spans := Skate.rail_spans(22.0)
	ok(spans.size() == (Skate.GATES - 1) * 2, "rails between the gates on both legs")
	var clear := true
	for sp in spans:
		for p in pts:
			var lo := minf(sp[0].z, sp[1].z)
			var hi := maxf(sp[0].z, sp[1].z)
			if signf(p.x) == signf(sp[0].x) and p.z > lo - 2.0 and p.z < hi + 2.0:
				clear = false
	ok(clear, "no rail runs through a gate")
	ok(Skate.medal(95.0) == 0 and Skate.medal(110.0) == 1 and Skate.medal(130.0) == 2 and Skate.medal(200.0) == -1, "gold / silver / bronze by par")
	ok(Skate.prize(0) > Skate.prize(1) and Skate.prize(1) > Skate.prize(2) and Skate.prize(-1) == 200, "the better medal pays more, a finish still pays")
	ok(Skate.fmt(83.456) == "1:23.46", "the clock reads m:ss.cc")
	ok(not Skate.can_skate(Gear.fresh()), "a fresh operator has no skates")
	var g := Gear.fresh()
	g.contraband = ["skates"]
	ok(Skate.can_skate(g), "street skates from the black market let you race")

	# ---- the black market sells them
	var saved_gear := _keep(Gear.PATH)
	var saved_prof := _keep(Gear.PROFILE)
	var saved_best := _keep(Skate.SAVE)
	_put(Skate.SAVE, "")
	var stock := Gear.shop_stock("rusty", 100)
	var has_skates := false
	for o in stock:
		if String(o.get("offer", "")) == "c:skates":
			has_skates = true
	ok(has_skates, "Rusty Trigger stocks the street skates")

	# ---- on Nexus's avenue
	var plain := Gear.fresh()
	Gear.save(plain)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(10)
	var st = main.street
	var sk = st.skate if st else null
	ok(sk != null, "the street has a skate race")
	if sk == null:
		_done(saved_gear, saved_prof, saved_best)
		return
	st.controls.scripted = true
	var spot := false
	for d in st._door_spots:
		if String(d.id) == "skate":
			spot = true
	ok(spot, "the meet is a door spot (ENTER SKATE RACE)")
	var why: String = sk.begin()
	ok(why.contains("black market") and not sk.busy(), "no skates: it says where to get them and doesn't start")
	var with := Gear.fresh()
	with.contraband = ["skates"]
	Gear.save(with)
	why = sk.begin()
	ok(why == "" and sk.state == "countdown", "with skates the countdown starts")
	var op = st.operator
	ok(absf(op.speed_mult - Skate.SPEED) < 0.01, "on skates you move %.1f× as fast" % Skate.SPEED)
	ok(st.cel != null, "the street look is ready")
	var Sound := load("res://scripts/audio/sound.gd")
	ok(Sound.radio_station() == "pirate", "the pirate station comes on with the skates (%s)" % Sound.radio_station())
	for i in 40:
		sk.step(0.1, false)
	ok(sk.state == "racing", "3, 2, 1, GO")
	ok(op.position.distance_to(Skate.MEET) < 1.5, "held at the meet through the countdown")
	await frames(3)
	ok(st.cel.on, "the cel look is on while you skate")
	# a grind: airborne beside a rail, moving along it
	var r: Dictionary = sk.rails[0]
	var mid: Vector3 = (r.a + r.b) * 0.5
	op.position = mid + Vector3(0.3, 0.3, 0)
	op.grounded = false
	op.velocity = (r.b - r.a).normalized() * 10.0
	sk.step(0.02, false)
	ok(sk.grinding == 0, "a jump by a rail locks onto the grind")
	ok(op.stance_override == "grind", "the grind pose: side-on, arms out")
	var z0: float = op.position.z
	for i in 5:
		sk.step(0.05, false)
	ok(op.position.z < z0 and absf(op.position.x - r.a.x) < 0.05 and absf(op.y_vel) < 0.01, "the grind carries you along the rail")
	sk.step(0.02, true)
	ok(sk.grinding == -1 and op.y_vel > 0.0, "JUMP pops you off")
	ok(op.stance_override == "skate", "back to the stride")
	op.grounded = true
	# a tag
	var tg: Dictionary = sk.tags[0]
	op.position = tg.pos
	sk.step(0.02, false)
	ok(tg.done and absf(sk.bonus - Skate.TAG_BONUS) < 0.01, "skating through a tag takes %ds off" % int(Skate.TAG_BONUS))
	# a gate out of order doesn't count
	op.position = sk.gates[3].pos
	sk.step(0.02, false)
	ok(sk.gate_i == 0, "gates count in order")
	var nex_before := int(Gear.profile_load().get("nex", 0))
	var lines: Array = []
	sk.finished.connect(func(l: String) -> void: lines.append(l))
	sk.time = 90.0
	for i in sk.gates.size():
		op.position = sk.gates[i].pos
		sk.step(0.02, false)
	ok(not sk.busy() and lines.size() > 0 and String(lines[0]).begins_with("GOLD"), "through every gate the clock stops: %s" % (String(lines[0]).replace("\n", " ") if lines.size() > 0 else "nothing"))
	ok(int(Gear.profile_load().get("nex", 0)) >= nex_before + Skate.prize(0), "the prize lands in the profile")
	ok(absf(op.speed_mult - 1.0) < 0.01 and sk.gates.is_empty() and op.stance_override == "", "the skates come off and the course is cleared")
	ok(float(sk._load().get("nexus", 0.0)) > 0.0, "the best time saves")
	ok(Sound.radio_station() == "", "and goes off with them")
	await frames(3)
	ok(not st.cel.on or st.in_black_market(), "the cel look goes back off on the avenue")
	_done(saved_gear, saved_prof, saved_best)

func _done(g: String, p: String, b: String) -> void:
	_put(Gear.PATH, g)
	_put(Gear.PROFILE, p)
	_put(Skate.SAVE, b)
	print("skate race: %d failed" % failed)
	quit(1 if failed > 0 else 0)
