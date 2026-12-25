extends RefCounted
## Water racing off Sunset Beach (owner, Dec 5 list "Activities: street, water and air racing …"; the Open list's
## "jet skis / speedboats round buoys on the coasts"). Pure logic, no nodes, like volley_game.gd: boat_race_view.gd feeds
## it the player's input and draws what it holds.
##
## Course space: metres on the water, x along the beach, y out to sea. A buoy course — an oval of GATES, each a pair of
## buoys GATE_W apart that every boat must run between, in order, LAPS times round; gate 0 is the start and the finish.
## Six boats: 0 is you, 1–5 the rivals on the AI.
##
## How a boat handles (a planing hull, not a car): the throttle pulls the speed up toward the craft's top speed and the
## water drags it back; the helm turns the bow, slower the faster you go, and the hull's track follows the bow a moment
## late, so a hard turn at speed slides wide; boost (filled by clean gates) is a short surge. Running in another boat's
## wake chops you; a buoy struck kills your speed; boats that touch shove each other apart. A boat that passes a gate
## outside its buoys has MISSED it and must come round through it before the next one counts.

const LAPS := 3
const GATES := 10
const GATE_W := 18.0
const BUOY_R := 0.9
const HULL_R := 1.6            # a boat's radius for buoys and for the other boats
const COUNT := 3.0             # the start's countdown
## the course: an oval this big, its gates wobbled in and out so the line is not one long curve
const A := 150.0
const B := 70.0
const WOBBLE := [0.0, 14.0, -10.0, 8.0, -14.0, 0.0, 12.0, -12.0, 10.0, -8.0]
## the craft (only the speedboat is in the fleet; the jet ski waits on its Meshy model)
const CRAFT := {
	"speedboat": { "vmax": 24.0, "acc": 6.5, "turn": 1.15, "grip": 2.6, "drag": 0.35 },
	"jetski": { "vmax": 20.0, "acc": 9.0, "turn": 2.0, "grip": 4.0, "drag": 0.5 },
}
const BOOST_X := 1.3
const BOOST_S := 2.0
const NAMES := ["YOU", "RIPTIDE", "MAKO", "SQUALL", "CORAL", "VORTEX"]

var rng := RandomNumberGenerator.new()
var craft := "speedboat"
## { at: Vector2, dir: Vector2 (the way through), n: Vector2 (across it, to the right of dir), half }
var gates: Array = []
## { name, pos, head (radians), track (radians: where the hull is going), speed, gate (the next to run), lap, done,
##   time, place, boost (0..1), boost_t, missed, skill, lane }
var boats: Array = []
var phase := "count"           # "count" → "race" → "over"
var clock := 0.0               # since the start (the countdown runs it from -COUNT up)
var events: Array = []
var _shown := 0
var _touching := {}

func _init(seed := 0, kind := "speedboat") -> void:
	rng.seed = seed
	craft = kind if CRAFT.has(kind) else "speedboat"
	gates = course()
	var g0: Dictionary = gates[0]
	for k in 6:
		# the grid: two abreast, three deep, behind the start gate
		var row := k / 2
		var side := -1.0 if k % 2 == 0 else 1.0
		var p: Vector2 = (g0.at as Vector2) - (g0.dir as Vector2) * (10.0 + row * 9.0) + (g0.n as Vector2) * side * 4.0
		var h := (g0.dir as Vector2).angle()
		boats.append({ "name": NAMES[k], "pos": p, "head": h, "track": h, "speed": 0.0, "gate": 1, "lap": 0,
			"done": false, "time": 0.0, "place": 0, "boost": 0.0, "boost_t": 0.0, "missed": false,
			"skill": 1.0 if k == 0 else rng.randf_range(0.9, 0.99), "lane": (k - 2.5) * 0.9 + rng.randf_range(-0.3, 0.3) })
	clock = -COUNT

## the gates round the oval, counter-clockwise from the start (gate 0, on the beach side)
static func course() -> Array:
	var out: Array = []
	for i in GATES:
		var t := -PI * 0.5 + TAU * i / GATES
		var w: float = WOBBLE[i]
		var p := Vector2((A + w) * cos(t), (B + w * 0.6) * sin(t))
		var d := Vector2(-(A + w) * sin(t), (B + w * 0.6) * cos(t)).normalized()
		out.append({ "at": p, "dir": d, "n": Vector2(-d.y, d.x), "half": GATE_W * 0.5 })
	return out

