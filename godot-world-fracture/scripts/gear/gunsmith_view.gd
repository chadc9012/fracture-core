extends Control
## The gunsmith's bench on the phone (gear/gunsmith.gd): today's runes to buy, the runes you carry, and your weapons —
## pick one to evolve it a stage or bind and release its runes. Opened from a weapon shop (shop_view.gd: Rusty Trigger,
## Apex Gear) or Highwatch's Weaponsmith (front/vendor_screen.gd). Emits `changed` after anything that spends or binds
## so the scene saves the gear and the profile.

signal closed
signal changed

const Gear := preload("res://scripts/gear/gear_store.gd")
const Smith := preload("res://scripts/gear/gunsmith.gd")

var smith := "rusty"        # Smith.SMITHS key
var back_label := "← SHOP"
var gear: Dictionary
var profile: Dictionary
var day := -1               # -1: today
var _nex: Label
var _line: Label
var _list: VBoxContainer
var _sel := ""              # the weapon on the bench

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if day < 0:
		day = Gear.today()
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.035, 0.02, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var head := HBoxContainer.new()
	head.position = Vector2(16, 12)
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var close := Button.new()
	close.text = back_label
	close.custom_minimum_size = Vector2(100, 44)
	close.pressed.connect(func():
		if _sel != "":
			_sel = ""
			refresh()
		else:
			closed.emit())
	head.add_child(close)
	var s: Dictionary = Smith.SMITHS.get(smith, Smith.SMITHS.rusty)
	var title := Label.new()
	title.text = "%s · %s" % [s.title, s.name]
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = Color(1.0, 0.7, 0.3)
	head.add_child(title)
	_nex = Label.new()
	_nex.add_theme_font_size_override("font_size", 16)
	head.add_child(_nex)
	_line = Label.new()
	_line.position = Vector2(16, 62)
	_line.modulate = Color(1.0, 0.85, 0.6)
	_line.text = "\"%s\"" % s.line
	add_child(_line)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 92)
	scroll.size = Vector2(size.x - 32, size.y - 106)
	add_child(scroll)
	resized.connect(func(): scroll.size = Vector2(size.x - 32, size.y - 106))
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	refresh()

func say(t: String) -> void:
	_line.text = t
	changed.emit()
	refresh()

func refresh() -> void:
	_nex.text = "%d Nex · %d modules · %d cores · %d runes" % [int(profile.get("nex", 0)), Gear.material(gear, "modules"), Gear.material(gear, "cores"), Smith.runes_owned(gear)]
	for c in _list.get_children():
		c.queue_free()
	if _sel != "" and not Gear.find_any(gear, _sel).is_empty():
		_bench(Gear.find_any(gear, _sel).item)
		return
	_sel = ""
	_head("ON THE BENCH TODAY · RUNES")
	for r in Smith.daily_runes(smith, day):
		var R: Dictionary = Smith.RUNES[r]
		_list.add_child(_row(String(R.name), String(R.text) + ("  ·  you carry %d" % Smith.have(gear, r) if Smith.have(gear, r) > 0 else ""), "%d Nex" % int(R.price), R.color, func(): say(Smith.buy_rune(gear, profile, smith, r, day))))
	_head("YOUR WEAPONS · TAP ONE TO WORK ON IT")
	for it in Smith.bench_weapons(gear):
		var on := Smith.runes_of(it)
		var tag := "%s · %d/%d sockets" % [Smith.stage_name(it).to_upper(), on.size(), Smith.sockets(it)]
		var blurb := "%s · %s · %d power%s" % [Gear.SLOT_NAME.get(String(it.slot), String(it.slot)), Gear.rarity_label(Gear.rarity_of(it)), int(it.power), ("  ·  worn" if Gear.is_worn(gear, String(it.id)) else "")]
		if not on.is_empty():
			blurb += "  ·  " + ", ".join(on.map(func(x): return String(Smith.RUNES[x].name)))
		var id := String(it.id)
		_list.add_child(_row(String(it.name), blurb, tag, Color(1, 1, 1), func():
			_sel = id
			refresh()))

## one weapon on the bench: evolve it, its sockets, the runes you could bind
func _bench(it: Dictionary) -> void:
	var id := String(it.id)
	_head("%s · %s · %d POWER" % [String(it.name).to_upper(), Smith.stage_name(it).to_upper(), int(it.power)])
	var c := Smith.next_cost(it)
	if c.is_empty():
		_list.add_child(_row("Fully evolved", "A %s goes no further than %s." % [Gear.rarity_label(Gear.rarity_of(it)), Smith.stage_name(it)], "", Color(0.7, 0.7, 0.7), func(): pass))
	else:
		_list.add_child(_row("EVOLVE → %s" % String(c.name).to_upper(), "+%d power and a rune socket (%d in all)" % [int(c.power), int(c.stage)],
			"%d Nex · %d modules · %d cores" % [int(c.nex), int(c.modules), int(c.cores)], Color(1.0, 0.75, 0.3), func(): say(Smith.evolve(gear, profile, id))))
	_head("SOCKETS · TAP A RUNE TO RELEASE IT")
	var on := Smith.runes_of(it)
	for i in Smith.sockets(it):
		if i < on.size():
			var r: String = on[i]
			_list.add_child(_row(String(Smith.RUNES[r].name), String(Smith.RUNES[r].text), "release", Smith.RUNES[r].color, func(): say(Smith.unsocket(gear, id, r))))
		else:
			_list.add_child(_row("Empty socket", "Bind a rune you carry below.", "", Color(0.55, 0.55, 0.55), func(): pass))
	if Smith.sockets(it) == 0:
		_list.add_child(_row("No sockets yet", "Evolve it to Tuned for its first.", "", Color(0.55, 0.55, 0.55), func(): pass))
	_head("RUNES YOU CARRY · TAP TO BIND")
	var any := false
	for r in Smith.ORDER:
		if Smith.have(gear, r) <= 0:
			continue
		any = true
		var clash := Smith.conflict(r, on)
		var tag := "x%d" % Smith.have(gear, r) + (("  ·  rejects " + String(Smith.RUNES[clash].name)) if clash != "" else "")
		_list.add_child(_row(String(Smith.RUNES[r].name), String(Smith.RUNES[r].text), tag, Smith.RUNES[r].color, func(): say(Smith.socket(gear, id, r))))
	if not any:
		_list.add_child(_row("None", "Buy one on the bench, or win one from a unique encounter's first clear.", "", Color(0.55, 0.55, 0.55), func(): pass))

func _head(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = Color(1.0, 0.6, 0.25)
	_list.add_child(l)

func _row(title: String, blurb: String, tag: String, col: Color, on: Callable) -> Button:
	var b := Button.new()
	b.text = "%s\n%s%s" % [title, blurb, ("   —   " + tag) if tag != "" else ""]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 14)
	b.modulate = col
	b.pressed.connect(on)
	return b
