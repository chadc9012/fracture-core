extends CanvasLayer
## A Tower vendor's screen, Destiny's (owner, Dec 1: the Tower hub — vendors with daily stock and reputation ranks, a
## bounty board): opened at a counter in the Tower (interiors.gd "tower"). For a vendor (progress/vendors.gd): the title
## and name, the reputation (rank, the bar to the next, COLLECT for the rank-up packages), today's stock as cards (the
## piece, its slot and element, its Power, the price, BUY — the last asks for a rank) and when the stock resets. For the
## BOUNTY BOARD (progress/bounties.gd): today's board — PICK UP, the held ones' progress, TURN IN.
##   VendorScreen.open(tree, "vanguard") / open(tree, "bounties"); `closed` when it goes.

signal closed

const Vendors := preload("res://scripts/progress/vendors.gd")
const Bounties := preload("res://scripts/progress/bounties.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const INK := Color(0.93, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.72)
const GOLD := Color(0.96, 0.82, 0.4)
const RARITY := { "legendary": Color(0.72, 0.5, 1.0), "exotic": Color(1.0, 0.82, 0.3), "epic": Color(0.72, 0.5, 1.0) }

var id := ""
var note := ""                # the last thing that happened (bought, collected, why not)
var _spaced: FontVariation
var _root: Control
var _box: VBoxContainer

static func open(tree: SceneTree, vendor: String) -> Node:
	var old := tree.root.get_node_or_null("VendorScreen")
	if old:
		old.queue_free()
	var s = load("res://scripts/front/vendor_screen.gd").new()
	s.name = "VendorScreen"
	s.id = vendor
	tree.root.add_child(s)
	return s

func _ready() -> void:
	layer = 80
	_spaced = FontVariation.new()
	_spaced.base_font = ThemeDB.fallback_font
	_spaced.spacing_glyph = 3
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var glass := ColorRect.new()
	glass.color = Color(0.008, 0.012, 0.024, 0.95)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(glass)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 22)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(m)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(_box)
	refresh()
	_root.modulate.a = 0.0
	_root.create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)

## the rune bench over the counter (gear/gunsmith_view.gd); it saves the gear and the profile after each change
func open_gunsmith() -> Control:
	var v := preload("res://scripts/gear/gunsmith_view.gd").new()
	v.smith = "highwatch"
	v.back_label = "← WEAPONSMITH"
	v.gear = Gear.load_save()
	v.profile = Gear.profile_load()
	v.changed.connect(func():
		Gear.save(v.gear)
		Gear.profile_save(v.profile))
	v.closed.connect(func():
		v.queue_free()
		refresh())
	_root.add_child(v)
	return v

func close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		close()
		get_viewport().set_input_as_handled()

func refresh() -> void:
	for c in _box.get_children():
		c.queue_free()
	if id == "bounties":
		_board()
	elif id == "decoder":
		_decoder()
	elif id == "peddler":
		_peddler()
	else:
		_vendor()
	if note != "":
		_box.add_child(_lbl(note, 12, GOLD))
	var back := _btn("CLOSE", Color(0, 0, 0, 0))
	back.pressed.connect(close)
	_box.add_child(back)

