extends CanvasLayer
## The character menu (owner, Nov 29: "a menu like destiny" → "Start and create inventory system" → "Should work more
## like destiny and GTA"). One screen over any view that wears the on-foot controls (touch_controls.gd's GEAR button, I or
## Tab on a keyboard, BACK / SELECT on a pad, CHARACTER in the pause menu, the street's INVENTORY, the globe's ☰ MENU).
##   CHARACTER   Destiny's screen: the operator in the middle, the four weapons down the left, the five armour pieces
##               down the right. Tap a slot: the bag for it pops up as cards (the worn one first, rarity in colour, power
##               up or down against it); tap a card to INSPECT it — the weapon's ten-stat card with bars against the worn
##               one, its perks and element, or the armour's set and its 2- and 4-piece bonuses — and EQUIP. Under the
##               operator: the set bonuses that are live and the armour style.
##   OUTFITS     GTA's wardrobe: SAVED OUTFITS (save what you have on — clothes and armour style — name it, put it back on
##               in one tap, delete it), then everything you own piece by piece, and the armour styles.
##   INVENTORY   Destiny's inventory page: Nex, shards and the materials (Upgrade Modules, Enhancement Cores), what each
##               slot's bag holds of its 9, and the POSTMASTER — gear that arrived to a full bag (21, the oldest lost)
##   VAULT       what you've stowed (500), by weapons / armour; tap one to inspect it and pull it back to the bag
##   LOOK        hair, hair colour, facial hair and markings (free, as a barber would be).
## A piece's inspect card (any tab) also LOCKs it, sends it to the vault or the bag, INFUSEs it (a higher-power piece of
## the same slot feeds it, for modules and Nex) and DISMANTLEs it (two taps: Nex and materials by rarity) — the rules are
## gear_store.gd's (Destiny's inventory; owner, Dec 1: "Don't do snacks do a inventory system like destiny").
## Buying stays in the shops. Offline it pauses the game. Every change saves at once (user://inventory.json,
## user://character.json); on close the live view catches up (`_catch_up`).

signal closed

const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Wardrobe := preload("res://scripts/character/wardrobe.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const ItemIcons := preload("res://scripts/front/item_icons.gd")
const Subclass := preload("res://scripts/combat/subclass.gd")
const Grenades := preload("res://scripts/combat/grenades.gd")
const Abilities := preload("res://scripts/combat/abilities.gd")
const Triumphs := preload("res://scripts/progress/triumphs.gd")
const Season := preload("res://scripts/progress/season.gd")
const Artifact := preload("res://scripts/progress/artifact.gd")
const Collections := preload("res://scripts/progress/collections.gd")   # emblems, transmats, consumables (Jan 2)
const BoardHud := preload("res://scripts/player/board_hud.gd")
const Strikes := preload("res://scripts/combat/strikes.gd")      # the call-down strikes carried (Jan 2)
const Companion := preload("res://scripts/combat/companion.gd")  # the companion at your side (Jan 2)
const Mastery := preload("res://scripts/gear/mastery.gd")        # weapon ranks, reforges, Mastery Rank (Jan 2)
const Foundry := preload("res://scripts/gear/foundry.gd")        # blueprints, parts, builds on a clock (Jan 2)
const Rivens := preload("res://scripts/gear/rivens.gd")          # Fault Mods (Jan 2)
const StoreCatalog := preload("res://scripts/progress/store_catalog.gd")
const IAP := preload("res://scripts/progress/iap.gd")

const TABS := ["CHARACTER", "INVENTORY", "LOCKER", "OUTFITS", "LOOK"]
const RARITY := { "exotic": Color(1.0, 0.8, 0.25), "legendary": Color(0.72, 0.45, 1.0), "epic": Color(0.72, 0.45, 1.0),
	"rare": Color(0.35, 0.62, 1.0), "uncommon": Color(0.4, 0.85, 0.45), "common": Color(0.82, 0.84, 0.88) }
const ELEMENT := { "BALLISTIC": Color(0.92, 0.9, 0.85), "THERMAL": Color(1.0, 0.5, 0.15), "VOLT": Color(0.45, 0.85, 1.0),
	"NULL": Color(0.7, 0.35, 1.0), "CRYO": Color(0.6, 0.9, 1.0), "PLASMA": Color(1.0, 0.35, 0.7), "BIO": Color(0.45, 0.9, 0.4) }
## the stat bars on a weapon card (Weapons.stats), in Destiny's order
const BARS := [["damage", "Impact"], ["range", "Range"], ["stability", "Stability"], ["handling", "Handling"],
	["reload", "Reload Speed"], ["accuracy", "Accuracy"]]
const LOOKS := [["hair", "hair", "HAIR"], ["hairColor", "hairColors", "HAIR COLOUR"], ["beard", "beards", "FACIAL HAIR"]]
const MAX_OUTFITS := 10
const OUTFIT_KEYS := ["outfit", "hat", "eyes", "wear"]

var gear: Dictionary
var look: Dictionary
var profile: Dictionary
var tab := "CHARACTER"
var slot := "primary"
var picking := false        # the bag for `slot` is up
var inspect_id := ""        # the card being inspected (bag, vault or Postmaster)
var infusing := false       # the inspect card lists what could feed it
var modding := false        # the inspect card lists the mods that fit
var subclassing := false    # the SUBCLASS sheet is up (CHARACTER)
var loadouting := false     # the LOADOUTS sheet is up (CHARACTER)
var triumphing := false     # the TRIUMPHS sheet is up (CHARACTER)
var seal_open := ""         # the seal whose triumphs it lists ("" = the seals)
var seasoning := false      # the SEASON PASS sheet is up (CHARACTER)
var nex_store := false      # the NEX STORE sheet is up (CHARACTER)
var iap: Node               # iap.gd: Google Play purchases (the pass, Nex packs)
var vault_filter := "all"   # VAULT: all / weapons / armour
var profile_dirty := false
var _confirm := ""          # the dismantle waiting for its second tap
var _said := ""             # the last thing an action said (under the inspect card's buttons)
var civ := false            # the preview out of uniform (OUTFITS / APPEARANCE) or in armour
var gear_dirty := false
var look_dirty := false
var _froze := false

var _head: Label
var _sub: Label
var _tabs: HBoxContainer
var _stage_box: Control          # CHARACTER: the operator with the slot columns
var _left: VBoxContainer
var _right: VBoxContainer
var _under: Label
var _page: VBoxContainer         # OUTFITS / APPEARANCE: the operator smaller, the list under it
var _list: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _power: Label           # Destiny's ◆ Power, big, top right
var _stats: Label           # the real numbers the gear makes: hull, weapon damage, set bonus
var _spaced: FontVariation  # spaced capitals (the Director's look, front/director.gd)
var _picker: PanelContainer
var _frame: SubViewportContainer
var _view: SubViewport
var _stage: Node3D
var _model: Node3D
var _cam: Camera3D
var _spin := 0.0
var _drag := false
var icons: Node                 # item_icons.gd: the guns rendered from their models for the tiles and cards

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
	icons = ItemIcons.new()
	add_child(icons)
	iap = IAP.get_for(get_tree())
	iap.changed.connect(_on_iap)
	_build_ui()
	_build_tip()
	_build_stage()
	show_tab("CHARACTER")
	var online: bool = load("res://scripts/front/pause_menu.gd").is_online(get_tree())
	if not online and not get_tree().paused:
		get_tree().paused = true
		_froze = true

# --- layout ------------------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_spaced = FontVariation.new()
	_spaced.base_font = ThemeDB.fallback_font
	_spaced.spacing_glyph = 3
	# Destiny's character screen: a dark room with light falling on the operator (a radial wash behind the stage)
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.11, 0.13, 0.17))
	gr.set_color(1, Color(0.015, 0.02, 0.03))
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.42)
	gt.fill_to = Vector2(1.05, 1.0)
	gt.width = 256
	gt.height = 256
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_right = -12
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
	_head.clip_text = true
	_head.add_theme_font_override("font", _spaced)
	_head.add_theme_font_size_override("font_size", 22)
	who.add_child(_head)
	_sub = Label.new()
	_sub.add_theme_font_override("font", _spaced)
	_sub.add_theme_font_size_override("font_size", 12)
	_sub.modulate = Color(0.66, 0.7, 0.76)
	_sub.clip_text = true             # a worn title makes it long: it gives way, never the power or ✕
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(_sub)
	_power = Label.new()
	_power.add_theme_font_size_override("font_size", 30)
	_power.add_theme_color_override("font_color", Color(0.96, 0.82, 0.4))
	top.add_child(_power)
	var close := Button.new()
	close.flat = true
	close.text = "✕"
	close.tooltip_text = "Close (Esc)"
	close.custom_minimum_size = Vector2(52, 48)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(close_menu)
	top.add_child(close)
	# Destiny's top nav
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	col.add_child(_tabs)
	for t in TABS:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_override("font", _spaced)
		b.add_theme_font_size_override("font_size", 11)     # five tabs across a phone held upright
		# the Director's tabs: no box, a white underline under the open one
		var under := StyleBoxFlat.new()
		under.bg_color = Color(0, 0, 0, 0)
		under.border_color = Color(1, 1, 1)
		under.border_width_bottom = 2
		var hover := under.duplicate()
		hover.border_color = Color(1, 1, 1, 0.35)
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", under)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("hover_pressed", under)
		b.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72))
		b.add_theme_color_override("font_pressed_color", Color(0.95, 0.95, 0.97))
		b.add_theme_color_override("font_hover_pressed_color", Color(0.95, 0.95, 0.97))
		b.pressed.connect(func() -> void: show_tab(t))
		_tabs.add_child(b)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.2)
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)
	# the operator, turning (drag to turn); on CHARACTER the slot columns sit either side of them
	_stage_box = Control.new()
	_stage_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_box.custom_minimum_size = Vector2(0, 300)
	col.add_child(_stage_box)
	_frame = SubViewportContainer.new()
	_frame.stretch = true
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.gui_input.connect(_stage_input)
	_stage_box.add_child(_frame)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	_frame.add_child(_view)
	_left = VBoxContainer.new()
	_left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_left.offset_right = 118
	_left.add_theme_constant_override("separation", 6)
	_left.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage_box.add_child(_left)
	_right = VBoxContainer.new()
	_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_right.offset_left = -118
	_right.add_theme_constant_override("separation", 6)
	_right.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage_box.add_child(_right)
	_under = Label.new()
	_under.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_under.offset_top = -64
	_under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_under.add_theme_font_size_override("font_size", 12)
	_under.modulate = Color(0.7, 0.9, 0.8)
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_box.add_child(_under)
	_stats = Label.new()
	_stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_stats.offset_top = 4
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_font_override("font", _spaced)
	_stats.add_theme_font_size_override("font_size", 12)
	_stats.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_box.add_child(_stats)
	# the list pages (OUTFITS, APPEARANCE) and the CHARACTER tab's style row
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
	# the bag / inspect sheet over the lower half (CHARACTER)
	_picker = PanelContainer.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_picker.offset_top = -620
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.1, 0.97)
	sb.border_color = Color(0.3, 0.6, 0.9, 0.6)
	sb.border_width_top = 2
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_picker.add_theme_stylebox_override("panel", sb)
	_picker.visible = false
	root.add_child(_picker)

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
	_cam = Camera3D.new()
	_cam.fov = 30
	_stage.add_child(_cam)
	_cam.current = true
	_frame_camera()

func _frame_camera() -> void:
	if not _cam:
		return
	_cam.position = Vector3(0, 1.0, 4.4 if tab == "CHARACTER" else 3.6)
	_cam.look_at(Vector3(0, 0.92, 0))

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

## the item tooltip (owner's spec, Dec 25: "Make the tooltip follow the mouse cursor with a slight offset and stay clamped
## inside the viewport"): the piece's name, its rarity in its colour, power, slot and element, and each perk with what it
## does; it never takes the mouse (MOUSE_FILTER_IGNORE)
var tip: PanelContainer
var _tip_text: RichTextLabel
var tip_id := ""
func _build_tip() -> void:
	tip = PanelContainer.new()
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.visible = false
	tip.z_index = 50
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.07, 0.94)
	sb.border_color = Color(0.6, 0.6, 0.65)
	sb.set_border_width_all(1)
	sb.border_width_top = 4
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	tip.add_theme_stylebox_override("panel", sb)
	_tip_text = RichTextLabel.new()
	_tip_text.bbcode_enabled = true
	_tip_text.fit_content = true
	_tip_text.scroll_active = false
	_tip_text.custom_minimum_size = Vector2(280, 0)
	_tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_text.add_theme_font_size_override("normal_font_size", 13)
	_tip_text.add_theme_font_size_override("bold_font_size", 16)
	tip.add_child(_tip_text)
	add_child(tip)

func show_tip(id: String) -> void:
	var it := _item(id)
	if it.is_empty() or tip == null:
		return
	tip_id = id
	var rar := Gear.rarity_of(it)
	var rc: Color = RARITY.get(rar, RARITY.common)
	(tip.get_theme_stylebox("panel") as StyleBoxFlat).border_color = rc
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % String(it.name))
	lines.append("[color=#%s]%s[/color]  ·  %s" % [rc.to_html(false), Gear.rarity_label(rar).to_upper(), String(Gear.SLOT_NAME.get(String(it.slot), String(it.slot)))])
	lines.append("✦ %d power%s" % [int(it.get("power", 0)), ("  ·  " + String(it.get("element", "")).capitalize()) if String(it.get("element", "")) != "" and String(it.slot) in Gear.WEAPON_SLOTS else ""])
	if String(it.slot) in ["primary", "secondary", "heavy"]:
		for pk in Weapons.item_perks(String(it.id), Weapons.frame_for(it), rar.to_lower(), String(it.name)):
			var info: Dictionary = Weapons.PERKS.get(String(pk), {})
			lines.append("[color=#e8c45a]%s[/color] — %s" % [String(info.get("name", String(pk).capitalize())), String(info.get("text", ""))])
	_tip_text.text = "\n".join(lines)
	tip.visible = true
	tip.reset_size()
	_place_tip()

func hide_tip() -> void:
	tip_id = ""
	if tip:
		tip.visible = false

## beside the cursor, a little down and right, kept inside the screen
func _place_tip() -> void:
	if tip == null or not tip.visible:
		return
	var vp := get_viewport()
	var m := vp.get_mouse_position()
	var size := tip.get_combined_minimum_size()
	var view := vp.get_visible_rect().size
	var at := m + Vector2(18, 18)
	if at.x + size.x > view.x - 4.0:
		at.x = m.x - size.x - 12.0
	if at.y + size.y > view.y - 4.0:
		at.y = view.y - size.y - 4.0
	tip.position = Vector2(maxf(4.0, at.x), maxf(4.0, at.y))

func _process(dt: float) -> void:
	_place_tip()
	if _model and not _drag:
		_spin += dt * 0.3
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
	picking = false
	inspect_id = ""
	infusing = false
	modding = false
	subclassing = false
	loadouting = false
	triumphing = false
	seal_open = ""
	seasoning = false
	nex_store = false
	var want_civ := t in ["OUTFITS", "LOOK"]
	if want_civ != civ or not _model:
		civ = want_civ
		_dress_model()
	_frame_camera()
	_refresh()
	_scroll.scroll_vertical = 0

