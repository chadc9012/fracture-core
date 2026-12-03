extends Control
## The LIFE panel (life.gd): the sandbox's four ventures on tabs — BUSINESSES, CREW, FAMILY, FACTION — with your influence
## and Nex on top, a COLLECT ALL, and every action saved to the profile at once. Opens from the street bar's LIFE button
## and the globe dock; `closed` on BACK.

signal closed

const Life := preload("res://scripts/progress/life.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const People := preload("res://scripts/npc/people.gd")

const TABS := ["BUSINESSES", "CREW", "FAMILY", "FACTION"]
const GOLD := Color(0.95, 0.82, 0.4)
const DIM := Color(0.62, 0.67, 0.76)
const CYAN := Color(0.35, 0.92, 1.0)

var p: Dictionary
var tab := "BUSINESSES"
var _box: VBoxContainer
var _top: Label
var _msg: Label
var _tabs := {}
var _crew_name := ""
var _crew_colour := "crimson"
var _faction_name := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	p = Gear.profile_load()
	Life.state(p)
	_crew_name = Life.CREW_NAMES[absi(hash(str(p.get("callsign", "x")))) % Life.CREW_NAMES.size()]
	_faction_name = Life.FACTION_NAMES[absi(hash(str(p.get("callsign", "y")))) % Life.FACTION_NAMES.size()]
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.06, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var back := Button.new()
	back.text = "← BACK"
	back.position = Vector2(16, 14)
	back.pressed.connect(func(): Gear.profile_save(p); closed.emit())
	add_child(back)
	var title := Label.new()
	title.text = "LIFE"
	title.position = Vector2(130, 14)
	title.add_theme_font_size_override("font_size", 26)
	add_child(title)
	_top = Label.new()
	_top.position = Vector2(210, 22)
	_top.add_theme_font_size_override("font_size", 16)
	_top.modulate = CYAN
	add_child(_top)
	var bar := HBoxContainer.new()
	bar.position = Vector2(16, 62)
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for t in TABS:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(func(): tab = t; _build())
		bar.add_child(b)
		_tabs[t] = b
	var all := Button.new()
	all.text = "COLLECT ALL"
	all.custom_minimum_size = Vector2(0, 40)
	all.add_theme_color_override("font_color", GOLD)
	all.pressed.connect(func(): _do(Life.collect_all(p)))
	bar.add_child(all)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 112
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.offset_bottom = -54
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_box)
	_msg = Label.new()
	_msg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_msg.offset_top = -46
	_msg.offset_left = 16
	_msg.offset_right = -16
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.add_theme_font_size_override("font_size", 16)
	add_child(_msg)
	_build()

## run an action, save, say how it went, redraw
func _do(r: Dictionary) -> void:
	Gear.profile_save(p)
	var lines: Array = r.get("lines", [])
	_msg.text = String(r.get("msg", "")) + ((" · " + String(lines[-1])) if lines.size() > 1 else "")
	_msg.modulate = Color(0.5, 1.0, 0.65) if bool(r.get("ok", false)) else Color(1.0, 0.55, 0.45)
	_build()

func _build() -> void:
	for c in _box.get_children():
		c.queue_free()
	for t in _tabs:
		(_tabs[t] as Button).button_pressed = t == tab
	_top.text = "INFLUENCE %d   ·   %s" % [Life.influence(p), Progression.line(p)]
	match tab:
		"BUSINESSES": _businesses()
		"CREW": _crew()
		"FAMILY": _family()
		"FACTION": _faction()

# ------------------------------------------------------------------------------------------------ tabs

