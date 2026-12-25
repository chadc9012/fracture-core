extends Node
## Singles tennis, played (owner, Dec 5 list "Activities … tennis", Dec 6): tennis_game.gd's court at the Sunset Tennis
## Club (sports_district.gd builds the club; this draws the match on it) — you in white/cyan at the near baseline, the
## rival in orange across the net, rackets in hand and real strokes (a forehand, a backhand, the serve; authored here as
## key poses for action_layer.gd on the players' Mixamo skeletons), the ball and its shadow, the broadcast camera behind
## your baseline, and the HUD: the score bug, the umpire's calls, the serve meter, a stick on the left and HIT / LOB on
## the right (keyboard: WASD or arrows, J or Space hit and serve, K lob). sports_district.gd starts one with start() and
## gets `closed` back.

signal closed

const Tennis := preload("res://scripts/sports/tennis_game.gd")
const ActionLayer := preload("res://scripts/character/action_layer.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const HOME_GLB := "res://models/characters/arena-player-home.glb"
const AWAY_GLB := "res://models/characters/arena-player-away.glb"
const HOME_COL := Color(0.1, 0.85, 1.0)
const AWAY_COL := Color(1.0, 0.45, 0.1)
const BALL_R := 0.05           # a touch over a real ball's 33 mm so a phone can follow it

## the strokes, right-handed (combat_clips.gd's parameters: ra = the right upper arm [forward, across, out], re the elbow,
## twist the chest turned to its own left, lean forward, side to its left; "upper" leaves the legs to the run/idle)
const STROKES := {
	"fore": { "len": 0.5, "mask": "upper", "keys": [
		[0.0, { "twist": -10, "ra": [10, 5, 25], "re": 40, "la": [25, 30, 10], "le": 50 }],
		[0.3, { "twist": -55, "lean": 8, "ra": [-25, -35, 45], "re": 35, "la": [40, 55, 15], "le": 40 }],
		[0.55, { "twist": 5, "lean": 10, "ra": [55, 5, 35], "re": 20, "la": [10, 20, 30], "le": 35 }],
		[1.0, { "twist": 45, "lean": 6, "ra": [85, 65, 15], "re": 70, "la": [-5, 10, 35], "le": 30 }]] },
	"back": { "len": 0.5, "mask": "upper", "keys": [
		[0.0, { "twist": 10, "ra": [20, 30, 10], "re": 50, "la": [25, 30, 10], "le": 50 }],
		[0.3, { "twist": 55, "lean": 8, "ra": [30, 75, 5], "re": 55, "la": [35, 70, 5], "le": 60 }],
		[0.55, { "twist": -5, "lean": 10, "ra": [45, -5, 45], "re": 15, "la": [15, 25, 15], "le": 40 }],
		[1.0, { "twist": -45, "lean": 4, "ra": [75, -40, 70], "re": 30, "la": [-10, 0, 45], "le": 25 }]] },
	"serve": { "len": 0.75, "mask": "upper", "keys": [
		[0.0, { "twist": -15, "ra": [10, 0, 20], "re": 30, "la": [30, 10, 5], "le": 15 }],
		[0.35, { "twist": -40, "lean": -18, "side": 8, "ra": [-35, -10, 95], "re": 95, "la": [165, 5, 5], "le": 5 }],
		[0.55, { "twist": -5, "lean": -4, "ra": [175, 0, 15], "re": 5, "la": [90, 10, 10], "le": 25 }],
		[1.0, { "twist": 35, "lean": 28, "ra": [55, 55, 10], "re": 45, "la": [5, 15, 25], "le": 35 }]] },
	"ready": { "len": 1.0, "mask": "upper", "loop": true, "keys": [
		[0.0, { "lean": 12, "ra": [38, 30, 12], "re": 70, "la": [36, 42, 10], "le": 75 }],
		[1.0, { "lean": 12, "ra": [38, 30, 12], "re": 70, "la": [36, 42, 10], "le": 75 }]] },
}

var game: Tennis
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO
var bodies: Array = []           # [Node3D, AnimationPlayer or null, loop clip, ActionLayer or null, hits seen]
var ball_node: MeshInstance3D
var shadow: MeshInstance3D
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
var held := { "hit": false, "lob": false }
## a test drives the input itself (court space: x toward the net, y across)
var scripted := false
var input := {}
var _cam_at := Vector3.ZERO

func start(w: Node3D, camera: Camera3D, at: Vector3, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = at
	game = Tennis.new(seed)
	for k in 2:
		var path := HOME_GLB if k == 0 else AWAY_GLB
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
			var sk: Skeleton3D = sks[0]
			layer = ActionLayer.new()
			layer.name = "ActionLayer"
			sk.add_child(layer)
			layer.stance("ready", STROKES.ready)
			_racket(sk)
		bodies.append([n, ap, "", layer, 0])
	ball_node = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = BALL_R
	sm.height = BALL_R * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	ball_node.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.86, 0.95, 0.2)          # optic yellow felt
	bm.roughness = 0.95
	bm.emission_enabled = true
	bm.emission = Color(0.55, 0.65, 0.08)
	bm.emission_energy_multiplier = 0.6
	ball_node.material_override = bm
	world.add_child(ball_node)
	shadow = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.16, 0.16)
	shadow.mesh = pm
	var shm := StandardMaterial3D.new()
	shm.albedo_color = Color(0, 0, 0, 0.45)
	shm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = shm
	world.add_child(shadow)
	_build_hud(parent_ui)
	_cam_at = origin
	_sync(0.0)

