extends Node
## The first-hour coach (coach_rules.gd): one line at the top of the screen naming the next control, ticked off when the
## player does it, remembered in the profile (`coached`). A SKIP chip ends the lessons for good. Reads the touch controls'
## flags without consuming them; runs ahead of the scene's own step so a press is seen before it is taken.
const Rules := preload("res://scripts/front/coach_rules.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const GAP_S := 1.1          # a pause after a lesson before the next one shows
const SKIP_AFTER_S := 40.0  # the skip chip appears once a lesson has waited this long

var controls: Control
var done: Array = []
var _label: Label
var _skip: Button
var _gap := 1.6
var _shown := ""
var _waited := 0.0
var _finished := false

static func attach(host: Node, ctl: Control) -> Node:
	var p := Gear.profile_load()
	if bool(p.get("coach_off", false)) or (p.get("coached", []) as Array).size() >= Rules.LESSONS.size():
		return null
	var c: Node = (load("res://scripts/front/coach.gd") as GDScript).new()
	c.controls = ctl
	c.done = (p.get("coached", []) as Array).duplicate()
	c.process_priority = -100
	host.add_child(c)
	c._build()
	return c

func _build() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.85, 0.97, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.12, 0.95))
	_label.add_theme_constant_override("outline_size", 8)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.offset_left = -420.0
	_label.offset_right = 420.0
	_label.offset_top = 70.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	controls.add_child(_label)
	_skip = Button.new()
	_skip.text = "SKIP LESSONS"
	_skip.add_theme_font_size_override("font_size", 16)
	_skip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_skip.offset_left = -90.0
	_skip.offset_right = 90.0
	_skip.offset_top = 112.0
	_skip.visible = false
	_skip.pressed.connect(skip_all)
	controls.add_child(_skip)

func skip_all() -> void:
	done = Rules.all_ids()
	_save()
	_finish()

func _finish() -> void:
	_finished = true
	if _label:
		_label.visible = false
	if _skip:
		_skip.visible = false

func _save() -> void:
	var p := Gear.profile_load()
	p["coached"] = done
	Gear.profile_save(p)

## what the controls are doing right now, read without taking any press
func sample() -> Dictionary:
	var c = controls
	return {
		"move": c.move, "look": c.look_delta, "jump": c._jump, "sprint": c.sprint or c._sprint_held, "fire": c.fire,
		"ads": c._ads_on, "reload": c._reload, "dodge": c._dodge, "melee": c._melee, "ability": c._ability >= 0,
		"cover": c._cover_was,
	}

func _process(dt: float) -> void:
	if _finished or controls == null or not is_instance_valid(controls):
		return
	var lesson := Rules.next(done)
	if lesson.is_empty():
		_finish()
		return
	if _gap > 0.0:
		_gap -= dt
		return
	var touch: bool = bool(controls.touch_ui)
	if String(lesson.id) != _shown:
		_shown = String(lesson.id)
		_waited = 0.0
		_label.text = Rules.text(lesson, touch)
		_label.visible = true
		_skip.visible = false
	_waited += dt
	if _waited > SKIP_AFTER_S:
		_skip.visible = true
	if Rules.complete(lesson, sample()):
		done.append(String(lesson.id))
		_save()
		_label.text = "✓  " + _label.text.split("  ·  ")[0]
		_gap = GAP_S
		_shown = ""
		_label.visible = true