func _refresh() -> void:
	hide_tip()
	var level := Progression.level_for(int(profile.get("xp", 0)))
	var frame := Catalog.find("frames", String(look.get("frame", "goliath")))
	var name_s := String(look.get("name", "")).strip_edges()
	_head.text = (name_s if name_s != "" else "OPERATOR").to_upper()
	var pw := int(Gear.operator_power(gear, level))
	var title := Triumphs.worn_title(profile)
	_sub.text = "%s%s  ·  LEVEL %d  ·  %d NEX" % [("◆ %s  ·  " % title.to_upper()) if title != "" else "", String(frame.get("class", "")).to_upper(), level, int(profile.get("nex", 0))]
	_power.text = "◆ %d" % pw
	# the numbers the gear really makes (descent / arrival_view take the hull the same way)
	var hull := float(load("res://scripts/combat/enemies.gd").HULL_MAX) + Gear.hull_bonus(gear) + Progression.hull_bonus(profile)
	var primary := Gear.worn(gear, "primary")
	_stats.text = "HULL %d   ·   ARMOUR +%d   ·   WEAPON DAMAGE ×%.2f" % [int(hull), int(Gear.hull_bonus(gear)),
		Gear.damage_mult(float(primary.get("power", pw))) if not primary.is_empty() else 1.0]
	for b: Button in _tabs.get_children():
		b.button_pressed = b.text == tab
	for c in _list.get_children():
		c.queue_free()
	var on_char := tab == "CHARACTER"
	_left.visible = on_char
	_right.visible = on_char
	_under.visible = on_char
	_stats.visible = on_char
	_stage_box.custom_minimum_size = Vector2(0, 560 if on_char else 300)
	_stage_box.size_flags_vertical = Control.SIZE_EXPAND_FILL if on_char else Control.SIZE_FILL
	_scroll.size_flags_vertical = Control.SIZE_FILL if on_char else Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, 170 if on_char else 0)
	match tab:
		"CHARACTER":
			_character_tab()
		"INVENTORY":
			_inventory_tab()
		"LOCKER":
			_vault_tab()
		"OUTFITS":
			_outfits_tab()
		"LOOK":
			_appearance_tab()
	_picker_refresh()

func _heading(text: String, into: Control = null) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.modulate = Color(0.55, 0.85, 1.0)
	(into if into else _list).add_child(l)

func _row(text: String, on: bool, tint: Color, act: Callable, height := 52, into: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", 14)
	b.focus_mode = Control.FOCUS_NONE
	b.modulate = Color(0.55, 1.0, 0.8) if on else tint
	b.pressed.connect(act)
	(into if into else _list).add_child(b)
	return b

## a slot tile: the rarity as the tile's colour, the element as its stripe, the name and power
func _tile(s: String) -> Button:
	var it := Gear.worn(gear, s)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(112, 76)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	var rc: Color = RARITY.get(String(it.get("rarity", "")).to_lower(), RARITY.common) if not it.is_empty() else Color(0.3, 0.33, 0.38)
	sb.bg_color = Color(rc.r * 0.28, rc.g * 0.28, rc.b * 0.28, 0.92)
	sb.border_color = Color(0.55, 1.0, 0.8) if (picking and s == slot) else rc
	sb.set_border_width_all(3 if (picking and s == slot) else 1)
	sb.border_width_left = 6
	if not it.is_empty():
		sb.border_color = Color(0.55, 1.0, 0.8) if (picking and s == slot) else ELEMENT.get(String(it.get("element", "BALLISTIC")).to_upper(), rc)
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.text = "%s\n%s\n%s" % [String(Gear.SLOT_NAME[s]).to_upper(), String(it.get("name", "—")), ("✦ %d" % int(it.power)) if not it.is_empty() else ""]
	_with_icon(b, sb, it, 34)
	# Destiny's ammo along the tile's foot: white for the primary, green for the special, purple for the heavy
	if Gear.AMMO.has(s):
		var bar := ColorRect.new()
		bar.color = Weapons.AMMO_COLOR[Gear.AMMO[s]]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 1.0
		bar.anchor_bottom = 1.0
		bar.offset_left = 8.0
		bar.offset_right = -4.0
		bar.offset_top = -6.0
		bar.offset_bottom = -3.0
		bar.name = "AmmoBar"
		b.add_child(bar)
	b.pressed.connect(func() -> void:
		slot = s
		picking = true
		inspect_id = ""
		_refresh())
	return b

func _character_tab() -> void:
	for c in _left.get_children() + _right.get_children():
		c.queue_free()
	for s in Gear.WEAPON_SLOTS:
		_left.add_child(_tile(s))
	for s in Gear.ARMOR_SLOTS:
		_right.add_child(_tile(s))
	_under.text = _set_bonus_text()
	_note.text = "Tap a slot to see what you carry for it. Tap a stat for what its tiers do."
	_armour_stats()
	var ch := Subclass.load_choice(_cls())
	var sc: Dictionary = Subclass.SUBCLASSES[ch.id]
	var sb := _row("DISCIPLINE · %s — %s  ›" % [sc.name, String(Abilities.by_id(String(sc.super)).get("name", ""))], false, sc.color,
		func() -> void:
			subclassing = true
			picking = false
			inspect_id = ""
			_refresh(), 46)
	sb.name = "DisciplineRow"
	var waiting := Gear.sealed(gear).size()
	if waiting > 0:
		_row("CIPHERS · %d to decrypt  ›" % waiting, false, RARITY.legendary, func() -> void: show_tab("INVENTORY"), 46)
	var lrow := _row("LOADOUTS · save this build, swap in one tap  ›", false, Color(0.96, 0.82, 0.4), func() -> void:
		loadouting = true
		subclassing = false
		picking = false
		inspect_id = ""
		_said = ""
		_refresh(), 46)
	lrow.name = "LoadoutsRow"
	var ready_n := Triumphs.claimable(profile, gear)
	var trow := _row("HONORS · score %d%s  ›" % [Triumphs.score(profile), ("  ·  %d to claim" % ready_n) if ready_n > 0 else ""], false, Color(0.96, 0.82, 0.4), func() -> void:
		triumphing = true
		seal_open = ""
		subclassing = false
		loadouting = false
		picking = false
		inspect_id = ""
		_said = ""
		_refresh(), 46)
	trow.name = "HonorsRow"
	var sw := Season.waiting(profile)
	var srow := _row("SEASON PASS · rank %d%s%s  ›" % [Season.rank(profile), "  ·  PREMIUM" if Season.owned(profile) else "", ("  ·  %d to claim" % sw) if sw > 0 else ""],
		false, Color(0.55, 0.85, 1.0), func() -> void:
			seasoning = true
			triumphing = false
			subclassing = false
			loadouting = false
			picking = false
			inspect_id = ""
			_said = ""
			_refresh(), 46)
	srow.name = "SeasonRow"
	var nrow := _row("NEX STORE · buy Nex  ›", false, Color(0.96, 0.82, 0.4), func() -> void:
		nex_store = true
		seasoning = false
		triumphing = false
		subclassing = false
		loadouting = false
		picking = false
		inspect_id = ""
		_said = ""
		_refresh(), 46)
	nrow.name = "NexStoreRow"
	var style := Gear.outfit(str(gear.get("outfit", "")))
	_row("ARMOUR STYLE · %s  ›" % String(style.get("name", "Standard issue")), false, RARITY.common,
		func() -> void: show_tab("OUTFITS"), 46)

# --- SUBCLASS (Destiny's): the light, its super, the class ability, the melee, the grenade ----------------------------------

const GRENADE_TEXT := { "BLAST": "explodes, knocks foes back", "BURN": "sets the ground alight", "SMOKE": "a cloud foes can't see through",
	"MINE": "a sticky mine that waits", "MARK": "marks foes: they take more", "PULL": "drags foes into a crush",
	"CHAIN": "lightning jumps between foes, stuns", "HEAL": "a well that heals you inside it" }

## the operator's combat class (character_rig.gd combat_class), the key the subclass is saved under
func _cls() -> String:
	var f := String(look.get("frame", "goliath"))
	return f if Subclass.FOR_CLASS.has(f) else "goliath"

func _subclass_sheet(body: VBoxContainer) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	var sc: Dictionary = Subclass.SUBCLASSES[ch.id]
	# the four lights, side by side
	var lights := HBoxContainer.new()
	lights.add_theme_constant_override("separation", 6)
	body.add_child(lights)
	for id in Subclass.ORDER:
		var s2: Dictionary = Subclass.SUBCLASSES[id]
		var b := Button.new()
		b.name = "Light_" + String(id)
		b.text = String(s2.name)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_override("font", _spaced)
		b.add_theme_font_size_override("font_size", 15)
		var st := StyleBoxFlat.new()
		var c: Color = s2.color
		var on: bool = id == ch.id
		st.bg_color = Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, 0.95) if on else Color(c.r * 0.12, c.g * 0.12, c.b * 0.12, 0.9)
		st.border_color = c if on else Color(c.r, c.g, c.b, 0.4)
		st.set_border_width_all(3 if on else 1)
		st.set_corner_radius_all(32)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", Color(1, 1, 1) if on else Color(c.r, c.g, c.b, 0.9))
		var sid := String(id)
		b.pressed.connect(func() -> void: pick_subclass(sid))
		lights.add_child(b)
	var blurb := Label.new()
	blurb.text = String(sc.text)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_font_size_override("font_size", 13)
	blurb.modulate = sc.color
	body.add_child(blurb)
	var sup := Abilities.by_id(String(sc.super))
	_heading("ULTIMATE", body)
	_row("%s\n%s" % [sup.name, Subclass.TEXT.get(String(sc.super), "")], false, sc.color, func() -> void: pass, 56, body)
	_heading("CLASS ABILITY", body)
	for a in Subclass.CLASS_ABILITIES:
		var ab := Abilities.by_id(String(a))
		var aid := String(a)
		var rb := _row("%s   · %ds\n%s" % [ab.name, int(ab.get("cool", 0)), Subclass.TEXT.get(aid, "")], aid == String(ch.class_ability), Color(0.85, 0.88, 0.94),
			func() -> void: pick_class_ability(aid), 56, body)
		rb.name = "Class_" + aid
	var mel := Abilities.by_id(String(sc.melee))
	_heading("MELEE", body)
	_row("%s   · %ds\n%s" % [mel.name, int(mel.get("cool", 0)), Subclass.TEXT.get(String(sc.melee), "")], false, sc.color, func() -> void: pass, 56, body)
	_heading("GRENADE", body)
	var fr := Subclass.grenade_frame(ch)
	var now := Grenades.load_choice(fr)
	for kind in Grenades.kinds_for(fr):
		var g: Dictionary = Grenades.GRENADES[kind]
		var gk := String(kind)
		var gb := _row("%s   · %d charge%s, %ds\n%s" % [g.name, int(g.charges), "" if int(g.charges) == 1 else "s", int(g.cooldown), GRENADE_TEXT.get(String(g.effect), "")],
			gk == now, Color(0.85, 0.88, 0.94), func() -> void: pick_grenade(fr, gk), 56, body)
		gb.name = "Grenade_" + gk
	# ASPECTS: two of the light's three; FRAGMENTS: as many as the aspects' slots
	_heading("FACETS   pick two", body)
	for a in Subclass.aspects_of(String(ch.id)):
		var ad: Dictionary = Subclass.ASPECTS[a]
		var aid := String(a)
		var on: bool = aid in ch.aspects
		var ab2 := _row("%s%s   · %d fragment slot%s\n%s" % ["◆ " if on else "◇ ", ad.name, int(ad.slots), "" if int(ad.slots) == 1 else "s", ad.text],
			on, sc.color, func() -> void: pick_aspect(aid), 56, body)
		ab2.name = "Facet_" + aid
	var room := Subclass.slots_for(ch.aspects)
	_heading("SHARDS   %d / %d slots" % [(ch.fragments as Array).size(), room], body)
	for f in Subclass.fragments_of(String(ch.id)):
		var fd: Dictionary = Subclass.FRAGMENTS[f]
		var fid := String(f)
		var on: bool = fid in ch.fragments
		var cost := ""
		for k in fd.stat:
			if int(fd.stat[k]) < 0:
				cost += "  ·  %d %s" % [int(fd.stat[k]), Gear.STAT_NAME[k]]
		var fb := _row("%s%s\n%s%s" % ["◆ " if on else "◇ ", fd.name, fd.text, cost], on, Color(0.85, 0.88, 0.94), func() -> void: toggle_fragment(fid), 52, body)
		fb.name = "Shard_" + fid
	if _said != "":
		_heading(_said, body)

# --- SEASON PASS: 100 ranks on the XP, a free track and a premium track ----------------------------------------------

func _season_sheet(body: VBoxContainer) -> void:
	var rk := Season.rank(profile)
	var rp := Season.rank_progress(profile)
	var own := Season.owned(profile)
	var top := Label.new()
	top.text = "RANK %d / %d  ·  %d / %d XP  ·  %d DAYS LEFT" % [rk, Season.RANKS, rp.x, rp.y, Season.days_left()]
	top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_theme_font_override("font", _spaced)
	top.add_theme_font_size_override("font_size", 12)
	body.add_child(top)
	body.add_child(_bar(rp.x, rp.y, Color(0.55, 0.85, 1.0)))
	_artifact_panel(body)
	_collections_panel(body)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 6)
	body.add_child(acts)
	var pl := Label.new()
	pl.text = "◆ PREMIUM+" if Season.has_plus(profile) else ("◆ PREMIUM PASS" if own else "FREE TRACK")
	pl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.4) if own else Color(0.75, 0.8, 0.88))
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(pl)
	for oid in StoreCatalog.season_offers(profile):
		var pid := String(oid)
		var pr: Dictionary = StoreCatalog.PRODUCTS[pid]
		var label: String = { "pass": "GET PREMIUM", "plus": "GET PREMIUM+", "upgrade": "UPGRADE TO PREMIUM+" }.get(String(pr.kind), "GET")
		var ob := _row("%s · %s\n%s" % [label, iap.price(pid), pr.text], false, Color(0.96, 0.82, 0.4), func() -> void: buy_product(pid), 54, body)
		ob.name = { "pass": "BuyPass", "plus": "BuyPlus", "upgrade": "BuyUpgrade" }.get(String(pr.kind), "Buy_" + pid)
	var n := Season.waiting(profile)
	var ca := _small(acts, "CLAIM ALL (%d)" % n, func() -> void: season_claim_all())
	ca.name = "ClaimAll"
	ca.disabled = n == 0
	if _said != "":
		_heading(_said, body)
	var head := HBoxContainer.new()
	body.add_child(head)
	for c in [["RANK", 64.0, false], ["FREE", 0.0, true], ["PREMIUM", 0.0, true]]:
		var hl := Label.new()
		hl.text = String(c[0])
		hl.custom_minimum_size = Vector2(float(c[1]), 0)
		hl.add_theme_font_override("font", _spaced)
		hl.add_theme_font_size_override("font_size", 11)
		hl.modulate = Color(0.6, 0.64, 0.7)
		if bool(c[2]):
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(hl)
	for r in range(1, Season.RANKS + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var rl := Label.new()
		rl.text = str(r)
		rl.custom_minimum_size = Vector2(64, 0)
		rl.add_theme_font_size_override("font_size", 15)
		rl.modulate = Color(1, 1, 1) if r <= rk else Color(0.45, 0.48, 0.54)
		row.add_child(rl)
		for track in ["free", "paid"]:
			var rw := Season.reward(r, track)
			var got := Season.claimed(profile, r, track)
			var can := Season.can_claim(profile, r, track)
			var mark := "✓ " if got else ("◇ " if track == "paid" and not own else "")
			var b := Button.new()
			b.name = "%s_%d" % [track, r]
			b.text = (mark + String(rw.text)) if not rw.is_empty() else "—"
			b.focus_mode = Control.FOCUS_NONE
			b.clip_text = true
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 40)
			b.add_theme_font_size_override("font_size", 12)
			b.disabled = not can
			var tint := Color(0.96, 0.82, 0.4) if track == "paid" else Color(0.85, 0.9, 1.0)
			b.modulate = Color(0.55, 1.0, 0.8) if got else (tint if r <= rk else Color(tint.r, tint.g, tint.b, 0.45))
			var rr := r
			var tr := String(track)
			b.pressed.connect(func() -> void: season_claim(rr, tr))
			row.add_child(b)

