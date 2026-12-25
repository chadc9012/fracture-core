extends Control
## A mall shop on the phone (the Dec 4 plan, phase 5): Nova Threads sells the outfits (gear.json), Haven Home the furnishings
## for Apartment 12-04 (gear_store.gd FURNITURE). Nex comes from the profile; what you buy lands in the gear save. Emits
## `changed` after every purchase or wear so the scene can save both.

signal closed
signal changed

const Gear := preload("res://scripts/gear/gear_store.gd")
const JSR := preload("res://scripts/ui/jsr_style.gd")

var shop := "nova"          # "nova" | "haven" (the mall), "apex" | "rusty" (the Nexus avenue's court shops)
var op_power := 100.0       # what a bought weapon or armour piece rolls around (gear_store.buy_offer)
var back_label := "← MALL"
var gear: Dictionary
var profile: Dictionary
var _nex: Label
var _line: Label
var _list: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if shop == "rusty":
		JSR.backdrop(self, 3)     # the black market in the street look (jsr_style.gd)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.02, 0.03, 0.05, 0.96)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
	var head := HBoxContainer.new()
	head.position = Vector2(16, 14)
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var close := Button.new()
	close.text = back_label
	close.custom_minimum_size = Vector2(100, 44)
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	var title := Label.new()
	title.text = { "nova": "NOVA THREADS", "haven": "HAVEN HOME", "apex": "APEX GEAR", "rusty": "RUSTY TRIGGER" }.get(shop, shop.to_upper())
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = { "nova": Color(0.95, 0.4, 0.75), "haven": Color(0.95, 0.75, 0.4), "apex": Color(0.3, 1.0, 0.6), "rusty": Color(1.0, 0.3, 0.2) }.get(shop, Color.WHITE)
	head.add_child(title)
	_nex = Label.new()
	_nex.add_theme_font_size_override("font_size", 18)
	head.add_child(_nex)
	# the gunsmith's bench at the back of the weapon shops (gear/gunsmith.gd): evolve weapons, bind runes
	if shop in ["rusty", "apex"]:
		var smith_b := Button.new()
		smith_b.text = "GUNSMITH · RUNES"
		smith_b.custom_minimum_size = Vector2(170, 44)
		smith_b.modulate = Color(1.0, 0.7, 0.3)
		smith_b.pressed.connect(open_gunsmith)
		head.add_child(smith_b)
		if shop == "rusty":
			JSR.button(smith_b, JSR.ORANGE)
	if shop == "rusty":
		JSR.button(close, JSR.YELLOW)
		title.text = "RUSTY TRIGGER · BLACK MARKET"
		JSR.title(title, 30, JSR.PINK)
		JSR.title(_nex, 22, JSR.LIME)
	_line = Label.new()
	_line.position = Vector2(16, 66)
	_line.modulate = Color(0.6, 1.0, 0.85)
	add_child(_line)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 96)
	scroll.size = Vector2(size.x - 32, size.y - 110)
	add_child(scroll)
	resized.connect(func(): scroll.size = Vector2(size.x - 32, size.y - 110))
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	refresh()

## the bench over the shop; back returns to the shelves
func open_gunsmith() -> Control:
	var v := preload("res://scripts/gear/gunsmith_view.gd").new()
	v.smith = shop
	v.back_label = "← " + { "apex": "APEX GEAR", "rusty": "RUSTY TRIGGER" }.get(shop, "SHOP")
	v.gear = gear
	v.profile = profile
	v.changed.connect(func(): changed.emit())
	v.closed.connect(func():
		v.queue_free()
		refresh())
	add_child(v)
	return v

