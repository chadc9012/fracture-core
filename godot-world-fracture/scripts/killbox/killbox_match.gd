extends RefCounted
## A Killbox match's rules (pure, mirrors src/game/pvp.ts for a bot match where both teams are fully on the field):
##   team   Clash — every elimination scores for the killer's team; first to `target`, or the higher score at the clock
##   zones  Dominion — kills score, and zones A / B / C tick a point every ZONE_TICK_S to whoever holds them; a zone moves
##          toward the team standing in it unopposed (ZONE_CAPTURE_S), a contested zone holds; first to `target`
##   ffa    Freefall — everyone for themselves on a board; `us` is your tally, `them` the best other; first to `target`
##   rounds Lockdown — attack / defend alternates, no respawns in a round; attackers win by wiping the defenders or
##          holding the objective ROUND_ZONE_S unopposed, defenders by wiping, by the round clock, or when the attackers
##          leave the objective planted; first to `target` rounds. Ascendancy — wipe the other three; at the buzzer the
##          middle zone opens and whoever holds it takes the round; first to `target`.
##   extract Extraction — a data core drops in the middle; a team standing on it unopposed for PICK_TIME takes it, the
##          carrier runs it to their own pad (PAD_RADIUS), it drops where the carrier goes down, lies RESET_AFTER then goes
##          home; kills do not score; first to `target` extractions (pvp.ts stepExtract).
##   harvest Shard Harvest (the PvP doc's kill-confirmed mode, owner "next" Nov 28) — an elimination scores nothing by itself:
##          it drops a shard where the fighter fell (`drop_shard`, the fallen fighter's team). A fighter of the other team who
##          reaches it within SHARD_PICK takes it and scores a point; a fighter of the shard's own team takes it to deny that
##          point. A shard nobody reaches fades after SHARD_LIFE. First to `target` shards. Fed `units` like Extraction.
##   convoy Convoy (the PvP doc's payload escort, owner "next" Nov 28) — an armoured truck on the arena's route. Two halves of
##          `halfTime`: your team escorts it in the first (along the route), the rivals in the second (the route reversed).
##          It rolls while an attacker stands within CONVOY_RADIUS and no defender does (faster with more escorts), holds
##          while contested or while the arena blocks it (`presence.truck_blocked`: the Span Collapse wreckage), and creeps
##          back toward its last checkpoint (every third of the route) when left alone CONVOY_IDLE s. A half ends at the end
##          of the route or the half's clock. `us` / `them` are the metres each side pushed; the further push wins, both
##          to the end → the faster one. Kills do not score. Fed `units` like Extraction.
##   royale Fracture Royale — twenty squads of three on open ground inside a closing circle (pvp.ts ROYALE: five phases,
##          each held PHASE_HOLD then shrunk over PHASE_SHRINK toward FINAL_RADIUS; outside it the fracture burns
##          DAMAGE_PER_S by phase). No respawns. `alive` is the lobby: your eliminations take players out, the rest fall
##          elsewhere at a rate that empties it by the final circle; the last squad standing wins, your death places you.
##          `wave_due` goes true every WAVE_EVERY s for the view to land a fresh rival squad at the circle's edge.
## The view feeds `tick` presence counts (who stands in each zone / on the objective) and the alive counts; Extraction
## feeds `units` instead: [{id, team (1 us / 0 them), x, z, alive}] — the operator is "player".