# --- real-money purchases (iap.gd, Google Play; the products and list prices in store_catalog.gd) ---------------------------

func buy_product(id: String) -> void:
	var why: String = iap.buy(id)
	_said = why if why != "" else "Google Play is open — finish the purchase there."
	_refresh()

## Google Play finished something (iap.gd granted it into the saved profile): the menu's profile catches up
func _on_iap(message: String) -> void:
	var fresh := Gear.profile_load()
	profile.clear()
	profile.merge(fresh)
	profile_dirty = true
	if message != "":
		_said = message
	_refresh()

func _nex_store_sheet(body: VBoxContainer) -> void:
	var top := Label.new()
	top.text = "You have %d Nex. Nex buys gear, mods, outfits, furniture and Collections pieces; it's earned in play too." % int(profile.get("nex", 0))
	top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_theme_font_size_override("font_size", 13)
	top.modulate = Color(0.75, 0.8, 0.88)
	body.add_child(top)
	if iap.status_text() != "":
		var st := Label.new()
		st.text = iap.status_text()
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.add_theme_font_size_override("font_size", 13)
		st.modulate = Color(1.0, 0.75, 0.45)
		body.add_child(st)
	var best := StoreCatalog.best_value()
	for id in StoreCatalog.NEX_PACKS:
		var pr: Dictionary = StoreCatalog.PRODUCTS[id]
		var pid := String(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var info := _row("◆ %s%s\n%d Nex%s" % [pr.name, "   · BEST VALUE" if pid == best else "", int(pr.nex), ("  +  %d bonus" % int(pr.bonus)) if int(pr.bonus) > 0 else ""],
			false, Color(0.96, 0.82, 0.4), func() -> void: buy_product(pid), 56, row)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bb := _small(row, iap.price(pid), func() -> void: buy_product(pid))
		bb.name = "Buy_" + pid
		bb.custom_minimum_size = Vector2(104, 56)
		bb.size_flags_horizontal = Control.SIZE_SHRINK_END
		bb.add_theme_font_size_override("font_size", 15)
	var offers := StoreCatalog.season_offers(profile)
	if not offers.is_empty():
		_heading("SEASON", body)
	for oid in offers:
		var pass_id := String(oid)
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 6)
		body.add_child(prow)
		var pinfo := _row("%s\n%s" % [StoreCatalog.PRODUCTS[pass_id].name, StoreCatalog.PRODUCTS[pass_id].text], false, Color(0.55, 0.85, 1.0), func() -> void: buy_product(pass_id), 56, prow)
		pinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pb := _small(prow, iap.price(pass_id), func() -> void: buy_product(pass_id))
		pb.name = "Buy_" + pass_id
		pb.custom_minimum_size = Vector2(104, 56)
		pb.size_flags_horizontal = Control.SIZE_SHRINK_END
	var fine := Label.new()
	fine.text = "Prices are Google Play's, in your currency, once the store connects; the ones shown before that are US list prices. Payment happens in Google Play's own window."
	fine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fine.add_theme_font_size_override("font_size", 11)
	fine.modulate = Color(0.55, 0.6, 0.68)
	body.add_child(fine)
	if _said != "":
		_heading(_said, body)

## the season's artifact (progress/artifact.gd): its points and power, five columns of perks; tap one to pick it (or
## take it back), RESET to start over
func _artifact_panel(body: VBoxContainer) -> void:
	_heading("%s  ·  %d / %d PERKS  ·  +%d POWER" % [Artifact.NAME, Artifact.picks(profile).size(), Artifact.points(profile), Artifact.power_bonus(profile)], body)
	var hint := Label.new()
	hint.text = "A perk point every %d season ranks (up to %d), then +1 power a rank (up to +%d). A column opens after %d picks in the ones before it." % [Artifact.RANKS_PER_POINT, Artifact.MAX_POINTS, Artifact.MAX_POWER, Artifact.COLUMN_GATE]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.modulate = Color(0.7, 0.75, 0.84)
	body.add_child(hint)
	var grid := GridContainer.new()
	grid.name = "ArtifactGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	var by_col := [[], [], [], [], []]
	for id in Artifact.PERKS:
		(by_col[int(Artifact.PERKS[id].col)] as Array).append(String(id))
	var picked := Artifact.picks(profile)
	for row in 5:
		for col in 5:
			var id: String = by_col[col][row]
			var pd: Dictionary = Artifact.PERKS[id]
			var on := id in picked
			var open := Artifact.column_open(profile, col)
			var b := Button.new()
			b.name = "Art_" + id
			b.focus_mode = Control.FOCUS_NONE
			b.text = pd.name
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 40)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 10)
			b.modulate = Color(0.96, 0.82, 0.4) if on else (Color(1, 1, 1) if open else Color(1, 1, 1, 0.35))
			b.tooltip_text = pd.text
			b.pressed.connect(func() -> void: artifact_tap(id))
			grid.add_child(b)
	var row2 := HBoxContainer.new()
	body.add_child(row2)
	var note := Label.new()
	note.name = "ArtifactNote"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.text = _art_said if _art_said != "" else "%d perk point%s to spend." % [Artifact.points_free(profile), "" if Artifact.points_free(profile) == 1 else "s"]
	row2.add_child(note)
	var rb := _small(row2, "RESET", artifact_reset)
	rb.name = "ArtifactReset"

## a gun's ornaments (gear_store.gd ornaments): ◀ ▶ through the ones that fit it and "none"; an owned one goes on at
## once, one not owned shows BUY with its Nex price
var _orn_view := {}      # item id → the ornament id being looked at
var _orn_said := ""
func _ornament_row(body: VBoxContainer, it: Dictionary) -> void:
	var id := String(it.id)
	var list: Array = [""]
	for o in Gear.ornaments_for(it):
		list.append(String(o.id))
	var cur := String(_orn_view.get(id, String(it.get("orn", ""))))
	if cur not in list:
		cur = ""
	_heading("ORNAMENT", body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	body.add_child(row)
	var step := func(dir: int) -> void:
		var i := (list.find(cur) + dir + list.size()) % list.size()
		var nid: String = list[i]
		_orn_view[id] = nid
		_orn_said = ""
		if nid == "" or Gear.ornament_owned(profile, nid):
			Gear.set_ornament(gear, id, nid)
			gear_dirty = true
		_refresh()
	var prev := _small(row, "◀", func() -> void: step.call(-1))
	prev.name = "OrnPrev"
	var l := Label.new()
	l.name = "OrnName"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 13)
	var o := Gear.ornament(cur)
	if o.is_empty():
		l.text = "None — the gun as it comes"
	else:
		var worn := String(it.get("orn", "")) == cur
		l.text = "%s%s" % [o.name, "  ·  WORN" if worn else ("" if Gear.ornament_owned(profile, cur) else "  ·  %d NEX" % int(o.cost))]
		if String(o.get("glow", "")) != "":
			l.modulate = Color(String(o.glow)).lightened(0.35)
	row.add_child(l)
	var nxt := _small(row, "▶", func() -> void: step.call(1))
	nxt.name = "OrnNext"
	if not o.is_empty() and not Gear.ornament_owned(profile, cur):
		var buy := _small(row, "BUY", func() -> void:
			var why := Gear.buy_ornament(profile, cur)
			if why == "":
				Gear.profile_save(profile)
				Gear.set_ornament(gear, id, cur)
				gear_dirty = true
				_orn_said = "%s bought and worn." % Gear.ornament(cur).name
			else:
				_orn_said = why
			_refresh())
		buy.name = "OrnBuy"
	if _orn_said != "":
		var nl := Label.new()
		nl.text = _orn_said
		nl.add_theme_font_size_override("font_size", 11)
		body.add_child(nl)

var _art_said := ""
## emblems and transmats (◀ ▶ through them: an owned one is worn at once, one not owned says how to get it, BUY for the
## Nex ones) and the consumables (BUY / USE, a running boost's minutes) — collections.gd
var _col_view := {}          # "emblem" / "transmat" → the id being looked at
var _col_said := ""
func _collections_panel(body: VBoxContainer) -> void:
	for kind in ["emblem", "transmat"]:
		var table: Dictionary = Collections.EMBLEMS if kind == "emblem" else Collections.TRANSMATS
		var ids: Array = table.keys()
		var cur := String(_col_view.get(kind, Collections.worn_id(profile, kind)))
		var owned := ids.filter(func(i) -> bool: return Collections.owns(profile, kind, String(i))).size()
		_heading("%s  ·  %d / %d" % ["EMBLEM" if kind == "emblem" else "TRANSMAT EFFECT", owned, ids.size()], body)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var prev := _small(row, "◀", func() -> void: collection_step(kind, -1))
		prev.name = "ColPrev_" + kind
		prev.size_flags_horizontal = Control.SIZE_FILL
		prev.custom_minimum_size.x = 46
		if kind == "emblem":
			var sw := Control.new()
			sw.name = "EmblemSwatch"
			sw.custom_minimum_size = Vector2(40, 46)
			var em: Dictionary = table[cur]
			sw.draw.connect(func() -> void: BoardHud.draw_emblem(sw, em, Rect2(Vector2.ZERO, sw.size)))
			row.add_child(sw)
		var l := Label.new()
		l.name = "ColName_" + kind
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 13)
		var d: Dictionary = table[cur]
		var worn := Collections.worn_id(profile, kind) == cur
		var how := Collections.how_to_get(profile, kind, cur)
		l.text = "%s%s" % [d.name, "  ·  WORN" if worn else ("" if how == "" else "  ·  " + how)]
		if kind == "transmat":
			l.text += "  (%s)" % String(d.style)
		l.modulate = (d.fg if kind == "emblem" else d.color as Color).lightened(0.3)
		row.add_child(l)
		var nxt := _small(row, "▶", func() -> void: collection_step(kind, 1))
		nxt.name = "ColNext_" + kind
		nxt.size_flags_horizontal = Control.SIZE_FILL
		nxt.custom_minimum_size.x = 46
		if how != "" and String(d.how) == "nex":
			var buy := _small(row, "BUY", func() -> void: collection_buy(kind))
			buy.name = "ColBuy_" + kind
			buy.size_flags_horizontal = Control.SIZE_FILL
			buy.custom_minimum_size.x = 64
	_heading("MASTERY RANK %d  ·  %d / %d MASTERY" % [Mastery.mastery_rank(profile), Mastery.mastery_points(profile), Mastery.points_for(Mastery.mastery_rank(profile) + 1)], body)
	var mhint := Label.new()
	mhint.name = "MasteryHint"
	mhint.text = "Every weapon's ranks count once (%d a rank, by name): rank new weapons to climb." % Mastery.MASTERY_PER_RANK
	mhint.add_theme_font_size_override("font_size", 11)
	mhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(mhint)
	_heading("COMPANION", body)
	var cid := Companion.worn(profile)
	var ctext := "None — you fight alone"
	var ccol := Color(0.7, 0.7, 0.75)
	if cid != "none":
		var cd: Dictionary = Companion.COMPANIONS[cid]
		var cr := Companion.rank(profile, cid)
		var cst := Companion.stage_of(cr)
		var nxt := ""
		if cst + 1 < Companion.STAGES.size():
			var ns: Dictionary = Companion.STAGES[cst + 1]
			nxt = "   ·   EVOLVES AT RANK %d (%s)" % [int(ns.rank), String(ns.ability)]
		var cxp := int((profile.get("companion_xp", {}) as Dictionary).get(cid, 0))
		ctext = "%s   ·   RANK %d / %d   ·   %d / %d XP%s\n%s%s" % [Companion.stage_name(cid, cr).to_upper(), cr, Companion.RANK_MAX, cxp,
			Companion.xp_for(mini(cr + 1, Companion.RANK_MAX)), nxt, cd.text,
			("  Has: " + ", ".join(Companion.abilities(cr))) if not Companion.abilities(cr).is_empty() else ""]
		ccol = Color(0.55, 0.85, 1.0)
	var locked: Array = []
	for k in Companion.COMPANIONS:
		if not Companion.unlocked(profile, k):
			locked.append("%s at level %d" % [Companion.COMPANIONS[k].name, int(Companion.COMPANIONS[k].level)])
	if not locked.is_empty():
		ctext += "\nNext: " + ", ".join(locked)
	var cb := _row(ctext, false, ccol, companion_next, 52, body)
	cb.name = "CompanionRow"
	_heading("CALL-DOWN STRIKES  ·  T + ARROWS (CALL ON THE PHONE)  ·  TAP A SLOT TO SWAP", body)
	var carried := Strikes.carried_in(profile)
	for i in carried.size():
		var sid: String = carried[i]
		var sd: Dictionary = Strikes.spec_at(sid, Strikes.mark(profile, sid))
		var b := _row("%s %s   %s   ·   %ds\n%s" % [String(sd.name).to_upper(), Strikes.MARKS[int(sd.mark)], Strikes.code_text(sid), int(sd.cooldown), sd.text], false, sd.color,
			func() -> void: strike_slot(i), 52, body)
		b.name = "StrikeSlot_%d" % i
	_heading("STRIKE ARMORY", body)
	var lvl := Progression.level_for(int(profile.get("xp", 0)))
	for sid in Strikes.STRIKES:
		var sd: Dictionary = Strikes.STRIKES[sid]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var l := Label.new()
		l.name = "Armory_" + String(sid)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		var own := Strikes.owns(profile, sid)
		var m := Strikes.mark(profile, sid)
		var sh: Dictionary = Strikes.SHOP[sid]
		if own:
			var nxt := ""
			if m < Strikes.UPGRADE_COSTS.size():
				var now_s := Strikes.spec_at(sid, m)
				var up_s := Strikes.spec_at(sid, m + 1)
				nxt = "  →  %s: cooldown %ds → %ds, blast %.1f → %.1f m" % [Strikes.MARKS[m + 1], int(now_s.cooldown), int(up_s.cooldown), float(now_s.radius), float(up_s.radius)]
			l.text = "%s %s%s" % [sd.name, Strikes.MARKS[m], nxt]
		else:
			l.text = "%s  ·  %s\n%s" % [sd.name, ("LEVEL %d" % int(sh.level)) if lvl < int(sh.level) else "%d NEX" % int(sh.price), sd.text]
			l.modulate = Color(1, 1, 1, 0.7 if lvl >= int(sh.level) else 0.45)
		row.add_child(l)
		if not own:
			var bb := _small(row, "BUY %d" % int(sh.price), func() -> void: strike_buy(sid))
			bb.name = "StrikeBuy_" + String(sid)
			bb.size_flags_horizontal = Control.SIZE_FILL
			bb.custom_minimum_size.x = 100
			bb.disabled = lvl < int(sh.level)
		elif m < Strikes.UPGRADE_COSTS.size():
			var ub := _small(row, "%s %d" % [Strikes.MARKS[m + 1], int(Strikes.UPGRADE_COSTS[m])], func() -> void: strike_upgrade(sid))
			ub.name = "StrikeUp_" + String(sid)
			ub.size_flags_horizontal = Control.SIZE_FILL
			ub.custom_minimum_size.x = 110
	_foundry_panel(body)
	_faults_panel(body)
	_heading("CONSUMABLES", body)
	for id in Collections.CONSUMABLES:
		var c: Dictionary = Collections.CONSUMABLES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var l := Label.new()
		l.name = "Cons_" + String(id)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		var left := ""
		if String(c.kind) == "boost":
			var secs := Collections.boost_left(profile, String(c.boost))
			if secs > 0:
				left = "  ·  ACTIVE %d min" % ceili(secs / 60.0)
		l.text = "%s ×%d%s\n%s" % [c.name, Collections.count(profile, id), left, c.text]
		row.add_child(l)
		var b := _small(row, "BUY %d" % int(c.cost), func() -> void: consumable_buy(id))
		b.name = "ConsBuy_" + String(id)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size.x = 86
		var u := _small(row, "USE", func() -> void: consumable_use(id))
		u.name = "ConsUse_" + String(id)
		u.size_flags_horizontal = Control.SIZE_FILL
		u.custom_minimum_size.x = 60
		u.disabled = Collections.count(profile, id) <= 0
	if _col_said != "":
		var note := Label.new()
		note.name = "ColNote"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 11)
		note.text = _col_said
		body.add_child(note)

