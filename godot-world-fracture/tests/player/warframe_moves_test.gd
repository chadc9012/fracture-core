extends SceneTree
## Bullet jump, wall run and aim glide (operator_player.gd, owner Jan 2 "Start": Warframe's movement), headless:
##   godot --headless --path . -s tests/player/warframe_moves_test.gd
## A jump out of a slide (or a crouch) throws the body far and high along the look; an ordinary jump doesn't; sprinting
## off a ledge alongside a tall wall runs along it barely falling, a jump kicks off it; aiming in the air slows the
## fall; all three reset on landing; a bot's body (not parkour) does none of it.
const Player := preload("res://scripts/player/operator_player.gd")
const DT := 1.0 / 60.0
var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _body(at: Vector3, boxes: Array[AABB], parkour := true) -> Node3D:
	var p := Player.new()
	root.add_child(p)
	p.parkour = parkour
	p.bounds = Rect2(-300, -300, 600, 600)
	p.obstacles = boxes
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	p.cam_yaw = 0.0
	p.cam_pitch = 0.0
	p.heading = PI
	p.position = at
	return p

## runs until it lands (or t_max); returns [the furthest from the start, the highest]
func _flight(p: Node3D, move: Vector2, start: Vector3, t_max := 4.0, crouch := false) -> Array:
	var t := 0.0
	var far := 0.0
	var high := 0.0
	p.step(DT, move, Vector2.ZERO, false, true, crouch)
	while t < t_max:
		p.step(DT, move, Vector2.ZERO, false, true, false)
		t += DT
		far = maxf(far, Vector2(p.position.x - start.x, p.position.z - start.z).length())
		high = maxf(high, p.position.y)
		if p.grounded:
			break
	return [far, high, t]

func _run_up(p: Node3D, secs: float) -> void:
	var t := 0.0
	while t < secs:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
		t += DT

