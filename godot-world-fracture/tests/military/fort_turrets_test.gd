extends Node
## Fort Kessler's perimeter sentries (fort_turrets.gd): quiet while the base is calm, awake and firing on you once the
## base has stars on you, shootable (a downed one stays down and adds a star), asleep again when you are lost, rebuilt by
## an OPS start, and on the Humvee minigun's list.
const FortView := preload("res://scripts/military/fort_view.gd")
var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	var v := FortView.new()
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.set_process(false)
	v.soldier = {}
	v.controls.scripted = true
	var tr = v.turrets
	check("eight sentries on the wire (%d)" % tr.turrets.size(), tr.turrets.size() == 8 and tr.alive_count() == 8)
	var gate_pair := 0
	for t in tr.turrets:
		if v.inside_wire(t.pos):
			gate_pair += 1
	check("every sentry stands inside the wire", gate_pair == 8)
	# calm: inside the gate but no stars yet (the warning window) — they sweep, they do not fire
	v.enemies.hull = 1e9
	v.enemies.hull_max = 1e9
	var spot := Vector3(-195, 0, 268)
	for i in 40:
		v.operator.position = spot
		v._process(0.05)
	check("no stars: the sentries hold fire (%d shots)" % tr.shots, v.stars == 0 and tr.shots == 0 and not tr.awake)
	# a star: they wake, swing round and fire, and some rounds land
	v._raise(1, "test")
	var hull0: float = v.enemies.hull
	for i in 160:
		v.operator.position = spot
		v.operator.velocity = Vector3.ZERO
		v._process(0.05)
	check("one star: awake and firing (%d shots, %d hits)" % [tr.shots, tr.hits], tr.awake and tr.shots >= 10 and tr.hits >= 1)
	check("their rounds cost hull (%.0f)" % (hull0 - v.enemies.hull), v.enemies.hull < hull0)
	var near: Dictionary = {}
	var best := INF
	for t in tr.turrets:
		var d: float = (t.pos as Vector3).distance_to(spot)
		if d < best:
			best = d
			near = t
	var facing_me := absf(wrapf(atan2(-(spot.x - near.pos.x), -(spot.z - near.pos.z)) - float(near.yaw), -PI, PI)) < 0.2
	check("the nearest sentry has its guns on you", facing_me)
	# a sentry in the minigun's list, then shot out: down for good, a star more
	check("the minigun can pick the sentries (%d)" % tr.targets().size(), tr.targets().size() == 8)
	var stars0: int = v.stars
	near.target.take(99999.0)
	for i in 3:
		v.operator.position = spot
		v._process(0.05)
	check("shot out: down, smoking, one star more (%d → %d)" % [stars0, v.stars], near.dead and tr.alive_count() == 7 and v.stars == stars0 + 1 and (near.node as Node3D).has_meta("smoke"))
	check("a downed sentry leaves the minigun's list", tr.targets().size() == 7)
	var shots_dead: int = tr.shots
	# lost: the stars go, they stand down (just outside the gate, still in the gate pair's range: inside the wire the
	# trespass warning would raise a star again)
	v._lose()
	v._warn = 0.0
	var outside := Vector3(-195, 0, 330)
	var shots_lost: int = tr.shots
	for i in 60:
		v.operator.position = outside
		v._process(0.05)
	check("stars lost: asleep, no more fire", not tr.awake and v.stars == 0 and tr.shots == shots_lost)
	# an OPS start rebuilds the downed one
	v._reset_base()
	check("an OPS start rebuilds every sentry", tr.alive_count() == 8 and not near.dead and near.target.alive() and not (near.node as Node3D).has_meta("smoke"))
	print("fort turrets: %s (%d shots)" % [ok, shots_dead])
	get_tree().quit(0 if ok else 1)