# --------------------------------------------------------------------------------------------- a vendor
func _vendor() -> void:
	var v: Dictionary = Vendors.VENDORS[id]
	var col: Color = v.color
	var p := Gear.profile_load()
	var gear := Gear.load_save()
	var power := Gear.operator_power(gear, int(p.get("level", Progression.level_for(int(p.get("xp", 0))))))
	_head(v)
	var line := _lbl(String(v.line), 13, Color(0.82, 0.85, 0.9), false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(line)
	# Iris Kade's rune bench (gear/gunsmith.gd): evolve weapons, bind runes
	if id == "gunsmith":
		var sb := _btn("GUNSMITH  ·  EVOLVE WEAPONS · BIND RUNES", col)
		sb.pressed.connect(open_gunsmith)
		_box.add_child(sb)
	_box.add_child(_rule())
	# reputation
	var rp := Vendors.rank_progress(p, id)
	_box.add_child(_lbl("REPUTATION  ·  %s" % Vendors.rank_name(p, id), 13, col))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.draw.connect(func():
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.08))
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * float(rp.x) / float(rp.y), bar.size.y)), col)
		for k in 5:
			var x := bar.size.x * (k + 1) / 6.0
			bar.draw_line(Vector2(x, 0), Vector2(x, bar.size.y), Color(0, 0, 0, 0.6), 2.0))
	_box.add_child(bar)
	var ranks_left := Vendors.RANKS.size() - 1 - Vendors.rank(p, id)
	_box.add_child(_lbl("%d / %d TO THE NEXT RANK%s" % [rp.x, rp.y, "" if ranks_left > 0 else "  ·  MAX"], 10, DIM))
	var pk := Vendors.packages(p, id)
	if pk > 0:
		var cb := _btn("COLLECT %d PACKAGE%s  ·  LEGENDARY CIPHER + %d NEX EACH" % [pk, "" if pk == 1 else "S", Vendors.PACKAGE_NEX], col)
		cb.pressed.connect(func():
			var p2 := Gear.profile_load()
			var g2 := Gear.load_save()
			var res := Vendors.collect(p2, g2, id, power, randi())
			Gear.save(g2)
			Gear.profile_save(p2)
			note = "Collected %d package%s: +%d Nex and %d Legendary cipher%s." % [int(res.n), "" if int(res.n) == 1 else "s", int(res.nex), (res.engrams as Array).size(), "" if (res.engrams as Array).size() == 1 else "s"]
			_sfx("confirm")
			refresh())
		_box.add_child(cb)
	_box.add_child(_rule())
	# today's stock
	var h := int(Vendors.reset_in() / 3600)
	var mnt := int((Vendors.reset_in() % 3600) / 60)
	_box.add_child(_lbl("TODAY'S STOCK  ·  RESETS IN %dH %02dM" % [h, mnt], 11, DIM))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for row in Vendors.stock(id, power):
		grid.add_child(_stock_card(row, p))

