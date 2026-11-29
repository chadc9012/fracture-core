extends CanvasLayer
## The character menu — Destiny's director for World Fracture (owner, Nov 29: "How do you customize character in game
## without going to shop or home, do we have a menu like destiny" → "Start and create inventory system"). One screen
## over any view that wears the on-foot controls (touch_controls.gd's 👤 button, I or Tab on a keyboard, BACK / SELECT on
## a pad, CHARACTER in the pause menu), with the operator standing in the middle and four tabs:
##   GEAR        the worn weapons and armour, the bag for a slot (tap to equip, rarity in colour, power), transmog
##   STYLE       the armour styles you own (gear_store.gd outfits) — the colours your armour wears
##   CLOTHES     everything you own from the clothing stores (wardrobe.gd): outfit, headwear, eyewear, jewellery
##   APPEARANCE  hair, hair colour, facial hair and markings, as the creator offers them (free, as a barber would be)
## Buying stays in the shops; this only puts on what you have. Offline it pauses the game like the pause menu.
## Every change is saved at once (user://inventory.json, user://character.json). On close the live view catches up:
## any view's `gear` dictionary is refreshed in place (so a view never saves a stale copy over it), gunplay re-reads the
## worn guns, and the player's body is re-dressed (operator_player.gd `restyle`).

signal closed

const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Wardrobe := preload("res://scripts/character/wardrobe.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const Player := preload("res://scripts/player/operator_player.gd")

const TABS := ["GEAR", "STYLE", "CLOTHES", "APPEARANCE"]
const RARITY := { "exotic": Color(1.0, 0.83, 0.3), "legendary": Color(0.78, 0.55, 1.0), "epic": Color(0.78, 0.55, 1.0), "rare": Color(0.45, 0.7, 1.0),
	"uncommon": Color(0.5, 0.95, 0.55), "common": Color(0.9, 0.92, 0.95) }
## the appearance rows: [look key, catalog list, label]
const LOOKS := [["hair", "hair", "HAIR"], ["hairColor", "hairColors", "HAIR COLOUR"], ["beard", "beards", "FACIAL HAIR"]]

var gear: Dictionary
var look: Dictionary
var profile: Dictionary
var tab := "GEAR"
var slot := "primary"
var civ := false            # the preview out of uniform (the clothes tab) or in armour
var gear_dirty := false
var look_dirty := false
var _froze := false

var _head: Label
var _sub: Label
var _tabs: HBoxContainer
var _list: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _view: SubViewport
var _stage: Node3D
var _model: Node3D
var _spin := 0.0
var _drag := false

static func open(tree: SceneTree) -> Node:
	var existing := tree.root.get_node_or_null("CharacterMenu")
	if existing:
		return existing
	var m = load("res://scripts/front/character_menu.gd").new()
	m.name = "CharacterMenu"
	tree.root.add_child(m)
	return m

static func is_open(tree: SceneTree) -> bool:
	return tree.root.has_node("CharacterMenu")

func _ready() -> void:
	layer = 88
	process_mode = Node.PROCESS_MODE_ALWAYS
	gear = Gear.load_save()
	look = Store.load_look()
	look.erase("hero")
	profile = Gear.profile_load()
	var body := _live_body()
	civ = body != null and bool(body.get("civilian"))
	_build_ui()
	_build_stage()
	_refresh()
	var online: bool = load("res://scripts/front/pause_menu.gd").is_online(get_tree())
	if not online and not get_tree().paused:
		get_tree().paused = true
		_froze = true

## the player's own body in the view underneath (operator_player.gd joins "operator_body" when it takes the camera)
func _live_body() -> Node:
	for n in get_tree().get_nodes_in_group("operator_body"):
		if is_instance_valid(n) and n.is_inside_tree() and n is Node3D and (n as Node3D).is_visible_in_tree():
			return n
	return null

# --- layout ------------------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_top = 10
	col.offset_bottom = -10
	col.add_theme_constant_override("separation", 8)
	root.add_child(col)
	# header: who, class, level, power, Nex · CLOSE
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	_head = Label.new()
	_head.add_theme_font_size_override("font_size", 24)
	who.add_child(_head)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 14)
	_sub.modulate = Color(0.7, 0.82, 0.95)
	who.add_child(_sub)
	var close := Button.new()
	close.text = "✕ CLOSE"
	close.custom_minimum_size = Vector2(110, 48)
	close.pressed.connect(close_menu)
	top.add_child(close)
	# the operator, turning; drag to turn them yourself
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size = Vector2(0, 330)
	frame.size_flags_vertical = Control.SIZE_FILL
	frame.gui_input.connect(_stage_input)
	col.add_child(frame)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	frame.add_child(_view)
	# tabs
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	col.add_child(_tabs)
	for t in TABS:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func() -> void: show_tab(t))
		_tabs.add_child(b)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 13)
	_note.modulate = Color(0.65, 0.78, 0.9)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_note)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

