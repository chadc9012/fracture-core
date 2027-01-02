extends RefCounted
## Fort Kessler OPS (owner, Nov 28: "Unique scenarios"): five scenarios on the OPS board by the gate, each a different
## way to play the base, each timed, each paid once more every time you clear it (Progression.grant, source "ops") and
## ticked on the board after the first clear (profile `fort_ops`):
##   bird      BIRD STRIKE      get onto the apron, steal a fighter and fly it out of the valley (1.6 km out, airborne)
##   convoy    CONVOY AMBUSH    three armed Humvees roll from the motor pool out of the gate: stop all three first
##   hold      HOLD THE TOWER   90 s at the control tower's foot at three stars; stray 10 s and the line breaks
##   ghost     GHOST RECON      photograph four sites inside the wire (3 s at each) with no star raised at all
##   breakout  TANK BREAKOUT    you start in the Goliath at four stars: drive it out of the gate and down the road
##   night     NIGHT RAID       after dark: charges on three targets (4 s each), they blow, then get out past the wire
##   halo      HALO DROP        out of a transport at 1,200 m: freefall, pull the chute (JUMP), land on the runway's mark,
##                              then plant a beacon at the tower's foot with the base awake
## Each clear but HOLD's keeps its best time on the profile (`fort_ops_best`, seconds) and the board shows it.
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
	{ "id": "night", "name": "NIGHT RAID", "brief": "After dark. Charges on the fuel bowser, the tower's radio mast and the motor pool. Then get out.", "time": 300.0, "pay": [1100, 550] },
	{ "id": "halo", "name": "HALO DROP", "brief": "Jump at 1,200 m. Land on the runway's mark and plant a beacon at the tower.", "time": 200.0, "pay": [950, 480] },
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
const NIGHT_SPOT_R := 16.0    # how far a sentry sees you in the dark (NIGHT RAID)
const PLANT_S := 4.0
const FUSE_S := 6.0
const EXFIL_PAD := 45.0       # metres past the wire's line that count as out
const HALO_FROM := Vector3(260.0, 1200.0, -560.0)
const HALO_MARK := Vector3(150.0, 0.0, -150.0)   # the white X on the runway (RUNWAY_X)
const HALO_MARK_R := 30.0     # on the mark
const HALO_MISS_R := 140.0    # further than this from it: the drop zone is missed
const FREEFALL_V := 55.0      # terminal, m/s down
const CHUTE_V := 6.0
const CHUTE_LOW := 40.0       # a chute pulled lower than this does not open in time
const BEACON_S := 4.0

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
var _charges: Array = []     # NIGHT RAID: { at, name, done, held }
var _fuse := -1.0            # NIGHT RAID: seconds to the blast once all three are set; 0 after it
var _blown := false
var fall := {}               # HALO DROP while in the air: { vy, chute, saved bounds/cam }; {} on the ground
var _canopy: Node3D
var _landed := false
var _beacon := 0.0
var _on_mark := false
var _started := 0.0          # the op's clock at the start (best times)
var last_best := false       # the last clear set a best time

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
	return active() and (op.id == "ghost" or (op.id == "night" and not _blown and v.stars == 0))

func falling() -> bool:
	return not fall.is_empty()

static func best(p: Dictionary, id: String) -> float:
	return float(Dictionary(p.get("fort_ops_best", {})).get(id, 0.0))