func stop() -> void:
	for b: Array in bodies:
		if is_instance_valid(b[0]):
			(b[0] as Node3D).queue_free()
	for n: Node in [ball_node, shadow, hud]:
		if is_instance_valid(n):
			n.queue_free()
	bodies.clear()
	game = null
	set_process(false)

## a racket in the right hand: grip, throat and an oval head with its strings, along the hand's reach
func _racket(sk: Skeleton3D) -> void:
	var hand := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("RightHand"):
			hand = i
			break
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var r := Node3D.new()
	att.add_child(r)
	# the Mixamo hand's +y runs out along the fingers: the racket points that way, its face across the palm
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.08, 0.08, 0.09)
	grip.roughness = 0.7
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.92, 0.94, 0.96)
	frame.metallic = 0.3
	frame.roughness = 0.35
	var handle := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.016
	hc.bottom_radius = 0.018
	hc.height = 0.2
	hc.radial_segments = 8
	handle.mesh = hc
	handle.material_override = grip
	handle.position = Vector3(0, 0.07, 0)
	r.add_child(handle)
	var throat := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.012
	tc.bottom_radius = 0.014
	tc.height = 0.16
	tc.radial_segments = 6
	throat.mesh = tc
	throat.material_override = frame
	throat.position = Vector3(0, 0.24, 0)
	r.add_child(throat)
	var head := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.118
	tm.outer_radius = 0.132
	tm.rings = 24
	tm.ring_segments = 6
	head.mesh = tm
	head.material_override = frame
	head.position = Vector3(0, 0.44, 0)
	head.scale = Vector3(1.0, 1.0, 1.3)                 # the oval, longer along the racket
	head.rotation = Vector3(0, 0, PI * 0.5)            # face across the palm
	r.add_child(head)
	var strings := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.118
	dm.bottom_radius = 0.118
	dm.height = 0.002
	dm.radial_segments = 20
	strings.mesh = dm
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, unshaded;
void fragment() {
	vec2 g = abs(fract(UV * 16.0) - 0.5);
	if (min(g.x, g.y) > 0.07) discard;
	ALBEDO = vec3(0.95, 0.95, 0.85);
}"""
	sm.shader = sh
	strings.material_override = sm
	strings.position = head.position
	strings.rotation = head.rotation + Vector3(PI * 0.5, 0, 0)
	strings.scale = Vector3(1.0, 1.0, 1.3)
	r.add_child(strings)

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
	sb.bg_color = Color(0.02, 0.05, 0.04, 0.85)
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
	_call = _label("", 54, Color(1.0, 0.9, 0.35))
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.position += Vector2(-450, -130)
	_call.size.x = 900
	hud.add_child(_call)
	_hint = _label("", 22, Color(0.85, 0.95, 1.0))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position += Vector2(-300, -110)
	_hint.size.x = 600
	hud.add_child(_hint)
	# the serve meter, bottom centre, with its green
	_meter_back = ColorRect.new()
	_meter_back.color = Color(0, 0, 0, 0.6)
	_meter_back.size = Vector2(280, 22)
	_meter_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_meter_back.position += Vector2(-140, -160)
	_meter_back.visible = false
	hud.add_child(_meter_back)
	var green := ColorRect.new()
	green.color = Color(0.2, 1.0, 0.4, 0.75)
	green.position = Vector2(280 * (Tennis.METER_SWEET - Tennis.METER_GREEN), 0)
	green.size = Vector2(280 * Tennis.METER_GREEN * 2.0, 22)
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
	var pad := [["HIT", "hit", Vector2(-180, -200), Color(0.86, 0.95, 0.2), 120], ["LOB", "lob", Vector2(-320, -130), Color(0.3, 0.8, 1.0), 96]]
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
		btn.add_theme_font_size_override("font_size", 24)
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
	leave.text = "LEAVE THE COURT"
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

## the screen's stick in court space: the camera looks down the court from behind your baseline, so up is toward the
## net (+x) and right is court +y (world +z)
static func court_move(screen: Vector2) -> Vector2:
	return Vector2(-screen.y, screen.x)

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null or bodies.size() < 2:
		return
	dt = minf(dt, 0.05)
	var inp := input
	if not scripted:
		var mv := stick if stick.length() > 0.1 else _keys()
		inp = { "move": court_move(mv),
			"hit": held.hit or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_SPACE),
			"lob": held.lob or Input.is_physical_key_pressed(KEY_K) }
	game.tick(dt, inp)
	_sync(dt)

func _sync(dt: float) -> void:
	for k in 2:
		var b: Array = bodies[k]
		var n: Node3D = b[0]
		var p: Dictionary = game.players[k]
		var pos: Vector2 = p.pos
		n.position = origin + Vector3(pos.x, 0.0, pos.y)
		# face the ball while it's live, else the net
		var look := Vector2(-Tennis.side(k), 0.0)
		if game.ball.live:
			var to: Vector2 = (game.ball.pos as Vector2) - pos
			if to.length() > 0.5:
				look = to.normalized().lerp(look, 0.35).normalized()
		n.rotation.y = lerp_angle(n.rotation.y, atan2(look.x, look.y), minf(1.0, dt * 10.0)) if dt > 0.0 else atan2(look.x, look.y)
		var sp := (p.vel as Vector2).length()
		var want := "run" if sp > 2.2 else ("walk" if sp > 0.35 else "idle")
		var ap: AnimationPlayer = b[1]
		if ap and String(b[2]) != want and ap.has_animation(want):
			ap.play(want, 0.2)
			b[2] = want
		if ap and want != "idle":
			ap.speed_scale = clampf(sp / (5.0 if want == "run" else 1.6), 0.6, 1.5)
		# a new strike plays its stroke
		var hits := int(p.hits)
		if hits != int(b[4]) and b[3]:
			var kind := String(p.kind)
			(b[3] as Node).play(kind, STROKES.get("fore" if kind == "lob" else kind, STROKES.fore))
			b[4] = hits
	var bp: Vector2 = game.ball.pos
	ball_node.position = origin + Vector3(bp.x, float(game.ball.z) + BALL_R, bp.y)
	ball_node.visible = game.ball.live or game.phase == "serve"
	if game.phase == "serve":
		# the ball in the server's hand (the toss is the serve's own clip)
		var sp2: Vector2 = game.players[game.server].pos
		ball_node.position = origin + Vector3(sp2.x - Tennis.side(game.server) * 0.35, 1.0, sp2.y + 0.3 * Tennis.side(game.server))
	shadow.position = Vector3(ball_node.position.x, origin.y + 0.012, ball_node.position.z)
	shadow.visible = ball_node.visible
	# the camera: high behind your baseline, drifting with the play across and a little along
	var follow := Vector3(clampf(bp.x * 0.25, -3.0, 2.0), 0.0, clampf(bp.y * 0.35, -2.5, 2.5)) if game.ball.live else Vector3.ZERO
	var want_at := origin + follow
	_cam_at = want_at if dt <= 0.0 else _cam_at.lerp(want_at, minf(1.0, dt * 2.5))
	cam.position = _cam_at + Vector3(-Tennis.HALF_L - 10.5, 6.2, 0)
	cam.look_at(_cam_at + Vector3(2.5, 0.0, 0))
	_events()
	_hud(dt)

func _events() -> void:
	for e: Dictionary in game.events:
		match String(e.type):
			"serve", "hit":
				Sound.sfx("tennis_hit", -2.0 if e.type == "serve" else -4.0, 0.08)
			"bounce":
				Sound.sfx("tennis_bounce", -10.0, 0.06)
			"call":
				_say(String(e.text))
			"net", "point":
				if String(e.text) != "":
					_say(String(e.text))
			"game":
				_say("GAME — " + ("YOU" if int(e.by) == 0 else "RIVAL"))
			"over":
				_say(String(e.text))
				_over_panel.visible = true
				if int(e.get("by", -1)) == 0 and not scripted:
					preload("res://scripts/progress/trophies.gd").note("tennis_won")
	game.events.clear()

func _say(t: String) -> void:
	_call.text = t
	_call_t = 1.6

func _hud(dt: float) -> void:
	var srv := "●" if game.server == 0 else " "
	var srv2 := "●" if game.server == 1 else " "
	_score.text = "%s YOU  %d   |   %d  RIVAL %s      %s" % [srv, game.games[0], game.games[1], srv2, game.score_text()]
	_call_t -= dt
	_call.visible = _call_t > 0.0
	var serving: bool = game.phase == "serve" and game.server == 0
	_meter_back.visible = serving and game.meter >= 0.0
	if _meter_back.visible:
		_meter_fill.size.x = 280.0 * clampf(game.meter, 0.0, 1.0)
	_hint.text = ("HOLD HIT · LET GO IN THE GREEN" + ("  (SECOND SERVE)" if game.faults == 1 else "")) if serving else ("" if game.phase != "over" else "")
	var k := stick if stick.length() > 0.05 else Vector2.ZERO
	_stick_knob.position = Vector2(44, 44) + k * 44.0

func _again() -> void:
	var seed: int = game.rng.seed + 1
	game = Tennis.new(seed)
	for b: Array in bodies:
		b[4] = 0
	_over_panel.visible = false
	_sync(0.0)