## the foundry (foundry.gd): the parts carried, the builds on the clock (CLAIM when ready, RUSH for Nex), the blueprints
## (BUILD with their parts, BUY the ones not had)
func _foundry_panel(body: VBoxContainer) -> void:
	var q := Foundry.queue(gear)
	_heading("FOUNDRY  ·  %d / %d BUILDING" % [q.size(), Foundry.QUEUE], body)
	var pl := Label.new()
	pl.name = "FoundryParts"
	var bits: Array = []
	for k in Foundry.PARTS:
		bits.append("%s %d" % [Foundry.PARTS[k].name, Foundry.part(gear, k)])
	bits.append("Reforge Core %d" % Foundry.part(gear, "reforge_core"))
	pl.text = "   ·   ".join(bits)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.add_theme_font_size_override("font_size", 12)
	body.add_child(pl)
	for i in q.size():
		var job: Dictionary = q[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var l := Label.new()
		l.name = "FndJob_%d" % i
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 13)
		var lf := Foundry.left(job)
		l.text = "%s   ·   %s" % [Foundry.BLUEPRINTS[job.bp].name, Foundry.time_text(lf)]
		row.add_child(l)
		if lf <= 0:
			var cb := _small(row, "CLAIM", func() -> void: foundry_claim(i))
			cb.name = "FndClaim_%d" % i
			cb.size_flags_horizontal = Control.SIZE_FILL
			cb.custom_minimum_size.x = 80
		else:
			var rb := _small(row, "RUSH %d" % Foundry.rush_cost(job), func() -> void: foundry_rush(i))
			rb.name = "FndRush_%d" % i
			rb.size_flags_horizontal = Control.SIZE_FILL
			rb.custom_minimum_size.x = 100
	for bp in Foundry.BLUEPRINTS:
		var b: Dictionary = Foundry.BLUEPRINTS[bp]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var l := Label.new()
		l.name = "FndBp_" + String(bp)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		var needs: Array = []
		for k in b.needs:
			needs.append("%d/%d %s" % [mini(Foundry.part(gear, k), int(b.needs[k])), int(b.needs[k]), Foundry.PARTS[k].name])
		if int(b.nex) > 0:
			needs.append("%d Nex" % int(b.nex))
		var mins := int(b.mins)
		l.text = "%s   ·   %s\n%s" % [b.name, ("%dh" % (mins / 60)) if mins >= 60 and mins % 60 == 0 else "%d min" % mins, ", ".join(needs)]
		var own := Foundry.owns(profile, bp)
		if not own:
			l.modulate = Color(1, 1, 1, 0.6)
		row.add_child(l)
		if own:
			var bb := _small(row, "BUILD", func() -> void: foundry_build(bp))
			bb.name = "FndBuild_" + String(bp)
			bb.size_flags_horizontal = Control.SIZE_FILL
			bb.custom_minimum_size.x = 80
			bb.disabled = not Foundry.missing(gear, profile, bp).is_empty() or q.size() >= Foundry.QUEUE
		else:
			var ub := _small(row, "BLUEPRINT %d" % int(b.price), func() -> void: foundry_buy(bp))
			ub.name = "FndBuy_" + String(bp)
			ub.size_flags_horizontal = Control.SIZE_FILL
			ub.custom_minimum_size.x = 130

## every Fault Mod: the veiled ones' challenges, the rolls of the others with REROLL (Fracture Shards)
func _faults_panel(body: VBoxContainer) -> void:
	var fs := Rivens.faults(gear)
	_heading("FAULT MODS  ·  %d  ·  OPEN AT MASTERY RANK %d" % [fs.size(), Rivens.MR_GATE], body)
	if fs.is_empty():
		var nl := Label.new()
		nl.text = "Bosses and lost-sector keepers drop them veiled; kills with a weapon of their type unveil them."
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.add_theme_font_size_override("font_size", 12)
		body.add_child(nl)
	for f in fs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var l := Label.new()
		l.name = "Fault_" + String(f.id)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		l.text = Rivens.text(f)
		l.modulate = Color(0.85, 0.6, 1.0) if not bool(f.veiled) else Color(0.75, 0.75, 0.8)
		row.add_child(l)
		if not bool(f.veiled):
			var fid := String(f.id)
			var rb := _small(row, "REROLL %d" % Rivens.reroll_cost(f), func() -> void: fault_reroll(fid))
			rb.name = "FaultReroll_" + fid
			rb.size_flags_horizontal = Control.SIZE_FILL
			rb.custom_minimum_size.x = 100

func fault_reroll(fid: String) -> void:
	var why := Rivens.reroll(gear, fid, randi())
	_col_said = why if why != "" else "Rerolled: " + Rivens.text(Rivens.find(gear, fid))
	if why == "":
		Gear.save(gear)
		gear_dirty = true
	_refresh()

func fault_attach(fid: String, item_id: String) -> void:
	var at := Gear.find_any(gear, item_id)
	if at.is_empty():
		return
	var why := Rivens.attach(gear, profile, fid, at.item)
	_col_said = why if why != "" else "Attached."
	if why == "":
		Gear.save(gear)
		gear_dirty = true
	_refresh()

func foundry_buy(bp: String) -> void:
	var why := Foundry.buy(profile, bp)
	_col_said = why if why != "" else "The %s blueprint is yours." % Foundry.BLUEPRINTS[bp].name
	Gear.profile_save(profile)
	_refresh()

func foundry_build(bp: String) -> void:
	var why := Foundry.build(gear, profile, bp)
	_col_said = why if why != "" else "Building: %s." % Foundry.BLUEPRINTS[bp].name
	if why == "":
		Gear.save(gear)
		Gear.profile_save(profile)
	_refresh()

func foundry_rush(i: int) -> void:
	var why := Foundry.rush(gear, profile, i)
	_col_said = why if why != "" else "Rushed."
	if why == "":
		Gear.save(gear)
		Gear.profile_save(profile)
	_refresh()

func foundry_claim(i: int) -> void:
	var got := Foundry.claim(gear, profile, i)
	_col_said = ("Claimed: %s%s" % [got.name, " (in your engrams)" if String(got.kind) == "weapon" else ""]) if not got.is_empty() else "Not ready."
	if not got.is_empty():
		Gear.save(gear)
		Gear.profile_save(profile)
		gear_dirty = true
	_refresh()

## reforges a rank-30 weapon (mastery.gd)
var reforge_said := ""
func reforge(id: String) -> void:
	var why := Mastery.reforge(gear, profile, id)
	reforge_said = why if why != "" else "Reforged — back to rank 0, stronger for good."
	if why == "":
		Gear.save(gear)
		Gear.profile_save(profile)
		gear_dirty = true
	_col_said = reforge_said
	_refresh()

## a tap on the companion row: the next one you've opened (or none)
func companion_next() -> void:
	var nid := Companion.cycle(profile)
	_col_said = "Companion: %s" % ("none" if nid == "none" else String(Companion.COMPANIONS[nid].name))
	Gear.profile_save(profile)
	gear_dirty = true
	_refresh()

func strike_buy(sid: String) -> void:
	var why := Strikes.buy(profile, sid)
	_col_said = why if why != "" else "%s bought — code %s." % [Strikes.STRIKES[sid].name, Strikes.code_text(sid)]
	Gear.profile_save(profile)
	_refresh()

func strike_upgrade(sid: String) -> void:
	var why := Strikes.upgrade(profile, sid)
	_col_said = why if why != "" else "%s upgraded to %s." % [Strikes.STRIKES[sid].name, Strikes.MARKS[Strikes.mark(profile, sid)]]
	Gear.profile_save(profile)
	_refresh()

## a tap on a strike slot swaps it to the next strike not carried
func strike_slot(i: int) -> void:
	var nid := Strikes.cycle_slot(profile, i)
	if nid == "":
		return
	_col_said = "Slot %d: %s — %s" % [i + 1, Strikes.STRIKES[nid].name, Strikes.code_text(nid)]
	Gear.profile_save(profile)
	_refresh()

func collection_step(kind: String, dir: int) -> void:
	var ids: Array = (Collections.EMBLEMS if kind == "emblem" else Collections.TRANSMATS).keys()
	var cur := String(_col_view.get(kind, Collections.worn_id(profile, kind)))
	var nid: String = ids[(ids.find(cur) + dir + ids.size()) % ids.size()]
	_col_view[kind] = nid
	_col_said = ""
	if Collections.owns(profile, kind, nid):
		Collections.wear(profile, kind, nid)
		Gear.profile_save(profile)
	_refresh()

func collection_buy(kind: String) -> void:
	var cur := String(_col_view.get(kind, Collections.worn_id(profile, kind)))
	var why := Collections.buy(profile, kind, cur)
	if why == "":
		Collections.wear(profile, kind, cur)
		var table: Dictionary = Collections.EMBLEMS if kind == "emblem" else Collections.TRANSMATS
		_col_said = "%s is yours — worn." % table[cur].name
	else:
		_col_said = why
	Gear.profile_save(profile)
	_refresh()

func consumable_buy(id: String) -> void:
	var why := Collections.buy_consumable(profile, id)
	_col_said = why if why != "" else "Bought a %s." % Collections.CONSUMABLES[id].name
	Gear.profile_save(profile)
	_refresh()

func consumable_use(id: String) -> void:
	var said := Collections.use(profile, id)
	_col_said = said.trim_prefix("!")
	Gear.profile_save(profile)
	_refresh()

func artifact_tap(id: String) -> void:
	if id in Artifact.picks(profile):
		Artifact.unpick(profile, id)
		_art_said = "%s taken back." % Artifact.PERKS[id].name
	else:
		var why := Artifact.pick(profile, id)
		_art_said = why if why != "" else "%s — %s." % [Artifact.PERKS[id].name, Artifact.PERKS[id].text]
	Gear.profile_save(profile)
	gear_dirty = true
	_refresh()

func artifact_reset() -> void:
	Artifact.reset(profile)
	_art_said = "The Lens is reset: every point back to spend."
	Gear.profile_save(profile)
	gear_dirty = true
	_refresh()

func _season_power() -> float:
	return Gear.operator_power(gear, Progression.level_for(int(profile.get("xp", 0))))

func season_claim(r: int, track: String) -> void:
	_said = Season.claim(profile, gear, r, track, _season_power(), randi())
	if _said == "":
		_said = "Rank %d: %s." % [r, String(Season.reward(r, track).text)]
	Gear.profile_save(profile)
	profile_dirty = true
	_gear_saved()

func season_claim_all() -> void:
	var n := Season.claim_all(profile, gear, _season_power(), randi())
	_said = "%d reward%s claimed." % [n, "" if n == 1 else "s"]
	Gear.profile_save(profile)
	profile_dirty = true
	_gear_saved()

# --- TRIUMPHS & SEALS (Destiny's): lifetime goals, claimed for Nex and score; a seal's five make its title yours --------

func _bar(value: int, target: int, tint: Color) -> Control:
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.1)
	track.custom_minimum_size = Vector2(0, 6)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = tint
	fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	fill.anchor_right = clampf(float(value) / maxf(1.0, float(target)), 0.0, 1.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	return track

func _triumphs_sheet(body: VBoxContainer) -> void:
	if seal_open == "":
		var held: Array = profile.get("titles", []) if profile.get("titles") is Array else []
		var worn := Triumphs.worn_title(profile)
		for st in Triumphs.SEALS:
			var sid := String(st.id)
			var n := Triumphs.seal_claimed(profile, sid)
			var done := Triumphs.seal_done(profile, sid)
			var b := _row("%s   %d / %d%s\n%s · title: %s" % [st.name, n, (st.triumphs as Array).size(), "   ✦ EMBLEM COMPLETE" if done else "", st.text, st.title],
				false, st.color, func() -> void:
					seal_open = sid
					_said = ""
					_refresh(), 58, body)
			b.name = "Seal_" + sid
			body.add_child(_bar(n, (st.triumphs as Array).size(), st.color))
		_heading("TITLES", body)
		if held.is_empty():
			var l := Label.new()
			l.text = "Complete a seal (or a raid, a World Story, a Unique Scenario) to earn a title to wear under your name."
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 13)
			l.modulate = Color(0.7, 0.75, 0.82)
			body.add_child(l)
		for tt in held:
			var tname := String(tt)
			var tb := _row("%s%s" % [tname.to_upper(), "   ✓ worn" if tname == worn else ""], tname == worn, Color(0.96, 0.82, 0.4), func() -> void: wear_title("" if tname == worn else tname), 44, body)
			tb.name = "Title_" + tname
	else:
		var st := Triumphs.seal(seal_open)
		var sl := Label.new()
		sl.text = "%s — claim all five for the title %s." % [st.text, String(st.title).to_upper()]
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_size_override("font_size", 13)
		sl.modulate = st.color
		body.add_child(sl)
		for tid in st.triumphs:
			var id := String(tid)
			var t: Dictionary = Triumphs.TRIUMPHS[id]
			var prog := Triumphs.progress(profile, gear, id)
			var claimed := Triumphs.is_claimed(profile, id)
			var ready := not claimed and prog >= int(t.target)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			body.add_child(row)
			var shown := ("%d km / %d km" % [prog / 1000, int(t.target) / 1000]) if String(t.kind) == "drive_m" else "%d / %d" % [prog, int(t.target)]
			var main := _row("%s%s   %s\n%s  ·  +%d score, %d Nex" % ["✓ " if claimed else "", t.name, shown, t.text, int(t.score), int(t.nex)],
				claimed, st.color if ready else Color(0.85, 0.88, 0.94), func() -> void: pass, 54, row)
			main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if ready:
				var cb := _small(row, "CLAIM", func() -> void: claim_triumph(id))
				cb.name = "Claim_" + id
				cb.custom_minimum_size = Vector2(96, 54)
				cb.size_flags_horizontal = Control.SIZE_SHRINK_END
			body.add_child(_bar(prog, int(t.target), st.color))
	if _said != "":
		_heading(_said, body)