## the two buoys of a gate
func buoys(i: int) -> Array:
	var g: Dictionary = gates[i]
	return [(g.at as Vector2) + (g.n as Vector2) * float(g.half), (g.at as Vector2) - (g.n as Vector2) * float(g.half)]

func stat(key: String) -> float:
	return float(CRAFT[craft][key])

# --------------------------------------------------------------------------------------------- the race
## input for boat 0: { throttle: -0.4..1, steer: -1 (left) .. 1 (right), boost: bool }
func tick(dt: float, inp: Dictionary) -> void:
	clock += dt
	if phase == "count":
		var n := ceili(-clock)
		if n > 0 and n != _shown:
			_shown = n
			events.append({ "type": "call", "text": str(n) })
		if clock >= 0.0:
			phase = "race"
			events.append({ "type": "call", "text": "GO!" })
		return
	for k in boats.size():
		var b: Dictionary = boats[k]
		if b.done:
			_coast(b, dt)
			continue
		var c := inp if k == 0 else ai(k)
		_drive(k, b, c, dt)
	_contacts()
	_place()

func _drive(k: int, b: Dictionary, c: Dictionary, dt: float) -> void:
	var vmax := stat("vmax") * float(b.skill)
	if float(b.boost_t) > 0.0:
		b.boost_t = float(b.boost_t) - dt
		vmax *= BOOST_X
	elif bool(c.get("boost", false)) and float(b.boost) >= 1.0:
		b.boost = 0.0
		b.boost_t = BOOST_S
		events.append({ "type": "boost", "by": k })
	var th := clampf(float(c.get("throttle", 0.0)), -0.4, 1.0)
	var want := vmax * th
	var sp := float(b.speed)
	if want > sp:
		sp = minf(want, sp + stat("acc") * dt)
	else:
		sp = maxf(want, sp - stat("acc") * 1.4 * dt)
	sp -= sp * stat("drag") * 0.05 * dt
	# the wakes: running close behind another boat chops the hull
	for j in boats.size():
		if j == k:
			continue
		var o: Dictionary = boats[j]
		var rel: Vector2 = (b.pos as Vector2) - (o.pos as Vector2)
		var od := Vector2.from_angle(float(o.track))
		var back := -rel.dot(od)
		if back > 2.0 and back < 16.0 and absf(rel.dot(Vector2(-od.y, od.x))) < 2.6 and float(o.speed) > 8.0:
			sp *= 1.0 - 0.22 * dt
			if rng.randf() < dt * 3.0:
				events.append({ "type": "chop", "by": k })
	b.speed = sp
	# the helm: the bow turns, slower at speed and hardly at all when stopped; the track follows the bow
	var st := clampf(float(c.get("steer", 0.0)), -1.0, 1.0)
	var bite := clampf(absf(sp) / 4.0, 0.15, 1.0) * (1.0 - 0.45 * clampf(absf(sp) / stat("vmax"), 0.0, 1.0))
	# (course space is x along the beach, y out to sea, seen from above: a turn to the right is the angle going up)
	b.head = float(b.head) + st * stat("turn") * bite * dt * signf(sp + 0.01)
	b.track = lerp_angle(float(b.track), float(b.head), clampf(stat("grip") * dt, 0.0, 1.0))
	var was: Vector2 = b.pos
	b.pos = was + Vector2.from_angle(float(b.track)) * sp * dt
	_gate(k, b, was)
	# keep to the course's water: past the outer ring the sea pushes you back in
	var p: Vector2 = b.pos
	var e := Vector2(p.x / (A + 70.0), p.y / (B + 60.0))
	if e.length() > 1.0:
		b.pos = p / e.length()
		b.speed = float(b.speed) * 0.9

func _coast(b: Dictionary, dt: float) -> void:
	b.speed = maxf(0.0, float(b.speed) - 6.0 * dt)
	b.pos = (b.pos as Vector2) + Vector2.from_angle(float(b.track)) * float(b.speed) * dt

