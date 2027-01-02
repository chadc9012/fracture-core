extends Node
## The tutorial missions' teacher (tutor_rules.gd): one line at the top of the screen naming the control the stage is
## teaching, ticked off when the player does it, kept in the profile (`tutored`). The mission sets the stage
## (`set_stage`) and holds its own next step while `holding()` is true. `sampler` returns what the controls are doing this
## frame without taking any press; the node runs ahead of the mission's own step (process_priority) so a press is seen
## before it is spent.
const Rules := preload("res://scripts/front/tutor_rules.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const GAP_S := 1.0           # a beat after a tick before the next lesson shows

var sampler: Callable        # -> Dictionary (tutor_rules keys)
var touch_check: Callable    # -> bool: the touch wording
var skip: Array = []         # lessons this session can't teach
var stage := ""
var done: Array = []
var _label: Label
var _waited := 0.0
var _gap := 0.6
var _shown := ""

## every lesson down as done in the profile (the play tests drive the story without pressing the controls)
static func mark_all_done() -> void:
	var p := Gear.profile_load()
	p["tutored"] = Rules.LESSONS.keys()
	Gear.profile_save(p)

static func attach(host: Node, parent: Control, sample: Callable, touch: Callable) -> Node:
	var t: Node = (load("res://scripts/front/tutor.gd") as GDScript).new()
	t.sampler = sample
	t.touch_check = touch
	t.done = (Gear.profile_load().get("tutored", []) as Array).duplicate()
	t.process_priority = -100
	host.add_child(t)
	t._build(parent)
	return t

func _build(parent: Control) -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.85, 0.97, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.12, 0.95))
	_label.add_theme_constant_override("outline_size", 8)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.offset_left = -440.0
	_label.offset_right = 440.0
	_label.offset_top = 118.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	parent.add_child(_label)

## a new stage (a mission phase or chapter id); "" = none (nothing shown, nothing held)
func set_stage(s: String) -> void:
	if s == stage:
		return
	stage = s
	_waited = 0.0
	_shown = ""
	_gap = 0.6
	if _label:
		_label.visible = false

## the mission's next step waits while this is true
func holding() -> bool:
	return stage != "" and not Rules.stage_clear(stage, done, _waited, skip)

## the lesson on screen, "" when none (tests, captures)
func showing() -> String:
	return _shown

func _save(id: String) -> void:
	var p := Gear.profile_load()
	p["tutored"] = done
	# the street's coach (front/coach.gd) need not teach this one again
	if Rules.COACH.has(id):
		var c: Array = p.get("coached", [])
		if not c.has(Rules.COACH[id]):
			c.append(Rules.COACH[id])
		p["coached"] = c
	Gear.profile_save(p)

func _process(dt: float) -> void:
	if stage == "" or _label == null or not is_instance_valid(_label):
		return
	var id := Rules.next(stage, done, skip)
	if id == "":
		if _gap <= 0.0:
			_label.visible = false
		_gap -= dt
		return
	if _gap > 0.0:
		_gap -= dt
		return
	if id != _shown:
		_shown = id
		_waited = 0.0
		_label.text = Rules.text(id, bool(touch_check.call()) if touch_check.is_valid() else false)
		_label.visible = true
	_waited += dt
	var sample: Dictionary = sampler.call() if sampler.is_valid() else {}
	if Rules.complete(id, sample) or _waited >= Rules.WAIT_MAX:
		if Rules.complete(id, sample):
			done.append(id)
			_save(id)
			_label.text = "✓  " + _label.text.split("  ·  ")[0]
		else:
			# let the stage go on, untaught: the lesson shows again next time this stage comes
			_label.visible = false
			skip.append(id)
		_gap = GAP_S
		_shown = ""