static func clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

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
	# seven ops outgrow a phone's height: they scroll
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(564, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for o in OPS:
		var b := Button.new()
		var bt := best(v.soldier, o.id)
		b.text = "%s%s  ·  %s  ·  %d Nex%s\n%s" % [o.name, "  ✓" if cleared(v.soldier, o.id) else "", clock(o.time), int(o.pay[0]),
			("  ·  BEST " + clock(bt)) if bt > 0.0 else "", o.brief]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(556, 74)
		b.add_theme_font_size_override("font_size", 19)
		var id: String = o.id
		b.pressed.connect(func(): close_board(); start(id))
		list.add_child(b)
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
	_started = t
	last_best = false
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
		"night":
			v.set_night(true)
			v.operator.position = v.SPAWN
			_fuse = -1.0
			_blown = false
			_charges = [
				{ "at": Vector3(30.0, 0, -52.0), "name": "the fuel bowser", "done": false, "held": 0.0 },
				{ "at": v.TOWER + Vector3(-4, 0, 13), "name": "the radio mast", "done": false, "held": 0.0 },
				{ "at": Vector3(v.GATE_X + 14.0, 0, 40.0), "name": "the motor pool", "done": false, "held": 0.0 },
			]
		"halo":
			_landed = false
			_beacon = 0.0
			_on_mark = false
			_paint_mark()
			_jump()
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
	if falling():
		_land(false)
	if how == "won":
		var res: Dictionary = Progression.grant(v.soldier, "ops", int(op.pay[0]), int(op.pay[1]), "Fort Kessler · " + name)
		var done: Array = Array(v.soldier.get("fort_ops", []))
		if id not in done:
			done.append(id)
		v.soldier["fort_ops"] = done
		# the best time (HOLD always runs its full 90 s, so it keeps none)
		var took := maxf(0.1, _started - t)
		var note_best := ""
		if id != "hold":
			var bests: Dictionary = Dictionary(v.soldier.get("fort_ops_best", {}))
			var was := float(bests.get(id, 0.0))
			if was <= 0.0 or took < was:
				bests[id] = snappedf(took, 0.1)
				v.soldier["fort_ops_best"] = bests
				last_best = true
				note_best = "  ·  NEW BEST " + clock(took)
			else:
				note_best = "  ·  %s (best %s)" % [clock(took), clock(was)]
		Gear.profile_save(v.soldier)
		v._banner_show("OP COMPLETE", Color(0.55, 0.95, 0.4))
		v.controls.toast("%s · +%d Nex  +%d XP" % [name, int(op.pay[0]), int(op.pay[1])] + note_best + ("  ·  " + " · ".join(res.get("lines", [])) if not Array(res.get("lines", [])).is_empty() else ""))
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
	_charges.clear()
	v.set_night(false)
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
		"night":
			_step_night(dt)
			if not active():
				return
		"halo":
			_step_halo(dt)
			if not active():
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
		"night":
			if _blown:
				line += "\nGet out past the wire"
			elif _fuse > 0.0:
				line += "\nCHARGES SET · %d" % int(ceilf(_fuse))
			else:
				var n := 0
				var next := ""
				for c in _charges:
					if c.done:
						n += 1
					elif next == "":
						next = c.name
				line += "\nCharges %d / 3  ·  next: %s%s" % [n, next, "  ·  A SENTRY IS LOOKING" if _spotted > 0.2 else ""]
		"halo":
			if falling():
				var agl: float = v.operator.position.y - v.terrain(v.operator.position.x, v.operator.position.z)
				var off := Vector2(v.operator.position.x - HALO_MARK.x, v.operator.position.z - HALO_MARK.z).length()
				line += "\n%d m  ·  %s  ·  mark %d m off" % [int(agl), "CHUTE OPEN" if fall.chute else ("JUMP: PULL THE CHUTE" if agl < 700.0 else "FREEFALL"), int(off)]
			else:
				line += "\nPlant the beacon at the tower" + ("  ·  %d%%" % int(100.0 * _beacon / BEACON_S) if _beacon > 0.0 else "")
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
			v.gunplay.bullet(n.position + Vector3(0, 2.4, 0), hit + Vector3(0, 1.0, 0), "LMG", n.position.y + 1.6)      # no bullet line (Jan 2)
			if hit.distance_to(me) < 1.6:
				v.enemies._hit_operator(4.0, n.position)
	if left == 0 and not _convoy.is_empty():
		end("won")

# ------------------------------------------------------------------------------------------------ NIGHT RAID

func _step_night(dt: float) -> void:
	var me: Vector3 = v.operator.position
	if not _blown and _fuse < 0.0:
		# a sentry close by in the dark with a line on you: the alarm (the raid goes on, loud)
		if v.stars == 0:
			var looked := false
			for e in v.enemies.enemies:
				if e.type != "soldier" or not e.target.alive():
					continue
				var p: Vector3 = e.mover.position
				if p.distance_to(me) < NIGHT_SPOT_R and v.enemies._clear(p + Vector3(0, 1.4, 0), me + Vector3(0, 1.2, 0)):
					var fwd := Vector3(-sin(e.mover.heading), 0, -cos(e.mover.heading))
					var to := Vector3(me.x - p.x, 0, me.z - p.z).normalized()
					if fwd.dot(to) > -0.3 or p.distance_to(me) < 5.0:
						looked = true
						break
			_spotted = _spotted + dt if looked else maxf(0.0, _spotted - dt * 0.5)
			if _spotted > SPOT_S:
				v._raise(2, "Saboteur inside the wire")
		var all := true
		for c in _charges:
			if c.done:
				continue
			all = false
			if me.distance_to(c.at) < PHOTO_R and not v.rides.driving():
				c.held = float(c.held) + dt
				if float(c.held) >= PLANT_S:
					c.done = true
					v.controls.toast("CHARGE SET · %s" % c.name)
					Sound.sfx("click", -4.0)
			else:
				c.held = 0.0
		if all:
			_fuse = FUSE_S
			v.controls.toast("ALL CHARGES SET · %d seconds" % int(FUSE_S))
	elif not _blown:
		_fuse -= dt
		if _fuse <= 0.0:
			_fuse = 0.0
			_blown = true
			for c in _charges:
				v.gunplay.ordnance.pop((c.at as Vector3) + Vector3(0, 1.5, 0), 9.0, 0.0)
			Sound.sfx("explosion", 0.0)
			v._raise(maxi(3, v.stars), "Sabotage · the base is on fire")
	else:
		var out: bool = not (v.WIRE as Rect2).grow(EXFIL_PAD).has_point(Vector2(me.x, me.z)) or me.z > v.ROAD_END - 15.0
		if out:
			end("won")

# ------------------------------------------------------------------------------------------------ HALO DROP

## out of the transport's ramp: the operator falls under this, not operator_player, until the boots touch
func _jump() -> void:
	var o: Node3D = v.operator
	fall = { "vy": 0.0, "chute": false, "bounds": o.bounds, "dist": o.cam_dist, "pivot": o.cam_pivot }
	o.bounds = Rect2(-3000, -3000, 6000, 6000)
	o.position = HALO_FROM
	o.velocity = Vector3.ZERO
	o.heading = atan2(HALO_FROM.x - HALO_MARK.x, HALO_FROM.z - HALO_MARK.z)   # facing the mark (-z basis)
	o.cam_yaw = o.heading
	o.cam_dist = 9.0
	o.cam_pivot = Vector3(0, 1.0, 0)
	v.gunplay.set_holstered(true)
	v.controls.set_armed(false)
	Sound.sfx("jet", -10.0)

## the white X painted on the runway (once)
var _mark: Node3D
func _paint_mark() -> void:
	if _mark:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.95, 0.92)
	_mark = Node3D.new()
	v.world.add_child(_mark)
	for a in [PI * 0.25, -PI * 0.25]:
		v._box(Vector3(26.0, 0.06, 3.0), HALO_MARK + Vector3(0, 0.05, 0), m, false, _mark, Vector3(0, a, 0))

