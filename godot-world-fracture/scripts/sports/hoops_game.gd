extends RefCounted
## 3v3 half-court pickup basketball (owner, Dec 2: "next" → "Playable pickup basketball"). Pure logic, no nodes: the
## view (hoops_view.gd) feeds it the player's input and draws what it holds. NBA Street's rules: to 21, a basket inside
## the arc is 1, outside it 2; the side that wins the ball off a miss or a steal takes it back behind the arc before it
## can score; after a basket the other side checks it at the top. NBA 2K's shot: hold SHOOT, let go at the top of the
## meter (the green) for a perfect release.
##
## Court space: metres on the floor, x along the court toward the hoop (the half-court runs 0..14, the rim at x = RIM.x),
## y across it (-7.5..7.5). Heights are separate (the ball's `z3`, a player's `jump`).

const RIM := Vector2(12.42, 0.0)
const RIM_H := 3.05
const ARC := 6.75
const TARGET := 21
const SPEED := 5.0
const TURBO_SPEED := 6.8
const METER_S := 0.75          # seconds from empty to full
const METER_SWEET := 0.9       # where the green sits
const METER_GREEN := 0.06
const DUNK_R := 2.1
const TOP := Vector2(6.0, 0.0) # the check spot, top of the key
## where the offence spreads off the ball: the wings, the corners, the elbows
const SPOTS := [Vector2(9.0, -5.2), Vector2(9.0, 5.2), Vector2(12.6, -6.4), Vector2(12.6, 6.4), Vector2(8.6, -2.0), Vector2(8.6, 2.0), Vector2(6.2, -3.5), Vector2(6.2, 3.5)]

## players: { team, pos, vel, face, stun, jump, jump_v, turbo, spot, think, dunk }
var players: Array = []
## the player you control (team 0); it switches on defence to whoever is nearest the ball
var user := 0
var offense := 0
var must_clear := false
var score := [0, 0]
var over := false
var winner := -1
## the ball: state "held" (holder), "air" (a shot or a pass in flight), "loose" (bouncing)
var ball := { "state": "held", "holder": 0, "pos": Vector2.ZERO, "z": 1.0, "vel": Vector2.ZERO, "vz": 0.0 }
## a shot in the air: { from, from_z, to, t, dur, make, points, shooter, apex, bounce }
var shot := {}
## a pass in the air: { from, to, t, dur, target }
var pas := {}
var meter := -1.0              # the shot meter while SHOOT is held (-1: not shooting)
var cross_t := 0.0             # the crossover's burst left
var cross_dir := Vector2.ZERO
var steal_cd := 0.0
var clock := 0.0
var loose_t := 0.0
## what happened, for the HUD and sounds: { text, kind } since the view last took them
var events: Array = []
## all six run by the AI (a test's or an attract mode's game)
var autoplay := false
var rng := RandomNumberGenerator.new()

func _init(seed := 0) -> void:
	rng.seed = seed if seed != 0 else int(Time.get_unix_time_from_system())
	for k in 6:
		players.append({ "team": 0 if k < 3 else 1, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "face": 0.0, "stun": 0.0,
			"jump": 0.0, "jump_v": 0.0, "turbo": 1.0, "spot": SPOTS[k % SPOTS.size()], "think": 0.0, "dunk": 0.0 })
	_check(0)

## the ball checked at the top for `team`: its guard has it, the rest spread, the defence picks up
func _check(team: int) -> void:
	offense = team
	must_clear = false
	shot = {}
	pas = {}
	meter = -1.0
	var o := _team(team)
	var d := _team(1 - team)
	var spots := [TOP, SPOTS[0], SPOTS[1]]
	for i in 3:
		var p: Dictionary = players[o[i]]
		p.pos = spots[i]
		p.vel = Vector2.ZERO
		p.stun = 0.0
		p.jump = 0.0
		p.spot = spots[i]
		var q: Dictionary = players[d[i]]
		q.pos = spots[i].lerp(RIM, 0.22)
		q.vel = Vector2.ZERO
		q.stun = 0.0
		q.jump = 0.0
	ball.state = "held"
	ball.holder = o[0]
	if team == 0 and not autoplay:
		user = o[0]

func _team(team: int) -> Array:
	return [0, 1, 2] if team == 0 else [3, 4, 5]

func holder() -> int:
	return int(ball.holder) if ball.state == "held" else -1

## the man a defender guards: the same slot on the other team
func _man(k: int) -> int:
	return (k + 3) % 6

func dist_to_rim(p: Vector2) -> float:
	return p.distance_to(RIM)

