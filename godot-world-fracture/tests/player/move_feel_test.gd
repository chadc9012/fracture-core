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
	# the owner's game-feel rig (his game_feel_rig.gd) rides the camera and the gun in hand
	ok(q.feel_rig != null and q.feel_rig.get_script() == preload("res://scripts/player/game_feel_rig.gd"), "the operator carries the owner's game_feel_rig.gd")
	ok(q.feel_fov > 6.0, "at a sprint his rig widens the view (%.1f° of his 9)" % q.feel_fov)
	for i in 60:
		q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(q.feel_fov < 1.0, "and eases it back at a stand (%.1f°)" % q.feel_fov)
	q.feel_rig.add_shot_recoil()
	q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	var g1: Transform3D = q.feel_gun()
	ok(g1.origin.z > 0.03 and g1.basis.get_euler().x > 0.02, "a shot kicks the gun back %.0f mm and its muzzle up %.1f°" % [g1.origin.z * 1000.0, rad_to_deg(g1.basis.get_euler().x)])
	for i in 18:
		q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(q.feel_gun().origin.z < g1.origin.z * 0.1, "and his spring brings it home in 0.3 s")
	q.add_shake(0.8)
	var moved := 0.0
	var base_at := c.position
	for i in 6:
		q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
		moved = maxf(moved, absf(q.feel_rig._shake_trauma))
	ok(moved > 0.5, "a blast on foot goes to his trauma shake (%.2f)" % moved)
	for i in 60:
		q.step(DT, Vector2.ZERO, Vector2.ZERO, false, false)
	ok(q.feel_rig._shake_trauma < 0.01, "which dies away within a second")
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
	# air control (the owner's game_feel_rig notes: 0.25–0.4): mid-jump, the stick pushes sideways a third as hard
	var ga := _body()
	var gb := _body()
	gb.position = Vector3(10, 0, 0)
	for i in 3:
		gb.step(DT, Vector2.ZERO, Vector2.ZERO, i == 1, false)
	ok(not gb.grounded, "the jumper is off the ground")
	for i in 6:
		ga.step(DT, Vector2(1, 0), Vector2.ZERO, false, false)
		gb.step(DT, Vector2(1, 0), Vector2.ZERO, false, false)
	ok(not gb.grounded and sp(gb) < sp(ga) * 0.45 and sp(gb) > sp(ga) * 0.2,
		"mid-air the stick moves the operator %.0f%% as fast as on the ground (%.2f vs %.2f m/s)" % [sp(gb) / maxf(sp(ga), 0.001) * 100.0, sp(gb), sp(ga)])
	print("move feel: %d failed" % fails)
	quit(1 if fails else 0)
