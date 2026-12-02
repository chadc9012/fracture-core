extends RefCounted
## The battle royale's rules on Fracture Isle (owner, Dec 1: a real full lobby, Solo / Duo / Squads, like CoD Warzone,
## Fortnite, Battlefield). Pure: no nodes. royale_view.gd owns one and asks it each frame.
##
##   The lobby   LOBBY players in squads of `team_size` (1 solo, 2 duo, 3 squads): yours and the rest. Every rival squad
##               has a place on the island and a head count from the first second. The squads far from you fight it out
##               among themselves here — when two meet, one loses people; the storm takes the ones caught outside — and
##               the kill feed says so. A squad that comes within ACTIVATE m of you (and while fewer than MAX_ACTIVE are
##               already on the field) is handed to the view to put down as real bots (`take_activations`); from then
##               its people fall only to real shots (`member_down`).
##   The circle Fortnite's moving storm: PHASES circles, each smaller and its centre somewhere inside the last one
##               (always over land), a hold then a close, the storm's burn rising phase by phase.
##   The end    the last squad standing wins; your squad is out when you and your squadmates are all down.
##
## Names the view already used on killbox_match.gd (radius, phase, closing, clock, alive, placement(), player_kills,
## over, winner, reason, player_died(), score(), storm_damage(), tick(), wave_due) keep their meaning here.

const LOBBY := 48
const ACTIVATE := 230.0
const MAX_ACTIVE := 5
## radius, hold s, close s, burn per s — the first holds while the dropship crosses
const CIRCLES := [
	[760.0, 75.0, 55.0, 1.0],
	[460.0, 60.0, 45.0, 2.0],
	[270.0, 50.0, 40.0, 4.0],
	[150.0, 45.0, 35.0, 6.0],
	[75.0, 35.0, 30.0, 9.0],
	[30.0, 30.0, 25.0, 13.0],
	[0.0, 999.0, 0.0, 20.0],
]
const FIGHT_R := 120.0            # far squads this close fight
const FIGHT_RATE := 0.012         # per second per pair (x10): a member lost
const NAMES := ["Raven", "Kade", "Juno", "Vex", "Orrin", "Sable", "Nyx", "Bram", "Iko", "Wren", "Talon", "Mira", "Dax", "Rook",
	"Lyra", "Cato", "Ezra", "Fen", "Gale", "Holt", "Indi", "Jett", "Kira", "Lux", "Moss", "Nova", "Onyx", "Pax", "Quill", "Rhea",
	"Sol", "Tamsin", "Uma", "Vale", "Wolf", "Xan", "Yara", "Zed", "Ash", "Blaze", "Cruz", "Drift", "Echo", "Flint", "Grit", "Haze", "Ivo", "Jinx"]

var team_size := 3
## squads: { id, team (the enemies.gd team: you are 1, rivals 2…), alive (members up), p: Vector2 (where they are),
## goal: Vector2, active (real bots on the field), names: [] }
var squads: Array = []
var mine: Dictionary
var clock := 0.0
var phase := -1
var closing := false
var radius := 760.0
var centre := Vector2.ZERO
var next_centre := Vector2.ZERO
var _from_r := 760.0
var _from_c := Vector2.ZERO
var player_kills := 0
var squad_kills := 0
var over := false
var winner := ""
var reason := ""
var wave_due := false          # (killbox_match.gd's waves: none here, squads come to you)
var events: Array = []          # kill feed lines since the view last took them: { text, mine: bool }
var _activate: Array = []
var _rng := RandomNumberGenerator.new()
var land: Callable              # (Vector2) -> bool: a point is on dry land (the island)
var placed := 0                 # your squad's placing when it went out (0 while in)
## squads come to you (off: a test's quiet field)
var bring := true