const ZONE_RADIUS := 7.0
const ZONE_CAPTURE_S := 5.0
const ZONE_TICK_S := 2.0
const ROUND_ZONE_S := 10.0
const ROUND_PAUSE := 3.0
const PICK_RADIUS := 2.5
const PICK_TIME := 1.2
const PAD_RADIUS := 4.0
const RESET_AFTER := 15.0
## Shard Harvest: how close you must come to take a shard, and how long one lies before it fades
const SHARD_PICK := 1.8
const SHARD_LIFE := 30.0
## Convoy: the truck's reach, its speed with one escort (each more adds 20%, to three), how fast it creeps back when left
## alone and after how long, the pause between the halves
const CONVOY_RADIUS := 6.0
const CONVOY_SPEED := 2.4
const CONVOY_BACK := 0.6
const CONVOY_IDLE := 6.0
const HALF_PAUSE := 4.0
## Fracture Royale (pvp.ts ROYALE)
const START_RADIUS := 230.0
const FINAL_RADIUS := 18.0
const PHASES := 5
const PHASE_HOLD := 50.0
const PHASE_SHRINK := 35.0
const DAMAGE_PER_S := [2.0, 3.0, 5.0, 8.0, 12.0]
const WAVE_EVERY := 40.0

var mode: Dictionary
var kind := "team"
var us := 0
var them := 0
var clock := 0.0
var over := false
var winner := ""
var player_kills := 0
var player_deaths := 0
## zones: [{id, dx, dz, cap (-1..1), owner (-1 none / 0 them / 1 us)}]
var zones: Array = []
## ffa: tally per fighter id ("you" and the bots' names)
var board := {}
## rounds
var round := 1
const OVERTIME_S := 60.0
var round_clock := 0.0
var us_rounds := 0
var them_rounds := 0
var attacking := true
var plant := 0.0
var zone_hold := 0.0
var round_over := 0.0
var reason := ""
## set for one frame when a round ends, so the view can respawn everyone
var round_reset := false
## extract: the core — where it lies, who holds it (-1 none / 0 them / 1 us), which unit carries it, pickup progress
## (+ toward us, − toward them), how long it has lain away from home; `home` and the two pads in arena space
var core := { "x": 0.0, "z": 0.0, "holder": -1, "carrier": "", "pick": 0.0, "idle": 0.0, "home": Vector2.ZERO, "pad_us": Vector2.ZERO, "pad_them": Vector2.ZERO }
## the last thing that happened to the core, for the HUD and the toasts (cleared by the view)
var core_event := ""
## harvest: the shards lying on the field — {id, x, z, team (whose fighter fell: 1 us / 0 them), age} — and the tallies;
## `harvest_events` lists what happened since the view last read it ({kind: "taken" / "lost" / "denied" / "denied_us", by})
var shards: Array = []
var harvest_events: Array = []
var player_taken := 0
var player_denied := 0
var _shard_id := 0
## convoy: the route (your end → theirs, arena space), the half, which team pushes (1 us / 0 them), the truck's progress
## along the attackers' route (m), its checkpoint, idle timer, state ("rolling" / "contested" / "stopped" / "blocked" /
## "rolling back"), each side's push (m) and the time it took to reach the end (INF if it did not); `convoy_event` for the view
var route: Array[Vector2] = []
var half := 1
var half_clock := 0.0
var attackers := 1
var progress := 0.0
var checkpoint := 0.0
var truck_idle := 0.0
var truck_state := "stopped"
var pushed := { 1: 0.0, 0: 0.0 }
var finish := { 1: INF, 0: INF }
var convoy_event := ""
## royale: the lobby still standing, the circle now, its phase, whether it is closing, the next squad's timer
var alive := 0
var radius := START_RADIUS
var phase := 0
var closing := false
var next_wave := WAVE_EVERY
var wave_due := false
var _rng := RandomNumberGenerator.new()

func _init(m: Dictionary, zone_spots: Array = []) -> void:
	mode = m
	kind = String(m.get("kind", "team"))
	for z in zone_spots:
		zones.append({ "id": String(z.id), "dx": float(z.dx), "dz": float(z.dz), "cap": 0.0, "owner": -1 })
	if kind == "royale":
		alive = int(m.get("players", 60))
		_rng.seed = 7

## Extraction's sites (killbox-arenas.ts extractionSites): the core drops at `home`, each team extracts at its pad
func set_sites(home: Vector2, pad_us: Vector2, pad_them: Vector2) -> void:
	core.home = home
	core.pad_us = pad_us
	core.pad_them = pad_them
	core.x = home.x
	core.z = home.y