func _build_stage() -> void:
	_stage = Node3D.new()
	_view.add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.9)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, 30, 0)
	key.light_energy = 1.4
	_stage.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 0.9
	rim.light_color = Color(0.55, 0.8, 1.0)
	_stage.add_child(rim)
	var floor_ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55
	disc.bottom_radius = 0.55
	disc.height = 0.02
	floor_ring.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.25, 0.75, 1.0, 0.25)
	fm.emission_enabled = true
	fm.emission = Color(0.2, 0.6, 1.0)
	fm.emission_energy_multiplier = 0.6
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	floor_ring.mesh.surface_set_material(0, fm)
	_stage.add_child(floor_ring)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.0, 3.5)
	_stage.add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	_dress_model()

## the operator as the menu shows them: in armour (their frame's suit, the worn style's colours) or out of uniform in
## the clothes they have on
func _dress_model() -> void:
	if _model:
		_model.queue_free()
	_model = Player.new()
	_model.civilian = civ
	_stage.add_child(_model)
	var l := look.duplicate(true)
	if not civ:
		l.hero = true
	_model.build(l)
	_model.rotation.y = _spin
	if not civ and _model.rig:
		OutfitLook.apply(_model.rig, Gear.outfit(str(gear.get("outfit", ""))))

func _process(dt: float) -> void:
	if _model and not _drag:
		_spin += dt * 0.35
	if _model:
		_model.rotation.y = _spin

func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		_drag = (e as InputEventMouseButton).pressed
	elif e is InputEventScreenTouch:
		_drag = (e as InputEventScreenTouch).pressed
	elif e is InputEventMouseMotion and _drag:
		_spin += (e as InputEventMouseMotion).relative.x * 0.012
	elif e is InputEventScreenDrag:
		_spin += (e as InputEventScreenDrag).relative.x * 0.012

# --- tabs ------------------------------------------------------------------------------------------------------------

func show_tab(t: String) -> void:
	tab = t
	var want_civ := (t == "CLOTHES" or t == "APPEARANCE")
	if t == "GEAR" or t == "STYLE":
		want_civ = false
	if want_civ != civ:
		civ = want_civ
		_dress_model()
	_refresh()
	_scroll.scroll_vertical = 0

func _refresh() -> void:
	var level := Progression.level_for(int(profile.get("xp", 0)))
	var frame := Catalog.find("frames", String(look.get("frame", "goliath")))
	var name_s := String(look.get("name", "")).strip_edges()
	_head.text = (name_s if name_s != "" else "OPERATOR").to_upper()
	_sub.text = "%s · LEVEL %d · POWER %d · %d NEX" % [String(frame.get("class", "")), level,
		int(Gear.operator_power(gear, level)), int(profile.get("nex", 0))]
	for b: Button in _tabs.get_children():
		b.button_pressed = b.text == tab
	for c in _list.get_children():
		c.queue_free()
	match tab:
		"GEAR":
			_gear_tab()
		"STYLE":
			_style_tab()
		"CLOTHES":
			_clothes_tab()
		"APPEARANCE":
			_appearance_tab()

