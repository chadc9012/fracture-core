extends "res://tests/mission/descent_play_test.gd"
## Mission 146 — The Origin's Memory — played in its own place on its own mechanics (scripts/mission/m146/, owner Jan 1):
## the story runner opens it in the Memory Vault, and the test plays it the way a player would — walking the vault on
## foot (its walls and doors are solid, its floor flat), standing in the conduits' rings while the Memory Defenders come,
## walking into the three memory chambers, holding the anchors and picking records (one right, one wrong then right,
## one lost), then the Memory Eater through its three phases (the duplicates and the 66% hold, the markers and the
## reconstruction's heal, the relays, the verification platform and the open core), to the end: the codex entries, the
## title, the results Mission 147 opens on, and the vault torn down when Mission 147 begins.
##   godot --headless --path godot-world-fracture res://tests/mission/m146_play.tscn
const Aftershock := preload("res://scripts/mission/aftershock.gd")
const Campaign := preload("res://scripts/mission/campaign.gd")
const Rules := preload("res://scripts/mission/m146/memory_rules.gd")
const SAVES := ["user://aftershock.json", "user://campaign.json", "user://profile.json", "user://quests.json"]
var _kept := {}
var sl: Node

func _open() -> void:
	# Mission 146 is kept for the space DLC (Canon Bible, Jan 2 2027): the runner with the DLC's missions on
	Aftershock.with_dlc = true
	# the story saved just before Mission 146: every chapter before it done, the Descent cleared
	var tmp = Aftershock.new()
	var story: Dictionary = tmp._story()
	tmp.free()
	var done: Array = []
	for m in story.missions:
		if String(m.id) == "146":
			break
		for c in m.chapters:
			done.append(String(c.id))
	var f := FileAccess.open("user://aftershock.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ "current": "A146A", "done": done }))
	f = null
	var q := FileAccess.open("user://quests.json", FileAccess.WRITE)
	q.store_string(JSON.stringify({ "current": "done", "done": [] }))
	q = null
	d = Aftershock.new()
	add_child(d)
	for i in 6:
		await get_tree().process_frame
	if d._card:
		for b in d._card.find_children("*", "Button", true, false):
			if (b as Button).text == "CONTINUE THE STORY":
				(b as Button).pressed.emit()
		await _frames(3)

func _skip() -> void:
	for k in 6:
		if d.cutscene and d.cutscene.playing:
			d.cutscene._end()
		await _frames(2)

func _id() -> String:
	return String(d.quest.get("id", ""))

## stand still for `secs` of game time in the current spot, the slice stepping with the frames (the operator is kept
## standing: `enemies.safe` — this test plays the mission's mechanics, the gunfights are the combat tests')
func _hold(secs: float, until: Callable) -> void:
	var t := 0.0
	var at: Vector3 = d.operator.position
	while t < secs and not until.call():
		d.controls.move = Vector2.ZERO
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)

## walk there the way a player would, through the given waypoints in order, on the stick (no shooting on the way: the
## operator is kept standing, and the gunfights are the combat tests')
func _route(points: Array, near: float, label: String) -> bool:
	for k in points.size():
		var last: bool = k == points.size() - 1
		if not await _go(points[k], near if last else 3.0, label if last else label + " (on the way)"):
			return false
	return true

func _go(to: Vector3, near: float, label: String) -> bool:
	var t := 0.0
	var best := INF
	var stall := 0.0
	while t < 90.0:
		var op: Node3D = d.operator
		var off := Vector2(to.x - op.position.x, to.z - op.position.z)
		var dist := off.length()
		if dist < near or d.cutscene.playing:
			# there, or a scene began on the way (a chamber's recording plays as you step into it)
			d.controls.move = Vector2.ZERO
			d.controls.sprint = false
			return true
		op.cam_yaw = atan2(-off.x, -off.y)
		d.controls.move = Vector2(0, 1)
		d.controls.sprint = true
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		if dist < best - 0.3:
			best = dist
			stall = 0.0
		else:
			stall += dt
			if stall > 8.0:
				break
	d.controls.move = Vector2.ZERO
	d.controls.sprint = false
	print("     stuck walking to %s: %.0f m short at %s" % [label, best, str((d.operator.position - sl.vault.position).round())])
	return false

## the fight a player would finish before walking on (the gunfights themselves are the combat tests')
func _clear_hostiles() -> void:
	for e in d.enemies.enemies:
		if e.team != 1 and e.target.alive():
			e.target.hp = 0.0
	await _frames(3)

func _L(x: float, z: float) -> Vector3:
	return sl.vault.P(x, 0, z)

func _inside() -> bool:
	return sl.vault.inside(d.operator.position.x, d.operator.position.z)