func target() -> int:
	return int(mode.get("target", 75))

func time_limit() -> float:
	return float(mode.get("timeLimit", 600))

func round_time() -> float:
	return float(mode.get("roundTime", 90))

func is_rounds() -> bool:
	return kind == "rounds"

## a kill for `team` (1 us, 0 them); ffa passes the killer's board id in `who`
func score(team: int, by_player := false, who := "") -> void:
	if over or round_over > 0.0:
		return
	if kind == "ffa":
		var id := "you" if by_player else who
		if id != "":
			board[id] = int(board.get(id, 0)) + 1
		if by_player:
			player_kills += 1
		_ffa_totals()
		_check()
		return
	if kind == "rounds" or kind == "extract" or kind == "harvest" or kind == "convoy":
		if by_player:
			player_kills += 1
		return   # rounds are won by wipes and objectives, Extraction by the core, Shard Harvest by shards, not kills
	if kind == "royale":
		# a rival down is one fewer in the lobby (an ally down is your squad's loss, counted by the view)
		if team == 1:
			if by_player:
				player_kills += 1
			us += 1
			alive = maxi(team_size(), alive - 1)
			_check_royale()
		return
	if team == 1:
		us += 1
		if by_player:
			player_kills += 1
	else:
		them += 1
	_check()

func player_died() -> void:
	player_deaths += 1
	if kind == "royale" and not over:
		# no second life in the circle: eliminated, placed by the squads still up
		over = true
		winner = "them"
		reason = "Eliminated · placed %d of %d" % [placement(), squads()]

func team_size() -> int:
	return int(mode.get("teamSize", 3))

func squads() -> int:
	return maxi(1, int(mode.get("players", 60)) / team_size())

## the squads still up, you among them
func placement() -> int:
	return maxi(1, ceili(float(alive) / float(team_size())))

## the circle's radius at a match time (pvp.ts royaleRadius): held a phase, then shrunk linearly to the next
static func radius_at(t: float) -> Dictionary:
	var step := PHASE_HOLD + PHASE_SHRINK
	var p := mini(PHASES, floori(t / step))
	var r := func(k: int) -> float: return START_RADIUS + (FINAL_RADIUS - START_RADIUS) * (float(k) / float(PHASES))
	if p >= PHASES:
		return { "radius": FINAL_RADIUS, "phase": p, "closing": false }
	var into := t - p * step
	if into < PHASE_HOLD:
		return { "radius": r.call(p), "phase": p, "closing": false }
	var k := (into - PHASE_HOLD) / PHASE_SHRINK
	return { "radius": r.call(p) + (r.call(p + 1) - r.call(p)) * k, "phase": p, "closing": true }

## what the fracture burns per second at `dist` from the circle's centre (nothing inside it)
func storm_damage(dist: float) -> float:
	if dist <= radius:
		return 0.0
	return float(DAMAGE_PER_S[mini(DAMAGE_PER_S.size() - 1, phase)])

func _step_royale(dt: float) -> void:
	var z := radius_at(clock)
	radius = float(z.radius)
	phase = int(z.phase)
	closing = bool(z.closing)
	# squads fall elsewhere at a rate that empties the lobby by the final circle
	var others := alive - team_size()
	if others > 0:
		var fall := others * dt / maxf(20.0, (PHASE_HOLD + PHASE_SHRINK) * PHASES - clock)
		if _rng.randf() < fall:
			alive -= 1
	them = alive
	next_wave -= dt
	wave_due = false
	if next_wave <= 0.0:
		next_wave = WAVE_EVERY
		wave_due = true
	_check_royale()

func _check_royale() -> void:
	them = alive
	if not over and alive <= team_size():
		over = true
		winner = "us"
		reason = "Last squad standing"

func _ffa_totals() -> void:
	us = int(board.get("you", 0))
	var best := 0
	for k in board:
		if k != "you":
			best = maxi(best, int(board[k]))
	them = best

