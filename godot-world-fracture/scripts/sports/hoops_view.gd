extends Node
## 3v3 pickup basketball, played (owner, Dec 2: "Playable pickup basketball"): hoops_game.gd's half-court drawn on one of
## the sports district's courts with the Meshy players (home #7 white/cyan: you and your two; away #23 orange), a ball,
## a broadcast camera from the sideline, and the HUD — the score to 21, NBA 2K's shot meter, the call-outs, a stick on the
## left and SHOOT / PASS / CROSS / TURBO on the right (keyboard: WASD or arrows, J or Space shoot, K pass, L cross, Shift
## turbo). sports_district.gd starts one with start() and gets `closed` back.

signal closed

const Hoops := preload("res://scripts/sports/hoops_game.gd")
const HOME_GLB := "res://models/characters/arena-player-home.glb"
const AWAY_GLB := "res://models/characters/arena-player-away.glb"
const HOME_COL := Color(0.1, 0.85, 1.0)
const AWAY_COL := Color(1.0, 0.45, 0.1)

var game: Hoops
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO
var bodies: Array = []           # [Node3D, AnimationPlayer or null, current clip]
var ball_node: MeshInstance3D
var marker: MeshInstance3D
var hud: Control
var _score: Label
var _call: Label
var _call_t := 0.0
var _meter_back: ColorRect
var _meter_fill: ColorRect
var _clear: Label
var _over_panel: Control
var _stick_base: Control
var _stick_knob: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var held := { "shoot": false, "pass": false, "cross": false, "turbo": false }
## a test drives the input itself
var scripted := false
var input := {}
var _t := 0.0
var _cam_at := Vector3.ZERO

## Meshy clips (tools/meshy_prep_rig.py names): dribble (in place), dribble_run (made in place), shoot (the jump shot), dunk (made in place), block
## (a hop with the arms up), cheer (both hands up) — the first three are played once, over the loops
const ONE_SHOTS := ["shoot", "dunk", "block", "cheer"]
var _shot_seen = null      # the shot whose clip has been played (by identity: the game mutates it in flight)
var _score_seen := [0, 0]