func _businesses() -> void:
	_note("Buy a place and it earns while you're away — the till fills by the hour and holds 8 h (12 and 16 when upgraded).")
	var l := Life.state(p)
	for b in Life.BUSINESSES:
		var id := String(b.id)
		var card := _card()
		_title(card, "%s  ·  %s" % [String(b.name), String(b.place)])
		var row := _row(card)
		if l.biz.has(id):
			var lv := int(l.biz[id].lvl)
			_text(row, "LEVEL %d · %d Nex/h · till %d" % [lv + 1, int(float(b.per_h) * float(Life.LEVEL_PAY[lv])), Life.till(p, id)], CYAN)
			_button(row, "COLLECT", func(): _do(Life.collect(p, id)))
			if lv < 2:
				_button(row, "UPGRADE %s" % _k(int(b.ups[lv])), func(): _do(Life.upgrade(p, id)))
			_button(row, "SELL", func(): _do(Life.sell(p, id)))
		else:
			_text(row, "%s Nex · %d Nex/h%s" % [_k(int(b.cost)), int(b.per_h), (" · needs %d influence" % int(b.inf)) if int(b.inf) > 0 else ""], DIM)
			_button(row, "BUY", func(): _do(Life.buy(p, id)))

func _crew() -> void:
	var c: Dictionary = Life.state(p).crew
	if c.is_empty():
		_note("Found a crew: %s Nex and %d influence. Recruit, claim Neon City's districts and they pay protection — but turf nobody patrols for two days is lost." % [_k(Life.CREW_COST), Life.CREW_INF])
		var card := _card()
		var name := LineEdit.new()
		name.text = _crew_name
		name.max_length = 28
		name.custom_minimum_size = Vector2(0, 40)
		name.text_changed.connect(func(s: String): _crew_name = s)
		card.add_child(name)
		var cols := _row(card)
		for k in Life.COLOURS:
			var b := Button.new()
			b.text = "■ " + String(k).to_upper()
			b.toggle_mode = true
			b.button_pressed = k == _crew_colour
			b.add_theme_color_override("font_color", Color(String(Life.COLOURS[k])))
			b.pressed.connect(func(): _crew_colour = k; _build())
			cols.add_child(b)
		_button(card, "FOUND THE CREW", func(): _do(Life.found_crew(p, _crew_name, _crew_colour)))
		return
	var lost := Life.lapse(p)
	if not lost.is_empty():
		Gear.profile_save(p)
		_note("Lost while nobody patrolled: " + ", ".join(PackedStringArray(lost)), Color(1.0, 0.55, 0.45))
	var head := _card()
	_title(head, String(c.name), Color(String(Life.COLOURS.get(String(c.colour), "#ffffff"))))
	var left := int(c.patrol) + Life.PATROL_LAPSE - int(Time.get_unix_time_from_system())
	_text(head, "%d members · %d districts · protection waiting %d · turf held %d h more" % [int(c.members), (c.turf as Array).size(), Life.protection(p), maxi(0, left / 3600)], CYAN)
	var row := _row(head)
	_button(row, "COLLECT", func(): _do(Life.collect_turf(p)))
	_button(row, "PATROL", func(): _do(Life.patrol(p)))
	if int(c.members) < Life.CREW_MAX:
		_button(row, "RECRUIT %s" % _k(Life.recruit_cost(p)), func(): _do(Life.recruit(p)))
	_note("NEON CITY · a district needs a member for each one you'd hold and %d more influence" % 10)
	for d in Life.TURF:
		var r := _row(_box)
		var ours: bool = d in (c.turf as Array)
		_text(r, ("■ " if ours else "□ ") + d, Color(String(Life.COLOURS[String(c.colour)])) if ours else DIM)
		if not ours:
			_button(r, "CLAIM %s" % _k(Life.turf_cost(p)), func(): _do(Life.claim(p, d)))
	_button(_box, "DISBAND", func(): _do(Life.disband(p)))

func _family() -> void:
	var f: Dictionary = Life.state(p).family
	var spouse := String(f.get("spouse", ""))
	if spouse == "":
		_note("Spend time with someone (dinner, %d Nex, every 4 h). At 100 affinity you can propose — the ring is %s Nex." % [Life.DATE_COST, _k(Life.RING)])
		for id in Life.PARTNERS:
			var row: Dictionary = People.by_id(id)
			if row.is_empty():
				continue
			var card := _card()
			_title(card, "%s  ·  %s, %d" % [String(row.name), String(row.job), int(row.age)])
			var r := _row(card)
			_text(r, "affinity %d / 100" % Life.affinity(p, id), CYAN)
			_button(r, "SPEND TIME", func(): _do(Life.date(p, id)))
			if Life.affinity(p, id) >= 100:
				_button(r, "PROPOSE 💍", func(): _do(Life.propose(p, id)))
		_homes()
		return
	var who: Dictionary = People.by_id(spouse)
	var head := _card()
	_title(head, "Married to %s" % String(who.get("name", spouse)), GOLD)
	var kids: Array = f.get("kids", [])
	var h := Life.home(String(f.get("home", "apartment")))
	_text(head, "Home: %s (%s) · %s" % [String(h.name), String(h.place), ("children: " + ", ".join(PackedStringArray(kids.map(func(k): return String(k.name))))) if not kids.is_empty() else "no children yet"], CYAN)
	var r := _row(head)
	_button(r, "FAMILY DINNER", func(): _do(Life.dinner(p)))
	_button(r, "A CHILD", func(): _do(Life.child(p)))
	_homes()

