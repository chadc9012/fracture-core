extends Control
## The inventory and wardrobe screen (the Dec 4 plan, phase 3), sized for the phone: the worn slots down the left, the bag for
## the picked slot on the right (tap to wear), the operator's power at the top, and for armour slots a transmog row — which
## set's look the slot wears. Works on a gear_store.gd save Dictionary and emits `changed` after every edit so the scene can
## save it and refit the guns. Each bag piece shows its rarity in its colour and has a SCRAP button (unworn pieces only)
## that pays Nex into the profile; opening the screen pays out what the full bag auto-scrapped (gear_store.gd _trim_bag).

signal closed
signal changed

const Gear := preload("res://scripts/gear/gear_store.gd")
const LootChests := preload("res://scripts/loot/loot_chests.gd")
const Sound := preload("res://scripts/audio/sound.gd")

var gear: Dictionary
var level := 1
var slot := "primary"
var _power: Label
var _slots: VBoxContainer
var _bag: VBoxContainer
var _title: Label
var _transmog: OptionButton
var _note := ""
var _caches: HBoxContainer
var _reveal: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := HBoxContainer.new()
	head.position = Vector2(16, 14)
	head.add_theme_constant_override("separation", 16)
	add_child(head)
	var close := Button.new()
	close.text = "← CLOSE"
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	_power = Label.new()
	_power.add_theme_font_size_override("font_size", 20)
	head.add_child(_power)
	var row := HBoxContainer.new()
	row.position = Vector2(16, 76)
	row.size = Vector2(size.x - 32, size.y - 90)
	row.set_anchors_preset(Control.PRESET_TOP_LEFT)
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	_slots = VBoxContainer.new()
	_slots.custom_minimum_size = Vector2(190, 0)
	_slots.add_theme_constant_override("separation", 6)
	row.add_child(_slots)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	# sealed caches (gear_store.gd CACHES): one OPEN button per kind held
	_caches = HBoxContainer.new()
	_caches.add_theme_constant_override("separation", 8)
	right.add_child(_caches)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 18)
	_title.modulate = Color(0.75, 0.85, 0.95)
	right.add_child(_title)
	_transmog = OptionButton.new()
	_transmog.custom_minimum_size = Vector2(0, 40)
	_transmog.item_selected.connect(_pick_transmog)
	right.add_child(_transmog)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 600)
	right.add_child(scroll)
	_bag = VBoxContainer.new()
	_bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag.add_theme_constant_override("separation", 6)
	scroll.add_child(_bag)
	resized.connect(func(): row.size = Vector2(size.x - 32, size.y - 90))
	var p := Gear.profile_load()
	var paid := Gear.claim_pending(gear, p)
	var got := Gear.claim_caches(gear, p)   # caches the level-ups banked in the profile
	if paid > 0 or not got.is_empty():
		Gear.profile_save(p)
		if paid > 0:
			_note = "Full bag scrapped its weakest pieces · +%d Nex" % paid
		if not got.is_empty():
			_note = ("%s\n" % _note if _note != "" else "") + "%d new cache%s from levelling up" % [got.size(), "" if got.size() == 1 else "s"]
		changed.emit()
	refresh()

