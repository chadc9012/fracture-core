extends Control
## Runs the Unique Scenarios (scenarios.gd) inside an open-world view. The host (descent.gd) creates one per world with
## `setup(host)` and calls `step(dt)` each frame; the host has `world_id`, `region`, `operator`, `gunplay`, `enemies`,
## `controls` and `boss` (a story boss in progress holds scenarios off). Once a second it builds the context — world,
## device hour, the region's weather, distance to the world's POIs, hull, kills since the last hit, seconds stood still
## — and asks `Scenarios.check`. An offer is a banner (ACCEPT / DECLINE, gone after 20 s); accepted, the goal runs with
## its timer on the HUD line (y 118, HUD rule) until it is cleared, the time runs out, or the operator goes down.

const BoardHud := preload("res://scripts/player/board_hud.gd")
const Scenarios := preload("res://scripts/mission/scenarios.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const BossView := preload("res://scripts/combat/boss_view.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const WorldStory := preload("res://scripts/progress/world_story.gd")

var host: Node
var offer: Dictionary = {}
var running: Dictionary = {}     # the scenario row
var goal: Dictionary = {}        # the goal being played (a reach's `then` replaces it)
var time_left := 0.0
var streak := 0
var still := 0.0
var _tick := 0.0
var _offer_t := 0.0
var _rng := RandomNumberGenerator.new()
var _spawned: Array = []
var _boss: Node3D
var _boss_down := false
var _wave_t := 0.0
var _story := -1               # the World Story page, read from the profile once a minute
var _story_at := 0
var _wave_i := 0
var _mark: Vector3 = Vector3.INF
var _beam: MeshInstance3D
var _banner: PanelContainer
var _line: Label
var _last_pos := Vector3.INF
var _was_down := false

func setup(h: Node) -> void:
	host = h
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = Label.new()
	_line.position = Vector2(16, BoardHud.view_line_y(get_viewport().get_visible_rect().size.x))
	_line.add_theme_font_size_override("font_size", 15)
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_line.add_theme_constant_override("outline_size", 5)
	_line.visible = false
	add_child(_line)
	if host.gunplay:
		host.gunplay.killed.connect(func(_t: Variant) -> void: streak += 1)
	if host.enemies:
		host.enemies.operator_hit.connect(func(_d: float) -> void: streak = 0)

func step(dt: float) -> void:
	if host == null or host.operator == null or host.enemies == null:
		return
	# stood still
	var p: Vector3 = host.operator.position
	still = (still + dt) if (_last_pos != Vector3.INF and p.distance_to(_last_pos) < 0.05) else 0.0
	_last_pos = p
	if not running.is_empty():
		_run(dt)
		return
	if not offer.is_empty():
		_offer_t -= dt
		if _offer_t <= 0.0:
			_decline()
		return
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 1.0
	if host.get("boss") != null or (host.has_method("_scene_on") and host._scene_on()):
		return
	if host.get("armed") == false:
		return     # holstered (arrival_view before the story arms the operator): nobody ambushes an unarmed operator
	var prof := Gear.profile_load()
	var s := Scenarios.check(prof, context(), int(Time.get_unix_time_from_system()), _rng.randf())
	if not s.is_empty():
		_offer(s)

## what the world looks like to the scenarios this second
func context() -> Dictionary:
	var world := String(host.world_id)
	var o: Vector2 = host.region.origin()
	var at := Vector2(host.operator.position.x + o.x, host.operator.position.z + o.y)
	var dists := {}
	for id in Encounters.pois(world):
		dists[id] = at.distance_to(Encounters.pois(world)[id])
	var weather := ""
	if host.region.get("_weather") and host.region._weather:
		weather = String(host.region._weather.current.get("type", ""))
	var spots := {}
	var bs: Dictionary = host.region.get_meta("board_spots", {})
	for k in bs:
		var v: Vector3 = bs[k]
		spots[k] = Vector2(host.operator.position.x - v.x, host.operator.position.z - v.z).length()
	return {
		"spot_dist": spots,
		"world": world,
		"hour": int(Time.get_datetime_dict_from_system().hour),
		"weather": weather,
		"poi_dist": dists,
		"alone": host.get("coop") == null,
		"hull": host.enemies.hull / maxf(host.enemies.hull_max, 1.0),
		"streak": streak,
		"still": still,
		# the World Story's page (world_story.gd): some scenarios wait for the whole world to reach it
		"story": _story_stage(),
	}

# --------------------------------------------------------------------------------------------- the offer
func _offer(s: Dictionary) -> void:
	offer = s
	_offer_t = Scenarios.OFFER_SECS
	var ex := String(s.rank) == "ex"
	var col := Color(1.0, 0.3, 0.55) if ex else Color(1.0, 0.82, 0.35)
	_banner = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.06, 0.9)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_banner.add_theme_stylebox_override("panel", sb)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -300
	_banner.offset_right = 300
	_banner.offset_top = 70
	add_child(_banner)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_banner.add_child(box)
	var tag := Label.new()
	tag.text = "◆ EX SCENARIO" if ex else "◆ UNIQUE SCENARIO"
	tag.add_theme_color_override("font_color", col)
	tag.add_theme_font_size_override("font_size", 14)
	box.add_child(tag)
	var name := Label.new()
	name.text = String(s.name).to_upper()
	name.add_theme_font_size_override("font_size", 24)
	box.add_child(name)
	var t := Label.new()
	t.text = String(s.teaser)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(560, 0)
	t.add_theme_font_size_override("font_size", 14)
	t.modulate = Color(0.85, 0.88, 0.95)
	box.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := Button.new()
	yes.text = "ACCEPT"
	yes.custom_minimum_size = Vector2(140, 44)
	yes.pressed.connect(_accept)
	row.add_child(yes)
	var no := Button.new()
	no.text = "DECLINE"
	no.custom_minimum_size = Vector2(120, 44)
	no.pressed.connect(_decline)
	row.add_child(no)
	Sound.sfx("portal", -4.0)

