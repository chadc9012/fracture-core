extends RefCounted
## Beach volleyball, 2 v 2 (owner, Dec 5 list "Activities: … beach volleyball …", Dec 6). Pure logic, no nodes, like
## tennis_game.gd: volley_view.gd feeds it the player's input and draws what it holds.
##
## Court space: metres on the sand, x along the court (your side x < 0, the rivals' x > 0, the net at 0), y across it
## (the lines at ±HALF_W). Heights are separate: the ball's `z`, a player's `jump`.
##
## The beach game's rules: rally scoring, a set to TARGET won by two; the side that wins a rally serves the next, and a
## side winning the serve back changes server (the partners take turns); three touches a side — pass, set, attack — and
## no one touches twice in a row; the ball under the tape or landing out is the other side's point.
##
## Players 0 and 1 are your side (0 is you, 1 your partner, on the AI); 2 and 3 the rivals. The flow every side plays:
## the one nearer the ball PASSES it up to the setting spot, the partner SETS it high by the net for the passer, and the
## passer ATTACKS — a spike (hard, down into the far court) or a shot (soft over the block).
## You: the stick moves you; BUMP passes or sets when the ball comes to you (pressed as it arrives); on the third touch
## SPIKE spikes and BUMP plays the soft shot; the stick at the moment of the attack aims it; SERVE holds a meter like the
## tennis serve (let go in the green).

const HALF_L := 8.0
const HALF_W := 4.0
const NET_H := 2.43
const G := 9.0                 # a touch under 9.81: the beach ball hangs a little in the sea breeze
const SPEED := 5.0             # running on sand
const REACH := 1.35
const LOW := 0.15              # a pass or a set: from the sand up to overhead
const HIGH := 2.7
const SPIKE_LOW := 2.3         # an attack: the ball up at a jumping reach
const SPIKE_HIGH := 3.8
const TOUCH_WIN := 0.35        # a press stays live this long
const TARGET := 15
const POINT_PAUSE := 1.8
const METER_S := 1.0
const METER_SWEET := 0.8
const METER_GREEN := 0.08
## the side's spots: where a pass goes up (the setter's spot) and where the set comes down (the hitter's, by the net)
const SET_X := 2.2
const HIT_X := 1.1

## { team, pos, vel, jump, jump_v, act ("" / "pass" / "set" / "spike" / "shot" / "serve" / "dig"), act_t, touches }
var players: Array = []
var ball := { "pos": Vector2.ZERO, "z": 1.0, "vel": Vector2.ZERO, "vz": 0.0, "live": false, "side": 0, "serve": false }
var score := [0, 0]
var serve_team := 0
var server := [0, 2]           # who serves next for each team
var touches := 0               # touches on the side the ball is on
var last := -1                 # the last player to touch it
var first := -1                # who passed (they attack this side's ball)
var phase := "serve"           # serve · rally · point · over
var meter := -1.0
var pause_t := 0.0
var serve_wait := 0.0
var winner := -1
var rally := 0
var events: Array = []
var autoplay := false
var difficulty := 0.6
var rng := RandomNumberGenerator.new()
var _press := { "bump": 0.0, "spike": 0.0 }
var _bump_was := false
var _spike_was := false
var _serve_was := false
var _aim := Vector2.ZERO
var _pace := 0.0               # the ball in flight: a spike's pace, 0 for a shot or a set, -1 for a serve
var _dig_roll := 0.0           # rolled as it crosses: whether the AI side gets to it

func _init(seed := 0) -> void:
	rng.seed = seed if seed != 0 else 11
	for k in 4:
		players.append({ "team": 0 if k < 2 else 1, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "jump": 0.0, "jump_v": 0.0, "act": "", "act_t": 0.0, "touches": 0 })
	_set_serve()

static func side(team: int) -> float:
	return -1.0 if team == 0 else 1.0

static func team_of(k: int) -> int:
	return 0 if k < 2 else 1

func mate(k: int) -> int:
	return k + 1 if k % 2 == 0 else k - 1

