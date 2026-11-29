extends Control
## The scene side of the mission layer (ops.gd): hosted by every open-world mission runner — descent.gd and everything
## built on it (the main story, side missions, the journal encounters) and arrival_view.gd (the Unique Scenarios out in the
## lands). The host keeps its own objective loop; this adds the job on top of it:
##   begin(quest)   — a combat chapter's job: the fixer's CONTRACT card with the approaches, the type's props (uplink,
##                    capsules, towers, reactor cell, cache, plates), the HUD line under the objective
##   step(dt)       — life support, towers, integrity, the uplink, GHOST detection, champions, the boss ward and plates,
##                    rotations, the stats
##   relay_upload() — mobile defense: a relay locks only once its upload is done (descent.gd's trace loop asks)
##   finish()       — the MISSION REPORT: rank, bonuses, fee, rotation rewards and the CHEST, paid through Progression
##   scenario(row) / scenario_done() / abort() — a Unique Scenario played as a job (no fixer: the world offered it)
## Only the authority runs it (story co-op followers see the leader's world).
const Ops := preload("res://scripts/mission/ops.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")

var host: Node
var job: Dictionary = {}
var stats: Dictionary = {}
var approach := ""               # "" until picked (the job goes in as it stands), then ghost / netrun / loud
var detected := false
var jacked := false              # NETRUN: the uplink is done
var life := 100.0                # SURVIVAL
var integrity := 100.0           # DEFENSE
var towers: Array = []           # INTERCEPTION: { at, ours, hold, node }
var plates: Array = []           # the boss's plates: { at, node }
var plate_i := 0
var plate_hold := 0.0
var phase_t := 0.0               # the damage phase left
var upload := 0.0                # MOBILE DEFENSE: the current relay's upload
var rotations: Array = []        # earned rotation letters
var champions: Array = []        # Enemy refs that are champions
var report_panel: PanelContainer
var card: PanelContainer
var scenario_row: Dictionary = {}
var _line: Label
var _uplink: Node3D
var _uplink_t := 0.0
var _capsules: Array = []        # { at, node }
var _capsule_t := 0.0
var _rot_t := 0.0
var _champ_i := 0
var _seen := {}                  # enemies already treated (GHOST patrol, NETRUN shields, LOUD extras)
var _calm := {}                  # targets on patrol last frame (GHOST ambush)
var _last_head := {}
var _prev_hull := -1.0
var _prev_shield := -1.0
var _deaths0 := 0
var _card_t := 0.0
var _card_due := false
var _shots0 := 0
var _side_node: Node3D           # the sabotage cell / recon cache
var _side_target: Gunplay.Target
var _side_done := false
var _ward_fx: MeshInstance3D
var _report_t := 0.0
var _rng := RandomNumberGenerator.new()
var _hooked: Node3D              # the gunplay whose signals are connected

func setup(h: Node) -> void:
	host = h
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = Label.new()
	_line.position = Vector2(16, 204)
	_line.add_theme_font_size_override("font_size", 14)
	_line.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_line.add_theme_constant_override("outline_size", 4)
	_line.visible = false
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.size = Vector2(330, 0)
	add_child(_line)
	_rng.randomize()
	_hook()

func _hook() -> void:
	var g: Node3D = host.get("gunplay")
	if g == null or g == _hooked:
		return
	_hooked = g
	g.hit.connect(_on_hit)
	g.killed.connect(_on_killed)

# --------------------------------------------------------------------------------------------- a chapter's job
func begin(q: Dictionary, mission: String, world: String) -> void:
	_clear_props()
	job = Ops.plan(q, mission, world)
	scenario_row = {}
	if job.is_empty():
		_line.visible = false
		return
	job.title = String(q.get("title", q.get("id", "")))
	_start_job(q)
	_card_due = true

## a Unique Scenario as a job: the world offered it, so there's no fixer — the type, the bonuses, a champion on an EX
func scenario(row: Dictionary) -> bool:
	if not job.is_empty():
		return false     # a story job is running: the scenario plays as it always has
	var g: Dictionary = row.get("goal", {})
	var kind: String = { "survive": "survive", "hunt": "kills", "duel": "kills", "boss": "boss", "reach": "reach" }.get(String(g.get("kind", "")), "")
	job = Ops.plan({ "id": String(row.id), "kind": kind, "label": String(row.name) }, "scenario:" + String(row.id), String(host.get("world_id")))
	if job.is_empty():
		return false
	scenario_row = row
	job.brief = []
	job.approaches = []
	job.champions = [Ops.champions_for("exterminate", Ops._hash(String(row.id)))[0]] if String(row.get("rank", "")) == "ex" else []
	if job.type == "sabotage":
		job.type = "recon"
	_start_job({})
	return true