## one frame. `presence`: zone id → {us, them} standing in it (zones) or the objective's counts under "obj" (rounds);
## `alive_us` / `alive_them` the fighters standing this round (rounds).
func tick(dt: float, presence: Dictionary = {}, alive_us := 1, alive_them := 1, units: Array = []) -> void:
	round_reset = false
	if over:
		return
	clock += dt
	match kind:
		"zones":
			_step_zones(dt, presence)
		"rounds":
			_step_rounds(dt, presence, alive_us, alive_them)
		"extract":
			_step_extract(dt, units)
		"harvest":
			_step_harvest(dt, units)
		"convoy":
			_step_convoy(dt, units, bool(presence.get("truck_blocked", false)))
		"royale":
			_step_royale(dt)
	if time_limit() > 0.0 and clock >= time_limit():
		_check(true)

func _step_zones(dt: float, presence: Dictionary) -> void:
	for z in zones:
		var p: Dictionary = presence.get(z.id, { "us": 0, "them": 0 })
		var pu := int(p.get("us", 0))
		var pt := int(p.get("them", 0))
		if pu > 0 and pt == 0:
			z.cap = minf(1.0, float(z.cap) + dt / ZONE_CAPTURE_S * mini(2, pu))
		elif pt > 0 and pu == 0:
			z.cap = maxf(-1.0, float(z.cap) - dt / ZONE_CAPTURE_S * mini(2, pt))
		if float(z.cap) >= 1.0:
			z.owner = 1
		elif float(z.cap) <= -1.0:
			z.owner = 0
	var before := int(floor((clock - dt) / ZONE_TICK_S))
	var now := int(floor(clock / ZONE_TICK_S))
	if now > before:
		for z in zones:
			if int(z.owner) == 1:
				us += 1
			elif int(z.owner) == 0:
				them += 1
		_check()

func held(team: int) -> int:
	var n := 0
	for z in zones:
		if int(z.owner) == team:
			n += 1
	return n

func _end_round(won: bool, why: String) -> void:
	if won:
		us_rounds += 1
	else:
		them_rounds += 1
	reason = why
	round_over = ROUND_PAUSE
	round += 1
	round_clock = 0.0
	plant = 0.0
	zone_hold = 0.0
	if String(mode.id) == "lockdown":
		attacking = not attacking
	us = us_rounds
	them = them_rounds
	round_reset = true
	_check()

## the round again, nobody's point (an overtime draw)
func _replay_round(why: String) -> void:
	reason = why
	round_over = ROUND_PAUSE
	round += 1
	round_clock = 0.0
	plant = 0.0
	zone_hold = 0.0
	round_reset = true

func _step_rounds(dt: float, presence: Dictionary, alive_us: int, alive_them: int) -> void:
	if round_over > 0.0:
		round_over = maxf(0.0, round_over - dt)
		return
	round_clock += dt
	var p: Dictionary = presence.get("obj", { "us": 0, "them": 0 })
	var on_us := int(p.get("us", 0)) > 0
	var on_them := int(p.get("them", 0)) > 0
	if round_clock > 1.0:
		if alive_us == 0:
			_end_round(false, "Your team went down")
			return
		if alive_them == 0:
			_end_round(true, "Rivals wiped")
			return
	var rt := round_time()
	if String(mode.id) == "lockdown":
		if attacking:
			if on_us and not on_them:
				zone_hold += dt
			else:
				zone_hold = maxf(0.0, zone_hold - dt)
			if zone_hold >= ROUND_ZONE_S:
				_end_round(true, "Objective secured")
			elif round_clock >= rt:
				_end_round(false, "Out of time")
		else:
			if on_them and not on_us:
				plant += dt / 12.0
			else:
				plant = maxf(0.0, plant - dt / 6.0)
			if plant >= 1.0:
				_end_round(false, "The objective fell")
			elif round_clock >= rt:
				_end_round(true, "Held the line")
		return
	# Ascendancy: at the buzzer the middle zone decides it; if nobody has taken it OVERTIME_S after the buzzer, the side with
	# more fighters standing wins — a tie replays the round (pvp.ts)
	if round_clock >= rt + OVERTIME_S:
		if alive_us == alive_them:
			_replay_round("Overtime draw — round replayed")
		else:
			_end_round(alive_us > alive_them, "Overtime: more of you standing" if alive_us > alive_them else "Overtime: more of them standing")
		return
	if round_clock >= rt:
		if on_us and not on_them:
			zone_hold += dt
		elif on_them and not on_us:
			plant += dt / 15.0
		if zone_hold >= ROUND_ZONE_S:
			_end_round(true, "Zone captured")
		elif plant >= 1.0:
			_end_round(false, "They took the zone")

