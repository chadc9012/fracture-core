extends RefCounted
## Serving at Fort Kessler (owner, Nov 28: the army "inside Fort Kessler itself, with a uniform and squadmates"). For a
## soldier of the Frontier Defense Initiative (army.gd, the ARMY side missions) the base is a posting, not a target:
## the operator wears the garrison's uniform (outfits.gd "npc-army"), and the DUTY ROSTER at the barracks gives three
## duties, each with a fire team of two garrison soldiers who fall in on you (enemies.gd "soldier" on your team, walking
## to a spot beside you whenever no foe is in sight) and fight what you fight:
##   range    RANGE QUALIFICATION  pop-up targets on the range west of the hangars: put down 10 of 14 in time
##   patrol   PERIMETER PATROL     walk four checkpoints round the north wire with your team; raiders cut the fence
##                                 at the last one: put them all down
##   gate     GATE DEFENSE         three waves of raiders up the road at the gate, the garrison beside you
## Paid as army pay (Progression.grant source "army", more by rank) every clear; clears count on the profile
## (`army.duty` = {id: n}). A duty fails on WASTED or on the clock. The OPS board (fort_ops.gd) stays the outsider's
## scenarios; a duty and an op never run together.

const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Army := preload("res://scripts/military/army.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")

const DUTIES := [
	{ "id": "range", "name": "RANGE QUALIFICATION", "brief": "Pop-up targets on the range. Put down 10 of 14.", "time": 75.0, "pay": [450, 220] },
	{ "id": "patrol", "name": "PERIMETER PATROL", "brief": "Walk the north wire with your fire team. Report anything that moves.", "time": 360.0, "pay": [650, 320] },
	{ "id": "gate", "name": "GATE DEFENSE", "brief": "Raiders are coming up the road. Hold the gate with the garrison.", "time": 300.0, "pay": [850, 420] },
]
## the DUTY ROSTER: on the first barracks' front, inside the wire
const BOARD := Vector3(-142.0, 0, 228.0)
## the range: a firing line and fourteen pop-up spots downrange, west of the hangars
const FIRING_LINE := Vector3(-200.0, 0, -40.0)
const RANGE_N := 14
const RANGE_NEED := 10
const POP_UP_S := 2.6
const PATROL := [Vector3(-240.0, 0, 120.0), Vector3(-240.0, 0, -260.0), Vector3(-150.0, 0, -500.0), Vector3(60.0, 0, -500.0)]
const CHECK_R := 12.0
const WAVES := [4, 5, 6]
const SQUAD_SPOTS := [Vector3(-2.2, 0, 2.0), Vector3(2.2, 0, 2.0)]
## the fire team by name (owner, Nov 28): Teo Marsh from the ARMY side missions — a Corporal once R06 made him one —
## and Dana Kim; a name over each head, and their voiced barks (tools/duty_lines.py → data/dialogue/duty_lines.json)
const TEAM := [
	{ "who": "teo", "name": "TEO MARSH", "colour": Color(0.75, 1.0, 0.65) },
	{ "who": "kim", "name": "DANA KIM", "colour": Color(0.65, 0.9, 1.0) },
]
const BARKS := "res://data/dialogue/duty_lines.json"
static var _barks: Dictionary = {}

var v: Control               # fort_view.gd
var duty := {}               # the running duty's row of DUTIES, or {}
var t := 0.0
var result := ""
var why := ""
var squad: Array = []        # the fire team's Enemy rows
var _label: Label
var _board: PanelContainer
# range
var _pops: Array = []        # { node, target, up, shown }
var _popped := 0
var _hits := 0
var _pop_t := 0.0
# patrol
var _check := 0
var _breach := false
# raiders (patrol's breach, the gate's waves)
var _raiders: Array = []
var _wave := 0
var _wave_t := 0.0
var _rng := RandomNumberGenerator.new()
var _bark_t := 0.0
var _contact := false

