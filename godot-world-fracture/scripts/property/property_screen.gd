extends CanvasLayer
## PROPERTIES (owner, Dec 5: "Allow buying business, bunkers, Hangers garages"): the real-estate screen, opened from the
## pause menu. Tabs: YOURS (collect, resupply, upgrade), BUSINESSES, BUNKERS, HANGARS, GARAGES (buy). Every action reads
## the profile, changes it through property.gd and saves it, so the Nex shown is always the wallet's.

const Property := preload("res://scripts/property/property.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

const TABS := [["yours", "YOURS"], ["business", "BUSINESSES"], ["bunker", "BUNKERS"], ["hangar", "HANGARS"], ["garage", "GARAGES"]]
const KIND_COLOR := { "business": Color(1.0, 0.72, 0.25), "bunker": Color(0.62, 0.78, 0.45), "hangar": Color(0.4, 0.72, 1.0), "garage": Color(0.85, 0.6, 1.0) }

var _tab := "yours"
var _list: VBoxContainer
var _head: Label
var _msg: Label
var _tabs: HBoxContainer
var _froze := false
var _rng := RandomNumberGenerator.new()

static func open(tree: SceneTree) -> Node:
	var existing := tree.root.get_node_or_null("PropertyScreen")
	if existing:
		return existing
	var s = load("res://scripts/property/property_screen.gd").new()
	s.name = "PropertyScreen"
	tree.root.add_child(s)
	return s

static func now() -> float:
	return Time.get_unix_time_from_system()

func _ready() -> void:
	layer = 91
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 18
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	var title := Label.new()
	title.text = "PROPERTIES"
	title.add_theme_font_size_override("font_size", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_head = Label.new()
	_head.add_theme_font_size_override("font_size", 18)
	_head.modulate = Color(0.75, 0.9, 1.0)
	top.add_child(_head)
	var close_b := Button.new()
	close_b.text = "  ✕  "
	close_b.custom_minimum_size = Vector2(56, 44)
	close_b.pressed.connect(close)
	top.add_child(close_b)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	root.add_child(_tabs)
	for t in TABS:
		var b := Button.new()
		b.text = String(t[1])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("tab", t[0])
		b.pressed.connect(func() -> void:
			_tab = String(t[0])
			_rebuild())
		_tabs.add_child(b)
	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.modulate = Color(1.0, 0.85, 0.45)
	root.add_child(_msg)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	if not get_tree().paused:
		get_tree().paused = true
		_froze = true
	_rebuild()

func _act(f: Callable) -> void:
	var p := Gear.profile_load()
	_msg.text = String(f.call(p))
	Gear.profile_save(p)
	_rebuild()

func _rebuild() -> void:
	var p := Gear.profile_load()
	var t := now()
	_head.text = "%s Nex   ·   %s waiting   " % [_fmt(int(p.get("nex", 0))), _fmt(Property.total_ready(p, t))]
	for b in _tabs.get_children():
		(b as Button).button_pressed = String(b.get_meta("tab")) == _tab
	for c in _list.get_children():
		c.queue_free()
	if _tab == "yours":
		var ids := Property.owned_ids(p)
		if ids.is_empty():
			_note("You don't own anything yet. Businesses and bunkers make money while you're away; hangars and garages keep your aircraft and cars.")
		for id in ids:
			_owned_card(p, String(id), t)
		var park := Property.parking(p)
		if not park.is_empty() and not Property.cars(p).is_empty():
			_note("YOUR CARS")
			for g in park:
				_note("%s — %s" % [String(g.garage), ", ".join(PackedStringArray((g.cars as Array).map(func(c): return String(c).replace("-", " ").capitalize())))] if not (g.cars as Array).is_empty() else "%s — empty" % String(g.garage))
	else:
		for l in Property.listings():
			if String(l.kind) == _tab:
				_sale_card(p, l)
	Gear.profile_save(p)     # settle() moved the clocks on

func _note(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color(0.8, 0.85, 0.9)
	_list.add_child(l)

func _card(l: Dictionary) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.14, 0.95)
	sb.border_color = KIND_COLOR.get(String(l.kind), Color.WHITE)
	sb.border_width_left = 4
	sb.corner_radius_top_left = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	_list.add_child(panel)
	# the listing like GTA's real-estate site: the building's photo beside its details
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	var tex := Property.photo(String(l.id))
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(300, 168)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var name := Label.new()
	name.text = "%s   ·   %s" % [String(l.name), String(l.city)]
	name.add_theme_font_size_override("font_size", 20)
	v.add_child(name)
	var line := Label.new()
	line.text = String(l.line)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = Color(0.75, 0.78, 0.82)
	v.add_child(line)
	return v

func _row(v: VBoxContainer) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	return h

func _button(h: HBoxContainer, text: String, f: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: _act(f))
	h.add_child(b)

func _sale_card(p: Dictionary, l: Dictionary) -> void:
	var v := _card(l)
	var id := String(l.id)
	var facts := Label.new()
	match String(l.kind):
		"business", "bunker":
			facts.text = "Makes %s Nex an hour while supplied · a full resupply %s Nex" % [_fmt(int(l.income)), _fmt(int(l.resupply))]
		"garage":
			facts.text = "%d spaces" % int(l.spaces)
		_:
			facts.text = "Airside access and aircraft storage at this airport"
	facts.modulate = KIND_COLOR.get(String(l.kind), Color.WHITE)
	v.add_child(facts)
	var owned := Property.owned_ids(p).has(id)
	_button(_row(v), "OWNED" if owned else "BUY · %s Nex" % _fmt(int(l.price)), func(q): return Property.buy(q, id, now()), owned or int(p.get("nex", 0)) < int(l.price))

func _owned_card(p: Dictionary, id: String, t: float) -> void:
	var l := Property.listing(id)
	var v := _card(l)
	if not Property.earns(String(l.kind)):
		var f := Label.new()
		f.text = "%d spaces" % int(l.spaces) if String(l.kind) == "garage" else "Your hangar · airside without a ticket"
		f.modulate = KIND_COLOR.get(String(l.kind), Color.WHITE)
		v.add_child(f)
		return
	var ready := Property.ready(p, id, t)
	var sup := Property.supplies(p, id, t)
	var st := Label.new()
	st.text = "Ready: %s Nex of %s   ·   Supplies %d%%   ·   %s Nex/h%s" % [_fmt(ready), _fmt(int(Property.cap(p, id))), int(round(sup * 100.0)), _fmt(int(Property.rate(p, id))),
		"   ·   OUT OF SUPPLIES" if sup <= 0.0 else ""]
	st.modulate = Color(1.0, 0.45, 0.4) if sup <= 0.0 else KIND_COLOR.get(String(l.kind), Color.WHITE)
	v.add_child(st)
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = sup * 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	v.add_child(bar)
	var h := _row(v)
	_button(h, "COLLECT · %s" % _fmt(ready), func(q): return Property.collect(q, id, now(), _rng.randf()), ready <= 0)
	var rp := Property.resupply_price(p, id, t)
	_button(h, "RESUPPLY · %s" % _fmt(rp) if rp > 0 else "SUPPLIES FULL", func(q): return Property.resupply(q, id, now()), rp <= 0 or int(p.get("nex", 0)) < rp)
	var h2 := _row(v)
	for up in Property.UPGRADES:
		var have := Property.has_upgrade(p, id, up)
		var price := Property.upgrade_price(id, up)
		_button(h2, "%s ✓" % String(Property.UPGRADES[up].name) if have else "%s · %s" % [String(Property.UPGRADES[up].name), _fmt(price)],
			func(q): return Property.buy_upgrade(q, id, up, now()), have or int(p.get("nex", 0)) < price)

static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func close() -> void:
	if _froze:
		get_tree().paused = false
		_froze = false
	queue_free()

func _exit_tree() -> void:
	if _froze and get_tree():
		get_tree().paused = false
