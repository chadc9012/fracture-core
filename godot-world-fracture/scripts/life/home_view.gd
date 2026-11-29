extends Control
## HOME & FAMILY (owner, Nov 28: "You can have a family anywhere"): the family home and how everyone's doing, who
## lives there, what you can do about it (ask someone close to move in, adopt, a child, the shelter), and every home
## in the world with its price — buy one, make it the family home. The rules are family.gd's; this only shows them.
## Opening it settles the days since last time (upkeep, mood) and counts as going home once a day. `closed` on BACK.

signal closed

const Family := preload("res://scripts/life/family.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Influence := preload("res://scripts/progress/influence.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const COL_W := 860.0
const ACCENT := Color(1.0, 0.72, 0.45)

var tab := "family"
var _col: VBoxContainer
var _note: Label
var _notes: Array = []

func _ready() -> void:
	var p := Gear.profile_load()
	_notes = Family.settle(p)
	var v := Family.visit(p)
	if v != "":
		_notes.append(v)
	Gear.profile_save(p)
	_build()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.04, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 24
	bar.offset_top = 16
	bar.offset_right = -24
	bar.add_theme_constant_override("separation", 14)
	add_child(bar)
	var back := Button.new()
	back.text = "✕  BACK"
	back.custom_minimum_size = Vector2(110, 44)
	back.pressed.connect(func(): closed.emit())
	bar.add_child(back)
	var title := _label("HOME & FAMILY", 700, 4, 24, UiTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	for t in [["family", "FAMILY"], ["homes", "HOMES"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(130, 44)
		var id: String = t[0]
		b.pressed.connect(func():
			tab = id
			_build())
		bar.add_child(b)
	var p := Gear.profile_load()
	bar.add_child(_label("◆ %s" % _thousands(int(p.get("nex", 0))), 700, 1, 18, UiTheme.GOLD))
	var rule := ColorRect.new()
	rule.color = UiTheme.LINE
	rule.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	rule.offset_top = 74
	rule.offset_bottom = 75
	add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 76
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_col.custom_minimum_size.x = minf(COL_W, size.x - 40.0)
	center.add_child(_col)
	_gap(14)
	_note = _label("   ".join(PackedStringArray(_notes)), 600, 0, 15, ACCENT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(_note)
	if tab == "family":
		_family(p)
	else:
		_homes(p)
	_gap(40)

## does `f(profile)` → line, saves, shows the line and rebuilds
func _act(f: Callable) -> void:
	var p := Gear.profile_load()
	var line := String(f.call(p))
	Gear.profile_save(p)
	_notes = [line]
	_build()

# --------------------------------------------------------------------------------------------- family
func _family(p: Dictionary) -> void:
	var l := Family.life(p)
	var h := Family.home(String(l.family_home))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	_col.add_child(head)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	hv.add_child(_label("THE FAMILY HOME", 700, 5, 12, UiTheme.INK_DIM))
	hv.add_child(_label("%s  ·  %s" % [String(h.name), String(h.region)], 700, 1, 22, UiTheme.INK))
	hv.add_child(_label("%s · %d of %d rooms · upkeep ◆ %d a day" % [String(h.kind).capitalize(), Family.room_used(p), int(h.rooms), Family.upkeep(p)], 500, 0, 13, UiTheme.INK_DIM))
	if not Family.members(p).is_empty():
		var mv := VBoxContainer.new()
		mv.custom_minimum_size.x = 240
		head.add_child(mv)
		mv.add_child(_label(Family.mood(p).to_upper(), 700, 3, 13, ACCENT))
		mv.add_child(_bar(float(l.happy) / 100.0, ACCENT, 6))
	_section("WHO LIVES HERE")
	if Family.members(p).is_empty():
		_col.add_child(_wrap("Just you. A family can be anyone you choose, in any home you own: ask someone you've grown close to, adopt, bring a pet home from the shelter.", UiTheme.INK_DIM))
	for m in Family.members(p):
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 46
		row.add_theme_constant_override("separation", 14)
		var icon: String = { "partner": "♥", "child": "●", "pet": "◆" }.get(String(m.role), "·")
		row.add_child(_label(icon, 700, 0, 18, ACCENT))
		var n := _label(String(m.name), 600, 0, 17, UiTheme.INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var what := ""
		match String(m.role):
			"partner": what = "partner · %s · together %d days" % [String(m.kind), Family.today() - int(m.since)]
			"child": what = ("child · %s" % ("newborn" if Family.age_of(m) == 0 else "age %d" % Family.age_of(m))) + (" · adopted" if String(m.kind) == "adopted" else "")
			"pet": what = String((Family.PETS.get(String(m.kind), {}) as Dictionary).get("name", "pet")).to_lower()
		row.add_child(_label(what, 500, 0, 14, UiTheme.INK_DIM))
		_col.add_child(row)
		_line()
	_section("GROW THE FAMILY")
	# someone close enough to ask
	var close := _close_people()
	if Family.partner(p).is_empty():
		if close.is_empty():
			_col.add_child(_wrap("Nobody's close enough to ask yet. Talk to people, run their errands: a close friend (60+) might say yes.", UiTheme.INK_DIM))
		for c in close:
			var person: Dictionary = c[0]
			var aff: int = c[1]
			var why := Family.cant_ask(p, person, aff)
			_action("Ask %s to move in" % String(person.name), "%s · close %d" % [String(person.get("job", "")), aff], why,
				func(pp): return Family.ask_to_move_in(pp, person, aff))
	_action("Have a child", "with %s" % Family.first(Family.partner(p)) if not Family.partner(p).is_empty() else "", Family.cant_have_child(p),
		func(pp): return Family.have_child(pp))
	var adopt_why := "" if Family.has_room(p) else "No room at %s." % String(h.name)
	if adopt_why == "" and int(p.get("nex", 0)) < Family.ADOPT_FEE:
		adopt_why = "◆ %d" % Family.ADOPT_FEE
	_action("Adopt a child", "the agency in Nexus City · ◆ %d · ages 2 to 12" % Family.ADOPT_FEE, adopt_why,
		func(pp): return Family.adopt(pp, 2 + (Family.life(pp).kids_named * 5) % 11))
	for kind in Family.PETS:
		var pet: Dictionary = Family.PETS[kind]
		var why := ""
		if bool(pet.land) and not bool(h.land):
			why = "needs land"
		elif int(p.get("nex", 0)) < int(pet.fee):
			why = "◆ %d" % int(pet.fee)
		var k: String = kind
		_action("Bring home a %s" % String(pet.name).to_lower(), "the shelter · ◆ %d · ◆ %d a day" % [int(pet.fee), int(pet.upkeep)], why,
			func(pp): return Family.adopt_pet(pp, k))

## people you know well enough, closest first: [[person, affinity]]
func _close_people() -> Array:
	var Memory = load("res://scripts/npc/memory.gd")
	var People = load("res://scripts/npc/people.gd")
	var s: Dictionary = Memory.load_state()
	var out: Array = []
	for id in (s.get("people", {}) as Dictionary):
		var a := int(Memory.affinity(s, String(id)))
		var person: Dictionary = People.by_id(String(id))
		if a >= 30 and not person.is_empty() and int(person.get("age", 0)) >= 18:
			out.append([person, a])
	out.sort_custom(func(x, y): return int(x[1]) > int(y[1]))
	return out.slice(0, 5)

# --------------------------------------------------------------------------------------------- homes
func _homes(p: Dictionary) -> void:
	var inf := Influence.score(p)
	_col.add_child(_wrap("Live anywhere. Buy a home with Nex — the best ones only sell to people with influence (yours: %d · %s) — and make any home you own the family home." % [inf, Influence.tier(inf)], UiTheme.INK_DIM))
	var l := Family.life(p)
	for h in Family.HOMES:
		var id := String(h.id)
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 76
		row.add_theme_constant_override("separation", 14)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(v)
		var here := String(l.family_home) == id
		v.add_child(_label(("⌂  " if here else "") + String(h.name), 700, 1, 17, ACCENT if here else UiTheme.INK))
		v.add_child(_label("%s · %s · %d rooms%s%s" % [String(h.region), String(h.kind), int(h.rooms), " · land" if bool(h.land) else "",
			(" · %d influence" % int(h.influence)) if int(h.influence) > 0 else ""], 600, 1, 12, UiTheme.INK_DIM))
		var b := _wrap(String(h.blurb), UiTheme.INK_DIM)
		b.add_theme_font_size_override("font_size", 13)
		v.add_child(b)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(190, 52)
		if here:
			btn.text = "FAMILY HOME"
			btn.disabled = true
		elif Family.owns(p, id):
			btn.text = "MAKE IT HOME"
			btn.pressed.connect(func(): _act(func(pp): return Family.move_family(pp, id)))
		else:
			var why := Family.cant_buy(p, id, inf)
			btn.text = "BUY  ◆ %s" % _thousands(int(h.price))
			btn.disabled = why != ""
			btn.tooltip_text = why
			btn.pressed.connect(func(): _act(func(pp): return Family.buy_home(pp, id)))
		row.add_child(btn)
		_col.add_child(row)
		_line()

# --------------------------------------------------------------------------------------------- parts
func _action(what: String, sub: String, why: String, f: Callable) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 52
	row.add_theme_constant_override("separation", 14)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(v)
	v.add_child(_label(what, 600, 0, 16, UiTheme.INK if why == "" else UiTheme.INK_DIM))
	if sub != "" or why != "":
		var s := _label(sub + (("  —  " if sub != "" else "") + why if why != "" else ""), 500, 0, 12, UiTheme.INK_DIM)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(s)
	var b := Button.new()
	b.text = "GO"
	b.custom_minimum_size = Vector2(90, 44)
	b.disabled = why != ""
	b.pressed.connect(func(): _act(f))
	row.add_child(b)
	_col.add_child(row)

func _label(t: String, weight: int, spacing: int, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", UiTheme.font(weight, spacing))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	return l

func _wrap(t: String, col: Color) -> Label:
	var l := _label(t, 500, 0, 14, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _bar(f: float, col: Color, h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.1))
		c.draw_rect(Rect2(Vector2.ZERO, Vector2(c.size.x * clampf(f, 0.0, 1.0), c.size.y)), col))
	return c

func _section(t: String) -> void:
	_gap(12)
	_col.add_child(_label(t, 700, 5, 13, UiTheme.INK_DIM))
	var r := ColorRect.new()
	r.color = UiTheme.LINE
	r.custom_minimum_size = Vector2(0, 1)
	_col.add_child(r)

func _line() -> void:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.06)
	r.custom_minimum_size = Vector2(0, 1)
	_col.add_child(r)

func _gap(h: float) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	_col.add_child(g)

static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