func start(w: Node3D, camera: Camera3D, at: Vector3, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = at
	game = Hoops.new(seed)
	for k in 6:
		var path := HOME_GLB if k < 3 else AWAY_GLB
		var n: Node3D
		if ResourceLoader.exists(path):
			n = (load(path) as PackedScene).instantiate()
		else:
			n = Node3D.new()
		world.add_child(n)
		var ap: AnimationPlayer = null
		var aps := n.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			ap = aps[0]
			for nm in ap.get_animation_list():
				# the moves play once (a shot, a block hop, a cheer); the rest loop
				ap.get_animation(nm).loop_mode = Animation.LOOP_NONE if nm in ONE_SHOTS else Animation.LOOP_LINEAR
		bodies.append([n, ap, "", 0.0])
	ball_node = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.121
	sm.height = 0.242
	ball_node.mesh = sm
	ball_node.material_override = _ball_material()
	world.add_child(ball_node)
	marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	marker.mesh = tm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = HOME_COL
	mm.emission_enabled = true
	mm.emission = HOME_COL
	mm.emission_energy_multiplier = 2.5
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mm
	world.add_child(marker)
	_build_hud(parent_ui)
	_cam_at = origin + Vector3(7.0, 1.0, 0.0)
	_sync(0.0)

func stop() -> void:
	for b: Array in bodies:
		if is_instance_valid(b[0]):
			(b[0] as Node3D).queue_free()
	for n: Node in [ball_node, marker, hud]:
		if is_instance_valid(n):
			n.queue_free()
	bodies.clear()
	game = null
	set_process(false)

func _ball_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 p = normalize(lp);
	// the seams: the two great circles and the two curved ones, dark against the pebbled orange
	float s = min(abs(p.x), abs(p.y));
	s = min(s, abs(length(p.xz - vec2(0.0, 0.0)) - 0.0) + 9.0);
	float curve = abs(p.z - 0.55 * sign(p.z) * (1.0 - p.x * p.x)) ;
	float seam = 1.0 - smoothstep(0.02, 0.04, min(s, curve));
	float pebble = fract(sin(dot(floor(p * 60.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	ALBEDO = mix(vec3(0.85, 0.35, 0.08) * (0.9 + 0.1 * pebble), vec3(0.06), seam);
	ROUGHNESS = 0.7;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

# --------------------------------------------------------------------------------------------- the HUD
func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _build_hud(parent_ui: Control) -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ui.add_child(hud)
	# the score bug, top centre, broadcast style
	var bug := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.85)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	bug.add_theme_stylebox_override("panel", sb)
	bug.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bug.position.y = 14
	hud.add_child(bug)
	_score = _label("", 30, Color.WHITE)
	bug.add_child(_score)
	_call = _label("", 54, Color(1.0, 0.85, 0.3))
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.position.y -= 120
	_call.size.x = 900
	_call.position.x -= 450
	hud.add_child(_call)
	_clear = _label("TAKE IT BACK", 26, Color(1.0, 0.6, 0.3))
	_clear.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_clear.position.y = 70
	_clear.visible = false
	hud.add_child(_clear)
	# the shot meter: a bar with the green zone, bottom centre
	_meter_back = ColorRect.new()
	_meter_back.color = Color(0, 0, 0, 0.6)
	_meter_back.size = Vector2(280, 22)
	_meter_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_meter_back.position += Vector2(-140, -150)
	_meter_back.visible = false
	hud.add_child(_meter_back)
	var green := ColorRect.new()
	green.color = Color(0.2, 1.0, 0.4, 0.75)
	green.position = Vector2(280 * (Hoops.METER_SWEET - Hoops.METER_GREEN), 0)
	green.size = Vector2(280 * Hoops.METER_GREEN * 2.0, 22)
	_meter_back.add_child(green)
	_meter_fill = ColorRect.new()
	_meter_fill.color = Color(1, 1, 1, 0.9)
	_meter_fill.size = Vector2(0, 22)
	_meter_back.add_child(_meter_fill)
	# END, top left
	var end := Button.new()
	end.text = "END GAME"
	end.position = Vector2(16, 16)
	end.pressed.connect(func(): closed.emit())
	hud.add_child(end)
	# the stick, bottom left
	_stick_base = Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(1, 1, 1, 0.12)
	ss.set_corner_radius_all(80)
	_stick_base.add_theme_stylebox_override("panel", ss)
	_stick_base.size = Vector2(160, 160)
	_stick_base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_base.position += Vector2(40, -200)
	_stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_stick_base)
	_stick_knob = Panel.new()
	var sk := StyleBoxFlat.new()
	sk.bg_color = Color(1, 1, 1, 0.35)
	sk.set_corner_radius_all(36)
	_stick_knob.add_theme_stylebox_override("panel", sk)
	_stick_knob.size = Vector2(72, 72)
	_stick_knob.position = Vector2(44, 44)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_child(_stick_knob)
	# the buttons, bottom right
	var pad := [["SHOOT", "shoot", Vector2(-170, -190), Color(1.0, 0.5, 0.15)], ["PASS", "pass", Vector2(-300, -120), Color(0.2, 0.8, 1.0)],
		["CROSS", "cross", Vector2(-170, -330), Color(1.0, 0.85, 0.2)], ["TURBO", "turbo", Vector2(-300, -260), Color(0.4, 1.0, 0.5)]]
	for b: Array in pad:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(104, 104)
		btn.size = Vector2(104, 104)
		btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position += b[2]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(b[3], 0.22)
		st.border_color = b[3]
		st.set_border_width_all(3)
		st.set_corner_radius_all(60)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		var stp: StyleBoxFlat = st.duplicate()
		stp.bg_color = Color(b[3], 0.7)
		btn.add_theme_stylebox_override("pressed", stp)
		btn.add_theme_font_size_override("font_size", 22)
		var key: String = b[1]
		btn.button_down.connect(func(): held[key] = true)
		btn.button_up.connect(func(): held[key] = false)
		hud.add_child(btn)
	_over_panel = VBoxContainer.new()
	_over_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_over_panel.visible = false
	hud.add_child(_over_panel)

func _input(e: InputEvent) -> void:
	if hud == null:
		return
	# the stick: a touch (or the mouse) on the left half of the screen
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

func _keys() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.limit_length(1.0)

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null or bodies.size() < 6:
		return
	dt = minf(dt, 0.05)
	_t += dt
	var inp := input
	if not scripted:
		var mv := stick if stick.length() > 0.1 else _keys()
		# the camera looks across the court from the +z sideline: screen right is +x, screen up is away (-z, court -y)
		inp = { "move": mv,
			"shoot": held.shoot or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_SPACE),
			"pass": held.pass or Input.is_physical_key_pressed(KEY_K),
			"cross": held.cross or Input.is_physical_key_pressed(KEY_L),
			"turbo": held.turbo or Input.is_physical_key_pressed(KEY_SHIFT) }
	game.tick(dt, inp)
	_sync(dt)

func _sync(dt: float) -> void:
	for k in 6:
		var b: Array = bodies[k]
		var n: Node3D = b[0]
		var p: Dictionary = game.players[k]
		var pos: Vector2 = p.pos
		n.position = origin + Vector3(pos.x, float(p.jump), pos.y)
		var f := Vector2.from_angle(float(p.face))
		n.rotation.y = atan2(f.x, f.y)
		n.rotation.x = -0.45 if float(p.stun) > 0.4 else 0.0       # ankles broken: stumbling back
		var sp := (p.vel as Vector2).length()
		var ap: AnimationPlayer = b[1]
		# a move in progress (shoot / block / cheer) runs out first
		b[3] = maxf(0.0, float(b[3]) - dt)
		var move := ""
		if not game.shot.is_empty() and int(game.shot.shooter) == k and not is_same(game.shot, _shot_seen):
			_shot_seen = game.shot
			move = "dunk" if bool(game.shot.get("dunk", false)) and ap and ap.has_animation("dunk") else "shoot"
		elif float(p.jump_v) > 3.0 and game.team_of(k) != game.offense and float(b[3]) <= 0.0:
			move = "block"
		elif _cheer_team >= 0 and game.team_of(k) == _cheer_team and float(b[3]) <= 0.0 and _cheer_t > 0.0 and String(b[2]) != "cheer":
			move = "cheer"
		if ap and move != "" and ap.has_animation(move):
			ap.play(move, 0.1)
			ap.speed_scale = 1.6 if move in ["shoot", "dunk"] else 1.2
			b[2] = move
			b[3] = ap.get_animation(move).length / ap.speed_scale
			continue
		if float(b[3]) > 0.0:
			continue
		var clip := "run" if sp > 3.2 else ("walk" if sp > 0.4 else "idle")
		if game.holder() == k:
			# the ball handler dribbles: on the spot slow, the running dribble at speed (else the plain run)
			clip = "dribble" if sp < 2.0 else ("dribble_run" if ap and ap.has_animation("dribble_run") else clip)
		if ap and clip != String(b[2]) and ap.has_animation(clip):
			ap.play(clip, 0.15)
			b[2] = clip
		if ap:
			ap.speed_scale = clampf(sp / (4.5 if clip in ["run", "dribble_run"] else 1.4), 0.6, 1.5) if clip in ["run", "walk", "dribble_run"] else 1.0
	# the ball: dribbled at the holder's side, held high while the meter runs, else where the game has it
	var h := game.holder()
	if h >= 0:
		var p: Dictionary = game.players[h]
		var f := Vector2.from_angle(float(p.face))
		var side := Vector2(-f.y, f.x) * 0.38 + f * 0.25
		var z := 2.35 if (h == game.user and game.meter >= 0.0) else (0.18 + absf(sin(_t * 8.0)) * 0.85)
		ball_node.position = origin + Vector3((p.pos as Vector2).x + side.x, z + float(p.jump), (p.pos as Vector2).y + side.y)
	else:
		var bp: Vector2 = game.ball.pos
		ball_node.position = origin + Vector3(bp.x, float(game.ball.z), bp.y)
	ball_node.rotation.x += dt * 9.0
	var up: Vector2 = game.players[game.user].pos
	marker.position = origin + Vector3(up.x, 0.03, up.y)
	marker.visible = not game.autoplay
	# the camera: high on the near sideline, sliding with the ball (a broadcast's main camera)
	var bp3 := ball_node.position
	var look := origin + Vector3(lerpf(6.0, bp3.x - origin.x, 0.6), 1.2, (bp3.z - origin.z) * 0.35)
	_cam_at = look if dt <= 0.0 else _cam_at.lerp(look, clampf(dt * 3.0, 0.0, 1.0))
	if cam:
		cam.position = _cam_at + Vector3(-2.0, 4.6, 9.2)
		cam.look_at(_cam_at)
	_hud(dt)

## who is cheering a basket, and for how long
var _cheer_team := -1
var _cheer_t := 0.0

func _hud(dt: float) -> void:
	_cheer_t = maxf(0.0, _cheer_t - dt)
	_score.text = "VOLTAGE  %d   –   %d  TIDE      to %d" % [game.score[0], game.score[1], Hoops.TARGET]
	for e: Dictionary in game.events:
		_call.text = String(e.text)
		_call_t = 1.4
		var kind := String(e.kind)
		_call.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5) if kind == "perfect" else (Color(1.0, 0.35, 0.3) if kind in ["ankles", "block", "steal"] else Color(1.0, 0.85, 0.3)))
		if kind == "score":
			_cheer_team = int(e.get("team", -1))
			_cheer_t = 0.6
			if has_node("/root/Sound"):
				get_node("/root/Sound").sfx("confirm", -6.0)
	game.events.clear()
	_call_t = maxf(0.0, _call_t - dt)
	_call.modulate.a = clampf(_call_t * 2.0, 0.0, 1.0)
	_clear.visible = game.must_clear and game.offense == 0
	_meter_back.visible = game.meter >= 0.0
	_meter_fill.size.x = 280.0 * clampf(game.meter, 0.0, 1.0)
	_meter_fill.color = Color(0.3, 1.0, 0.5) if absf(game.meter - Hoops.METER_SWEET) <= Hoops.METER_GREEN else Color(1, 1, 1, 0.9)
	var vp := hud.get_viewport_rect().size
	_stick_knob.position = Vector2(44, 44) + stick * 50.0
	if game.over and not _over_panel.visible:
		_over_panel.visible = true
		var won := game.winner == 0
		if won:
			preload("res://scripts/progress/trophies.gd").note("hoops_won")
		var l := _label(("VOLTAGE WIN" if won else "TIDE WIN") + "  %d – %d" % [game.score[0], game.score[1]], 52, HOME_COL if won else AWAY_COL)
		_over_panel.add_child(l)
		var again := Button.new()
		again.text = "RUN IT BACK"
		again.add_theme_font_size_override("font_size", 28)
		again.pressed.connect(_again)
		_over_panel.add_child(again)
		var out := Button.new()
		out.text = "EXIT"
		out.add_theme_font_size_override("font_size", 28)
		out.pressed.connect(func(): closed.emit())
		_over_panel.add_child(out)
		_over_panel.position = vp * 0.5 - Vector2(220, 80)

func _again() -> void:
	game = Hoops.new()
	for c in _over_panel.get_children():
		c.queue_free()
	_over_panel.visible = false
