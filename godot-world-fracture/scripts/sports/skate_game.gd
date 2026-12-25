extends RefCounted
## Skating at the skatepark (owner, Dec 5 list "Activities: … skating …"; the Open list's "a skatepark, tricks"). Pure
## logic, no nodes, like volley_game.gd: skate_view.gd feeds it the player's input and draws what it holds.
##
## Park space: metres, x across the park, y along it (north is -y), heights separate (`z`). The park: two QUARTER PIPES
## facing each other at the ends, a FUNBOX in the middle (a raised box whose long edges are grindable ledges, a rail
## along its top), a FLATBAR, a KICKER that launches you over the funbox, and a BANK up to a DECK with a HANDRAIL down
## the bank.
##
## Riding: PUSH builds speed (to PUSH_MAX; slopes add or take it); the stick turns; OLLIE pops you up (enough to clear
## the funbox's ledge). In the air: FLIP with the stick's direction flips the board (kickflip, heelflip, shove-it, 360
## flip — land before it comes round and you bail); GRAB held grabs (indy, melon, nosegrab, tailgrab by direction);
## the stick spins you (180s add up). Into a quarter pipe at speed you go up the wall and out over the coping — vert air
## — and come down into it again. Land on a rail or a ledge, near enough and lined up, and you GRIND it: keep the
## balance needle in with the stick or bail. Pull back on the flat to MANUAL (the balance again, on the stick's y), the
## move that links one trick into the next.
##
## Scoring, the way the classic skate games score: every trick in a combo adds its points, and the combo's total is
## multiplied by how many tricks are in it; land clean and roll away (no manual) and the combo is banked; bail and it is
## lost. A session runs SESSION seconds with GOALS to tick.

const G := 9.8
const PUSH_MAX := 8.0          # pushing on the flat
const PUSH_ACC := 4.0
const ROLL_FRIC := 0.15       # rolling resistance, m/s² (urethane on smooth concrete), and a little air drag on top
const TURN := 2.4              # rad/s on the ground
const SPIN := 6.5              # rad/s in the air
const OLLIE_V := 3.8           # m/s up: about 0.74 m of pop
const FLIP_T := 0.42           # a flip trick takes this long to come round
const LAND_SLOP := 0.6         # radians either way of straight (or of fakie) a landing may be
const BANK_WAIT := 0.35        # roll this long after landing without a manual and the combo is banked
const BAIL_T := 1.3
const SESSION := 120.0

## the quarter pipes: the transition starts at `y0` and rises toward the wall (sign `dir` the way into it), radius R
const QPS := [{ "y0": -11.0, "dir": -1, "x0": -10.0, "x1": 10.0, "r": 2.4 }, { "y0": 11.0, "dir": 1, "x0": -10.0, "x1": 10.0, "r": 2.4 }]
## raised flat tops with sheer sides: [x0, x1, y0, y1, height]
const BOXES := [[-4.0, 4.0, -1.5, 1.5, 0.6], [12.0, 18.0, -11.0, -6.0, 1.2]]
## linear ramps: [x0, x1, y0, y1, height at the low edge, height at the high edge, "x" or "y" the way it rises,
## +1 / -1 rising toward the larger / smaller coordinate]
const BANKS := [[-9.5, -6.5, -1.2, 1.2, 0.0, 1.0, "x", 1], [12.0, 18.0, -6.0, -2.0, 1.2, 0.0, "y", 1]]
## grindable edges: [a (x, y, z), b (x, y, z), name]
const RAILS := [
	[Vector3(-4, -1.5, 0.6), Vector3(4, -1.5, 0.6), "ledge"],
	[Vector3(-4, 1.5, 0.6), Vector3(4, 1.5, 0.6), "ledge"],
	[Vector3(-3, 0, 1.05), Vector3(3, 0, 1.05), "rail"],
	[Vector3(-16, 6, 0.4), Vector3(-11, 6, 0.4), "flatbar"],
	[Vector3(15, -6.2, 2.0), Vector3(15, -1.8, 0.8), "handrail"],
]
const FLIPS := { "up": ["Kickflip", 100], "left": ["Heelflip", 100], "right": ["Pop Shove-it", 80], "down": ["360 Flip", 200], "": ["Kickflip", 100] }
const GRABS := { "up": "Nosegrab", "down": "Tailgrab", "left": "Melon", "right": "Indy", "": "Indy" }
const GOALS := [
	["score", 15000, "Score 15,000"],
	["combo", 2500, "Land a 2,500-point combo"],
	["handrail", 1, "Grind the handrail"],
	["vert", 1.0, "Get 1 m of air over a quarter pipe's coping"],
	["flip360", 1, "Land a 360 Flip"],
]

