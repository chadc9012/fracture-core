extends Node
## The mission layer (ops_layer.gd) in the real Verdant Forest, headless: fd-02 opens as an EXTERMINATE job off Old
## Hesper's board with her contract card; GHOST puts what comes in on patrol, an unaware target takes the ambush, being
## seen goes loud; a champion shrugs off what doesn't counter it and breaks to what does; the boss's ward holds until its
## plates are stood on in order, then the damage phase; the job's end ranks, pays and opens the chest; fd-03's relays
## lock only once uploaded (MOBILE DEFENSE); a Unique Scenario plays as a job too.
##   godot --headless --path godot-world-fracture res://tests/mission/ops_play.tscn
const Descent := preload("res://scripts/mission/descent.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Ops := preload("res://scripts/mission/ops.gd")
var d: Control
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _no_scene() -> void:
	for i in 600:
		if not d._scene_on():
			break
		d.cutscene._end()
		await get_tree().process_frame

func _ready() -> void:
	for f in ["user://quests.json", "user://profile.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	d = Descent.new()
	add_child(d)
	await _frames(10)
	await _no_scene()
	await _frames(3)
	var o: Control = d.ops
	ok(o != null and not o.job.is_empty(), "fd-02 opens as a job")
	ok(String(o.job.type) == "exterminate" and String(o.job.handle) == "OLD HESPER", "an EXTERMINATE contract off Old Hesper's board (%s, %s)" % [o.job.get("type", ""), o.job.get("handle", "")])
	ok(o.card != null and o.card.is_inside_tree(), "her contract card is up once the opening scene is done")
	var card_text := " ".join(o.card.find_children("*", "Label", true, false).map(func(l): return (l as Label).text))
	ok(card_text.contains("Hesper") or card_text.contains("forest"), "it reads as her brief")
	var buttons: Array = o.card.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(buttons == ["GHOST", "NETRUN", "LOUD"], "with the three approaches: %s" % str(buttons))
	ok(o._line.visible and o._line.text.contains("EXTERMINATE"), "the HUD line: " + o._line.text.replace("\n", " / "))

	# GHOST: what comes in after starts on patrol; a shot on it lands the ambush (the forest's first patrols are
	# put down first, so nobody has seen the operator yet)
	for x in d.enemies.enemies:
		x.stays_down = true
		x.target.hp = 0.0
		x.state = Enemies.State.DOWN
		x.mover.visible = false
	d._spawn_t = 999.0
	o.choose("ghost")
	ok(o.card == null and o.approach == "ghost", "GHOST picked, the card goes")
	var e: RefCounted = d.enemies.spawn("scout", d._on_ground(d.operator.position + Vector3(60, 0, 0)))
	e.state = Enemies.State.ENGAGE
	await _frames(2)
	ok(e.state == Enemies.State.PATROL or e.state == Enemies.State.ALERT, "a patrol that comes in starts unaware")
	e.state = Enemies.State.PATROL
	await _frames(1)
	var hp0: float = e.target.hp
	e.target.take(10.0)
	d.gunplay.hit.emit(e.target, 10.0, false)
	ok(hp0 - e.target.hp > 10.0 * Ops.AMBUSH - 1.0, "a shot on an unaware target lands ×%.1f (%.0f taken)" % [Ops.AMBUSH, hp0 - e.target.hp])
	# it turns and sees you (set straight on the roster: out at 60 m the bot's own sight would drop it back to patrol)
	e.state = Enemies.State.ENGAGE
	o._ghost(d.enemies)
	ok(o.detected and not bool(o.stats.ghosted), "it sees you: DETECTED, the job's gone loud")

	# a champion: a Barrier one gives back what doesn't pierce it, breaks to a shot down the sights
	var c: RefCounted = o.spawn_champion("barrier")
	ok(c.target.get_meta("champion") == "barrier" and c.target.max_hp > 400.0, "a Barrier champion comes in (%.0f hull)" % c.target.max_hp)
	d.gunplay.ads = 0.0
	var h1: float = c.target.hp
	c.target.take(100.0)
	d.gunplay.hit.emit(c.target, 100.0, false)
	ok(h1 - c.target.hp <= 100.0 * (1.0 - Ops.CHAMPION_REFUND) + 1.0, "from the hip it shrugs it off (%.0f of 100 stays)" % (h1 - c.target.hp))
	d.gunplay.ads = 1.0
	c.target.take(10.0)
	d.gunplay.hit.emit(c.target, 10.0, false)
	ok(c.target.stun > 0.0, "a shot down the sights breaks the barrier: stunned, open")
	var h2: float = c.target.hp
	d.gunplay.ads = 0.0
	c.target.take(100.0)
	d.gunplay.hit.emit(c.target, 100.0, false)
	ok(h2 - c.target.hp >= 99.0, "and open it takes everything")
	c.target.take(1e6)
	d.gunplay.killed.emit(c.target)
	ok(int(o.stats.champions) == 1, "CHAMPION DOWN counts")

	# the boss's ward and plates
	d._summon_warden()
	await _frames(3)
	ok(d.boss != null and d.boss.rules.warded and o.plates.size() == Ops.PLATES, "the Warden comes in WARDED, %d plates laid" % o.plates.size())
	var hull0: float = d.boss.rules.hull
	d.boss.rules.hit(1000.0)
	ok(hull0 - d.boss.rules.hull <= 101.0, "warded, 1000 lands as %.0f" % (hull0 - d.boss.rules.hull))
	for k in o.plates.size():
		var p: Vector3 = o.plates[o.plate_i].at
		d.operator.position = p
		d.operator.velocity = Vector3.ZERO
		var t := 0
		var was: int = o.plate_i
		while o.plate_i == was and o.phase_t <= 0.0 and t < 400:
			d.operator.position = p
			await get_tree().process_frame
			t += 1
	ok(o.phase_t > 0.0 and not d.boss.rules.warded, "all plates held: the ward breaks, DAMAGE PHASE (%.0f s)" % o.phase_t)
	var hull1: float = d.boss.rules.hull
	d.boss.rules.hit(1000.0)
	ok(hull1 - d.boss.rules.hull >= 999.0, "in the damage phase it takes the full 1000")

	# the job's end: the report, the fee, the chest
	var nex0 := int(Gear.profile_load().get("nex", 0))
	var items0: int = (Gear.load_save().items as Array).size()
	var lines: Array = o.finish(150)
	ok(lines.size() >= 5 and String(lines[1]).begins_with("RANK"), "the MISSION REPORT: %s" % " | ".join(lines))
	ok(o.report_panel != null and o.report_panel.is_inside_tree(), "on screen")
	ok((Gear.load_save().items as Array).size() > items0, "the chest opened on something")
	ok(int(Gear.profile_load().get("nex", 0)) >= nex0, "and the fee is paid")
	ok(o.job.is_empty() and not o._line.visible, "the job is over")

	# fd-03: MOBILE DEFENSE — a relay locks only once uploaded. The Warden falls here; its closing scene closes fd-02
	d.boss.rules.hit(1e9)
	await _frames(5)
	await _no_scene()
	await _frames(3)
	await _no_scene()
	await _frames(3)
	print("     quest %s, job %s %s" % [d.quest.get("id", ""), o.job.get("id", ""), o.job.get("kind", "")])
	ok(String(d.quest.get("id", "")) == "fd-03" and String(o.job.get("type", "")) == "mobile_defense", "fd-03 is a MOBILE DEFENSE job (%s)" % o.job.get("type", ""))
	d.operator.position = d.waypoint
	await _frames(5)
	ok(int(d.progress.relay) == 0 and o.upload > 0.0, "standing on relay 1: it uploads, not locked yet (%.1f s)" % o.upload)
	o.upload = Ops.UPLOAD - 0.05     # the rest of the eight seconds (headless frames run faster than real time)
	var t2 := 0
	while int(d.progress.relay) == 0 and t2 < 600:
		d.operator.position = d.waypoint if int(d.progress.relay) == 0 else d.operator.position
		await get_tree().process_frame
		t2 += 1
	ok(int(d.progress.relay) == 1, "upload done: relay 1 locks (%d frames)" % t2)

	# a Unique Scenario plays as a job when no story job runs
	o.abort()
	var row: Dictionary = {}
	for s in preload("res://scripts/mission/scenarios.gd").SCENARIOS:
		if String(s.goal.kind) == "survive":
			row = s
			break
	ok(o.scenario(row), "a survive scenario (%s) becomes a job" % String(row.get("name", "")))
	ok(String(o.job.type) == "survival" or String(o.job.type) == "interception", "as %s, no contract card" % String(o.job.type))
	ok(o.card == null and not o._card_due, "the world offered it: no fixer")
	o.abort()

	print("ops play: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
