extends SceneTree
## Open-world activities (world/activities.gd + activities_view.gd; owner, Dec 3: "open world" → part 3). The rules on
## their own (shards, a full set's title, jumps, job pay, freerun medals), then on Neon City's avenue: the shards and
## ramps are out, walking onto a shard takes it, a ramp hit fast flies the car and the landing pays, the courier kiosk
## gives a drop that pays, a fare hails the car and pays at the drop, the freerun sign runs a checkpoint course.
##   godot --headless --path godot-world-fracture --script res://tests/world/activities_test.gd
const Act := preload("res://scripts/world/activities.gd")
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

func _run() -> void:
	# ---- the rules
	var spots := Act.shard_spots("neon", Vector2(-900, 900), 8.0)
	ok(spots.size() == 12 and spots == Act.shard_spots("neon", Vector2(-900, 900), 8.0), "twelve shards a city, always in the same places")
	var p := { "nex": 0 }
	ok(int(Act.take_shard(p, "neon", 3).nex) == 75 and Act.take_shard(p, "neon", 3).is_empty(), "a shard pays once")
	for i in 12:
		Act.take_shard(p, "neon", i)
	ok("Shard Seeker" in (p.titles as Array) and int(p.nex) == 12 * 75 + 1500, "the full set: the bonus and the title")
	ok(Act.kick(15.0) == 0.0 and Act.kick(25.0) > 4.0, "too slow for the ramp: no flight; fast: up it goes")
	var j := Act.land_jump(p, "neon", 0, 42.0)
	ok(int(j.nex) == 300 and int(Act.land_jump(p, "neon", 0, 30.0).nex) == 0 and float(Act.state(p).best_jump) == 42.0, "a jump pays once; the longest is kept")
	ok(Act.job_pay("courier", 300.0, 10.0) == 150 + 240 + 40, "courier pay: base, distance, seconds left")
	ok(Act.job_pay("taxi", 300.0, 0.0, 0) > Act.job_pay("taxi", 300.0, 0.0, 3), "a smooth ride tips better than a rough one")
	var f := Act.finish_run(p, "neon", 30.0)
	ok(String(f.medal) == "gold" and int(f.nex) == 350, "a 30 s freerun: gold, 350")
	ok(int(Act.finish_run(p, "neon", 31.0).nex) == 0 and String(Act.finish_run(p, "neon", 70.0).medal) == "", "a medal pays once; too slow, none")

	# ---- on Neon City's avenue
	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	var fresh := Gear.profile_load()
	fresh.erase("activities")
	fresh.nex = 1000
	Gear.profile_save(fresh)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.creator:
		main._close_creator()
	main._open_street(true, "neon", true)
	await frames(10)
	var st = main.street
	var av = st.activities if st else null
	ok(av != null and av.shards.size() == 12 and av.ramps.size() == 3, "the street has its shards and ramps")
	if av == null:
		_done(kept)
		return
	st.controls.scripted = true
	for e in st.enemies.enemies.duplicate():
		st.enemies.remove(e)
	# a shard
	var sh: Node3D = av.shards[0].node
	st.operator.position = Vector3(sh.position.x, 0.18, sh.position.z)
	await frames(3)
	ok(av.shards.size() == 11 and Act.shards_found(Gear.profile_load(), "neon").size() == 1, "walking onto a shard takes it")
	# the courier kiosk
	ok(st._door_spots.any(func(d: Dictionary) -> bool: return String(d.id) == "act:courier"), "the courier kiosk is a door spot")
	st.operator.position = Vector3(-10.6, 0.18, 48.0)
	st._enter_door("act:courier")
	await frames(2)
	ok(av.job.get("kind", "") == "courier" and float(av.job.dist) >= 150.0, "a courier job: a drop %.0f m off" % float(av.job.get("dist", 0)))
	var nex0 := int(Gear.profile_load().nex)
	st.operator.position = Vector3((av.job.at as Vector3).x, 0.18, (av.job.at as Vector3).z)
	await frames(3)
	ok(av.job.is_empty() and int(Gear.profile_load().nex) > nex0, "at the drop: delivered, paid (+%d)" % (int(Gear.profile_load().nex) - nex0))
	# a stunt jump: into a car, onto the ramp at speed
	var road: Node3D = null
	for pc in st.parked:
		if is_instance_valid(pc) and pc.visible and not bool(pc.get_meta("locked", false)):
			road = pc
			break
	ok(road != null, "a car to drive")
	if road:
		st.enter_car(road)
		var car = st.driving_car
		var rp: Dictionary = av.ramps[0]
		var lip: Vector3 = rp.pos
		car.node.position = Vector3(lip.x, 0, lip.z - float(rp.dir) * 0.5)
		car.node.rotation = Vector3(0, 0.0 if float(rp.dir) < 0.0 else PI, 0)
		car.speed = 30.0
		av._step_ramps(car)     # the frame it crosses the lip at 30 m/s
		ok(car.airborne(), "a ramp hit fast: the car flies")
		for i in 600:
			await process_frame
			if not car.airborne():
				break
		await frames(2)
		ok(int(Act.state(Gear.profile_load()).jumps.get("neon", []).size()) == 1 and float(Act.state(Gear.profile_load()).best_jump) > 5.0, "the landing pays and the length is kept (%.0f m)" % float(Act.state(Gear.profile_load()).best_jump))
		# a fare
		car.speed = 0.0
		car.node.position = Vector3(3.0, 0, 0.0)
		car.node.rotation = Vector3(0, PI, 0)
		var hailed := false
		for k in 40:
			await process_frame
			car.node.position = Vector3(3.0, 0, 0.0)
			if av.hail(car):
				hailed = true
				break
		ok(hailed, "a fare hails up ahead")
		if not hailed:
			_done(kept)
			return
		var w = av.job.walker
		car.node.position = w.mover.position + Vector3(0, 0, 3)
		await frames(3)
		ok(av.job.get("stage", "") == "drop" and not w.mover.visible, "stopped beside them: they get in")
		var n1 := int(Gear.profile_load().nex)
		car.node.position = av.job.at
		await frames(3)
		ok(av.job.is_empty() and int(Gear.profile_load().nex) > n1 and w.mover.visible, "at their stop: the fare pays (+%d) and gets out" % (int(Gear.profile_load().nex) - n1))
		st.exit_car()
		await frames(3)
	# a freerun
	if st.driving_car == null:
		st.operator.position = Vector3(-10.6, 0.18, 110.0)
		st._enter_door("act:freerun")
		await frames(2)
		ok(not av.run.is_empty() and (av.run.pos as Array).size() == 8, "the freerun sign: eight checkpoints")
		for k in 8:
			var pp: Vector3 = av.run.pos[k]
			st.operator.position = Vector3(pp.x, 0.18, pp.z)
			await frames(2)
		ok(av.run.is_empty() and String(Act.state(Gear.profile_load()).medals.get("neon", "")) == "gold", "all eight fast: gold")
	else:
		ok(false, "out of the car for the freerun")
	_done(kept)

func _done(kept: Variant) -> void:
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Activities test: %s" % ("true" if failed == 0 else "%d failed" % failed))
	quit(0 if failed == 0 else 1)
