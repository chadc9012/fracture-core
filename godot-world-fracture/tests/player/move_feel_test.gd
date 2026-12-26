extends SceneTree
## The movement feel pass (owner, Dec 26: "the movement with everything in the game looks stiff driving walking shooting
## movement overall doesn't feel like destiny's movement or GTA's"), measured at a fixed 60 fps: the body answers the
## stick between Destiny's quickness and GTA's weight (a run in about a third of a second, a sprint stopped in under half
## without a long glide on running feet), a turn at a run arcs rather than snaps, the jump still lands, the chase camera
## sits close enough that the body fills the frame and rides the stride at a run; and a burst of fire never twitches the
## body round (a shot used to yank it 60% toward each bullet's line).
##   godot --headless --path godot-world-fracture -s tests/player/move_feel_test.gd
const Player = preload("res://scripts/player/operator_player.gd")
const DT := 1.0 / 60.0
var fails := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _body() -> Node3D:
	var p := Player.new()
	root.add_child(p)
	p.parkour = true
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	p.obstacles = [] as Array[AABB]
	p.cam_yaw = 0.0
	p.heading = PI
	return p

func sp(p) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()

func _init() -> void:
	var p := _body()
	var t := 0
	while sp(p) < Player.RUN * 0.95 and t < 300:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
		t += 1
	ok(t * DT > 0.2 and t * DT < 0.45, "from a stand to a run in %.2f s (Destiny ~0.15, GTA ~0.35; was 0.55)" % (t * DT))
	for i in 60:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
	var z0: float = p.position.z
	t = 0
	while sp(p) > 0.1 and t < 300:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
		t += 1
	var glide := absf(p.position.z - z0)
	ok(t * DT < 0.55 and glide < 1.9, "a sprint stops in %.2f s over %.1f m (was 0.62 s, 2.1 m on running feet)" % [t * DT, glide])
	# a hard 90° turn at a run: the travel swings round in an arc, the body following it, never a snap
	for i in 90:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
	var worst := 0.0
	var h_was: float = p.heading
	t = 0
	while t < 120:
		p.step(DT, Vector2(1, 0), Vector2.ZERO, false, false)
		worst = maxf(worst, absf(angle_difference(h_was, p.heading)))
		h_was = p.heading
		t += 1
	ok(worst < 0.25, "a hard turn at a run: the body turns at most %.2f rad a frame (an arc, not a snap)" % worst)
	ok(sp(p) > Player.RUN * 0.9, "and comes out of it at a run (%.1f m/s)" % sp(p))
	# the jump
	var hi := 0.0
	p.step(DT, Vector2(0, 1), Vector2.ZERO, true, false)
	t = 0
	while not p.grounded and t < 200:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false)
		hi = maxf(hi, p.position.y)
		t += 1
	ok(hi > 0.35 and p.grounded, "a running jump clears %.2f m and lands" % hi)
	# the camera: close behind, and riding the stride at a run
	var c := Camera3D.new()
	root.add_child(c)
	var q := _body()
	q.attach_camera(c)
	q.cam_yaw = 0.0
	q.heading = PI
	for i in 30:
		q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	var stand_d := c.position.distance_to(q.position + Vector3(0, 1.55, 0))
	ok(stand_d < 4.0 and stand_d > 3.0, "the chase camera sits %.1f m behind (was 4.2): the body fills more of the frame" % stand_d)
	var ys: Array = []
	for i in 120:
		q.step(DT, Vector2(0, 1), Vector2.ZERO, false, true)
		ys.append(c.position.y)
	var lo: float = ys.slice(60).min()
	var hi2: float = ys.slice(60).max()
	ok(hi2 - lo > 0.015 and hi2 - lo < 0.12, "at a sprint it rises and falls with the stride (%.0f mm)" % ((hi2 - lo) * 1000.0))
	# shooting never twitches the body: combat_hold squares it to the camera's aim smoothly
	var r := _body()
	for i in 30:
		r.step(DT, Vector2(-1, 0), Vector2.ZERO, false, false)
	var jump_max := 0.0
	var hw: float = r.heading
	for i in 90:
		if i % 6 == 0:
			r.combat_hold = 1.5        # a shot (gunplay sets this; it no longer touches the heading)
		r.step(DT, Vector2(-1, 0), Vector2.ZERO, false, false)
		# (the first fifth of a second squares the body up to the aim, quickly and smoothly; after that each shot of the
		# burst must leave it where it is)
		if i >= 15:
			jump_max = maxf(jump_max, absf(angle_difference(hw, r.heading)))
		hw = r.heading
	ok(jump_max < 0.02, "strafing through a burst, once squared up: the body holds (at most %.3f rad a frame)" % jump_max)
	ok(absf(angle_difference(r.heading, r.cam_yaw + PI)) < 0.1, "and it ends square to the aim")
	var src := FileAccess.get_file_as_string("res://scripts/combat/gunplay.gd")
	ok(not src.contains("player.heading = lerp_angle(player.heading, atan2(dir.x, dir.z), 0.6)"), "no shot yanks the body toward its bullet's line")
	print("move feel: %d failed" % fails)
	quit(1 if fails else 0)