func _heading(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = Color(0.55, 0.85, 1.0)
	_list.add_child(l)

func _row(text: String, on: bool, tint: Color, act: Callable, height := 52) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", 14)
	b.focus_mode = Control.FOCUS_NONE
	b.modulate = Color(0.55, 1.0, 0.8) if on else tint
	b.pressed.connect(act)
	_list.add_child(b)
	return b

## the worn slots as a grid (weapons then armour), then the bag for the picked slot, and transmog for armour
func _gear_tab() -> void:
	_note.text = "Tap a slot, then a piece in the bag to equip it. Tap the worn piece again to take it off."
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_list.add_child(grid)
	for s in Gear.WEAPON_SLOTS + Gear.ARMOR_SLOTS:
		var it := Gear.worn(gear, s)
		var b := Button.new()
		b.text = "%s\n%s" % [String(Gear.SLOT_NAME[s]).to_upper(), ("%s\n%d" % [it.name, int(it.power)]) if not it.is_empty() else "—"]
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76)
		b.add_theme_font_size_override("font_size", 12)
		b.focus_mode = Control.FOCUS_NONE
		if s == slot:
			b.modulate = Color(0.55, 1.0, 0.8)
		elif not it.is_empty():
			b.modulate = RARITY.get(String(it.get("rarity", "")).to_lower(), RARITY.common)
		b.pressed.connect(func() -> void: slot = s; _refresh())
		grid.add_child(b)
	var bag := Gear.in_slot(gear, slot)
	_heading("%s · %d in the bag" % [String(Gear.SLOT_NAME[slot]).to_upper(), bag.size()])
	bag.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.power) > float(b.power))
	for it: Dictionary in bag:
		var on: bool = gear.equipped.get(slot, "") == it.id
		var extra := ""
		if String(it.get("set", "")) != "":
			extra = " · " + String(Gear.armor_set(it.set).get("name", ""))
		var rar := String(it.get("rarity", "")).capitalize()
		_row("%s%s\n%d power · %s%s%s" % [it.name, "   ✓ EQUIPPED" if on else "", int(it.power), String(it.get("element", "KINETIC")).capitalize(),
			(" · " + rar) if rar != "" else "", extra], on, RARITY.get(rar.to_lower(), RARITY.common), func() -> void:
				if on:
					Gear.unequip(gear, slot)
				else:
					Gear.equip(gear, String(it.id))
				_gear_saved())
	if bag.is_empty():
		_note.text = "Nothing for this slot in the bag yet: enemies, bosses, chests and the shops drop gear."
	if slot in Gear.ARMOR_SLOTS:
		_heading("TRANSMOG · this piece's look")
		var cur := str(gear.transmog.get(slot, ""))
		_row("The piece's own look", cur == "", RARITY.common, func() -> void: Gear.set_transmog(gear, slot, ""); _gear_saved(), 44)
		for s: Dictionary in Gear.data().get("armorSets", []):
			if not _owns_set(String(s.id)):
				continue
			_row(String(s.name), cur == String(s.id), RARITY.common, func() -> void: Gear.set_transmog(gear, slot, String(s.id)); _gear_saved(), 44)

## a set's look can be worn once any piece of it has been owned
func _owns_set(set_id: String) -> bool:
	for it: Dictionary in gear.get("items", []):
		if String(it.get("set", "")) == set_id:
			return true
	return false

func _style_tab() -> void:
	_note.text = "Armour styles you own. The shops and drops sell more; you wear them from here."
	var cur := str(gear.get("outfit", ""))
	_row("Standard issue", cur == "", RARITY.common, func() -> void: Gear.wear_outfit(gear, ""); _gear_saved(true))
	var any := false
	for id in gear.get("outfits", []):
		var o := Gear.outfit(String(id))
		if o.is_empty():
			continue
		any = true
		var b := _row("%s\n%s" % [o.name, String(o.get("blurb", ""))], cur == String(id), RARITY.common, func() -> void:
			Gear.wear_outfit(gear, String(id))
			_gear_saved(true), 58)
		var sw := ColorRect.new()
		sw.color = Color(String(o.get("armor", "#888888")))
		sw.custom_minimum_size = Vector2(26, 26)
		sw.position = Vector2(8, 16)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
		b.text = "      " + b.text.replace("\n", "\n      ")
	if not any:
		_heading("No styles bought yet — the Galleria's shops have them.")

