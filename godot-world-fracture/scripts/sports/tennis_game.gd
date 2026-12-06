extends RefCounted
## Singles tennis (owner, Dec 5 list: "Activities: … tennis …", picked Dec 6). Pure logic, no nodes, like hoops_game.gd:
## the view (tennis_view.gd) feeds it the player's input and draws what it holds.
##
## Court space: metres, x along the court (the player's baseline at x = -HALF_L, the rival's at +HALF_L, the net at 0),
## y across it (the singles sidelines at ±HALF_W). Heights are separate: the ball's `z`.
##
## The real rules, a short set: points 0 / 15 / 30 / 40, deuce and advantage; a set to GAMES_TO games won by two, a
## tiebreak (to 7, by two) at GAMES_TO all. The serve goes cross-court into the service box — two faults lose the point;
## the server alternates by game (in the tiebreak after the first point, then every two). A rally ball must clear the net
## and land in on the far side before it bounces twice; a volley (hit before the bounce) is allowed.
##
## The player: move with the stick; SERVE fills a meter while held, let go in the green for a fast, true serve; in a rally
## HIT swings (the timing of the swing against the ball's arrival sets how clean the shot is), LOB sends it high and deep;
## the stick at the moment of the hit aims it — across for the line, forward to go deep, back for a short angle.

const HALF_L := 11.885
const HALF_W := 4.115
const SERVICE := 6.40          # the service line, from the net
const NET_H := 0.914
const G := 9.81
const SPEED := 6.4             # running, m/s
const REACH := 1.55            # how far from the body a ball can be struck (on the ground)
const HIT_LOW := 0.1           # the contact window's heights
const HIT_HIGH := 2.7
const SWING_WIN := 0.3         # a swing is live this long after HIT
const SWEET := 0.9             # the clean contact: the ball this far out from the body
const METER_S := 1.0           # the serve meter, empty to full
const METER_SWEET := 0.82
const METER_GREEN := 0.07
const GAMES_TO := 4
const POINT_PAUSE := 1.7

## players: [you, the rival]; { pos, vel, face (rad, toward the net), swing (s left), kind ("fore"/"back"/"serve"/"lob"),
## hits (total strikes) }
var players: Array = []
var ball := { "pos": Vector2.ZERO, "z": 1.0, "vel": Vector2.ZERO, "vz": 0.0, "live": false, "bounces": 0, "last": -1, "serve": false }
var points := [0, 0]
var games := [0, 0]
var tiebreak := false
var tb_points := 0             # points played in the tiebreak (for the serve's turns)
var server := 0
var faults := 0
## serve (waiting on the server) · rally · point (the pause after one) · over
var phase := "serve"
var meter := -1.0              # the serve meter while SERVE is held (-1: not serving)
var pause_t := 0.0
var serve_wait := 0.0          # the rival's beat before its serve
var winner := -1
var rally := 0                 # strikes in this point
## [{ type, text, by }] for the view's call-outs and sounds; it clears them
var events: Array = []
var autoplay := false          # both sides on the AI (look-dev, tests)
var difficulty := 0.62         # the rival: 0 (hacker) .. 1 (pro)
var rng := RandomNumberGenerator.new()
var _hit_was := false
var _lob_was := false
var _serve_was := false
var _last_aim := Vector2.ZERO

func _init(seed := 0) -> void:
	rng.seed = seed if seed != 0 else 7
	for k in 2:
		players.append({ "pos": Vector2.ZERO, "vel": Vector2.ZERO, "face": 0.0, "swing": 0.0, "kind": "", "hits": 0 })
	_set_serve()

## which way a player faces the net: -1 for you (your half is x < 0), +1 for the rival
static func side(k: int) -> float:
	return -1.0 if k == 0 else 1.0

func receiver() -> int:
	return 1 - server

## the court the serve goes from: the deuce court (the server's right) on an even point count, the ad court on odd
func _serve_y(k: int) -> float:
	var played: int = tb_points if tiebreak else points[0] + points[1]
	# facing +x (you), your right hand is -y; facing -x (the rival), its right is +y
	var right := -1.0 if k == 0 else 1.0
	return (right if played % 2 == 0 else -right) * 1.6