func claim_triumph(id: String) -> void:
	_said = Triumphs.claim(profile, gear, id)
	if _said == "":
		var t: Dictionary = Triumphs.TRIUMPHS[id]
		_said = "%s claimed: +%d Nex, +%d score." % [t.name, int(t.nex), int(t.score)]
		for st in Triumphs.SEALS:
			if id in st.triumphs and Triumphs.seal_done(profile, String(st.id)):
				_said += "  EMBLEM COMPLETE — the title %s is yours." % String(st.title).to_upper()
		Gear.profile_save(profile)
		profile_dirty = true
	_refresh()

func wear_title(title: String) -> void:
	if Triumphs.wear_title(profile, title):
		Gear.profile_save(profile)
		profile_dirty = true
		_said = ("Wearing %s." % title.to_upper()) if title != "" else "Title off."
	_refresh()

# --- LOADOUTS (Destiny's): the whole build in a slot -------------------------------------------------------------------------

## the name a saved build gets: its light and its kinetic weapon ("VOLT · Spearpoint MK-IV")
func _build_name() -> String:
	var ch := Subclass.load_choice(_cls())
	var w := String(Gear.worn(gear, "primary").get("name", ""))
	return "%s%s" % [Subclass.SUBCLASSES[ch.id].name, (" · " + w) if w != "" else ""]

func _loadouts_sheet(body: VBoxContainer) -> void:
	var lo := Gear.loadout_slots(gear)
	var hint := Label.new()
	hint.text = "Each slot keeps what you wear, its mods, and your subclass with its aspects, fragments and grenade."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.modulate = Color(0.7, 0.75, 0.82)
	body.add_child(hint)
	for i in Gear.LOADOUT_CAP:
		var l: Dictionary = lo[i]
		var idx := i
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		body.add_child(row)
		var tint: Color = Subclass.SUBCLASSES.get(String(l.get("sub", {}).get("id", "")), {}).get("color", Color(0.6, 0.64, 0.7)) if not l.is_empty() else Color(0.5, 0.52, 0.56)
		var on := not l.is_empty() and _wearing_loadout(l)
		var main := _row(("%d · %s%s" % [i + 1, String(l.name), "   ✓" if on else ""]) if not l.is_empty() else "%d · empty" % (i + 1),
			on, tint, (func() -> void: equip_loadout(idx)) if not l.is_empty() else (func() -> void: save_loadout(idx)), 52, row)
		main.name = "Loadout_%d" % i
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sv := _small(row, "SAVE" if l.is_empty() else "SAVE HERE", func() -> void: save_loadout(idx))
		sv.name = "Save_%d" % i
		sv.custom_minimum_size = Vector2(110, 52)
		sv.size_flags_horizontal = Control.SIZE_SHRINK_END
		if not l.is_empty():
			var cl := _small(row, "✕", func() -> void:
				Gear.clear_loadout(gear, idx)
				_said = "Slot %d cleared." % (idx + 1)
				_gear_saved())
			cl.custom_minimum_size = Vector2(48, 52)
			cl.size_flags_horizontal = Control.SIZE_SHRINK_END
	if _said != "":
		_heading(_said, body)

func _wearing_loadout(l: Dictionary) -> bool:
	for slot in l.get("equipped", {}):
		if String(gear.equipped.get(slot, "")) != String(l.equipped[slot]):
			return false
	return String(Subclass.load_choice(_cls()).id) == String(l.get("sub", {}).get("id", ""))

func save_loadout(i: int) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	Gear.save_loadout(gear, i, _build_name(), ch, Grenades.load_choice(Subclass.grenade_frame(ch)), cls)
	_said = "Saved to slot %d." % (i + 1)
	_gear_saved()

func equip_loadout(i: int) -> void:
	var r := Gear.apply_loadout(gear, i)
	if not bool(r.get("ok", false)):
		return
	var sub: Dictionary = r.get("sub", {})
	if not sub.is_empty():
		var cls := _cls()
		Subclass.save_choice(cls, sub)
		if String(r.get("grenade", "")) != "":
			Grenades.save_choice(Subclass.grenade_frame(sub), String(r.grenade))
	_said = "Loadout %d on.%s" % [i + 1, ("  %d piece%s missing (dismantled, or no room in the bag)." % [int(r.missing), "" if int(r.missing) == 1 else "s"]) if int(r.missing) > 0 else ""]
	_gear_saved()

func pick_aspect(id: String) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	_said = Subclass.pick_aspect(ch, id)
	Subclass.save_choice(cls, ch)
	gear_dirty = true
	_refresh()

func toggle_fragment(id: String) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	_said = Subclass.toggle_fragment(ch, id)
	if _said == "":
		Subclass.save_choice(cls, ch)
		gear_dirty = true
	_refresh()

func pick_subclass(id: String) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	ch.id = id
	ch.erase("aspects")       # the new light keeps its own build
	ch.erase("fragments")
	_said = ""
	Subclass.save_choice(cls, ch)
	gear_dirty = true      # the views' gunplay re-reads its kit and grenades (catch_up → reload_gear)
	_refresh()

func pick_class_ability(id: String) -> void:
	var cls := _cls()
	var ch := Subclass.load_choice(cls)
	ch.class_ability = id
	Subclass.save_choice(cls, ch)
	gear_dirty = true
	_refresh()

func pick_grenade(frame: String, kind: String) -> void:
	Grenades.save_choice(frame, kind)
	gear_dirty = true
	_refresh()

## the six armour stats (Armor 3.0, Jan 1): the worn total out of 200, every point counting, as a bar of ten notches
## of 20; tap one for what it does
func _armour_stats() -> void:
	var tot := Gear.stat_totals(gear)
	var sum := 0
	for k in tot:
		sum += int(tot[k])
	_heading("ARMOUR STATS · TOTAL %d" % sum)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	grid.name = "ArmourStats"
	_list.add_child(grid)
	for k in Gear.STATS:
		var v := int(tot[k])
		var t := v / 20          # notches of 20 up to the cap of 200
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 46)
		b.name = String(k)
		var v2 := VBoxContainer.new()
		v2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v2.add_theme_constant_override("separation", 3)
		b.add_child(v2)
		var l := Label.new()
		l.text = "%s  %d / %d" % [String(Gear.STAT_NAME[k]).to_upper(), v, Gear.STAT_CAP]
		l.add_theme_font_override("font", _spaced)
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", Color(0.96, 0.82, 0.4) if t >= 10 else Color(0.88, 0.9, 0.94))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v2.add_child(l)
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 2)
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v2.add_child(pips)
		for i in 10:
			var p := ColorRect.new()
			p.custom_minimum_size = Vector2(0, 6)
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p.color = Color(0.96, 0.82, 0.4) if i < t else Color(1, 1, 1, 0.14)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pips.add_child(p)
		var kk := String(k)
		b.pressed.connect(func() -> void:
			_note.text = "%s %d of %d: %s — every point counts." % [Gear.STAT_NAME[kk], int(Gear.stat_totals(gear)[kk]), Gear.STAT_CAP, Gear.STAT_TEXT[kk]])
		grid.add_child(b)

## the armour sets' bonuses that are live (Destiny's set bonuses): two pieces, four pieces
func _set_bonus_text() -> String:
	var count := {}
	for s in Gear.ARMOR_SLOTS:
		var it := Gear.worn(gear, s)
		if not it.is_empty() and String(it.get("set", "")) != "":
			count[it.set] = int(count.get(it.set, 0)) + 1
	var lines: Array = []
	for id in count:
		var st := Gear.armor_set(String(id))
		var n: int = count[id]
		if n >= 2:
			var sp := Gear.set_perk(String(st.get("four", {}).get("trigger", ""))) if n >= 4 else {}
			lines.append("%s %d/5 · %s%s%s" % [st.get("name", id), n, String(st.get("two", {}).get("name", "")),
				(" + " + String(st.get("four", {}).get("name", ""))) if n >= 4 else "", (" + " + String(sp.name)) if not sp.is_empty() else ""])
	return "\n".join(lines) if not lines.is_empty() else "No set bonus — wear 2 pieces of a set."

# --- the bag and the inspect card (CHARACTER) ---------------------------------------------------------------------------

func _picker_refresh() -> void:
	for c in _picker.get_children():
		c.queue_free()
	_picker.visible = (tab == "CHARACTER" and (picking or subclassing or loadouting or triumphing or seasoning or nex_store)) or inspect_id != ""
	if not _picker.visible:
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_picker.add_child(v)
	var bar := HBoxContainer.new()
	v.add_child(bar)
	var t := Label.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 17)
	bar.add_child(t)
	var back := Button.new()
	back.text = "‹ BACK" if inspect_id != "" else "✕"
	back.custom_minimum_size = Vector2(80, 42)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void:
		if infusing or modding:
			infusing = false
			modding = false
		elif triumphing and seal_open != "":
			seal_open = ""
		elif subclassing or loadouting or triumphing or seasoning or nex_store:
			subclassing = false
			loadouting = false
			triumphing = false
			seasoning = false
			nex_store = false
		elif inspect_id != "":
			inspect_id = ""
		else:
			picking = false
		_confirm = ""
		_said = ""
		_refresh())
	bar.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	if inspect_id != "":
		var it := _item(inspect_id)
		if it.is_empty():
			inspect_id = ""
			infusing = false
			_picker_refresh()
			return
		slot = String(it.slot)
		t.text = ("REFORGE INTO " if infusing else ("MOD FOR " if modding else "")) + String(it.get("name", "")).to_upper()
		if infusing:
			_infuse_list(body, it)
		elif modding:
			_mod_list(body, it)
		else:
			_inspect(body, it)
		return
	if subclassing:
		t.text = "DISCIPLINE"
		_subclass_sheet(body)
		return
	if loadouting:
		t.text = "LOADOUTS"
		_loadouts_sheet(body)
		return
	if nex_store:
		t.text = "NEX STORE"
		_nex_store_sheet(body)
		return
	if seasoning:
		t.text = String(Season.SEASON.name)
		_season_sheet(body)
		return
	if triumphing:
		t.text = "HONORS  ·  SCORE %d" % Triumphs.score(profile) if seal_open == "" else String(Triumphs.seal(seal_open).name) + " EMBLEM"
		_triumphs_sheet(body)
		return
	var bag := Gear.in_slot(gear, slot)
	var worn_id := String(gear.equipped.get(slot, ""))
	bag.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (String(a.id) == worn_id) != (String(b.id) == worn_id):
			return String(a.id) == worn_id
		return float(a.power) > float(b.power))
	t.text = "%s · %d / %d IN THE BAG" % [String(Gear.SLOT_NAME[slot]).to_upper(), Gear.bag_count(gear, slot), Gear.BAG_CAP]
	if slot in ["helmet", "chest", "gauntlets", "legs"]:
		_appearance_row(body)
	if bag.is_empty():
		_heading("Nothing for this slot yet: enemies, bosses, chests and the shops drop gear.", body)
		return
	var grid := _grid(body)
	for it: Dictionary in bag:
		grid.add_child(_card(it))
	var waiting := 0
	for it: Dictionary in gear.get("postmaster", []):
		if String(it.slot) == slot:
			waiting += 1
	if waiting > 0:
		_heading("The DEAD DROP holds %d more for this slot (INVENTORY)." % waiting, body)

## Destiny's appearance for an armour slot (owner, Jan 2: "Make the armor editable and character like destiny"): the look
## this slot shows on the body, any set that has the piece (armour_parts.gd), whatever piece gives the stats; on the
## helmet, SHOW HELMET puts the face back
const ArmourParts := preload("res://scripts/character/armour_parts.gd")
func _appearance_row(body: VBoxContainer) -> void:
	_heading("APPEARANCE · what this piece looks like on you (the stats stay the worn piece's)", body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	var pick := OptionButton.new()
	pick.name = "AppearancePick"
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.custom_minimum_size = Vector2(0, 44)
	pick.focus_mode = Control.FOCUS_NONE
	pick.add_item("The worn piece's own look", 0)
	var sets := ArmourParts.sets_for(slot, String(look.get("body", "male")))
	var cur := String(gear.get("transmog", {}).get(slot, ""))
	for i in sets.size():
		pick.add_item(String(sets[i].name), i + 1)
		if String(sets[i].id) == cur:
			pick.select(i + 1)
	var s := slot
	pick.item_selected.connect(func(index: int) -> void:
		Gear.set_transmog(gear, s, "" if index == 0 else String(sets[index - 1].id))
		_gear_saved())
	row.add_child(pick)
	if slot == "helmet":
		var show := CheckButton.new()
		show.name = "ShowHelmet"
		show.text = "SHOW HELMET"
		show.focus_mode = Control.FOCUS_NONE
		show.button_pressed = not bool(gear.get("helmet_off", false))
		show.toggled.connect(func(on: bool) -> void:
			if on:
				gear.erase("helmet_off")
			else:
				gear.helmet_off = true
			_gear_saved())
		row.add_child(show)

func _grid(into: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	into.add_child(grid)
	return grid

## an item card: rarity colour, element edge, power against what the slot wears (▲ / ▼), worn / locked; tap to inspect
func _card(it: Dictionary, act := Callable()) -> Button:
	if Gear.is_sealed(it):
		return _engram_card(it)
	var on := Gear.is_worn(gear, String(it.id))
	var worn_p := float(Gear.worn(gear, String(it.slot)).get("power", 0.0))
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 92)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 12)
	var rar := Gear.rarity_of(it)
	var rc: Color = RARITY.get(rar, RARITY.common)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(rc.r * 0.3, rc.g * 0.3, rc.b * 0.3, 0.95)
	sb.border_color = Color(0.55, 1.0, 0.8) if on else ELEMENT.get(String(it.get("element", "BALLISTIC")).to_upper(), rc)
	sb.set_border_width_all(3 if on else 1)
	sb.border_width_left = 6
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	var d := float(it.power) - worn_p
	var arrow := "" if on else ("  ▲%d" % int(d) if d > 0.5 else ("  ▼%d" % int(-d) if d < -0.5 else ""))
	var tag := "EQUIPPED" if on else (String(Gear.SLOT_NAME[it.slot]) if tab != "CHARACTER" else Gear.rarity_label(rar))
	b.text = "%s\n✦ %d%s\n%s%s" % [it.name, int(it.power), arrow, tag, "  · LOCKED" if bool(it.get("locked", false)) else ""]
	_with_icon(b, sb, it, 44)
	# the hover card with a mouse (owner's spec, Dec 25: name, rarity, power, perks, following the cursor)
	var hid := String(it.id)
	b.mouse_entered.connect(func() -> void: show_tip(hid))
	b.mouse_exited.connect(func() -> void: hide_tip())
	if act.is_valid():
		b.pressed.connect(act)
	else:
		var id := String(it.id)
		b.pressed.connect(func() -> void:
			inspect_id = id
			infusing = false
			_confirm = ""
			_said = ""
			_refresh())
	return b

