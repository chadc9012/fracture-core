extends RefCounted
## VOICE DIRECTIONS for the GPS (owner, Dec 26: "add voice to directions for GPS navigation, option to turn voice on and off").
## Pure rules: give it the route (the points of the road line, region x / z), where you are and which way you face, and
## `step()` returns the line to speak now ("" when there is nothing new). gps.gd speaks it through the system voice
## (DisplayServer.tts_speak) when the Settings switch `gps_voice` is on.
##   "Route started. 1.2 kilometres."      once per route
##   "In 250 metres, turn left." ... "In 80 metres, turn left." ... "Turn left now."   once each per turn
##   "Recalculating."                      after 3 s more than 45 m off the line
##   "You have arrived."                   within 20 m of the end
const STEP := 10.0            # the route is resampled to this spacing before looking for turns
const WINDOW := 3             # a turn is the change of heading between 3 steps behind and 3 steps ahead
const TURN_DEG := 40.0
const CALLS := [250.0, 80.0, 25.0]
const OFF_ROUTE_M := 45.0
const OFF_ROUTE_S := 3.0
const ARRIVE_M := 20.0

var _route := PackedVector2Array()      # the resampled route
var _turns: Array = []                  # [{i: index in _route, dir: "left"/"right", sharp: bool}]
var _key := ""
var _spoken := {}                       # "<turn i>:<call>" -> true
var _announced_start := false
var _arrived := false
var _off_t := 0.0
var _off_said := false

static func heading(d: Vector2) -> float:
	return atan2(d.x, -d.y)

static func wrap_deg(a: float) -> float:
	return fposmod(a + 180.0, 360.0) - 180.0

static func resample(path: PackedVector2Array, step := STEP) -> PackedVector2Array:
	var out := PackedVector2Array()
	if path.size() < 2:
		return path
	out.append(path[0])
	var carry := 0.0
	for k in range(1, path.size()):
		var a: Vector2 = path[k - 1]
		var b: Vector2 = path[k]
		var seg := a.distance_to(b)
		var t := step - carry
		while t <= seg:
			out.append(a.lerp(b, t / seg))
			t += step
		carry = seg - (t - step)
	if out[out.size() - 1].distance_to(path[path.size() - 1]) > 1.0:
		out.append(path[path.size() - 1])
	return out

## the turns along a resampled route
static func find_turns(r: PackedVector2Array) -> Array:
	var raw: Array = []
	for i in range(WINDOW, r.size() - WINDOW):
		var h0 := rad_to_deg(heading(r[i] - r[i - WINDOW]))
		var h1 := rad_to_deg(heading(r[i + WINDOW] - r[i]))
		var d := wrap_deg(h1 - h0)
		if absf(d) >= TURN_DEG:
			raw.append({"i": i, "d": d})
	# one turn per run of flagged points: the sharpest
	var turns: Array = []
	var k := 0
	while k < raw.size():
		var best: Dictionary = raw[k]
		var e := k
		while e + 1 < raw.size() and int(raw[e + 1].i) - int(raw[e].i) <= WINDOW * 2:
			e += 1
			if absf(float(raw[e].d)) > absf(float(best.d)):
				best = raw[e]
		turns.append({"i": int(best.i), "dir": "right" if float(best.d) > 0.0 else "left", "sharp": absf(float(best.d)) >= 110.0})
		k = e + 1
	return turns

func reset() -> void:
	_route = PackedVector2Array()
	_turns = []
	_key = ""
	_spoken.clear()
	_announced_start = false
	_arrived = false
	_off_t = 0.0
	_off_said = false

## the index of the route point nearest to p
static func nearest(r: PackedVector2Array, p: Vector2) -> int:
	var bi := 0
	var bd := INF
	for i in r.size():
		var d := r[i].distance_squared_to(p)
		if d < bd:
			bd = d
			bi = i
	return bi

## the line to speak now ("" for none)
func step(path: PackedVector2Array, pos: Vector2, dt: float) -> String:
	if path.size() < 2:
		reset()
		return ""
	var key := "%d:%d:%d:%d" % [int(path[path.size() - 1].x), int(path[path.size() - 1].y), path.size(), int(path[0].x / 60.0)]
	if _route.is_empty() or (key != _key and _off_said):
		# a new route, or the one we recalculated onto
		var fresh := resample(path)
		var same_goal := not _route.is_empty() and fresh[fresh.size() - 1].distance_to(_route[_route.size() - 1]) < 5.0
		_route = fresh
		_turns = find_turns(_route)
		_key = key
		_spoken.clear()
		_arrived = false
		_off_t = 0.0
		if not same_goal:
			_announced_start = false
		if _off_said:
			_off_said = false
	if not _announced_start:
		_announced_start = true
		var len_m := 0.0
		for q in range(1, _route.size()):
			len_m += _route[q - 1].distance_to(_route[q])
		return "Route started. %s." % _dist_words(len_m)
	var i := nearest(_route, pos)
	var off := _route[i].distance_to(pos)
	if off > OFF_ROUTE_M:
		_off_t += dt
		if _off_t >= OFF_ROUTE_S and not _off_said:
			_off_said = true
			_key = ""                    # the next route replaces this one
			return "Recalculating."
		return ""
	_off_t = 0.0
	if _arrived:
		return ""
	var left := 0.0
	for q in range(i, _route.size() - 1):
		left += _route[q].distance_to(_route[q + 1])
	if left <= ARRIVE_M or pos.distance_to(_route[_route.size() - 1]) <= ARRIVE_M:
		_arrived = true
		return "You have arrived."
	for t in _turns:
		var ti: int = t.i
		if ti <= i:
			continue
		var d := 0.0
		for q in range(i, ti):
			d += _route[q].distance_to(_route[q + 1])
		# the nearest call we are inside (25 m before 80 m before 250 m); the wider ones are then used up
		for c in range(CALLS.size() - 1, -1, -1):
			if d > CALLS[c]:
				continue
			if _spoken.has("%d:%d" % [ti, c]):
				break
			for c2 in range(0, c + 1):
				_spoken["%d:%d" % [ti, c2]] = true
			var way := "turn %s" % t.dir if not bool(t.sharp) else "make a sharp %s" % t.dir
			return ("%s now." % (way.substr(0, 1).to_upper() + way.substr(1))) if c == CALLS.size() - 1 else "In %d metres, %s." % [int(round(d / 10.0) * 10.0), way]
		return ""              # only the next turn is ever announced
	return ""

static func _dist_words(m: float) -> String:
	if m >= 1000.0:
		return "%.1f kilometres" % (m / 1000.0)
	return "%d metres" % (int(round(m / 10.0)) * 10)
