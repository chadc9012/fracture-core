extends Control
## LEGEND (owner, Nov 29: Shangri-La Frontier / Overgeared / The Exiled Heavy Knight features): one overlay with four
## pages — THE WORLD STORY (world_story.gd: the world's page, its meter, what you gave; read from the web on open),
## HIDDEN CLASSES (feats.gd: the ones found, worn with a tap; the rest "???" with a rumour), TECHNIQUES (feats.gd: found
## ones and their effect; the rest "???" with a rumour) and THE FORGE (forge.gd: materials, blueprints, the strike, naming a
## Legendary). The street's LEGEND button opens it on the World Story; the ANVIL door on the avenue opens it on the forge.
## `closed` on BACK.

signal closed

const Gear := preload("res://scripts/gear/gear_store.gd")
const Feats := preload("res://scripts/progress/feats.gd")
const Forge := preload("res://scripts/progress/forge.gd")
const WorldStory := preload("res://scripts/progress/world_story.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const GOLD := Color(1.0, 0.8, 0.35)
const DIM := Color(0.6, 0.65, 0.75)
const TEXT := Color(0.85, 0.88, 0.94)
## the page reads on a phone: every size here is scaled up from the panel sizes the other overlays use
const SCALE := 1.4
const PAGES := [["story", "WORLD STORY"], ["classes", "HIDDEN CLASSES"], ["techs", "TECHNIQUES"], ["forge", "THE FORGE"]]

## which page opens first: story / classes / techs / forge
var page := "story"
## false in headless tests: no web read of the world's total
var online := true
var _box: VBoxContainer
var _tabs: HBoxContainer
var _p: Dictionary
var _catalyst := false
var _last: Dictionary = {}     # the last strike's result (the forge page shows it)
var _banner := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	# the live notes write their counts first, so this page reads them all; it writes the profile itself from here on
	Feats.forget()
	_p = Gear.profile_load()
	theme = Theme.new()
	theme.default_font_size = int(15 * SCALE)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.06, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.position = Vector2(16, 10)
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	var back := Button.new()
	back.text = "← BACK"
	back.pressed.connect(_close)
	top.add_child(back)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	top.add_child(_tabs)
	for pg in PAGES:
		var b := Button.new()
		b.text = pg[1]
		b.toggle_mode = true
		b.pressed.connect(func(): show_page(pg[0]))
		_tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 70
	scroll.offset_left = 20
	scroll.offset_right = -20
	scroll.offset_bottom = -16
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_box)
	show_page(page)
	if online:
		_read_world()

func _close() -> void:
	Gear.profile_save(_p)
	closed.emit()

## the world's total from the web: the meter, the pages it turned, the forge's world-firsts
func _read_world() -> void:
	var read: Dictionary = await WorldStory.fetch(self)
	if not is_inside_tree() or read.is_empty():
		return
	var lines := WorldStory.take(_p, read, int(Time.get_unix_time_from_system()))
	Gear.profile_save(_p)
	if not lines.is_empty():
		_banner = "\n".join(PackedStringArray(lines))
	if page == "story":
		show_page("story")

func show_page(id: String) -> void:
	page = id
	for i in _tabs.get_child_count():
		(_tabs.get_child(i) as Button).button_pressed = PAGES[i][0] == id
	for c in _box.get_children():
		c.queue_free()
	match id:
		"story":
			_story()
		"classes":
			_classes()
		"techs":
			_techs()
		"forge":
			_forge()