func _start_job(q: Dictionary) -> void:
	_hook()
	approach = ""
	detected = false
	jacked = false
	life = 100.0
	integrity = 100.0
	upload = 0.0
	rotations.clear()
	champions.clear()
	_seen.clear()
	_calm.clear()
	_last_head.clear()
	_champ_i = 0
	_rot_t = 0.0
	_capsule_t = 8.0
	_side_done = false
	phase_t = 0.0
	plate_i = 0
	plate_hold = 0.0
	var en: Node3D = host.get("enemies")
	_deaths0 = int(en.deaths) if en else 0
	_prev_hull = -1.0
	_prev_shield = -1.0
	var gp: Node3D = host.get("gunplay")
	_shots0 = int(gp.shots_fired) if gp else 0
	stats = { "time": 0.0, "kills": 0, "heads": 0, "melee": 0, "element": 0, "deaths": 0, "taken": 0.0, "champions": 0,
		"approach": "", "ghosted": false, "integrity": 100.0, "side": false }
	# everything already on the field counts as seen: GHOST / LOUD / NETRUN only shape what comes in after the brief
	if en:
		for e in en.enemies:
			_seen[e] = true
	var op: Node3D = host.get("operator")
	match String(job.type):
		"interception":
			for k in Ops.TOWERS:
				var a := TAU * k / Ops.TOWERS + 0.4
				var at: Vector3 = _gnd(op.position + Vector3(cos(a), 0, sin(a)) * 18.0)
				towers.append({ "at": at, "ours": false, "hold": 0.0, "node": _pillar(at, Color(1.0, 0.35, 0.3), "ABC"[k]) })
		"sabotage", "recon":
			var wp := _wp()
			if wp != Vector3.ZERO:
				var mid: Vector3 = op.position.lerp(wp, 0.45)
				var side := Vector3(-(wp - op.position).z, 0, (wp - op.position).x).normalized() * 9.0
				var at2: Vector3 = _gnd(mid + side)
				if String(job.type) == "sabotage":
					_side_node = _box_prop(at2, Vector3(1.4, 2.2, 1.4), Color(1.0, 0.45, 0.1), "REACTOR CELL")
					_side_target = Gunplay.Target.new(AABB(at2 + Vector3(-0.7, 0, -0.7), Vector3(1.4, 2.2, 1.4)), 260.0, _side_node)
					_side_target.set_meta("ops_cell", true)
					gp.targets.append(_side_target)
				else:
					_side_node = _box_prop(at2, Vector3(0.9, 0.6, 0.6), Color(1.0, 0.82, 0.3), "CACHE")
	_line.visible = true
	_paint()

## the contract card: the fixer, the brief, the approaches. It never holds the game: pick one, or fire and you go in as
## you stand (no approach), or it fades after a while
func _show_card() -> void:
	_card_due = false
	if card:
		card.queue_free()
	card = PanelContainer.new()
	# right side, under the minimap (touch_controls owns the top-left; the GPS sits top-right)
	var vw := get_viewport_rect().size
	var w := minf(360.0, vw.x - 24.0)
	card.position = Vector2(vw.x - w - 12.0, 262.0)
	card.custom_minimum_size = Vector2(w, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.88)
	sb.border_color = Color(1.0, 0.85, 0.2)
	sb.set_border_width_all(2)
	sb.border_width_left = 6
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	card.add_child(v)
	var head := Label.new()
	head.text = "CONTRACT · %s\n%s — %s" % [String(Ops.TYPES[String(job.type)].name), String(job.handle), String(job.faction)]
	head.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	head.add_theme_font_size_override("font_size", 14)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(w - 20.0, 0)
	v.add_child(head)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(w - 20.0, 0)
	body.add_theme_font_size_override("font_size", 13)
	var lines: Array = (job.brief as Array).map(func(l): return "“%s”" % String(l))
	lines.append("")
	lines.append("BONUS · " + " · ".join((job.bonuses as Array).map(func(b): return String(Ops.BONUSES[String(b)].say))))
	lines.append("MODIFIER · %s — %s" % [String(Ops.MODIFIERS[String(job.modifier)].name), String(Ops.MODIFIERS[String(job.modifier)].say)])
	body.text = "\n".join(lines)
	v.add_child(body)
	var row := HBoxContainer.new()
	v.add_child(row)
	for a in job.approaches:
		var b := Button.new()
		b.text = String(Ops.APPROACHES[String(a)].name)
		b.tooltip_text = String(Ops.APPROACHES[String(a)].blurb)
		b.custom_minimum_size = Vector2(108, 40)
		b.pressed.connect(choose.bind(String(a)))
		row.add_child(b)
	add_child(card)
	_card_t = 30.0
	Sound.sfx("confirm", -8.0)