func _clothes_tab() -> void:
	_note.text = "What you wear out of uniform. Everything you've bought or own is here."
	for kind in Wardrobe.KINDS:
		var owned: Array = []
		for it: Dictionary in Wardrobe.ITEMS:
			if it.kind == kind and Wardrobe.owns(look, String(it.id)):
				owned.append(it)
		if owned.is_empty():
			continue
		_heading(String(Wardrobe.KIND_NAME[kind]))
		if kind == "hat" or kind == "eyes":
			var none_on := String(look.get(kind, "none")) == "none"
			_row("None", none_on, RARITY.common, func() -> void:
				look[kind] = "none"
				_look_saved(), 44)
		for it: Dictionary in owned:
			var on := Wardrobe.wearing(look, String(it.id))
			_row(Wardrobe.item_name(it) + ("   ✓" if on else ""), on, RARITY.common, func() -> void:
				Wardrobe.put_on(look, String(it.id))
				_look_saved(), 46)

func _appearance_tab() -> void:
	if String(look.get("body", "")) == "robot":
		_note.text = "Plating and optics are set in the creator (☰ MENU → OPERATOR)."
		return
	_note.text = "Free restyle. Face, body and skin stay as created (☰ MENU → OPERATOR to remake them)."
	for row: Array in LOOKS:
		var key: String = row[0]
		var opts: Array = Catalog.hair_for(String(look.body)) if row[1] == "hair" else Catalog.list(String(row[1]))
		if key == "beard" and String(look.body) == "female":
			continue
		_heading(String(row[2]))
		var pick := OptionButton.new()
		pick.custom_minimum_size = Vector2(0, 48)
		pick.add_theme_font_size_override("font_size", 15)
		pick.focus_mode = Control.FOCUS_NONE
		for i in opts.size():
			pick.add_item(String(opts[i].get("label", opts[i].id)), i)
			if String(opts[i].id) == String(look.get(key, "")):
				pick.select(i)
		pick.item_selected.connect(func(i: int) -> void:
			look[key] = String(opts[i].id)
			_look_saved())
		_list.add_child(pick)
	_heading("MARKINGS (up to %d)" % int(Catalog.data().get("maxMarkings", 4)))
	var marks: Array = look.get("marks", [])
	for m: Dictionary in Catalog.list("markings"):
		var on := String(m.id) in marks
		_row(String(m.label) + ("   ✓" if on else ""), on, RARITY.common, func() -> void:
			var ms: Array = look.get("marks", []).duplicate()
			if String(m.id) in ms:
				ms.erase(String(m.id))
			elif ms.size() < int(Catalog.data().get("maxMarkings", 4)):
				ms.append(String(m.id))
			look.marks = ms
			_look_saved(), 44)

# --- saving ------------------------------------------------------------------------------------------------------------

func _gear_saved(redress := false) -> void:
	Gear.save(gear)
	gear_dirty = true
	if redress:
		_dress_model()
	_refresh()

func _look_saved() -> void:
	look = Store.clean(look)
	Store.save_look(look)
	look_dirty = true
	_dress_model()
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode in [KEY_ESCAPE, KEY_I, KEY_TAB]:
		close_menu()
		get_viewport().set_input_as_handled()
	var j := event as InputEventJoypadButton
	if j and j.pressed and j.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_B]:
		close_menu()
		get_viewport().set_input_as_handled()

func close_menu() -> void:
	if is_queued_for_deletion():
		return
	if _froze:
		get_tree().paused = false
		_froze = false
	_catch_up()
	closed.emit()
	queue_free()

## the view underneath takes the changes: every `gear` dictionary a view holds is refreshed in place (a view that later
## saves its copy must not undo the menu), gunplay re-reads the worn guns, and the player's body is re-dressed
func _catch_up() -> void:
	if gear_dirty:
		var fresh := Gear.load_save()
		for n in get_tree().root.find_children("*", "", true, false):
			if n == self or not ("gear" in n):
				continue
			var g: Variant = n.get("gear")
			if g is Dictionary and (g as Dictionary).has("equipped") and g != gear:
				(g as Dictionary).clear()
				(g as Dictionary).merge(fresh.duplicate(true))
		get_tree().call_group("gunplay", "reload_gear")
	if gear_dirty or look_dirty:
		for b in get_tree().get_nodes_in_group("operator_body"):
			if is_instance_valid(b) and b.has_method("restyle"):
				b.restyle(look, str(gear.get("outfit", "")))

func _exit_tree() -> void:
	if _froze and get_tree():
		get_tree().paused = false