func _init(size := 3, seed := 0, is_land: Callable = Callable()) -> void:
	team_size = clampi(size, 1, 3)
	_rng.seed = seed if seed != 0 else int(Time.get_unix_time_from_system())
	land = is_land if is_land.is_valid() else func(_p: Vector2) -> bool: return true
	var n := LOBBY / team_size
	var name_i := _rng.randi() % NAMES.size()
	for i in n:
		var names := []
		for k in team_size:
			names.append(NAMES[(name_i + i * team_size + k) % NAMES.size()])
		squads.append({ "id": i, "team": 1 if i == 0 else i + 1, "alive": team_size, "p": Vector2.ZERO, "goal": Vector2.ZERO, "active": i == 0, "names": names })
	mine = squads[0]
	centre = _land_point(Vector2.ZERO, 120.0)
	_from_c = centre
	next_centre = centre
	radius = CIRCLES[0][0]
	_from_r = radius
	_step_circle()

## where every rival squad comes down: spread over the island, on land
func drop_squads(spots: Array) -> void:
	for s in squads:
		if s == mine:
			continue
		var at: Vector2
		if not spots.is_empty() and _rng.randf() < 0.7:
			var sp: Dictionary = spots[_rng.randi() % spots.size()]
			at = Vector2(sp.p) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * float(sp.r) * 0.7
		else:
			at = Vector2(_rng.randf_range(-600, 600), _rng.randf_range(-600, 600))
		s.p = _land_point(at, 60.0)
		s.goal = s.p

func _land_point(near: Vector2, spread: float) -> Vector2:
	for i in 40:
		var q := near + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread))
		if land.call(q):
			return q
		near = near.lerp(Vector2.ZERO, 0.15)
	return Vector2.ZERO

func team_alive() -> int:
	return int(mine.alive)

## everyone still up
var alive: int:
	get:
		var n := 0
		for s in squads:
			n += int(s.alive)
		return n

func squads_left() -> int:
	return squads.filter(func(s): return int(s.alive) > 0).size()

## your squad's place if it went out now (or where it went out)
func placement() -> int:
	return placed if placed > 0 else squads_left()

func squad_of_team(team: int) -> Dictionary:
	for s in squads:
		if int(s.team) == team:
			return s
	return {}

# --------------------------------------------------------------------------------------------- the circle
func circle(k: int) -> Array:
	return CIRCLES[mini(k, CIRCLES.size() - 1)]

## seconds left in this hold or close
func phase_left() -> float:
	var t := clock
	for k in CIRCLES.size():
		var c: Array = CIRCLES[k]
		if t < float(c[1]):
			return float(c[1]) - t
		t -= float(c[1])
		if t < float(c[2]):
			return float(c[2]) - t
		t -= float(c[2])
	return 0.0

func _step_circle() -> void:
	# which phase the clock is in, and how far into it
	var t := clock
	var k := 0
	while k < CIRCLES.size() - 1 and t >= float(CIRCLES[k][1]) + float(CIRCLES[k][2]):
		t -= float(CIRCLES[k][1]) + float(CIRCLES[k][2])
		k += 1
	while phase < k or phase < 0:
		# into the next phase: this circle where the last one closed to, the next somewhere inside it, on land
		phase += 1
		_from_c = next_centre if phase > 0 else centre
		var r0: float = circle(phase)[0]
		var nr: float = circle(phase + 1)[0]
		var room := maxf(0.0, r0 - nr)
		next_centre = _from_c
		for i in 20:
			var q := _from_c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * room * 0.8
			if land.call(q):
				next_centre = q
				break
	var c: Array = circle(phase)
	if t < float(c[1]):
		closing = false
		radius = float(c[0])
		centre = _from_c
	else:
		closing = true
		var f := clampf((t - float(c[1])) / maxf(0.01, float(c[2])), 0.0, 1.0)
		radius = lerpf(float(c[0]), float(circle(phase + 1)[0]), f)
		centre = _from_c.lerp(next_centre, f)

func storm_damage(dist: float) -> float:
	if dist <= radius:
		return 0.0
	return float(circle(phase)[3])

