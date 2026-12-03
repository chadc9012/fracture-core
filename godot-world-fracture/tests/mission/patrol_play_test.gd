extends Node
## A Destiny patrol zone (scripts/mission/patrol.gd) on the Verdant Forest, headless: the land opens armed with its
## banner; squads come onto it; each public event is announced with a beacon and a countdown, runs where you stand,
## can go heroic and pays; one you aren't near when it starts goes without you.
##   godot --headless --path godot-world-fracture res://tests/mission/patrol_play.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const Patrol := preload("res://scripts/mission/patrol.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var v: Control
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run_to_start(p: Node) -> void:
	v.operator.position = p.at
	p.t = 0.0
	await _frames(3)

func _ready() -> void:
	v = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "veridan"
	v.patrol_mode = true
	add_child(v)
	await _frames(10)
	var p: Node = v.patrol
	ok(p != null, "a PATROL launch runs the patrol zone")
	ok(v.armed, "guns out")
	ok(v.ops.hud.banner_text().contains("PATROL"), "the land opens on its banner: %s" % v.ops.hud.banner_text())
	p._squad_t = 0.0
	await _frames(2)
	var squad: Array = v.enemies.enemies.filter(func(e): return e.team == 0 and e.state != Enemies.State.DOWN)
	ok(squad.size() >= 3, "a squad walks the land (%d)" % squad.size())
	ok(squad.all(func(e): return v.operator.position.distance_to(e.mover.position) > 35.0), "out of sight, not on top of you")

	# FRACTURE BREACH: announced, then held; the pylons broken make it heroic
	var nex0 := int(Gear.profile_load().get("nex", 0))
	p.announce("breach")
	await _frames(2)
	ok(p.state == "announced" and p._beacon != null, "WORLD EVENT announced with a beacon (%d m)" % int(p._dist(p.at)))
	ok(p._line.text.contains("FRACTURE BREACH"), "and the countdown on the HUD: " + p._line.text)
	await _run_to_start(p)
	ok(p.state == "running" and p.pylons.size() == 3, "it starts where you stand: three rift pylons")
	for py in p.pylons:
		py.take(1e6)
	await _frames(2)
	ok(p.heroic, "the pylons down: OVERDRIVE")
	p.hold = float(Patrol.EVENTS.breach.secs)
	await _frames(2)
	ok(p.completed.has("breach") and p.state == "idle", "held: WORLD EVENT COMPLETE")
	ok(int(Gear.profile_load().get("nex", 0)) > nex0, "and it pays")

	# WARLORD: a named major; down inside a minute is heroic
	p.announce("warlord")
	await _run_to_start(p)
	ok(p.warlord != null and p.warlord.target.has_meta("warlord") and p.warlord.target.max_hp > 400.0, "the WARLORD comes in (%.0f hull) with its lieutenants (%d)" % [p.warlord.target.max_hp, p.event_foes.size() - 1])
	p.warlord.target.take(1e7)
	p.warlord.state = Enemies.State.DOWN
	await _frames(2)
	ok(p.completed.has("warlord") and p.heroic, "put down inside a minute: heroic")

	# SUPPLY DROP: the three zones in turn, then the pod
	p.announce("supply")
	await _run_to_start(p)
	ok(p.zones.size() == 3, "three zones round the pod")
	for z in p.zones:
		v.operator.position = z.at
		z.hold = 2.95     # the three seconds on each (headless frames run faster than real time)
		for i in 400:
			await get_tree().process_frame
			if z.taken:
				break
	ok(p.zones.all(func(z): return z.taken), "all three taken")
	v.operator.position = p.at
	p.hold = 29.9
	for i in 400:
		await get_tree().process_frame
		if p.completed.has("supply"):
			break
	ok(p.completed.has("supply"), "the pod held: complete")

	# missed: far away when it starts
	p.announce("breach")
	# well away from it (toward the land's middle, so the bounds don't clamp it back near)
	var away: Vector3 = -Vector3(p.at.x, 0, p.at.z).normalized() * 120.0 if Vector2(p.at.x, p.at.z).length() > 1.0 else Vector3(120, 0, 0)
	v.operator.position = p.at + away
	p.t = 0.0
	await _frames(2)
	ok(p.state == "idle" and p.completed.count("breach") == 1, "an event you weren't near goes on without you")
	print("patrol play: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