## the nearest player of `team` to a point (excluding `skip`)
func _nearest(team: int, at: Vector2, skip := -1) -> int:
	var best := -1
	var bd := INF
	for k in _team(team):
		if k == skip:
			continue
		var d: float = (players[k].pos as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = k
	return best

func _defender_gap(k: int) -> float:
	var p: Vector2 = players[k].pos
	var o := _nearest(1 - int(players[k].team), p)
	return (players[o].pos as Vector2).distance_to(p)

# --------------------------------------------------------------------------------------------- the tick
## input: { move: Vector2 (court space, length <= 1), shoot: bool (held), pass: bool (pressed), cross: bool (pressed),
## turbo: bool (held) }
func tick(dt: float, input := {}) -> void:
	if over:
		return
	clock += dt
	steal_cd = maxf(0.0, steal_cd - dt)
	cross_t = maxf(0.0, cross_t - dt)
	for k in 6:
		_think(k, dt, input)
	_move(dt, input)
	_ball_step(dt)

func _think(k: int, dt: float, input: Dictionary) -> void:
	var p: Dictionary = players[k]
	p.stun = maxf(0.0, float(p.stun) - dt)
	p.think = maxf(0.0, float(p.think) - dt)
	if k == user and not autoplay:
		_user(k, dt, input)
		return
	var want := Vector2.ZERO
	var team := int(p.team)
	var pos: Vector2 = p.pos
	if float(p.stun) > 0.0 or float(p.dunk) > 0.0:
		p.vel = Vector2.ZERO
		return
	if ball.state == "loose" or (ball.state == "air" and not shot.is_empty() and float(shot.t) > float(shot.dur) * 0.7):
		# a rebound: the two nearest each side crash toward where it is coming down
		var land: Vector2 = ball.pos if ball.state == "loose" else (shot.to as Vector2)
		var rank := 0
		for j in _team(team):
			if (players[j].pos as Vector2).distance_to(land) < pos.distance_to(land):
				rank += 1
		want = (land - pos) if rank < 2 else ((p.spot as Vector2) - pos)
		_steer(p, want, 1.0, dt)
		return
	if team == offense:
		if holder() == k:
			_ai_ball(k, dt)
			return
		# off the ball: a spot, refreshed now and then, a cut to the rim once in a while
		if float(p.think) <= 0.0:
			p.think = rng.randf_range(1.5, 3.2)
			p.spot = SPOTS[rng.randi() % SPOTS.size()] if rng.randf() < 0.8 else RIM + Vector2(-1.4, rng.randf_range(-1.2, 1.2))
		_steer(p, (p.spot as Vector2) - pos, 0.75, dt)
	else:
		# defence: between your man and the rim, tighter on the ball
		var m := _man(k)
		var mp: Vector2 = players[m].pos
		var gap := 0.95 if holder() == m else 1.6
		var guard := mp + (RIM - mp).normalized() * gap
		_steer(p, guard - pos, 1.0, dt)
		if holder() == m and pos.distance_to(mp) < 1.3 and steal_cd <= 0.0 and rng.randf() < dt * 0.22:
			_try_steal(k)

func _steer(p: Dictionary, want: Vector2, urgency: float, dt: float) -> void:
	var sp := SPEED * urgency
	var v := want.limit_length(1.0) * sp if want.length() > 0.15 else Vector2.ZERO
	p.vel = (p.vel as Vector2).lerp(v, clampf(dt * 8.0, 0.0, 1.0))

## the AI with the ball
func _ai_ball(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	var pos: Vector2 = p.pos
	var d := dist_to_rim(pos)
	var gap := _defender_gap(k)
	if must_clear:
		var out := RIM + (pos - RIM).normalized() * (ARC + 0.8)
		_steer(p, out - pos, 1.0, dt)
		if d > ARC + 0.3:
			must_clear = false
			events.append({ "text": "CLEARED", "kind": "info" })
		return
	if float(p.think) > 0.0:
		_steer(p, (RIM - pos) if gap > 1.4 else Vector2.ZERO, 0.9, dt)
		return
	p.think = rng.randf_range(0.35, 0.8)
	if d < DUNK_R and gap > 0.8:
		_dunk(k)
	elif gap > 1.7 and (d < 4.5 or (d > ARC + 0.1 and d < ARC + 1.6 and rng.randf() < 0.55)):
		_shoot(k, rng.randf_range(0.35, 1.0))
	elif gap < 1.2 and rng.randf() < 0.35:
		_cross(k)
	elif rng.randf() < 0.3:
		var to := _open_mate(k)
		if to >= 0:
			_pass(k, to)
	else:
		_steer(p, RIM - pos, 1.0, dt)

func _open_mate(k: int) -> int:
	var best := -1
	var bg := 1.4
	for j in _team(int(players[k].team)):
		if j == k:
			continue
		var g := _defender_gap(j)
		if g > bg:
			bg = g
			best = j
	return best

# --------------------------------------------------------------------------------------------- the player
var _shoot_was := false
var _pass_was := false
var _cross_was := false

func _user(k: int, dt: float, input: Dictionary) -> void:
	var p: Dictionary = players[k]
	var mv: Vector2 = input.get("move", Vector2.ZERO)
	var turbo: bool = bool(input.get("turbo", false)) and float(p.turbo) > 0.05
	var shoot: bool = input.get("shoot", false)
	var pass_now: bool = bool(input.get("pass", false)) and not _pass_was
	var cross_now: bool = bool(input.get("cross", false)) and not _cross_was
	_pass_was = input.get("pass", false)
	_cross_was = input.get("cross", false)
	p.turbo = clampf(float(p.turbo) + (-0.45 if turbo and mv.length() > 0.1 else 0.18) * dt, 0.0, 1.0)
	if float(p.stun) > 0.0 or float(p.dunk) > 0.0:
		p.vel = Vector2.ZERO
		_shoot_was = shoot
		return
	var sp := TURBO_SPEED if turbo else SPEED
	if meter >= 0.0:
		sp *= 0.15            # set your feet to shoot
	p.vel = (p.vel as Vector2).lerp(mv.limit_length(1.0) * sp, clampf(dt * 10.0, 0.0, 1.0))
	if holder() == k:
		if must_clear and dist_to_rim(p.pos) > ARC + 0.3:
			must_clear = false
			events.append({ "text": "CLEARED", "kind": "info" })
		if shoot and not _shoot_was:
			if dist_to_rim(p.pos) < DUNK_R and turbo:
				_dunk(k)
			else:
				meter = 0.0
		elif shoot and meter >= 0.0:
			meter += dt / METER_S
			if meter > 1.35:
				_release(k)
		elif not shoot and meter >= 0.0:
			_release(k)
		if pass_now and meter < 0.0:
			var to := _pass_target(k, mv)
			if to >= 0:
				_pass(k, to)
		if cross_now and meter < 0.0:
			_cross(k)
	else:
		meter = -1.0
		if team_of(k) != offense:
			# SHOOT on defence: a steal at the ball, or a block on a shot going up close by
			if shoot and not _shoot_was:
				p.jump_v = 3.6
				if not shot.is_empty() and float(shot.t) < 0.25 and (players[int(shot.shooter)].pos as Vector2).distance_to(p.pos) < 1.5:
					_try_block(k)
				elif holder() >= 0 and (players[holder()].pos as Vector2).distance_to(p.pos) < 1.4:
					_try_steal(k)
			# PASS on defence: take over whoever of yours is nearest the ball
			if pass_now:
				var at: Vector2 = players[holder()].pos if holder() >= 0 else ball.pos
				user = _nearest(0, at)
		elif pass_now and holder() >= 0 and team_of(holder()) == 0:
			# off the ball on offence: call for it
			_pass(holder(), k)
	_shoot_was = shoot

func team_of(k: int) -> int:
	return int(players[k].team)

## the mate the stick points at (or the most open one)
func _pass_target(k: int, mv: Vector2) -> int:
	var pos: Vector2 = players[k].pos
	var best := -1
	var bs := -INF
	for j in _team(team_of(k)):
		if j == k:
			continue
		var to: Vector2 = (players[j].pos as Vector2) - pos
		var s := _defender_gap(j) * 0.3
		if mv.length() > 0.2:
			s += to.normalized().dot(mv.normalized()) * 2.0
		if s > bs:
			bs = s
			best = j
	return best

# --------------------------------------------------------------------------------------------- moves
func _release(k: int) -> void:
	var q := clampf(1.0 - absf(meter - METER_SWEET) / 0.4, 0.0, 1.0)
	var perfect := absf(meter - METER_SWEET) <= METER_GREEN
	meter = -1.0
	_shoot(k, 1.0 if perfect else q, perfect)

## a jump shot from where `k` stands, `quality` 0..1 off the meter (the AI rolls its own)
func _shoot(k: int, quality: float, perfect := false) -> void:
	var p: Dictionary = players[k]
	var pos: Vector2 = p.pos
	var d := dist_to_rim(pos)
	var base := 0.78 if d < 2.0 else (0.56 if d < 4.5 else (0.46 if d < ARC else 0.38))
	var gap := _defender_gap(k)
	var contest := 0.55 if gap < 1.0 else (0.8 if gap < 2.0 else 1.0)
	var pm := (0.95 if perfect else base * (0.45 + 0.75 * quality)) * contest
	if must_clear:
		pm = 0.0
	var make := rng.randf() < pm
	var points := 2 if d > ARC else 1
	p.jump_v = 4.2
	var miss := Vector2.ZERO if make else Vector2(rng.randf_range(-0.35, 0.2), rng.randf_range(-0.3, 0.3)).normalized() * 0.3
	shot = { "from": pos, "from_z": 2.4, "to": RIM + miss, "t": 0.0, "dur": 0.75 + d * 0.06, "make": make, "points": points,
		"shooter": k, "apex": 3.05 + 1.2 + d * 0.12, "perfect": perfect, "dunk": false }
	ball.state = "air"
	ball.holder = -1
	if perfect:
		events.append({ "text": "PERFECT RELEASE", "kind": "perfect" })
	if must_clear:
		events.append({ "text": "TAKE IT BACK", "kind": "info" })

func _dunk(k: int) -> void:
	var p: Dictionary = players[k]
	var blocker := _nearest(1 - team_of(k), p.pos)
	var blocked := (players[blocker].pos as Vector2).distance_to(p.pos) < 0.9 and rng.randf() < 0.3
	p.dunk = 0.75
	p.jump_v = 5.6
	shot = { "from": p.pos, "from_z": 2.6, "to": RIM, "t": 0.0, "dur": 0.55, "make": not blocked and not must_clear, "points": 1,
		"shooter": k, "apex": 3.3, "perfect": false, "dunk": true }
	ball.state = "air"
	ball.holder = -1
	if must_clear:
		events.append({ "text": "TAKE IT BACK", "kind": "info" })

func _pass(k: int, to: int) -> void:
	var a: Vector2 = players[k].pos
	var b: Vector2 = players[to].pos
	# a defender near the lane can jump it
	var mid := a.lerp(b, 0.5)
	var d := _nearest(1 - team_of(k), mid)
	var dp: Vector2 = players[d].pos
	var lane := Geometry2D.get_closest_point_to_segment(dp, a, b).distance_to(dp)
	if lane < 0.6 and rng.randf() < 0.3:
		to = d
	pas = { "from": a, "to": b, "t": 0.0, "dur": maxf(0.18, a.distance_to(b) / 13.0), "target": to }
	ball.state = "air"
	ball.holder = -1

func _cross(k: int) -> void:
	var p: Dictionary = players[k]
	var face := Vector2.from_angle(float(p.face))
	var side := Vector2(-face.y, face.x) * (1.0 if rng.randf() < 0.5 else -1.0)
	p.vel = side * 4.5 + face * 2.0
	if k == user:
		cross_t = 0.28
		cross_dir = p.vel
	var d := _nearest(1 - team_of(k), p.pos)
	if (players[d].pos as Vector2).distance_to(p.pos) < 1.7 and rng.randf() < 0.5:
		players[d].stun = 1.3
		events.append({ "text": "ANKLES BROKEN!", "kind": "ankles", "who": d })

func _try_steal(k: int) -> void:
	steal_cd = 0.9
	var h := holder()
	if h < 0:
		return
	if rng.randf() < 0.28:
		_gain(k, "STEAL")
	else:
		players[k].stun = 0.25    # reached and missed

func _try_block(k: int) -> void:
	if shot.is_empty() or rng.randf() > 0.35:
		return
	var at: Vector2 = shot.from
	shot = {}
	ball.state = "loose"
	ball.pos = at
	ball.z = 2.8
	ball.vel = Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
	ball.vz = 1.5
	events.append({ "text": "REJECTED!", "kind": "block" })

## `k` gets the ball off a steal, a rebound or a pass
func _gain(k: int, how := "") -> void:
	var team := team_of(k)
	ball.state = "held"
	ball.holder = k
	if team != offense:
		offense = team
		must_clear = true
		if how != "":
			events.append({ "text": how, "kind": "steal" if how == "STEAL" else "info" })
	if team == 0 and not autoplay:
		user = k

# --------------------------------------------------------------------------------------------- movement and the ball
func _move(dt: float, input: Dictionary) -> void:
	for k in 6:
		var p: Dictionary = players[k]
		var v: Vector2 = p.vel
		if k == user and cross_t > 0.0:
			v = cross_dir
		p.pos = (p.pos as Vector2) + v * dt
		if v.length() > 0.3:
			p.face = lerp_angle(float(p.face), v.angle(), clampf(dt * 10.0, 0.0, 1.0))
		elif holder() != k:
			# standing: face the ball
			var bp: Vector2 = players[holder()].pos if holder() >= 0 else ball.pos
			p.face = lerp_angle(float(p.face), (bp - (p.pos as Vector2)).angle(), clampf(dt * 6.0, 0.0, 1.0))
		# the jump
		p.jump_v = float(p.jump_v) - 9.8 * dt
		p.jump = maxf(0.0, float(p.jump) + float(p.jump_v) * dt)
		if float(p.jump) <= 0.0:
			p.jump_v = maxf(0.0, float(p.jump_v))
		if float(p.dunk) > 0.0:
			p.dunk = maxf(0.0, float(p.dunk) - dt)
			p.pos = (p.pos as Vector2).move_toward(RIM - (RIM - (p.pos as Vector2)).normalized() * 0.5, 6.0 * dt)
		p.pos = Vector2(clampf((p.pos as Vector2).x, 0.3, 13.8), clampf((p.pos as Vector2).y, -7.2, 7.2))
	# keep apart
	for a in 6:
		for b in range(a + 1, 6):
			var pa: Vector2 = players[a].pos
			var pb: Vector2 = players[b].pos
			var d := pa.distance_to(pb)
			if d < 0.7 and d > 0.001:
				var push := (pa - pb).normalized() * (0.7 - d) * 0.5
				players[a].pos = pa + push
				players[b].pos = pb - push

func _ball_step(dt: float) -> void:
	if ball.state == "held":
		var p: Dictionary = players[int(ball.holder)]
		ball.pos = p.pos
		ball.z = 1.0
		loose_t = 0.0
		return
	if not pas.is_empty():
		pas.t = float(pas.t) + dt
		var f := clampf(float(pas.t) / float(pas.dur), 0.0, 1.0)
		var to: Vector2 = players[int(pas.target)].pos
		ball.pos = (pas.from as Vector2).lerp(to, f)
		ball.z = 1.3 + sin(f * PI) * 0.4
		if f >= 1.0:
			var t := int(pas.target)
			pas = {}
			_gain(t, "STEAL" if team_of(t) != offense else "")
		return
	if not shot.is_empty():
		shot.t = float(shot.t) + dt
		var f := clampf(float(shot.t) / float(shot.dur), 0.0, 1.0)
		var from: Vector2 = shot.from
		var to: Vector2 = shot.to
		ball.pos = from.lerp(to, f)
		# a parabola through the apex, landing at the rim's height
		var z0: float = shot.from_z
		var apex: float = shot.apex
		ball.z = lerpf(z0, RIM_H, f) + (apex - lerpf(z0, RIM_H, 0.5)) * 4.0 * f * (1.0 - f)
		if f >= 1.0:
			var s := shot
			shot = {}
			if bool(s.make):
				var team := team_of(int(s.shooter))
				score[team] += int(s.points)
				events.append({ "text": ("DUNK! +%d" if bool(s.dunk) else "+%d") % int(s.points), "kind": "score", "team": team, "points": int(s.points) })
				if score[team] >= TARGET:
					over = true
					winner = team
					events.append({ "text": "GAME", "kind": "over", "team": team })
					return
				_check(1 - team)
			else:
				# off the rim: out and down
				ball.state = "loose"
				ball.pos = RIM
				ball.z = RIM_H
				var out := Vector2(-rng.randf_range(1.5, 4.0), rng.randf_range(-3.0, 3.0))
				ball.vel = out
				ball.vz = rng.randf_range(1.5, 3.0)
				events.append({ "text": "OFF THE RIM", "kind": "miss" })
		return
	# loose: it bounces and rolls till someone has it
	loose_t += dt
	ball.vz = float(ball.vz) - 9.8 * dt
	ball.z = float(ball.z) + float(ball.vz) * dt
	if float(ball.z) < 0.12:
		ball.z = 0.12
		ball.vz = absf(float(ball.vz)) * 0.55
		ball.vel = (ball.vel as Vector2) * 0.8
	ball.pos = (ball.pos as Vector2) + (ball.vel as Vector2) * dt
	ball.pos = Vector2(clampf((ball.pos as Vector2).x, 0.5, 13.6), clampf((ball.pos as Vector2).y, -7.0, 7.0))
	if float(ball.z) < 2.6:
		var best := -1
		var bd := 0.85
		for k in 6:
			var d: float = (players[k].pos as Vector2).distance_to(ball.pos)
			if d < bd and float(players[k].stun) <= 0.0:
				bd = d
				best = k
		if best >= 0:
			_gain(best, "REBOUND")
	if loose_t > 6.0:
		# nobody went for it (should not happen): the nearest has it
		_gain(_nearest(offense, ball.pos), "")