func _initialize() -> void:
	await process_frame
	var none: Array[AABB] = []
	# an ordinary jump at a sprint
	var a := _body(Vector3(0, 0, 0), none)
	_run_up(a, 1.5)
	var a0: Vector3 = a.position
	a.step(DT, Vector2(0, 1), Vector2.ZERO, true, true)
	var plain := _flight(a, Vector2(0, 1), a0)
	# a bullet jump out of a slide at the same sprint
	var b := _body(Vector3(50, 0, 0), none)
	_run_up(b, 1.5)
	b.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, true)      # crouch at a run: the slide
	b.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, true)
	ok(b.slide_t > 0.0, "crouching at a sprint slides")
	var b0: Vector3 = b.position
	b.cam_pitch = 0.35       # looking a little up
	b.step(DT, Vector2(0, 1), Vector2.ZERO, true, true, true)
	var bj := _flight(b, Vector2(0, 1), b0)
	ok(b.bullet_jumps == 1, "a jump out of the slide is a bullet jump")
	ok(float(bj[0]) > float(plain[0]) * 2.0 and float(bj[1]) > float(plain[1]) * 2.0, "it goes far and high: %.1f m out, %.1f m up (a plain jump: %.1f out, %.1f up)" % [bj[0], bj[1], plain[0], plain[1]])
	ok(a.bullet_jumps == 0, "an ordinary jump stays ordinary")
	# a bullet jump from a crouch, standing
	var c := _body(Vector3(100, 0, 0), none)
	for i in 10:
		c.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, true)
	c.cam_pitch = 0.8
	var c0: Vector3 = c.position
	c.step(DT, Vector2.ZERO, Vector2.ZERO, true, false, true)
	var cj := _flight(c, Vector2.ZERO, c0)
	ok(c.bullet_jumps == 1 and float(cj[1]) > 3.0, "from a crouch, looking up: straight up %.1f m" % cj[1])
	# a wall run: a long 8 m wall beside a running line off a 3 m ledge
	var ledge := AABB(Vector3(-2, 0, -2), Vector3(4, 3, 10))        # the ledge we run off (top at 3 m, ends at z -2)
	var wall := AABB(Vector3(2.5, 0, -40), Vector3(1.0, 8.0, 38))    # a tall wall to the right of the line, x 2.5..3.5
	var w := _body(Vector3(1.9, 3.0, 6.0), [ledge, wall] as Array[AABB])
	w.ground_at = func(x: float, z: float) -> float: return 3.0 if (x > -2 and x < 2 and z > -2 and z < 8) else 0.0
	var t := 0.0
	var ran_at := -1.0
	var fell_while := 0.0
	var y_at_start := 0.0
	while t < 4.0:
		w.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
		t += DT
		if w.wall_run_t > 0.0:
			if ran_at < 0.0:
				ran_at = t
				y_at_start = w.position.y
			fell_while = y_at_start - w.position.y
		if ran_at > 0.0 and w.wall_run_t <= 0.0:
			break
	ok(w.wall_runs == 1, "running off the ledge beside the wall catches it")
	ok(fell_while < 1.2, "along the wall it barely falls (%.2f m over the run)" % fell_while)
	# a kick off: a fresh run, then a jump
	var k := _body(Vector3(1.9, 3.0, 6.0), [ledge, wall] as Array[AABB])
	k.ground_at = w.ground_at
	t = 0.0
	while t < 3.0 and k.wall_run_t <= 0.0:
		k.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
		t += DT
	var x_before: float = k.position.x
	k.step(DT, Vector2(0, 1), Vector2.ZERO, true, true)
	for i in 20:
		k.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
	ok(k.wall_kicks == 1 and k.position.x < x_before - 0.8, "a jump kicks off the wall, away from it (x %.2f → %.2f)" % [x_before, k.position.x])
	# aim glide: jump, then aim — a slower fall than without
	var g1 := _body(Vector3(0, 20, 200), none)
	g1.grounded = false
	var g2 := _body(Vector3(10, 20, 200), none)
	g2.grounded = false
	g2.ads_blend = 1.0
	for i in 60:
		g1.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
		g2.ads_blend = 1.0
		g2.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(g2.position.y > g1.position.y + 3.0 and g2.aim_gliding, "aiming in the air glides: %.1f m up after a second (%.1f without)" % [g2.position.y, g1.position.y])
	for i in 200:
		g2.ads_blend = 1.0
		g2.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(g2.aim_glide_t >= Player.AIM_GLIDE_T - 0.02 or g2.grounded, "the glide runs out after %.1f s" % Player.AIM_GLIDE_T)
	# the flight suit (skywing.gd): on, it flies where you look, climbs on a jump, spends energy, drops when it's gone
	var f := _body(Vector3(0, 0, -200), none)
	for i in 10:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(f.toggle_fly() and f.flying, "the suit goes on")
	f.cam_pitch = 0.4
	var f0: Vector3 = f.position
	for i in 120:
		f.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
	ok(f.position.y > f0.y + 8.0 and Vector2(f.position.x - f0.x, f.position.z - f0.z).length() > 20.0, "two seconds looking up and forward: %.1f m up, %.1f m out" % [f.position.y - f0.y, Vector2(f.position.x - f0.x, f.position.z - f0.z).length()])
	f.cam_pitch = 0.0
	var y1: float = f.position.y
	for i in 60:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(absf(f.position.y - y1) < 3.5, "hands off, it slows to a hover (%.2f m drift)" % (f.position.y - y1))
	var y2: float = f.position.y
	f.step(DT, Vector2.ZERO, Vector2.ZERO, true, false)
	for i in 30:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(f.position.y > y2 + 0.5 and f.bullet_jumps == 0, "a jump climbs (not a bullet jump)")
	ok(f.fly_energy < 100.0 - Player.FLY_DRAIN * 3.0, "it spends energy (%.0f left)" % f.fly_energy)
	f.fly_energy = 0.5
	for i in 10:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(not f.flying, "out of energy it drops")
	var fall_t := 0
	while not f.grounded and fall_t < 900:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
		fall_t += 1
	for i in 120:
		f.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(f.grounded and f.fly_energy > 30.0 and f.toggle_fly(), "landed, the energy refills (%.0f) and it can go again" % f.fly_energy)
	var bf := _body(Vector3(210, 0, 0), none, false)
	ok(not bf.toggle_fly(), "a bot's body can't fly")
	# a bot's body (not the player's) does none of it
	var bot := _body(Vector3(200, 0, 0), none, false)
	_run_up(bot, 1.0)
	bot.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, true)
	bot.step(DT, Vector2(0, 1), Vector2.ZERO, true, true, true)
	ok(bot.bullet_jumps == 0, "a bot's body never bullet jumps")
	print("warframe moves test: %d failed" % fails)
	quit(0 if fails == 0 else 1)
