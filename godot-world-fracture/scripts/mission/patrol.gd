extends Node
## PATROL (owner, Dec 1: "function more like destiny … no clear loop"): a land launched from the Director's PATROL is a
## Destiny patrol zone. Hosted by arrival_view.gd when `patrol` is set:
##   - the land is alive: hostile squads walk it (a group of three or four, sometimes with a major) and new ones come as
##     the old ones fall, out of sight of the operator;
##   - PUBLIC EVENTS: one is announced a little after you land and every few minutes after the last ends — where (a beacon
##     on the map, the distance), what, and a countdown. Go there. Each event can go HEROIC if you do its extra thing;
##     done, it pays (Progression source "event") and opens a chest, heroic a better one.
##       FRACTURE BREACH  hold the zone against the waves; HEROIC: break the three rift pylons while you hold it
##       WARLORD          a named major and its lieutenants; HEROIC: put the Warlord down inside a minute
##       SUPPLY DROP      take the three zones round the pod in turn, then defend the pod; HEROIC: don't go down
## The rules (EVENTS, timings, the heroic tests, rewards) are the static part; the node runs one land's.
const Enemies := preload("res://scripts/combat/enemies.gd")
const Waypoint := preload("res://scripts/nav/waypoint.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const EVENTS := {
	"breach": { "name": "FRACTURE BREACH", "say": "A rift is tearing open. Hold the zone until it closes.",
		"heroic": "Break the three rift pylons while you hold it", "secs": 90.0, "nex": 300, "xp": 220 },
	"warlord": { "name": "WARLORD", "say": "A raider warlord has set up here with its lieutenants. Put it down.",
		"heroic": "Put the Warlord down inside a minute of seeing it", "secs": 180.0, "nex": 340, "xp": 240 },
	"supply": { "name": "SUPPLY DROP", "say": "A supply pod is coming down. Take the three zones round it, then hold the pod.",
		"heroic": "Don't go down", "secs": 150.0, "nex": 280, "xp": 200 },
}
const ORDER := ["breach", "warlord", "supply"]
const FIRST_IN := 40.0          # the first announcement after you land
const BETWEEN := 240.0          # from one event's end to the next announcement
const COUNTDOWN := 45.0         # announced → starts
const ZONE_R := 12.0
const START_R := 60.0           # you have to be this near when it starts or it goes without you
const SQUADS := 3               # ambient squads kept on the land
const SQUAD_EVERY := 22.0
const WARLORD_HULL := 8.0
const HEROIC_WARLORD := 60.0

static func event_for(n: int, land: String) -> String:
	return String(ORDER[(n + land.length()) % ORDER.size()])

## the chest's pool and the pay for an event: heroic is the boss pool and half again
static func reward(kind: String, heroic: bool) -> Dictionary:
	var e: Dictionary = EVENTS[kind]
	return { "nex": int(e.nex * (1.5 if heroic else 1.0)), "xp": int(e.xp * (1.5 if heroic else 1.0)), "chest": "boss" if heroic else "elite" }

## raider lands dress the squads as raiders
const RAIDER_LANDS := ["wastelands", "ember", "crystal-badlands", "solara", "horizon-gate"]
static func who(t: String, land: String) -> String:
	if land not in RAIDER_LANDS:
		return t
	return {"scout": "raider", "elite": "brute", "executor": "brute"}.get(t, t)

# --------------------------------------------------------------------------------------------- the node
var host: Control                # arrival_view.gd
var land := ""
var state := "idle"              # idle → announced → running → (done | missed) → idle
var kind := ""
var at := Vector3.ZERO
var heroic := false
var count := 0                   # events run here
var t := 0.0                     # the clock of the current state
var hold := 0.0                  # BREACH: seconds held / SUPPLY: the pod's hold
var zones: Array = []            # SUPPLY: { at, node, taken }
var pylons: Array = []           # BREACH: Targets
var warlord: RefCounted
var event_foes: Array = []
var completed: Array = []        # kinds finished here (tests read it)
var _beacon: Node3D
var _line: Label
var _squad_t := 6.0
var _wave_t := 0.0
var _deaths0 := 0
var _rng := RandomNumberGenerator.new()

