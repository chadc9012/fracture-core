extends Control
## EMPIRE (owner, Nov 28: "start a business or a gang … join or start a Fraction"): three tabs over empire.gd —
## BUSINESSES (every one in the world: buy, collect the till, expand; heat on the off-the-books ones), CREW (found
## your gang, hire, take turf in a turf war, tribute) and FACTIONS (join the Controllers, the Breakers or the
## Resonants, tithe, leave — or found your own). Opening it brings the tills, the standing and the tribute up to date.

signal closed

const Empire := preload("res://scripts/life/empire.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Influence := preload("res://scripts/progress/influence.gd")
## (main has no ui_theme.gd yet: the panel carries its own colours)
const INK := Color(0.92, 0.94, 0.97)
const INK_DIM := Color(0.6, 0.65, 0.75)
const GOLD := Color(0.95, 0.8, 0.4)
const LINE_COL := Color(1, 1, 1, 0.18)
const COL_W := 880.0
const ACCENT := Color(0.55, 0.9, 0.75)
const HEAT := Color(1.0, 0.45, 0.35)
const CREW_COL := { "crimson": Color(0.9, 0.2, 0.25), "cyan": Color(0.3, 0.9, 1.0), "violet": Color(0.7, 0.45, 1.0),
	"gold": Color(1.0, 0.8, 0.3), "lime": Color(0.6, 1.0, 0.35), "white": Color(0.95, 0.95, 0.95) }

var tab := "biz"
var _col: VBoxContainer
var _notes: Array = []
var _crew_color := "crimson"

func _ready() -> void:
	var p := Gear.profile_load()
	Empire.accrue(p)
	Empire.accrue_standing(p)
	var t := Empire.collect_tribute(p)
	if t != "":
		_notes.append(t)
	Gear.profile_save(p)
	_build()

func _power() -> float:
	var p := Gear.profile_load()
	return Gear.operator_power(Gear.load_save(), Progression.level_for(int(p.get("xp", 0))))

func _build() -> void:
	for c in get_children():
		c.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.035, 0.035, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 24
	bar.offset_top = 16
	bar.offset_right = -24
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var back := Button.new()
	back.text = "✕  BACK"
	back.custom_minimum_size = Vector2(110, 44)
	back.pressed.connect(func(): closed.emit())
	bar.add_child(back)
	var title := _label("EMPIRE", 700, 4, 24, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	for t in [["biz", "BUSINESSES"], ["crew", "CREW"], ["faction", "FACTIONS"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(140, 44)
		var id: String = t[0]
		b.pressed.connect(func():
			tab = id
			_notes = []
			_build())
		bar.add_child(b)
	var p := Gear.profile_load()
	bar.add_child(_label("◆ %s" % _thousands(int(p.get("nex", 0))), 700, 1, 18, GOLD))
	var rule := ColorRect.new()
	rule.color = LINE_COL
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
	_gap(12)
	if not _notes.is_empty():
		var n := _label("   ".join(PackedStringArray(_notes)), 600, 0, 15, ACCENT)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_col.add_child(n)
	match tab:
		"biz": _businesses(p)
		"crew": _crew(p)
		_: _factions(p)
	_gap(40)

func _act(f: Callable) -> void:
	var p := Gear.profile_load()
	var r: Variant = f.call(p)
	Gear.profile_save(p)
	_notes = r if r is Array else [String(r)]
	_build()

# --------------------------------------------------------------------------------------------- businesses
func _businesses(p: Dictionary) -> void:
	var inf := Influence.score(p)
	var owned: Dictionary = Empire.state(p).biz
	var daily := 0
	var waiting := 0
	for id in owned:
		daily += Empire.income(p, String(id))
		waiting += int((owned[id] as Dictionary).till)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_col.add_child(head)
	var hl := _label(("%d businesses · ◆ %s a day · ◆ %s waiting in the tills" % [owned.size(), _thousands(daily), _thousands(waiting)]) if not owned.is_empty() else "Buy a business and it earns while you're out. The tills hold three days; the off-the-books ones pay more and draw the police.", 600, 0, 14, INK if not owned.is_empty() else INK_DIM)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(hl)
	if waiting > 0:
		var all := Button.new()
		all.text = "COLLECT ALL"
		all.custom_minimum_size = Vector2(150, 44)
		all.pressed.connect(func(): _act(func(pp): return Empire.collect_all(pp)))
		head.add_child(all)
	for owned_first in [true, false]:
		_section("YOURS" if owned_first else "FOR SALE")
		for b in Empire.BUSINESSES:
			var id := String(b.id)
			if Empire.owns(p, id) != owned_first:
				continue
			var row := HBoxContainer.new()
			row.custom_minimum_size.y = 70
			row.add_theme_constant_override("separation", 12)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_child(v)
			var off := not bool(b.legal)
			v.add_child(_label(String(b.name) + ("   OFF THE BOOKS" if off else ""), 700, 1, 16, INK))
			if owned_first:
				var s: Dictionary = owned[id]
				v.add_child(_label("%s · %s · level %d · ◆ %d a day · till ◆ %d%s" % [String(b.region), String(b.kind), int(s.level), Empire.income(p, id), int(s.till),
					("  ·  HEAT %d / %d" % [int(s.heat), int(Empire.RAID_HEAT)]) if off else ""], 600, 1, 12, HEAT if off and float(s.heat) >= Empire.RAID_HEAT * 0.7 else INK_DIM))
			else:
				v.add_child(_label("%s · %s · ◆ %d a day%s" % [String(b.region), String(b.kind), int(b.income), (" · %d influence" % int(b.influence)) if int(b.influence) > 0 else ""], 600, 1, 12, INK_DIM))
				var bl := _label(String(b.blurb), 500, 0, 13, INK_DIM)
				bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(bl)
			if owned_first:
				var col := Button.new()
				col.text = "COLLECT"
				col.custom_minimum_size = Vector2(120, 48)
				col.disabled = int((owned[id] as Dictionary).till) <= 0
				col.pressed.connect(func(): _act(func(pp): return Empire.collect(pp, id)))
				row.add_child(col)
				var up := Button.new()
				var cost := Empire.upgrade_cost(p, id)
				up.text = "MAXED" if cost < 0 else "EXPAND ◆ %s" % _thousands(cost)
				up.custom_minimum_size = Vector2(160, 48)
				up.disabled = cost < 0 or int(p.get("nex", 0)) < cost
				up.pressed.connect(func(): _act(func(pp): return Empire.upgrade(pp, id)))
				row.add_child(up)
			else:
				var buy := Button.new()
				var why := Empire.cant_buy(p, id, inf)
				buy.text = "BUY  ◆ %s" % _thousands(int(b.price))
				buy.tooltip_text = why
				buy.disabled = why != ""
				buy.custom_minimum_size = Vector2(170, 48)
				buy.pressed.connect(func(): _act(func(pp): return Empire.buy(pp, id)))
				row.add_child(buy)
			_col.add_child(row)
			_line()

# --------------------------------------------------------------------------------------------- crew
func _crew(p: Dictionary) -> void:
	var c := Empire.crew(p)
	var power := _power()
	if c.is_empty():
		_section("START A CREW")
		_col.add_child(_wrap("Your own gang: a name, a colour, people who answer to you. Take the city district by district — turf pays tribute every day and cools the heat on your businesses there. ◆ %d to set up, %d influence to be taken seriously." % [Empire.FOUND_CREW, Empire.FOUND_CREW_INFLUENCE], INK_DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_col.add_child(row)
		var name_box := LineEdit.new()
		name_box.placeholder_text = "Crew name"
		name_box.max_length = 24
		name_box.custom_minimum_size = Vector2(300, 48)
		row.add_child(name_box)
		for cname in Empire.COLORS:
			var sw := Button.new()
			sw.toggle_mode = true
			sw.button_pressed = cname == _crew_color
			sw.custom_minimum_size = Vector2(48, 48)
			sw.add_theme_stylebox_override("normal", _box(CREW_COL[cname] * Color(1, 1, 1, 0.5), CREW_COL[cname], 1, Vector4(0, 0, 0, 0)))
			sw.add_theme_stylebox_override("pressed", _box(CREW_COL[cname], Color.WHITE, 3, Vector4(0, 0, 0, 0)))
			var cn: String = cname
			sw.pressed.connect(func():
				_crew_color = cn
				for x in row.get_children():
					if x is Button and x != sw and x.toggle_mode:
						x.button_pressed = false)
			row.add_child(sw)
		var why := Empire.cant_found_crew(p)
		var go := Button.new()
		go.text = "FOUND IT"
		go.custom_minimum_size = Vector2(140, 48)
		go.disabled = why != ""
		go.pressed.connect(func(): _act(func(pp): return Empire.found_crew(pp, name_box.text, _crew_color)))
		row.add_child(go)
		if why != "":
			_col.add_child(_wrap(why, HEAT))
		return
	var col: Color = CREW_COL.get(String(c.color), ACCENT)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_col.add_child(head)
	var sw := ColorRect.new()
	sw.color = col
	sw.custom_minimum_size = Vector2(10, 52)
	head.add_child(sw)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	hv.add_child(_label(String(c.name).to_upper(), 800, 4, 24, col))
	var trib := 0
	for t in c.turf:
		trib += Empire.tribute_of(p, String(t))
	hv.add_child(_label("%d muscle (room for %d) · %d turf · ◆ %d a day in tribute · strength %d" % [int(c.muscle), Empire.muscle_cap(p), (c.turf as Array).size(), trib, Empire.strength(p, power)], 600, 1, 13, INK_DIM))
	var hire := Button.new()
	hire.text = "HIRE  ◆ %d" % Empire.MUSCLE_COST
	hire.custom_minimum_size = Vector2(150, 48)
	hire.disabled = int(c.muscle) >= Empire.muscle_cap(p) or int(p.get("nex", 0)) < Empire.MUSCLE_COST
	hire.pressed.connect(func(): _act(func(pp): return Empire.hire(pp)))
	head.add_child(hire)
	var region := ""
	for t in Empire.TURF:
		if String(t.region) != region:
			region = String(t.region)
			_section(region.to_upper())
		var id := String(t.id)
		var mine := (c.turf as Array).has(id)
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 50
		row.add_theme_constant_override("separation", 12)
		var n := _label(("■  " if mine else "") + String(t.name), 700, 1, 16, col if mine else INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var def := int(t.defense) * (0.75 if Empire.holds_in(p, String(t.region)) else 1.0)
		row.add_child(_label("◆ %d a day" % Empire.tribute_of(p, id) + ("" if mine else "  ·  defended %d" % int(def)), 600, 1, 13, INK_DIM))
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 42)
		if mine:
			b.text = "YOURS"
			b.disabled = true
		else:
			b.text = "TURF WAR"
			b.tooltip_text = "your strength %d against %d" % [Empire.strength(p, power), int(def)]
			b.pressed.connect(func(): _act(func(pp): return Empire.take_turf(pp, id, power)))
		row.add_child(b)
		_col.add_child(row)
		_line()

# --------------------------------------------------------------------------------------------- factions
func _factions(p: Dictionary) -> void:
	var mine := Empire.faction(p)
	if mine != "":
		var e := Empire.state(p)
		_section("YOUR FACTION")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_col.add_child(row)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(_label(Empire.faction_name(p).to_upper(), 800, 4, 22, ACCENT))
		if mine == "own":
			v.add_child(_label("Founder · your crew's tribute rises by half · a power of your own", 600, 1, 13, INK_DIM))
		else:
			var r := Empire.rank_of(int(e.standing))
			var nxt := -1 if r + 1 >= Empire.RANK_AT.size() else int(Empire.RANK_AT[r + 1])
			v.add_child(_label("%s · standing %d%s · %s" % [Empire.rank_name(p), int(e.standing), "" if nxt < 0 else " (%d to %s)" % [nxt - int(e.standing), String(Empire.FACTIONS[mine].ranks[r + 1])], String(Empire.FACTIONS[mine].perk)], 600, 1, 13, INK_DIM))
			var t := Button.new()
			t.text = "TITHE  ◆ %d" % Empire.TITHE
			t.custom_minimum_size = Vector2(150, 48)
			t.disabled = int(p.get("nex", 0)) < Empire.TITHE
			t.pressed.connect(func(): _act(func(pp): return Empire.tithe(pp)))
			row.add_child(t)
		var lv := Button.new()
		lv.text = "DISSOLVE" if mine == "own" else "LEAVE"
		lv.custom_minimum_size = Vector2(120, 48)
		lv.pressed.connect(func():
			if not lv.text.begins_with("SURE"):
				lv.text = "SURE? TAP AGAIN"
				return
			_act(func(pp): return Empire.leave(pp)))
		row.add_child(lv)
	_section("THE POWERS OF THE FRACTURE")
	for f in Empire.FACTIONS:
		var d: Dictionary = Empire.FACTIONS[f]
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 74
		row.add_theme_constant_override("separation", 14)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(v)
		v.add_child(_label(String(d.name), 700, 2, 17, ACCENT if mine == f else INK))
		v.add_child(_label("“%s”" % String(d.line), 500, 0, 13, INK))
		v.add_child(_label("Perk: %s · ranks %s%s" % [String(d.perk), " → ".join(PackedStringArray(d.ranks)),
			"  ·  you sided with them at Mission 5" if String(p.get("a05_choice", "")) == String(d.story) else ""], 500, 0, 12, INK_DIM))
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 48)
		var fid: String = f
		if mine == f:
			b.text = "MEMBER"
			b.disabled = true
		else:
			b.text = "JOIN" if mine == "" else "SWITCH"
			b.disabled = mine == "own"
			b.tooltip_text = "" if mine == "" else "Switching starts your standing over"
			b.pressed.connect(func(): _act(func(pp): return Empire.join(pp, fid)))
		row.add_child(b)
		_col.add_child(row)
		_line()
	if mine != "own":
		_section("FOUND YOUR OWN")
		_col.add_child(_wrap("Turn your crew into a fourth power. It takes %d turf, %d influence (FEARED) and ◆ %s. Your tribute rises by half." % [Empire.FOUND_FACTION_TURF, Empire.FOUND_FACTION_INFLUENCE, _thousands(Empire.FOUND_FACTION)], INK_DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_col.add_child(row)
		var name_box := LineEdit.new()
		name_box.placeholder_text = String(Empire.crew(p).get("name", "Faction name"))
		name_box.max_length = 28
		name_box.custom_minimum_size = Vector2(340, 48)
		row.add_child(name_box)
		var why := Empire.cant_found_faction(p)
		var go := Button.new()
		go.text = "FOUND A FACTION"
		go.custom_minimum_size = Vector2(190, 48)
		go.disabled = why != ""
		go.pressed.connect(func(): _act(func(pp): return Empire.found_faction(pp, name_box.text)))
		row.add_child(go)
		if why != "":
			_col.add_child(_wrap(why, HEAT))

# --------------------------------------------------------------------------------------------- parts
func _label(t: String, weight: int, spacing: int, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	return l

func _wrap(t: String, col: Color) -> Label:
	var l := _label(t, 500, 0, 14, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _section(t: String) -> void:
	_gap(12)
	_col.add_child(_label(t, 700, 5, 13, INK_DIM))
	var r := ColorRect.new()
	r.color = LINE_COL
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

static func _box(bg: Color, border: Color, w: int, _pad: Vector4) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(w)
	return b

static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
