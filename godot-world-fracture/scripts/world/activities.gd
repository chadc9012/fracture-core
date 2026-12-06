extends RefCounted
## OPEN-WORLD ACTIVITIES (owner, Dec 3: "open world" → "do all 4", part 3): things to do on any street, any time.
##   SIGNAL SHARDS  SHARDS glowing shards hidden along each city's street (sidewalks, alleys, out on the road): each pays,
##                  the city's full set pays a bonus and the title Shard Seeker
##   STUNT JUMPS    JUMPS ramps on the avenue: hit one fast enough and the car flies; the first clean landing pays,
##                  your longest jump is kept
##   COURIER        a job from the courier kiosk: a parcel to a drop up or down the street against the clock, on foot or
##                  in anything; pay by distance, a bonus for time left
##   TAXI           at the wheel, now and then a fare hails you from the sidewalk: stop beside them, take them where
##                  they're going against the clock; the fare by distance, a tip for time left and a smooth ride
##   FREERUN        a checkpoint run on foot from the freerun sign: gold, silver and bronze times, each medal pays once
## Pure: the places come from the street's span and road width, progress lives on the profile under `activities`
## ({shards: {style: [i]}, jumps: {style: [i]}, best_jump, medals: {style: "gold"/…}, jobs, fares}).
## world/activities_view.gd puts it on the street.

const SHARDS := 12
const SHARD_NEX := 75
const SHARD_SET_NEX := 1500
const SHARD_TITLE := "Shard Seeker"
const JUMPS := 3
const JUMP_SPEED := 20.0          # m/s at the ramp to fly
const JUMP_NEX := 300
const COURIER_PACE := 8.0         # m/s the clock allows
const TAXI_PACE := 11.0
const FREERUN_GAPS := 26.0        # metres between checkpoints
const FREERUN_RINGS := 8
const MEDALS := [["gold", 32.0, 350], ["silver", 42.0, 220], ["bronze", 58.0, 120]]

static func state(p: Dictionary) -> Dictionary:
	var a: Variant = p.get("activities")
	if not (a is Dictionary):
		a = {}
		p.activities = a
	var d: Dictionary = a
	for k in ["shards", "jumps", "medals"]:
		if not (d.get(k) is Dictionary):
			d[k] = {}
	for k in ["best_jump", "jobs", "fares"]:
		if not d.has(k):
			d[k] = 0
	return d

static func _ints(v: Variant) -> Array:
	return (v as Array).map(func(x: Variant) -> int: return int(x)) if v is Array else []

# ----------------------------------------------------------------------------------------------- shards
## the shards' places on a street: spread along the span, either sidewalk, a few out on the road (`half` = the road's half width)
static func shard_spots(style: String, span: Vector2, half: float) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("shards:" + style)
	var out: Array = []
	var lo := span.x + 30.0
	var hi := span.y - 30.0
	for i in SHARDS:
		var z := lerpf(lo, hi, (i + r.randf_range(0.2, 0.8)) / SHARDS)
		var side := -1.0 if r.randf() < 0.5 else 1.0
		var x := side * (half + r.randf_range(1.2, 3.8)) if i % 4 != 3 else r.randf_range(-half + 1.0, half - 1.0)
		out.append(Vector3(x, 1.1, z))
	return out

static func shards_found(p: Dictionary, style: String) -> Array:
	return _ints(state(p).shards.get(style, []))

## picks shard `i` up: {nex, line, set_done}; {} when it was already found
static func take_shard(p: Dictionary, style: String, i: int) -> Dictionary:
	var got := shards_found(p, style)
	if i in got:
		return {}
	got.append(i)
	state(p).shards[style] = got
	var nex := SHARD_NEX
	var line := "SIGNAL SHARD %d / %d" % [got.size(), SHARDS]
	var set_done := got.size() >= SHARDS
	if set_done:
		nex += SHARD_SET_NEX
		line += " — the city's full set! +%d" % SHARD_SET_NEX
		var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
		if SHARD_TITLE not in titles:
			titles.append(SHARD_TITLE)
			line += " · title %s" % SHARD_TITLE.to_upper()
		p["titles"] = titles
	p.nex = int(p.get("nex", 0)) + nex
	return { "nex": nex, "line": "%s  +%d Nex" % [line, nex], "set_done": set_done }