## pick the approach (the card's buttons; tests call it)
func choose(a: String) -> void:
	if job.is_empty() or not (a in job.approaches):
		return
	approach = a
	stats.approach = a
	if card:
		card.queue_free()
		card = null
	var ap: Dictionary = Ops.APPROACHES[a]
	_toast("%s · %s" % [String(ap.name), String(ap.blurb)])
	match a:
		"ghost":
			stats.ghosted = true
			for e in host.get("enemies").enemies:
				if e.team == 0 and e.state != Enemies.State.DOWN:
					e.state = Enemies.State.PATROL
		"netrun":
			var op: Node3D = host.get("operator")
			var wp := _wp()
			var dir := (wp - op.position) if wp != Vector3.ZERO else Vector3(1, 0, 0)
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.1 else Vector3(1, 0, 0)
			var side := Vector3(-dir.z, 0, dir.x)
			var at: Vector3 = _gnd(op.position + dir * Ops.UPLINK_DIST * 0.5 + side * Ops.UPLINK_DIST * 0.5)
			_uplink = _pillar(at, Color(0.3, 0.95, 1.0), "UPLINK")
			_uplink_t = 0.0
	_paint()

# --------------------------------------------------------------------------------------------- the frame
func step(dt: float) -> void:
	if job.is_empty():
		return
	var en: Node3D = host.get("enemies")
	var op: Node3D = host.get("operator")
	if en == null or op == null:
		return
	if _card_due and not _scene_on():
		_show_card()
	if card:
		card.visible = not _scene_on()
		_card_t -= dt
		var gp: Node3D = host.get("gunplay")
		if _card_t <= 0.0 or (gp and int(gp.shots_fired) > _shots0 + 2):
			card.queue_free()
			card = null
	if _scene_on():
		return
	stats.time = float(stats.time) + dt
	stats.deaths = int(en.deaths) - _deaths0
	_tally_damage(en)
	_treat_new(en)
	_ghost(en)
	_netrun(dt, op, en)
	match String(job.type):
		"survival": _survival(dt, op, en)
		"interception": _interception(dt, op, en)
		"defense": _defense(dt, en)
		"sabotage", "recon": _side_step(op)
	if bool(Ops.TYPES[String(job.type)].timed):
		_rot_t += dt
		if _rot_t >= Ops.ROTATION:
			_rot_t = 0.0
			var r := Ops.rotation(rotations.size() + 1)
			if String(job.type) == "interception" and towers.filter(func(t): return t.ours).size() < 2:
				r = "A"      # the signal was theirs at the turn: the lesser reward
			rotations.append(r)
			_toast("ROTATION %s · reward secured" % r)
			Sound.sfx("capture", -6.0)
	_champions(en)
	_boss_ward(dt, op)
	if Engine.get_process_frames() % 6 == 0:
		_paint()

func _scene_on() -> bool:
	var cs: Node = host.get("cutscene")
	return cs != null and cs.playing

func _tally_damage(en: Node3D) -> void:
	var h := float(en.hull)
	var s := float(en.shield)
	if _prev_hull >= 0.0 and float(en.down) <= 0.0:
		stats.taken = float(stats.taken) + maxf(0.0, _prev_hull - h) + maxf(0.0, _prev_shield - s)
	_prev_hull = h
	_prev_shield = s

## what comes onto the field after the brief takes the approach: GHOST puts it on patrol, NETRUN strips its shield, LOUD
## brings a second of its kind half the time
func _treat_new(en: Node3D) -> void:
	var fresh: Array = []
	for e in en.enemies:
		if not _seen.has(e):
			_seen[e] = true
			if e.team == 0:
				fresh.append(e)
	for e in fresh:
		if approach == "ghost" and not detected:
			e.state = Enemies.State.PATROL
		if jacked:
			e.target.shield = 0.0
			e.target.shield_max = 0.0
		if approach == "loud" and _rng.randf() < 0.5 and en.enemies.size() < 40:
			var x: RefCounted = en.spawn(String(e.type), _gnd(e.mover.position + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))))
			x.state = e.state
			x.stays_down = true
			_seen[x] = true

func _ghost(en: Node3D) -> void:
	_calm.clear()
	for e in en.enemies:
		if e.team != 0 or e.state == Enemies.State.DOWN:
			continue
		if e.state == Enemies.State.PATROL:
			_calm[e.target] = true
		elif approach == "ghost" and not detected:
			detected = true
			stats.ghosted = false
			_toast("DETECTED · the job's gone loud")
			Sound.sfx("alarm", -4.0)

func _netrun(dt: float, op: Node3D, en: Node3D) -> void:
	if approach != "netrun" or jacked or _uplink == null:
		return
	if Vector2(op.position.x - _uplink.position.x, op.position.z - _uplink.position.z).length() < 3.0:
		_uplink_t += dt
		if _uplink_t >= Ops.UPLINK_SECS:
			jacked = true
			for e in en.enemies:
				if e.team == 0:
					e.target.shield = 0.0
					e.target.shield_max = 0.0
			_toast("UPLINK JACKED · their shields are down, their optics glitch")
			Sound.sfx("portal", -4.0)
			_uplink.queue_free()
			_uplink = null