func _close_banner() -> void:
	if _banner:
		_banner.queue_free()
		_banner = null

func _decline() -> void:
	var prof := Gear.profile_load()
	Scenarios.cool(prof, String(offer.id), int(Time.get_unix_time_from_system()))
	Gear.profile_save(prof)
	offer = {}
	_close_banner()

func _accept() -> void:
	running = offer
	offer = {}
	_close_banner()
	_start_goal(running.goal)
	_toast(("EX SCENARIO · " if running.rank == "ex" else "UNIQUE SCENARIO · ") + String(running.name))
	# played as a job on the mission layer (ops_layer.gd): its type's rules, two bonuses, a champion on an EX, the report
	var ops: Variant = host.get("ops")
	if ops:
		ops.scenario(running)

# --------------------------------------------------------------------------------------------- the goal
func _start_goal(g: Dictionary) -> void:
	goal = g
	time_left = float(g.get("secs", 60.0))
	_wave_t = 0.0
	_wave_i = 0
	_line.visible = true
	_was_down = false
	match String(g.kind):
		"hunt":
			for k in int(g.count):
				_spawn(String(g.type), 30.0 + k * 4.0)
		"duel":
			var e: RefCounted = _spawn(String(g.type), 22.0)
			if e:
				var def: Dictionary = e.def.duplicate()
				def.name = String(g.name)
				e.def = def
				e.target.max_hp *= float(g.hull)
				e.target.hp = e.target.max_hp
				e.tint = Color(0.9, 0.2, 0.4, 0.6)
		"boss":
			_boss = BossView.new()
			host.region.world().add_child(_boss)
			var at := _around(28.0)
			_boss.setup(String(g.id), at, host.operator, host.gunplay, host.enemies, host.operator.ground_at)
			_boss.obstacles = host.operator.obstacles
			_boss.toast = func(t: String) -> void: _toast(t)
			_boss_down = false
			_boss.killed.connect(func(_id: String, _r: Dictionary) -> void: _boss_down = true)
			Sound.sfx("roar", -2.0)
		"reach":
			var a := _rng.randf() * TAU
			_mark = _ground(host.operator.position + Vector3(cos(a), 0, sin(a)) * float(g.metres))
			_beam = MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 1.6
			c.bottom_radius = 1.6
			c.height = 120.0
			_beam.mesh = c
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1.0, 0.8, 0.3, 0.35) if running.rank != "ex" else Color(1.0, 0.3, 0.55, 0.35)
			_beam.material_override = m
			_beam.position = _mark + Vector3(0, 60.0, 0)
			host.region.world().add_child(_beam)

