extends RefCounted
## Fort Kessler OPS (owner, Nov 28: "Unique scenarios"): five scenarios on the OPS board by the gate, each a different
## way to play the base, each timed, each paid once more every time you clear it (Progression.grant, source "ops") and
## ticked on the board after the first clear (profile `fort_ops`):
##   bird      BIRD STRIKE      get onto the apron, steal a fighter and fly it out of the valley (1.6 km out, airborne)
##   convoy    CONVOY AMBUSH    three armed Humvees roll from the motor pool out of the gate: stop all three first
##   hold      HOLD THE TOWER   90 s at the control tower's foot at three stars; stray 10 s and the line breaks
##   ghost     GHOST RECON      photograph four sites inside the wire (3 s at each) with no star raised at all
##   breakout  TANK BREAKOUT    you start in the Goliath at four stars: drive it out of the gate and down the road
## A scenario fails on WASTED, on the clock, or on its own terms; the board starts any of them again. The view keeps
## the base's own rules (stars, reinforcements, jets) and asks this for the few things a scenario changes:
## `stealth()` (no trespass timer: only being seen counts), `pinned()` (the stars cannot be lost) and `targets()`
## (the convoy for the Humvee minigun).

const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const OPS := [
	{ "id": "bird", "name": "BIRD STRIKE", "brief": "Steal a fighter off the apron and fly it out of the valley.", "time": 240.0, "pay": [900, 450] },
	{ "id": "convoy", "name": "CONVOY AMBUSH", "brief": "Three armed Humvees leave the motor pool for the gate. Stop all three.", "time": 150.0, "pay": [800, 400] },
	{ "id": "hold", "name": "HOLD THE TOWER", "brief": "Hold the control tower's foot for 90 seconds at three stars.", "time": 90.0, "pay": [700, 350] },
	{ "id": "ghost", "name": "GHOST RECON", "brief": "Photograph four sites inside the wire. Raise no star.", "time": 420.0, "pay": [1000, 500] },
	{ "id": "breakout", "name": "TANK BREAKOUT", "brief": "Four stars, one Goliath. Drive it out of the gate and down the road.", "time": 180.0, "pay": [850, 420] },
]
const BIRD_OUT := 1600.0
const HOLD_R := 26.0
const HOLD_STRAY := 10.0
const PHOTO_R := 5.0
const PHOTO_S := 3.0
const SPOT_R := 30.0          # a calm soldier this close with a clear line sees you (GHOST RECON)
const SPOT_S := 1.2
const CONVOY_SPEED := 8.0
const CONVOY_HP := 520.0
const CONVOY_GUN_R := 70.0

var v: Control               # fort_view.gd
var op := {}                 # the running scenario's row of OPS, or {}
var t := 0.0                 # seconds left
var result := ""             # "", "won", "failed"
var why := ""
var _label: Label
var _board: PanelContainer
var _stray := 0.0
var _sites: Array = []       # GHOST RECON: { at, name, done, held }
var _spotted := 0.0
var _convoy: Array = []      # CONVOY AMBUSH: { node, target, path, i, dead, gun_t }
var _convoy_go := 0.0