## Extraction, one frame (pvp.ts stepExtract): `units` are everyone on the field
func _step_extract(dt: float, units: Array) -> void:
	var c := core
	if int(c.holder) >= 0:
		var k: Dictionary = {}
		for u in units:
			if String(u.id) == String(c.carrier):
				k = u
		if k.is_empty() or not bool(k.alive):
			_drop_core(float(c.x), float(c.z))
			core_event = "Core dropped"
			reason = core_event
			return
		c.x = float(k.x)
		c.z = float(k.z)
		var pad: Vector2 = c.pad_us if int(c.holder) == 1 else c.pad_them
		if Vector2(float(k.x) - pad.x, float(k.z) - pad.y).length() < PAD_RADIUS:
			_extract(int(c.holder))
		return
	var near_us: Array = []
	var near_them: Array = []
	for u in units:
		if bool(u.alive) and Vector2(float(u.x) - float(c.x), float(u.z) - float(c.z)).length() < PICK_RADIUS:
			if int(u.team) == 1:
				near_us.append(u)
			else:
				near_them.append(u)
	if not near_us.is_empty() and near_them.is_empty():
		c.pick = maxf(0.0, float(c.pick)) + dt
	elif not near_them.is_empty() and near_us.is_empty():
		c.pick = minf(0.0, float(c.pick)) - dt
	elif near_us.is_empty() and near_them.is_empty():
		c.pick = 0.0
	if absf(float(c.pick)) >= PICK_TIME:
		var team: Array = near_us if float(c.pick) > 0.0 else near_them
		var by: Dictionary = team[0]
		for q in team:
			if Vector2(float(q.x) - float(c.x), float(q.z) - float(c.z)).length() < Vector2(float(by.x) - float(c.x), float(by.z) - float(c.z)).length():
				by = q
		c.holder = int(by.team)
		c.carrier = String(by.id)
		c.pick = 0.0
		c.idle = 0.0
		core_event = "Core taken" if int(by.team) == 1 else "They have the core"
		reason = core_event
		return
	# a core lying away from home goes back after a while untouched
	var home: Vector2 = c.home
	if near_us.is_empty() and near_them.is_empty() and Vector2(float(c.x) - home.x, float(c.z) - home.y).length() > 1.0:
		c.idle = float(c.idle) + dt
		if float(c.idle) >= RESET_AFTER:
			_drop_core(home.x, home.y)
			core_event = "Core reset"
			reason = core_event
	else:
		c.idle = 0.0

func _drop_core(x: float, z: float) -> void:
	core.x = x
	core.z = z
	core.holder = -1
	core.carrier = ""
	core.pick = 0.0
	core.idle = 0.0

func _extract(team: int) -> void:
	if team == 1:
		us += 1
	else:
		them += 1
	core_event = "Core extracted" if team == 1 else "They extracted the core"
	reason = core_event
	var home: Vector2 = core.home
	_drop_core(home.x, home.y)
	_check()

## where the core lies or rides, arena space
func core_at() -> Vector2:
	return Vector2(float(core.x), float(core.z))

## the HUD line for Extraction
func core_text() -> String:
	var c := core
	var home: Vector2 = c.home
	if int(c.holder) < 0:
		return "core dropped" if Vector2(float(c.x) - home.x, float(c.z) - home.y).length() > 1.0 else "core in the middle"
	if String(c.carrier) == "player":
		return "YOU HAVE THE CORE — get it home"
	return "your team carries the core" if int(c.holder) == 1 else "THEY HAVE THE CORE — stop the carrier"