## Destiny's icon: the gun, rendered from its model, across the top of a tile or card; the text moves under it
func _with_icon(b: Button, sb: StyleBoxFlat, it: Dictionary, h: int) -> void:
	if it.is_empty() or not icons:
		return
	var r: TextureRect = icons.icon_rect(it)
	if not r:
		return
	r.name = "Icon"
	r.set_anchors_preset(Control.PRESET_TOP_WIDE)
	r.offset_left = 10
	r.offset_right = -4
	r.offset_top = 3
	r.offset_bottom = h
	b.add_child(r)
	sb.content_margin_top = h - 2
	b.custom_minimum_size.y += h - 20

func _item(id: String) -> Dictionary:
	var at := Gear.find_any(gear, id)
	return at.item if not at.is_empty() else {}

## Destiny's inspect: power against the worn one, the weapon's stat bars (the worn one's value marked) and perks, or the
## armour's set and its bonuses; then EQUIP (or TAKE OFF for the worn piece)
func _inspect(body: VBoxContainer, it: Dictionary) -> void:
	var worn := Gear.worn(gear, slot)
	var on := String(worn.get("id", "")) == String(it.id)
	var rar := String(it.get("rarity", "common"))
	var head := Label.new()
	head.text = "%s %s · %s\n✦ %d POWER%s" % [Gear.rarity_label(rar), String(Gear.SLOT_NAME[slot]).to_lower() + (" weapon" if slot in Gear.WEAPON_SLOTS else ""), String(it.get("element", "BALLISTIC")).capitalize(),
		int(it.power), "" if (on or worn.is_empty()) else "   (worn: %d)" % int(worn.power)]
	head.modulate = RARITY.get(rar.to_lower(), RARITY.common)
	head.add_theme_font_size_override("font_size", 15)
	body.add_child(head)
	if slot in Gear.WEAPON_SLOTS:
		var big: TextureRect = icons.icon_rect(it) if icons else null
		if big:
			big.name = "BigIcon"
			big.custom_minimum_size = Vector2(0, 120)
			body.add_child(big)
		var st := _weapon_stats(it)
		var ws := _weapon_stats(worn) if not worn.is_empty() else {}
		var cat := Label.new()
		cat.text = "%s · %d RPM · %d mag" % [String(st.category).to_upper(), int(st.fire_rate), int(st.magazine)]
		cat.add_theme_font_size_override("font_size", 13)
		body.add_child(cat)
		for row: Array in BARS:
			body.add_child(_stat_bar(String(row[1]), int(st.get(row[0], 0)), int(ws.get(row[0], -1)) if not on else -1))
		var perks: Array = Weapons.item_perks(String(it.id), Weapons.frame_for(it), rar.to_lower(), String(it.name))
		if not perks.is_empty():
			_heading("PERKS", body)
		for p in perks:
			var pd: Dictionary = Weapons.PERKS.get(p, {})
			var l := Label.new()
			l.text = "◆ %s — %s" % [pd.get("name", p), pd.get("text", "")]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 13)
			if pd.get("exotic", false):
				l.modulate = RARITY.exotic
			body.add_child(l)
	# a relic weapon's catalyst (gear_store.gd catalysts): its kills toward the goal, and what it unlocks
	if Gear.has_catalyst(it):
		_heading("CATALYST", body)
		var cl := Label.new()
		cl.name = "Catalyst"
		var cp := Gear.catalyst_perk(it)
		var what := ("%s — %s, and masterworked" % [Weapons.PERKS[cp].name, Weapons.PERKS[cp].text]) if cp != "" else "its strikes hit 20% harder"
		if Gear.catalyzed(it):
			cl.text = "◆ COMPLETE — %s" % what
			cl.modulate = RARITY.exotic
		else:
			cl.text = "%d / %d kills with it → %s" % [int(it.get("cat_kills", 0)), Gear.catalyst_goal(it), what]
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.add_theme_font_size_override("font_size", 13)
		body.add_child(cl)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = Gear.catalyst_goal(it)
		bar.value = int(it.get("cat_kills", 0))
		body.add_child(bar)
	# the weapon's rank from its kills, and the reforge at 30 (mastery.gd)
	if Mastery.ranks(it):
		_heading("RANK", body)
		var rl := Label.new()
		rl.name = "RankLine"
		rl.text = Mastery.line(it)
		rl.add_theme_font_size_override("font_size", 13)
		body.add_child(rl)
		var rb := ProgressBar.new()
		rb.name = "RankBar"
		rb.show_percentage = false
		rb.custom_minimum_size = Vector2(0, 6)
		rb.max_value = 1.0
		rb.step = 0.001
		rb.value = Mastery.share(it)
		body.add_child(rb)
		if Mastery.rank(it) >= Mastery.RANK_MAX and int(it.get("reforged", 0)) < Mastery.REFORGE_MAX:
			var cores := int((gear.get("parts", {}) as Dictionary).get("reforge_core", 0))
			var fb := Button.new()
			fb.name = "Reforge"
			fb.text = "REFORGE  (%s)  →  rank 0, +%d%% damage for good" % ["a Reforge Core" if cores > 0 else "%d Nex" % Mastery.REFORGE_NEX, roundi(Mastery.REFORGE_DAMAGE * 100.0)]
			fb.focus_mode = Control.FOCUS_NONE
			fb.pressed.connect(func() -> void: reforge(String(it.id)))
			body.add_child(fb)
	# the weapon's Fault Mod (rivens.gd): the one on it (DETACH), or the unveiled ones of its type (ATTACH)
	if Mastery.ranks(it):
		_heading("FAULT MOD", body)
		var on_f := Rivens.find(gear, String(it.get("fault", "")))
		if not on_f.is_empty():
			var fl := Label.new()
			fl.name = "FaultOn"
			fl.text = Rivens.text(on_f)
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl.add_theme_font_size_override("font_size", 13)
			fl.modulate = Color(0.85, 0.6, 1.0)
			body.add_child(fl)
			var db := Button.new()
			db.name = "FaultDetach"
			db.text = "DETACH"
			db.focus_mode = Control.FOCUS_NONE
			db.pressed.connect(func() -> void:
				Rivens.detach(it)
				Gear.save(gear)
				gear_dirty = true
				_refresh())
			body.add_child(db)
		else:
			var any := false
			for f in Rivens.faults(gear):
				if bool(f.veiled) or String(f.frame) != Rivens.frame_of(it):
					continue
				any = true
				var fb := Button.new()
				fb.name = "FaultAttach_" + String(f.id)
				fb.text = "ATTACH  " + Rivens.text(f)
				fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				fb.focus_mode = Control.FOCUS_NONE
				var fid := String(f.id)
				fb.pressed.connect(func() -> void: fault_attach(fid, String(it.id)))
				body.add_child(fb)
			if not any:
				var nl := Label.new()
				nl.text = "None for a %s yet: bosses and lost-sector keepers drop them veiled." % Rivens._frame_name(Rivens.frame_of(it))
				nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				nl.add_theme_font_size_override("font_size", 12)
				body.add_child(nl)
	if not Gear.ornaments_for(it).is_empty() and (slot in Gear.WEAPON_SLOTS or slot == "melee"):
		_ornament_row(body, it)
	if slot not in Gear.WEAPON_SLOTS:
		# a relic armour piece's perk, and the one-at-a-time rule (gear_store.gd equip)
		var exo := Gear.exotic_armor(Gear.exo_of(it))
		if not exo.is_empty():
			_heading("RELIC PERK", body)
			var pl := Label.new()
			pl.name = "RelicPerk"
			pl.text = "◆ %s — %s" % [exo.perk, exo.text]
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.add_theme_font_size_override("font_size", 13)
			pl.modulate = RARITY.exotic
			body.add_child(pl)
			var other := Gear.worn_exotic(gear)
			if not on and not other.is_empty() and String(other.id) != String(exo.id):
				var nl := Label.new()
				nl.text = "One relic armour piece at a time: equipping this takes off %s." % other.name
				nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				nl.add_theme_font_size_override("font_size", 12)
				body.add_child(nl)
		var ps := Gear.piece_stats(it)
		var wsx := Gear.piece_stats(worn) if not (worn.is_empty() or on) else {}
		# Armor 3.0: the gear tier and the archetype
		var tl := Label.new()
		tl.name = "ArmourTier"
		var arch: Dictionary = Gear.ARCHETYPES[Gear.archetype_of(it)]
		tl.text = "TIER %d  ·  %s — high %s, then %s" % [Gear.tier_of(it), arch.name, Gear.STAT_NAME[arch.primary], Gear.STAT_NAME[arch.secondary]]
		tl.add_theme_font_size_override("font_size", 13)
		tl.modulate = RARITY.exotic if Gear.tier_of(it) >= 5 else Color(0.86, 0.9, 0.96)
		body.add_child(tl)
		_heading("STATS · TOTAL %d%s" % [Gear.piece_total(it), "" if wsx.is_empty() else "   (worn: %d)" % Gear.piece_total(worn)], body)
		for k in Gear.STATS:
			body.add_child(_stat_bar(String(Gear.STAT_NAME[k]), int(ps.get(k, 0)), int(wsx.get(k, -1)), 30.0))
		var st := Gear.armor_set(String(it.get("set", "")))
		if not st.is_empty():
			_heading(String(st.name).to_upper(), body)
			for k in ["two", "four"]:
				var bonus: Dictionary = st.get(k, {})
				var l := Label.new()
				l.text = "%s · %s — %s" % ["2 pieces" if k == "two" else "4 pieces", bonus.get("name", ""), bonus.get("description", "")]
				# the 4-piece's triggered perk (gear_store.gd set_perks)
				var sp := Gear.set_perk(String(bonus.get("trigger", "")))
				if not sp.is_empty():
					l.text += "\n      + %s: %s" % [sp.name, sp.text]
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.add_theme_font_size_override("font_size", 13)
				body.add_child(l)
	if Gear.tier_of(it) >= 5 and slot in Gear.ARMOR_SLOTS:
		_tune_row(body, it)
	_mod_row(body, it)
	_actions(body, it, on)

## a Tier 5 piece's tuning (Armor 3.0): +5 to one stat, -5 from another; each tap moves the + to the next stat, the -
## coming from the piece's lowest other stat
func _tune_row(body: VBoxContainer, it: Dictionary) -> void:
	var tu: Dictionary = it.get("tune", {}) if it.get("tune") is Dictionary else {}
	var row := HBoxContainer.new()
	body.add_child(row)
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 12)
	l.text = "TUNED · +%d %s, -%d %s" % [Gear.TUNE, Gear.STAT_NAME[tu.up], Gear.TUNE, Gear.STAT_NAME[tu.down]] if not tu.is_empty() else "TUNING · Tier 5: move 5 points between two stats"
	row.add_child(l)
	var id := String(it.id)
	var b := _small(row, "TUNE", func() -> void:
		var i := (Gear.STATS.find(String(tu.get("up", ""))) + 1) % (Gear.STATS.size() + 1)
		if i >= Gear.STATS.size():
			Gear.tune(gear, id, "", "")
		else:
			var up: String = Gear.STATS[i]
			var base := Gear.piece_stats(Gear.find_any(gear, id).item.duplicate().merged({ "tune": null }, true))
			var down := ""
			for k in Gear.STATS:      # the lowest other stat that can give up the full 5
				if k != up and int(base[k]) >= Gear.TUNE and (down == "" or int(base[k]) < int(base[down])):
					down = k
			Gear.tune(gear, id, up, down)
		gear_dirty = true
		_refresh())
	b.name = "TuneButton"

## the inspect card's buttons, Destiny's: EQUIP / TAKE OFF (or TO THE BAG from the vault and the Postmaster), then LOCK,
## VAULT, INFUSE and DISMANTLE (two taps; the second shows what it gives)
func _actions(body: VBoxContainer, it: Dictionary, on: bool) -> void:
	var id := String(it.id)
	var where := String(Gear.find_any(gear, id).get("where", "bag"))
	var main := Button.new()
	main.custom_minimum_size = Vector2(0, 56)
	main.add_theme_font_size_override("font_size", 18)
	main.focus_mode = Control.FOCUS_NONE
	if where == "bag":
		main.text = "TAKE OFF" if on else "EQUIP"
		main.pressed.connect(func() -> void:
			if on:
				Gear.unequip(gear, slot)
			else:
				Gear.equip(gear, id)
			inspect_id = ""
			picking = tab == "CHARACTER"
			_gear_saved())
	else:
		main.text = "TO THE BAG  (%d / %d)" % [Gear.bag_count(gear, String(it.slot)), Gear.BAG_CAP]
		main.disabled = not Gear.bag_has_room(gear, String(it.slot))
		main.pressed.connect(func() -> void:
			_said = Gear.to_bag(gear, id)
			if _said == "":
				_said = "In the bag."
			_gear_saved())
	body.add_child(main)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	body.add_child(row)
	var locked := bool(it.get("locked", false))
	_small(row, "UNLOCK" if locked else "LOCK", func() -> void:
		Gear.set_locked(gear, id, not locked)
		_said = "Unlocked." if locked else "Locked: it can't be dismantled."
		_gear_saved())
	if where != "vault":
		var v := _small(row, "LOCKER", func() -> void:
			_said = Gear.to_vault(gear, id)
			if _said == "":
				_said = "Stowed in the locker."
			_gear_saved())
		v.disabled = on
	var fuel := Gear.infuse_fuel(gear, id)
	var inf := _small(row, "REFORGE (%d)" % fuel.size(), func() -> void:
		infusing = true
		_said = ""
		_refresh())
	inf.disabled = fuel.is_empty()
	var pay: Array = Gear.DISMANTLE[Gear.rarity_of(it)]
	var dis := _small(row, ("SURE? +%d NEX%s" % [int(pay[0]), _mat_text(int(pay[1]), int(pay[2]))]) if _confirm == id else "DISMANTLE", func() -> void:
		if _confirm != id:
			_confirm = id
			_refresh()
			return
		_confirm = ""
		var r := Gear.dismantle(gear, profile, id)
		if bool(r.ok):
			Gear.profile_save(profile)
			profile_dirty = true
			_said = "Dismantled: +%d Nex%s." % [int(r.nex), _mat_text(int(r.modules), int(r.cores))]
			inspect_id = ""
		else:
			_said = String(r.why)
		_gear_saved())
	dis.disabled = on or locked
	if _confirm == id:
		dis.modulate = Color(1.0, 0.55, 0.45)
	if _said != "":
		var l := Label.new()
		l.text = _said
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 13)
		l.modulate = Color(0.7, 0.95, 0.8)
		body.add_child(l)

func _small(row: HBoxContainer, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 12)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(act)
	row.add_child(b)
	return b

func _mat_text(modules: int, cores: int) -> String:
	var t := ""
	if modules > 0:
		t += ", +%d Module%s" % [modules, "" if modules == 1 else "s"]
	if cores > 0:
		t += ", +%d Core%s" % [cores, "" if cores == 1 else "s"]
	return t

## INFUSE: the pieces that can feed this one (more power, same slot, from the bag, the vault or the Postmaster) and the
## cost; tap one to infuse
func _infuse_list(body: VBoxContainer, it: Dictionary) -> void:
	var cost := Gear.infuse_cost(it)
	var head := Label.new()
	head.text = "✦ %d now. Feeding it a stronger %s gives it that power; the other piece is used up.\nCost: %s  (you have %d Modules, %d Cores, %d Nex)" % [
		int(it.power), String(Gear.SLOT_NAME[it.slot]).to_lower(), Gear.cost_text(cost), Gear.material(gear, "modules"), Gear.material(gear, "cores"), int(profile.get("nex", 0))]
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 13)
	body.add_child(head)
	var grid := _grid(body)
	var target := String(it.id)
	for f: Dictionary in Gear.infuse_fuel(gear, target):
		var fid := String(f.id)
		grid.add_child(_card(f, func() -> void: infuse_with(target, fid)))
	if _said != "":
		_heading(_said, body)