# --------------------------------------------------------------------------------------------- the types
func _survival(dt: float, op: Node3D, en: Node3D) -> void:
	life = maxf(0.0, life - Ops.LIFE_DRAIN * dt)
	if life <= 0.0:
		en.burn(Ops.STARVE_DPS * dt)
	_capsule_t -= dt
	if _capsule_t <= 0.0 and _capsules.size() < 2:
		_capsule_t = Ops.CAPSULE_EVERY
		var a := _rng.randf() * TAU
		var at: Vector3 = _gnd(op.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(12.0, 22.0))
		_capsules.append({ "at": at, "node": _pillar(at, Color(0.4, 1.0, 0.55), "LIFE SUPPORT", 1.2) })
		_toast("Life support capsule dropped")
	for c in _capsules.duplicate():
		if Vector2(op.position.x - c.at.x, op.position.z - c.at.z).length() < 2.5:
			life = minf(100.0, life + Ops.CAPSULE)
			(c.node as Node3D).queue_free()
			_capsules.erase(c)
			_toast("LIFE SUPPORT +%d%%" % int(Ops.CAPSULE))
			Sound.sfx("capture", -6.0)

func _interception(dt: float, op: Node3D, en: Node3D) -> void:
	for t in towers:
		var mine: bool = Vector2(op.position.x - t.at.x, op.position.z - t.at.z).length() < Ops.TOWER_R
		var theirs := false
		for e in en.enemies:
			if e.team == 0 and e.state != Enemies.State.DOWN and e.mover.position.distance_to(t.at) < Ops.TOWER_R:
				theirs = true
				break
		if mine and not theirs and not t.ours:
			t.hold = float(t.hold) + dt
			if float(t.hold) >= Ops.TOWER_HOLD:
				t.ours = true
				t.hold = 0.0
				_tint(t.node, Color(0.3, 0.8, 1.0))
				_toast("TOWER %s · ours" % String(t.node.get_meta("tag", "")))
		elif theirs and not mine and t.ours:
			t.hold = float(t.hold) + dt
			if float(t.hold) >= Ops.TOWER_HOLD * 2.0:
				t.ours = false
				t.hold = 0.0
				_tint(t.node, Color(1.0, 0.35, 0.3))
				_toast("TOWER %s · lost" % String(t.node.get_meta("tag", "")))
		elif not mine and not theirs:
			t.hold = maxf(0.0, float(t.hold) - dt)

func _defense(dt: float, en: Node3D) -> void:
	var wp := _wp()
	if wp == Vector3.ZERO:
		return
	var n := 0
	for e in en.enemies:
		if e.team == 0 and e.state != Enemies.State.DOWN and e.mover.position.distance_to(wp) < Ops.CORE_REACH:
			n += 1
	if n > 0:
		var before := integrity
		integrity = maxf(0.0, integrity - Ops.CORE_HIT * n * dt)
		if before > 50.0 and integrity <= 50.0:
			_toast("OBJECTIVE INTEGRITY 50% · get them off it")
		elif before > 20.0 and integrity <= 20.0:
			_toast("OBJECTIVE CRITICAL")
	stats.integrity = integrity

func _side_step(op: Node3D) -> void:
	if _side_done or _side_node == null:
		return
	if String(job.type) == "sabotage":
		if _side_target and not _side_target.alive():
			_side_done = true
			stats.side = true
			_toast("REACTOR CELL DESTROYED · bonus secured")
			Sound.sfx("explosion", -2.0)
			var gp: Node3D = host.get("gunplay")
			if gp and gp.has_method("debris"):
				gp.debris(_side_node.position + Vector3(0, 1, 0), Vector3(1.4, 2.2, 1.4), Color(1.0, 0.5, 0.15))
			_side_node.queue_free()
			_side_node = null
	elif Vector2(op.position.x - _side_node.position.x, op.position.z - _side_node.position.z).length() < 2.5:
		_side_done = true
		stats.side = true
		_toast("CACHE FOUND · it goes in the chest")
		Sound.sfx("capture", -4.0)
		_side_node.queue_free()
		_side_node = null

## mobile defense: descent.gd's trace loop asks while the operator stands on a relay; true once the upload is done
func relay_upload(dt: float) -> bool:
	if job.is_empty() or String(job.type) != "mobile_defense":
		return true
	if upload <= 0.0:
		_toast("UPLOADING · hold the relay")
		var en: Node3D = host.get("enemies")
		var op: Node3D = host.get("operator")
		for k in 2:
			var a := _rng.randf() * TAU
			var e: RefCounted = en.spawn(_who("scout"), _gnd(op.position + Vector3(cos(a), 0, sin(a)) * 24.0))
			e.state = Enemies.State.ENGAGE
			e.stays_down = true
	upload += dt
	if upload >= Ops.UPLOAD:
		upload = 0.0
		Sound.sfx("capture", -4.0)
		return true
	return false

