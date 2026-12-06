extends RefCounted
## TRAFFIC WEAVING (owner, Dec 5 list: "cutting through traffic works only if the player drives it well (near-miss
## scoring, crashes for sloppy lines)"). Pure rules over boxes, no nodes; driving/weaving_view.gd feeds it.
##   near miss   you pass a car with under NEAR m of daylight between the bodies, at MIN_SPEED or more and closing on it
##               by MIN_CLOSING or more: points by how close (the closer the more) and how fast, times the chain's
##               multiplier (MULT_STEP a miss, up to MULT_MAX)
##   the chain   each miss inside CHAIN_GAP s of the last keeps it going; let it lapse and it banks: NEX_PER points a Nex
##   a clip      touch a car instead and the chain is gone, unbanked (the view spins you out at speed)

const NEAR := 1.5
const MIN_SPEED := 15.0
const MIN_CLOSING := 6.0
const CHAIN_GAP := 4.0
const MULT_STEP := 0.25
const MULT_MAX := 4.0
const NEX_PER := 10

var chain := 0
var points := 0
var best_chain := 0
var _since := 0.0
var _along := {}                  # car id -> {gap (the least seen), closing (the most)}

func mult() -> float:
	return minf(MULT_MAX, 1.0 + MULT_STEP * chain)

## the daylight between two boxes on the ground (x/z), 0 when they touch
static func gap(a: AABB, b: AABB) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz := maxf(0.0, maxf(a.position.z - b.end.z, b.position.z - a.end.z))
	return sqrt(dx * dx + dz * dz)

## side by side: their lengths overlap along the road
static func alongside(a: AABB, b: AABB) -> bool:
	return a.position.z < b.end.z and b.position.z < a.end.z

## what one near miss at `g` m and `speed` m/s is worth at the current multiplier
func worth(g: float, speed: float) -> int:
	var close := 1.0 - clampf(g / NEAR, 0.0, 1.0)
	return int(round((60.0 + 140.0 * close) * clampf(speed / 20.0, 0.75, 2.0) * mult()))

## one frame: `me` your car's box, `speed` its speed (m/s), `vz` its velocity along the road; `others` =
## [{id, box: AABB, vz}] the traffic. Returns the events: {kind: "near"/"bank", pts/nex, line}
func step(dt: float, me: AABB, speed: float, vz: float, others: Array) -> Array:
	var out: Array = []
	_since += dt
	var seen := {}
	for o: Dictionary in others:
		var b: AABB = o.box
		if not alongside(me, b):
			continue
		seen[o.id] = true
		var r: Dictionary = _along.get(o.id, { "gap": INF, "closing": 0.0 })
		r.gap = minf(float(r.gap), gap(me, b))
		r.closing = maxf(float(r.closing), absf(vz - float(o.get("vz", 0.0))))
		_along[o.id] = r
	for id: Variant in _along.keys():
		if seen.has(id):
			continue
		var r2: Dictionary = _along[id]
		_along.erase(id)
		if float(r2.gap) <= NEAR and absf(speed) >= MIN_SPEED and float(r2.closing) >= MIN_CLOSING:
			out.append(near_miss(float(r2.gap), absf(speed)))
	if chain > 0 and _since > CHAIN_GAP:
		out.append(bank())
	return out

func near_miss(g: float, speed: float) -> Dictionary:
	var pts := worth(g, speed)
	chain += 1
	best_chain = maxi(best_chain, chain)
	points += pts
	_since = 0.0
	return { "kind": "near", "pts": pts, "line": "NEAR MISS  %.1f m  +%d" % [g, pts] }

## the chain lapses cleanly: its points become Nex
func bank() -> Dictionary:
	var nex := points / NEX_PER
	var out := { "kind": "bank", "nex": nex, "chain": chain, "line": "WEAVE ×%d banked  +%d Nex" % [chain, nex] }
	chain = 0
	points = 0
	_along.clear()
	return out

## you touched a car: the chain is lost, unbanked
func clip() -> Dictionary:
	var out := { "kind": "clip", "lost": points, "chain": chain,
		"line": ("CLIPPED — chain ×%d lost (%d)" % [chain, points]) if chain > 0 else "CLIPPED" }
	chain = 0
	points = 0
	_since = 0.0
	_along.clear()
	return out