func _set_serve() -> void:
	phase = "serve"
	ball.live = false
	touches = 0
	last = -1
	first = -1
	rally = 0
	meter = -1.0
	serve_wait = 1.1
	_press.bump = 0.0
	_press.spike = 0.0
	for k in 4:
		var t := team_of(k)
		var p: Dictionary = players[k]
		p.vel = Vector2.ZERO
		p.jump = 0.0
		p.jump_v = 0.0
		p.act = ""
		# the receiving pair spread across their half; the server's partner stands at the net
		var along := 4.6
		var across := -1.8 if k % 2 == 0 else 1.8
		p.pos = Vector2(side(t) * along, across)
	var s: int = server[serve_team]
	players[s].pos = Vector2(side(serve_team) * (HALF_L + 1.0), -1.0 if s % 2 == 0 else 1.0)
	players[mate(s)].pos = Vector2(side(serve_team) * 1.6, 0.0)
	ball.pos = players[s].pos
	ball.z = 1.1

# ------------------------------------------------------------------------------------------------- the frame
func tick(dt: float, input := {}) -> void:
	if phase == "over":
		return
	if phase == "point":
		pause_t -= dt
		for k in 4:
			_settle(k, dt)
		if pause_t <= 0.0:
			_set_serve()
		return
	_press.bump = maxf(0.0, float(_press.bump) - dt)
	_press.spike = maxf(0.0, float(_press.spike) - dt)
	for k in 4:
		if k == 0 and not autoplay:
			_user(dt, input)
		else:
			_ai(k, dt)
		_body(k, dt)
	if phase == "rally" and ball.live:
		_ball(dt)
		if phase == "rally":
			for k in 4:
				_try_touch(k)

