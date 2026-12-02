extends CanvasLayer
## GTA's interaction menu (owner, Dec 1: "Start", after the character menu's report that it was missing): a list down the
## left of the screen that does not stop the game — hold GEAR on the phone (a tap still opens the character menu), M on a
## keyboard. Pages, as GTA's:
##   INVENTORY       what's in your pockets (gear/pockets.gd): snacks and drinks put hull back now and give their buff,
##                   a plate patch fills the shield and plates you — carried from the shopkeepers' TO GO
##   SAVED OUTFITS   the outfits saved in the character menu, one tap to change into
##   EFFECTS         the buffs running and how long they have left
##   CHARACTER MENU  the full Destiny screen (front/character_menu.gd)
## Uses reach the view underneath through the player's gunplay (group "gunplay", `player` in group "operator_body"),
## whose `roster` (enemies.gd) holds the operator's hull and shield.

signal closed

const Pockets := preload("res://scripts/gear/pockets.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const KIND_TAG := { "snack": "SNACK", "drink": "DRINK", "armour": "ARMOUR" }

var page := "main"
var _panel: PanelContainer
var _list: VBoxContainer
var _title: Label
var _foot: Label

static func open(tree: SceneTree) -> Node:
	var existing := tree.root.get_node_or_null("QuickMenu")
	if existing:
		return existing
	var m = load("res://scripts/front/quick_menu.gd").new()
	m.name = "QuickMenu"
	tree.root.add_child(m)
	return m

static func is_open(tree: SceneTree) -> bool:
	return tree.root.has_node("QuickMenu")

func _ready() -> void:
	layer = 86
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.position = Vector2(14, 180)     # under the hull / ammo block and the daily goals
	_panel.custom_minimum_size = Vector2(330, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.86)
	sb.border_color = Color(0.35, 0.75, 1.0, 0.7)
	sb.border_width_top = 3
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_panel.add_child(v)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	v.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	v.add_child(_list)
	_foot = Label.new()
	_foot.add_theme_font_size_override("font_size", 12)
	_foot.modulate = Color(0.65, 0.78, 0.9)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.custom_minimum_size = Vector2(310, 0)
	v.add_child(_foot)
	show_page("main")

func show_page(p: String) -> void:
	page = p
	for c in _list.get_children():
		c.queue_free()
	var prof := Gear.profile_load()
	match p:
		"main":
			_title.text = "INTERACTION"
			var n := 0
			for r in Pockets.list(prof):
				n += int(r.count)
			_item("Inventory", "%d carried  ›" % n, func() -> void: show_page("inventory"))
			var saved: Array = Store.load_look().get("saved_outfits", [])
			_item("Saved Outfits", "%d  ›" % saved.size(), func() -> void: show_page("outfits"))
			var act: Array = Merchants.active(prof, _now()).labels
			_item("Effects", ("%d running  ›" % act.size()) if not act.is_empty() else "none  ›", func() -> void: show_page("effects"))
			_item("Character Menu", "›", func() -> void:
				close_menu()
				load("res://scripts/front/character_menu.gd").open(get_tree()))
			_item("Close", "", close_menu)
			_foot.text = "The game keeps running. Snacks and plates come TO GO from the shopkeepers' counters."
		"inventory":
			_title.text = "INVENTORY"
			var rows := Pockets.list(prof)
			for r: Dictionary in rows:
				var id := String(r.id)
				var u: Dictionary = Pockets.USE.get(String(r.effect), {})
				var what := ("+%d health" % int(u.hull)) if float(u.get("hull", 0.0)) > 0.0 else "full shield"
				_item("%s  ×%d" % [String(r.name), int(r.count)], "%s · %s" % [KIND_TAG.get(r.kind, ""), what], func() -> void: use(id))
			if rows.is_empty():
				_note("Your pockets are empty. Buy food, drinks and plate patches TO GO at a counter.")
			_item("‹ Back", "", func() -> void: show_page("main"))
			_foot.text = "Eating takes the edge off now; the buff runs for the ware's minutes."
		"outfits":
			_title.text = "SAVED OUTFITS"
			var look := Store.load_look()
			var saved: Array = look.get("saved_outfits", [])
			for i in saved.size():
				var idx := i
				_item(String(saved[i].get("name", "Outfit %d" % (i + 1))), "change  ›", func() -> void: wear(idx))
			if saved.is_empty():
				_note("No outfits saved yet: the character menu's OUTFITS tab saves what you're wearing.")
			_item("‹ Back", "", func() -> void: show_page("main"))
			_foot.text = ""
		"effects":
			_title.text = "EFFECTS"
			var act: Array = Merchants.active(prof, _now()).labels
			for l in act:
				_note("◆ " + String(l))
			if act.is_empty():
				_note("Nothing running. Food, coffee and plates give one.")
			_item("‹ Back", "", func() -> void: show_page("main"))
			_foot.text = ""

func _item(label: String, right: String, act: Callable) -> void:
	var b := Button.new()
	b.text = label if right == "" else "%s   —   %s" % [label, right]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(310, 46)
	b.add_theme_font_size_override("font_size", 15)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(act)
	_list.add_child(b)
	if _list.get_child_count() == 1:
		b.call_deferred("grab_focus")

func _note(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(310, 0)
	l.add_theme_font_size_override("font_size", 13)
	_list.add_child(l)

func _now() -> int:
	return int(Time.get_unix_time_from_system())

## the operator's hull and shield in the view underneath (enemies.gd through the player's gunplay), or null
func _roster() -> Object:
	for g in get_tree().get_nodes_in_group("gunplay"):
		var p: Variant = g.get("player")
		if p is Node and (p as Node).is_in_group("operator_body") and (p as Node).is_inside_tree():
			var r: Variant = g.get("roster")
			if r is Object and "hull" in r:
				return r
	return null

## eat / drink / strap on one: the buff saves at once; the hull and shield come back where there's a fight to have them
func use(id: String) -> Dictionary:
	var prof := Gear.profile_load()
	var r := Pockets.use(prof, id, _now())
	if not bool(r.get("ok", false)):
		return r
	Gear.profile_save(prof)
	var roster := _roster()
	if roster:
		if float(r.hull) > 0.0:
			roster.hull = minf(float(roster.hull_max), float(roster.hull) + float(r.hull))
		if float(r.shield) > 0.0 and "shield" in roster:
			roster.shield = maxf(float(roster.shield), float(roster.shield_max) * float(r.shield))
	Sound.sfx("confirm", -6.0)
	_toast("%s%s" % [String(r.name), ("  ·  " + String(r.label)) if String(r.label) != "" else ""])
	show_page("inventory")
	return r

func wear(i: int) -> void:
	var CM := load("res://scripts/front/character_menu.gd")
	var look := Store.load_look()
	var gear := Gear.load_save()
	var style := bool(CM.apply_saved(look, gear, i))
	look = Store.clean(look)
	Store.save_look(look)
	if style:
		Gear.save(gear)
	CM.catch_up(get_tree(), look, gear, style, true)
	_toast("Changed into " + String((look.get("saved_outfits", []) as Array)[i].get("name", "the outfit")))
	show_page("outfits")

func _toast(t: String) -> void:
	for c in get_tree().get_nodes_in_group("touch_controls"):
		if c.has_method("toast"):
			c.toast(t)
			return

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode in [KEY_ESCAPE, KEY_M]:
		if page != "main" and k.keycode == KEY_ESCAPE:
			show_page("main")
		else:
			close_menu()
		get_viewport().set_input_as_handled()
	var j := event as InputEventJoypadButton
	if j and j.pressed and j.button_index == JOY_BUTTON_B:
		if page != "main":
			show_page("main")
		else:
			close_menu()
		get_viewport().set_input_as_handled()

func close_menu() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