func _set_serve() -> void:
	phase = "serve"
	faults = 0               # a new point (a second serve puts its fault back: _fault)
	ball.live = false
	ball.serve = false
	ball.bounces = 0
	ball.last = -1
	meter = -1.0
	rally = 0
	serve_wait = 0.9
	var sy := _serve_y(server)
	players[server].pos = Vector2(side(server) * (HALF_L + 0.3), sy)
	var r := receiver()
	players[r].pos = Vector2(side(r) * (HALF_L + 0.5), -sy * 0.8)
	for k in 2:
		players[k].vel = Vector2.ZERO
		players[k].face = 0.0 if k == 0 else PI
		players[k].swing = 0.0
	ball.pos = players[server].pos + Vector2(-side(server) * 0.3, -0.35 * side(server))
	ball.z = 1.0

# ------------------------------------------------------------------------------------------------- the frame
func tick(dt: float, input := {}) -> void:
	if phase == "over":
		return
	if phase == "point":
		pause_t -= dt
		_drift_home(0, dt)
		_drift_home(1, dt)
		if pause_t <= 0.0:
			_set_serve()
		return
	for k in 2:
		if k == 0 and not autoplay:
			_user(dt, input)
		else:
			_ai(k, dt)
		var p: Dictionary = players[k]
		p.swing = maxf(0.0, float(p.swing) - dt)
		var pos: Vector2 = p.pos + (p.vel as Vector2) * dt
		# your half and a margin behind and beside it (no crossing the net)
		pos.x = clampf(pos.x, -HALF_L - 5.0, -0.6) if k == 0 else clampf(pos.x, 0.6, HALF_L + 5.0)
		pos.y = clampf(pos.y, -HALF_W - 3.5, HALF_W + 3.5)
		p.pos = pos
	if phase == "rally":
		_ball(dt)
		for k in 2:
			_try_strike(k)

# ------------------------------------------------------------------------------------------------- the player
func _user(dt: float, input: Dictionary) -> void:
	var p: Dictionary = players[0]
	var mv: Vector2 = input.get("move", Vector2.ZERO)
	var hit := bool(input.get("hit", false))
	var lob := bool(input.get("lob", false))
	if mv.length() > 0.1:
		_last_aim = mv
	if phase == "serve" and server == 0:
		p.vel = Vector2(0, mv.y * 2.0)      # a step along the baseline before the serve
		if hit:
			meter = 0.0 if meter < 0.0 else minf(1.0, meter + dt / METER_S)
		elif _serve_was and meter >= 0.0:
			var q := 1.0 - clampf(absf(meter - METER_SWEET) / 0.5, 0.0, 1.0)
			var perfect := absf(meter - METER_SWEET) <= METER_GREEN
			_serve(0, 1.0 if perfect else q * 0.82, mv.y)
			meter = -1.0
		_serve_was = hit
		_hit_was = hit
		return
	p.vel = (p.vel as Vector2).lerp(mv.limit_length(1.0) * SPEED, minf(1.0, dt * 12.0))
	if (hit and not _hit_was) or (lob and not _lob_was):
		p.swing = SWING_WIN
		p.kind = "lob" if lob else _side_of(0)
	_hit_was = hit
	_lob_was = lob

## a forehand or a backhand: which side of the body the ball is coming to (your forehand is your right: -y facing +x)
func _side_of(k: int) -> String:
	var d: float = (ball.pos as Vector2).y - (players[k].pos as Vector2).y
	if k == 0:
		return "fore" if d < 0.0 else "back"
	return "fore" if d > 0.0 else "back"