func _stock_card(row: Dictionary, p: Dictionary) -> Control:
	var rc: Color = RARITY.get(String(row.rarity), Color(0.72, 0.5, 1.0))
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.96)
	sb.border_color = Color(rc.r, rc.g, rc.b, 0.7)
	sb.set_border_width_all(1)
	sb.border_width_top = 4
	sb.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(230, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(_lbl(Gear.rarity_label(String(row.rarity)).to_upper() + "  ·  " + String(Gear.SLOT_NAME.get(String(row.slot), row.slot)).to_upper(), 10, rc))
	var nm := _lbl(String(row.name).to_upper(), 15, INK)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 200
	v.add_child(nm)
	v.add_child(_lbl("◆ %d%s" % [int(row.item.power), ("  ·  " + String(row.element).to_upper()) if String(row.element) != "" else ""], 12, GOLD))
	var have := Vendors.bought(p, id, String(row.key))
	var locked := int(row.rank) >= 0 and Vendors.rank(p, id) < int(row.rank)
	var txt := "OWNED TODAY" if have else ("NEEDS " + String(Vendors.RANKS[int(row.rank)]) if locked else "BUY  ·  %d NEX" % int(row.price))
	var b := _btn(txt, rc if not have and not locked else Color(0, 0, 0, 0))
	b.disabled = have or locked
	b.set_meta("key", String(row.key))
	b.pressed.connect(func():
		var p2 := Gear.profile_load()
		var g2 := Gear.load_save()
		var why := Vendors.buy(p2, g2, id, row)
		if why == "":
			Gear.save(g2)
			Gear.profile_save(p2)
			var post := String(Gear.find_any(g2, "buy-%d" % (int(g2.next_id) - 1)).get("where", "")) == "postmaster"
			note = "Bought %s.%s" % [String(row.name), "  The slot was full: it's at the Dead Drop." if post else ""]
			_sfx("confirm")
		else:
			note = why
			_sfx("buzzer")
		refresh())
	v.add_child(b)
	return card

## the role big (what they do), the person under it, their line
func _head(v: Dictionary) -> void:
	var col: Color = v.color
	_box.add_child(_lbl("HIGHWATCH  ·  " + String(v.name), 11, col))
	var t := _lbl(String(v.title), 28, INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(t)

# --------------------------------------------------------------------------------------------- the weekend trader
func _peddler() -> void:
	var v: Dictionary = Vendors.PEDDLER
	var p := Gear.profile_load()
	var gear := Gear.load_save()
	var power := Gear.operator_power(gear, int(p.get("level", Progression.level_for(int(p.get("xp", 0))))))
	_head(v)
	var line := _lbl(String(v.line), 13, Color(0.82, 0.85, 0.9), false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(line)
	_box.add_child(_rule())
	if not Vendors.peddler_here():
		_box.add_child(_lbl("GONE FOR THE WEEK  ·  BACK ON FRIDAY", 13, DIM))
		return
	_box.add_child(_lbl("THIS WEEKEND ONLY  ·  GONE ON TUESDAY", 11, v.color))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for row in Vendors.stock("peddler", power):
		grid.add_child(_stock_card(row, p))

# --------------------------------------------------------------------------------------------- the decoder
func _decoder() -> void:
	var v: Dictionary = Vendors.DECODER
	_head(v)
	var line := _lbl(String(v.line), 13, Color(0.82, 0.85, 0.9), false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(line)
	_box.add_child(_rule())
	var n := Gear.sealed(Gear.load_save()).size()
	_box.add_child(_lbl("YOU CARRY %d CIPHER%s" % [n, "" if n == 1 else "S"], 13, v.color if n > 0 else DIM))
	var b := _btn("DECODE ALL" if n > 0 else "NOTHING TO DECODE", v.color if n > 0 else Color(0, 0, 0, 0))
	b.disabled = n == 0
	b.pressed.connect(func():
		var g := Gear.load_save()
		var got := Vendors.decode_all(g)
		Gear.save(g)
		note = "Decoded %d: %s." % [got.size(), ", ".join(got.map(func(it): return String(it.name)))] if not got.is_empty() else "Nothing opened."
		_sfx("confirm")
		refresh())
	_box.add_child(b)

# --------------------------------------------------------------------------------------------- the bounty board
func _board() -> void:
	var col := Color(0.55, 0.9, 0.6)
	var p := Gear.profile_load()
	_box.add_child(_lbl("HIGHWATCH  ·  BOUNTY BOARD", 11, col))
	_box.add_child(_lbl("TODAY'S BOUNTIES", 28, INK))
	var held: Array = Bounties.held(p)
	_box.add_child(_lbl("HOLDING %d / %d  ·  RESETS IN %dH" % [held.size(), Bounties.HOLD, int(Vendors.reset_in() / 3600)], 11, DIM))
	_box.add_child(_rule())
	var ids_held: Array = held.map(func(r): return String(r.id))
	for row in Bounties.board():
		var r := row as Dictionary
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lt := _lbl(String(r.label).to_upper(), 13, INK)
		lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(lt)
		var mine: Array = held.filter(func(h): return String(h.id) == String(r.id))
		var sub := "+%d NEX  ·  +%d XP" % [int(r.nex), int(r.xp)]
		if not mine.is_empty():
			sub = "%d / %d  ·  " % [int(mine[0].progress), int(r.target)] + sub
		info.add_child(_lbl(sub, 10, col if not mine.is_empty() else DIM))
		hb.add_child(info)
		var b: Button
		if mine.is_empty():
			b = _btn("PICK UP", col)
			b.disabled = held.size() >= Bounties.HOLD
			b.pressed.connect(func():
				var p2 := Gear.profile_load()
				if Bounties.pick_up(p2, String(r.id)):
					Gear.profile_save(p2)
					note = "Picked up: %s." % String(r.label)
				refresh())
		elif bool(mine[0].done):
			b = _btn("TURN IN", GOLD)
			b.pressed.connect(func():
				var p2 := Gear.profile_load()
				var res := Bounties.turn_in(p2, String(r.id))
				Gear.profile_save(p2)
				note = "Turned in: +%d Nex, +%d XP." % [int(res.get("nex", 0)), int(res.get("xp", 0))]
				_sfx("confirm")
				refresh())
		else:
			b = _btn("HELD", Color(0, 0, 0, 0))
			b.disabled = true
		b.custom_minimum_size.x = 120
		b.set_meta("bounty", String(r.id))
		hb.add_child(b)
		_box.add_child(hb)

# --------------------------------------------------------------------------------------------- bits
func _lbl(t: String, sz: int, c: Color, spaced := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	if spaced:
		l.add_theme_font_override("font", _spaced)
	return l

func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.16)
	r.custom_minimum_size = Vector2(0, 1)
	return r

func _btn(t: String, col: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 12)
	var tint := col.a > 0.0
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(DIM.r, DIM.g, DIM.b, 0.7))
	for st in [["normal", 0.0], ["hover", 1.0], ["pressed", 1.0], ["disabled", -1.0]]:
		var sb := StyleBoxFlat.new()
		var on := float(st[1])
		sb.bg_color = Color(col.r, col.g, col.b, 0.2 + 0.12 * on) if tint and on >= 0.0 else Color(1, 1, 1, 0.04 if on >= 0.0 else 0.02)
		sb.border_color = Color(col.r, col.g, col.b, 0.85) if tint and on >= 0.0 else Color(1, 1, 1, 0.16)
		sb.set_border_width_all(1)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		b.add_theme_stylebox_override(String(st[0]), sb)
	return b

func _sfx(n: String) -> void:
	var S = load("res://scripts/audio/sound.gd")
	if S:
		S.sfx(n, -8.0)