var rng := RandomNumberGenerator.new()
## the skater
var pos := Vector2(0, 8)        # on the ground plane
var z := 0.0                    # height of the board
var vel := Vector2(0, -0.1)     # along the ground (in the air: the horizontal part)
var vz := 0.0
var yaw := -PI * 0.5            # the board's heading, radians, in park space (0 = +x)
var state := "roll"             # "roll" / "air" / "grind" / "manual" / "bail"
var fakie := false
var qp := -1                    # which quarter pipe you're on or launched from (-1 none)
## the air: what you're doing up there
var spun := 0.0
var flip := ""                  # the flip in progress ("" none)
var flip_t := 0.0
var grab := ""
var grab_t := 0.0
var launch_z := 0.0
var peak := 0.0
## the grind / manual
var rail := -1
var rail_t := 0.0               # where along it, 0..1
var rail_dir := 1.0
var rail_len := 0.0
var balance := 0.0
var bal_v := 0.0
var bail_t := 0.0
## the combo and the session
var combo: Array = []           # [{ name, pts }]
var combo_pts := 0
var combo_bank_t := -1.0
var score := 0
var best_combo := 0
var clock := 0.0
var over := false
var done := {}                  # goal id -> true
var events: Array = []
var _prev_ollie := false
var _prev_flip := false

func _init(seed := 0) -> void:
	rng.seed = seed

# --------------------------------------------------------------------------------------------- the park's surface
## the ground's height at a point (the highest of the features there), and whether it is a quarter pipe's transition
func height(p: Vector2) -> float:
	var h := 0.0
	for b in BOXES:
		if p.x >= b[0] and p.x <= b[1] and p.y >= b[2] and p.y <= b[3]:
			h = maxf(h, b[4])
	for k in BANKS:
		if p.x >= k[0] and p.x <= k[1] and p.y >= k[2] and p.y <= k[3]:
			var t: float = (p.x - k[0]) / (k[1] - k[0]) if k[6] == "x" else (p.y - k[2]) / (k[3] - k[2])
			if int(k[7]) < 0:
				t = 1.0 - t
			h = maxf(h, lerpf(k[4], k[5], t))
	for i in QPS.size():
		var u := qp_u(i, p)
		if u > 0.0:
			var r: float = QPS[i].r
			# the curve, its last part near vertical, and the deck behind it level with the coping
			h = maxf(h, r if u >= r else r - sqrt(r * r - u * u))
	return h

## how far into quarter pipe i's transition a point is (0 outside it)
func qp_u(i: int, p: Vector2) -> float:
	var q: Dictionary = QPS[i]
	if p.x < float(q.x0) or p.x > float(q.x1):
		return 0.0
	return maxf(0.0, (p.y - float(q.y0)) * float(q.dir))

## the unit vector out of quarter pipe i (the way you come down it)
func qp_out(i: int) -> Vector2:
	return Vector2(0, -float(QPS[i].dir))

func slope(p: Vector2) -> Vector2:
	var e := 0.05
	return Vector2(height(p + Vector2(e, 0)) - height(p - Vector2(e, 0)), height(p + Vector2(0, e)) - height(p - Vector2(0, e))) / (2.0 * e)

func board_dir() -> Vector2:
	return Vector2.from_angle(yaw)

# --------------------------------------------------------------------------------------------- the frame
## input: { move: Vector2 (x steer / spin / balance, y: up = forward, down = pull back), push, ollie, flip, grab }
func tick(dt: float, inp: Dictionary) -> void:
	if over:
		return
	clock += dt
	if clock >= SESSION:
		_bank()
		over = true
		events.append({ "type": "over", "score": score })
		return
	var mv: Vector2 = inp.get("move", Vector2.ZERO)
	var ollie_press: bool = bool(inp.get("ollie", false)) and not _prev_ollie
	var flip_press: bool = bool(inp.get("flip", false)) and not _prev_flip
	_prev_ollie = bool(inp.get("ollie", false))
	_prev_flip = bool(inp.get("flip", false))
	match state:
		"bail":
			bail_t -= dt
			vel = vel.move_toward(Vector2.ZERO, 8.0 * dt)
			pos += vel * dt
			z = height(pos)
			if bail_t <= 0.0:
				state = "roll"
				fakie = false
		"roll", "manual":
			_roll(dt, mv, bool(inp.get("push", false)), ollie_press)
		"air":
			_air(dt, mv, flip_press, bool(inp.get("grab", false)))
		"grind":
			_grind(dt, mv, ollie_press)
	if combo_bank_t >= 0.0 and state == "roll":
		combo_bank_t -= dt
		if combo_bank_t < 0.0:
			_bank()
	_keep_in()

