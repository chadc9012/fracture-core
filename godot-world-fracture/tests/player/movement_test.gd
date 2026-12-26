extends SceneTree
## The movement pass (Nov 28, owner: "lets work on combat and movement"): the operator's own body (`parkour`) stands on box
## tops, crouches low enough to hide behind waist-high cover, slides out of a sprint, vaults low cover and mantles onto
## ledges; walkers and bots (no `parkour`) keep walking the ground as before.
const Player = preload("res://scripts/player/operator_player.gd")
const DT := 1.0 / 60.0

var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _body(boxes: Array[AABB]) -> Node3D:
	var p := Player.new()
	root.add_child(p)
	p.parkour = true
	p.bounds = Rect2(-20, -60, 40, 120)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	p.obstacles = boxes
	p.position = Vector3.ZERO
	p.cam_yaw = 0.0   # stick up walks toward -z
	return p

## walks forward until the body is within `gap` of the face at z = `face` (or 240 frames pass)
func _walk_to(p: Node3D, face: float, gap := 0.25) -> void:
	for i in 240:
		if p.position.z - Player.RADIUS - face <= gap:
			return
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false, false)

## stick input for `frames` frames; returns the highest the feet went
func _run(p: Node3D, frames: int, move: Vector2, jump_at := -1, sprint := false, crouch := false) -> float:
	var hi: float = p.position.y
	for i in frames:
		p.step(DT, move, Vector2.ZERO, i == jump_at, sprint, crouch)
		hi = maxf(hi, p.position.y)
	return hi