## every home for sale — the condo towers on both avenues and the casino's residences too (owner, Dec 2); walk
## through them at the SKYLINE RESIDENCES / NEON HEIGHTS doors or the casino's RESIDENCES level
func _homes() -> void:
	var f: Dictionary = Life.state(p).family
	_note("HOMES · a child needs a room of their own · walk through the condos at the avenue's RESIDENCES doors")
	var owned: Array = f.get("homes", ["apartment"])
	for hm in Life.HOMES:
		var hr := _row(_box)
		var hid := String(hm.id)
		_text(hr, "%s · %s · %d room%s" % [String(hm.name), String(hm.place), int(hm.rooms), "" if int(hm.rooms) == 1 else "s"], GOLD if hid == String(f.get("home", "apartment")) else DIM)
		if hid != String(f.get("home", "apartment")):
			_button(hr, "MOVE IN" if hid in owned else "BUY %s" % _k(int(hm.cost)), func(): _do(Life.move(p, hid)))

func _faction() -> void:
	var fa: Dictionary = Life.state(p).faction
	if String(fa.get("id", "")) != "":
		var head := _card()
		_title(head, Life.faction_name(p), GOLD)
		_text(head, "Rank: %s%s" % [Life.rank_name(p), ("" if bool(fa.get("own", false)) else " · standing %d" % int(fa.get("standing", 0)))], CYAN)
		var r := _row(head)
		_button(r, "STIPEND", func(): _do(Life.stipend(p)))
		if not bool(fa.get("own", false)):
			_button(r, "SERVE %s" % _k(Life.SERVE_NEX), func(): _do(Life.serve(p)))
		_button(r, "LEAVE", func(): _do(Life.leave(p)))
		if not bool(fa.get("own", false)):
			var ranks := PackedStringArray()
			for rk in Life.RANKS:
				ranks.append("%s %d" % [String(rk[0]), int(rk[1])])
			_note("Ranks: " + " · ".join(ranks))
	_note("Join a side — or, with a crew behind you, %d influence and %s Nex, found your own." % [Life.FOUND_INF, _k(Life.FOUND_COST)])
	for id in Life.FACTIONS:
		if String(fa.get("id", "")) == id:
			continue
		var row := _row(_box)
		_text(row, String(Life.FACTIONS[id].name), DIM)
		_button(row, "JOIN", func(): _do(Life.join(p, id)))
	if not bool(fa.get("own", false)):
		var card := _card()
		var name := LineEdit.new()
		name.text = _faction_name
		name.max_length = 32
		name.custom_minimum_size = Vector2(0, 40)
		name.text_changed.connect(func(s: String): _faction_name = s)
		card.add_child(name)
		_button(card, "FOUND A FACTION", func(): _do(Life.found_faction(p, _faction_name)))

# ------------------------------------------------------------------------------------------------ bits

func _card() -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.14)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	_box.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	return v

func _row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	return r

func _title(parent: Control, s: String, col := Color(1, 1, 1)) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.modulate = col
	parent.add_child(l)

func _text(parent: Control, s: String, col: Color) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = col
	parent.add_child(l)

func _note(s: String, col := DIM) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.modulate = col
	_box.add_child(l)

func _button(parent: Control, s: String, f: Callable) -> void:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(f)
	parent.add_child(b)

static func _k(n: int) -> String:
	return Progression._thousands(n)