func setup(h: Control, land_id: String) -> void:
	host = h
	land = land_id
	_rng.randomize()
	t = FIRST_IN
	_line = Label.new()
	# the mission lines sit in the right column under the minimap (the HUD's daily goals and hints own the top left)
	_line.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_line.offset_left = -356
	_line.offset_right = -14
	_line.offset_top = 318
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line.add_theme_font_size_override("font_size", 14)
	_line.add_theme_color_override("font_color", Color(0.98, 0.82, 0.35))
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_line.add_theme_constant_override("outline_size", 4)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(_line)

func step(dt: float) -> void:
	if host == null or host.operator == null:
		return
	_squads(dt)
	match state:
		"idle":
			t -= dt
			if t <= 0.0:
				announce(event_for(count, land))
		"announced":
			t -= dt
			if t <= 0.0:
				if _dist(at) <= START_R:
					_start()
				else:
					_end(false, "WORLD EVENT MISSED · %s went on without you" % String(EVENTS[kind].name))
		"running":
			t -= dt
			_run(dt)
	_paint()

# --------------------------------------------------------------------------------------------- ambient squads
func _squads(dt: float) -> void:
	_squad_t -= dt
	if _squad_t > 0.0:
		return
	_squad_t = SQUAD_EVERY
	var live := 0
	for e in host.enemies.enemies:
		if e.team == 0 and e.state != Enemies.State.DOWN and not event_foes.has(e):
			live += 1
	if live >= SQUADS * 3:
		return
	var a := _rng.randf() * TAU
	var c := _open(host.operator.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(50.0, 75.0))
	var n := 3 + _rng.randi() % 2
	for k in n:
		var typ := "elite" if (k == 0 and _rng.randf() < 0.3) else "scout"
		var e: RefCounted = host.enemies.spawn(who(typ, land), _open(c + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))))
		e.state = Enemies.State.PATROL
		e.stays_down = true

# --------------------------------------------------------------------------------------------- events
func announce(k: String) -> void:
	kind = k
	state = "announced"
	t = COUNTDOWN
	heroic = false
	var a := _rng.randf() * TAU
	at = _open(host.operator.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(70.0, 120.0))
	_beacon = host.ops._pillar(at, Color(0.98, 0.82, 0.35), "WORLD EVENT", 9.0) if host.get("ops") else null
	if _beacon:
		_beacon.set_meta("nav_label", String(EVENTS[k].name))     # the nav marker names the event
	Waypoint.set_event(String(host.region.map_id), host.region.map_point(at.x, at.z), String(EVENTS[k].name), "announced")
	_banner("WORLD EVENT", "%s  ·  in %d s  ·  %d m" % [String(EVENTS[k].name), int(COUNTDOWN), int(_dist(at))])
	_toast("WORLD EVENT · %s — %s" % [String(EVENTS[k].name), String(EVENTS[k].say)])
	Sound.sfx("alarm", -8.0)

