extends Node
## Plays the Burial Gates stage headless: walks from the spawn through the kerb gap onto the first landing, seals all
## three gates at their consoles, reaches the Burial Gate (clear + pay); then a full sand gauge fails and restarts.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
var v: Control
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _ready() -> void:
	v = View.new()
	v.autopilot = true
	add_child(v)
	_run()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## steer the operator toward a point with the stick (the camera faces -z: stick y is -z, x is +x)
func _walk_to(p: Vector3, max_frames := 900) -> bool:
	for i in max_frames:
		var d := Vector2(p.x - v.operator.position.x, p.z - v.operator.position.z)
		if d.length() < 0.6:
			v.controls.move = Vector2.ZERO
			return true
		var dir := d.normalized()
		var yaw: float = v.operator.cam_yaw
		# stick -> world in operator_player: forward = (-sin yaw, -cos yaw), right = (cos yaw, -sin yaw)
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var right := Vector2(cos(yaw), -sin(yaw))
		v.controls.move = Vector2(dir.dot(right), dir.dot(fwd)).limit_length(1.0)
		await get_tree().process_frame
	v.controls.move = Vector2.ZERO
	return false

func _run() -> void:
	await _frames(20)
	_check("the stage opens", v.gates.size() == 3 and v.pressure < 5.0 and not v.cleared, "%d gates" % v.gates.size())
	# walk: down the causeway to the first landing, through the kerb gap, to the console
	var c0: Vector3 = v.gates[0].console
	var reached := await _walk_to(Vector3(0, 0, c0.z))
	reached = reached and await _walk_to(c0 + Vector3(1.0, 0, 0))
	_check("walks through the kerb gap onto the first landing", reached and absf(v.operator.position.y) < 0.05, str(v.operator.position))
	await _frames(int((View.SEAL_T + 0.6) * 60))
	_check("standing at the console seals its gate", v.gates[0].sealed and v.sealed_count() == 1, "%d sealed" % v.sealed_count())
	for i in [1, 2]:
		v.operator.position = v.gates[i].console + Vector3(0.5, 0, 0)
		v.operator.velocity = Vector3.ZERO
		await _frames(int((View.SEAL_T + 0.6) * 60))
	_check("all three gates sealed", v.sealed_count() == 3, "%d sealed, pressure %.0f" % [v.sealed_count(), v.pressure])
	v.operator.position = v.set_d.end + Vector3(0, 0, 2.0)
	await _frames(10)
	_check("the Burial Gate clears the stage", v.cleared)
	# on to the Archive Corridors: the next set replaces this one
	await _frames(int(5.5 * 60))
	_check("the next stage opens", v.stage == 1 and not v.cleared and v.groups.size() == 4 and v.set_d.root.name == "MemoryStacks", "stage %d" % v.stage)
	var walked := await _walk_to(Vector3(0, 0, -6.0))
	_check("walks down the aisle", walked)
	var dropped := false
	for i in 4:
		var g: Dictionary = v.groups[i]
		v.operator.position = (g.at as Vector3) + Vector3(0, 0, 10.0)
		v.operator.velocity = Vector3.ZERO
		await _frames(6)
		if i > 0 and int(g.box) >= 0:
			dropped = true
		for e in g.spawned:
			e.target.take(99999.0)     # the line shot down, kept down as gunplay's own kill does
			e.target.down = INF
		await _frames(20)
	_check("each defender line wakes and is cleared; ambush shutters drop and lift", v.groups_done() == 4 and dropped and v.obstacles[v.obstacles.size() - 1].position.y < -100.0, "%d cleared" % v.groups_done())
	v.operator.position = v.set_d.relay
	v.operator.velocity = Vector3.ZERO
	await _frames(int((View.RELAY_T + 0.8) * 60))
	_check("holding the memory relay clears the Archive Corridors", v.cleared and v.stage == 1)
	# on to the Data Flood Chambers
	await _frames(int(5.5 * 60))
	_check("the reservoir opens", v.stage == 2 and v.nodes.size() == 3 and v.set_d.root.name == "SynthesisReservoir", "stage %d" % v.stage)
	var first: int = v.next_node()
	var wrong: int = v.order[1]
	v.operator.position = v.nodes[wrong].at
	v.operator.velocity = Vector3.ZERO
	var p0: float = v.pressure
	await _frames(int((View.FALSE_T + 0.4) * 60))
	_check("the wrong node surges the flood", v.pressure > p0 + 12.0 and not v.nodes[wrong].synced, "%.0f -> %.0f" % [p0, v.pressure])
	v.operator.position = v.set_d.vent
	v.pressure = 60.0
	var p1: float = v.pressure
	await _frames(int((View.VENT_T + 0.4) * 60))
	_check("the vent drains the flood, then cools", v.pressure < p1 - 20.0 and v.vent_cool > 0.0, "%.0f -> %.0f" % [p1, v.pressure])
	for k in 3:
		var i: int = v.next_node()
		# the fight at each node is won: its attackers are shot down as they come (a knock-back mid-sync carried the
		# operator off the platform; the stage, not the fight, is what is tested here)
		for q in int((View.SYNC_T + 0.6) * 6):
			v.operator.position = v.nodes[i].at
			v.operator.velocity = Vector3.ZERO
			for e in v.enemies.enemies:
				if e.target.alive():
					e.target.take(99999.0)
					e.target.down = INF
			await _frames(10)
	_check("the nodes synchronised in order clear the chambers", v.nodes_synced() == 3 and v.cleared and v.stage == 2 and first == v.order[0])
	_check("the floor of the reservoir: walkways at 0, the flood below", v._ground_at(0, 23.5) == 0.0 and v._ground_at(0, 2.0) == 0.0 and v._ground_at(10.0, -2.0) < -0.5)
	# a new run: a full gauge fails and restarts the stage
	v.stage = 0
	v.cleared = false
	v._restart()
	v.pressure = 99.95
	await _frames(10)
	var failed: bool = v.failed
	await _frames(int(4.5 * 60))
	_check("a full sand gauge restarts the stage", failed and not v.failed and v.pressure < 5.0 and v.sealed_count() == 0)
	print("Dungeon play: ", ok)
	get_tree().quit(0 if ok else 1)
