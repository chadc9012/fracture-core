extends Node
## The five dungeons beyond the first three (owner, Dec 1: "Should be more than three dungeons"): each one played
## start to finish headless — every stage solved the way a player would (stand at the objective, the fight around it
## won), each boss brought down — checking the land's look is on, every stage clears, and the clear is counted.
## The mechanics themselves are checked stage by stage in dungeon_play.tscn and dungeon_more_play.tscn.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
var v: Control
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _clear_hostiles() -> void:
	for e in v.enemies.enemies:
		if e.target.alive():
			e.target.take(99999.0)
			e.target.down = INF

## game time, not frames: headless runs as fast as it can render (about 144 fps here, 1/60 on a slower box), and the
## stages count seconds (dt), so a count of frames gave the relay and the seals less than half the time they need
func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()

func _stand(at: Vector3, seconds: float) -> void:
	var t := 0.0
	while true:
		v.operator.position = at
		v.operator.velocity = Vector3.ZERO
		v._safe = at
		_clear_hostiles()
		for k in 10:
			await get_tree().process_frame
			t += get_process_delta_time()
		if t >= seconds:
			break

func _solve() -> void:
	match String(v._st().kind):
		"gates":
			for g in v.gates:
				await _stand((g.console as Vector3) + Vector3(0.5, 0, 0), View.SEAL_T + 0.6)
			await _stand((v.set_d.end as Vector3) + Vector3(0, 0, 2.0), 0.4)
		"groups":
			for g in v.groups:
				await _stand((g.at as Vector3) + Vector3(0, 0, 10.0), 0.4)
			await _stand(v.set_d.relay, View.RELAY_T + 0.8)
		"nodes":
			for k in 3:
				await _stand(v.nodes[v.next_node()].at, View.SYNC_T + 0.6)
		"vents":
			for vt in v.vents:
				await _stand(vt.at, View.HEAT_T + 0.5)
			await _stand((v.set_d.end as Vector3) + Vector3(0, 0, 1.0), 0.4)
		"procession":
			for r in v.rows:
				await _stand(r.stones[int(r.safe)].at, 0.3)
			await _stand(v.set_d.end, 0.4)
		"sequence":
			for k in v.seq.size():
				await _stand(v.set_d.switches[int(v.seq[k])].at, 0.3)
				if v.cleared:
					break
				await _stand(Vector3(0, 0, 0), 0.3)
		"shaft":
			for a in v.anchors:
				await _stand((a.at as Vector3) + Vector3(0, 0, 1.2), View.ANCHOR_T + 0.6)
			var last: Dictionary = v.lifts[3]
			var cen: Vector2 = (last.rect as Rect2).get_center()
			for q in 140:
				if v.cleared:
					break
				if q < 3:
					v.operator.position = Vector3(cen.x, float(last.y), cen.y)
					v.operator.velocity = Vector3.ZERO
				_clear_hostiles()
				await _wait(10.0 / 60.0)
		"traverse":
			v.course_foes = false      # (the course's fights: dungeon_traverse_play)
			await _stand(v.set_d.end, 0.4)
		"boss":
			var r = v.boss.rules
			r.warded = false
			r.hit(r.hull_max * 3.0)
			await _wait(1.0)

func _ready() -> void:
	_run()

func _run() -> void:
	for id in ["blackout-stacks", "rootvault", "pressure-halls", "cinder-forge", "stormspire"]:
		if v:
			v.queue_free()
			await _frames(2)
		v = View.new()
		v.dungeon_id = id
		v.autopilot = true
		add_child(v)
		await _frames(20)
		var d: Dictionary = View.dungeon(id)
		var c0 := int((v.Gear.profile_load().get("dungeon_clears", {}) as Dictionary).get(id, 0))
		_check("%s opens in its land's look" % d.name, v.set_d.env.fog == Sets.THEMES[String(d.theme)].env.fog)
		var stages: Array = d.stages
		for i in stages.size():
			await _solve()
			_check("  %s · %s clears" % [d.name, stages[i].name], v.cleared and v.stage == i, "stage %d, cleared %s" % [v.stage, v.cleared])
			if i + 1 < stages.size():
				await _wait(5.5)
				_check("  %s · %s opens" % [d.name, stages[i + 1].name], v.stage == i + 1 and not v.cleared and (String(stages[i + 1].kind) != "boss" or v.boss != null))
		var c1 := int((v.Gear.profile_load().get("dungeon_clears", {}) as Dictionary).get(id, 0))
		_check("%s is cleared and counted" % d.name, c1 == c0 + 1, "%d -> %d" % [c0, c1])
	print("Dungeon lands play: ", ok)
	get_tree().quit(0 if ok else 1)