func infuse_with(target: String, fuel: String) -> void:
	var r := Gear.infuse(gear, profile, target, fuel)
	infusing = false
	if bool(r.ok):
		Gear.profile_save(profile)
		profile_dirty = true
		_said = "Reforged: ✦ %d." % int(r.power)
	else:
		_said = String(r.why)
	_gear_saved()

## the piece's mod socket: what's in it, and CHANGE
func _mod_row(body: VBoxContainer, it: Dictionary) -> void:
	var m := String(it.get("mod", ""))
	var md: Dictionary = Gear.MODS.get(m, {})
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	body.add_child(h)
	var l := Label.new()
	l.text = ("MOD · %s — %s" % [md.name, md.text]) if not md.is_empty() else "MOD · empty socket"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.modulate = Color(0.55, 0.85, 1.0) if not md.is_empty() else Color(0.6, 0.64, 0.7)
	h.add_child(l)
	var have := Gear.mods_for(it).filter(func(id: String) -> bool: return Gear.owns_mod(gear, id)).size()
	var b := _small(h, "CHANGE (%d)" % have, func() -> void:
		modding = true
		_said = ""
		_refresh())
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(120, 40)

## the mods that fit this piece: the ones unlocked to tap, the rest greyed with where they come from
func _mod_list(body: VBoxContainer, it: Dictionary) -> void:
	var id := String(it.id)
	var cur := String(it.get("mod", ""))
	_row("Empty the socket", cur == "", RARITY.common, func() -> void: slot_mod(id, ""), 44, body)
	for m in Gear.mods_for(it):
		var md: Dictionary = Gear.MODS[m]
		var own := Gear.owns_mod(gear, m)
		var mid := String(m)
		var b := _row("%s%s\n%s" % [md.name, "   ✓" if cur == m else "", md.text if own else (String(md.text) + " · locked: drops, or Apex Gear's mods of the day")],
			cur == m, RARITY.rare if own else Color(0.5, 0.52, 0.56), func() -> void: slot_mod(id, mid), 54, body)
		b.disabled = not own
	if _said != "":
		_heading(_said, body)

func slot_mod(item_id: String, mod_id: String) -> void:
	_said = Gear.socket(gear, item_id, mod_id)
	if _said == "":
		_said = "Mod slotted." if mod_id != "" else "Socket emptied."
		modding = false
	_gear_saved()

# --- INVENTORY and VAULT (Destiny's) --------------------------------------------------------------------------------------

func _inventory_tab() -> void:
	_note.text = "Ciphers to decrypt, currencies, materials and what each slot carries. What arrives to a full slot waits at the Dead Drop."
	var eng: Array = gear.get("engrams", [])
	_heading("CIPHERS   %d / %d" % [eng.size(), Gear.ENGRAM_CAP])
	if eng.is_empty():
		_line("None to decrypt: enemies, chests, bosses and bounties drop them.", "")
	else:
		var dall := _row("DECRYPT ALL", false, RARITY.legendary, func() -> void: decrypt_all(), 44)
		dall.name = "DecryptAll"
		var eg := _grid(_list)
		for it: Dictionary in eng:
			eg.add_child(_engram_card(it))
	# FLAIR (Jan 1): your jumpship and the ride RIDE brings — a tap moves to the next one (gear/flair.gd)
	_heading("FLAIR")
	var Flair = load("res://scripts/gear/flair.gd")
	var sh: String = Flair.ship(profile)
	var sb := _row("JUMPSHIP   %s   (%d)  ›" % [Flair.ship_name(sh), Flair.ships(profile).size()], false, RARITY.legendary, func() -> void:
		_note.text = Flair.set_ship(profile, Flair.next_of(Flair.ships(profile), Flair.ship(profile)))
		Gear.profile_save(profile)
		show_tab("INVENTORY"), 46)
	sb.name = "FlairShip"
	var rd: String = Flair.ride(profile)
	var rb := _row("PERSONAL RIDE   %s   (%d)  ›" % [Flair.ride_name(rd), Flair.rides(profile).size()], false, RARITY.rare, func() -> void:
		var nx: String = Flair.next_of(Flair.rides(profile), Flair.ride(profile))
		if nx != "":
			_note.text = load("res://scripts/garage/vehicle_request.gd").set_personal(profile, nx)
			Gear.profile_save(profile)
		show_tab("INVENTORY"), 46)
	rb.name = "FlairRide"
	var Shells = load("res://scripts/gear/nova_shells.gd")
	var cur: Dictionary = Shells.current(profile)
	var nb := _row("NOVA SHELL   %s   · %s   (%d of %d)  ›" % [String(cur.name), String(cur.says), Shells.owned(profile).size(), Shells.SHELLS.size()], false, cur.color, func() -> void:
		var own: Array = Shells.owned(profile)
		_note.text = Shells.equip(profile, String(own[(own.find(String(Shells.current(profile).id)) + 1) % own.size()]))
		var nxt_locked: Array = Shells.SHELLS.filter(func(x): return not own.has(String(x.id)))
		if not nxt_locked.is_empty():
			_note.text += "   ·   next: %s at level %d" % [String(nxt_locked[0].name), int(nxt_locked[0].level)]
		Gear.profile_save(profile)
		show_tab("INVENTORY"), 46)
	nb.name = "FlairShell"
	# colour sets for the guns and the armour (gear/colour_sets.gd)
	var CS = load("res://scripts/gear/colour_sets.gd")
	for kind in CS.KINDS:
		var k: String = kind
		var cs: Dictionary = CS.chosen(profile, k)
		var tint_col: Color = Color(String(cs.main)) if String(cs.main) != "" else RARITY.common
		var cb := _row("%s   %s   (%d of %d)  ›" % ["GUN COLOURS" if k == "weapons" else "ARMOUR COLOURS", String(cs.name), CS.owned(profile).size(), CS.SETS.size()], false, tint_col, func() -> void:
			_note.text = CS.choose(profile, k, CS.next_id(profile, k))
			Gear.profile_save(profile)
			gear_dirty = true         # on close the guns re-tint (gunplay reload_gear) and the body restyles
			look_dirty = true
			show_tab("INVENTORY"), 46)
		cb.name = "FlairColours_" + k
	_heading("CURRENCIES")
	_line("Nex", str(int(profile.get("nex", 0))))
	_line("Shards", str(int(profile.get("shards", 0))))
	_heading("MATERIALS")
	_line("Tuning Kits", str(Gear.material(gear, "modules")))
	_line("Alloy Cores", str(Gear.material(gear, "cores")))
	_heading("THE BAG")
	for s in Gear.WEAPON_SLOTS + Gear.ARMOR_SLOTS:
		var sl: String = s
		var b := _row("%s   %d / %d" % [String(Gear.SLOT_NAME[sl]), Gear.bag_count(gear, sl), Gear.BAG_CAP], false, RARITY.common, func() -> void:
			show_tab("CHARACTER")
			slot = sl
			picking = true
			_refresh(), 40)
		if Gear.bag_count(gear, sl) >= Gear.BAG_CAP:
			b.modulate = Color(1.0, 0.75, 0.45)
	var owned := Gear.MODS.keys().filter(func(m: String) -> bool: return Gear.owns_mod(gear, m))
	_heading("MODS   %d / %d unlocked" % [owned.size(), Gear.MODS.size()])
	for m in Gear.MODS:
		var md: Dictionary = Gear.MODS[m]
		var kind := "Weapons" if String(md.kind) == "weapon" else String(Gear.SLOT_NAME.get(String(md.kind), md.kind))
		_line(("◆ " if Gear.owns_mod(gear, m) else "◇ ") + "%s  ·  %s" % [md.name, kind], "owned" if Gear.owns_mod(gear, m) else "locked")
	var post: Array = gear.get("postmaster", [])
	_heading("DEAD DROP   %d / %d" % [post.size(), Gear.POSTMASTER_CAP])
	if post.is_empty():
		_line("Nothing waiting.", "")
		return
	_row("PULL ALL THAT FITS", false, Color(0.7, 0.95, 1.0), func() -> void: pull_all(), 44)
	var grid := _grid(_list)
	for it: Dictionary in post:
		grid.add_child(_card(it))

# --- ENGRAMS (Destiny's): a sealed drop in its rarity's colour; tap to decrypt, with the reveal ------------------------------

## an engram drawn as a faceted hexagon in its rarity's colour (Destiny's engram silhouette)
class EngramGlyph extends Control:
	var tint := Color.WHITE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 6:
			var a := -PI / 2.0 + i * TAU / 6.0
			outer.append(c + Vector2(cos(a), sin(a)) * r)
			inner.append(c + Vector2(cos(a + PI / 6.0), sin(a + PI / 6.0)) * r * 0.48)
		draw_circle(c, r * 1.15, Color(tint.r, tint.g, tint.b, 0.12))
		draw_colored_polygon(outer, Color(tint.r * 0.35, tint.g * 0.35, tint.b * 0.35, 0.95))
		draw_colored_polygon(inner, Color(tint.r, tint.g, tint.b, 0.85).lerp(Color.WHITE, 0.25))
		for i in 6:
			draw_line(inner[i], outer[i], Color(tint.r, tint.g, tint.b, 0.9), 2.0, true)
			draw_line(inner[i], outer[(i + 1) % 6], Color(tint.r, tint.g, tint.b, 0.6), 1.5, true)
		draw_polyline(outer + PackedVector2Array([outer[0]]), tint.lerp(Color.WHITE, 0.3), 3.0, true)
		draw_polyline(inner + PackedVector2Array([inner[0]]), Color.WHITE, 1.5, true)

func _engram_card(it: Dictionary) -> Button:
	var rc: Color = RARITY.get(Gear.rarity_of(it), RARITY.common)
	var b := Button.new()
	b.name = "Cipher_" + String(it.id)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 112)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(rc.r * 0.18, rc.g * 0.18, rc.b * 0.18, 0.95)
	sb.border_color = rc
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_top = 62
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, sb)
	b.text = "%s\n%s · TAP TO DECRYPT" % [Gear.engram_name(it).to_upper(), String(Gear.SLOT_NAME.get(String(it.slot), "")).to_upper()]
	var g := EngramGlyph.new()
	g.tint = rc
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_anchors_preset(Control.PRESET_TOP_WIDE)
	g.offset_top = 4
	g.offset_bottom = 60
	b.add_child(g)
	var id := String(it.id)
	b.pressed.connect(func() -> void: decrypt_engram(id))
	return b

## decrypts one engram and plays the reveal over the menu; returns the piece ({} when it wasn't an engram)
func decrypt_engram(id: String) -> Dictionary:
	var it := Gear.decrypt(gear, id)
	if it.is_empty():
		return {}
	_note_decrypts(1)
	_gear_saved()
	_reveal(it)
	return it

func decrypt_all() -> int:
	var n := 0
	var best := {}
	for it: Dictionary in Gear.sealed(gear):
		var got := Gear.decrypt(gear, String(it.id))
		if not got.is_empty():
			n += 1
			if best.is_empty() or int(got.power) > int(best.power):
				best = got
	_note_decrypts(n)
	_gear_saved()
	if not best.is_empty():
		_reveal(best, n)
	return n

## decrypting counts for the daily goals, bounties and the Decrypted triumph (progression.gd event "decrypt")
func _note_decrypts(n: int) -> void:
	if n <= 0:
		return
	for g in Progression.event(profile, "decrypt", n):
		_said = Progression.toast_line(g)
	Gear.profile_save(profile)
	profile_dirty = true

## the reveal: the engram glows and turns, a white flash, then the piece — its rarity, name, power, and the gun itself
var _reveal_node: Control
func _reveal(it: Dictionary, count := 1) -> void:
	if _reveal_node and is_instance_valid(_reveal_node):
		_reveal_node.queue_free()
	var rc: Color = RARITY.get(Gear.rarity_of(it), RARITY.common)
	var root := Control.new()
	root.name = "Reveal"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_reveal_node = root
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.95)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var glyph := EngramGlyph.new()
	glyph.tint = rc
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_preset(Control.PRESET_CENTER)
	glyph.offset_left = -100
	glyph.offset_right = 100
	glyph.offset_top = -170
	glyph.offset_bottom = 30
	glyph.pivot_offset = Vector2(100, 100)
	glyph.scale = Vector2(0.4, 0.4)
	root.add_child(glyph)
	var card := VBoxContainer.new()
	card.name = "Card"
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -220
	card.offset_right = 220
	card.offset_top = -200
	card.offset_bottom = 160
	card.pivot_offset = Vector2(220, 180)
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override("separation", 8)
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	var rar := Label.new()
	rar.text = "%s %s" % [Gear.rarity_of(it).to_upper(), String(Gear.SLOT_NAME.get(String(it.slot), "")).to_upper()]
	rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rar.add_theme_font_override("font", _spaced)
	rar.add_theme_font_size_override("font_size", 14)
	rar.add_theme_color_override("font_color", rc)
	card.add_child(rar)
	var icon: TextureRect = icons.icon_rect(it) if icons else null
	if icon:
		icon.custom_minimum_size = Vector2(0, 130)
		card.add_child(icon)
	var nm := Label.new()
	nm.name = "Name"
	nm.text = String(it.get("name", "")).to_upper()
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.add_theme_font_override("font", _spaced)
	nm.add_theme_font_size_override("font_size", 24)
	card.add_child(nm)
	var pw := Label.new()
	var worn := Gear.worn(gear, String(it.slot))
	var d := int(it.power) - int(worn.get("power", 0))
	pw.text = "◆ %d%s" % [int(it.power), ("   ▲%d" % d) if d > 0 and not worn.is_empty() else ""]
	pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pw.add_theme_font_size_override("font_size", 30)
	pw.add_theme_color_override("font_color", Color(0.96, 0.82, 0.4))
	card.add_child(pw)
	var where := String(Gear.find_any(gear, String(it.id)).get("where", "bag"))
	var sub := Label.new()
	sub.text = ("In your bag." if where == "bag" else "The slot was full: it's at the Dead Drop.") + (("  ·  %d decrypted" % count) if count > 1 else "")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.modulate = Color(0.7, 0.75, 0.82)
	card.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var id := String(it.id)
	if where == "bag":
		var eq := Button.new()
		eq.name = "Equip"
		eq.text = "EQUIP"
		eq.custom_minimum_size = Vector2(150, 48)
		eq.pressed.connect(func() -> void:
			Gear.equip(gear, id)
			close_reveal()
			_gear_saved())
		row.add_child(eq)
	var ok := Button.new()
	ok.name = "Ok"
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(150, 48)
	ok.pressed.connect(close_reveal)
	row.add_child(ok)
	var flash := ColorRect.new()
	flash.color = Color(rc.r, rc.g, rc.b, 0.0).lerp(Color(1, 1, 1, 0.0), 0.6)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	load("res://scripts/audio/sound.gd").sfx("capture", -4.0)
	# the engram swells and turns, the flash, then the piece
	var tw := root.create_tween()
	tw.tween_property(glyph, "scale", Vector2(1.1, 1.1), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(glyph, "rotation", TAU / 6.0, 0.75)
	tw.tween_property(glyph, "scale", Vector2(1.35, 1.35), 0.2)
	tw.parallel().tween_property(flash, "color:a", 0.95, 0.2)
	tw.tween_callback(func() -> void: glyph.visible = false)
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.3).from(Vector2(0.85, 0.85))

