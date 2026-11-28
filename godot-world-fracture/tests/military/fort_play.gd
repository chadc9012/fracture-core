extends Node
## Fort Kessler's rules in play: calm outside the wire, a warning then a star past the gate, a kill adds stars, the
## garrison turns hostile and reinforces, jets come at four stars, and getting away unseen loses them.
const FortView := preload("res://scripts/military/fort_view.gd")
var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	var v := FortView.new()
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.set_process(false)
	v.soldier = {}     # a civilian, whatever the save on this machine says (army.gd)
	v.controls.scripted = true
	var hostile := func() -> int:
		var n := 0
		for e in v.enemies.enemies:
			if e.type == "soldier" and e.target.alive() and e.team != v.enemies.operator_team:
				n += 1
		return n
	check("a garrison stands at the base (%d)" % v._alive_soldiers(), v._alive_soldiers() >= 12)
	check("vehicles to drive (%d)" % v.rides.parked.size(), v.rides.parked.size() >= 3)
	for i in 100:
		v._process(0.05)
	check("outside the wire: no stars, nobody hostile", v.stars == 0 and hostile.call() == 0 and v.enemies.hull > 0.0)
	v.operator.position = Vector3(-200, 0, 240)
	for i in 60:
		v._process(0.05)
	check("past the gate: warned, not yet starred", v.stars == 0 and v._warn > 2.0)
	for i in 100:
		v.operator.position = Vector3(-200, 0, 240)
		v._process(0.05)
	check("loitering: one star, the garrison turns (%d hostile)" % hostile.call(), v.stars >= 1 and hostile.call() >= 10)
	var sol: RefCounted = null
	var best := INF
	for e in v.enemies.enemies:
		if e.type == "soldier" and e.target.alive() and e.mover.position.distance_to(v.operator.position) < best:
			best = e.mover.position.distance_to(v.operator.position)
			sol = e
	v.enemies._last_hitter.erase(sol)
	sol.target.take(9999.0)
	for i in 4:
		v._process(0.05)
	check("a soldier put down: two stars (%d)" % v.stars, v.stars >= 2)
	v.enemies.hull = 1e9
	v.enemies.hull_max = 1e9
	for i in 300:
		v.operator.position = Vector3(-200, 0, 240)
		v._process(0.05)
	check("reinforcements come (%d hostile)" % hostile.call(), hostile.call() >= 8)
	v._raise(4, "test")
	v._jet_t = 0.1
	for i in 10:
		v._process(0.05)
	check("four stars: a jet comes in", v._jets.size() >= 1)
	# away: outside the wire, out of everyone's sight
	for i in 1200:
		v.operator.position = Vector3(-600, 0, 440)
		v._process(0.05)
	check("away and unseen: they lose you (%d)" % v.stars, v.stars == 0 and hostile.call() == 0)
	# a jet off the apron: in, down the runway, up, the cannon, back down and out
	check("apron fighters to steal (%d)" % v.air.parked.size(), v.air.parked.size() >= 3)
	var jet: Node3D = v.air.parked[0]
	v.operator.position = jet.position + Vector3(0, 0, 4)
	v.controls._enter = true
	v._process(0.05)
	check("ENTER by a jet: flying it, three stars", v.air.flying() and v.stars >= 3)
	var start := jet.position
	v.controls.move = Vector2(0, 1)
	for i in 40:
		v._process(0.05)
	check("throttle: rolling (%.0f m/s)" % v.air.state.speed, v.air.state.speed > 30.0)
	v.controls._brake_held = true
	v.controls.move = Vector2(-0.6, 0.3)     # climbing, banked round inside the valley
	for i in 60:
		v._process(0.05)
	check("UP past takeoff speed: airborne (%.0f m)" % jet.position.y, v.air.airborne() and jet.position.y > 10.0 and not v.air.crashed)
	v.controls._brake_held = false
	var sol2: RefCounted = null
	for e in v.enemies.enemies:
		if e.type == "soldier" and e.target.alive():
			sol2 = e
			break
	if sol2:
		# put a soldier right under the gun line and fire
		var f := Vector3(-sin(v.air.state.yaw), 0, -cos(v.air.state.yaw))
		sol2.mover.position = jet.position + f * 60.0 + Vector3(0, -jet.position.y, 0)
		v.air.state.pitch = atan2(-(jet.position.y - 1.0), 54.0)
		var hp: float = sol2.target.hp + sol2.target.shield
		v.air._fire(f, [sol2], v.gunplay.spark)
		check("the cannon hits what is under the nose", sol2.target.hp + sol2.target.shield < hp)
	check("it flew (%.0f m from the apron)" % jet.position.distance_to(start), jet.position.distance_to(start) > 150.0)
	# the ranges are solid: a jet flown into a slope is a crash
	var ridge := Vector3(0, 0, -100) + Vector3(1, 0, 0) * 1500.0
	check("the ranges stand above the valley (%.0f m)" % v.terrain(ridge.x, ridge.z), v.terrain(ridge.x, ridge.z) > 50.0 and v.terrain(0, 0) == 0.0)
	# back down: no throttle, descend, wait for the wheels
	v.controls.move = Vector2(0, -1)
	v.controls._sprint_held = true
	for i in 400:
		v._process(0.05)
		if not v.air.airborne() and v.air.flying() and absf(v.air.state.speed) < 4.0:
			break
	v.controls._sprint_held = false
	v.controls.move = Vector2.ZERO
	if v.air.flying():
		v.controls._enter = true
		v._process(0.05)
	check("landed and out (crashed: %s)" % str(v.air.crashed), not v.air.flying() and v.operator.rig.visible)
	# the Humvee's roof minigun
	var hv: Node3D = null
	for c in v.rides.parked:
		if c.get_meta("minigun", false):
			hv = c
			break
	check("a Humvee with a minigun to drive", hv != null)
	if hv:
		v.operator.position = hv.position + Vector3(2, 0, 0)
		v.controls._enter = true
		v._process(0.05)
		check("in the Humvee, the CANNON button armed", v.rides.driving() and v.controls.armed_vehicle)
		var sol3: RefCounted = null
		for e in v.enemies.enemies:
			if e.type == "soldier" and e.target.alive() and e.team != v.enemies.operator_team:
				sol3 = e
				break
		if sol3 == null:
			v._raise(2, "test")
			for e in v.enemies.enemies:
				if e.type == "soldier" and e.target.alive():
					sol3 = e
					break
		v.controls._cannon_held = true
		var hp0 := 0.0
		for i in 30:
			var f: Vector3 = -v.cam.global_transform.basis.z
			sol3.mover.position = hv.position + Vector3(f.x, 0, f.z).normalized() * 30.0
			if i == 0:
				hp0 = sol3.target.hp + sol3.target.shield
			v._process(0.05)
		v.controls._cannon_held = false
		check("the minigun spins up and cuts down what it is aimed at (%d hits)" % v._mg_hits, v._mg_hits >= 3 and (not sol3.target.alive() or sol3.target.hp + sol3.target.shield < hp0))
		v.controls._cannon_held = true
		for i in 140:
			v._process(0.05)
		v.controls._cannon_held = false
		check("held too long, it overheats and stops", v._mg_jam > 0.0 or v._mg_heat > 0.9)
		v.controls.move = Vector2.ZERO
		v.controls._enter = true
		v._process(0.05)
		check("out of the Humvee, the gun off", not v.rides.driving() and not v.controls.armed_vehicle)
	# the Goliath: turret, cannon, missiles
	var tk: Node3D = null
	for c in v.rides.parked:
		if String(c.get_meta("vehicle", "")) == "goliath-tank":
			tk = c
			break
	check("a drivable Goliath in the motor pool", tk != null)
	if tk:
		v.operator.position = tk.position + Vector3(3, 0, 0)
		v.controls._enter = true
		v._process(0.05)
		check("in the tank: the turret split off, guns armed, three stars", v.rides.driving() and v.tank_gun.turret != null and v.controls.armed_vehicle and v.stars >= 3)
		for i in 40:
			v._process(0.05)      # the turret swings to the camera
		var foe: RefCounted = null
		for e in v.enemies.enemies:
			if e.type == "soldier" and e.target.alive() and e.team != v.enemies.operator_team:
				foe = e
				break
		var booms: Array = []
		v.gunplay.ordnance.exploded.connect(func(at: Vector3, r: float): booms.append(at))
		v.controls._cannon_held = true
		v._process(0.05)
		v.controls._cannon_held = false
		check("CANNON: a shell away (%d)" % v.tank_gun.shots, v.tank_gun.shots == 1 and v.tank_gun.cannon_cd > 1.0)
		for i in 40:
			v._process(0.05)
		check("it bursts where the sight is (%d blasts)" % booms.size(), booms.size() >= 1)
		if foe and booms.size() >= 1:
			# a soldier standing where the last one burst: the second shell, after the reload, lands on him
			var hp1: float = foe.target.hp + foe.target.shield
			v.controls._cannon_held = true
			for i in 6:
				foe.mover.position = Vector3(booms[0].x, 0, booms[0].z)
				v._process(0.05)
			v.controls._cannon_held = false
			for i in 30:
				if foe.target.alive():
					foe.mover.position = Vector3(booms[0].x, 0, booms[0].z)
				v._process(0.05)
			check("the shell lands and hurts what it hits", v.tank_gun.shots == 2 and (not foe.target.alive() or foe.target.hp + foe.target.shield < hp1))
		v.controls._missiles = true
		v._process(0.05)
		check("MISSILES: the pod empties and reloads", v.tank_gun.missiles_left == 0 and v.tank_gun.missile_cd > 6.0)
		v.controls.move = Vector2.ZERO
		v.controls._enter = true
		v._process(0.05)
		check("out of the tank", not v.rides.driving() and not v.controls.armed_vehicle)
	print("fort play: ", "0 failed" if ok else "FAILED")
	get_tree().quit()