func setup(view: Control) -> void:
	v = view
	_rng.seed = 6612
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-330, 250)
	_label.custom_minimum_size = Vector2(660, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	v.add_child(_label)

func active() -> bool:
	return not duty.is_empty()

static func row(id: String) -> Dictionary:
	for d in DUTIES:
		if String(d.id) == id:
			return d
	return {}

static func clears(p: Dictionary, id: String) -> int:
	var a: Variant = p.get("army", {})
	return int(((a as Dictionary).get("duty", {}) as Dictionary).get(id, 0)) if a is Dictionary else 0

## army pay grows with rank: +15% a rank
static func pay(p: Dictionary, d: Dictionary) -> Array:
	var k := 1.0 + 0.15 * float(Army.rank(p))
	return [int(round(float(d.pay[0]) * k)), int(round(float(d.pay[1]) * k))]

## the garrison's uniform on the operator (a civ body takes the outfit; anything else keeps its look)
func uniform() -> void:
	v.enemies.operator_is_ally = Army.enlisted(v.soldier)
	if Army.enlisted(v.soldier) and v.operator.rig and v.operator.rig.has_method("dress"):
		v.operator.rig.dress("npc-army")

# ------------------------------------------------------------------------------------------------ the roster
func open_board() -> void:
	if _board:
		_board.queue_free()
	# fits a phone held upright as well as a landscape screen
	var w := minf(600.0, v.size.x - 24.0) if v.size.x > 0.0 else 600.0
	_board = PanelContainer.new()
	_board.set_anchors_preset(Control.PRESET_CENTER)
	_board.position = Vector2(-w * 0.5, -230)
	_board.custom_minimum_size = Vector2(w, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.05, 0.94)
	sb.border_color = Color(0.55, 0.85, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	_board.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_board.add_child(col)
	var head := Label.new()
	head.text = "DUTY ROSTER · %s" % Army.title(v.soldier).to_upper()
	head.add_theme_font_size_override("font_size", 28)
	head.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	col.add_child(head)
	for d in DUTIES:
		var pp := pay(v.soldier, d)
		var n := clears(v.soldier, String(d.id))
		var b := Button.new()
		b.text = "%s%s  ·  %d:%02d  ·  %d Nex\n%s" % [d.name, ("  ×%d" % n) if n > 0 else "", int(d.time) / 60, int(d.time) % 60, int(pp[0]), d.brief]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(w - 36.0, 74)
		b.add_theme_font_size_override("font_size", 19)
		var id: String = d.id
		b.pressed.connect(func(): close_board(); start(id))
		col.add_child(b)
	var x := Button.new()
	x.text = "CLOSE"
	x.custom_minimum_size = Vector2(w - 36.0, 50)
	x.pressed.connect(close_board)
	col.add_child(x)
	v.add_child(_board)

func close_board() -> void:
	if _board:
		_board.queue_free()
		_board = null

func board_open() -> bool:
	return _board != null

# ------------------------------------------------------------------------------------------------ start, step, end
func start(id: String) -> void:
	if not Army.enlisted(v.soldier):
		v.controls.toast("The duty roster is for soldiers of the Frontier Defense Initiative")
		return
	if v.ops.active():
		v.ops.end("")
	if active():
		end("")
	duty = row(id)
	if duty.is_empty():
		return
	t = float(duty.time)
	result = ""
	why = ""
	_hits = 0
	_popped = 0
	_pop_t = 1.5
	_check = 0
	_breach = false
	_wave = 0
	_wave_t = 3.0
	match id:
		"range":
			v.operator.position = FIRING_LINE
			v.operator.heading = 0.0
			_build_range()
		"patrol":
			v.operator.position = PATROL[0] + Vector3(6, 0, 8)
		"gate":
			v.operator.position = Vector3(v.GATE_X + 4.0, 0, v.GATE_Z - 8.0)
			v.operator.heading = 0.0
	v.operator.velocity = Vector3.ZERO
	_fall_in()
	_contact = false
	v.controls.toast("%s · %s" % [duty.name, duty.brief])
	Sound.sfx("confirm", -6.0)
	bark("start_" + id, "teo")
	_draw()

func end(how: String, note := "") -> void:
	if not active():
		return
	result = how
	why = note
	var name: String = duty.name
	var id: String = duty.id
	if how == "won":
		var pp := pay(v.soldier, duty)
		var res: Dictionary = Progression.grant(v.soldier, "army", int(pp[0]), int(pp[1]), "Fort Kessler duty · " + name)
		var a: Dictionary = v.soldier.get("army", {})
		var dd: Dictionary = a.get("duty", {})
		dd[id] = int(dd.get(id, 0)) + 1
		a["duty"] = dd
		v.soldier["army"] = a
		Gear.profile_save(v.soldier)
		v._banner_show("DUTY COMPLETE", Color(0.55, 0.95, 0.4))
		var lines: Array = res.get("lines", [])
		v.controls.toast("%s · +%d Nex  +%d XP" % [name, int(pp[0]), int(pp[1])] + ("  ·  " + " · ".join(lines) if not lines.is_empty() else ""))
		Sound.sfx("capture", -4.0)
	elif how == "failed":
		v._banner_show("DUTY FAILED", Color(0.9, 0.2, 0.15))
		v.controls.toast("%s · %s" % [name, note])
	if how != "":
		bark("win" if how == "won" else "fail")
	_clear_range()
	for r in _raiders:
		if r.target.alive():
			r.target.take(1e6)
	_raiders.clear()
	_dismiss()
	duty = {}
	_label.visible = false

func on_wasted() -> void:
	if active():
		end("failed", "WASTED")

func step(dt: float) -> void:
	_bark_t = maxf(0.0, _bark_t - dt)
	# the garrison takes a soldier for one of its own — except while an OPS scenario runs (those are an outsider's)
	v.enemies.operator_is_ally = Army.enlisted(v.soldier) and not v.ops.active()
	_follow()
	if not active():
		return
	t -= dt
	if t <= 0.0:
		end("failed", "Out of time")
		return
	match String(duty.id):
		"range":
			_step_range(dt)
		"patrol":
			_step_patrol(dt)
		"gate":
			_step_gate(dt)
	if active():
		_draw()

func _draw() -> void:
	if not active():
		return
	var s := "%s  ·  %d:%02d" % [duty.name, int(t) / 60, int(t) % 60]
	match String(duty.id):
		"range":
			s += "\nHITS %d / %d  ·  %d LEFT" % [_hits, RANGE_NEED, RANGE_N - _popped]
		"patrol":
			s += ("\nCHECKPOINT %d / %d" % [_check + 1, PATROL.size()]) if not _breach else ("\nFENCE CUT · %d RAIDERS" % _alive_raiders())
		"gate":
			s += "\nWAVE %d / %d  ·  %d RAIDERS" % [mini(_wave, WAVES.size()), WAVES.size(), _alive_raiders()]
	_label.text = s
	_label.visible = true

## the duty's next place, for the view's waypoint beam (Vector3.INF when none)
func objective() -> Vector3:
	if not active():
		return Vector3.INF
	match String(duty.id):
		"range":
			return FIRING_LINE
		"patrol":
			return PATROL[_check] if not _breach else Vector3.INF
		"gate":
			return Vector3(v.GATE_X, 0, v.GATE_Z)
	return Vector3.INF

# ------------------------------------------------------------------------------------------------ the fire team
func _fall_in() -> void:
	_dismiss()
	for k in SQUAD_SPOTS.size():
		var at: Vector3 = v.operator.position + SQUAD_SPOTS[k] + Vector3(0, 0, 1.0)
		var e: RefCounted = v.enemies.spawn("soldier", at, [at], v.enemies.operator_team)
		e.stays_down = true
		e.set_meta("squad", true)     # fort_view.gd: a fire team member going down never raises the base
		e.set_meta("who", String(TEAM[k].who))
		var tag := Label3D.new()
		tag.text = "%s %s" % [rank_of(String(TEAM[k].who)), String(TEAM[k].name)]
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0007
		tag.font_size = 26
		tag.outline_size = 8
		tag.modulate = TEAM[k].colour
		tag.position = Vector3(0, 1.95, 0)
		tag.name = "Callsign"
		e.mover.add_child(tag)
		squad.append(e)

## Teo is a Corporal once the operator has made him one (R06: Captain); Kim stays a Private
func rank_of(who: String) -> String:
	return "CPL" if who == "teo" and Army.rank(v.soldier) >= 6 else "PVT"

## a voiced line from the fire team for `event` (one speaker, chosen in turn), with its words on the toast
func bark(event: String, who := "") -> void:
	if _barks.is_empty():
		var f := FileAccess.open(BARKS, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		if d is Dictionary:
			for l in d.lines:
				var k := "%s:%s" % [l.who, l.event]
				if not _barks.has(k):
					_barks[k] = []
				_barks[k].append(l)
	var alive: Array = []
	for e in squad:
		if e.target.alive():
			alive.append(String(e.get_meta("who", "")))
	if alive.is_empty():
		return
	if who == "" or not alive.has(who):
		who = alive[_rng.randi() % alive.size()]
	var opts: Array = _barks.get("%s:%s" % [who, event], [])
	if opts.is_empty():
		return
	var l: Dictionary = opts[_rng.randi() % opts.size()]
	Sound.voice(String(l.id))
	var nm := "TEO" if who == "teo" else "KIM"
	v.controls.toast("%s · %s" % [nm, String(l.text)])
	_bark_t = 6.0

func _dismiss() -> void:
	for e in squad:
		if e.target.alive():
			e.target.take(1e6)
			if is_instance_valid(e.mover):
				e.mover.visible = false
	squad.clear()

## the fire team keeps a spot either side of you, a step behind, whenever it has nobody to shoot
func _follow() -> void:
	if squad.is_empty():
		return
	var fwd := Vector3(-sin(v.operator.heading), 0, -cos(v.operator.heading))
	var right := Vector3(-fwd.z, 0, fwd.x)
	for k in squad.size():
		var e: RefCounted = squad[k]
		if not e.target.alive():
			continue
		var spot: Vector3 = v.operator.position - fwd * 2.5 + right * (2.2 if k == 0 else -2.2)
		if e.state == Enemies.State.PATROL or e.state == Enemies.State.ALERT:
			e.goal = spot if e.mover.position.distance_to(spot) > 1.8 else null
			e.beat.clear()
			e.beat.append(spot)
			e.beat_i = 0

# ------------------------------------------------------------------------------------------------ range
func _build_range() -> void:
	_clear_range()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.72, 0.45)
	for k in RANGE_N:
		var lane := k % 7
		var at := FIRING_LINE + Vector3(-27.0 + lane * 9.0, 0, -28.0 - float(k / 7) * 22.0 - _rng.randf() * 6.0)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.8, 1.7, 0.08)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = at + Vector3(0, 0.85, 0)
		mi.visible = false
		v.world.add_child(mi)
		var tg := Gunplay.Target.new(AABB(at + Vector3(-0.4, -10.0, -0.1), Vector3(0.8, 0.1, 0.2)), 40.0, mi)
		v.gunplay.targets.append(tg)
		_pops.append({ "node": mi, "target": tg, "at": at, "up": 0.0, "shown": false, "done": false })

func _clear_range() -> void:
	for p in _pops:
		if is_instance_valid(p.node):
			(p.node as Node3D).queue_free()
		v.gunplay.targets.erase(p.target)
	_pops.clear()

## a target pops up (its box raised into the line of fire) for POP_UP_S seconds; a hit drops it and counts
func _step_range(dt: float) -> void:
	_pop_t -= dt
	if _pop_t <= 0.0 and _popped < RANGE_N:
		var p: Dictionary = _pops[_popped]
		p.shown = true
		p.up = POP_UP_S
		(p.node as Node3D).visible = true
		p.target.box = AABB(p.at + Vector3(-0.4, 0, -0.1), Vector3(0.8, 1.7, 0.2))
		p.target.hp = p.target.max_hp
		p.target.down = 1e9      # gunplay stands a downed target back up when this runs out: a range target stays down
		_popped += 1
		_pop_t = POP_UP_S + 0.6
		Sound.sfx_at("click", p.at, v.operator.position, -4.0)
	for p in _pops:
		if not p.shown or p.done:
			continue
		if not p.target.alive():
			_hits += 1
			_drop(p)
			Sound.sfx("hit", -6.0)
			continue
		p.up -= dt
		if p.up <= 0.0:
			_drop(p)
	if _hits >= RANGE_NEED:
		end("won")
		return
	var showing := _pops.any(func(p: Dictionary) -> bool: return p.shown and not p.done)
	if _popped >= RANGE_N and not showing:
		end("failed", "%d of %d · not qualified" % [_hits, RANGE_NEED])

func _drop(p: Dictionary) -> void:
	p.done = true
	(p.node as Node3D).visible = false
	p.target.box = AABB(p.at + Vector3(-0.4, -10.0, -0.1), Vector3(0.8, 0.1, 0.2))
	p.target.down = 1e9

## the range's hits for a test: each target that is up now
func range_up() -> Array:
	var out: Array = []
	for p in _pops:
		if p.shown and not p.done:
			out.append(p.target)
	return out

# ------------------------------------------------------------------------------------------------ patrol and raiders
func _step_patrol(_dt: float) -> void:
	if not _breach:
		var c: Vector3 = PATROL[_check]
		if Vector2(v.operator.position.x - c.x, v.operator.position.z - c.z).length() < CHECK_R:
			_check += 1
			Sound.sfx("confirm", -8.0)
			if _check < PATROL.size() and _bark_t <= 0.0:
				bark("checkpoint")
			if _check >= PATROL.size():
				_breach = true
				_check = PATROL.size() - 1
				v.controls.toast("RADIO · Fence cut on the north wire! Raiders inside! Put them down!")
				Sound.sfx("siren", -8.0)
				_spawn_raiders(6, PATROL[3] + Vector3(0, 0, -34.0), PATROL[3])
			else:
				v.controls.toast("Checkpoint clear · on to the next")
		return
	if _alive_raiders() == 0:
		end("won")

func _step_gate(dt: float) -> void:
	if _alive_raiders() == 0:
		if _wave >= WAVES.size():
			end("won")
			return
		_wave_t -= dt
		if _wave_t <= 0.0:
			var n: int = WAVES[_wave]
			_wave += 1
			_wave_t = 6.0
			v.controls.toast("Wave %d · %d raiders up the road" % [_wave, n])
			Sound.sfx("siren", -10.0)
			_spawn_raiders(n, Vector3(v.GATE_X, 0, v.ROAD_END - 10.0), Vector3(v.GATE_X, 0, v.GATE_Z))

func _spawn_raiders(n: int, at: Vector3, toward: Vector3) -> void:
	bark("contact", "kim" if _contact else "teo")
	_contact = true
	for k in n:
		var p := at + Vector3(_rng.randf_range(-12.0, 12.0), 0, _rng.randf_range(-6.0, 6.0))
		var e: RefCounted = v.enemies.spawn("raider", p, [toward], 0)
		e.stays_down = true
		e.state = Enemies.State.ENGAGE
		e.goal = toward
		_raiders.append(e)

func _alive_raiders() -> int:
	var n := 0
	for r in _raiders:
		if r.target.alive():
			n += 1
	return n