func _body(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	var pos: Vector2 = p.pos + (p.vel as Vector2) * dt
	var t := team_of(k)
	pos.x = clampf(pos.x, -HALF_L - 3.0, -0.4) if t == 0 else clampf(pos.x, 0.4, HALF_L + 3.0)
	if phase == "serve" and k == server[serve_team]:
		pos.x = side(t) * (HALF_L + 1.0)
	pos.y = clampf(pos.y, -HALF_W - 3.0, HALF_W + 3.0)
	p.pos = pos
	if float(p.jump) > 0.0 or float(p.jump_v) > 0.0:
		p.jump_v = float(p.jump_v) - G * dt
		p.jump = maxf(0.0, float(p.jump) + float(p.jump_v) * dt)
		if float(p.jump) <= 0.0:
			p.jump_v = 0.0
	p.act_t = maxf(0.0, float(p.act_t) - dt)

func _settle(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	p.vel = (p.vel as Vector2).lerp(Vector2.ZERO, minf(1.0, dt * 5.0))
	p.pos = (p.pos as Vector2) + (p.vel as Vector2) * dt
	p.jump = maxf(0.0, float(p.jump) - dt * 3.0)

# ------------------------------------------------------------------------------------------------- whose ball
## the player of `t` who plays the ball next: the first touch to whoever is nearer where it comes down, the second (the
## set) to the passer's partner, the third (the attack) to the passer
func responsible(t: int) -> int:
	if not ball.live or int(ball.side) != t:
		return -1
	var a := 0 if t == 0 else 2
	if touches == 0:
		var spot := landing(t)
		return a if (players[a].pos as Vector2).distance_to(spot) <= (players[a + 1].pos as Vector2).distance_to(spot) else a + 1
	if touches == 1:
		return mate(first)
	return first

## where the ball will be at the touch's height on t's side (the flight stepped ahead): a pass or set at about 1 m
## (the dig and the bump), the attack at the hitter's reach
func landing(t: int) -> Vector2:
	var want_z := 2.95 if touches == 2 else 0.95
	var pos: Vector2 = ball.pos
	var z: float = ball.z
	var vel: Vector2 = ball.vel
	var vz: float = ball.vz
	var h := 1.0 / 30.0
	for i in 150:
		var nz := z + vz * h - 0.5 * G * h * h
		var npos := pos + vel * h
		vz -= G * h
		if npos.x * side(t) > 0.0 and vz < 0.0 and nz <= want_z:
			return npos
		pos = npos
		z = nz
		if z < -0.5:
			break
	return pos

# ------------------------------------------------------------------------------------------------- you
func _user(dt: float, input: Dictionary) -> void:
	var p: Dictionary = players[0]
	var mv: Vector2 = input.get("move", Vector2.ZERO)
	var bump := bool(input.get("bump", false))
	var spike := bool(input.get("spike", false))
	if mv.length() > 0.1:
		_aim = mv
	if phase == "serve" and server[serve_team] == 0:
		p.vel = Vector2.ZERO
		var hold := bump or spike
		if hold:
			meter = 0.0 if meter < 0.0 else minf(1.0, meter + dt / METER_S)
		elif _serve_was and meter >= 0.0:
			var perfect := absf(meter - METER_SWEET) <= METER_GREEN
			var q := 1.0 if perfect else (1.0 - clampf(absf(meter - METER_SWEET) / 0.5, 0.0, 1.0)) * 0.85
			_serve(0, q, _aim.y)
			meter = -1.0
		_serve_was = hold
		_bump_was = bump
		_spike_was = spike
		return
	p.vel = (p.vel as Vector2).lerp(mv.limit_length(1.0) * SPEED, minf(1.0, dt * 10.0))
	if bump and not _bump_was:
		_press.bump = TOUCH_WIN
	if spike and not _spike_was:
		_press.spike = TOUCH_WIN
		if touches == 2 and responsible(0) == 0:
			p.jump_v = 4.2          # the approach jump
			p.jump = 0.01
	_bump_was = bump
	_spike_was = spike

# ------------------------------------------------------------------------------------------------- the AI
func _ai(k: int, dt: float) -> void:
	var p: Dictionary = players[k]
	var t := team_of(k)
	if phase == "serve":
		p.vel = Vector2.ZERO
		if k == server[serve_team]:
			serve_wait -= dt
			if serve_wait <= 0.0:
				_serve(k, clampf(difficulty + rng.randf_range(-0.3, 0.25), 0.25, 1.0), rng.randf_range(-1.0, 1.0))
		return
	var want: Vector2
	var me := responsible(t)
	if me == k:
		want = landing(t)
		# the hitter's approach: in under the set, and a jump to meet it at its reach
		if touches == 2 and float(p.jump) <= 0.0 and float(ball.vz) < 0.0 and float(ball.z) < 4.2 and (ball.pos as Vector2).distance_to(p.pos) < 1.6:
			p.jump_v = 4.2
			p.jump = 0.01
	elif ball.live and int(ball.side) == t:
		# the partner of whoever plays it: the setter waits on the setting spot, the passer comes to the net to hit
		want = Vector2(side(t) * SET_X, 0.0) if touches == 0 else Vector2(side(t) * HIT_X, (players[k].pos as Vector2).y * 0.5)
	else:
		# defence: both back to cover the court
		want = Vector2(side(t) * 4.6, -1.8 if k % 2 == 0 else 1.8)
	var to := want - (p.pos as Vector2)
	var top := SPEED * lerpf(0.8, 1.05, difficulty)
	p.vel = (p.vel as Vector2).lerp(to.limit_length(1.0) * top * clampf(to.length() / 0.6, 0.0, 1.0), minf(1.0, dt * 8.0))

# ------------------------------------------------------------------------------------------------- touches
func _try_touch(k: int) -> void:
	var t := team_of(k)
	if not ball.live or int(ball.side) != t or k == last or responsible(t) != k:
		return
	if ball.serve:
		return                      # the serve is the receivers' once it is over the tape
	var p: Dictionary = players[k]
	var bp: Vector2 = ball.pos
	if bp.distance_to(p.pos) > REACH:
		return
	var z: float = ball.z
	var attack := touches == 2
	var lo := SPIKE_LOW if attack else LOW
	var hi := SPIKE_HIGH if attack else HIGH
	var user := k == 0 and not autoplay
	if user:
		if attack:
			var sp := float(_press.spike) > 0.0
			var bu := float(_press.bump) > 0.0
			if sp and z >= SPIKE_LOW - 0.3 and z <= SPIKE_HIGH:
				_attack(k, true, _quality(k, true))
			elif bu and z >= LOW and z <= HIGH + 0.6:
				_attack(k, false, _quality(k, false))
			return
		if float(_press.bump) <= 0.0 and float(_press.spike) <= 0.0:
			return
		if z < lo or z > hi:
			return
		_pass_or_set(k, _quality(k, false))
		return
	# the AI touches as it comes into reach at the right height
	if attack:
		if z < lo - 0.3 or z > hi:
			# a set it can't jump to: it plays a shot from the sand
			if z >= LOW and z <= HIGH and float(ball.vz) < 0.0:
				_attack(k, false, clampf(difficulty * 0.8, 0.2, 1.0))
			return
		_attack(k, rng.randf() > 0.25, clampf(difficulty + rng.randf_range(-0.3, 0.2), 0.05, 1.0))
		return
	if z < lo or z > hi:
		return
	if touches == 0 and _dig_roll > dig_chance():
		return                      # beaten: the spike (or the serve) is past them
	_pass_or_set(k, clampf(difficulty + rng.randf_range(-0.25, 0.25), 0.1, 1.0))

## the AI's chance of getting the first touch on what comes over: a serve is usually passed, a soft shot usually run down,
## a spike less often the harder it is hit
func dig_chance() -> float:
	if _pace < 0.0:
		return clampf(0.75 + difficulty * 0.2, 0.0, 0.97)
	if _pace == 0.0:
		return clampf(0.6 + difficulty * 0.3, 0.0, 0.95)
	return clampf(0.2 + difficulty * 0.55 - (_pace - 13.0) / 9.0 * 0.35, 0.08, 0.85)

## how clean your touch is: the ball near the middle of your reach, the press early in its window
func _quality(k: int, attack: bool) -> float:
	var d := (ball.pos as Vector2).distance_to(players[k].pos)
	var spot := 1.0 - clampf(d / REACH, 0.0, 1.0)
	var w := float(_press.spike if attack else _press.bump) / TOUCH_WIN
	return clampf(spot * 0.6 + w * 0.4 + 0.1, 0.0, 1.0)

func _pass_or_set(k: int, q: float) -> void:
	var t := team_of(k)
	var p: Dictionary = players[k]
	touches += 1
	if touches == 1:
		first = k
	var err := (1.0 - q) * 2.2
	var target: Vector2
	var peak: float
	var end_z: float
	if touches == 1:
		target = Vector2(side(t) * SET_X, 0.0)          # up to the setting spot
		peak = 4.6
		end_z = 0.95
		p.act = "pass"
	else:
		var hitter: Dictionary = players[first]
		target = Vector2(side(t) * HIT_X, clampf((hitter.pos as Vector2).y, -HALF_W + 0.6, HALF_W - 0.6))
		peak = 5.2
		end_z = 2.95
		p.act = "set"
	p.act_t = 0.5
	_pace = 0.0
	target += Vector2(rng.randf_range(-err, err) * 0.7, rng.randf_range(-err, err))
	_lob(target, peak, end_z)
	last = k
	rally += 1
	events.append({ "type": "touch", "kind": p.act, "by": k, "q": q })

## the attack: a spike goes hard and down into the far court, a shot floats over the block; `q` sets its pace and how
## true it goes (a poor one finds the net or the sand outside)
func _attack(k: int, spike: bool, q: float) -> void:
	var t := team_of(k)
	var p: Dictionary = players[k]
	var away := -side(t)
	var aim := _aim if (k == 0 and not autoplay) else Vector2(rng.randf_range(-0.6, 0.9), rng.randf_range(-1.0, 1.0))
	# the stick in court space: forward (toward the net, +x for you) deep, across for the lines
	var depth := clampf(0.6 + (aim.x * -side(t)) * 0.3, 0.25, 0.95)
	var tx := away * HALF_L * depth
	var ty := clampf(aim.y, -1.0, 1.0) * HALF_W * 0.85
	# the AI aims at the open sand: away from the defender nearer the line it would go to
	if not (k == 0 and not autoplay):
		var d := _far_defender(1 - t, Vector2(tx, ty))
		if d >= 0 and (players[d].pos as Vector2).distance_to(Vector2(tx, ty)) < 1.5:
			ty = -ty if absf(ty) > 0.8 else (2.8 if (players[d].pos as Vector2).y < 0.0 else -2.8)
	var err := (1.0 - q) * (2.6 if spike else 1.6)
	var target := Vector2(tx + rng.randf_range(-err, err), ty + rng.randf_range(-err, err))
	ball.side = t
	touches += 1
	last = k
	rally += 1
	p.act = "spike" if spike else "shot"
	p.act_t = 0.5
	_pace = lerpf(13.0, 22.0, q) if spike else 0.0
	if spike:
		_drive(target, lerpf(13.0, 22.0, q), q < 0.15)
	else:
		_lob(target, 4.0, 0.0)
	events.append({ "type": "touch", "kind": p.act, "by": k, "q": q })

func _far_defender(t: int, at: Vector2) -> int:
	var a := 0 if t == 0 else 2
	return a if (players[a].pos as Vector2).distance_to(at) < (players[a + 1].pos as Vector2).distance_to(at) else a + 1

func _serve(k: int, q: float, aim: float) -> void:
	var t := team_of(k)
	var p: Dictionary = players[k]
	p.act = "serve"
	p.act_t = 0.6
	var away := -side(t)
	var target := Vector2(away * lerpf(3.0, 7.0, rng.randf_range(0.3, 1.0)), clampf(aim, -1.0, 1.0) * HALF_W * 0.7)
	var err := (1.0 - q) * 3.0
	target += Vector2(rng.randf_range(-err, err), rng.randf_range(-err, err))
	ball.pos = (p.pos as Vector2) + Vector2(away * 0.3, 0)
	ball.z = 2.6
	ball.live = true
	ball.serve = true
	ball.side = t
	touches = 0
	last = k
	first = -1
	phase = "rally"
	_drive(target, lerpf(10.0, 15.0, q), q < 0.2, 0.6)
	_pace = -1.0
	rally = 1
	events.append({ "type": "touch", "kind": "serve", "by": k, "q": q })

## a high ball from where it is to come down through `end_z` at `target`, topping out at `peak`
func _lob(target: Vector2, peak: float, end_z: float) -> void:
	var z0: float = ball.z
	peak = maxf(peak, z0 + 0.5)
	var vz := sqrt(2.0 * G * (peak - z0))
	var fall := sqrt(maxf(2.0 * G * (peak - end_z), 0.0)) / G
	var t := vz / G + fall
	ball.vz = vz
	ball.vel = (target - (ball.pos as Vector2)) / maxf(t, 0.3)

## a driven ball (a spike, a serve) at about `speed` across the ground, lifted only as much as it needs to clear the tape
## by `clear` (a mistimed one doesn't)
func _drive(target: Vector2, speed: float, net := false, clear := 0.3) -> void:
	var from: Vector2 = ball.pos
	var z0: float = ball.z
	var t := clampf(from.distance_to(target) / speed, 0.35, 3.0)
	for i in 40:
		var vel := (target - from) / t
		var vz := (0.0 - z0 + 0.5 * G * t * t) / t
		ball.vel = vel
		ball.vz = vz
		var tn := (0.0 - from.x) / vel.x if absf(vel.x) > 0.01 else -1.0
		var zn := z0 + vz * tn - 0.5 * G * tn * tn
		if net or tn < 0.0 or zn > NET_H + clear:
			break
		t += 0.05
	if net:
		ball.vz = float(ball.vz) - 2.5

# ------------------------------------------------------------------------------------------------- the ball
func _ball(dt: float) -> void:
	var was: Vector2 = ball.pos
	ball.pos = was + (ball.vel as Vector2) * dt
	ball.vz = float(ball.vz) - G * dt
	ball.z = float(ball.z) + float(ball.vz) * dt
	var now: Vector2 = ball.pos
	if signf(was.x) != signf(now.x) and was.x != 0.0:
		var zc := float(ball.z) - float(ball.vz) * dt * 0.5
		if zc < NET_H:
			events.append({ "type": "call", "text": "INTO THE NET", "by": last })
			_point(1 - team_of(last), "")
			return
		# over: the other side's three touches start
		ball.side = 0 if now.x < 0.0 else 1
		ball.serve = false
		touches = 0
		first = -1
		_dig_roll = rng.randf()
	if float(ball.z) <= 0.0:
		ball.z = 0.0
		var inside := absf(now.x) <= HALF_L and absf(now.y) <= HALF_W
		var landed_side := 0 if now.x < 0.0 else 1
		events.append({ "type": "land", "at": now, "in": inside })
		if inside:
			_point(1 - landed_side, "KILL" if team_of(last) != landed_side else "")
		else:
			# out: the side that touched it last loses the rally (an untouched serve out included)
			_point(1 - team_of(last), "OUT")

func _point(w: int, why: String) -> void:
	ball.live = false
	score[w] += 1
	if why != "":
		events.append({ "type": "call", "text": why, "by": w })
	if score[w] >= TARGET and score[w] - score[1 - w] >= 2:
		phase = "over"
		winner = w
		events.append({ "type": "over", "text": "MATCH — YOUR SIDE" if w == 0 else "MATCH — THE RIVALS", "by": w })
		return
	events.append({ "type": "point", "text": "%d – %d" % [score[0], score[1]], "by": w })
	if w != serve_team:
		# the serve won back: the side's other player serves
		serve_team = w
		server[w] = mate(server[w])
	phase = "point"
	pause_t = POINT_PAUSE