func _roll(dt: float, mv: Vector2, push: bool, ollie_press: bool) -> void:
	var sp := vel.length()
	var dirv := vel / sp if sp > 0.05 else board_dir() * (-1.0 if fakie else 1.0)
	# the stick turns your line; pushing on the flat builds speed; the slope under you adds or takes it
	if state != "manual":
		dirv = dirv.rotated(mv.x * TURN * dt)
	var s := slope(pos)
	var along := -s.dot(dirv) * G / sqrt(1.0 + s.dot(dirv) * s.dot(dirv))
	sp += along * dt
	if push and state == "roll" and sp < PUSH_MAX and s.length() < 0.05:
		sp = minf(PUSH_MAX, sp + PUSH_ACC * dt)
	sp -= (ROLL_FRIC + 0.004 * sp * sp) * dt
	if sp < 0.0:
		# rolled back down a slope: going the other way now (riding fakie)
		sp = -sp
		dirv = -dirv
		fakie = not fakie
	# sp is the speed along the surface; over a slope the ground covered is less (cos of its angle), so height and
	# speed trade exactly — what you lose climbing a ramp you get back coming down it
	var sd := s.dot(dirv)
	vel = dirv * sp
	yaw = (dirv * (-1.0 if fakie else 1.0)).angle()
	var was := pos
	var h0 := height(was)
	pos += dirv * sp / sqrt(1.0 + sd * sd) * dt
	var h1 := height(pos)
	# a quarter pipe's lip: run out of transition at speed and you go up and out over the coping
	for i in QPS.size():
		var u := qp_u(i, pos)
		var r: float = QPS[i].r
		if u >= r * 0.96:
			var into := -qp_out(i)
			var vn := vel.dot(into)
			pos -= into * (u - r * 0.96)
			if vn > 0.5:
				# the last of the curve is vertical: up it to the coping, then out into the air with what's left (an
				# ollie at the lip pops you higher)
				var left := vn * vn - 2.0 * G * (r - height(pos))
				z = r
				_launch(vel - into * vn, sqrt(maxf(left, 0.0)) + (OLLIE_V * 0.5 if ollie_press else 0.0), i)
				launch_z = r
				return
	# into a sheer side (a box's edge) too low to ride up: you slam into it (a quarter pipe's transition climbs steeply
	# near the top but it is a curve, ridden, not a side)
	var in_qp := qp_u(0, pos) > 0.0 or qp_u(1, pos) > 0.0
	if h1 - h0 > 0.2 and h1 - z > 0.2 and not in_qp:
		pos = was
		if sp > 3.0:
			_bail("SLAM")
			return
		vel = -vel * 0.3
		h1 = h0
	# off an edge: airborne — off the top of a kicker you were climbing, thrown up along its slope
	if h0 - h1 > 0.15:
		var up := sp * s.dot(dirv) / sqrt(1.0 + s.length_squared()) if s.dot(dirv) > 0.2 else 0.0
		_launch(vel, up, -1)
		z = h0
		return
	z = h1
	# manual: pull back on the flat to wheelie, the stick's y keeping you on balance
	if state == "roll" and mv.y > 0.6 and s.length() < 0.05 and sp > 1.0:
		state = "manual"
		balance = rng.randf_range(-0.1, 0.1)
		bal_v = 0.0
		combo_bank_t = -1.0
		_trick("Manual", 0)
	elif state == "manual":
		# the needle wanders and leans further the further it is out; the stick's y (held back, around 0.8) rocks it
		# back toward the nose (less) or the tail (more)
		bal_v += (rng.randf_range(-1.0, 1.0) * 2.2 + balance * 1.6) * dt
		bal_v += (mv.y - 0.8) * 6.0 * dt
		balance += bal_v * dt
		_trick_add(60.0 * dt)
		if absf(balance) > 1.0:
			_bail("MANUAL BAIL")
			return
		if mv.y < 0.2:
			state = "roll"
			combo_bank_t = BANK_WAIT
	if ollie_press:
		var pop := OLLIE_V + (1.0 if state == "manual" else 0.0)
		_launch(vel, pop, -1)
		_trick("Ollie", 50 if state != "manual" else 80)