func _run(dt: float) -> void:
	time_left -= dt
	if float(host.enemies.down) > 0.0 or host.enemies.hull <= 0.0:
		_fail("You went down")
		return
	var left := ""
	match String(goal.kind):
		"survive":
			_wave_t -= dt
			var waves: Array = goal.waves
			if _wave_t <= 0.0 and _alive() < 4:
				_spawn(String(waves[_wave_i % waves.size()]), 32.0)
				_spawn(String(waves[(_wave_i + 1) % waves.size()]), 36.0)
				_wave_i += 1
				_wave_t = 9.0
			left = "Survive"
			if time_left <= 0.0:
				_done()
				return
		"hunt", "duel":
			var n := _alive()
			left = ("%d left" % n) if goal.kind == "hunt" else String(goal.name)
			if n == 0:
				_done()
				return
		"boss":
			left = "Bring it down"
			if _boss_down:
				_done()
				return
		"reach":
			var d := Vector2(_mark.x - host.operator.position.x, _mark.z - host.operator.position.z).length()
			left = "Reach the light — %d m" % int(d)
			if d < 6.0:
				_clear_mark()
				_start_goal(goal.then)
				return
	if time_left <= 0.0:
		_fail("Out of time")
		return
	_line.text = "◆ %s · %s · %d:%02d" % [String(running.name).to_upper(), left, int(time_left) / 60, int(time_left) % 60]
	_line.add_theme_color_override("font_color", Color(1.0, 0.45, 0.65) if running.rank == "ex" else Color(1.0, 0.85, 0.4))

func _done() -> void:
	var prof := Gear.profile_load()
	var lines := Scenarios.clear(prof, String(running.id), int(Time.get_unix_time_from_system()))
	Gear.profile_save(prof)
	for l in lines:
		_toast(String(l))
	Sound.sfx("capture", 0.0)
	var ops: Variant = host.get("ops")
	if ops and not ops.scenario_row.is_empty():
		ops.finish(int(running.get("reward", {}).get("nex", 300)))
	_end()

func _fail(why: String) -> void:
	var prof := Gear.profile_load()
	Scenarios.cool(prof, String(running.id), int(Time.get_unix_time_from_system()))
	Gear.profile_save(prof)
	_toast("SCENARIO FAILED — %s" % why)
	var ops: Variant = host.get("ops")
	if ops and not ops.scenario_row.is_empty():
		ops.abort()
	_end()

func _end() -> void:
	running = {}
	goal = {}
	_line.visible = false
	_clear_mark()
	for e in _spawned:
		if e and e.mover and is_instance_valid(e.mover) and e.state != Enemies.State.DOWN:
			e.stays_down = true
			e.target.hp = 0.0
			e.mover.visible = false
	_spawned.clear()
	if _boss and is_instance_valid(_boss):
		_boss.queue_free()
	_boss = null
	streak = 0

func _clear_mark() -> void:
	_mark = Vector3.INF
	if _beam:
		_beam.queue_free()
		_beam = null

# --------------------------------------------------------------------------------------------- helpers
func _alive() -> int:
	var n := 0
	for e in _spawned:
		if e and e.state != Enemies.State.DOWN:
			n += 1
	return n

func _spawn(type: String, dist: float) -> RefCounted:
	var e: RefCounted = host.enemies.spawn(type, _around(dist))
	if e:
		e.stays_down = true      # a scenario's foes do not come back
		_spawned.append(e)
	return e

func _around(dist: float) -> Vector3:
	var a := _rng.randf() * TAU
	return _ground(host.operator.position + Vector3(cos(a), 0, sin(a)) * dist)

func _ground(p: Vector3) -> Vector3:
	if host.has_method("_on_ground"):
		return host._on_ground(p)
	return Vector3(p.x, host.operator.ground_at.call(p.x, p.z), p.z)

func _toast(t: String) -> void:
	if host.controls and host.controls.has_method("toast"):
		host.controls.toast(t)

## the World Story's page (world_story.gd), read from the profile at most once a minute (this runs every second)
func _story_stage() -> int:
	var now := Time.get_ticks_msec()
	if _story < 0 or now - _story_at > 60000:
		_story = WorldStory.stage(Gear.profile_load())
		_story_at = now
	return _story