func refresh() -> void:
	_nex.text = "%d Nex" % int(profile.nex)
	for c in _list.get_children():
		c.queue_free()
	if shop == "nova":
		var none := _row("Nothing over the plate", "the operator's own look", "", gear.outfit == "", func(): Gear.wear_outfit(gear, ""); changed.emit(); refresh())
		_list.add_child(none)
		for o in Gear.data().get("outfits", []):
			var owned: bool = o.id in gear.outfits
			var worn: bool = gear.outfit == o.id
			var tag: String = "worn" if worn else ("owned · tap to wear" if owned else ("%d Nex" % int(o.price) if o.price != null else String(o.source)))
			_list.add_child(_row("%s · %s" % [o.name, o.style], String(o.blurb) + (("  (" + String(o.source) + ")") if not owned else ""), tag, worn, func(): _line.text = Gear.buy_outfit(gear, profile, String(o.id)); changed.emit(); refresh()))
	elif shop == "rusty":
		_rusty_rows()
	elif shop == "apex":
		_line.text = _line.text if _line.text != "" else "Today's stock · new each day"
		for o in Gear.shop_stock(shop, Gear.today()):
			if String(o.kind) == "mod":
				# today's mods (gear_store.gd MODS): unlocked for good, slotted from a piece's card in the character menu
				var have := Gear.owns_mod(gear, String(o.id))
				_list.add_child(_row(String(o.name), String(o.line) + " · unlocks for good", "OWNED" if have else "%d Nex" % int(o.price), have, func(): _line.text = Gear.buy_offer(gear, profile, shop, o, op_power); changed.emit(); refresh()))
				continue
			var kind := ("%s · %s" % [Gear.SLOT_NAME.get(String(o.slot), String(o.slot)), Gear.rarity_label(String(o.rarity))])
			_list.add_child(_row("%s · %s" % [o.name, kind], "%s · rolls ~%d power" % [String(o.element).capitalize(), int(op_power) + int(Gear.SHOPS[shop].bonus)], "%d Nex" % int(o.price), false, func(): _line.text = Gear.buy_offer(gear, profile, shop, o, op_power); changed.emit(); refresh()))
	else:
		for f in Gear.FURNITURE:
			var owned: bool = f.id in gear.furniture
			_list.add_child(_row("%s · %s" % [f.name, String(f.slot).capitalize()], String(f.blurb), "in the apartment" if owned else "%d Nex" % int(f.price), owned, func(): _line.text = Gear.buy_furniture(gear, profile, String(f.id)); changed.emit(); refresh()))

func _row(title: String, blurb: String, tag: String, lit: bool, on: Callable) -> Button:
	var b := Button.new()
	b.text = "%s\n%s%s" % [title, blurb, ("   —   " + tag) if tag != "" else ""]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 14)
	if lit:
		b.modulate = Color(0.6, 1.0, 0.85)
	b.pressed.connect(on)
	return b

## Rusty Trigger's shelves (Nov 29): boss-pool epics, hot loot off a convoy, the week's exotic, contraband
func _rusty_rows() -> void:
	if _line.text == "":
		_line.text = "NO QUESTIONS · STOCK TURNS OVER DAILY, THE RELIC WEEKLY"
	JSR.title(_line, 16, JSR.YELLOW)
	var stock := Gear.shop_stock("rusty", Gear.today())
	var groups := [
		["THE GOOD STUFF · BOSS-GRADE", JSR.PINK, func(o): return o.kind == "weapon" and not o.get("hot", false) and not o.get("exotic", false)],
		["FELL OFF A CONVOY · CHEAP, NO BONUS", JSR.ORANGE, func(o): return o.get("hot", false)],
		["THIS WEEK ONLY · RELIC", JSR.PURPLE, func(o): return o.get("exotic", false)],
		["CONTRABAND · KEEPS FOR GOOD", JSR.CYAN, func(o): return o.kind == "contraband"],
	]
	var bonus := int(Gear.SHOPS.rusty.bonus)
	for g in groups:
		var head := JSR.sticker(String(g[0]), g[1], 18)
		head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_list.add_child(head)
		for o in stock:
			if not (g[2] as Callable).call(o):
				continue
			var tag := "%d Nex" % int(o.price)
			var blurb := ""
			var lit := false
			if o.kind == "contraband":
				lit = Gear.has_contraband(gear, String(o.id))
				tag = "OWNED" if lit else tag
				blurb = String(o.line)
			else:
				var kind := "%s · %s" % [Gear.SLOT_NAME.get(String(o.slot), String(o.slot)), Gear.rarity_label(String(o.rarity))]
				blurb = "%s · %s · rolls ~%d power" % [kind, String(o.element).capitalize(), int(op_power) + (0 if o.get("hot", false) else bonus)]
			var b := _row(String(o.name).to_upper(), blurb, tag, lit, func(): _line.text = Gear.buy_offer(gear, profile, "rusty", o, op_power); changed.emit(); refresh())
			JSR.button(b, (g[1] as Color).lightened(0.35) if not lit else JSR.LIME, 15)
			_list.add_child(b)
