extends HBoxContainer
## The ranked result on the Killbox end screen (The Finals' league screen, compact): the league emblem in its colour,
## the rank ("GOLD II"), a division bar that fills from where you were to where you are, the points it moved
## (+64 RP) with what made them (VICTORY +60 · ELIMINATIONS ×2 +16 · ENTRY COST −20), and RANK UP / LEAGUE UP /
## DEMOTION PROTECTED when it applies. match_summary.gd adds one when its data carries "ranked" (Ranked.play()'s result).
const Ranked := preload("res://scripts/killbox/ranked.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var result: Dictionary = {}
var _emblem: Control
var _bar: Control
var _frac := 0.0
var _col := Color.WHITE

func _ready() -> void:
	add_theme_constant_override("separation", 16)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var before := Ranked.rank(int(result.before))
	var after := Ranked.rank(int(result.after))
	_col = after.color
	_emblem = Control.new()
	_emblem.custom_minimum_size = Vector2(58, 58)
	_emblem.draw.connect(_draw_emblem)
	add_child(_emblem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.custom_minimum_size.x = 380
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	top.add_child(_label("RANKED", 700, 5, 11, UiTheme.INK_DIM))
	top.add_child(_label(String(after.name), 800, 4, 22, _col))
	var gained := int(result.gained)
	var g := _label(("%+d RP" % gained) if gained != 0 else "±0 RP", 800, 2, 20, Color(0.45, 1.0, 0.65) if gained > 0 else (Color(1.0, 0.4, 0.4) if gained < 0 else UiTheme.INK_DIM))
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(g)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 8)
	_bar.draw.connect(_draw_bar)
	col.add_child(_bar)
	var bits := PackedStringArray()
	for l in result.get("lines", []):
		bits.append("%s %+d" % [String(l[0]), int(l[1])])
	col.add_child(_label("  ·  ".join(bits), 600, 2, 12, UiTheme.INK_DIM))
	var tag := ""
	if bool(result.get("league_up", false)):
		tag = "LEAGUE UP  ·  " + String(Ranked.LEAGUES[int(after.league)].name)
	elif bool(result.get("up", false)):
		tag = "RANK UP"
	elif bool(result.get("protected", false)):
		tag = "DEMOTION PROTECTED"
	if tag != "":
		var t := PanelContainer.new()
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.add_theme_stylebox_override("panel", UiTheme.box(Color(_col.r, _col.g, _col.b, 0.18), _col, 1, Vector4(12, 4, 12, 4)))
		t.add_child(_label(tag, 800, 5, 14, _col))
		add_child(t)
	# the bar fills from the old standing to the new (from empty when the division changed)
	var start := 0.0
	if String(before.name) == String(after.name) and int(after.of) > 0:
		start = float(before.into) / float(after.of)
	var end := 1.0 if int(after.of) == 0 else float(after.into) / float(after.of)
	_frac = start
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_method(func(v: float):
		_frac = v
		_bar.queue_redraw(), start, end, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _draw_bar() -> void:
	var s := _bar.size
	_bar.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.1))
	_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(s.x * clampf(_frac, 0.0, 1.0), s.y)), _col)
	for i in range(1, 4):
		_bar.draw_line(Vector2(s.x * i / 4.0, 0), Vector2(s.x * i / 4.0, s.y), Color(0, 0, 0, 0.5), 1.0)

## a faceted diamond in the league's colour, its division pips under it
func _draw_emblem() -> void:
	var c := _emblem.size * 0.5 - Vector2(0, 4)
	var r := 22.0
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
	_emblem.draw_colored_polygon(pts, Color(_col.r, _col.g, _col.b, 0.25))
	_emblem.draw_polyline(pts + PackedVector2Array([pts[0]]), _col, 2.0, true)
	var inner := PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.44, 0), c + Vector2(0, r * 0.55), c + Vector2(-r * 0.44, 0)])
	_emblem.draw_colored_polygon(inner, _col)
	var after := Ranked.rank(int(result.after))
	if int(after.of) > 0:
		for i in 4:
			var lit: bool = i <= int(after.div)
			_emblem.draw_rect(Rect2(c.x - 15 + i * 8, c.y + r + 4, 6, 3), _col if lit else Color(1, 1, 1, 0.2))

func _label(t: String, weight: int, spacing: int, px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", UiTheme.font(weight, spacing))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
