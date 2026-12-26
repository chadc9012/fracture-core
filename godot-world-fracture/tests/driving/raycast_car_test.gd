extends SceneTree
## The owner's raycast-suspension car (Dec 26, driving/raycast_car_controller.gd, his code unchanged) under the player's
## car (driving/raycast_rig.gd): it settles on its four springs, the drawn car sits on the road, the throttle pulls it up to
## the car's top speed and no further, the wheel turns it, his chassis rolls out of a hard corner and squats under the
## brakes, the drift kick (brake with the wheel over at speed) slides the tail out at a held angle without spinning, a wall
## stops it, and a move the game makes itself (a race's grid) carries the body with it.
##   godot --headless --path godot-world-fracture -s tests/driving/raycast_car_test.gd
const StreetCar = preload("res://scripts/driving/street_car.gd")
const DT := 1.0 / 60.0
var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _initialize() -> void:
	_run.call_deferred()

func _frames(car, n: int, thr: float, steer: float, brake: float, watch := Callable()) -> void:
	for i in n:
		car.step(DT, thr, steer, brake)
		await physics_frame
		if watch.is_valid():
			watch.call()

func _run() -> void:
	Engine.physics_ticks_per_second = 60
	var world := Node3D.new()
	root.add_child(world)
	var node := Node3D.new()
	world.add_child(node)
	var car = StreetCar.new(node, "test", { "max_speed": 30.0, "acceleration": 9.0, "steering": 1.0, "braking": 12.0 })
	car.bounds = Rect2(-400, -400, 800, 800)
	car.obstacles = [] as Array[AABB]
	car.use_raycast(world)
	ok(car.rig != null and car.rig.body.get_script() == preload("res://scripts/driving/raycast_car_controller.gd"), "the player's car runs on the owner's raycast_car_controller.gd")
	await _frames(car, 90, 0.0, 0.0, 0.0)
	var b: RigidBody3D = car.rig.body
	ok(absf(b.linear_velocity.y) < 0.2 and car.rig.grounded(), "it settles on its four springs (%.2f m/s vertical)" % b.linear_velocity.y)
	ok(absf(node.position.y) < 0.12, "the drawn car sits on the road (%.2f m)" % node.position.y)
	var t := 0
	while car.speed < 20.0 and t < 600:
		await _frames(car, 1, 1.0, 0.0, 0.0)
		t += 1
	ok(car.speed >= 20.0 and t * DT < 5.0, "the throttle pulls it to 72 km/h in %.1f s" % (t * DT))
	await _frames(car, 420, 1.0, 0.0, 0.0)
	ok(car.speed < 33.5 and car.speed > 26.0, "and holds about its top speed (%.1f of 30 m/s)" % car.speed)
	# slow to town speed, then a hard corner
	t = 0
	while car.speed > 14.0 and t < 600:
		await _frames(car, 1, -1.0, 0.0, 1.0)
		t += 1
	var yaw0: float = node.rotation.y
	var roll_max := [0.0]
	var up_min := [1.0]
	await _frames(car, 60, 0.6, 1.0, 0.0, func():
		# the lean you see: the drawn car's roll about its nose (his chassis roll on the body's own lean on its springs)
		var bb: Basis = node.global_transform.basis
		roll_max[0] = maxf(roll_max[0], absf(asin(clampf(bb.x.y, -1.0, 1.0))))
		up_min[0] = minf(up_min[0], car.rig.body.global_transform.basis.y.y))
	var turned := angle_difference(yaw0, node.rotation.y)
	ok(turned > 0.5, "full left lock at town speed turns it %.0f° in a second" % rad_to_deg(turned))
	ok(roll_max[0] > 0.03 and up_min[0] > 0.9, "it leans out of the corner (%.1f°) and stays on its wheels" % rad_to_deg(roll_max[0]))
	ok(car.steer_s > 0.5, "the street car reads his wheel (%.2f of full lock)" % car.steer_s)
	# straighten, speed up, then the drift kick
	await _frames(car, 150, 1.0, 0.0, 0.0)
	var slip_max := [0.0]
	await _frames(car, 15, 0.6, 1.0, 1.0, func(): slip_max[0] = maxf(slip_max[0], car.slip_angle()))
	await _frames(car, 25, 0.6, 0.6, 0.0, func(): slip_max[0] = maxf(slip_max[0], car.slip_angle()))
	ok(slip_max[0] > deg_to_rad(8.0), "the drift kick (brake with the wheel over at speed) slides the tail out (%.0f° of slip)" % rad_to_deg(slip_max[0]))
	ok(slip_max[0] < deg_to_rad(80.0), "a controlled slide on the throttle, not a spin")
	await _frames(car, 100, 0.8, 0.0, 0.0)
	ok(car.slip_angle() < deg_to_rad(10.0) and car.speed > 5.0, "let go of the brake and the rear grips again (%.0f°, %.0f km/h)" % [rad_to_deg(car.slip_angle()), car.speed * 3.6])
	await _frames(car, 60, 0.0, 0.0, 0.0)
	# a move the game makes itself: a race puts the car on its grid
	node.position = Vector3(0, 0, -250)
	node.rotation = Vector3(0, 0, 0)
	car.speed = 0.0
	await _frames(car, 30, 0.0, 0.0, 0.0)
	ok(node.position.distance_to(Vector3(0, 0, -250)) < 1.0 and absf(car.speed) < 0.5, "the race's grid carries the body with it (%.1f m off)" % node.position.distance_to(Vector3(0, 0, -250)))
	# a wall ahead at z -330
	car.obstacles = [AABB(Vector3(-20, 0, -330), Vector3(40, 4, 4))] as Array[AABB]
	var hits0: int = car.hits
	await _frames(car, 360, 1.0, 0.0, 0.0)
	ok(node.position.z > -330.0 and absf(car.speed) < 6.0, "the wall stops it (nose at z %.1f, %.1f m/s)" % [node.position.z - 2.1, car.speed])
	ok(car.hits > hits0, "and the street counts the knock")
	car.drop_raycast()
	await process_frame
	ok(car.rig == null and not Input.is_action_pressed("accelerate"), "getting out frees the body and lets go of the pedals")
	print("raycast car: %d failed" % fails)
	quit(1 if fails else 0)
