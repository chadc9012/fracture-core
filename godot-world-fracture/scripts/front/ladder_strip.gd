extends RefCounted
## The ladder on screen (progress/ladder.gd): `next_line` is the one "NEXT · ..." label; `strip` adds the three track bars
## under it (STORY, GEAR, STANDING). Used on the title card and at the top of the Director.
const Ladder := preload("res://scripts/progress/ladder.gd")
const GOLD := Color(0.96, 0.82, 0.4)
const CYAN := Color(0.45, 0.85, 1.0)

static func next_line(p: Dictionary, gear: Dictionary, story_line: String, size := 13) -> Label:
	var nx := Ladder.next_step(p, gear, story_line)
	var l := Label.new()
	l.name = "NextStep"
	l.text = "NEXT  ·  %s" % String(nx.label)
	l.tooltip_text = String(nx.where)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD if String(nx.kind) in ["claim", "finish"] else CYAN)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func strip(p: Dictionary, gear: Dictionary, op_power: float, zones: Array, story_line: String, story_total := 0) -> Control:
	var box := VBoxContainer.new()
	box.name = "Ladder"
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(next_line(p, gear, story_line, 15))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	for t in Ladder.tracks(p, op_power, zones, story_total):
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 1)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Label.new()
		l.text = "%s  ·  %s" % [String(t.label), String(t.line)]
		l.add_theme_font_size_override("font_size", 11)
		l.modulate = Color(0.75, 0.82, 0.95)
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(l)
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = float(t.frac)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(bar)
		row.add_child(c)
	return box