func _ready() -> void:
	for p in SAVES:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	await _open()
	await _play()
	d.queue_free()
	await _frames(3)
	for p in SAVES:
		if _kept[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(String(_kept[p]))
	print("m146 play: %d failed" % fails)
	get_tree().quit(1 if fails else 0)

func _play() -> void:
	ok(_id() == "A146A", "the story opens on Mission 146 (%s)" % _id())
	sl = d.slice
	ok(sl != null and sl.vault != null, "the Memory Vault is built")
	if sl == null or sl.vault == null:
		return
	ok(_inside() and absf(d.operator.position.y - sl.vault.floor_y) < 1.0, "the operator stands in the Outer Chamber, on its floor")
	ok(sl.vault.channels.size() == 6, "six crystalline channels in the walls")
	ok(not sl.vault.door_open(), "the circular door is shut")
	await _skip()
	# ---------------------------------------------------------------- B: the conduits
	ok(_id() == "A146B" and String(d.quest.kind) == "slice", "Enter the Memory Vault: %s" % _id())
	ok(sl.vault.door_open(), "the door opened at the opening's end")
	d.enemies.safe = true
	var reached := await _route([sl.vault.door_point, _L(0, -36), sl.vault.conduits[0]], 3.0, "conduit 1")
	ok(reached, "walked through the door to the first conduit")
	if not reached:
		d.operator.position = sl.vault.conduits[0]
	var spawned := false
	for k in 3:
		var c: Vector3 = sl.vault.conduits[k]
		if k > 0 and not await _route([_L(0, -50), c], 3.0, "conduit %d" % (k + 1)):
			d.operator.position = c
		ok(d.waypoint.distance_to(c) < 0.5, "the waypoint marks conduit %d" % (k + 1))
		var want: int = k + 1
		await _hold(60.0, func(): return sl.rules.conduit >= want)
		spawned = spawned or d.enemies.enemies.size() > 0
		ok(sl.rules.conduit >= want, "conduit %d opened standing in its ring (%d left standing)" % [want, _hostile()])
	ok(spawned, "the Memory Defenders came")
	var types := {}
	for e in d.enemies.enemies:
		types[String(e.type)] = true
	ok(types.has("origin-sentinel") and types.has("echo-stalker"), "sentinels and stalkers among them: %s" % str(types.keys()))
	ok(sl.vault.channel_lit == 6, "all six channels lit")
	await _clear_hostiles()
	await _skip()
	# ---------------------------------------------------------------- C: the first memory
	ok(_id() == "A146C", "Recover the First Memory: %s" % _id())
	if not await _route([_L(0, -66), sl.vault.memory_platform], 2.5, "the platform"):
		d.operator.position = sl.vault.memory_platform
	await _hold(3.0, func(): return _id() != "A146C" or d.cutscene.playing)
	ok(Campaign._profile().get("codex", {}).has("six-channels"), "the Six Channels evidence is in the codex")
	await _skip()
	# ---------------------------------------------------------------- D: the chambers
	ok(_id() == "A146D", "Find the Internal Breach: %s" % _id())
	var via := { "B": [_L(20, -50)], "A": [_L(20, -50), _L(-20, -50)], "C": [_L(-24, -58), _L(-24, -72)] }
	for c in ["B", "A", "C"]:
		var pt: Vector3 = sl.vault.chamber_points[c]
		if not await _route(via[c] + [pt], 2.5, "chamber " + c):
			d.operator.position = pt
		await _hold(2.0, func(): return d.cutscene.playing or sl.rules.chambers_seen.has(c))
		ok(sl.rules.chambers_seen.has(c), "chamber %s's recording played" % c)
		await _skip()
	ok(Campaign._profile().get("codex", {}).has("internal-breach"), "the internal breach in the codex")
	await _skip()
	# ---------------------------------------------------------------- E: Voss's terminal
	ok(_id() == "A146E", "Locate Dr. Voss: %s" % _id())
	if not await _route([_L(-24, -72), _L(24, -72), sl.vault.terminal_point], 2.5, "the terminal"):
		d.operator.position = sl.vault.terminal_point
	await _hold(3.0, func(): return _id() != "A146E" or d.cutscene.playing)
	await _skip()
	# ---------------------------------------------------------------- F: the anchors
	ok(_id() == "A146F", "Defend the Original Memory: %s" % _id())
	ok(not sl.vault.gate_open(), "the inner chamber is sealed")
	var picks := [["original"], ["false", "original"], ["false", "false"]]
	for k in 3:
		var a: Vector3 = sl.vault.anchors[k]
		if not await _route([_L(0, -64), a], 2.0, "anchor %d" % (k + 1)):
			d.operator.position = a
		for key in picks[k]:
			await _hold(30.0, func(): return sl._choice != null and sl._choice.visible)
			ok(sl._choice != null and sl._choice.visible, "anchor %d: held, its two records up" % (k + 1))
			if sl._choice == null or not sl._choice.visible:
				break
			var keys: Array = sl.rules.anchor_options(k).map(func(o): return String(o[0]))
			sl._choice._pick(String(key))
			await _frames(2)
			ok(keys.has("original") and keys.has("false"), "  the original and the reconstruction, picked %s" % key)
	ok(sl.rules.anchors_done() and sl.rules.anchors_restored() == 2, "anchors settled: %d restored, %d lost" % [sl.rules.anchors_restored(), sl.rules.anchor_state.count(Rules.Anchor.LOST)])
	ok(sl.vault.gate_open(), "the inner chamber opens")
	await _clear_hostiles()
	await _skip()
	# ---------------------------------------------------------------- G: the Memory Eater
	ok(_id() == "A146G", "The Memory Eater: %s" % _id())
	ok(d.boss != null and String(d.boss.rules.def.name) == "The Memory Eater", "the Memory Eater stands")
	if d.boss == null:
		return
	await _skip()
	ok(sl._dupes.size() == 2, "phase I: two duplicates beside it")
	var br = d.boss.rules
	br.hit(br.hull_max * 5.0)
	ok(absf(float(br.hull) / float(br.hull_max) - Rules.P1_FLOOR) < 0.01 and not br.dead, "it holds at 66%")
	await _frames(3)
	ok(sl.rules.phase == 1 and sl._dupes.is_empty(), "phase II: False History")
	var before := float(br.hull)
	br.hit(br.hull_max)
	ok(float(br.hull) == before, "no damage while the originals are dark")
	var fake := -1
	var origs: Array = []
	for k in sl.rules.markers.size():
		if bool(sl.rules.markers[k].original):
			origs.append(k)
		elif fake < 0:
			fake = k
	d.operator.position = sl.vault.markers[fake]
	await _hold(4.0, func(): return sl.rules.heals > 0)
	ok(sl.rules.heals == 1 and float(br.hull) > before, "a reconstruction heals it")
	for k in origs:
		d.operator.position = sl.vault.markers[k]
		var n0: int = sl.rules.originals_on
		await _hold(4.0, func(): return sl.rules.originals_on > n0)
	ok(sl.rules.originals_on == 6, "the six originals lit on foot")
	br.hit(br.hull_max * 5.0)
	ok(absf(float(br.hull) / float(br.hull_max) - Rules.P2_FLOOR) < 0.01, "it holds at 33%")
	await _frames(3)
	ok(sl.rules.phase == 2 and sl._relay_targets.size() == 3, "phase III: the relays are targets")
	before = float(br.hull)
	br.hit(br.hull_max)
	ok(float(br.hull) == before, "the core is sealed")
	for t in sl._relay_targets.duplicate():
		sl._on_relay_hit(t, Rules.RELAY_HP + 1.0, false)
	ok(sl.rules.relays_down() == 3, "the three relays down")
	d.operator.position = sl.vault.verify_point
	await _hold(8.0, func(): return sl.rules.verified)
	ok(sl.rules.verified and sl.rules.core_open, "verification held: the core is open")
	br.hit(br.hull_max * 5.0)
	ok(br.dead, "the Memory Eater goes down in the open core")
	await _frames(3)
	await _skip()
	for i in 6:
		await _skip()
		if _id() == "A147A" or String(d.quest.get("mission", "")) == "147":
			break
	var p := Campaign._profile()
	ok((p.get("aftershock_done", []) as Array).has("146"), "Mission 146 done")
	ok(int(p.get("m146_anchors_restored", -1)) == 2 and String(p.get("m146_memory_eater", "")) == "contained" and bool(p.get("m146_witness_beyond", false)), "its results in the profile")
	for id in ["memory-eater", "custodians-agreement", "witness-beyond"]:
		ok((p.get("codex", {}) as Dictionary).has(id), "codex: " + id)
	ok((p.get("titles", []) as Array).has("Witness of the Origin"), "the title (one anchor lost: Witness of the Origin)")
	ok(String(d.quest.get("mission", "")) == "147" and d.slice == null, "Mission 147 begins and the vault is gone")
	ok(not d.operator.ground_at.is_null(), "the region's ground is back")

func _hostile() -> int:
	var n := 0
	for e in d.enemies.enemies:
		if e.team != 1 and e.state != Enemies.State.DOWN and e.target.alive():
			n += 1
	return n
