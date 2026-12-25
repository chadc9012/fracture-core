extends Node
## Skating, played (owner, Dec 5 list "skating"; the Open list's "a skatepark, tricks"): skate_game.gd's session at the
## Concrete Tide skatepark (sports_district.gd builds the park from skate_game.gd's own surface, so what you see is what
## you ride). This draws the skater — the district's Mixamo-rigged Meshy player on a skateboard, his stance, pushes,
## ollies, grabs, grinds, manuals and bails posed on the skeleton (action_layer.gd, full-body clips authored here) — the
## board itself (a prop: deck with kicktails, grip, trucks, wheels; it flips and shoves under him), a chase camera, and
## the HUD: score, the clock, the combo building (tricks and multiplier), the balance needle on a grind or a manual, the
## session's goals, PUSH / OLLIE / FLIP / GRAB buttons and a stick. Keyboard: W push, A/D turn (spin in the air,
## balance on a grind), S pull back (manual), Space ollie, J flip, K grab. sports_district.gd starts one with start()
## and gets `closed` back.

signal closed

const Skate := preload("res://scripts/sports/skate_game.gd")
const ActionLayer := preload("res://scripts/character/action_layer.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const BODY_GLB := "res://models/characters/arena-player-home.glb"
const DECK_H := 0.1            # the board's top over the ground

## the skater's poses (combat_clips.gd's parameters; the body stands side-on to the board, so the hips are turned and
## the head looks down the line of travel)
const POSES := {
	"ride": { "len": 2.0, "mask": "full", "loop": true, "fade": 0.18, "keys": [
		[0.0, { "drop": 0.1, "hy": 0, "lean": 8, "head_turn": 70, "head": -8, "rt": [8, 16], "lt": [-6, 16], "rk": 26, "lk": 22, "ra": [10, 0, 38], "la": [10, 0, 34], "re": 20, "le": 24 }],
		[0.5, { "drop": 0.12, "hy": 0, "lean": 9, "head_turn": 70, "head": -8, "rt": [9, 16], "lt": [-5, 16], "rk": 28, "lk": 24, "ra": [12, 0, 40], "la": [12, 0, 36], "re": 22, "le": 26 }],
		[1.0, { "drop": 0.1, "hy": 0, "lean": 8, "head_turn": 70, "head": -8, "rt": [8, 16], "lt": [-6, 16], "rk": 26, "lk": 22, "ra": [10, 0, 38], "la": [10, 0, 34], "re": 20, "le": 24 }]] },
	"push": { "len": 0.7, "mask": "full", "fade": 0.1, "keys": [
		[0.0, { "drop": 0.12, "lean": 14, "head_turn": 70, "rt": [8, 14], "lt": [-6, 14], "rk": 30, "lk": 24, "ra": [14, 0, 30], "la": [14, 0, 30], "re": 20, "le": 20 }],
		[0.45, { "drop": 0.2, "lean": 22, "head_turn": 70, "rt": [20, 10], "lt": [-38, 10], "rk": 48, "lk": 10, "ra": [30, 0, 30], "la": [-10, 0, 30], "re": 30, "le": 20 }],
		[1.0, { "drop": 0.12, "lean": 14, "head_turn": 70, "rt": [8, 14], "lt": [-6, 14], "rk": 30, "lk": 24, "ra": [14, 0, 30], "la": [14, 0, 30], "re": 20, "le": 20 }]] },
	"ollie": { "len": 0.5, "mask": "full", "hold": true, "fade": 0.06, "keys": [
		[0.0, { "drop": 0.3, "lean": 22, "head_turn": 70, "rt": [40, 14], "lt": [30, 14], "rk": 80, "lk": 70, "ra": [20, 0, 50], "la": [20, 0, 50], "re": 30, "le": 30 }],
		[0.3, { "drop": 0.05, "lean": 6, "head_turn": 70, "rt": [20, 14], "lt": [-4, 14], "rk": 40, "lk": 20, "ra": [40, 0, 60], "la": [30, 0, 60], "re": 20, "le": 20 }],
		[1.0, { "drop": 0.24, "lean": 14, "head_turn": 70, "rt": [58, 14], "lt": [52, 14], "rk": 100, "lk": 96, "ra": [30, 0, 55], "la": [30, 0, 55], "re": 30, "le": 30 }]] },
	"grab": { "len": 0.4, "mask": "full", "hold": true, "fade": 0.08, "keys": [
		[0.0, { "drop": 0.24, "lean": 20, "head_turn": 60, "rt": [58, 14], "lt": [52, 14], "rk": 100, "lk": 96, "ra": [30, 0, 55], "la": [30, 0, 55], "re": 30, "le": 30 }],
		[1.0, { "drop": 0.34, "lean": 38, "head_turn": 50, "head": 10, "rt": [70, 16], "lt": [66, 16], "rk": 118, "lk": 112, "ra": [80, 20, 10], "la": [20, 0, 70], "re": 10, "le": 30 }]] },
	"grind": { "len": 1.0, "mask": "full", "loop": true, "fade": 0.1, "keys": [
		[0.0, { "drop": 0.2, "lean": 12, "head_turn": 70, "rt": [30, 16], "lt": [16, 16], "rk": 56, "lk": 46, "ra": [10, 0, 75], "la": [10, 0, 70], "re": 10, "le": 12 }],
		[1.0, { "drop": 0.2, "lean": 12, "head_turn": 70, "rt": [30, 16], "lt": [16, 16], "rk": 56, "lk": 46, "ra": [10, 0, 75], "la": [10, 0, 70], "re": 10, "le": 12 }]] },
	"manual": { "len": 1.0, "mask": "full", "loop": true, "fade": 0.12, "keys": [
		[0.0, { "drop": 0.08, "lean": -12, "head_turn": 70, "rt": [2, 16], "lt": [14, 16], "rk": 20, "lk": 30, "ra": [40, 0, 60], "la": [30, 0, 70], "re": 10, "le": 10 }],
		[1.0, { "drop": 0.08, "lean": -12, "head_turn": 70, "rt": [2, 16], "lt": [14, 16], "rk": 20, "lk": 30, "ra": [40, 0, 60], "la": [30, 0, 70], "re": 10, "le": 10 }]] },
	"bail": { "len": 0.6, "mask": "full", "hold": true, "fade": 0.05, "keys": [
		[0.0, { "drop": 0.1, "lean": 10, "rt": [10, 10], "lt": [0, 10], "rk": 20, "lk": 20, "ra": [60, 0, 60], "la": [60, 0, 60], "re": 20, "le": 20 }],
		[1.0, { "drop": 0.72, "lean": 70, "side": 18, "rt": [80, 20], "lt": [40, 24], "rk": 70, "lk": 30, "ra": [130, 10, 40], "la": [120, 10, 50], "re": 30, "le": 20 }]] },
}

var game: Skate
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO
var rider: Node3D               # the skater: root at the board, turned with it
var body: Node3D
var layer: Node
var anim: AnimationPlayer
var board: Node3D               # the board (flips spin this)
var hud: Control
var _score: Label
var _clock: Label
var _combo: Label
var _call: Label
var _call_t := 0.0
var _goals: Label
var _bal_back: ColorRect
var _bal_needle: ColorRect
var _results: VBoxContainer
var _results_lbl: Label
var _stick_knob: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var held := { "push": false, "ollie": false, "flip": false, "grab": false }
## tests drive it: `scripted` with `input` in place of the keys / stick
var scripted := false
var input := {}
var _cam_pos := Vector3.ZERO
var _pose := ""
var _push_t := 0.0
var _roll_snd := 0.0

func start(w: Node3D, camera: Camera3D, at: Vector3, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = at
	game = Skate.new(seed)
	rider = Node3D.new()
	rider.name = "Skater"
	world.add_child(rider)
	board = _board()
	rider.add_child(board)
	if ResourceLoader.exists(BODY_GLB):
		body = (load(BODY_GLB) as PackedScene).instantiate() as Node3D
	else:
		body = Node3D.new()
	# side-on to the board: the body faces across it (the model looks down its own -z; the board runs along +x)
	body.rotation.y = 0.0
	body.position.y = DECK_H
	rider.add_child(body)
	var aps := body.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		anim = aps[0]
		var idle := ""
		for nm in anim.get_animation_list():
			if String(nm).to_lower().contains("idle"):
				idle = nm
		if idle != "":
			anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
			anim.play(idle)
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		layer = ActionLayer.new()
		layer.name = "ActionLayer"
		(sks[0] as Skeleton3D).add_child(layer)
	_set_pose("ride")
	_build_hud(parent_ui)
	_cam_pos = _world(game.pos, game.z) + Vector3(0, 3.5, 6.5)
	_sync(0.0)

func stop() -> void:
	for n: Node in [rider, hud]:
		if is_instance_valid(n):
			n.queue_free()
	game = null
	set_process(false)

func _world(p: Vector2, h: float) -> Vector3:
	return origin + Vector3(p.x, h, p.y)

# --------------------------------------------------------------------------------------------- the board (a prop)
static func _flat(c: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _board() -> Node3D:
	var b := Node3D.new()
	b.name = "Board"
	var deck_mat := _flat(Color(0.75, 0.32, 0.12), 0.6)     # maple ply, a stained bottom
	var grip := _flat(Color(0.05, 0.05, 0.05), 0.95)
	var metal := _flat(Color(0.72, 0.73, 0.75), 0.35, 0.9)
	var urethane := _flat(Color(0.95, 0.93, 0.85), 0.5)
	var add := func(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		b.add_child(mi)
		return mi
	# the deck along x: the flat middle and the two kicktails turned up, grip on top
	add.call(Vector3(0.56, 0.014, 0.205), Vector3(0, DECK_H - 0.007, 0), deck_mat)
	add.call(Vector3(0.56, 0.003, 0.2), Vector3(0, DECK_H + 0.002, 0), grip)
	for sx in [-1.0, 1.0]:
		add.call(Vector3(0.16, 0.014, 0.2), Vector3(sx * 0.35, DECK_H + 0.02, 0), deck_mat, Vector3(0, 0, sx * 0.3))
		add.call(Vector3(0.16, 0.003, 0.195), Vector3(sx * 0.35, DECK_H + 0.029, 0), grip, Vector3(0, 0, sx * 0.3))
		# a truck: baseplate, hanger, axle; two wheels on it
		add.call(Vector3(0.06, 0.02, 0.06), Vector3(sx * 0.2, DECK_H - 0.024, 0), metal)
		add.call(Vector3(0.04, 0.025, 0.17), Vector3(sx * 0.2, DECK_H - 0.05, 0), metal)
		for sz in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.027
			cm.bottom_radius = 0.027
			cm.height = 0.032
			cm.radial_segments = 14
			w.mesh = cm
			w.material_override = urethane
			w.rotation.x = PI * 0.5
			w.position = Vector3(sx * 0.2, 0.027, sz * 0.1)
			b.add_child(w)
	return b

# --------------------------------------------------------------------------------------------- the HUD
func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_hud(parent_ui: Control) -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ui.add_child(hud)
	_score = _label("", 34, Color.WHITE)
	_score.position = Vector2(20, 12)
	hud.add_child(_score)
	_clock = _label("", 28, Color(1.0, 0.85, 0.3))
	_clock.position = Vector2(20, 56)
	hud.add_child(_clock)
	_combo = _label("", 26, Color(0.4, 1.0, 1.0))
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_combo.position += Vector2(-420, -190)
	_combo.size = Vector2(840, 80)
	hud.add_child(_combo)
	_call = _label("", 52, Color(1.0, 0.85, 0.2))
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.position += Vector2(-450, -170)
	_call.size.x = 900
	hud.add_child(_call)
	_goals = _label("", 18, Color(0.9, 0.95, 1.0))
	_goals.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_goals.position += Vector2(-380, 14)
	_goals.size.x = 360
	hud.add_child(_goals)
	_bal_back = ColorRect.new()
	_bal_back.color = Color(0, 0, 0, 0.55)
	_bal_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bal_back.position += Vector2(-160, 40)
	_bal_back.size = Vector2(320, 12)
	_bal_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bal_back.visible = false
	hud.add_child(_bal_back)
	var mid := ColorRect.new()
	mid.color = Color(0.3, 1.0, 0.5, 0.6)
	mid.position = Vector2(130, 0)
	mid.size = Vector2(60, 12)
	_bal_back.add_child(mid)
	_bal_needle = ColorRect.new()
	_bal_needle.color = Color(1.0, 0.85, 0.2)
	_bal_needle.size = Vector2(6, 24)
	_bal_needle.position = Vector2(157, -6)
	_bal_back.add_child(_bal_needle)
	var base := Panel.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	base.position += Vector2(40, -200)
	base.size = Vector2(140, 140)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(base)
	_stick_knob = Panel.new()
	_stick_knob.size = Vector2(52, 52)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(_stick_knob)
	for b in [["PUSH", "push", Vector2(-170, -110)], ["OLLIE", "ollie", Vector2(-300, -110)], ["FLIP", "flip", Vector2(-170, -210)], ["GRAB", "grab", Vector2(-300, -210)]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(110, 80)
		btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position += b[2]
		var key: String = b[1]
		btn.button_down.connect(func(): held[key] = true)
		btn.button_up.connect(func(): held[key] = false)
		hud.add_child(btn)
	var quit := Button.new()
	quit.text = "END SESSION"
	quit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quit.position += Vector2(-160, 200)
	quit.pressed.connect(func(): closed.emit())
	hud.add_child(quit)
	_results = VBoxContainer.new()
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.position += Vector2(-170, -80)
	_results.add_theme_constant_override("separation", 10)
	_results.visible = false
	hud.add_child(_results)
	_results_lbl = _label("", 24, Color.WHITE)
	_results.add_child(_results_lbl)
	var again := Button.new()
	again.text = "SKATE AGAIN"
	again.custom_minimum_size = Vector2(300, 56)
	again.pressed.connect(_again)
	_results.add_child(again)
	var leave := Button.new()
	leave.text = "LEAVE THE PARK"
	leave.custom_minimum_size = Vector2(300, 56)
	leave.pressed.connect(func(): closed.emit())
	_results.add_child(leave)

func _input(e: InputEvent) -> void:
	if hud == null:
		return
	var vp := hud.get_viewport_rect().size
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and t.position.x < vp.x * 0.4 and _stick_id < 0:
			_stick_id = t.index
			_stick_origin = t.position
		elif not t.pressed and t.index == _stick_id:
			_stick_id = -1
			stick = Vector2.ZERO
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _stick_id:
			stick = ((d.position - _stick_origin) / 70.0).limit_length(1.0)

func _keys() -> Dictionary:
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		mv.y += 0.85
	return { "move": mv,
		"push": Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP),
		"ollie": Input.is_physical_key_pressed(KEY_SPACE),
		"flip": Input.is_physical_key_pressed(KEY_J),
		"grab": Input.is_physical_key_pressed(KEY_K) }

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null:
		return
	dt = minf(dt, 0.05)
	var inp := input
	if not scripted:
		var k := _keys()
		var mv: Vector2 = stick if stick.length() > 0.1 else k.move
		inp = { "move": mv, "push": held.push or bool(k.push), "ollie": held.ollie or bool(k.ollie),
			"flip": held.flip or bool(k.flip), "grab": held.grab or bool(k.grab) }
	if bool(inp.get("push", false)) and game.state == "roll":
		_push_t = 0.7
	game.tick(dt, inp)
	_sync(dt)

func _set_pose(name: String) -> void:
	if name == _pose or layer == null:
		_pose = name
		return
	_pose = name
	if name in ["ride", "grind", "manual"]:
		layer.stop(0.1)
		layer.stance(name, POSES[name])
	else:
		layer.play(name, POSES[name])

func _sync(dt: float) -> void:
	var g := game
	var at := _world(g.pos, g.z)
	rider.position = at
	# the board's heading; on a slope its nose follows the ground (a quarter pipe stands it up the wall)
	var fwd := Vector2.from_angle(g.yaw)
	var f3 := Vector3(fwd.x, 0, fwd.y)
	var up := Vector3.UP
	if g.state in ["roll", "manual", "bail"]:
		var s: Vector2 = g.slope(g.pos)
		up = Vector3(-s.x, 1.0, -s.y).normalized()
		f3 = (f3 - up * f3.dot(up)).normalized()
	var side := up.cross(f3).normalized()
	rider.basis = Basis(f3, up, -side).orthonormalized()
	# the flips: the board rolls round its long axis (kickflip / heelflip), spins under the feet (shove-it), or both
	var b_rot := Vector3.ZERO
	if g.flip != "":
		var u := clampf(g.flip_t / Skate.FLIP_T, 0.0, 1.0)
		match g.flip:
			"up":
				b_rot.x = u * TAU
			"left":
				b_rot.x = -u * TAU
			"right":
				b_rot.y = u * PI
			"down":
				b_rot = Vector3(u * TAU, u * TAU, 0)
	if g.state == "manual":
		b_rot.z = 0.22
	board.rotation = b_rot
	board.position.y = 0.0
	# the body on it: crouched in the air, posed by what you're doing
	var want := "ride"
	match g.state:
		"air":
			want = "grab" if g.grab != "" else "ollie"
		"grind":
			want = "grind"
		"manual":
			want = "manual"
		"bail":
			want = "bail"
		_:
			if _push_t > 0.0:
				want = "push"
	_push_t -= dt
	_set_pose(want)
	_camera(dt)
	_events()
	if hud:
		_hud(dt)

## the chase camera: behind the line of travel and up; on a quarter pipe it stays out on the flat looking at the wall
func _camera(dt: float) -> void:
	var g := game
	var at := _world(g.pos, g.z)
	var dir: Vector2 = g.vel.normalized() if g.vel.length() > 0.5 else Vector2.from_angle(g.yaw)
	var back := Vector3(dir.x, 0, dir.y)
	var want := at - back * 6.5 + Vector3(0, 3.2, 0)
	# (out of the walls: never behind a quarter pipe's coping)
	var p: Vector2 = Vector2(want.x - origin.x, want.z - origin.z)
	p.y = clampf(p.y, -11.5, 11.5)
	want.x = origin.x + p.x
	want.z = origin.z + p.y
	want.y = maxf(want.y, g.height(p) + 1.8)
	_cam_pos = want if dt == 0.0 else _cam_pos.lerp(want, clampf(dt * 4.0, 0.0, 1.0))
	cam.position = _cam_pos
	cam.look_at(at + Vector3(0, 1.0, 0))

func _events() -> void:
	for e: Dictionary in game.events:
		match String(e.type):
			"pop":
				Sound.sfx("jump", -10.0, 0.1)
			"land":
				Sound.sfx("land", -8.0, 0.1)
			"grind":
				Sound.sfx("tyre_skid", -12.0, 0.1)
			"banked":
				_say("+%d" % int(e.pts))
				Sound.sfx("confirm", -10.0, 0.05)
			"bail":
				_say("BAIL!" if String(e.why) == "" else String(e.why))
				Sound.sfx("hurt", -8.0, 0.1)
			"over":
				_show_results()
				if not scripted:
					preload("res://scripts/progress/trophies.gd").note("skate_session", 1)
					if game.goals_done() == Skate.GOALS.size():
						preload("res://scripts/progress/trophies.gd").note("skate_all_goals")
	game.events.clear()

func _say(t: String) -> void:
	_call.text = t
	_call_t = 1.4

func _hud(dt: float) -> void:
	var g := game
	_score.text = "SCORE  %d" % g.score
	_clock.text = "%d:%02d" % [int(maxf(0.0, Skate.SESSION - g.clock)) / 60, int(maxf(0.0, Skate.SESSION - g.clock)) % 60]
	if g.combo.is_empty():
		_combo.text = ""
	else:
		var names: Array = g.combo.map(func(t): return String(t.name))
		_combo.text = "%s\n%d × %d" % [" + ".join(names.slice(maxi(0, names.size() - 6))), g.combo_pts, g.combo.size()]
	var balancing := g.state in ["grind", "manual"]
	_bal_back.visible = balancing
	if balancing:
		_bal_needle.position.x = 157.0 + clampf(g.balance, -1.0, 1.0) * 157.0
		_bal_back.rotation = -PI * 0.5 if g.state == "manual" else 0.0
	var lines: Array = []
	for gl: Array in g.goal_list():
		lines.append(("✓ " if gl[1] else "○ ") + String(gl[0]))
	_goals.text = "\n".join(lines)
	_call_t -= dt
	_call.visible = _call_t > 0.0
	var kn := stick if stick.length() > 0.05 else Vector2.ZERO
	_stick_knob.position = Vector2(44, 44) + kn * 44.0

func _show_results() -> void:
	_results_lbl.text = "SESSION OVER\nSCORE  %d\nBEST COMBO  %d\nGOALS  %d / %d" % [game.score, game.best_combo, game.goals_done(), Skate.GOALS.size()]
	_results.visible = true

func _again() -> void:
	var seed: int = game.rng.seed + 1
	game = Skate.new(seed)
	_results.visible = false
	_sync(0.0)