# ----------------------------------------------------------------------------------------------- stunt jumps
## the ramps: {pos (the lip), dir (+1 / -1 along z, the way to hit it)}
static func jump_spots(style: String, span: Vector2) -> Array:
	var out: Array = []
	for i in JUMPS:
		var f := (i + 1.0) / (JUMPS + 1.0)
		var dir := 1.0 if i % 2 == 0 else -1.0
		out.append({ "pos": Vector3(3.0 * dir, 0.0, lerpf(span.x, span.y, f) + float(absi(hash(style + str(i))) % 40) - 20.0), "dir": dir })
	return out

## how high the car kicks off the lip at `speed` m/s (0 when too slow)
static func kick(speed: float) -> float:
	if speed < JUMP_SPEED:
		return 0.0
	return clampf(4.0 + (speed - JUMP_SPEED) * 0.35, 4.0, 11.0)

## a landed jump of `dist` metres off ramp `i`: {nex, line}
static func land_jump(p: Dictionary, style: String, i: int, dist: float) -> Dictionary:
	var st := state(p)
	var done := _ints(st.jumps.get(style, []))
	var nex := 0
	var line := "STUNT JUMP · %.0f m" % dist
	if i not in done:
		done.append(i)
		st.jumps[style] = done
		nex = JUMP_NEX
		line += "  +%d Nex · %d / %d here" % [nex, done.size(), JUMPS]
	if dist > float(st.best_jump):
		st.best_jump = snappedf(dist, 0.1)
		line += " · your longest"
	p.nex = int(p.get("nex", 0)) + nex
	return { "nex": nex, "line": line }

# ----------------------------------------------------------------------------------------------- jobs
## a delivery or a fare: the clock it allows over `dist` metres
static func job_time(kind: String, dist: float) -> float:
	return dist / (TAXI_PACE if kind == "taxi" else COURIER_PACE) + (25.0 if kind == "taxi" else 20.0)

## the pay for a finished job: by distance, a bonus for the seconds left, for a fare a tip for a smooth ride (`hits` knocks)
static func job_pay(kind: String, dist: float, left: float, hits := 0) -> int:
	var base := (200.0 + dist * 1.0) if kind == "taxi" else (150.0 + dist * 0.8)
	var bonus := maxf(0.0, left) * 4.0
	if kind == "taxi":
		bonus += maxf(0.0, 120.0 - 40.0 * hits)
	return int(round(base + bonus))

static func finish_job(p: Dictionary, kind: String, dist: float, left: float, hits := 0) -> Dictionary:
	var nex := job_pay(kind, dist, left, hits)
	p.nex = int(p.get("nex", 0)) + nex
	var st := state(p)
	st[("fares" if kind == "taxi" else "jobs")] = int(st.get("fares" if kind == "taxi" else "jobs", 0)) + 1
	return { "nex": nex, "line": ("FARE PAID" if kind == "taxi" else "DELIVERED") + "  +%d Nex%s" % [nex, (" (incl. tip)" if kind == "taxi" and hits == 0 else "")] }

# ----------------------------------------------------------------------------------------------- freerun
## the course from the sign at `start`, heading `dir` along z: checkpoints weaving across the sidewalk and the road
static func freerun_rings(start: Vector3, dir: float, half: float) -> Array:
	var out: Array = []
	for i in FREERUN_RINGS:
		var x := (half + 2.0) * (1.0 if start.x > 0.0 else -1.0)
		if i % 3 == 1:
			x = 0.0
		elif i % 3 == 2:
			x = -x * 0.5
		out.append(Vector3(x, 1.2, start.z + dir * FREERUN_GAPS * (i + 1)))
	return out

## a finished run: the medal and what it pays (each medal once a city; a better medal pays the difference)
static func finish_run(p: Dictionary, style: String, secs: float) -> Dictionary:
	var medal := ""
	var worth := 0
	for m in MEDALS:
		if secs <= float(m[1]):
			medal = String(m[0])
			worth = int(m[2])
			break
	if medal == "":
		return { "medal": "", "nex": 0, "line": "FREERUN %.1f s — no medal (bronze is %.0f s)" % [secs, float(MEDALS[2][1])] }
	var st := state(p)
	var had := String(st.medals.get(style, ""))
	var had_worth := 0
	for m in MEDALS:
		if String(m[0]) == had:
			had_worth = int(m[2])
	var nex := maxi(0, worth - had_worth)
	if had_worth < worth:
		st.medals[style] = medal
	p.nex = int(p.get("nex", 0)) + nex
	return { "medal": medal, "nex": nex, "line": "FREERUN %.1f s — %s%s" % [secs, medal.to_upper(), ("  +%d Nex" % nex) if nex > 0 else ""] }