func step_fall(dt: float) -> void:
	var o: Node3D = v.operator
	var mv: Vector2 = v.controls.move
	var look: Vector2 = v.controls.take_look()
	var ground: float = v.terrain(o.position.x, o.position.z)
	var agl := o.position.y - ground
	if v.controls.take_jump() and not fall.chute:
		if agl > CHUTE_LOW:
			fall.chute = true
			_canopy_show(true)
			# the camera stands back under the canopy so the wing and the ground both stay in the frame
			v.operator.cam_dist = 15.0
			v.operator.cam_pivot = Vector3(0, 3.5, 0)
			Sound.sfx("confirm", -6.0)
		else:
			v.controls.toast("TOO LOW")
	var vy: float = fall.vy
	var flat: float
	var turn: float
	if fall.chute:
		vy = move_toward(vy, -CHUTE_V, 40.0 * dt)
		flat = 11.0 + 5.0 * maxf(0.0, mv.y) - 6.0 * maxf(0.0, -mv.y)
		turn = 1.1
	else:
		vy = maxf(vy - 9.8 * dt, -FREEFALL_V)
		flat = 6.0 + 34.0 * maxf(0.0, mv.y)     # a track: lean forward and glide out across the sky
		turn = 1.6
	fall.vy = vy
	o.heading -= mv.x * turn * dt
	var fwd := Vector3(-sin(o.heading), 0, -cos(o.heading))
	o.position += fwd * flat * dt + Vector3(0, vy * dt, 0)
	o.velocity = fwd * flat + Vector3(0, vy, 0)
	if o.rig:
		o.rig.rotation.y = o.heading
		o.rig.rotation.x = lerpf(o.rig.rotation.x, 0.0 if fall.chute else -1.25, minf(1.0, 4.0 * dt))
	o.cam_yaw = lerp_angle(o.cam_yaw, o.heading, minf(1.0, 2.0 * dt)) - look.x * 0.0045
	o._place_camera(dt)
	if o.position.y <= ground:
		o.position.y = ground
		var soft: bool = fall.chute and absf(vy) < 10.0
		_land(soft)
		if not soft:
			v.enemies._hit_operator(v.enemies.hull_max * 4.0 + 9999.0, o.position)
			if active():
				end("failed", "No chute")
			return
		var off := Vector2(o.position.x - HALO_MARK.x, o.position.z - HALO_MARK.z).length()
		if off > HALO_MISS_R:
			end("failed", "Missed the drop zone")
			return
		_landed = true
		_on_mark = off < HALO_MARK_R
		v.controls.toast("DOWN %s · %d m from the mark · they saw the canopy" % ["ON THE MARK" if _on_mark else "", int(off)])
		v._raise(2, "Parachutist over the airfield")

