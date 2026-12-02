extends Node
## Plays the Glacial Crevasse Network and the Sunken Temple of Echoes headless (dungeon_play.tscn plays the Arcology):
## the Heatline's vents in order and the cold, Rimeheart's cold vents; the temple's remembered sequence (a wrong switch
## slips it), the procession's sinking stones, the Antiphon hurt only on the beat; each boss clear counts a dungeon clear.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
var v: Control
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

## n frames, and at least n/60 s of game time: the stages count seconds (dt), and headless runs as fast as it can render
## (about 144 fps on a quick box), so a bare frame count gave the seals and holds less than half their time
func _frames(n: int) -> void:
	var t := 0.0
	var k := 0
	while k < n or t < float(n) / 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1

func _clear_hostiles() -> void:
	for e in v.enemies.enemies:
		if e.target.alive():
			e.target.take(99999.0)
			e.target.down = INF

func _stand(at: Vector3, seconds: float) -> void:
	for q in int(seconds * 6.0) + 1:
		v.operator.position = at
		v.operator.velocity = Vector3.ZERO
		_clear_hostiles()
		await _frames(10)

func _open(id: String) -> void:
	if v:
		v.queue_free()
		await _frames(2)
	v = View.new()
	v.dungeon_id = id
	v.autopilot = true
	add_child(v)
	await _frames(20)

func _clears(id: String) -> int:
	return int((v.Gear.profile_load().get("dungeon_clears", {}) as Dictionary).get(id, 0))

## the traversal course before each boss: stood on its far gate (the course itself is driven in dungeon_traverse_play)
func _cross() -> void:
	_check("  the course opens before the boss", String(v._st().kind) == "traverse")
	v.course_foes = false      # (the course's fights: dungeon_traverse_play)
	for q in 4:
		v.operator.position = v.set_d.end
		v.operator.velocity = Vector3.ZERO
		await _frames(10)
	_check("  the far gate clears it", v.cleared)
	await _frames(int(5.5 * 60))

func _ready() -> void:
	_run()

func _run() -> void:
	# the picker
	var p := View.new()
	add_child(p)
	await _frames(5)
	_check("DUNGEONS opens on the picker", p.dungeon_id == "" and p.operator == null and p.get_child_count() > 0)
	p.queue_free()
	# ---- Glacial Crevasse Network
	await _open("glacial-crevasse")
	_check("the Heatline opens", v.set_d.root.name == "Heatline" and v.vents.size() == 4)
	await _frames(120)
	_check("the cold rises away from the vents", v.pressure > 1.0, "%.1f" % v.pressure)
	v.operator.position = (v.vents[1].at as Vector3)
	await _stand(v.vents[1].at, 1.2)
	_check("a vent out of order does not wake", not v.vents[1].lit)
	for i in 4:
		await _stand(v.vents[i].at, View.HEAT_T + 0.5)
	_check("the vents wake in order", v.vents_lit() == 4)
	var pr: float = v.pressure
	await _stand(v.vents[3].at, 1.0)
	_check("a lit vent's heat drives the cold back", v.pressure < pr or v.pressure == 0.0, "%.1f -> %.1f" % [pr, v.pressure])
	await _stand((v.set_d.end as Vector3) + Vector3(0, 0, 1.0), 0.4)
	_check("the thawed gate clears the Heatline", v.cleared)
	await _frames(int(5.5 * 60))
	await _cross()
	_check("Rimeheart waits in Absolute Zero", v.stage == 2 and v.boss != null and v.set_d.root.name == "AbsoluteZero")
	v._mech.vent_t = 0.0
	await _frames(10)
	_check("a cold vent wakes", v._mech.has("vent"))
	var vi: int = v._mech.vent
	pr = v.pressure
	await _stand((v.anchors[vi].at as Vector3) + Vector3(0, 0, 1.6), 2.8)
	_check("standing at the vent chokes it", not v._mech.has("vent") and v.pressure < pr, "%.1f -> %.1f" % [pr, v.pressure])
	var c0 := _clears("glacial-crevasse")
	v.boss.rules.hit(v.boss.rules.hull_max * 3.0)
	await _frames(60)
	_check("Rimeheart falls and the Crevasse is cleared", v.cleared and _clears("glacial-crevasse") == c0 + 1)
	# ---- Sunken Temple of Echoes
	await _open("temple-echoes")
	_check("the temple's memory opens", v.set_d.root.name == "TempleMemory" and v.seq.size() == 4)
	var sw: Array = v.set_d.switches
	var wrong: int = (int(v.seq[0]) + 1) % 4
	await _stand(sw[wrong].at, 0.3)
	await _stand(Vector3(0, 0, 0), 0.3)
	_check("a wrong switch slips the memory", v.seq_i == 0 and v.pressure > 12.0, "drift %.0f" % v.pressure)
	for k in 4:
		await _stand(sw[int(v.seq[k])].at, 0.3)
		await _stand(Vector3(0, 0, 0), 0.3)
		if v.cleared:
			break
	_check("the remembered order opens the way", v.cleared)
	await _frames(int(5.5 * 60))
	_check("the Drowned Procession opens", v.stage == 1 and v.rows.size() == 7)
	var row0: Dictionary = v.rows[0]
	var bad: int = (int(row0.safe) + 1) % 4
	await _stand(row0.stones[bad].at, 0.2)
	await _frames(60)
	_check("a wrong stone sinks under you", row0.stones[bad].sunk and v.operator.position.y < -0.5, str(v.operator.position))
	for r in v.rows:
		await _stand(r.stones[int(r.safe)].at, 0.3)
	_check("the safe stones hold", v.operator.position.y > -0.3)
	await _stand((v.set_d.end as Vector3), 0.4)
	_check("the far landing clears the procession", v.cleared)
	await _frames(int(5.5 * 60))
	await _cross()
	_check("the Antiphon waits in the sanctum", v.stage == 3 and v.boss != null)
	var r = v.boss.rules
	v.boss_t = 2.0     # out of step
	await _frames(2)
	var h0: float = r.hull
	r.hit(1000.0)
	var off: float = h0 - r.hull
	v.boss_t = View.BEAT_T * 3.0 + 0.1     # on the beat
	await _frames(2)
	h0 = r.hull
	r.hit(1000.0)
	var on: float = h0 - r.hull
	_check("the Antiphon is hurt on the beat, barely off it", on > off * 5.0, "on %.0f off %.0f" % [on, off])
	var c1 := _clears("temple-echoes")
	r.warded = false
	r.hit(r.hull_max * 3.0)
	await _frames(60)
	_check("the Antiphon falls and the temple is cleared", v.cleared and _clears("temple-echoes") == c1 + 1)
	print("Dungeons more play: ", ok)
	get_tree().quit(0 if ok else 1)