func _init() -> void:
	# --- box tops are floors: a 0.3 m step-up box is stood on, and walking off its far edge drops back to the ground
	var p := _body([AABB(Vector3(-2, 0, -6), Vector3(4, 0.3, 2))])
	_run(p, 70, Vector2(0, 1))
	var on_top: bool = absf(p.position.y - 0.3) < 1e-3 and p.position.z < -4.2
	_run(p, 80, Vector2(0, 1))
	_check("stands on a low box, steps off it", on_top and p.position.z < -8.0 and absf(p.position.y) < 1e-3 and p.grounded, str(p.position))
	p.queue_free()

	# --- crouch: the crouch walk speed, and the aim height drops so a 1 m box hides the body
	p = _body([])
	var stand_aim: float = p.aim_y()
	_run(p, 90, Vector2(0, 1), -1, false, true)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	_check("crouch walks at CROUCH_SPEED and lowers the aim", absf(v - Player.CROUCH_SPEED) < 0.05 and p.crouched and p.aim_y() < 0.7 and stand_aim > 1.0, "v %.2f aim %.2f" % [v, p.aim_y()])
	# a sprint stands it back up
	_run(p, 60, Vector2(0, 1), -1, true, true)
	_check("a sprint stands the crouch up", not p.crouched and Vector2(p.velocity.x, p.velocity.z).length() > Player.RUN, str(p.velocity))
	p.queue_free()

	# --- slide: crouch pressed at a sprint carries the body faster than the sprint and ends in the crouch
	p = _body([])
	_run(p, 60, Vector2(0, 1), -1, true, false)
	var z0: float = p.position.z
	p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, true)
	var started: bool = p.sliding()
	var v0 := Vector2(p.velocity.x, p.velocity.z).length()
	var low: float = p.aim_y()
	_run(p, int(Player.SLIDE_T / DT) + 4, Vector2(0, 1), -1, false, true)
	var slid: float = z0 - p.position.z
	_check("crouch at a sprint slides", started and v0 > Player.SPRINT and low < 0.6 and slid > 3.5 and not p.sliding() and p.crouched, "v0 %.2f slid %.2f m" % [v0, slid])
	p.queue_free()

	# --- a slide into a wall stops there
	p = _body([AABB(Vector3(-3, 0, -8.5), Vector3(6, 3, 1))])
	_run(p, 70, Vector2(0, 1), -1, true, false)
	p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, true)
	_run(p, 60, Vector2(0, 1), -1, false, true)
	_check("a slide ends against a wall", not p.sliding() and absf(p.position.z - (-7.5 + Player.RADIUS)) < 0.02, str(p.position))
	p.queue_free()

	# --- vault: JUMP at a 1 m crate 0.6 m deep goes over it and lands on the far side
	p = _body([AABB(Vector3(-1.5, 0, -5.6), Vector3(3, 1.0, 0.6))])
	_walk_to(p, -5.0)
	var front: float = p.position.z
	var hi := _run(p, 2, Vector2(0, 1), 0)
	var vaulting: bool = p.traverse == "vault"
	hi = maxf(hi, _run(p, int(Player.VAULT_T / DT) + 6, Vector2(0, 1)))
	_check("vaults the crate", front > -5.0 and vaulting and hi > 1.0 and p.position.z < -5.6 - Player.RADIUS and p.grounded and absf(p.position.y) < 1e-3 and not p.traversing(), "front %.2f top %.2f end %s" % [front, hi, str(p.position)])
	p.queue_free()

	# --- a sprint into the same crate vaults it without a press
	p = _body([AABB(Vector3(-1.5, 0, -8.6), Vector3(3, 1.0, 0.6))])
	var went_over := false
	for i in 170:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, false)
		went_over = went_over or p.traverse == "vault"
	_check("a sprint vaults low cover", went_over and p.position.z < -9.5, str(p.position))
	p.queue_free()

	# --- mantle: JUMP at a 1.8 m ledge 3 m deep climbs onto it and stays standing up there
	p = _body([AABB(Vector3(-3, 0, -8), Vector3(6, 1.8, 3))])
	_walk_to(p, -5.0)
	_run(p, 2, Vector2(0, 1), 0)
	var mantling: bool = p.traverse == "mantle"
	_run(p, int(Player.MANTLE_T / DT) + 6, Vector2(0, 1))
	var up_top: bool = absf(p.position.y - 1.8) < 1e-3 and p.grounded
	_run(p, 30, Vector2(0, 0.5))
	_check("mantles onto a ledge and walks on it", mantling and up_top and absf(p.position.y - 1.8) < 1e-3 and p.position.z < -5.2, str(p.position))
	p.queue_free()

	# --- a ledge too high from the ground is caught at the top of a jump (2.45 m: over MANTLE_MAX, within LEDGE_AIR in the air)
	p = _body([AABB(Vector3(-3, 0, -8), Vector3(6, 2.45, 3))])
	_walk_to(p, -5.0)
	var first_jump: bool
	p.step(DT, Vector2(0, 1), Vector2.ZERO, true, false, false)
	first_jump = not p.traversing() and not p.grounded
	var caught := false
	for i in 60:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false, false)
		caught = caught or p.traverse == "mantle"
	_check("jumps and catches a high ledge", first_jump and caught and absf(p.position.y - 2.45) < 1e-3 and p.grounded, str(p.position))
	p.queue_free()

	# --- a wall too tall is a plain jump; a ledge with no headroom is not climbed
	p = _body([AABB(Vector3(-3, 0, -8), Vector3(6, 4.5, 3))])
	_walk_to(p, -5.0)
	var climbed := false
	for i in 90:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, i == 0, false, false)
		climbed = climbed or p.traversing()
	_check("a 4.5 m wall is not climbed", not climbed and p.grounded and absf(p.position.y) < 1e-3, str(p.position))
	p.queue_free()
	p = _body([AABB(Vector3(-3, 0, -8), Vector3(6, 1.8, 3)), AABB(Vector3(-3, 2.6, -8), Vector3(6, 1, 3))])
	_walk_to(p, -5.0)
	_run(p, 2, Vector2(0, 1), 0)
	_check("no mantle under a low ceiling", p.traverse != "mantle", str(p.position))
	p.queue_free()

	# --- walkers and bots (no parkour) still walk the ground: no box floors, no vaults, no crouch
	p = _body([AABB(Vector3(-2, 0, -6), Vector3(4, 0.3, 2))])
	p.parkour = false
	_run(p, 70, Vector2(0, 1), 10, true, true)
	_check("a walker keeps the old rules", absf(p.position.y) < 1e-3 or not p.grounded, str(p.position))
	_check("a walker never crouches or vaults", not p.crouched and not p.traversing() and absf(p.aim_y() - 1.1) < 1e-3)
	p.queue_free()

	# --- weight (Nov 28, "floaty, no weight"; quickened Dec 26): a run is built up over a third of a second, a sprint stops in under half
	# and more, and a hard turn at a sprint swings round in an arc instead of snapping
	p = _body([])
	var t_run := 0
	for i in 120:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, false, false)
		if Vector2(p.velocity.x, p.velocity.z).length() >= Player.RUN * 0.95:
			t_run = i
			break
	_run(p, 120, Vector2(0, 1), -1, true)
	var t_stop := 0
	for i in 120:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
		if Vector2(p.velocity.x, p.velocity.z).length() < 0.1:
			t_stop = i
			break
	# (Dec 26, "stiff … doesn't feel like destiny's movement or GTA's": weight kept, the answer to the stick quicker —
	# between Destiny's ~0.15 s and GTA's ~0.35 s to a run, a sprint stopping in under half a second)
	_check("builds speed and sheds it with weight, quickly", t_run * DT > 0.25 and t_run * DT < 0.5 and t_stop * DT > 0.3 and t_stop * DT < 0.55, "run in %.2f s, sprint stops in %.2f s" % [t_run * DT, t_stop * DT])
	_run(p, 120, Vector2(0, 1), -1, true)
	var h0: float = p.heading
	_run(p, 6, Vector2(1, 0), -1, true)
	var swung := absf(angle_difference(h0, p.heading))
	_run(p, 90, Vector2(1, 0), -1, true)
	var done := absf(angle_difference(h0, p.heading))
	_check("a sprint turns in an arc", swung < 0.5 and done > 1.3, "after 0.1 s %.2f rad, after 1.6 s %.2f rad" % [swung, done])
	_check("the jump is a body's jump", Player.P_JUMP_V * Player.P_JUMP_V / (2.0 * Player.P_GRAVITY) < 0.6, "")
	p.queue_free()

	# --- beta feel pass (Dec 3): coyote time — a press 4 frames after walking off a 1 m ledge still jumps
	p = _body([AABB(Vector3(-3, 0, -3), Vector3(6, 1, 6))])
	p.position = Vector3(0, 1, 0)
	var off := -1
	var coyote_up := false
	for i in 120:
		var press := off >= 0 and i == off + 4
		p.step(DT, Vector2(0, 1), Vector2.ZERO, press, false, false)
		if off < 0 and not p.grounded:
			off = i
		if press:
			coyote_up = p.y_vel > 0.0
	_check("a jump a beat after the ledge still goes (coyote)", off >= 0 and coyote_up, "left at frame %d" % off)
	p.queue_free()
	# …but a press well after the ledge (no air jump) does nothing
	p = _body([AABB(Vector3(-3, 0, -3), Vector3(6, 1, 6))])
	p.position = Vector3(0, 1, 0)
	off = -1
	var late_up := false
	for i in 120:
		var press := off >= 0 and i == off + 12   # 0.2 s: past the grace, still falling the 1 m
		p.step(DT, Vector2(0, 1), Vector2.ZERO, press, false, false)
		if off < 0 and not p.grounded:
			off = i
		if press:
			late_up = p.y_vel > 0.0
	_check("a press long after the ledge is not a jump", off >= 0 and not late_up)
	p.queue_free()

	# --- the buffer: a press 4 frames before touching down jumps again on landing, with no new press
	p = _body([])
	var land_at := -1
	var frames: Array[float] = []
	var sim := _body([])
	for i in 80:   # a dry run to find the landing frame of one jump
		sim.step(DT, Vector2.ZERO, Vector2.ZERO, i == 0, false, false)
		if i > 2 and sim.grounded and land_at < 0:
			land_at = i
	sim.queue_free()
	var rebound := 0.0
	for i in 90:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, i == 0 or i == land_at - 4, false, false)
		if i > land_at + 1:
			rebound = maxf(rebound, p.position.y)
	_check("a press just before landing jumps on landing (buffer)", land_at > 0 and rebound > 0.2, "landed at frame %d, rebound %.2f m" % [land_at, rebound])
	p.queue_free()

	# --- the camera: the view widens at a sprint and settles back; a fall dips the camera on a spring and it recovers
	p = _body([])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 70.0
	p.attach_camera(cam)
	for i in 120:
		p.step(DT, Vector2(0, 1), Vector2.ZERO, false, true, false)
	var wide := cam.fov
	for i in 150:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
	_check("the view widens at a sprint and settles back", wide > 73.5 and absf(cam.fov - 70.0) < 0.3, "sprint %.1f°, standing %.2f°" % [wide, cam.fov])
	p.position = Vector3(p.position.x, 4.0, p.position.z)
	p.grounded = false
	var deepest := 0.0
	for i in 120:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
		deepest = minf(deepest, p._dip)
	_check("a fall dips the camera and it recovers", deepest < -0.08 and deepest > -0.35 and absf(p._dip) < 0.01, "deepest %.2f m, now %.3f" % [deepest, p._dip])
	p.punch_fov(-2.0)
	p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
	var punched := cam.fov
	for i in 60:
		p.step(DT, Vector2.ZERO, Vector2.ZERO, false, false, false)
	_check("a kill's zoom tick snaps in and eases out", punched < 68.5 and absf(cam.fov - 70.0) < 0.1, "%.2f° → %.2f°" % [punched, cam.fov])
	p.queue_free()
	cam.queue_free()

	print("Movement test: ", ok)
	quit(0 if ok else 1)
