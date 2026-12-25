extends Node
## A workout at Iron Pulse Fitness (the Sports District's gym), played: workout_game.gd's rules on the gym floor, an
## athlete on the machine doing the work on its Mixamo skeleton (the run on the belt, the press on the bench, jab / cross
## / hook on the heavy bag, as key poses for action_layer.gd), a camera on the station, and a HUD for each — the belt's
## pace gauge with its target band, the bench's closing ring with the green, the bag's called punch with its window —
## then what the session trained (operator_skills.gd) with the operator's STAMINA and STRENGTH bars.
## Keys: Space / J holds PACE and PRESSES; J K L throw jab, cross, hook. sports_district.gd starts one and gets `closed`.

signal closed

const Workout := preload("res://scripts/sports/workout_game.gd")
const Skills := preload("res://scripts/sports/operator_skills.gd")
const ActionLayer := preload("res://scripts/character/action_layer.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const GLB := "res://models/characters/arena-player-home.glb"

## where each station is in the gym (from sports_district.gd's _gym), how the athlete stands there and the camera on it
const STATIONS := {
	"treadmill": { "at": Vector3(9.5, 0.24, -0.2), "yaw": PI * 0.5, "cam": Vector3(7.0, 1.8, 2.6), "look": Vector3(9.6, 1.1, -0.2) },
	# (lying on the bench, head under the racked bar at the bench's -z end: the body pitched back from its hips)
	"bench": { "at": Vector3(-12.0, 0.0, -2.15), "yaw": 0.0, "cam": Vector3(-9.8, 1.7, -0.4), "look": Vector3(-12.0, 0.6, -2.6) },
	"bag": { "at": Vector3(4.0, 0.0, -10.75), "yaw": PI, "cam": Vector3(6.4, 1.8, -7.6), "look": Vector3(4.0, 1.25, -11.2) },
}

## the moves (combat_clips.gd's parameters)
const MOVES := {
	# lying on the bench, the bar held at the chest: elbows bent out, upper arms down at the sides
	"bench_low": { "len": 0.3, "mask": "full", "hold": true, "keys": [
		[1.0, { "hp": -88, "drop": 0.4, "rt": [18, 12], "lt": [18, 12], "rk": 95, "lk": 95, "ra": [70, 0, 70], "la": [70, 0, 70], "re": 100, "le": 100 }]] },
	"press": { "len": 0.55, "mask": "full", "keys": [
		[0.0, { "hp": -88, "drop": 0.4, "rt": [18, 12], "lt": [18, 12], "rk": 95, "lk": 95, "ra": [70, 0, 70], "la": [70, 0, 70], "re": 100, "le": 100 }],
		[0.45, { "hp": -88, "drop": 0.4, "rt": [18, 12], "lt": [18, 12], "rk": 95, "lk": 95, "ra": [90, 8, 12], "la": [90, 8, 12], "re": 4, "le": 4 }],
		[1.0, { "hp": -88, "drop": 0.4, "rt": [18, 12], "lt": [18, 12], "rk": 95, "lk": 95, "ra": [70, 0, 70], "la": [70, 0, 70], "re": 100, "le": 100 }]] },
	"guard": { "len": 1.0, "mask": "upper", "loop": true, "keys": [
		[0.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115, "head": 8 }],
		[1.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115, "head": 8 }]] },
	"jab": { "len": 0.3, "mask": "upper", "keys": [
		[0.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }],
		[0.35, { "lean": 12, "twist": -25, "ra": [40, 30, 15], "re": 120, "la": [92, 10, 5], "le": 4 }],
		[1.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }]] },
	"cross": { "len": 0.36, "mask": "upper", "keys": [
		[0.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }],
		[0.4, { "lean": 16, "twist": 28, "ra": [92, 18, 5], "re": 4, "la": [50, 35, 15], "le": 120 }],
		[1.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }]] },
	"hook": { "len": 0.42, "mask": "upper", "keys": [
		[0.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }],
		[0.3, { "lean": 6, "twist": -40, "ra": [40, 30, 15], "re": 120, "la": [70, -10, 75], "le": 92 }],
		[0.55, { "lean": 10, "twist": 25, "ra": [40, 30, 15], "re": 120, "la": [80, 55, 70], "le": 92 }],
		[1.0, { "lean": 8, "twist": -15, "ra": [40, 30, 15], "re": 120, "la": [55, 35, 15], "le": 115 }]] },
}