# --------------------------------------------------------------------------------------------- champions
func _champions(en: Node3D) -> void:
	var list: Array = job.get("champions", [])
	if _champ_i >= list.size():
		return
	# one comes on every 50 s of the job, the first at 25 s, while the fight is on
	if float(stats.time) < 25.0 + 50.0 * _champ_i:
		return
	var hostile := false
	for e in en.enemies:
		if e.team == 0 and e.state != Enemies.State.DOWN:
			hostile = true
			break
	if not hostile and String(job.type) != "assassination":
		return
	spawn_champion(String(list[_champ_i]))
	_champ_i += 1

func spawn_champion(kind: String) -> RefCounted:
	var en: Node3D = host.get("enemies")
	var op: Node3D = host.get("operator")
	var a := _rng.randf() * TAU
	var e: RefCounted = en.spawn(_who("elite"), _gnd(op.position + Vector3(cos(a), 0, sin(a)) * 26.0))
	_seen[e] = true
	e.stays_down = true
	e.state = Enemies.State.ENGAGE
	e.target.max_hp *= Ops.CHAMPION_HULL
	e.target.hp = e.target.max_hp
	e.target.set_meta("champion", kind)
	var def: Dictionary = Ops.CHAMPIONS[kind]
	if e.mover and e.mover.get("rig"):
		e.mover.rig.scale *= 1.2
	var l := Label3D.new()
	l.text = String(def.name)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = def.color
	l.outline_size = 8
	l.font_size = 40
	l.pixel_size = 0.006
	l.position = Vector3(0, 2.7, 0)
	l.no_depth_test = true
	e.mover.add_child(l)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.05
	ring.mesh = tm
	ring.material_override = _glow(def.color, 2.5)
	ring.position.y = 0.08
	e.mover.add_child(ring)
	champions.append(e)
	_toast("%s · %s" % [String(def.name), String(def.counter)])
	Sound.sfx("roar", -6.0)
	return e

# --------------------------------------------------------------------------------------------- the boss's ward and plates
func _the_boss() -> Node3D:
	var sr: Node = host.get("scenarios")
	if not scenario_row.is_empty() and sr and sr.get("_boss") and is_instance_valid(sr._boss):
		return sr._boss
	var b: Variant = host.get("boss")
	return b if b != null and is_instance_valid(b) else null

func _boss_ward(dt: float, op: Node3D) -> void:
	var b := _the_boss()
	if b == null or b.rules == null or b.rules.dead or String(b.rules.gimmick) != "":
		if plates.size() > 0 and (b == null or b.rules == null or b.rules.dead):
			_clear_plates()
		return
	if float(b.rules.hull) <= float(b.rules.hull_max) * Ops.WARD_FLOOR:
		if b.rules.warded:
			b.rules.warded = false
			_clear_plates()
			_toast("THE WARD FAILS · finish it")
		return
	if plates.is_empty() and phase_t <= 0.0:
		_lay_plates(b)
	if phase_t > 0.0:
		phase_t -= dt
		b.rules.warded = false
		if phase_t <= 0.0:
			_toast("THE WARD RETURNS · back to the plates")
			_lay_plates(b)
		_ward_visible(b, false)
		return
	b.rules.warded = true
	_ward_visible(b, true)
	if plate_i < plates.size():
		var p: Dictionary = plates[plate_i]
		if Vector2(op.position.x - p.at.x, op.position.z - p.at.z).length() < 2.4:
			plate_hold += dt
			if plate_hold >= Ops.PLATE_HOLD:
				plate_hold = 0.0
				_tint(p.node, Color(0.3, 1.0, 0.5))
				plate_i += 1
				Sound.sfx("capture", -5.0)
				if plate_i < plates.size():
					_tint(plates[plate_i].node, Color(1.0, 0.85, 0.2))
					_toast("PLATE %d / %d · next one's lit" % [plate_i, plates.size()])
				else:
					_clear_plates()
					phase_t = Ops.DAMAGE_PHASE
					b.rules.warded = false
					_ward_visible(b, false)
					_toast("WARD BROKEN · DAMAGE PHASE — pour it on")
					Sound.sfx("portal", -2.0)
		else:
			plate_hold = maxf(0.0, plate_hold - dt * 0.5)

func _lay_plates(b: Node3D) -> void:
	_clear_plates()
	var n := Ops.plates_for(approach)
	var a0 := _rng.randf() * TAU
	for k in n:
		var a := a0 + TAU * k / n
		var at: Vector3 = _gnd(b.position + Vector3(cos(a), 0, sin(a)) * Ops.PLATE_RING)
		plates.append({ "at": at, "node": _plate(at, k + 1) })
	plate_i = 0
	plate_hold = 0.0
	_tint(plates[0].node, Color(1.0, 0.85, 0.2))
	_toast("WARDED · stand on the lit plates in order to break it")

func _clear_plates() -> void:
	for p in plates:
		if is_instance_valid(p.node):
			(p.node as Node3D).queue_free()
	plates.clear()