# ------------------------------------------------------------------------------------------------- the pages
func _story() -> void:
	var s := WorldStory.stage(_p)
	var st: Dictionary = WorldStory.STAGES[s]
	_h("THE WORLD STORY", 24)
	if _banner != "":
		_line(_banner, 15, GOLD)
		_banner = ""
	_line(String(st.name), 20, Color(0.45, 0.9, 1.0))
	_line(String(st.text), 14, TEXT)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = WorldStory.progress(_p)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.85, 1.0)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	_box.add_child(bar)
	if s < WorldStory.STAGES.size() - 1:
		var nx: Dictionary = WorldStory.STAGES[s + 1]
		_line("The world: %s / %s toward \"%s\"" % [_n(WorldStory.total(_p)), _n(int(nx.at)), String(nx.name)], 13, DIM)
	else:
		_line("The world has reached the last page — for now.", 13, DIM)
	_line("You have given %s. Bosses, raids, uniques, unique scenarios and story missions all push it, for everyone." % _n(WorldStory.given(_p)), 13, DIM)
	_h("PAGES TURNED", 18)
	for i in WorldStory.STAGES.size():
		var row: Dictionary = WorldStory.STAGES[i]
		if i <= s:
			_line("✓ %s — %s" % [String(row.name), String(row.text)], 13, TEXT)
		else:
			_line("○ %s — at %s" % ["???" if i > s + 1 else String(row.name), _n(int(row.at))], 13, DIM)

func _classes() -> void:
	_h("HIDDEN CLASSES", 24)
	_line("Nobody hands these out. Each opens for whoever happens to meet its condition. Wear one on top of your frame.", 13, DIM)
	var worn := Feats.worn(_p)
	for id in Feats.CLASSES:
		var c: Dictionary = Feats.CLASSES[id]
		var card := _card()
		if Feats.has_class(_p, id):
			_in(card, "%s · %s" % [String(c.name).to_upper(), String(c.tag)], 18, GOLD)
			_in(card, String(c.text), 13, TEXT)
			var b := Button.new()
			b.text = "WORN" if worn == id else "WEAR"
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.custom_minimum_size = Vector2(160, 0)
			b.disabled = worn == id
			b.pressed.connect(func():
				Feats.wear(_p, id)
				Gear.profile_save(_p)
				Sound.sfx("confirm", -4.0)
				show_page("classes"))
			card.add_child(b)
		else:
			_in(card, "??? · %s" % String(c.tag), 18, DIM)
			_in(card, "\"%s\"" % String(c.rumour), 13, DIM)
	if worn != "":
		var off := Button.new()
		off.text = "TAKE THE CLASS OFF"
		off.pressed.connect(func():
			Feats.wear(_p, "")
			Gear.profile_save(_p)
			show_page("classes"))
		_box.add_child(off)

func _techs() -> void:
	_h("HIDDEN TECHNIQUES", 24)
	var n := 0
	for id in Feats.TECHNIQUES:
		if Feats.has_tech(_p, id):
			n += 1
	_line("%d of %d found. They are yours for good once found." % [n, Feats.TECHNIQUES.size()], 13, DIM)
	for id in Feats.TECHNIQUES:
		var t: Dictionary = Feats.TECHNIQUES[id]
		var card := _card()
		if Feats.has_tech(_p, id):
			_in(card, String(t.name).to_upper(), 17, Color(0.45, 0.95, 0.75))
			_in(card, String(t.text), 13, TEXT)
		else:
			_in(card, "???", 17, DIM)
			_in(card, "\"%s\"" % String(t.rumour), 13, DIM)

func _forge() -> void:
	_h("THE FORGE · SMITHING LEVEL %d" % Forge.level(_p), 24)
	var mats := HFlowContainer.new()
	mats.add_theme_constant_override("h_separation", 14)
	for id in Forge.MATERIALS:
		var l := Label.new()
		l.text = "%s %d" % [String(Forge.MATERIALS[id].name), Forge.mats(_p, id)]
		l.add_theme_font_size_override("font_size", int(14 * SCALE))
		l.modulate = Forge.MATERIALS[id].color
		mats.add_child(l)
	_box.add_child(mats)
	var o := Forge.odds(_p, _catalyst)
	_line("Odds now: Legendary %.1f%% · Masterwork %.0f%% · Fine %.0f%%" % [float(o.legendary) * 100.0, float(o.masterwork) * 100.0, float(o.fine) * 100.0], 13, DIM)
	var cat := CheckButton.new()
	cat.text = "Burn a Null Filament (×3 Legendary odds) — %d left" % Forge.mats(_p, "filament")
	cat.button_pressed = _catalyst
	cat.disabled = Forge.mats(_p, "filament") < 1
	cat.toggled.connect(func(on: bool):
		_catalyst = on
		show_page("forge"))
	_box.add_child(cat)
	if not _last.is_empty():
		_result()
	_h("BLUEPRINTS", 18)
	for b in Forge.known(_p):
		var card := _card()
		var cost: Array = []
		for m in b.cost:
			cost.append("%d %s" % [int(b.cost[m]), String(Forge.MATERIALS[m].name)])
		_in(card, "%s · %s · %s" % [String(b.name), String(Gear.SLOT_NAME.get(String(b.slot), String(b.slot))), Gear.rarity_label(String(b.rarity))], 16, TEXT)
		_in(card, ", ".join(PackedStringArray(cost)), 13, DIM)
		var go := Button.new()
		go.text = "STRIKE"
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size = Vector2(160, 0)
		go.disabled = not Forge.can_afford(_p, b)
		go.pressed.connect(func(): strike(String(b.id)))
		card.add_child(go)

