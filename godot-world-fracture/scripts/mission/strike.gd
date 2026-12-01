extends Node
## VANGUARD STRIKES (owner, Dec 1: the Destiny loop): a strike is a land run start to finish — fight through two
## encounters to the boss at the end, then the strike's report and chest. Hosted by arrival_view.gd when `strike_id` is
## set (the Director's PLAYLISTS → VANGUARD STRIKES, main.gd `_fast_travel(map, "", false, id)`).
##   CLEAR   the first position: two squads and a major dug in — clear them all
##   HOLD    the second: hold the zone while they come at you; a champion comes with them
##   BOSS    the strike boss (a boss.gd row) — warded (ops_layer.gd: the plates or the Light, the damage phase)
## The whole strike is one mission-layer job (kind "boss": champions, today's modifier, the ward, the report and chest);
## the strike's own pay goes through Progression source "strike" (bounties count it).
const Enemies := preload("res://scripts/combat/enemies.gd")
const BossView := preload("res://scripts/combat/boss_view.gd")
const Patrol := preload("res://scripts/mission/patrol.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")

## the strikes (bosses are boss.gd rows outside the story's and the journal encounters' own)
const STRIKES := {
	"spire-hive": { "name": "THE SPIRE HIVE", "land": "veridan", "boss": "fracture-commander", "power": 140, "nex": 500, "xp": 400,
		"brief": "Fracture troops have dug in among the Verdant Forest's rock spires. Clear the outer camp, hold the ridge, and take their commander." },
	"salt-convoy": { "name": "THE SALT CONVOY", "land": "solara", "boss": "iron-behemoth", "power": 170, "nex": 560, "xp": 440,
		"brief": "A raider convoy is hauling salvage across the Solara flats behind an Iron Behemoth. Break the escort and bring the machine down." },
	"frozen-spine": { "name": "THE FROZEN SPINE", "land": "frostspire", "boss": "siege-beast", "power": 200, "nex": 620, "xp": 480,
		"brief": "Something is breaking the Frostspire station's relays from the gorges. Push up the spine and kill the Siege Beast nesting there." },
	"neon-blackout": { "name": "NEON BLACKOUT", "land": "neon-city", "boss": "fracture-executioner", "power": 180, "nex": 580, "xp": 460,
		"brief": "The district's grid is going dark block by block. Fight through the blackout to the Executioner running it." },
}
const STEPS := ["clear", "hold", "boss"]
const LEG := 70.0             # metres between the strike's positions
const HOLD_SECS := 25.0
const HOLD_R := 12.0

## a strike for the playlist (one picked by the day and a roll)
static func pick(roll: float) -> String:
	var ids: Array = STRIKES.keys()
	return String(ids[int(roll * ids.size()) % ids.size()])

var host: Control
var id := ""
var def: Dictionary
var step_i := 0
var points: Array = []        # the three positions
var foes: Array = []
var started := false
var hold := 0.0
var done := false
var _marker: Node3D
var _line: Label
var _wave_t := 0.0
var _rng := RandomNumberGenerator.new()

func setup(h: Control, strike: String) -> void:
	host = h
	id = strike
	def = STRIKES[strike]
	_rng.randomize()
	# the route: from where you stand toward the land's middle, then on
	var o: Vector3 = host.operator.position
	var toward := -Vector3(o.x, 0, o.z).normalized() if Vector2(o.x, o.z).length() > 20.0 else Vector3(1, 0, 0)
	var side := Vector3(-toward.z, 0, toward.x)
	var p := o
	for k in 3:
		p = _open(p + (toward + side * (0.35 if k == 1 else -0.2)).normalized() * LEG)
		points.append(p)
	_line = Label.new()
	# the mission lines sit in the right column under the minimap (the HUD's daily goals and hints own the top left)
	_line.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_line.offset_left = -356
	_line.offset_right = -14
	_line.offset_top = 318
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line.add_theme_font_size_override("font_size", 14)
	_line.add_theme_color_override("font_color", Color(0.55, 0.8, 1.0))
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_line.add_theme_constant_override("outline_size", 4)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(_line)
	# one job for the whole strike: champions, today's modifier, the ward, the report and the chest
	host.ops.begin({ "id": "strike-" + id, "kind": "boss", "label": String(def.name).capitalize(), "title": "VANGUARD STRIKE · " + String(def.name) }, "strike:" + id, String(def.land))
	host.ops._banner_due = false     # the strike's own banner, not the job's
	host.ops.hud.banner("VANGUARD STRIKE", "%s  ·  %s  ·  Recommended Power %d" % [String(def.name), String(Data.map_name(String(def.land))), int(def.power)], Color(0.55, 0.8, 1.0), 4.5)
	host.controls.toast(String(def.brief))
	_mark()