func close_reveal() -> void:
	if _reveal_node and is_instance_valid(_reveal_node):
		_reveal_node.queue_free()
	_reveal_node = null

## the Postmaster's pieces into the bag, as many as fit
func pull_all() -> int:
	var moved := 0
	for it: Dictionary in (gear.get("postmaster", []) as Array).duplicate():
		if Gear.bag_has_room(gear, String(it.slot)) and Gear.to_bag(gear, String(it.id)) == "":
			moved += 1
	_note.text = "%d to the bag." % moved
	_gear_saved()
	return moved

func _vault_tab() -> void:
	var vault: Array = gear.get("vault", [])
	_note.text = "LOCKER   %d / %d.  Stow from a piece's card (LOCKER); tap one here to pull it back." % [vault.size(), Gear.VAULT_CAP]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	for f in [["all", "ALL"], ["weapons", "WEAPONS"], ["armour", "ARMOUR"], ["collections", "COLLECTIONS"], ["keepsakes", "KEEPSAKES"]]:
		var key: String = f[0]
		var b := _small(row, String(f[1]), func() -> void:
			vault_filter = key
			_refresh())
		if vault_filter == key:
			b.modulate = Color(0.55, 1.0, 0.8)
	if vault_filter == "collections":
		_collections()
		return
	if vault_filter == "keepsakes":
		_keepsakes()
		return
	var order: Array = Gear.WEAPON_SLOTS + Gear.ARMOR_SLOTS
	var shown: Array = vault.filter(func(it: Dictionary) -> bool:
		return vault_filter == "all" or (vault_filter == "weapons") == (String(it.slot) in Gear.WEAPON_SLOTS))
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.slot != b.slot:
			return order.find(a.slot) < order.find(b.slot)
		return int(a.power) > int(b.power))
	if shown.is_empty():
		_line("The vault is empty.", "")
		return
	var grid := _grid(_list)
	for it: Dictionary in shown:
		grid.add_child(_card(it))

## COLLECTIONS: every piece you've owned, by slot; tap to get a fresh copy at the power it first came at, for Nex
func _collections() -> void:
	var col: Dictionary = gear.get("collected", {})
	_note.text = "COLLECTIONS · %d pieces owned once. Get a fresh copy at its first power for Nex (you have %d)." % [col.size(), int(profile.get("nex", 0))]
	var keys: Array = col.keys()
	var order: Array = Gear.WEAPON_SLOTS + Gear.ARMOR_SLOTS
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ea: Dictionary = col[a]
		var eb: Dictionary = col[b]
		if ea.slot != eb.slot:
			return order.find(ea.slot) < order.find(eb.slot)
		return String(ea.name) < String(eb.name))
	var last := ""
	for k in keys:
		var e: Dictionary = col[k]
		if String(e.slot) != last:
			last = String(e.slot)
			_heading(String(Gear.SLOT_NAME.get(last, last)).to_upper())
		var key := String(k)
		_row("%s   ✦ %d\n%s · %s — %d Nex" % [e.name, int(e.power), Gear.rarity_of(e).capitalize(), String(e.element).capitalize(), Gear.collect_price(e)],
			false, RARITY.get(Gear.rarity_of(e), RARITY.common), func() -> void: pull_collection(key), 52)
	if _said != "":
		_heading(_said)

## KEEPSAKES: what you've bought and kept in the walk-in shops, by where it came from
func _keepsakes() -> void:
	var ks: Dictionary = gear.get("keepsakes", {})
	_note.text = "KEEPSAKES · %d kept. Bought at the shops you've walked into; no stats, just where you've been." % Gear.keepsake_count(gear)
	if ks.is_empty():
		_line("Nothing kept yet — try the shops in Thalassia and the regions.", "")
		return
	var keys: Array = ks.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		if ks[a].from != ks[b].from:
			return String(ks[a].from) < String(ks[b].from)
		return String(ks[a].name) < String(ks[b].name))
	var last := ""
	for k in keys:
		var e: Dictionary = ks[k]
		if String(e.from) != last:
			last = String(e.from)
			_heading(last.to_upper())
		_line("%s%s\n%s" % [e.name, "  x%d" % int(e.count) if int(e.count) > 1 else "", e.line], "")

func pull_collection(key: String) -> void:
	_said = Gear.pull_collection(gear, profile, key)
	if _said == "":
		Gear.profile_save(profile)
		profile_dirty = true
		var where := String(Gear.find_any(gear, "col-%d" % (int(gear.next_id) - 1)).get("where", "bag"))
		_said = "A fresh copy is in your %s." % ("Dead Drop (the slot was full)" if where == "postmaster" else "bag")
	_gear_saved()

func _line(left: String, right: String) -> void:
	var h := HBoxContainer.new()
	var a := Label.new()
	a.text = left
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.add_theme_font_size_override("font_size", 15)
	h.add_child(a)
	var b := Label.new()
	b.text = right
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color(0.96, 0.82, 0.4))
	h.add_child(b)
	_list.add_child(h)

func _weapon_stats(it: Dictionary) -> Dictionary:
	var w := it.duplicate()
	w.slot = slot
	var f := Weapons.frame_for(w)
	return Weapons.stats(f, Gear.damage_mult(float(it.get("power", 100))), String(it.get("element", "BALLISTIC")).to_upper(), [], Weapons.arch_for(w))

## a stat bar: the value, and a tick where the worn weapon's value sits (green past it, red short of it)
func _stat_bar(name: String, value: int, worn: int, scale := 100.0) -> Control:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = name
	l.custom_minimum_size = Vector2(120, 0)
	l.add_theme_font_size_override("font_size", 13)
	h.add_child(l)
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.1)
	track.custom_minimum_size = Vector2(0, 14)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(track)
	var fill := ColorRect.new()
	fill.color = Color(0.9, 0.93, 0.97)
	fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	fill.anchor_right = clampf(value / scale, 0.0, 1.0)
	track.add_child(fill)
	if worn >= 0 and worn != value:
		var diff := ColorRect.new()
		diff.color = Color(0.35, 0.95, 0.5) if value > worn else Color(0.95, 0.3, 0.3)
		diff.anchor_left = clampf(minf(value, worn) / scale, 0.0, 1.0)
		diff.anchor_right = clampf(maxf(value, worn) / scale, 0.0, 1.0)
		diff.anchor_bottom = 1.0
		track.add_child(diff)
	var n := Label.new()
	n.text = str(value)
	n.custom_minimum_size = Vector2(34, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.add_theme_font_size_override("font_size", 13)
	h.add_child(n)
	return h

# --- OUTFITS (GTA's wardrobe) --------------------------------------------------------------------------------------------

func _outfits_tab() -> void:
	_note.text = "Save what you have on as an outfit and put it back on in one tap. Buy more in the clothing stores."
	_heading("SAVED OUTFITS")
	var saved: Array = look.get("saved_outfits", [])
	for i in saved.size():
		var o: Dictionary = saved[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_list.add_child(h)
		var on := _wearing_saved(o)
		var wear := Button.new()
		wear.text = "%s%s\n%s" % [String(o.get("name", "Outfit")), "   ✓" if on else "", _outfit_line(o)]
		wear.alignment = HORIZONTAL_ALIGNMENT_LEFT
		wear.clip_text = true
		wear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wear.custom_minimum_size = Vector2(0, 56)
		wear.add_theme_font_size_override("font_size", 14)
		wear.focus_mode = Control.FOCUS_NONE
		if on:
			wear.modulate = Color(0.55, 1.0, 0.8)
		wear.pressed.connect(func() -> void: wear_saved(i))
		h.add_child(wear)
		var del := Button.new()
		del.text = "✕"
		del.tooltip_text = "Delete this outfit (tap twice)"
		del.custom_minimum_size = Vector2(52, 56)
		del.focus_mode = Control.FOCUS_NONE
		del.pressed.connect(func() -> void:
			if del.text == "✕":
				del.text = "DEL?"
				return
			delete_saved(i))
		h.add_child(del)
	if saved.size() < MAX_OUTFITS:
		_row("＋ SAVE WHAT I'M WEARING", false, Color(0.7, 0.95, 1.0), func() -> void: save_current(), 50)
	else:
		_heading("Ten outfits saved — delete one to save another.")
	# the armour's colours
	_heading("ARMOUR STYLE")
	var cur := str(gear.get("outfit", ""))
	_row("Standard issue", cur == "", RARITY.common, func() -> void: Gear.wear_outfit(gear, ""); _gear_saved(), 44)
	for id in gear.get("outfits", []):
		var st := Gear.outfit(String(id))
		if st.is_empty():
			continue
		_row("%s — %s" % [st.name, String(st.get("blurb", ""))], cur == String(id), RARITY.common, func() -> void:
			Gear.wear_outfit(gear, String(id))
			_gear_saved(), 48)
	# piece by piece
	for kind in Wardrobe.KINDS:
		var owned: Array = []
		for it: Dictionary in Wardrobe.ITEMS:
			if it.kind == kind and Wardrobe.owns(look, String(it.id)):
				owned.append(it)
		if owned.is_empty():
			continue
		_heading(String(Wardrobe.KIND_NAME[kind]))
		if kind == "hat" or kind == "eyes":
			_row("None", String(look.get(kind, "none")) == "none", RARITY.common, func() -> void:
				look[kind] = "none"
				_look_saved(), 44)
		for it: Dictionary in owned:
			var on := Wardrobe.wearing(look, String(it.id))
			_row(Wardrobe.item_name(it) + ("   ✓" if on else ""), on, RARITY.common, func() -> void:
				Wardrobe.put_on(look, String(it.id))
				_look_saved(), 46)

func _outfit_line(o: Dictionary) -> String:
	var parts: Array = [Wardrobe.item_name(Wardrobe.item(String(o.get("outfit", ""))))]
	if String(o.get("hat", "none")) != "none":
		parts.append(Wardrobe.item_name(Wardrobe.item(String(o.hat))))
	if String(o.get("eyes", "none")) != "none":
		parts.append(Wardrobe.item_name(Wardrobe.item(String(o.eyes))))
	var st := Gear.outfit(String(o.get("style", "")))
	parts.append("armour: " + String(st.get("name", "standard")))
	return " · ".join(parts)

func _wearing_saved(o: Dictionary) -> bool:
	for k in OUTFIT_KEYS:
		if str(look.get(k, "")) != str(o.get(k, "")):
			return false
	return str(gear.get("outfit", "")) == str(o.get("style", ""))

## GTA's "save outfit": what's on now (clothes, headwear, eyewear, jewellery and the armour style)
func save_current() -> void:
	var saved: Array = look.get("saved_outfits", []).duplicate(true)
	if saved.size() >= MAX_OUTFITS:
		return
	var o := { "name": "Outfit %d" % (saved.size() + 1), "style": str(gear.get("outfit", "")) }
	for k in OUTFIT_KEYS:
		o[k] = look.get(k, "none" if k in ["hat", "eyes"] else ([] if k == "wear" else ""))
		if o[k] is Array:
			o[k] = (o[k] as Array).duplicate()
	saved.append(o)
	look.saved_outfits = saved
	_look_saved()

func wear_saved(i: int) -> void:
	var style_set := apply_saved(look, gear, i)
	if style_set:
		Gear.save(gear)
		gear_dirty = true
	_look_saved()

## puts saved outfit `i` on `look` (only what is still owned) and its armour style on `gear` (if still owned); true when
## the style changed
static func apply_saved(look: Dictionary, gear: Dictionary, i: int) -> bool:
	var saved: Array = look.get("saved_outfits", [])
	if i < 0 or i >= saved.size():
		return false
	var o: Dictionary = saved[i]
	for k in OUTFIT_KEYS:
		var id: Variant = o.get(k)
		if k == "wear":
			look.wear = (id as Array).filter(func(w: Variant) -> bool: return Wardrobe.owns(look, String(w))) if id is Array else []
		elif String(id) in ["", "none"] or Wardrobe.owns(look, String(id)):
			look[k] = id
	var st := str(o.get("style", ""))
	if st != str(gear.get("outfit", "")) and (st == "" or st in gear.get("outfits", [])):
		Gear.wear_outfit(gear, st)
		return true
	return false

func delete_saved(i: int) -> void:
	var saved: Array = look.get("saved_outfits", []).duplicate(true)
	if i >= 0 and i < saved.size():
		saved.remove_at(i)
		look.saved_outfits = saved
		_look_saved()

# --- APPEARANCE ---------------------------------------------------------------------------------------------------------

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

func _gear_saved() -> void:
	Gear.save(gear)
	gear_dirty = true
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
		if _reveal_node and is_instance_valid(_reveal_node) and k.keycode == KEY_ESCAPE:
			close_reveal()
		elif (picking or subclassing or inspect_id != "") and k.keycode == KEY_ESCAPE:
			picking = false
			subclassing = false
			inspect_id = ""
			infusing = false
			_refresh()
		else:
			close_menu()
		get_viewport().set_input_as_handled()
	var j := event as InputEventJoypadButton
	if j and j.pressed and j.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_B]:
		if (picking or inspect_id != "") and j.button_index == JOY_BUTTON_B:
			picking = false
			inspect_id = ""
			infusing = false
			_refresh()
		else:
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
	catch_up(get_tree(), look, gear, gear_dirty, look_dirty, self)
	if profile_dirty:
		# Nex from dismantling or spent infusing: a view's own copy of the profile (street `wallet`, a mission's
		# `profile`) takes it, or its next save would undo it
		var fresh := Gear.profile_load()
		for n in get_tree().root.find_children("*", "", true, false):
			for key in ["wallet", "profile"]:
				if n == self or not (key in n):
					continue
				var p: Variant = n.get(key)
				if p is Dictionary and (p as Dictionary).has("nex") and (p as Dictionary).has("xp"):
					(p as Dictionary).nex = int(fresh.get("nex", 0))
					for k2 in ["records", "titles", "season"]:      # claimed triumphs and the worn title (triumphs.gd)
						if fresh.has(k2):
							(p as Dictionary)[k2] = (fresh[k2] as Variant).duplicate(true) if (fresh[k2] is Dictionary or fresh[k2] is Array) else fresh[k2]

static func catch_up(tree: SceneTree, look: Dictionary, gear: Dictionary, gear_dirty: bool, look_dirty: bool, skip: Node = null) -> void:
	if gear_dirty:
		var fresh := Gear.load_save()
		for n in tree.root.find_children("*", "", true, false):
			if n == skip or not ("gear" in n):
				continue
			var g: Variant = n.get("gear")
			if g is Dictionary and (g as Dictionary).has("equipped") and not is_same(g, gear):
				(g as Dictionary).clear()
				(g as Dictionary).merge(fresh.duplicate(true))
		tree.call_group("gunplay", "reload_gear")
	if gear_dirty or look_dirty:
		for b in tree.get_nodes_in_group("operator_body"):
			if is_instance_valid(b) and b.has_method("restyle"):
				b.restyle(look, str(gear.get("outfit", "")))

func _exit_tree() -> void:
	if iap and is_instance_valid(iap) and iap.changed.is_connected(_on_iap):
		iap.changed.disconnect(_on_iap)
	if _froze and get_tree():
		get_tree().paused = false
