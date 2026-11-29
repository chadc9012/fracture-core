extends Node
## Fort Kessler OPS (fort_ops.gd) in play: the board, and each of the five scenarios won (and the ways they fail).
const FortView := preload("res://scripts/military/fort_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func run(v: Control, s: float) -> void:
	for i in int(s / 0.05):
		v._process(0.05)
		if not v.ops.active():
			return

func _ready() -> void:
	# the run pays into a profile: keep the machine's own and put it back after
	var saved := FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else ""
	var v := FortView.new()
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.set_process(false)
	v.soldier = {}
	v.controls.scripted = true
	var o = v.ops
	# the board
	v.operator.position = v.OPS_BOARD + Vector3(0, 0, 2)
	v._process(0.05)
	check("by the board: OPS BOARD", v._near == "OPS BOARD")
	v.controls._enter = true
	v._process(0.05)
	check("ENTER opens it, five scenarios", o.board_open() and o.OPS.size() == 5)
	o.close_board()

	# CONVOY AMBUSH
	o.start("convoy")
	check("CONVOY: three Humvees, two stars", o._convoy.size() == 3 and v.stars >= 2)
	var z0: float = o._convoy[0].node.position.z
	run(v, 9.0)
	check("they roll toward the gate (%.0f m)" % (o._convoy[0].node.position.z - z0), o._convoy[0].node.position.z > z0 + 10.0)
	check("they are targets for every gun", o.targets().size() == 3 and v.gunplay.targets.has(o._convoy[0].target))
	var nex0 := int(v.soldier.get("nex", 0))
	for c in o._convoy:
		c.target.take(9999.0)
	run(v, 0.5)
	check("all three stopped: won, paid, ticked", o.result == "won" and int(v.soldier.get("nex", 0)) > nex0 and o.cleared(v.soldier, "convoy"))
	o.start("convoy")
	for c in o._convoy:
		c.node.position.z = v.ROAD_END + 40.0
	run(v, 7.0)
	check("CONVOY fails when it gets away", o.result == "failed" and o.why == "The convoy got away")

	# HOLD THE TOWER
	o.start("hold")
	check("HOLD: at the tower at three stars", v.stars >= 3 and v.operator.position.distance_to(v.TOWER) < o.HOLD_R)
	run(v, 6.0)
	check("the stars hold (%d) and the clock runs" % v.stars, v.stars >= 3 and o.t < 85.0)
	v.enemies.hull = 1e9
	v.enemies.hull_max = 1e9
	o.t = 0.3
	run(v, 1.0)
	check("held to the end: won", o.result == "won")
	o.start("hold")
	v.enemies.hull = 1e9
	v.operator.position = v.TOWER + Vector3(0, 0, 80)
	run(v, 12.0)
	check("HOLD fails when you stray", o.result == "failed" and o.why == "You left the tower")

	# GHOST RECON
	o.start("ghost")
	check("GHOST: no stars, four sites", v.stars == 0 and o._sites.size() == 4)
	# the garrison far away, so only the rule is tested
	for e in v.enemies.enemies:
		e.mover.position = Vector3(400, 0, -500)
	var shots := 0
	for site in o._sites.duplicate():
		v.operator.position = site.at
		run(v, 3.4)
		if site.done:
			shots += 1
	check("four photos, no alarm: won (%d, %s %s, stars %d)" % [shots, o.result, o.why, v.stars], o.result == "won" and shots == 4 and v.stars == 0)
	o.start("ghost")
	var watcher: RefCounted = null
	for e in v.enemies.enemies:
		if e.type == "soldier" and e.target.alive():
			watcher = e
			break
	v.operator.position = Vector3(-60, 0, 0)
	watcher.mover.position = v.operator.position + Vector3(0, 0, -8)
	watcher.mover.heading = 0.0
	watcher.goal = null
	run(v, 3.0)
	check("GHOST fails when a soldier sees you", o.result == "failed" and o.why == "Spotted")

	# TANK BREAKOUT
	o.start("breakout")
	check("BREAKOUT: in the Goliath at four stars", v.rides.driving() and v.stars >= 4 and v.tank_gun.turret != null)
	v.enemies.hull = 1e9
	v.rides.car.node.position = Vector3(v.GATE_X, 0, v.ROAD_END - 5.0)
	run(v, 0.5)
	check("down the road in it: won", o.result == "won")

	# BIRD STRIKE
	o.start("bird")
	check("BIRD: inside the wire on foot", not v.rides.driving() and not v.air.flying() and v.inside_wire(v.operator.position))
	var jet: Node3D = v.air.parked[0]
	v.operator.position = jet.position + Vector3(0, 0, 4)
	v.controls._enter = true
	v._process(0.05)
	v.enemies.hull = 1e9
	v.controls.move = Vector2(0, 1)
	run(v, 2.0)
	v.controls._brake_held = true
	run(v, 3.0)
	v.controls._brake_held = false
	check("a jet stolen and airborne", v.air.airborne())
	# out over the far valley high up: the rule pays when it is 1.6 km out and still flying
	jet.position = Vector3(1700, 400, -100)
	v.air.state.y = 400.0
	run(v, 0.3)
	check("1.6 km out in the air: won", o.result == "won")

	# WASTED ends any of them
	o.start("hold")
	v.enemies.hull_max = 100.0
	v.enemies.hull = 1.0
	v.enemies._hit_operator(50.0, v.operator.position)
	check("WASTED fails the op", o.result == "failed" and o.why == "WASTED")
	var f := FileAccess.open(Gear.PROFILE, FileAccess.WRITE)
	if f:
		f.store_string(saved)
	print("fort ops play: ", "0 failed" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