# --------------------------------------------------------------------------------------------- the lobby
## one second's worth of the far fights, the storm on the far squads, squads walking to the circle, and who comes near
func tick(dt: float, you: Vector2 = Vector2.INF) -> void:
	wave_due = false
	if over:
		return
	clock += dt
	_step_circle()
	var far: Array = squads.filter(func(s): return int(s.alive) > 0 and not bool(s.active))
	for s in far:
		# toward the circle (inside it by a margin), at a walk
		var to: Vector2 = centre + (Vector2(s.p) - centre).limit_length(maxf(0.0, radius * 0.7))
		s.p = Vector2(s.p).move_toward(to, 3.2 * dt)
		# the storm
		var out := Vector2(s.p).distance_to(centre) - radius
		if out > 0.0 and _rng.randf() < dt * 0.03 * storm_damage(out + radius):
			_lose(s, -1, "the storm")
	# far squads that meet fight
	for i in far.size():
		for j in range(i + 1, far.size()):
			var a: Dictionary = far[i]
			var b: Dictionary = far[j]
			if int(a.alive) <= 0 or int(b.alive) <= 0:
				continue
			if Vector2(a.p).distance_to(b.p) < FIGHT_R and _rng.randf() < FIGHT_RATE * dt * 10.0:
				var loser := a if _rng.randf() < float(b.alive) / float(int(a.alive) + int(b.alive)) else b
				_lose(loser, int((b if loser == a else a).id), "")
	# who comes near you
	if you != Vector2.INF and bring:
		var active := squads.filter(func(s): return s != mine and bool(s.active) and int(s.alive) > 0).size()
		for s in far:
			if active >= MAX_ACTIVE:
				break
			if int(s.alive) > 0 and Vector2(s.p).distance_to(you) < ACTIVATE:
				s.active = true
				_activate.append(s)
				active += 1
	_check_end()

func _lose(s: Dictionary, by_id: int, how: String) -> void:
	s.alive = int(s.alive) - 1
	var who: String = s.names[clampi(int(s.alive), 0, s.names.size() - 1)]
	if by_id >= 0:
		var killer: Dictionary = squads[by_id]
		events.append({ "text": "%s eliminated %s" % [killer.names[0], who], "mine": false })
	else:
		events.append({ "text": "%s was taken by %s" % [who, how], "mine": false })
	if int(s.alive) <= 0:
		events.append({ "text": "Squad %s is out · %d left" % [s.names[0], squads_left()], "mine": false })

## squads the view must put on the field now (each once)
func take_activations() -> Array:
	var out := _activate
	_activate = []
	return out

func take_events() -> Array:
	var out := events
	events = []
	return out

## a real bot of squad `team` went down; by your squad (by_player: your own shot)
func member_down(team: int, by_mine: bool, by_player: bool) -> void:
	var s := squad_of_team(team)
	if s.is_empty() or int(s.alive) <= 0:
		return
	s.alive = int(s.alive) - 1
	if by_mine:
		squad_kills += 1
	if by_player:
		player_kills += 1
	if int(s.alive) <= 0:
		events.append({ "text": "Squad %s is out · %d left" % [s.names[0], squads_left()], "mine": by_mine })
	_check_end()

## killbox_match.gd's score(team, by_player): team 1 scored (a rival fell to your squad)
func score(team: int, by_player := false) -> void:
	if team == 1 and by_player:
		player_kills += 1

## one of yours went down (a squadmate bot, team 1)
func mate_down() -> void:
	mine.alive = maxi(0, int(mine.alive) - 1)
	_check_end()

## a squadmate brought back
func mate_up() -> void:
	mine.alive = mini(team_size, int(mine.alive) + 1)

## you are out (eliminated, not knocked)
func player_died() -> void:
	mine.alive = maxi(0, int(mine.alive) - 1)
	_check_end()

func _check_end() -> void:
	if over:
		return
	if int(mine.alive) <= 0:
		placed = squads_left() + 1
		over = true
		winner = "them"
		reason = "Your squad is out · #%d of %d" % [placed, squads.size()]
		return
	if squads_left() <= 1:
		placed = 1
		over = true
		winner = "us"
		reason = "Last squad standing"