func _land(_soft: bool) -> void:
	var o: Node3D = v.operator
	o.bounds = fall.get("bounds", o.bounds)
	o.cam_dist = float(fall.get("dist", o.cam_dist))
	o.cam_pivot = fall.get("pivot", o.cam_pivot)
	o.velocity = Vector3.ZERO
	if o.rig:
		o.rig.rotation.x = 0.0
	o.position.y = v.terrain(o.position.x, o.position.z)     # abandoned in the air: set down where it was
	_canopy_show(false)
	fall = {}
	v.gunplay.set_holstered(false)
	v.controls.set_armed(true)

const CHUTE_GLB := "res://models/military/parachute.glb"   # the Meshy canopy (olive ram-air, 9 cells, its lines)

func _canopy_show(on: bool) -> void:
	if on and _canopy == null:
		_canopy = Node3D.new()
		if ResourceLoader.exists(CHUTE_GLB):
			# the Meshy canopy: its riser at the harness on the shoulders, the span across the jumper, carried on the
			# rig so it turns with the heading
			var m: Node3D = (load(CHUTE_GLB) as PackedScene).instantiate()
			_canopy.add_child(m)
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				var bb: AABB = _rel(mi, m) * mi.get_aabb()
				box = bb if first else box.merge(bb)
				first = false
			# the riser: where the lowest vertices gather (the canopy leans, so not the box's middle)
			var foot := Vector3.ZERO
			var n := 0
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				var xf := _rel(mi, m)
				for si in mi.mesh.get_surface_count():
					var verts: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
					for vtx in verts:
						var w := xf * vtx
						if w.y < box.position.y + 0.25:
							foot += w
							n += 1
			foot = foot / float(n) if n > 0 else box.get_center()
			# the Meshy model's cell mouths face +z; a ram-air flies mouths first, so it turns to face the heading (-z)
			m.rotation.y = PI
			m.position = Vector3(foot.x, 1.45 - box.position.y, foot.z)
		else:
			_canopy.add_child(_canopy_simple())
		(v.operator.rig if v.operator.rig else v.operator).add_child(_canopy)
	if _canopy:
		_canopy.visible = on

## a mesh's transform relative to `root` (the model's own frame, before it is in the tree)
func _rel(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

## the stand-in before the Meshy canopy was in: a shallow olive arc on two lines
func _canopy_simple() -> Node3D:
	var root := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.36, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arc := SphereMesh.new()
	arc.radius = 3.6
	arc.height = 2.4
	arc.is_hemisphere = true
	var wing := MeshInstance3D.new()
	wing.mesh = arc
	wing.material_override = m
	wing.scale = Vector3(1.0, 0.45, 0.42)
	wing.position = Vector3(0, 6.2, 0)
	root.add_child(wing)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.1, 0.1, 0.1)
	for sx in [-1.0, 1.0]:
		var top := Vector3(sx * 3.2, 6.2, 0)
		var low := Vector3(sx * 0.3, 1.5, 0)
		var line := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.02
		cyl.bottom_radius = 0.02
		cyl.height = top.distance_to(low)
		line.mesh = cyl
		line.material_override = lm
		line.position = (top + low) * 0.5
		line.rotation.z = -atan2(top.x - low.x, top.y - low.y)
		root.add_child(line)
	return root

func _step_halo(dt: float) -> void:
	if falling() or not _landed:
		return
	var me: Vector3 = v.operator.position
	if me.distance_to(v.TOWER) < HOLD_R * 0.6 and not v.rides.driving():
		_beacon += dt
		if _beacon >= BEACON_S:
			end("won")
	else:
		_beacon = maxf(0.0, _beacon - dt * 0.5)