func _start() -> void:
	state = "running"
	Waypoint.set_event(String(host.region.map_id), host.region.map_point(at.x, at.z), String(EVENTS[kind].name), "running")
	t = float(EVENTS[kind].secs)
	hold = 0.0
	_wave_t = 0.0
	_deaths0 = int(host.enemies.deaths)
	heroic = false
	event_foes.clear()
	_banner(String(EVENTS[kind].name), String(EVENTS[kind].say), Color(0.98, 0.82, 0.35))
	match kind:
		"breach":
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				var p := _open(at + Vector3(cos(a), 0, sin(a)) * 9.0)
				var node: Node3D = host.ops._box_prop(p, Vector3(0.9, 3.0, 0.9), Color(0.75, 0.4, 1.0), "RIFT PYLON") if host.get("ops") else Node3D.new()
				var tg := Gunplay.Target.new(AABB(p + Vector3(-0.45, 0, -0.45), Vector3(0.9, 3.0, 0.9)), 180.0, node)
				tg.set_meta("pylon", true)
				tg.set_meta("prop", true)     # gunplay leaves a broken prop down (it stands other targets back up)
				host.gunplay.targets.append(tg)
				pylons.append(tg)
		"warlord":
			warlord = host.enemies.spawn(who("elite", land), _open(at))
			warlord.target.max_hp *= WARLORD_HULL
			warlord.target.hp = warlord.target.max_hp
			warlord.state = Enemies.State.ENGAGE
			warlord.stays_down = true
			warlord.target.set_meta("warlord", true)
			if warlord.mover and warlord.mover.get("rig"):
				warlord.mover.rig.scale *= 1.25
			var l := Label3D.new()
			l.text = "WARLORD"
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.modulate = Color(1.0, 0.55, 0.15)
			l.font_size = 48
			l.pixel_size = 0.007
			l.outline_size = 8
			l.no_depth_test = true
			l.position.y = 2.9
			warlord.mover.add_child(l)
			event_foes.append(warlord)
			for k in 4:
				_foe("scout", at, 8.0)
		"supply":
			for k in 3:
				var a := TAU * k / 3.0 + 0.2
				var p := _open(at + Vector3(cos(a), 0, sin(a)) * 16.0)
				zones.append({ "at": p, "node": host.ops._pillar(p, Color(1.0, 0.35, 0.3), "ABC"[k]) if host.get("ops") else null, "taken": false, "hold": 0.0 })
	Sound.sfx("portal", -4.0)

func _run(dt: float) -> void:
	var near := _dist(at) <= ZONE_R
	match kind:
		"breach":
			if near:
				hold += dt
			_waves(dt, 10.0, 3)
			for py in pylons:
				if not py.alive() and py.node and is_instance_valid(py.node) and py.node.visible:
					py.node.visible = false
					_toast("RIFT PYLON DOWN")
					Sound.sfx("explosion", -6.0)
			if pylons.filter(func(p): return p.alive()).is_empty() and not heroic:
				heroic = true
				_banner("OVERDRIVE", "the pylons are down — the breach turns", Color(1.0, 0.85, 0.35), 2.5)
			if hold >= float(EVENTS.breach.secs) * 0.66 or t <= 0.0:
				_end(hold >= float(EVENTS.breach.secs) * 0.5, "")
		"warlord":
			if warlord == null or warlord.state == Enemies.State.DOWN or not warlord.target.alive():
				heroic = float(EVENTS.warlord.secs) - t <= HEROIC_WARLORD
				_end(true, "")
			elif t <= 0.0:
				_end(false, "WORLD EVENT FAILED · the Warlord got away")
		"supply":
			var next: Dictionary = {}
			for z in zones:
				if not bool(z.taken):
					next = z
					break
			if not next.is_empty():
				if _dist(next.at) < 5.0:
					next.hold = float(next.hold) + dt
					if float(next.hold) >= 3.0:
						next.taken = true
						if next.node:
							(next.node as Node3D).queue_free()
						_toast("ZONE %s TAKEN" % "ABC"[zones.find(next)])
						Sound.sfx("capture", -6.0)
				_waves(dt, 14.0, 2)
			else:
				if near:
					hold += dt
				_waves(dt, 11.0, 3)
				if hold >= 30.0:
					heroic = int(host.enemies.deaths) == _deaths0
					_end(true, "")
			if t <= 0.0 and state == "running":
				_end(false, "WORLD EVENT FAILED · the pod was lost")

func _waves(dt: float, every: float, n: int) -> void:
	_wave_t -= dt
	if _wave_t > 0.0:
		return
	_wave_t = every
	var live := event_foes.filter(func(e): return e.state != Enemies.State.DOWN).size()
	if live >= 8:
		return
	for k in n:
		_foe("elite" if (k == 0 and _rng.randf() < 0.25) else "scout", at, 22.0)

func _foe(typ: String, c: Vector3, r: float) -> void:
	var a := _rng.randf() * TAU
	var e: RefCounted = host.enemies.spawn(who(typ, land), _open(c + Vector3(cos(a), 0, sin(a)) * r))
	e.state = Enemies.State.ENGAGE
	e.stays_down = true
	event_foes.append(e)

