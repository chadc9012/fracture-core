extends CanvasLayer
## The trophy pop-up, PlayStation-style (owner, Dec 25): a dark card sliding in at the top of the screen — the trophy's cup in
## its grade's colour (bronze / silver / gold / platinum), "You've earned a trophy", its name and what it paid — with a chime,
## one at a time from trophies.gd `pending`, over everything (main.gd adds it once). `screen()` builds the TROPHIES list.

const Trophies := preload("res://scripts/progress/trophies.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const SHOW_S := 4.2

var _card: PanelContainer
var _cup: Control
var _head: Label
var _name: Label
var _pay: Label
var _t := 0.0
var _grade := "bronze"
var shown: Array = []       # ids shown (tests)

func _ready() -> void:
	layer = 90
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.94)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_card.add_theme_stylebox_override("panel", sb)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.position = Vector2(-220, -120)
	_card.custom_minimum_size = Vector2(440, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_card.add_child(row)
	_cup = Control.new()
	_cup.custom_minimum_size = Vector2(54, 54)
	_cup.draw.connect(_draw_cup)
	row.add_child(_cup)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	_head = _label(13, Color(0.75, 0.78, 0.82))
	_head.text = "You've earned a trophy"
	col.add_child(_head)
	_name = _label(20, Color.WHITE)
	col.add_child(_name)
	_pay = _label(13, Color(0.6, 0.9, 0.7))
	col.add_child(_pay)
	_card.visible = false

func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## the cup: a chalice in the grade's colour on a dark disc, a highlight down its bowl
func _draw_cup() -> void:
	var c: Color = Trophies.GRADE_COLOR.get(_grade, Color.WHITE)
	var s := _cup.size
	var o := s * 0.5
	_cup.draw_circle(o, s.x * 0.5, Color(0, 0, 0, 0.5))
	var bowl := PackedVector2Array([o + Vector2(-14, -15), o + Vector2(14, -15), o + Vector2(10, 2), o + Vector2(3, 7), o + Vector2(-3, 7), o + Vector2(-10, 2)])
	_cup.draw_colored_polygon(bowl, c)
	_cup.draw_rect(Rect2(o + Vector2(-2.5, 7), Vector2(5, 7)), c)
	_cup.draw_rect(Rect2(o + Vector2(-9, 14), Vector2(18, 4)), c)
	_cup.draw_arc(o + Vector2(-14, -9), 5.0, PI * 0.5, PI * 1.5, 10, c, 2.5)
	_cup.draw_arc(o + Vector2(14, -9), 5.0, -PI * 0.5, PI * 0.5, 10, c, 2.5)
	_cup.draw_line(o + Vector2(-8, -12), o + Vector2(-5, 2), Color(1, 1, 1, 0.45), 2.0)

func _process(dt: float) -> void:
	if _t > 0.0:
		_t -= dt
		var k := clampf(minf(SHOW_S - _t, _t) / 0.35, 0.0, 1.0)      # slide in, hold, slide out
		_card.position.y = lerpf(-120.0, 18.0, ease(k, -2.0))
		if _t <= 0.0:
			_card.visible = false
		return
	if Trophies.pending.is_empty():
		return
	var e: Dictionary = Trophies.pending.pop_front()
	_grade = String(e.grade)
	_name.text = String(e.name)
	_head.text = "You've earned a %s trophy" % _grade if _grade != "platinum" else "You've earned the PLATINUM trophy"
	_pay.text = "+%d Nex" % int(e.nex) + (("  ·  title: " + String(e.title)) if String(e.title) != "" else "")
	_cup.queue_redraw()
	_card.visible = true
	_t = SHOW_S
	shown.append(String(e.id))
	Sound.sfx("trophy", -4.0, 0.0)

## the TROPHIES list: progress and grade counts on top, then every trophy — earned ones with their date, hidden ones as
## "Hidden trophy" until they pop
static func screen(p: Dictionary) -> Control:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	var pr := Trophies.progress(p)
	var top := Label.new()
	top.text = "TROPHIES  %d / %d   ·   PLATINUM %d  GOLD %d  SILVER %d  BRONZE %d" % [pr.earned, pr.all, pr.platinum, pr.gold, pr.silver, pr.bronze]
	top.add_theme_font_size_override("font_size", 18)
	root.add_child(top)
	var bar := ProgressBar.new()
	bar.max_value = maxf(float(pr.all), 1.0)
	bar.value = float(pr.earned)
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	root.add_child(bar)
	var got := Trophies.earned(p)
	for t in Trophies.list():
		var id := String(t[0])
		var have := got.has(id)
		var l := Label.new()
		var grade := String(t[3])
		var hidden := bool(t[4]) and not have
		l.text = ("● " if have else "○ ") + ("Hidden trophy" if hidden else String(t[1])) + "   [" + grade.to_upper() + "]" + \
			("" if hidden else "\n    " + String(t[2])) + ("\n    earned " + Time.get_date_string_from_unix_time(int(got[id])) if have else "")
		l.add_theme_color_override("font_color", (Trophies.GRADE_COLOR[grade] as Color) if have else Color(0.6, 0.62, 0.66))
		root.add_child(l)
	return root