var game: Workout
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO     # the gym's origin (sports_district.GYM)
var body: Node3D
var ap: AnimationPlayer
var layer: Node
var hud: Control
var gauge: Control
var _title: Label
var _big: Label
var _info: Label
var _result: VBoxContainer
var _result_text: Label
var _bars: Label
var held := { "press": false, "jab": false, "cross": false, "hook": false }
var scripted := false
var input := {}
var gained := 0.0
var _clip := ""

func start(w: Node3D, camera: Camera3D, gym: Vector3, kind: String, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = gym
	game = Workout.new(kind, seed)
	var st: Dictionary = STATIONS[kind]
	if ResourceLoader.exists(GLB):
		body = (load(GLB) as PackedScene).instantiate()
	else:
		body = Node3D.new()
	world.add_child(body)
	body.position = origin + (st.at as Vector3)
	body.rotation.y = float(st.yaw)
	var aps := body.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0]
		for nm in ap.get_animation_list():
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		layer = ActionLayer.new()
		layer.name = "ActionLayer"
		(sks[0] as Skeleton3D).add_child(layer)
	_pose_for_kind()
	cam.position = origin + (st.cam as Vector3)
	cam.look_at(origin + (st.look as Vector3))
	_build_hud(parent_ui)

func _pose_for_kind() -> void:
	match game.kind:
		"treadmill":
			_play_base("walk")
		"bench":
			_play_base("idle")
			if layer:
				layer.stance("bench_low", MOVES.bench_low)
		"bag":
			_play_base("idle")
			if layer:
				layer.stance("guard", MOVES.guard)

func _play_base(clip: String) -> void:
	if ap and ap.has_animation(clip) and _clip != clip:
		ap.play(clip, 0.25)
		_clip = clip

func stop() -> void:
	for n: Node in [body, hud]:
		if is_instance_valid(n):
			n.queue_free()
	game = null
	set_process(false)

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
	_title = _label("IRON PULSE · " + String(Workout.TITLE[game.kind]), 26, Color.WHITE)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.position.y = 16
	hud.add_child(_title)
	_big = _label("", 64, Color(1.0, 0.85, 0.2))
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_big.position += Vector2(-300, -170)
	_big.size.x = 600
	hud.add_child(_big)
	_info = _label("", 24, Color(0.85, 0.97, 1.0))
	_info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_info.position += Vector2(-350, -230)
	_info.size.x = 700
	hud.add_child(_info)
	gauge = Control.new()
	gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	gauge.position += Vector2(-260, -190)
	gauge.size = Vector2(520, 70)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(_draw_gauge)
	hud.add_child(gauge)
	var end := Button.new()
	end.text = "LEAVE"
	end.position = Vector2(16, 16)
	end.pressed.connect(func(): closed.emit())
	hud.add_child(end)
	var pad: Array = [["PACE", "press"]] if game.kind == "treadmill" else ([["PRESS", "press"]] if game.kind == "bench" else [["JAB", "jab"], ["CROSS", "cross"], ["HOOK", "hook"]])
	var x := -150.0 * pad.size()
	for b: Array in pad:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(130, 110)
		btn.size = Vector2(130, 110)
		btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position += Vector2(x, -150)
		x += 150.0
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1.0, 0.55, 0.15, 0.25)
		st.border_color = Color(1.0, 0.55, 0.15)
		st.set_border_width_all(3)
		st.set_corner_radius_all(55)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_font_size_override("font_size", 22)
		var key: String = b[1]
		btn.button_down.connect(func(): held[key] = true)
		btn.button_up.connect(func(): held[key] = false)
		hud.add_child(btn)
	_result = VBoxContainer.new()
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result.position += Vector2(-200, -60)
	_result.custom_minimum_size = Vector2(400, 0)
	_result.add_theme_constant_override("separation", 10)
	_result.visible = false
	hud.add_child(_result)
	_result_text = _label("", 40, Color(0.4, 1.0, 0.55))
	_result.add_child(_result_text)
	_bars = _label("", 22, Color.WHITE)
	_result.add_child(_bars)
	var again := Button.new()
	again.text = "GO AGAIN"
	again.custom_minimum_size = Vector2(240, 54)
	again.pressed.connect(_again)
	_result.add_child(again)
	var leave := Button.new()
	leave.text = "DONE"
	leave.custom_minimum_size = Vector2(240, 54)
	leave.pressed.connect(func(): closed.emit())
	_result.add_child(leave)

