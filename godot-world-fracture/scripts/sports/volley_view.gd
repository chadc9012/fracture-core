extends Node
## Beach volleyball, played (owner, Dec 5 list "Activities … beach volleyball on the new beaches", Dec 6): volley_game.gd's
## 2 v 2 on the sand court at Sunset Beach (sports_district.gd builds the beach; this draws the match on it) — you and
## your partner in white/cyan on the near half, the rival pair in orange across the net, real touches on the players'
## Mixamo skeletons (the forearm pass, the overhead set, the approach-jump spike and the jump serve, authored here as
## key poses for action_layer.gd), the ball in its yellow-and-blue panels with its shadow on the sand, the spot the ball
## is coming down on when it's yours to play, the broadcast camera behind your end line, and the HUD: the score bug, the
## calls, the serve meter, a stick on the left and BUMP / SPIKE on the right (keyboard: WASD or arrows, J or Space bump,
## K spike; hold either to serve). sports_district.gd starts one with start() and gets `closed` back.

signal closed

const Volley := preload("res://scripts/sports/volley_game.gd")
const ActionLayer := preload("res://scripts/character/action_layer.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const HOME_GLB := "res://models/characters/arena-player-home.glb"
const AWAY_GLB := "res://models/characters/arena-player-away.glb"
const BALL_R := 0.105          # a beach ball's 66 cm round

## the touches (combat_clips.gd's parameters: ra/la the upper arms [forward, across, out], re/le the elbows, twist the
## chest turned to its own left, lean forward; "upper" leaves the legs to the run/idle)
const TOUCHES := {
	# the platform: arms straight and together out in front, low, the body down behind it
	"pass": { "len": 0.55, "mask": "upper", "keys": [
		[0.0, { "lean": 22, "ra": [35, 30, 0], "re": 20, "la": [35, 30, 0], "le": 20 }],
		[0.35, { "lean": 30, "ra": [48, 38, 0], "re": 0, "la": [48, 38, 0], "le": 0 }],
		[0.7, { "lean": 18, "ra": [62, 36, 0], "re": 0, "la": [62, 36, 0], "le": 0 }],
		[1.0, { "lean": 10, "ra": [40, 25, 10], "re": 30, "la": [40, 25, 10], "le": 30 }]] },
	# the set: both hands over the forehead, then the push up through the fingers
	"set": { "len": 0.55, "mask": "upper", "keys": [
		[0.0, { "lean": -4, "ra": [120, 25, 15], "re": 95, "la": [120, 25, 15], "le": 95 }],
		[0.4, { "lean": -8, "ra": [135, 20, 15], "re": 110, "la": [135, 20, 15], "le": 110 }],
		[0.7, { "lean": -10, "ra": [170, 10, 8], "re": 15, "la": [170, 10, 8], "le": 15 }],
		[1.0, { "lean": -2, "ra": [150, 10, 10], "re": 30, "la": [150, 10, 10], "le": 30 }]] },
	# the spike: both arms swung up in the jump, the hitting arm drawn back like a bow, then the whip through the ball
	"spike": { "len": 0.6, "mask": "upper", "keys": [
		[0.0, { "lean": -6, "ra": [150, 0, 20], "re": 20, "la": [155, 0, 15], "le": 20 }],
		[0.35, { "twist": -35, "lean": -18, "ra": [-30, -10, 100], "re": 100, "la": [150, 15, 10], "le": 10 }],
		[0.55, { "twist": -5, "lean": 0, "ra": [175, 0, 15], "re": 5, "la": [70, 25, 10], "le": 30 }],
		[1.0, { "twist": 35, "lean": 28, "ra": [45, 45, 10], "re": 30, "la": [10, 20, 25], "le": 35 }]] },
	# the shot: the same approach, the arm slowed into an open-hand poke over the block
	"shot": { "len": 0.6, "mask": "upper", "keys": [
		[0.0, { "lean": -6, "ra": [150, 0, 20], "re": 20, "la": [155, 0, 15], "le": 20 }],
		[0.4, { "twist": -15, "lean": -10, "ra": [150, 0, 30], "re": 60, "la": [130, 15, 10], "le": 20 }],
		[0.7, { "twist": 0, "lean": 0, "ra": [165, 5, 15], "re": 10, "la": [90, 20, 10], "le": 30 }],
		[1.0, { "lean": 6, "ra": [120, 10, 15], "re": 25, "la": [40, 20, 20], "le": 30 }]] },
	# the jump serve's arm: toss, draw, hit
	"serve": { "len": 0.75, "mask": "upper", "keys": [
		[0.0, { "twist": -10, "ra": [20, 0, 20], "re": 30, "la": [40, 10, 5], "le": 15 }],
		[0.35, { "twist": -35, "lean": -15, "ra": [-25, -10, 95], "re": 95, "la": [165, 5, 5], "le": 5 }],
		[0.55, { "twist": -5, "lean": -2, "ra": [175, 0, 15], "re": 5, "la": [80, 10, 10], "le": 25 }],
		[1.0, { "twist": 30, "lean": 25, "ra": [55, 45, 10], "re": 40, "la": [5, 15, 25], "le": 35 }]] },
	"ready": { "len": 1.0, "mask": "upper", "loop": true, "keys": [
		[0.0, { "lean": 16, "ra": [30, 20, 15], "re": 55, "la": [30, 20, 15], "le": 55 }],
		[1.0, { "lean": 16, "ra": [30, 20, 15], "re": 55, "la": [30, 20, 15], "le": 55 }]] },
}

var game: Volley
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO
var bodies: Array = []           # [Node3D, AnimationPlayer or null, loop clip, ActionLayer or null]
var ball_node: MeshInstance3D
var shadow: MeshInstance3D
var spot: MeshInstance3D         # where the ball you have to play comes down
var you_ring: MeshInstance3D
var hud: Control
var _score: Label
var _call: Label
var _call_t := 0.0
var _meter_back: ColorRect
var _meter_fill: ColorRect
var _hint: Label
var _over_panel: VBoxContainer
var _stick_base: Control
var _stick_knob: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var held := { "bump": false, "spike": false }
## a test drives the input itself (court space: x toward the net, y across)
var scripted := false
var input := {}
var _cam_at := Vector3.ZERO
var _spin := 0.0

func start(w: Node3D, camera: Camera3D, at: Vector3, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = at
	game = Volley.new(seed)
	for k in 4:
		var path := HOME_GLB if k < 2 else AWAY_GLB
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
				ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
		var layer: Node = null
		var sks := n.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			layer = ActionLayer.new()
			layer.name = "ActionLayer"
			(sks[0] as Skeleton3D).add_child(layer)
			layer.stance("ready", TOUCHES.ready)
		bodies.append([n, ap, "", layer])
	ball_node = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = BALL_R
	sm.height = BALL_R * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	ball_node.mesh = sm
	ball_node.material_override = _ball_material()
	world.add_child(ball_node)
	shadow = _disc(0.13, Color(0, 0, 0, 0.42))
	spot = _ring(0.55, Color(0.2, 1.0, 1.0, 0.75))
	you_ring = _ring(0.5, Color(0.1, 0.85, 1.0, 0.6))
	_build_hud(parent_ui)
	_cam_at = origin
	_sync(0.0)

func stop() -> void:
	for b: Array in bodies:
		if is_instance_valid(b[0]):
			(b[0] as Node3D).queue_free()
	for n: Node in [ball_node, shadow, spot, you_ring, hud]:
		if is_instance_valid(n):
			n.queue_free()
	bodies.clear()
	game = null
	set_process(false)

## the ball's panels: the classic beach three — yellow, blue, white — curving round it in bands, the seams darker,
## a little sheen on the synthetic leather
static func _ball_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 p = normalize(lp);
	// three families of bands, one about each axis, each over a third of the ball (the classic six-panel layout)
	float a = atan(p.y, p.x), b = atan(p.z, p.y), c = atan(p.x, p.z);
	int face = abs(p.x) > abs(p.y) ? (abs(p.x) > abs(p.z) ? 0 : 2) : (abs(p.y) > abs(p.z) ? 1 : 2);
	float ang = face == 0 ? b : (face == 1 ? c : a);
	float band = fract(ang / 3.14159 * 1.5);
	vec3 yel = vec3(0.98, 0.82, 0.12), blu = vec3(0.08, 0.3, 0.75), wht = vec3(0.95, 0.95, 0.92);
	vec3 col = band < 0.333 ? yel : (band < 0.667 ? blu : wht);
	float seam = min(min(abs(band - 0.333), abs(band - 0.667)), min(band, 1.0 - band));
	col *= mix(0.55, 1.0, smoothstep(0.0, 0.025, seam));
	ALBEDO = col;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}"""
	m.shader = sh
	return m

func _disc(r: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.002
	cm.radial_segments = 20
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	world.add_child(mi)
	return mi

func _ring(r: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.05
	tm.outer_radius = r
	tm.rings = 32
	tm.ring_segments = 4
	mi.mesh = tm
	mi.scale = Vector3(1, 0.05, 1)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	world.add_child(mi)
	return mi

# --------------------------------------------------------------------------------------------- the HUD
func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_hud(parent_ui: Control) -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ui.add_child(hud)
	var bug := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.08, 0.12, 0.85)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	bug.add_theme_stylebox_override("panel", sb)
	bug.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bug.position.y = 14
	hud.add_child(bug)
	_score = _label("", 26, Color.WHITE)
	bug.add_child(_score)
	_call = _label("", 54, Color(1.0, 0.85, 0.2))
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.position += Vector2(-450, -130)
	_call.size.x = 900
	hud.add_child(_call)
	_hint = _label("", 26, Color(0.85, 0.97, 1.0))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position += Vector2(-300, -110)
	_hint.size.x = 600
	hud.add_child(_hint)
	_meter_back = ColorRect.new()
	_meter_back.color = Color(0, 0, 0, 0.6)
	_meter_back.size = Vector2(280, 22)
	_meter_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_meter_back.position += Vector2(-140, -160)
	_meter_back.visible = false
	hud.add_child(_meter_back)
	var green := ColorRect.new()
	green.color = Color(0.2, 1.0, 0.4, 0.75)
	green.position = Vector2(280 * (Volley.METER_SWEET - Volley.METER_GREEN), 0)
	green.size = Vector2(280 * Volley.METER_GREEN * 2.0, 22)
	_meter_back.add_child(green)
	_meter_fill = ColorRect.new()
	_meter_fill.color = Color(1, 1, 1, 0.9)
	_meter_fill.size = Vector2(0, 22)
	_meter_back.add_child(_meter_fill)
	var end := Button.new()
	end.text = "END MATCH"
	end.position = Vector2(16, 16)
	end.pressed.connect(func(): closed.emit())
	hud.add_child(end)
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
	var pad := [["SPIKE", "spike", Vector2(-180, -200), Color(1.0, 0.55, 0.15), 120], ["BUMP", "bump", Vector2(-320, -130), Color(0.3, 0.85, 1.0), 100]]
	for b: Array in pad:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(b[4], b[4])
		btn.size = Vector2(b[4], b[4])
		btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position += b[2]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(b[3], 0.22)
		st.border_color = b[3]
		st.set_border_width_all(3)
		st.set_corner_radius_all(70)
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
	_over_panel.position += Vector2(-120, 20)
	_over_panel.add_theme_constant_override("separation", 10)
	_over_panel.visible = false
	hud.add_child(_over_panel)
	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.custom_minimum_size = Vector2(240, 56)
	again.pressed.connect(_again)
	_over_panel.add_child(again)
	var leave := Button.new()
	leave.text = "LEAVE THE SAND"
	leave.custom_minimum_size = Vector2(240, 56)
	leave.pressed.connect(func(): closed.emit())
	_over_panel.add_child(leave)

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

## the screen's stick in court space: the camera looks down the court from behind your end line, so up is toward the
## net (+x) and right is court +y (world +z)
static func court_move(screen: Vector2) -> Vector2:
	return Vector2(-screen.y, screen.x)

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null or bodies.size() < 4:
		return
	dt = minf(dt, 0.05)
	var inp := input
	if not scripted:
		var mv := stick if stick.length() > 0.1 else _keys()
		inp = { "move": court_move(mv),
			"bump": held.bump or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_SPACE),
			"spike": held.spike or Input.is_physical_key_pressed(KEY_K) }
	game.tick(dt, inp)
	_sync(dt)

func _sync(dt: float) -> void:
	for k in 4:
		var b: Array = bodies[k]
		var n: Node3D = b[0]
		var p: Dictionary = game.players[k]
		var pos: Vector2 = p.pos
		n.position = origin + Vector3(pos.x, float(p.jump), pos.y)
		# face the ball while it's live, else the net
		var t := Volley.team_of(k)
		var look := Vector2(-Volley.side(t), 0.0)
		if game.ball.live:
			var to: Vector2 = (game.ball.pos as Vector2) - pos
			if to.length() > 0.5:
				look = to.normalized().lerp(look, 0.3).normalized()
		var yaw := atan2(look.x, look.y)
		n.rotation.y = lerp_angle(n.rotation.y, yaw, minf(1.0, dt * 10.0)) if dt > 0.0 else yaw
		var sp := (p.vel as Vector2).length()
		var want := "run" if sp > 2.0 else ("walk" if sp > 0.35 else "idle")
		if float(p.jump) > 0.05:
			want = "idle"                 # in the air: the legs hang, the arms do the work
		var ap: AnimationPlayer = b[1]
		if ap and String(b[2]) != want and ap.has_animation(want):
			ap.play(want, 0.2)
			b[2] = want
		if ap and want != "idle":
			ap.speed_scale = clampf(sp / (4.5 if want == "run" else 1.6), 0.6, 1.5)
	var bp: Vector2 = game.ball.pos
	var bz: float = game.ball.z
	if game.phase == "serve":
		var s: Dictionary = game.players[game.server[game.serve_team]]
		var sp2: Vector2 = s.pos
		bp = sp2 + Vector2(-Volley.side(game.serve_team) * 0.35, 0.25)
		bz = 1.05
	ball_node.position = origin + Vector3(bp.x, bz + BALL_R, bp.y)
	if dt > 0.0 and game.ball.live:
		_spin += dt * (game.ball.vel as Vector2).length() * 2.0
		ball_node.rotation = Vector3(_spin, _spin * 0.4, 0)
	ball_node.visible = game.ball.live or game.phase == "serve"
	shadow.position = Vector3(ball_node.position.x, origin.y + 0.012, ball_node.position.z)
	shadow.visible = ball_node.visible
	var mine: bool = game.phase == "rally" and game.responsible(0) == 0 and not game.ball.serve
	spot.visible = mine
	if mine:
		var at: Vector2 = game.landing(0)
		spot.position = origin + Vector3(at.x, 0.02, at.y)
	var yp: Vector2 = game.players[0].pos
	you_ring.position = origin + Vector3(yp.x, 0.015, yp.y)
	# the camera: high behind your end line, drifting with the play
	var follow := Vector3(clampf(bp.x * 0.25, -2.5, 2.0), 0.0, clampf(bp.y * 0.35, -2.0, 2.0)) if game.ball.live else Vector3.ZERO
	var want_at := origin + follow
	_cam_at = want_at if dt <= 0.0 else _cam_at.lerp(want_at, minf(1.0, dt * 2.5))
	cam.position = _cam_at + Vector3(-Volley.HALF_L - 8.5, 6.4, 0)
	cam.look_at(_cam_at + Vector3(2.0, 0.6, 0))
	_events()
	_hud(dt)

func _events() -> void:
	for e: Dictionary in game.events:
		match String(e.type):
			"touch":
				var kind := String(e.kind)
				var b: Array = bodies[int(e.by)]
				if b[3]:
					(b[3] as Node).play(kind, TOUCHES.get(kind, TOUCHES.pass))
				Sound.sfx("volley_hit", 0.0 if kind in ["spike", "serve"] else -6.0, 0.08)
			"land":
				Sound.sfx("volley_sand", -6.0, 0.06)
			"call":
				_say(String(e.text))
			"over":
				_say(String(e.text))
				_over_panel.visible = true
				if int(e.by) == 0 and not scripted:
					preload("res://scripts/progress/trophies.gd").note("volley_won")
	game.events.clear()

func _say(t: String) -> void:
	_call.text = t
	_call_t = 1.6

func _hud(dt: float) -> void:
	var srv := "●" if game.serve_team == 0 else " "
	var srv2 := "●" if game.serve_team == 1 else " "
	_score.text = "%s YOU & PARTNER  %d   |   %d  RIVALS %s      TO %d" % [srv, game.score[0], game.score[1], srv2, Volley.TARGET]
	_call_t -= dt
	_call.visible = _call_t > 0.0
	var serving: bool = game.phase == "serve" and game.server[0] == 0 and game.serve_team == 0
	_meter_back.visible = serving and game.meter >= 0.0
	if _meter_back.visible:
		_meter_fill.size.x = 280.0 * clampf(game.meter, 0.0, 1.0)
	var h := ""
	if serving:
		h = "HOLD BUMP · LET GO IN THE GREEN"
	elif game.phase == "rally" and game.responsible(0) == 0 and not game.ball.serve:
		h = ["BUMP IT UP", "SET YOUR PARTNER", "SPIKE — OR BUMP FOR A SHOT"][clampi(game.touches, 0, 2)]
	_hint.text = h
	var k := stick if stick.length() > 0.05 else Vector2.ZERO
	_stick_knob.position = Vector2(44, 44) + k * 44.0

func _again() -> void:
	var seed: int = game.rng.seed + 1
	game = Volley.new(seed)
	_over_panel.visible = false
	_sync(0.0)