func step(dt: float) -> void:
	if host.boss and is_instance_valid(host.boss):
		host.boss.step(dt)     # the strike boss runs on the strike's clock (descent.gd steps its own the same way)
	if done or host.operator == null:
		return
	var at: Vector3 = points[step_i]
	var here := Vector2(host.operator.position.x - at.x, host.operator.position.z - at.z).length()
	match STEPS[step_i]:
		"clear":
			if not started and here < 45.0:
				started = true
				for k in 2:
					for j in 3:
						_foe("scout", at + Vector3(_rng.randf_range(-9, 9), 0, _rng.randf_range(-9, 9)), Enemies.State.PATROL)
				_foe("elite", at, Enemies.State.PATROL)
				host.controls.toast("CONTACT · clear the position")
			if started and _alive() == 0:
				_next("POSITION CLEAR")
		"hold":
			if not started and here < HOLD_R:
				started = true
				hold = 0.0
				_wave_t = 0.0
				host.ops.spawn_champion(String(["barrier", "overload", "unstoppable"][_rng.randi() % 3]))
				host.controls.toast("HOLD THE ZONE")
			if started:
				if here < HOLD_R:
					hold += dt
				_wave_t -= dt
				if _wave_t <= 0.0 and _alive() < 7:
					_wave_t = 8.0
					for k in 3:
						var a := _rng.randf() * TAU
						_foe("scout", at + Vector3(cos(a), 0, sin(a)) * 22.0, Enemies.State.ENGAGE)
				if hold >= HOLD_SECS:
					_next("ZONE HELD")
		"boss":
			if not started and here < 40.0:
				started = true
				var bv := BossView.new()
				host.region.world().add_child(bv)
				bv.setup(String(def.boss), _open(at), host.operator, host.gunplay, host.enemies, host.operator.ground_at)
				bv.obstacles = host.operator.obstacles
				bv.toast = func(t: String) -> void: host.controls.toast(t)
				bv.killed.connect(_boss_down)
				host.boss = bv
				host.ops.hud.banner(String(bv.rules.def.name).to_upper(), "STRIKE BOSS", Color(1.0, 0.5, 0.2), 3.0)
				Sound.sfx("roar", -2.0)
	_paint(here)

func _next(what: String) -> void:
	host.controls.toast(what)
	Sound.sfx("capture", -4.0)
	step_i += 1
	started = false
	_mark()

func _boss_down(_boss: String, _reward: Dictionary) -> void:
	done = true
	var p := Gear.profile_load()
	var res := Progression.grant(p, "strike", int(def.nex), int(def.xp), "Vanguard Strike · " + String(def.name).capitalize())
	Gear.profile_save(p)
	for l in res.lines:
		host.controls.toast(String(l))
	host.ops.finish(int(def.nex))     # the report, the rank and the chest
	host.ops.hud.banner("STRIKE COMPLETE", String(def.name), Color(0.55, 0.8, 1.0), 4.0)
	if _marker and is_instance_valid(_marker):
		_marker.queue_free()
	_line.text = "◆ STRIKE COMPLETE · ← STREET to leave, or stay on patrol"

func _mark() -> void:
	if _marker and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null
	if step_i < points.size():
		_marker = host.ops._pillar(points[step_i], Color(0.55, 0.8, 1.0), ["POSITION", "HOLD", "BOSS"][step_i], 7.0)

func _paint(here: float) -> void:
	var what: String = ["Clear the position", "Hold the zone", "Defeat the boss"][step_i]
	var extra := ""
	if STEPS[step_i] == "hold" and started:
		extra = " · held %d / %d s" % [int(hold), int(HOLD_SECS)]
	elif STEPS[step_i] == "clear" and started:
		extra = " · %d left" % _alive()
	_line.text = "◆ %s · %d / 3 · %s · %d m%s" % [String(def.name), step_i + 1, what, int(here), extra]

func _foe(typ: String, at: Vector3, st: int) -> void:
	var e: RefCounted = host.enemies.spawn(Patrol.who(typ, String(def.land)), _open(at))
	e.state = st
	e.stays_down = true
	foes.append(e)

func _alive() -> int:
	return foes.filter(func(e): return e.state != Enemies.State.DOWN).size()

func _open(p: Vector3) -> Vector3:
	var b: Rect2 = host.operator.bounds
	for k in 12:
		var q := p + (Vector3.ZERO if k == 0 else Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (3.0 * k))
		q.x = clampf(q.x, b.position.x + 6.0, b.end.x - 6.0)
		q.z = clampf(q.z, b.position.y + 6.0, b.end.y - 6.0)
		var y := float(host.region.ground(q.x, q.z))
		var clear := true
		for o in host.operator.obstacles:
			if (o as AABB).grow(1.5).has_point(Vector3(q.x, y + 1.0, q.z)):
				clear = false
				break
		if clear:
			return Vector3(q.x, y, q.z)
	return Vector3(p.x, float(host.region.ground(p.x, p.z)), p.z)

func _exit_tree() -> void:
	if _line and is_instance_valid(_line):
		_line.queue_free()