## the workout's own gauge: the belt's pace scale, the bench's ring, the bag's window
func _draw_gauge() -> void:
	if game == null:
		return
	var sz := gauge.size
	match game.kind:
		"treadmill":
			var lo := 3.0
			var hi := 16.0
			var px := func(v: float) -> float: return (v - lo) / (hi - lo) * sz.x
			gauge.draw_rect(Rect2(0, 20, sz.x, 26), Color(0, 0, 0, 0.6))
			var a: float = px.call(game.target - Workout.BAND)
			var b: float = px.call(game.target + Workout.BAND)
			gauge.draw_rect(Rect2(a, 20, b - a, 26), Color(0.2, 1.0, 0.45, 0.75))
			var s: float = px.call(game.speed)
			gauge.draw_rect(Rect2(s - 3, 12, 6, 42), Color.WHITE)
		"bench":
			var c := Vector2(sz.x * 0.5, -40)
			var target_r := 30.0
			gauge.draw_arc(c, target_r, 0, TAU, 48, Color(0.2, 1.0, 0.45, 0.9), 10.0)
			var r := lerpf(120.0, target_r, clampf(game.ring, 0.0, 1.2))
			gauge.draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.9), 4.0)
		"bag":
			var f := clampf(game.call_t / Workout.WINDOW, 0.0, 1.0)
			gauge.draw_rect(Rect2(0, 24, sz.x, 18), Color(0, 0, 0, 0.6))
			gauge.draw_rect(Rect2(0, 24, sz.x * f, 18), Color(1.0, 0.6, 0.2, 0.9))

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null:
		return
	dt = minf(dt, 0.05)
	var inp := input
	if not scripted:
		inp = { "press": held.press or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_J),
			"jab": held.jab or Input.is_physical_key_pressed(KEY_J), "cross": held.cross or Input.is_physical_key_pressed(KEY_K),
			"hook": held.hook or Input.is_physical_key_pressed(KEY_L) }
	game.tick(dt, inp)
	_animate()
	_events()
	_hud()

func _animate() -> void:
	if game.kind == "treadmill" and ap:
		var run: bool = game.speed > 7.5
		_play_base("run" if run else "walk")
		ap.speed_scale = clampf(game.speed / (11.0 if run else 6.0), 0.6, 1.6)

func _events() -> void:
	for e: Dictionary in game.events:
		match String(e.type):
			"rep":
				if e.good:
					if layer:
						layer.play("press", MOVES.press)
					Sound.sfx("gym_rack", -8.0, 0.1)
				else:
					_big.text = "MISSED"
			"punch":
				if e.has("late"):
					_big.text = "TOO SLOW"
				elif layer:
					layer.play(String(e.kind), MOVES[String(e.kind)])
					if e.good:
						Sound.sfx("gym_bag", -4.0, 0.12)
			"done":
				_finish(float(e.score))
	game.events.clear()

func _hud() -> void:
	match game.kind:
		"treadmill":
			_big.text = "%.1f km/h" % game.speed
			_info.text = "TARGET %.1f · %d s LEFT · HOLD PACE TO SPEED UP" % [game.target, int(ceil(maxf(Workout.RUN_S - game.t, 0.0)))]
		"bench":
			if _big.text != "MISSED" or game.ring > 0.4:
				_big.text = "%d / %d" % [game.reps, Workout.REPS]
			_info.text = "PRESS AS THE RING MEETS THE GREEN · %d MISSES LEFT" % (Workout.MISSES - game.misses)
		"bag":
			if game.call_t > Workout.WINDOW * 0.6 or _big.text != "TOO SLOW":
				_big.text = game.call.to_upper()
			_info.text = "COMBO %d · BEST %d · %d s LEFT" % [game.combo, game.best, int(ceil(maxf(Workout.BAG_S - game.t, 0.0)))]
	gauge.queue_redraw()

func _finish(score: float) -> void:
	var skill: String = Workout.SKILL[game.kind]
	gained = Skills.train(skill, score)
	preload("res://scripts/progress/trophies.gd").note("workouts")
	if game.kind == "bag":
		Skills.train("stamina", score * 0.35)
	_result_text.text = ("+%.1f %s" % [gained, skill.to_upper()]) if gained > 0.05 else "TRAINED OUT FOR TODAY"
	_bars.text = "STAMINA %d / 100    STRENGTH %d / 100\nsprint +%.1f%% · melee +%.0f%%" % [Skills.level("stamina"), Skills.level("strength"),
		(Skills.sprint_mult() - 1.0) * 100.0, (Skills.melee_mult() - 1.0) * 100.0]
	_result.visible = true
	_big.text = "%d%%" % int(round(score * 100.0))

func _again() -> void:
	var k := game.kind
	game = Workout.new(k, game.rng.seed + 1)
	_result.visible = false
	_pose_for_kind()