func _end(won: bool, why: String) -> void:
	if won:
		completed.append(kind)
		var r := reward(kind, heroic)
		var p := Gear.profile_load()
		var res := Progression.grant(p, "event", int(r.nex), int(r.xp), String(EVENTS[kind].name) + (" · heroic" if heroic else ""))
		if heroic:
			for g in Progression.event(p, "heroic", 1):
				res.lines.append(Progression.toast_line(g))
		Gear.profile_save(p)
		var gear := Gear.load_save()
		var it := Gear.roll_drop(gear, String(r.chest), 0.0, Gear.operator_power(gear, int(p.get("level", 1))), _rng.randi())
		if not it.is_empty():
			Gear.save(gear)
		_banner("OVERDRIVE EVENT COMPLETE" if heroic else "WORLD EVENT COMPLETE", "%s  ·  +%d Nex%s" % [String(EVENTS[kind].name), int(r.nex), ("  ·  " + Gear.drop_text(it)) if not it.is_empty() else ""], Color(1.0, 0.85, 0.35), 4.0)
		for l in res.lines:
			_toast(String(l))
		if host.get("ops"):
			host.ops._drop_engram(at, "exotic" if heroic and _rng.randf() < 0.3 else "legendary")
		Sound.sfx("capture", 0.0)
	else:
		_toast(why)
	state = "idle"
	count += 1
	t = BETWEEN
	_cleanup()

func _cleanup() -> void:
	Waypoint.clear_event()
	if _beacon and is_instance_valid(_beacon):
		_beacon.queue_free()
	_beacon = null
	for z in zones:
		if z.node and is_instance_valid(z.node):
			(z.node as Node3D).queue_free()
	zones.clear()
	for p in pylons:
		host.gunplay.targets.erase(p)
		if p.node and is_instance_valid(p.node):
			p.node.queue_free()
	pylons.clear()
	warlord = null

func _paint() -> void:
	match state:
		"announced":
			_line.text = "◆ WORLD EVENT · %s in %d s · %d m" % [String(EVENTS[kind].name), int(t), int(_dist(at))]
		"running":
			var s := "◆ %s · %d s" % [String(EVENTS[kind].name), int(t)]
			match kind:
				"breach": s += " · held %d%%" % int(hold / (float(EVENTS.breach.secs) * 0.66) * 100.0)
				"warlord": s += " · Warlord %d%%" % int(100.0 * warlord.target.hp / warlord.target.max_hp) if warlord else ""
				"supply": s += " · zones %d / 3" % zones.filter(func(z): return z.taken).size() + (" · pod %d s" % int(30.0 - hold) if zones.filter(func(z): return z.taken).size() == 3 else "")
			s += "\nOVERDRIVE · " + ("✓" if heroic else String(EVENTS[kind].heroic))
			_line.text = s
		_:
			_line.text = ""

# --------------------------------------------------------------------------------------------- helpers
func _dist(p: Vector3) -> float:
	return Vector2(host.operator.position.x - p.x, host.operator.position.z - p.z).length()

## open ground near p: inside the land's bounds, out of the buildings
func _open(p: Vector3) -> Vector3:
	var b: Rect2 = host.operator.bounds
	for k in 12:
		var q := p + (Vector3.ZERO if k == 0 else Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (3.0 * k))
		q.x = clampf(q.x, b.position.x + 4.0, b.end.x - 4.0)
		q.z = clampf(q.z, b.position.y + 4.0, b.end.y - 4.0)
		var y := float(host.region.ground(q.x, q.z))
		var clear := true
		for o in host.operator.obstacles:
			if (o as AABB).grow(1.0).has_point(Vector3(q.x, y + 1.0, q.z)):
				clear = false
				break
		if clear:
			return Vector3(q.x, y, q.z)
	return Vector3(p.x, float(host.region.ground(p.x, p.z)), p.z)

func _banner(title: String, sub: String, c := Color(1, 1, 1), secs := 3.5) -> void:
	if host.get("ops") and host.ops.hud:
		host.ops.hud.banner(title, sub, c, secs)

func _toast(s: String) -> void:
	host.controls.toast(s)

func _exit_tree() -> void:
	if _line and is_instance_valid(_line):
		_line.queue_free()
	if state != "idle":
		Waypoint.clear_event()      # leaving the land: the event goes on without you, off the map