## the objective is live: a Lockdown round always, an Ascendancy round once the buzzer has gone
func objective_open() -> bool:
	if kind != "rounds":
		return false
	return String(mode.id) == "lockdown" or round_clock >= round_time()

func _check(timed := false) -> void:
	if over:
		return
	if us >= target() or (timed and us > them):
		over = true
		winner = "us"
	elif them >= target() or (timed and them > us):
		over = true
		winner = "them"
	elif timed:
		over = true
		winner = "draw"

func clock_text() -> String:
	if kind == "convoy":
		var hl := maxf(0.0, half_time() - half_clock)
		return "H%d  %d:%02d" % [half, int(hl / 60.0), int(fmod(hl, 60.0))]
	if kind == "rounds":
		var left := maxf(0.0, round_time() - round_clock)
		return "R%d  %d:%02d" % [round, int(left / 60.0), int(fmod(left, 60.0))]
	var left2 := maxf(0.0, time_limit() - clock) if time_limit() > 0.0 else clock
	return "%d:%02d" % [int(left2 / 60.0), int(fmod(left2, 60.0))]

# --------------------------------------------------------------------------------------------- Shard Harvest

## a fighter of `team` (1 us / 0 them) went down at (x, z): their shard drops there. `from` is the fallen fighter's unit id —
## they can never take their own shard (in the frame they fall the view may still count them standing on it)
func drop_shard(x: float, z: float, team: int, from := "") -> void:
	if kind != "harvest" or over:
		return
	_shard_id += 1
	shards.append({ "id": _shard_id, "x": x, "z": z, "team": team, "age": 0.0, "from": from })

## each shard goes to the nearest living fighter within SHARD_PICK (the operator first on a tie): the other team scores it,
## its own team denies it; unreached shards fade after SHARD_LIFE
func _step_harvest(dt: float, units: Array) -> void:
	for sh in shards.duplicate():
		sh.age = float(sh.age) + dt
		var best: Variant = null
		var best_d := SHARD_PICK
		for u in units:
			if not bool(u.get("alive", true)) or (String(sh.get("from", "")) != "" and String(u.id) == String(sh.from)):
				continue
			var d := Vector2(float(u.x) - float(sh.x), float(u.z) - float(sh.z)).length()
			if d < best_d or (best != null and is_equal_approx(d, best_d) and String(u.id) == "player"):
				best_d = d
				best = u
		if best != null:
			shards.erase(sh)
			var team := int(best.team)
			var by := String(best.id)
			if team != int(sh.team):
				if team == 1:
					us += 1
				else:
					them += 1
				if by == "player":
					player_taken += 1
				harvest_events.append({ "kind": "taken" if team == 1 else "lost", "by": by })
			else:
				if by == "player":
					player_denied += 1
				harvest_events.append({ "kind": "denied" if team == 1 else "denied_us", "by": by })
			_check()
		elif float(sh.age) >= SHARD_LIFE:
			shards.erase(sh)

## the HUD line for Shard Harvest
func harvest_text() -> String:
	var ours := 0
	var theirs := 0
	for sh in shards:
		if int(sh.team) == 1:
			ours += 1
		else:
			theirs += 1
	return "%d to take · %d to deny" % [theirs, ours]

# --------------------------------------------------------------------------------------------- Convoy

func half_time() -> float:
	return float(mode.get("halfTime", 210))

## the route as given (your end → theirs); the second half runs it the other way
func set_route(points: Array) -> void:
	route.clear()
	for p in points:
		route.append(Vector2(float(p[0]), float(p[1])))

func route_length() -> float:
	var n := 0.0
	for i in route.size() - 1:
		n += route[i].distance_to(route[i + 1])
	return n