func _launch(v: Vector2, up: float, from_qp: int) -> void:
	state = "air"
	vel = v
	vz = up
	qp = from_qp
	launch_z = z
	peak = z
	spun = 0.0
	flip = ""
	flip_t = 0.0
	grab = ""
	grab_t = 0.0
	combo_bank_t = -1.0
	events.append({ "type": "pop", "vert": from_qp >= 0 })

func _air(dt: float, mv: Vector2, flip_press: bool, grabbing: bool) -> void:
	vz -= G * dt
	pos += vel * dt
	z += vz * dt
	peak = maxf(peak, z)
	# spin with the stick
	var spin := mv.x * SPIN * dt
	yaw += spin
	spun += absf(spin)
	# flips: one at a time, they take FLIP_T to come round
	if flip != "":
		flip_t += dt
		if flip_t >= FLIP_T:
			var f: Array = FLIPS[flip]
			_trick(String(f[0]), int(f[1]))
			if flip == "down":
				done["flip360_try"] = true
			flip = ""
	elif flip_press:
		# (the stick at rest is a kickflip)
		flip = _dir_of(mv) if _dir_of(mv) != "" else "up"
		flip_t = 0.0
		events.append({ "type": "flip", "kind": flip })
	# grabs: points for as long as you hold it
	if grabbing and flip == "":
		if grab == "":
			grab = GRABS[_dir_of(mv)]
			grab_t = 0.0
		grab_t += dt
	elif grab != "":
		_trick(grab, 100 + int(grab_t * 250.0))
		grab = ""
	# a rail or a ledge under you, lined up: grind it
	if vz < 1.0:
		for i in RAILS.size():
			if _try_grind(i):
				return
	# down again: on a quarter pipe's wall, or on the ground
	var h := height(pos)
	if z <= h:
		_land(h)

func _dir_of(mv: Vector2) -> String:
	if mv.length() < 0.4:
		return ""
	if absf(mv.x) > absf(mv.y):
		return "right" if mv.x > 0.0 else "left"
	return "down" if mv.y > 0.0 else "up"

func _land(h: float) -> void:
	z = h
	if grab != "":
		_trick(grab, 100 + int(grab_t * 250.0))
		grab = ""
	# back into a quarter pipe: the fall becomes speed down the wall
	var on_qp := -1
	for i in QPS.size():
		if qp_u(i, pos) > float(QPS[i].r) * 0.6:
			on_qp = i
	var speed_v := vel
	if on_qp >= 0:
		speed_v = vel + qp_out(on_qp) * absf(vz) * 0.9
	var air := peak - launch_z
	if qp >= 0 and air > 0.3:
		_trick("Vert Air", int(air * 200.0))
		if air >= 1.0:
			done["vert"] = true
	if flip != "":
		_bail("UNDER-ROTATED")
		return
	# the board must come down straight or fakie
	var sp := speed_v.length()
	var heading := speed_v.angle() if sp > 0.3 else yaw
	var off := absf(wrapf(yaw - heading, -PI, PI))
	if off > LAND_SLOP and off < PI - LAND_SLOP:
		_bail("SIDEWAYS")
		return
	fakie = off >= PI - LAND_SLOP
	var halves := int(round(spun / PI))
	if halves >= 1:
		_trick(("Fakie " if fakie else "") + "%d" % (halves * 180), [0, 100, 250, 450, 700][mini(halves, 4)])
	vel = speed_v
	vz = 0.0
	state = "roll"
	events.append({ "type": "land", "clean": true })
	combo_bank_t = BANK_WAIT
	if done.get("flip360_try", false):
		done["flip360"] = true
	done.erase("flip360_try")

func _try_grind(i: int) -> bool:
	var r: Array = RAILS[i]
	var a: Vector3 = r[0]
	var b: Vector3 = r[1]
	var a2 := Vector2(a.x, a.y)
	var b2 := Vector2(b.x, b.y)
	var ab := b2 - a2
	var len2 := ab.length_squared()
	var t := clampf((pos - a2).dot(ab) / len2, 0.0, 1.0)
	if t <= 0.02 or t >= 0.98:
		return false
	var near := a2 + ab * t
	if pos.distance_to(near) > 0.5:
		return false
	var rz := lerpf(a.z, b.z, t)
	if z < rz - 0.2 or z > rz + 0.45:
		return false
	var sp := vel.length()
	if sp < 1.5:
		return false
	var ang := absf(wrapf(vel.angle() - ab.angle(), -PI * 0.5, PI * 0.5))
	if ang > 0.95:
		return false
	if flip != "":
		_bail("FLIP INTO RAIL")
		return true
	state = "grind"
	rail = i
	rail_t = t
	rail_dir = 1.0 if vel.dot(ab) > 0.0 else -1.0
	rail_len = sqrt(len2)
	balance = rng.randf_range(-0.15, 0.15)
	bal_v = 0.0
	combo_bank_t = -1.0
	var kind := "50-50" if ang < 0.3 else ("Boardslide" if ang > 0.6 else "Crooked")
	var nm := ("Fakie " if fakie else "") + kind + (" on the " + String(r[2]))
	_trick(nm, 100)
	events.append({ "type": "grind", "rail": i, "kind": kind })
	if String(r[2]) == "handrail":
		done["handrail"] = true
	pos = near
	z = rz
	vel = ab.normalized() * rail_dir * maxf(sp, 3.0)
	return true