## strikes a blueprint (the button; tests call it straight)
func strike(bp: String, roll := -1.0) -> Dictionary:
	var gear := Gear.load_save()
	var lvl := int(_p.get("level", 1))
	var maker := String(CharacterStore.load_look().get("name", ""))
	var res := Forge.strike(_p, gear, bp, Gear.operator_power(gear, lvl), maker, randf() if roll < 0.0 else roll, _catalyst)
	if res.has("error"):
		_last = { "error": res.error }
	else:
		Gear.save(gear)
		Gear.profile_save(_p)
		_last = res
		Sound.sfx("confirm", -3.0 if res.grade != "legendary" else 0.0)
		if res.grade == "legendary":
			var first := WorldStory.first_of(_p, bp)
			_banner = Forge.banner(res.item, first if not bool(res.first) else {})
	_catalyst = false
	for l in Feats.pending():
		_banner = (_banner + "\n" if _banner != "" else "") + String(l)
	show_page("forge")
	return res

## the last strike: its grade and what it made; a Legendary can be named
func _result() -> void:
	var card := _card()
	if _last.has("error"):
		_in(card, String(_last.error), 15, Color(1.0, 0.45, 0.4))
		return
	var it: Dictionary = _last.item
	var g: Dictionary = Forge.GRADE[String(_last.grade)]
	if _banner != "":
		_in(card, _banner, 15, GOLD)
		_banner = ""
	_in(card, "%s · %s" % [String(g.name).to_upper(), String(it.name)], 18, g.color)
	_in(card, "%d power · made by %s" % [int(it.power), String(it.maker)], 13, TEXT)
	if String(_last.grade) == "legendary":
		var row := HBoxContainer.new()
		var name_in := LineEdit.new()
		name_in.placeholder_text = "Name it"
		name_in.text = String(it.name)
		name_in.max_length = 28
		name_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_in)
		var ok := Button.new()
		ok.text = "NAME IT"
		ok.pressed.connect(func(): rename(String(it.id), name_in.text))
		row.add_child(ok)
		card.add_child(row)

## names a Legendary you made (the bag and the world-first stamp)
func rename(item_id: String, to: String) -> void:
	var name := to.strip_edges().left(28)
	if name == "":
		return
	var gear := Gear.load_save()
	for it in gear.items:
		if String(it.id) == item_id and String(it.get("grade", "")) == "legendary":
			it.name = name
			if _last.get("item") is Dictionary:
				_last.item.name = name
	Gear.save(gear)
	for bp in Forge.state(_p).firsts:
		var f: Dictionary = Forge.state(_p).firsts[bp]
		if _last.get("item") is Dictionary and String(f.get("callsign", "")) == String(_last.item.maker).to_upper():
			f.name = name
	Gear.profile_save(_p)
	show_page("forge")

# ------------------------------------------------------------------------------------------------- bits
func _h(t: String, size_px: int) -> void:
	_line(t, size_px, Color.WHITE)

func _line(t: String, size_px: int, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(size_px * SCALE))
	l.modulate = col
	_box.add_child(l)

func _card() -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.95)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	_box.add_child(panel)
	return v

func _in(card: VBoxContainer, t: String, size_px: int, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(size_px * SCALE))
	l.modulate = col
	card.add_child(l)

func _n(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