## the route the pushing team drives: yours as given, theirs reversed
func _leg() -> Array[Vector2]:
	if attackers == 1:
		return route
	var r: Array[Vector2] = route.duplicate()
	r.reverse()
	return r

## where the truck stands, and the way it faces (unit vector)
func truck_at() -> Vector2:
	return _along(progress)[0]

func truck_dir() -> Vector2:
	return _along(progress)[1]

func _along(d: float) -> Array:
	var leg := _leg()
	if leg.size() < 2:
		return [Vector2.ZERO, Vector2(0, -1)]
	var left := d
	for i in leg.size() - 1:
		var seg := leg[i].distance_to(leg[i + 1])
		if left <= seg or i == leg.size() - 2:
			var dir := (leg[i + 1] - leg[i]).normalized()
			return [leg[i] + dir * minf(left, seg), dir]
		left -= seg
	return [leg[leg.size() - 1], Vector2(0, -1)]

func _step_convoy(dt: float, units: Array, blocked: bool) -> void:
	if round_over > 0.0:
		round_over = maxf(0.0, round_over - dt)
		return
	half_clock += dt
	var at := truck_at()
	var esc := 0
	var dfd := 0
	for u in units:
		if not bool(u.get("alive", true)):
			continue
		if Vector2(float(u.x), float(u.z)).distance_to(at) <= CONVOY_RADIUS:
			if int(u.team) == attackers:
				esc += 1
			else:
				dfd += 1
	var total := route_length()
	if blocked:
		truck_state = "blocked"
	elif esc > 0 and dfd > 0:
		truck_state = "contested"
		truck_idle = 0.0
	elif esc > 0:
		truck_state = "rolling"
		truck_idle = 0.0
		progress = minf(total, progress + CONVOY_SPEED * (1.0 + 0.2 * (mini(esc, 3) - 1)) * dt)
		var third := total / 3.0
		var reached := floorf(progress / third + 1e-4) * third
		if reached > checkpoint + 1e-3 and progress < total:
			checkpoint = reached
			convoy_event = "Checkpoint reached" if attackers == 1 else "They reached a checkpoint"
	else:
		truck_idle += dt
		truck_state = "stopped"
		if truck_idle > CONVOY_IDLE and progress > checkpoint:
			truck_state = "rolling back"
			progress = maxf(checkpoint, progress - CONVOY_BACK * dt)
	pushed[attackers] = maxf(float(pushed[attackers]), progress)
	us = int(floor(float(pushed[1])))
	them = int(floor(float(pushed[0])))
	if progress >= total - 0.01:
		finish[attackers] = half_clock
		_end_half("The convoy made it through" if attackers == 1 else "Their convoy made it through")
		return
	# the second half is decided early once the pushers go further than the first half's push (and it did not finish)
	if half == 2 and is_inf(float(finish[1 - attackers])) and float(pushed[attackers]) > float(pushed[1 - attackers]) + 0.01:
		_end_convoy()
		return
	if half_clock >= half_time():
		_end_half("Time — the convoy stopped at %d m" % int(progress))

func _end_half(why: String) -> void:
	reason = why
	convoy_event = why
	if half == 1:
		half = 2
		attackers = 1 - attackers
		half_clock = 0.0
		progress = 0.0
		checkpoint = 0.0
		truck_idle = 0.0
		truck_state = "stopped"
		round_over = HALF_PAUSE
		round_reset = true
		return
	_end_convoy()

func _end_convoy() -> void:
	over = true
	var a := float(pushed[1])
	var b := float(pushed[0])
	if absf(a - b) > 0.01:
		winner = "us" if a > b else "them"
	elif float(finish[1]) != float(finish[0]):
		winner = "us" if float(finish[1]) < float(finish[0]) else "them"
	else:
		winner = "draw"
	reason = "Pushed %d m to their %d m" % [int(a), int(b)]

## the HUD line for Convoy
func convoy_text() -> String:
	var role := "ESCORT" if attackers == 1 else "STOP IT"
	return "%s · %d / %d m · %s" % [role, int(progress), int(route_length()), truck_state.to_upper()]