func setup(view: Control) -> void:
	v = view
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-330, 110)
	_label.custom_minimum_size = Vector2(660, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	v.add_child(_label)

func active() -> bool:
	return not op.is_empty()

func stealth() -> bool:
	return active() and op.id == "ghost"

func pinned() -> bool:
	return active() and op.id in ["hold", "breakout"]

## the convoy, for weapons that pick their own targets (the Humvee minigun): [{ "pos": Vector3, "target": Target }]
func targets() -> Array:
	var out: Array = []
	for c in _convoy:
		if not c.dead:
			out.append({ "pos": (c.node as Node3D).position, "target": c.target })
	return out

static func row(id: String) -> Dictionary:
	for o in OPS:
		if o.id == id:
			return o
	return {}

static func cleared(p: Dictionary, id: String) -> bool:
	return id in Array(p.get("fort_ops", []))

# ------------------------------------------------------------------------------------------------ the board

func open_board() -> void:
	if _board:
		_board.queue_free()
	_board = PanelContainer.new()
	_board.set_anchors_preset(Control.PRESET_CENTER)
	_board.position = Vector2(-300, -250)
	_board.custom_minimum_size = Vector2(600, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.05, 0.94)
	sb.border_color = Color(0.85, 0.7, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_board.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_board.add_child(col)
	var head := Label.new()
	head.text = "FORT KESSLER · OPS"
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	col.add_child(head)
	for o in OPS:
		var b := Button.new()
		b.text = "%s%s  ·  %d:%02d  ·  %d Nex\n%s" % [o.name, "  ✓" if cleared(v.soldier, o.id) else "", int(o.time) / 60, int(o.time) % 60, int(o.pay[0]), o.brief]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(560, 74)
		b.add_theme_font_size_override("font_size", 19)
		var id: String = o.id
		b.pressed.connect(func(): close_board(); start(id))
		col.add_child(b)
	var x := Button.new()
	x.text = "CLOSE"
	x.custom_minimum_size = Vector2(560, 50)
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
	if active():
		end("")
	op = row(id)
	if op.is_empty():
		return
	t = float(op.time)
	result = ""
	why = ""
	_stray = 0.0
	_spotted = 0.0
	v._reset_base()
	match id:
		"bird":
			v.operator.position = Vector3(-10.0, 0, 120.0)     # through a cut in the wire by the tower
		"convoy":
			v.operator.position = Vector3(v.GATE_X - 30.0, 0, v.GATE_Z + 40.0)
			v.operator.heading = PI
			_spawn_convoy()
			v._raise(2, "CONVOY AMBUSH · the convoy rolls in 6 s")
		"hold":
			v.operator.position = v.TOWER + Vector3(10, 0, 12)
			v._raise(3, "HOLD THE TOWER · they are coming")
		"ghost":
			v.operator.position = v.SPAWN
			_sites = [
				{ "at": Vector3(v.HANGAR_X + 34.0, 0, v.HANGAR_Z[1]), "name": "Hangar 2", "done": false, "held": 0.0 },
				{ "at": v.TOWER + Vector3(4, 0, 13), "name": "the tower", "done": false, "held": 0.0 },
				{ "at": Vector3(v.GATE_X + 10.0, 0, 52.0), "name": "the motor pool", "done": false, "held": 0.0 },
				{ "at": Vector3(v.RUNWAY_X, 0, v.RUNWAY.x + 30.0), "name": "the runway's end", "done": false, "held": 0.0 },
			]
		"breakout":
			var tk: Node3D = null
			for c in v.rides.parked:
				if String(c.get_meta("vehicle", "")) == "goliath-tank":
					tk = c
					break
			if tk:
				v.operator.position = tk.position + Vector3(3, 0, 0)
				v._enter_ride(tk)
			v._raise(4, "TANK BREAKOUT · get it out of the gate")
	v.operator.velocity = Vector3.ZERO
	v.controls.toast("%s · %s" % [op.name, op.brief])
	Sound.sfx("siren" if id != "ghost" else "confirm", -8.0)
	_draw()

## `won`: "won" or "failed" or "" (abandoned)
func end(how: String, note := "") -> void:
	if not active():
		return
	result = how
	why = note
	var name: String = op.name
	var id: String = op.id
	if how == "won":
		var res: Dictionary = Progression.grant(v.soldier, "ops", int(op.pay[0]), int(op.pay[1]), "Fort Kessler · " + name)
		var done: Array = Array(v.soldier.get("fort_ops", []))
		if id not in done:
			done.append(id)
		v.soldier["fort_ops"] = done
		Gear.profile_save(v.soldier)
		v._banner_show("OP COMPLETE", Color(0.55, 0.95, 0.4))
		v.controls.toast("%s · +%d Nex  +%d XP" % [name, int(op.pay[0]), int(op.pay[1])] + ("  ·  " + " · ".join(res.get("lines", [])) if not Array(res.get("lines", [])).is_empty() else ""))
		Sound.sfx("capture", -4.0)
	elif how == "failed":
		v._banner_show("OP FAILED", Color(0.9, 0.2, 0.15))
		v.controls.toast("%s · %s" % [name, note])
	v._warn = 0.0     # the gate's warning starts over: a clear inside the wire gets the full time to walk out
	for c in _convoy:
		if is_instance_valid(c.node):
			(c.node as Node3D).queue_free()
		v.gunplay.targets.erase(c.target)
	_convoy.clear()
	_sites.clear()
	op = {}
	_label.visible = false

func step(dt: float) -> void:
	if not active():
		return
	t -= dt
	if t <= 0.0:
		if op.id == "hold":
			end("won")
		else:
			end("failed", "Out of time")
		return
	match String(op.id):
		"bird":
			var me: Vector3 = v.operator.position
			if v.air.airborne() and Vector2(me.x, me.z).length() > BIRD_OUT:
				end("won")
				return
		"convoy":
			_step_convoy(dt)
			if not active():
				return
		"hold":
			if v.operator.position.distance_to(v.TOWER) > HOLD_R:
				_stray += dt
				if _stray > HOLD_STRAY:
					end("failed", "You left the tower")
					return
			else:
				_stray = maxf(0.0, _stray - dt)
		"ghost":
			if v.stars > 0:
				end("failed", "Spotted")
				return
			_step_ghost(dt)
			if not active():
				return
		"breakout":
			if v.rides.driving() and v.operator.position.z > v.ROAD_END - 15.0:
				end("won")
				return
	_draw()

func on_wasted() -> void:
	if active():
		end("failed", "WASTED")

func _draw() -> void:
	if not active():
		_label.visible = false
		return
	var line := "%s  ·  %d:%02d" % [op.name, int(ceilf(t)) / 60, int(ceilf(t)) % 60]
	match String(op.id):
		"bird":
			line += "\n" + ("Out past the ranges: %d m to go" % int(maxf(0.0, BIRD_OUT - Vector2(v.operator.position.x, v.operator.position.z).length())) if v.air.airborne() else "Get to the apron. Take a jet.")
		"convoy":
			var left := 0
			for c in _convoy:
				left += 0 if c.dead else 1
			line += "\nConvoy: %d of 3 still rolling" % left
		"hold":
			line += "\nHold the tower" + ("  ·  BACK TO THE TOWER %d" % int(ceilf(HOLD_STRAY - _stray)) if _stray > 0.0 else "")
		"ghost":
			var n := 0
			var next := ""
			for s in _sites:
				if s.done:
					n += 1
				elif next == "":
					next = s.name
			line += "\nPhotos %d / 4  ·  next: %s%s" % [n, next, "  ·  SOMEONE IS LOOKING" if _spotted > 0.2 else ""]
		"breakout":
			line += "\nOut of the gate and down the road"
	_label.text = line
	_label.visible = true

# ------------------------------------------------------------------------------------------------ GHOST RECON

func _step_ghost(dt: float) -> void:
	var me: Vector3 = v.operator.position
	# a calm soldier close by with a clear line: a moment's look and the alarm goes up
	var looked := false
	for e in v.enemies.enemies:
		if e.type != "soldier" or not e.target.alive():
			continue
		var p: Vector3 = e.mover.position
		if p.distance_to(me) < SPOT_R and v.enemies._clear(p + Vector3(0, 1.4, 0), me + Vector3(0, 1.2, 0)):
			# they see what is in front of them (a 120° cone)
			var fwd := Vector3(-sin(e.mover.heading), 0, -cos(e.mover.heading))
			var to := Vector3(me.x - p.x, 0, me.z - p.z).normalized()
			if fwd.dot(to) > -0.5 or p.distance_to(me) < 6.0:
				looked = true
				break
	_spotted = _spotted + dt if looked else maxf(0.0, _spotted - dt * 0.5)
	if _spotted > SPOT_S:
		v._raise(2, "Intruder spotted")
		return
	var all := true
	for s in _sites:
		if s.done:
			continue
		all = false
		if me.distance_to(s.at) < PHOTO_R:
			s.held = float(s.held) + dt
			if float(s.held) >= PHOTO_S:
				s.done = true
				v.controls.toast("PHOTO · %s" % s.name)
				Sound.sfx("click", -4.0)
		else:
			s.held = 0.0
	if all:
		end("won")

# ------------------------------------------------------------------------------------------------ CONVOY AMBUSH

func _spawn_convoy() -> void:
	_convoy_go = 6.0
	var path := [Vector3(v.GATE_X + 12.0, 0, 60.0), Vector3(v.GATE_X + 4.0, 0, 200.0), Vector3(v.GATE_X, 0, v.GATE_Z), Vector3(v.GATE_X, 0, v.ROAD_END + 60.0)]
	for k in 3:
		var at: Vector3 = path[0] - Vector3(0, 0, 16.0 * k)
		var n: Node3D = v.rides.add_spec(v.world, "humvee.glb", "offroad-truck", 4.9, at, PI)
		if n == null:
			n = v.rides.add_spec(v.world, "offroad-truck.glb", "offroad-truck", 5.2, at, PI)
		if n == null:
			continue
		v.rides.parked.erase(n)
		var tg := Gunplay.Target.new(_box_of(n), CONVOY_HP, n)
		tg.set_meta("blood", Color(1.0, 0.7, 0.3))
		v.gunplay.targets.append(tg)
		_convoy.append({ "node": n, "target": tg, "path": path, "i": 1, "dead": false, "gun_t": 1.0 + k * 0.3 })

func _box_of(n: Node3D) -> AABB:
	return AABB(n.position + Vector3(-2.2, 0, -2.2), Vector3(4.4, 2.4, 4.4))

func _step_convoy(dt: float) -> void:
	_convoy_go -= dt
	var left := 0
	for c in _convoy:
		var n: Node3D = c.node
		var tg = c.target
		if c.dead:
			continue
		if not tg.alive():
			c.dead = true
			tg.down = 1e9
			v.gunplay.ordnance.pop(n.position + Vector3(0, 1.2, 0), 5.0, 0.0)
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.08, 0.08, 0.08)
				(mi as MeshInstance3D).material_override = m
			v.controls.toast("CONVOY · a Humvee is down")
			continue
		left += 1
		if _convoy_go <= 0.0 and int(c.i) < (c.path as Array).size():
			var goal: Vector3 = c.path[c.i]
			var to := goal - n.position
			to.y = 0.0
			if to.length() < 2.0:
				c.i = int(c.i) + 1
			else:
				var step := to.normalized() * minf(CONVOY_SPEED * dt, to.length())
				n.position += step
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, 4.0 * dt))
		tg.box = _box_of(n)
		if n.position.z > v.ROAD_END + 30.0:
			end("failed", "The convoy got away")
			return
		# the roof gunner: bursts at you inside its range
		var me: Vector3 = v.operator.position
		c.gun_t = float(c.gun_t) - dt
		if float(c.gun_t) <= 0.0 and n.position.distance_to(me) < CONVOY_GUN_R and v.enemies.down <= 0.0:
			c.gun_t = 0.22
			var hit := me + Vector3(randf_range(-2.5, 2.5), 0.1, randf_range(-2.5, 2.5))
			v.gunplay.tracer(n.position + Vector3(0, 2.4, 0), hit + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.3))
			if hit.distance_to(me) < 1.6:
				v.enemies._hit_operator(4.0, n.position)
	if left == 0 and not _convoy.is_empty():
		end("won")