func _grind(dt: float, mv: Vector2, ollie_press: bool) -> void:
	var r: Array = RAILS[rail]
	var a: Vector3 = r[0]
	var b: Vector3 = r[1]
	var sp := vel.length()
	# downhill on a sloped rail speeds you; a flat one slows you a little
	var drop := (a.z - b.z) / rail_len * rail_dir
	sp = maxf(1.0, sp + drop * G * 0.6 * dt - 0.4 * dt)
	rail_t += rail_dir * sp * dt / rail_len
	var p3 := a.lerp(b, clampf(rail_t, 0.0, 1.0))
	pos = Vector2(p3.x, p3.y)
	z = p3.z
	vel = (Vector2(b.x, b.y) - Vector2(a.x, a.y)).normalized() * rail_dir * sp
	# the balance needle: it wanders and leans; the stick's x holds it in
	bal_v += (rng.randf_range(-1.0, 1.0) * 3.0 + balance * 2.0) * dt
	bal_v -= mv.x * 4.0 * dt
	balance += bal_v * dt
	_trick_add(50.0 * sp * dt)
	if absf(balance) > 1.0:
		_bail("GRIND BAIL")
		return
	if ollie_press:
		_launch(vel, OLLIE_V, -1)
		_trick("Ollie out", 50)
		return
	if rail_t <= 0.0 or rail_t >= 1.0:
		# off the end: into the air with your speed
		_launch(vel, 0.5, -1)

# --------------------------------------------------------------------------------------------- scoring
func _trick(name: String, pts: int) -> void:
	combo.append({ "name": name, "pts": pts })
	combo_pts += pts
	events.append({ "type": "trick", "name": name, "pts": pts })

## points that build on the last trick (a grind or a manual held), counted in fractions and added whole
var _frac := 0.0
func _trick_add(pts: float) -> void:
	if combo.is_empty():
		return
	_frac += pts
	var whole := int(_frac)
	_frac -= whole
	combo[-1].pts = int(combo[-1].pts) + whole
	combo_pts += whole

## the combo's worth now: its points times how many tricks are in it
func combo_value() -> int:
	return combo_pts * maxi(1, combo.size())

func _bank() -> void:
	combo_bank_t = -1.0
	if combo.is_empty():
		return
	var v := combo_value()
	score += v
	best_combo = maxi(best_combo, v)
	events.append({ "type": "banked", "pts": v, "tricks": combo.size() })
	combo.clear()
	combo_pts = 0
	if score >= 15000:
		done["score"] = true
	if best_combo >= 2500:
		done["combo"] = true

func _bail(why: String) -> void:
	state = "bail"
	bail_t = BAIL_T
	vz = 0.0
	flip = ""
	grab = ""
	combo_bank_t = -1.0
	var lost := combo_value()
	combo.clear()
	combo_pts = 0
	z = height(pos)
	done.erase("flip360_try")
	events.append({ "type": "bail", "why": why, "lost": lost })

## the park's walls: nowhere past its fence
func _keep_in() -> void:
	if pos.x < -19.0 or pos.x > 19.0:
		pos.x = clampf(pos.x, -19.0, 19.0)
		vel.x = -vel.x * 0.4
	if pos.y < -14.3 or pos.y > 14.3:
		# (the back walls behind the quarter pipes' decks)
		pos.y = clampf(pos.y, -14.3, 14.3)
		vel.y = -vel.y * 0.3
	if state != "air":
		for i in QPS.size():
			var u := qp_u(i, pos)
			var r: float = QPS[i].r
			if u > r * 0.98:
				pos -= -qp_out(i) * (u - r * 0.98)

func goals_done() -> int:
	var n := 0
	for g in GOALS:
		if done.get(String(g[0]), false):
			n += 1
	return n

## the goal lines for the HUD: [text, done]
func goal_list() -> Array:
	return GOALS.map(func(g): return [String(g[2]), bool(done.get(String(g[0]), false))])