## crossing the next gate's line between its buoys counts it; crossing it outside them is a miss
func _gate(k: int, b: Dictionary, was: Vector2) -> void:
	var gi: int = int(b.gate) % GATES
	var g: Dictionary = gates[gi]
	var at: Vector2 = g.at
	var d: Vector2 = g.dir
	var s0 := (was - at).dot(d)
	var s1 := ((b.pos as Vector2) - at).dot(d)
	if not (s0 < 0.0 and s1 >= 0.0):
		return
	var f := s0 / (s0 - s1)
	var hit := was.lerp(b.pos as Vector2, f)
	var off := absf((hit - at).dot(g.n as Vector2))
	if off <= float(g.half) - HULL_R * 0.3:
		if gi == 0:
			b.lap = int(b.lap) + 1
			if int(b.lap) >= LAPS:
				b.done = true
				b.time = clock
				events.append({ "type": "finish", "by": k, "time": clock })
				if k == 0:
					_over()
				return
			events.append({ "type": "lap", "by": k, "lap": int(b.lap) + 1 })
		b.gate = (gi + 1) % GATES
		b.missed = false
		b.recover = false
		b.boost = minf(1.0, float(b.boost) + 0.25)
		events.append({ "type": "gate", "by": k, "gate": gi })
	elif off < float(g.half) + 40.0:
		b.missed = true
		events.append({ "type": "missed", "by": k, "gate": gi })

## buoys and the other boats
func _contacts() -> void:
	for k in boats.size():
		var b: Dictionary = boats[k]
		for gi in GATES:
			for q: Vector2 in buoys(gi):
				var rel: Vector2 = (b.pos as Vector2) - q
				var dd := rel.length()
				if dd < BUOY_R + HULL_R:
					b.pos = q + rel.normalized() * (BUOY_R + HULL_R + 0.05) if dd > 0.01 else q + Vector2(BUOY_R + HULL_R, 0)
					if float(b.speed) > 4.0:
						b.speed = float(b.speed) * 0.45
						events.append({ "type": "buoy", "by": k })
		for j in range(k + 1, boats.size()):
			var o: Dictionary = boats[j]
			var rel: Vector2 = (b.pos as Vector2) - (o.pos as Vector2)
			var dd := rel.length()
			if dd < HULL_R * 2.0 and dd > 0.001:
				var push := rel / dd * (HULL_R * 2.0 - dd) * 0.5
				b.pos = (b.pos as Vector2) + push
				o.pos = (o.pos as Vector2) - push
				# the knock costs speed once, when the hulls first meet — not every frame they rub (two boats locked
				# together used to grind each other to a stop)
				var key := "%d-%d" % [k, j]
				if not _touching.has(key):
					var avg := (float(b.speed) + float(o.speed)) * 0.5
					b.speed = lerpf(float(b.speed), avg, 0.3) * 0.9
					o.speed = lerpf(float(o.speed), avg, 0.3) * 0.9
					events.append({ "type": "bump", "by": k, "with": j })
				_touching[key] = 0.4
	for key in _touching.keys():
		_touching[key] = float(_touching[key]) - 1.0 / 30.0
		if float(_touching[key]) <= 0.0:
			_touching.erase(key)

## the standings: finished boats by time, then the most laps and gates run, then the nearest to their next gate
func standings() -> Array:
	var order: Array = range(boats.size())
	order.sort_custom(func(a, b2):
		var x: Dictionary = boats[a]
		var y: Dictionary = boats[b2]
		if x.done != y.done:
			return x.done
		if x.done:
			return float(x.time) < float(y.time)
		var px := progress(a)
		var py := progress(b2)
		return px > py)
	return order

## how far round the race a boat is, in gates (laps × GATES + gates run + a fraction to the next)
func progress(k: int) -> float:
	var b: Dictionary = boats[k]
	var gi: int = int(b.gate) % GATES
	var run := int(b.lap) * GATES + (gi - 1 if gi > 0 else GATES - 1)
	var prev: Vector2 = gates[(gi - 1 + GATES) % GATES].at
	var nxt: Vector2 = gates[gi].at
	var seg := prev.distance_to(nxt)
	var f := 1.0 - clampf((b.pos as Vector2).distance_to(nxt) / maxf(seg, 1.0), 0.0, 1.0)
	return run + f

func _place() -> void:
	var order := standings()
	for i in order.size():
		boats[order[i]].place = i + 1

