extends SceneTree
## Builds the game's one global Theme (owner, Dec 25 18:21, his HUD & menu guide) and saves it to res://ui/game_theme.tres,
## which project.godot sets as gui/theme/custom — every Button, Panel, Label, slider and tab strip in every view inherits
## it unless the view styles its own. His values:
##   panels / cards  fill Color(0.05, 0.07, 0.11, 0.72), 1 px border Color(1, 1, 1, 0.14), corner radius 3
##   buttons         the same card; hover a brighter fill, hover / focus / pressed a 2 px bottom accent bar
##   text            off-white #F4F7FB with a soft dark drop shadow; one accent, cyan #2CE6FF
##   tabs            panel StyleBoxEmpty; unselected transparent, margins 20 / 10, muted Color(0.70, 0.74, 0.80, 0.85);
##                   selected Color(1, 1, 1, 0.05) with a 2 px #2CE6FF underline and #F4F7FB; hovered Color(1, 1, 1, 0.08)
##   divider         1 px Color(1, 1, 1, 0.12)
## Fonts (SIL OFL, ui/fonts): Inter for text, Rajdhani for headers and HUD numbers (type variations HeaderLabel, HudValue).
## Run: godot --headless --path . -s tools/make_theme.gd

const INK := Color("#F4F7FB")
const ACCENT := Color("#2CE6FF")
const CARD := Color(0.05, 0.07, 0.11, 0.72)
const EDGE := Color(1, 1, 1, 0.14)

func _box(fill: Color, border := EDGE, bottom := 1, radius := 3, mx := 14.0, my := 8.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.border_width_left = 1
	b.border_width_right = 1
	b.border_width_top = 1
	b.border_width_bottom = bottom
	b.set_corner_radius_all(radius)
	b.content_margin_left = mx
	b.content_margin_right = mx
	b.content_margin_top = my
	b.content_margin_bottom = my
	b.anti_aliasing = true
	return b

func _font(path: String, fallback: Font) -> FontFile:
	var f: FontFile = load(path)
	f.fallbacks = [fallback]
	return f

func _initialize() -> void:
	var sys := SystemFont.new()          # symbols the Latin subsets lack (▶ · ← ✚ ⚠ …) come from the system's own fonts
	sys.font_names = PackedStringArray(["sans-serif"])
	var body := _font("res://ui/fonts/Inter-Regular.woff2", sys)
	var head := _font("res://ui/fonts/Rajdhani-SemiBold.woff2", sys)
	var head_b := _font("res://ui/fonts/Rajdhani-Bold.woff2", sys)
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 18
	# panels / cards
	for ty in ["Panel", "PanelContainer"]:
		t.set_stylebox("panel", ty, _box(CARD, EDGE, 1, 3, 16.0, 12.0))
	t.set_stylebox("panel", "PopupPanel", _box(Color(0.04, 0.05, 0.08, 0.94)))
	t.set_stylebox("panel", "PopupMenu", _box(Color(0.04, 0.05, 0.08, 0.96)))
	# buttons (and what inherits from them)
	for ty in ["Button", "OptionButton", "MenuButton", "CheckButton", "CheckBox"]:
		var ns := _box(CARD)
		var hv := _box(Color(0.10, 0.13, 0.18, 0.85), EDGE, 2)
		hv.border_color = Color(ACCENT, 0.7)
		var pr := _box(Color(0.06, 0.15, 0.19, 0.92), ACCENT, 2)
		var fo := StyleBoxFlat.new()
		fo.draw_center = false
		fo.border_color = ACCENT
		fo.border_width_bottom = 2
		fo.border_width_left = 1
		fo.border_width_right = 1
		fo.border_width_top = 1
		fo.set_corner_radius_all(3)
		var di := _box(Color(0.05, 0.07, 0.11, 0.4), Color(1, 1, 1, 0.06))
		if ty in ["CheckButton", "CheckBox"]:
			ns = _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, 6.0, 6.0)
			hv = _box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 3, 6.0, 6.0)
			pr = ns
		t.set_stylebox("normal", ty, ns)
		t.set_stylebox("hover", ty, hv)
		t.set_stylebox("pressed", ty, pr)
		t.set_stylebox("hover_pressed", ty, pr)
		t.set_stylebox("focus", ty, fo)
		t.set_stylebox("disabled", ty, di)
		t.set_color("font_color", ty, INK)
		t.set_color("font_hover_color", ty, Color.WHITE)
		t.set_color("font_pressed_color", ty, ACCENT)
		t.set_color("font_hover_pressed_color", ty, ACCENT)
		t.set_color("font_focus_color", ty, Color.WHITE)
		t.set_color("font_disabled_color", ty, Color(INK, 0.35))
	# labels: off-white with a soft drop shadow (readable over a sunlit street)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_type_variation("HeaderLabel", "Label")
	t.set_font("font", "HeaderLabel", head_b)
	t.set_font_size("font_size", "HeaderLabel", 40)
	t.set_type_variation("HudValue", "Label")
	t.set_font("font", "HudValue", head)
	t.set_font_size("font_size", "HudValue", 28)
	# tab strip: the underline headers
	t.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	var tu := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 20.0, 10.0)
	var ts := _box(Color(1, 1, 1, 0.05), ACCENT, 2, 0, 20.0, 10.0)
	ts.border_width_left = 0; ts.border_width_right = 0; ts.border_width_top = 0
	var th := _box(Color(1, 1, 1, 0.08), Color(ACCENT, 0.4), 2, 0, 20.0, 10.0)
	th.border_width_left = 0; th.border_width_right = 0; th.border_width_top = 0
	for ty in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_unselected", ty, tu)
		t.set_stylebox("tab_selected", ty, ts)
		t.set_stylebox("tab_hovered", ty, th)
		t.set_stylebox("tab_focus", ty, StyleBoxEmpty.new())
		t.set_stylebox("tabbar_background", ty, StyleBoxEmpty.new())
		t.set_color("font_unselected_color", ty, Color(0.70, 0.74, 0.80, 0.85))
		t.set_color("font_selected_color", ty, INK)
		t.set_color("font_hovered_color", ty, Color.WHITE)
		t.set_font("font", ty, head)
		t.set_font_size("font_size", ty, 22)
	# divider
	var sep := StyleBoxLine.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_stylebox("separator", "VSeparator", sep)
	# sliders and bars
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.14)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	track.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	fill.set_corner_radius_all(2)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_stylebox("background", "ProgressBar", _box(Color(0.05, 0.07, 0.11, 0.72), EDGE, 1, 2, 0.0, 0.0))
	var pf := StyleBoxFlat.new()
	pf.bg_color = ACCENT
	pf.set_corner_radius_all(2)
	t.set_stylebox("fill", "ProgressBar", pf)
	t.set_color("font_color", "ProgressBar", INK)
	# text fields
	t.set_stylebox("normal", "LineEdit", _box(Color(0.03, 0.04, 0.07, 0.8)))
	t.set_stylebox("focus", "LineEdit", _box(Color(0.03, 0.04, 0.07, 0.9), ACCENT, 2))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", ACCENT)
	var err := ResourceSaver.save(t, "res://ui/game_theme.tres")
	print("theme saved: ", error_string(err))
	quit(0 if err == OK else 1)