func refresh() -> void:
	_power.text = "POWER %d" % int(Gear.operator_power(gear, level))
	for c in _caches.get_children():
		c.queue_free()
	for kind in Gear.CACHE_ORDER:
		var n := Gear.cache_count(gear, kind)
		if n <= 0:
			continue
		var cb := Button.new()
		cb.text = "OPEN %s  ×%d" % [String(Gear.CACHES[kind].name).to_upper(), n]
		cb.custom_minimum_size = Vector2(0, 46)
		cb.add_theme_font_size_override("font_size", 14)
		cb.add_theme_color_override("font_color", Gear.CACHES[kind].color)
		cb.pressed.connect(func(): _open_cache(kind))
		_caches.add_child(cb)
	_caches.visible = _caches.get_child_count() > 0
	for c in _slots.get_children():
		c.queue_free()
	for s in Gear.WEAPON_SLOTS + Gear.ARMOR_SLOTS:
		var it := Gear.worn(gear, s)
		var b := Button.new()
		b.text = "%s\n%s" % [String(Gear.SLOT_NAME[s]).to_upper(), (("%s · %d" % [it.name, int(it.power)]) if not it.is_empty() else "— empty —")]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(190, 52)
		b.add_theme_font_size_override("font_size", 13)
		if s == slot:
			b.modulate = Color(0.6, 1.0, 0.85)
		b.pressed.connect(func(): slot = s; refresh())
		_slots.add_child(b)
	_title.text = "%s · %d in the bag  (%d / %d total)%s" % [String(Gear.SLOT_NAME[slot]).to_upper(), Gear.in_slot(gear, slot).size(), gear.items.size(), Gear.BAG_MAX, ("\n" + _note) if _note != "" else ""]
	# transmog for armour slots: the sets' looks
	_transmog.visible = slot in Gear.ARMOR_SLOTS
	if _transmog.visible:
		_transmog.clear()
		_transmog.add_item("Look: the piece's own", 0)
		var sets: Array = Gear.data().get("armorSets", [])
		var cur: String = str(gear.transmog.get(slot, ""))
		for i in sets.size():
			_transmog.add_item("Look: %s" % sets[i].name, i + 1)
			if sets[i].id == cur:
				_transmog.select(i + 1)
	for c in _bag.get_children():
		c.queue_free()
	for it in Gear.in_slot(gear, slot):
		var wornit: bool = gear.equipped.get(slot, "") == it.id
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var extra: String = ""
		if it.get("set", "") != "":
			extra = " · " + String(Gear.armor_set(it.set).name)
		elif it.get("cls", "") != "":
			extra = " · " + String(Gear.data().classLabel.get(it.cls, it.cls))
		b.text = "%s%s\n%s · %d power · %s%s" % [it.name, "  (worn)" if wornit else "", Gear.rarity(it).to_upper(), int(it.power), String(it.element).capitalize(), extra]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 14)
		var rc := Gear.rarity_color(it)
		b.add_theme_color_override("font_color", rc)
		b.add_theme_color_override("font_hover_color", rc.lightened(0.2))
		if wornit:
			b.modulate = Color(0.75, 1.0, 0.9)
		b.pressed.connect(func():
			if wornit:
				Gear.unequip(gear, slot)
			else:
				Gear.equip(gear, it.id)
			changed.emit()
			refresh())
		line.add_child(b)
		var sc := Button.new()
		sc.custom_minimum_size = Vector2(96, 56)
		sc.add_theme_font_size_override("font_size", 12)
		sc.text = "SCRAP\n+%d Nex" % Gear.scrap_value(it)
		sc.disabled = wornit
		sc.pressed.connect(func():
			var p := Gear.profile_load()
			var n := Gear.scrap(gear, p, String(it.id))
			if n > 0:
				Gear.profile_save(p)
				_note = "Scrapped %s · +%d Nex" % [it.name, n]
				changed.emit()
			refresh())
		line.add_child(sc)
		_bag.add_child(line)

## opens one cache: the contents go in the bag, the Nex through Progression, and a panel shows them coming out one by one
func _open_cache(kind: String) -> void:
	var res := Gear.open_cache(gear, kind, Gear.operator_power(gear, level), randi())
	if res.is_empty():
		return
	var lines := LootChests.pay(res, null)
	changed.emit()
	refresh()
	if _reveal:
		_reveal.queue_free()
	_reveal = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.97)
	sb.border_color = Gear.CACHES[kind].color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	_reveal.add_theme_stylebox_override("panel", sb)
	_reveal.set_anchors_preset(Control.PRESET_CENTER)
	var w := minf(460.0, size.x - 32.0)
	_reveal.custom_minimum_size = Vector2(w, 0)
	_reveal.position = Vector2((size.x - w) * 0.5, size.y * 0.22)
	add_child(_reveal)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_reveal.add_child(v)
	var head := Label.new()
	head.text = String(res.name).to_upper()
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Gear.CACHES[kind].color)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var rows: Array[Control] = []
	for it in res.items:
		var l := Label.new()
		l.text = "%s\n%s · %d power · %s" % [it.name, Gear.rarity(it).to_upper(), int(it.power), String(Gear.SLOT_NAME.get(it.slot, it.slot))]
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Gear.rarity_color(it))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		v.add_child(l)
		rows.append(l)
	var nex := Label.new()
	nex.text = "+%d Nex" % int(res.nex)
	nex.add_theme_font_size_override("font_size", 16)
	nex.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nex.modulate.a = 0.0
	v.add_child(nex)
	rows.append(nex)
	var ok := Button.new()
	ok.text = "COLLECT"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func():
		if _reveal:
			_reveal.queue_free()
			_reveal = null)
	v.add_child(ok)
	var tw := _reveal.create_tween()
	for r in rows:
		tw.tween_interval(0.25)
		tw.tween_property(r, "modulate:a", 1.0, 0.25)
	Sound.sfx("confirm", -4.0)
	_note = "Opened %s" % String(res.name)
	if lines.size() > res.items.size() + 1:
		_note += " · " + String(lines[lines.size() - 1])

func _pick_transmog(index: int) -> void:
	var sets: Array = Gear.data().get("armorSets", [])
	Gear.set_transmog(gear, slot, "" if index == 0 else String(sets[index - 1].id))
	changed.emit()