func _over() -> void:
	phase = "over"
	_place()
	var p: int = boats[0].place
	events.append({ "type": "over", "place": p, "time": boats[0].time,
		"text": "YOU WIN!" if p == 1 else "%s PLACE" % ["1ST", "2ND", "3RD", "4TH", "5TH", "6TH"][p - 1] })

# --------------------------------------------------------------------------------------------- the rivals
## a rival's helm: aim through its next gate on its own lane, looking on to the gate after as it closes; ease the
## throttle for a hard turn; boost on the straights when it has it
func ai(k: int) -> Dictionary:
	var b: Dictionary = boats[k]
	# (after your finish the rivals still out run on to the line)
	if phase == "count":
		return { "throttle": 0.0, "steer": 0.0 }
	var gi: int = int(b.gate) % GATES
	var g: Dictionary = gates[gi]
	var lane := clampf(float(b.lane), -float(g.half) + 5.0, float(g.half) - 5.0)
	var aim: Vector2 = (g.at as Vector2) + (g.n as Vector2) * lane
	var dist := (b.pos as Vector2).distance_to(aim)
	# a boat that has missed its gate comes round to a point well before it and lines up again
	var before := ((b.pos as Vector2) - (g.at as Vector2)).dot(g.dir as Vector2)
	# a boat past its gate's line outside the buoys goes back to a run-up point well before the gate, and only turns in
	# once it is there (turning in at once just crossed the line outside the buoys again, round and round)
	var back: Vector2 = (g.at as Vector2) - (g.dir as Vector2) * 45.0 + (g.n as Vector2) * lane
	if before > -2.0 and not b.get("recover", false):
		b.recover = true
	if b.get("recover", false) and (b.pos as Vector2).distance_to(back) < 10.0:
		b.recover = false
	var recover: bool = b.get("recover", false)
	if recover:
		aim = back
	elif dist < 12.0:
		# (only in the last few metres does it start to look on to the gate after: earlier it cut the buoy)
		var g2: Dictionary = gates[(gi + 1) % GATES]
		aim = aim.lerp((g2.at as Vector2) + (g2.n as Vector2) * lane, clampf(1.0 - dist / 12.0, 0.0, 0.35))
	# steering away from what is close: the aim is pulled in to 12 m ahead, then every buoy and boat near the bow pushes
	# it to the open side, harder the closer it is (at 45 m off, a sideways nudge to the aim turned the bow too little
	# and a boat would sit pinned on a buoy)
	var fw := Vector2.from_angle(float(b.track))
	var rt := Vector2(-fw.y, fw.x)
	var here: Vector2 = b.pos
	aim = here + (aim - here).limit_length(12.0)
	var obstacles: Array = []
	for q: Vector2 in buoys(gi):
		obstacles.append([q, 5.0])
	for q: Vector2 in buoys((gi - 1 + GATES) % GATES):
		obstacles.append([q, 5.0])
	for j in boats.size():
		if j != k:
			obstacles.append([boats[j].pos, 4.5])
	for ob: Array in obstacles:
		var rel: Vector2 = (ob[0] as Vector2) - here
		var ah := rel.dot(fw)
		var la := rel.dot(rt)
		var r: float = ob[1]
		if ah > -1.0 and ah < 16.0 and absf(la) < r:
			aim -= rt * signf(la + 0.001) * (r - absf(la)) * (1.6 - ah / 16.0) * 1.4
	var to := aim - (b.pos as Vector2)
	var diff := wrapf(to.angle() - float(b.head), -PI, PI)
	var steer := clampf(diff * 2.2, -1.0, 1.0)
	var th := 1.0 - clampf(absf(diff) - 0.35, 0.0, 1.0) * 0.7
	if recover:
		th = minf(th, 0.55)
	# a little catch-up: a rival far behind you pushes, one far ahead eases
	var gap := progress(0) - progress(k)
	th *= clampf(1.0 + gap * 0.01, 0.94, 1.04)
	return { "throttle": th, "steer": steer, "boost": absf(diff) < 0.15 and dist > 40.0 }

## the screen's stick to the helm: x steers, up opens the throttle, down eases off and backs
static func helm(stick: Vector2, gas: bool, back: bool) -> Dictionary:
	var th := 1.0 if gas else clampf(-stick.y, -0.4, 1.0)
	if back:
		th = -0.4
	return { "throttle": th, "steer": stick.x }