# ------------------------------------------------------------------------------------------------- the rival
func _ai(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	if phase == "serve":
		p.vel = Vector2.ZERO
		if server == k:
			serve_wait -= dt
			if serve_wait <= 0.0:
				var q := clampf(difficulty + rng.randf_range(-0.25, 0.2), 0.2, 1.0)
				_serve(k, q, rng.randf_range(-1.0, 1.0))
		return
	var want := Vector2(side(k) * (HALF_L - 0.5), 0.0)
	var coming: bool = ball.live and float((ball.vel as Vector2).x) * side(k) > 0.0 and int(ball.last) != k
	if coming:
		want = _intercept(k)
	var to := want - (p.pos as Vector2)
	var urgency := clampf(to.length() / 1.2, 0.0, 1.0)
	var top := SPEED * lerpf(0.78, 1.0, difficulty)
	p.vel = (p.vel as Vector2).lerp(to.normalized() * top * urgency, minf(1.0, dt * 9.0))
	if coming and p.swing <= 0.0:
		var bp: Vector2 = ball.pos
		if bp.distance_to(p.pos) < REACH + 0.6 and float(ball.z) < HIT_HIGH:
			p.swing = SWING_WIN
			p.kind = "lob" if rng.randf() < 0.08 else _side_of(k)

## where k should stand to meet the ball: its flight stepped ahead to the first good contact on k's side, the body
## SWEET to the side of it
func _intercept(k: int) -> Vector2:
	var pos: Vector2 = ball.pos
	var z: float = ball.z
	var vel: Vector2 = ball.vel
	var vz: float = ball.vz
	var bounced: int = ball.bounces
	var h := 1.0 / 30.0
	for i in 120:
		pos += vel * h
		vz -= G * h
		z += vz * h
		if z <= 0.0 and vz < 0.0:
			z = 0.0
			vz = -vz * 0.72
			vel *= 0.82
			bounced += 1
		if pos.x * side(k) > 0.5 and bounced >= 1 and z > 0.5 and z < 1.6 and vz < 0.0:
			break
		if absf(pos.x) > HALF_L + 4.0:
			break
	# the ball on the forehand (your -y, the rival's +y), SWEET out from the body
	var off := SWEET * (1.0 if k == 0 else -1.0)
	return Vector2(clampf(pos.x, -HALF_L - 4.5, HALF_L + 4.5), pos.y + off)

func _drift_home(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	p.vel = (p.vel as Vector2).lerp(Vector2.ZERO, minf(1.0, dt * 6.0))
	p.pos = (p.pos as Vector2) + (p.vel as Vector2) * dt

# ------------------------------------------------------------------------------------------------- strikes
## the serve: `q` 0..1 (1 = the green), `aim` -1..1 toward the box's outside / inside line
func _serve(k: int, q: float, aim: float) -> void:
	var p: Dictionary = players[k]
	p.kind = "serve"
	p.swing = SWING_WIN
	p.hits = int(p.hits) + 1
	var sy: float = (p.pos as Vector2).y
	# the box across: the other half of the court in y, between the net and the service line
	var box_y := -signf(sy) if sy != 0.0 else 1.0
	var tx := -side(k) * lerpf(SERVICE * 0.55, SERVICE * 0.92, q)
	var ty := box_y * HALF_W * clampf(0.5 + aim * 0.38 * box_y, 0.12, 0.92)
	# the miss: a poor serve wanders, a weak one may find the net or the long line
	var err := (1.0 - q) * 2.6
	var target := Vector2(tx + rng.randf_range(-err, err) * 0.9, ty + rng.randf_range(-err, err) * 0.7)
	var speed := lerpf(20.0, 46.0, q)
	ball.pos = (p.pos as Vector2) + Vector2(-side(k) * 0.15, 0)
	ball.z = 2.75
	ball.live = true
	ball.serve = true
	ball.bounces = 0
	ball.last = k
	_launch(target, speed, q < 0.25)
	phase = "rally"
	rally = 1
	events.append({ "type": "serve", "text": "", "by": k })

## a rally shot: `q` the contact's quality 0..1, `aim` the stick (x deep/short, y across), `lob` high and deep
func _strike(k: int, q: float, aim: Vector2, lob: bool) -> void:
	var p: Dictionary = players[k]
	p.hits = int(p.hits) + 1
	rally += 1
	var away := -side(k)                     # the far side's sign in x
	var depth := clampf(0.72 + aim.x * 0.22, 0.38, 0.95)
	if lob:
		depth = 0.9
	var tx := away * HALF_L * depth
	var ty := clampf(aim.y, -1.0, 1.0) * HALF_W * 0.85
	var err := (1.0 - q) * 3.0
	var target := Vector2(tx + rng.randf_range(-err, err), ty + rng.randf_range(-err, err))
	var speed := (11.0 if lob else lerpf(17.0, 31.0, q))
	ball.bounces = 0
	ball.last = k
	ball.serve = false
	_launch(target, speed, q < 0.12, lob)
	events.append({ "type": "hit", "text": "", "by": k, "kind": "lob" if lob else String(p.kind), "q": q })

## sends the ball from where it is to land at `target` at about `speed` m/s across the ground; raises the arc until it
## clears the net (unless `net` — a mistimed ball that finds the tape)
func _launch(target: Vector2, speed: float, net := false, lob := false) -> void:
	var from: Vector2 = ball.pos
	var d := from.distance_to(target)
	var t := clampf(d / speed, 0.45, 3.0)
	if lob:
		t = maxf(t, 2.1)
	for i in 30:
		var vel := (target - from) / t
		var vz := (0.0 - float(ball.z) + 0.5 * G * t * t) / t
		var tn := (0.0 - from.x) / vel.x if absf(vel.x) > 0.01 else -1.0
		var zn := float(ball.z) + vz * tn - 0.5 * G * tn * tn
		ball.vel = vel
		ball.vz = vz
		if net or tn < 0.0 or zn > NET_H + 0.25:
			break
		t += 0.06
	if net:
		# into the tape: the same line, a lower arc
		ball.vz = float(ball.vz) * 0.55

## a live swing meets the ball when it's in reach, at a height a racket gets to, on k's side, after it was hit by the
## other player — and (a serve) after it bounced. The quality: how close to the sweet distance, and how early in the swing
func _try_strike(k: int) -> void:
	var p: Dictionary = players[k]
	if float(p.swing) <= 0.0 or not ball.live or int(ball.last) == k:
		return
	var bp: Vector2 = ball.pos
	if bp.x * side(k) < 0.0:
		return
	if bool(ball.serve) and int(ball.bounces) == 0:
		return      # the return of serve comes off the bounce
	var z: float = ball.z
	if z < HIT_LOW or z > HIT_HIGH:
		return
	var d := bp.distance_to(p.pos)
	if d > REACH:
		return
	var spot := 1.0 - clampf(absf(d - SWEET) / REACH, 0.0, 1.0)
	var timing := clampf(float(p.swing) / SWING_WIN, 0.0, 1.0)      # met early in the swing: struck through
	var q := clampf(spot * 0.65 + timing * 0.35, 0.0, 1.0)
	var aim := Vector2.ZERO
	var lob := String(p.kind) == "lob"
	if k == 0 and not autoplay:
		# your stick, turned so forward is away from you: x deep, y across
		aim = Vector2(_last_aim.x * side(0) * -1.0, _last_aim.y)
	else:
		# the rival goes away from you: the far corner from where you stand, deeper when it can
		var you: Vector2 = players[1 - k].pos
		aim = Vector2(rng.randf_range(-0.2, 0.9), -signf(you.y) * rng.randf_range(0.4, 1.0) if absf(you.y) > 0.6 else rng.randf_range(-1.0, 1.0))
		q = clampf(q * 0.4 + difficulty * 0.6 + rng.randf_range(-0.15, 0.1), 0.05, 1.0)
	p.swing = 0.0
	_strike(k, q, aim, lob)

# ------------------------------------------------------------------------------------------------- the ball
func _ball(dt: float) -> void:
	if not ball.live:
		return
	var was: Vector2 = ball.pos
	ball.pos = was + (ball.vel as Vector2) * dt
	ball.vz = float(ball.vz) - G * dt
	ball.z = float(ball.z) + float(ball.vz) * dt
	var now: Vector2 = ball.pos
	# the net: crossing x = 0 below the tape
	if signf(was.x) != signf(now.x) and was.x != 0.0:
		var u := absf(was.x) / maxf(absf(now.x - was.x), 1e-4)
		var zc := float(ball.z) - float(ball.vz) * dt * (1.0 - u)
		if zc < NET_H:
			events.append({ "type": "net", "text": "NET", "by": ball.last })
			if bool(ball.serve):
				_fault()
			else:
				_point(1 - int(ball.last), "NET")
			return
	if float(ball.z) <= 0.0 and float(ball.vz) < 0.0:
		ball.z = 0.0
		_bounce()
		return
	# it flew off without a bounce (a wild one) — out
	if absf(now.x) > HALF_L + 12.0 or absf(now.y) > HALF_W + 10.0:
		if bool(ball.serve):
			_fault()
		else:
			_point(1 - int(ball.last), "OUT")

func _bounce() -> void:
	var bp: Vector2 = ball.pos
	var hitter := int(ball.last)
	var far := 1 - hitter
	events.append({ "type": "bounce", "text": "", "by": hitter, "at": bp })
	if int(ball.bounces) == 0:
		if bool(ball.serve):
			# the serve's box: the far side, inside the service line, across from the server
			var sy: float = (players[hitter].pos as Vector2).y
			var in_box := bp.x * side(far) > 0.0 and absf(bp.x) <= SERVICE and absf(bp.y) <= HALF_W and (signf(bp.y) == -signf(sy) or absf(bp.y) < 0.05)
			if not in_box:
				_fault()
				return
		elif not (bp.x * side(far) > 0.0 and absf(bp.x) <= HALF_L and absf(bp.y) <= HALF_W):
			_point(far, "OUT")
			return
		ball.bounces = 1
		ball.vz = -float(ball.vz) * 0.72
		ball.vel = (ball.vel as Vector2) * 0.82
		return
	# a second bounce: the far player never got to it
	if bool(ball.serve) and rally <= 1:
		_point(hitter, "ACE")
	else:
		_point(hitter, "WINNER")

func _fault() -> void:
	faults += 1
	ball.live = false
	if faults >= 2:
		events.append({ "type": "call", "text": "DOUBLE FAULT", "by": server })
		_point(receiver(), "")
		return
	events.append({ "type": "call", "text": "FAULT", "by": server })
	# the second serve, from the same court
	var keep := faults
	phase = "serve"
	_set_serve()
	faults = keep

# ------------------------------------------------------------------------------------------------- the score
func _point(w: int, why: String) -> void:
	ball.live = false
	var l := 1 - w
	if why != "":
		events.append({ "type": "call", "text": why, "by": w })
	if tiebreak:
		points[w] += 1
		tb_points += 1
		if points[w] >= 7 and points[w] - points[l] >= 2:
			_game(w)
			return
		# the tiebreak's serve: one point, then two each
		if tb_points % 2 == 1:
			server = 1 - server
	else:
		points[w] += 1
		if points[w] >= 4 and points[w] - points[l] >= 2:
			_game(w)
			return
	events.append({ "type": "point", "text": score_text(), "by": w })
	phase = "point"
	pause_t = POINT_PAUSE

func _game(w: int) -> void:
	games[w] += 1
	points = [0, 0]
	var l := 1 - w
	if tiebreak or (games[w] >= GAMES_TO and games[w] - games[l] >= 2):
		phase = "over"
		winner = w
		events.append({ "type": "over", "text": "GAME, SET AND MATCH" if w == 0 else "SET TO THE RIVAL", "by": w })
		return
	events.append({ "type": "game", "text": "GAME", "by": w })
	if games[0] == GAMES_TO and games[1] == GAMES_TO:
		tiebreak = true
		tb_points = 0
		events.append({ "type": "call", "text": "TIEBREAK", "by": w })
	server = 1 - server
	phase = "point"
	pause_t = POINT_PAUSE

const CALLS := ["0", "15", "30", "40"]
## the point score as the umpire says it, the server's first
func score_text() -> String:
	if tiebreak:
		return "%d – %d" % [points[0], points[1]]
	var a: int = points[0]
	var b: int = points[1]
	if a >= 3 and b >= 3:
		if a == b:
			return "DEUCE"
		return "ADVANTAGE " + ("YOU" if a > b else "RIVAL")
	return "%s – %s" % [CALLS[mini(a, 3)], CALLS[mini(b, 3)]]