func _ward_visible(b: Node3D, on: bool) -> void:
	if _ward_fx == null or not is_instance_valid(_ward_fx) or _ward_fx.get_parent() != b:
		_ward_fx = MeshInstance3D.new()
		var sm := SphereMesh.new()
		var s := float(b.get("size")) if b.get("size") else 4.0
		sm.radius = s * 0.6
		sm.height = s * 1.2
		_ward_fx.mesh = sm
		_ward_fx.position.y = s * 0.5
		var sh := Shader.new()
		sh.code = WARD_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_ward_fx.material_override = m
		_ward_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(_ward_fx)
	_ward_fx.visible = on

const WARD_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.3, 1.0);
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float bands = 0.6 + 0.4 * sin(UV.y * 60.0 + TIME * 3.0);
	ALBEDO = tint.rgb * (rim * 1.6 + 0.04) * bands;
}
"""

# --------------------------------------------------------------------------------------------- hits and kills
func _on_hit(t: Gunplay.Target, dmg: float, head: bool) -> void:
	if job.is_empty() or dmg <= 0.0:
		return
	var gp: Node3D = host.get("gunplay")
	var kind := String(gp.hit_kind)
	var g = gp.gun() if not gp.guns.is_empty() else null
	var hit := { "ads": float(gp.ads), "kind": kind, "frame": String(g.frame) if g else "", "head": head,
		"element": (String(g.element) if g else "KINETIC") if kind == "" else kind }
	_last_head[t] = head
	if t.has_meta("champion"):
		var c := String(t.get_meta("champion"))
		if t.stun <= 0.0:
			if Ops.counters(c, hit):
				t.stun = Ops.CHAMPION_STUN
				_toast("%s BROKEN · open for %d s" % [c.to_upper(), int(Ops.CHAMPION_STUN)])
				Sound.sfx("portal", -4.0)
			else:
				t.hp = minf(t.max_hp, t.hp + dmg * Ops.CHAMPION_REFUND)
				if Engine.get_process_frames() % 20 == 0:
					_toast("%s · %s" % [String(Ops.CHAMPIONS[c].name), String(Ops.CHAMPIONS[c].counter)])
				return
	var extra := Ops.modifier_extra(String(job.modifier), hit)
	if approach == "ghost" and _calm.has(t):
		extra += Ops.AMBUSH - 1.0
		_calm.erase(t)
	if jacked and not t.has_meta("boss"):
		extra += Ops.NETRUN_TAKEN - 1.0
	if extra <= 0.0 or not t.alive():
		return
	if t.has_meta("boss"):
		var b := _the_boss()
		if b and b.rules:
			b.rules.hit(dmg * extra, kind)
	else:
		t.take(dmg * extra)

func _on_killed(t: Gunplay.Target) -> void:
	if job.is_empty():
		return
	if t.has_meta("ops_cell"):
		return
	# (get_meta with a null default still errors on a missing key in Godot 4: ask first)
	var e: Variant = t.get_meta("enemy") if t.has_meta("enemy") else null
	if e == null or e.team != 0:
		return
	stats.kills = int(stats.kills) + 1
	if bool(_last_head.get(t, false)):
		stats.heads = int(stats.heads) + 1
	var gp: Node3D = host.get("gunplay")
	var kind := String(gp.hit_kind)
	if kind == "MELEE":
		stats.melee = int(stats.melee) + 1
	elif kind == "" and not gp.guns.is_empty() and String(gp.gun().element) != "KINETIC":
		stats.element = int(stats.element) + 1
	if t.has_meta("champion"):
		stats.champions = int(stats.champions) + 1
		_toast("CHAMPION DOWN")
		champions.erase(e)

# --------------------------------------------------------------------------------------------- the report
## the job's end: rank it, pay it, open the chest, show the report. Returns the report lines (tests read them)
func finish(base_nex := 150) -> Array:
	if job.is_empty():
		return []
	var en: Node3D = host.get("enemies")
	stats.deaths = (int(en.deaths) - _deaths0) if en else int(stats.deaths)
	stats.integrity = integrity
	var hull_max := float(en.hull_max) if en else 100.0
	var sc := Ops.score(job, stats, hull_max)
	var pay := Ops.payout(job, stats, base_nex, sc)
	var nex := int(pay.fee)
	var xp := int(pay.xp)
	var lines: Array = []
	var title := String(scenario_row.get("name", "")) if not scenario_row.is_empty() else String(job.get("title", job.get("id", "")))
	lines.append("%s · %s" % [String(Ops.TYPES[String(job.type)].name), title])
	lines.append("RANK %s   ·   %d:%02d   ·   %d kills (%d precision)%s" % [String(sc.rank), int(stats.time) / 60, int(stats.time) % 60, int(stats.kills), int(stats.heads), ("   ·   %d champions" % int(stats.champions)) if int(stats.champions) > 0 else ""])
	if approach != "":
		var ghost_line := (" · undetected" if bool(stats.ghosted) else " · detected") if approach == "ghost" else ""
		lines.append("APPROACH · %s%s" % [String(Ops.APPROACHES[approach].name), ghost_line])
	for b in job.bonuses:
		lines.append(("✓ " if (sc.met as Array).has(b) else "✗ ") + String(Ops.BONUSES[String(b)].name) + " — " + String(Ops.BONUSES[String(b)].say))
	if String(job.type) == "defense":
		lines.append("OBJECTIVE INTEGRITY · %d%%" % int(integrity))
	var drops: Array = []
	for r in rotations:
		var rp: Array = Ops.ROTATION_PAY[String(r)]
		nex += int(rp[0])
		xp += int(rp[1])
		if String(rp[2]) != "":
			drops.append(String(rp[2]))
	if not rotations.is_empty():
		lines.append("ROTATIONS · " + " ".join(rotations))
	if bool(stats.side):
		drops.append("elite")
		lines.append("✓ " + ("Reactor cell destroyed" if String(job.type) == "sabotage" else "Cache found"))
	if String(job.type) == "spy" and approach == "ghost" and bool(stats.ghosted):
		nex += 150
		drops.append("elite")
		lines.append("✓ DATA VAULT · opened undetected")
	drops.push_front(String(pay.chest))
	var p := Gear.profile_load()
	var res := Progression.grant(p, "ops", nex, xp, "%s rank %s" % [title, String(sc.rank)])
	Gear.profile_save(p)
	var gear := Gear.load_save()
	var power := Gear.operator_power(gear, int(p.get("level", 1)))
	var got: Array = []
	for i in drops.size():
		# the chest (first) always opens on something; rotation and side drops roll their pool
		var it := Gear.roll_drop(gear, String(drops[i]), 0.0 if i == 0 else _rng.randf(), power, _rng.randi())
		if not it.is_empty():
			got.append("%s (%d)" % [String(it.name), int(it.power)])
	if not got.is_empty():
		Gear.save(gear)
	lines.append("FEE +%d Nex · +%d XP" % [nex, xp])
	if not got.is_empty():
		lines.append("CHEST · " + ", ".join(got))
	_report(lines, String(sc.rank))
	for l in res.lines:
		_toast(String(l))
	job = {}
	scenario_row = {}
	_clear_props()
	_line.visible = false
	return lines

## the job ended without a finish (a failed scenario, the operator left)
func abort() -> void:
	job = {}
	scenario_row = {}
	_clear_props()
	_line.visible = false

func _report(lines: Array, rank: String) -> void:
	if report_panel:
		report_panel.queue_free()
	report_panel = PanelContainer.new()
	var vw := get_viewport_rect().size
	var w := minf(460.0, vw.x - 24.0)
	report_panel.position = Vector2((vw.x - w) * 0.5, vw.y * 0.42)
	report_panel.custom_minimum_size = Vector2(w, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.9)
	var rc: Color = { "S": Color(1.0, 0.8, 0.2), "A": Color(0.45, 0.9, 1.0), "B": Color(0.6, 1.0, 0.6), "C": Color(0.8, 0.8, 0.8) }[rank]
	sb.border_color = rc
	sb.set_border_width_all(2)
	sb.border_width_top = 6
	sb.set_content_margin_all(12)
	report_panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	report_panel.add_child(v)
	var head := Label.new()
	head.text = "MISSION REPORT"
	head.add_theme_color_override("font_color", rc)
	head.add_theme_font_size_override("font_size", 18)
	v.add_child(head)
	var body := Label.new()
	body.text = "\n".join(lines)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(w - 20.0, 0)
	body.add_theme_font_size_override("font_size", 13)
	v.add_child(body)
	var b := Button.new()
	b.text = "CONTINUE"
	b.custom_minimum_size = Vector2(160, 38)
	b.pressed.connect(func(): if report_panel: report_panel.queue_free(); report_panel = null)
	v.add_child(b)
	add_child(report_panel)
	_report_t = 14.0
	Sound.sfx("capture", -2.0)

func _process(dt: float) -> void:
	if report_panel and _report_t > 0.0:
		_report_t -= dt
		if _report_t <= 0.0:
			report_panel.queue_free()
			report_panel = null

# --------------------------------------------------------------------------------------------- the HUD line
func _paint() -> void:
	if job.is_empty():
		return
	var parts: Array = ["◇ " + String(Ops.TYPES[String(job.type)].name)]
	if approach != "":
		parts.append(String(Ops.APPROACHES[approach].name) + ((" · undetected" if not detected else " · DETECTED") if approach == "ghost" else ""))
	parts.append(String(Ops.MODIFIERS[String(job.modifier)].name))
	var l2: Array = []
	match String(job.type):
		"survival": l2.append("Life support %d%%" % int(life))
		"interception": l2.append("Towers " + " ".join(towers.map(func(t): return String(t.node.get_meta("tag", "")) + ("●" if t.ours else "○"))))
		"defense": l2.append("Objective %d%%" % int(integrity))
		"mobile_defense":
			if upload > 0.0:
				l2.append("Upload %d%%" % int(upload / Ops.UPLOAD * 100.0))
	if bool(Ops.TYPES[String(job.type)].timed):
		l2.append("Rotation %s in %d s" % [Ops.rotation(rotations.size() + 1), int(Ops.ROTATION - _rot_t)])
	if approach == "netrun" and not jacked and _uplink:
		l2.append("Jack the uplink %d m" % int(Vector2(host.operator.position.x - _uplink.position.x, host.operator.position.z - _uplink.position.z).length()))
	if not plates.is_empty():
		l2.append("WARDED · plate %d / %d" % [plate_i + 1, plates.size()])
	elif phase_t > 0.0:
		l2.append("DAMAGE PHASE %d s" % int(phase_t))
	var live := champions.filter(func(c): return c.state != Enemies.State.DOWN)
	if not live.is_empty():
		l2.append("Champion: " + String(Ops.CHAMPIONS[String(live[0].target.get_meta("champion"))].counter))
	_line.text = " · ".join(parts) + ("\n" + " · ".join(l2) if not l2.is_empty() else "")

## the host's helpers, or their plain versions (arrival_view.gd has no quest loop)
func _gnd(p: Vector3) -> Vector3:
	if host.has_method("_on_ground"):
		return host._on_ground(p)
	return Vector3(p.x, float(host.region.ground(p.x, p.z)), p.z)

func _who(t: String) -> String:
	return host._who(t) if host.has_method("_who") else t

func _wp() -> Vector3:
	var w: Variant = host.get("waypoint")
	return w if w is Vector3 else Vector3.ZERO

func _toast(t: String) -> void:
	var c: Node = host.get("controls")
	if c and c.has_method("toast"):
		c.toast(t)

# --------------------------------------------------------------------------------------------- props (hologram markers)
func _world() -> Node3D:
	return host.region.world()

func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _tag(n: Node3D, text: String, c: Color, y: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = c
	l.outline_size = 8
	l.font_size = 64
	l.pixel_size = 0.008
	l.position.y = y
	l.no_depth_test = true
	n.add_child(l)

func _pillar(at: Vector3, c: Color, tag: String, h := 3.5) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.set_meta("tag", tag)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.35
	cm.height = h
	mi.mesh = cm
	mi.position.y = h * 0.5
	mi.material_override = _glow(c, 2.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Ops.TOWER_R - 0.15 if tag.length() == 1 else 2.3
	tm.outer_radius = tm.inner_radius + 0.15
	ring.mesh = tm
	ring.position.y = 0.06
	ring.material_override = _glow(c, 2.0)
	n.add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.0
	l.omni_range = 8.0
	l.position.y = 1.5
	n.add_child(l)
	_tag(n, tag, c, h + 0.6)
	_world().add_child(n)
	return n

func _plate(at: Vector3, k: int) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.0
	cm.bottom_radius = 2.2
	cm.height = 0.15
	mi.mesh = cm
	mi.position.y = 0.08
	mi.material_override = _glow(Color(0.5, 0.5, 0.6), 1.0)
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position.y = 1.0
	n.add_child(l)
	_tag(n, "PLATE %d" % k, Color(1, 1, 1), 1.6)
	_world().add_child(n)
	return n

func _box_prop(at: Vector3, s: Vector3, c: Color, tag: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.position.y = s.y * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.55)
	m.metallic = 0.6
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.8
	mi.material_override = m
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.6
	l.omni_range = 6.0
	l.position.y = s.y + 0.4
	n.add_child(l)
	_tag(n, tag, c, s.y + 0.7)
	_world().add_child(n)
	return n

func _tint(n: Node3D, c: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _glow(c, 2.2)
	for l in n.find_children("*", "OmniLight3D", true, false):
		(l as OmniLight3D).light_color = c

func _clear_props() -> void:
	for t in towers:
		if is_instance_valid(t.node):
			(t.node as Node3D).queue_free()
	towers.clear()
	for c in _capsules:
		if is_instance_valid(c.node):
			(c.node as Node3D).queue_free()
	_capsules.clear()
	_clear_plates()
	if _uplink and is_instance_valid(_uplink):
		_uplink.queue_free()
	_uplink = null
	if _side_node and is_instance_valid(_side_node):
		_side_node.queue_free()
	_side_node = null
	if _side_target:
		var gp: Node3D = host.get("gunplay") if host else null
		if gp:
			gp.targets.erase(_side_target)
		_side_target = null
	if card:
		card.queue_free()
		card = null
	_card_due = false
	var b := _the_boss() if host else null
	if b and b.rules:
		b.rules.warded = false
	phase_t = 0.0
