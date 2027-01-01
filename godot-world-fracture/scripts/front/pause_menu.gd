extends CanvasLayer
## The pause screen (owner, Nov 28: "In game needs a pause button for offline"; rebuilt Dec 25 from his guide: the
## Destiny-style tabbed pause & settings menu). touch_controls.gd's ⏸ button (P / Esc on a keyboard, START on a pad)
## opens it over whatever view is playing. Offline it stops the whole tree — fights, traffic, timers, the story — until
## RESUME; online the world goes on for the other players, so it only covers the screen and says so. It runs with
## PROCESS_MODE_ALWAYS so it can unpause what it paused.
##
## His layout, as given: a full-rect backdrop Color(0.03, 0.04, 0.06, 0.72) (no blur shader), a 56 px MarginContainer with
## a header bar (PAUSED + RESUME), a 1 px divider, a TabContainer (GAME · GRAPHICS · AUDIO · CONTROLS) styled by the global
## theme (ui/game_theme.tres: underline tabs), two-column rows (240 px labels, every control filling the right column)
## and a bottom bar (APPLY · BACK). RESUME takes focus so a pad or the arrow keys drive it. Every option writes through
## settings_store.gd at once (the title's settings_view.gd reads the same store).

signal resumed

const Store := preload("res://scripts/front/settings_store.gd")
const Wx := preload("res://scripts/world/weather.gd")
const LABEL_W := 240.0

var _froze := false
var tabs: TabContainer
var resume_button: Button
var _note: Label

static func is_online(tree: SceneTree) -> bool:
	var o := tree.root.get_node_or_null("Online")
	return o != null and o.has_method("online") and bool(o.online())

static func open(tree: SceneTree) -> Node:
	var existing := tree.root.get_node_or_null("PauseMenu")
	if existing:
		return existing
	var p = load("res://scripts/front/pause_menu.gd").new()
	p.name = "PauseMenu"
	tree.root.add_child(p)
	return p

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var online := is_online(get_tree())
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	# header: PAUSED, what pausing does here, RESUME
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	col.add_child(head)
	var t := Label.new()
	t.text = "PAUSED"
	t.theme_type_variation = &"HeaderLabel"
	head.add_child(t)
	_note = Label.new()
	_note.text = "Online — the world keeps going for the other players" if online else "The game is stopped"
	_note.modulate = Color(0.7, 0.85, 1.0)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_note)
	resume_button = Button.new()
	resume_button.name = "ResumeButton"
	resume_button.text = "▶  RESUME"
	resume_button.custom_minimum_size = Vector2(200, 52)
	resume_button.pressed.connect(close)
	head.add_child(resume_button)
	var sep := HSeparator.new()
	col.add_child(sep)
	# the tabs
	tabs = TabContainer.new()
	tabs.name = "TabContainer"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(tabs)
	_game_tab(online)
	_graphics_tab()
	_audio_tab()
	_controls_tab()
	# the bottom bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	var applied := Label.new()
	applied.modulate = Color(0.6, 1.0, 0.85)
	applied.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(applied)
	var apply := Button.new()
	apply.text = "APPLY"
	apply.custom_minimum_size = Vector2(150, 48)
	apply.pressed.connect(func() -> void:
		Store.save(Store.load_all())
		applied.text = "Saved. Graphics take effect when you next enter a place.")
	foot.add_child(apply)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(150, 48)
	back.pressed.connect(close)
	foot.add_child(back)
	if not online and not get_tree().paused:
		get_tree().paused = true
		_froze = true
	tabs.current_tab = 0
	resume_button.grab_focus()

# --------------------------------------------------------------------------------------------- the tabs
func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_right", 8)
	scroll.add_child(pad)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	pad.add_child(rows)
	return rows

## one row: the label flush left at LABEL_W, the control filling the right column
func _row(rows: VBoxContainer, label: String, c: Control) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(LABEL_W, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(l)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, 44.0)
	r.add_child(c)
	rows.add_child(r)
	return c

func _choice(key: String, opts: Array, labels: Array = []) -> OptionButton:
	var o := OptionButton.new()
	var cur := String(Store.get_value(key))
	for i in opts.size():
		o.add_item(String(labels[i]) if i < labels.size() else String(opts[i]).to_upper())
		if String(opts[i]) == cur:
			o.select(i)
	o.item_selected.connect(func(i: int) -> void:
		Store.set_value(key, opts[i])
		if key == "orientation":
			Store.apply_orientation())
	return o

func _check(key: String, text: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(Store.get_value(key))
	c.toggled.connect(func(on: bool) -> void: Store.set_value(key, on))
	return c

func _slider(key: String, lo: float, hi: float, stp: float, audio := false) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = stp
	s.value = float(Store.get_value(key))
	s.value_changed.connect(func(v: float) -> void:
		Store.set_value(key, v)
		if audio:
			apply_audio(key, v))
	return s

static func apply_audio(key: String, v: float) -> void:
	var bus: String = { "master": "Master", "music": "Music", "sfx": "SFX", "voices": "Voices" }.get(key, "")
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

func _game_tab(online: bool) -> void:
	var rows := _page("GAME")
	var char_b := Button.new()
	char_b.text = "CHARACTER · GEAR"
	char_b.pressed.connect(func() -> void:
		close()
		load("res://scripts/front/character_menu.gd").open(get_tree()))
	_row(rows, "Your operator", char_b)
	# PROPERTIES (owner, Dec 5): businesses, bunkers, hangars and garages to buy and run (property_screen.gd)
	var prop_b := Button.new()
	prop_b.text = "PROPERTIES"
	prop_b.pressed.connect(func() -> void:
		close()
		load("res://scripts/property/property_screen.gd").open(get_tree()))
	_row(rows, "Holdings", prop_b)
	rows.add_child(HSeparator.new())
	_row(rows, "Aim assist", _choice("aim_assist", ["off", "standard", "strong"]))
	var wx := OptionButton.new()
	wx.add_item("LIVE (by region and time)")
	var cur := String(Store.get_value("weather"))
	for k in Wx.ORDER:
		wx.add_item(Wx.label(k))
		if k == cur:
			wx.select(wx.item_count - 1)
	wx.item_selected.connect(func(i: int) -> void: Store.set_value("weather", "live" if i == 0 else String(Wx.ORDER[i - 1])))
	_row(rows, "Weather", wx)
	_row(rows, "Gore", _choice("gore", ["off", "reduced", "full"]))
	_row(rows, "Street language", _choice("language", ["strong", "clean"]))
	# ACCESSIBILITY (front/access.gd): a colour-blind filter over the whole game, and the subtitles
	var cb := _choice("colorblind", ["off", "protan", "deutan", "tritan"], ["OFF", "RED-WEAK (PROTAN)", "GREEN-WEAK (DEUTAN)", "BLUE-WEAK (TRITAN)"])
	cb.item_selected.connect(func(_i: int) -> void: (load("res://scripts/front/access.gd") as GDScript).call("apply", get_tree()))
	_row(rows, "Colour-blind", cb)
	_row(rows, "GPS voice", _check("gps_voice", "Speak turn-by-turn directions"))
	_row(rows, "Subtitles", _check("subtitles", "Show subtitles in cutscenes"))
	_row(rows, "Subtitle size", _choice("subtitle_size", ["normal", "large", "xlarge"], ["NORMAL", "LARGE", "EXTRA LARGE"]))
	_row(rows, "HUD", _check("simple_hud", "Simple phone HUD (move, look, fire, enter)"))
	_row(rows, "Readout", _check("perf_readout", "Frame-time readout (fps · ms · draws · tris · vram)"))

func _graphics_tab() -> void:
	var rows := _page("GRAPHICS")
	_row(rows, "Quality", _choice("graphics", ["auto", "low", "medium", "high", "ultra"]))
	_row(rows, "Resolution", _check("full_res", "Full resolution (every pixel of the screen)"))
	_row(rows, "Render at least", _choice("render_res", ["auto", "1080p", "1440p", "4k"], ["Auto", "1080p", "1440p", "4K (next scene)"]))
	_row(rows, "Textures", _check("hd_textures", "HD textures (4K weapons)"))
	_row(rows, "Street shading", _check("street_shading", "Extra shade where things meet, a colour grade"))
	_row(rows, "Cinematic effects", _check("cinematic", "Sun rays, lens flare, heat haze, motion blur, soft distance"))
	_row(rows, "Screen", _choice("orientation", Store.ORIENTATIONS))
	var n := Label.new()
	n.text = "Quality applies when you next enter a place. In force now: %s. ULTRA (computers): Forward+ with reflections, ambient occlusion, volumetric fog and global illumination — restart the game to switch renderer (now: %s)." % [Store.tier().to_upper(), Store.renderer_now()]
	n.modulate = Color(0.7, 0.74, 0.8, 0.85)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(n)

func _audio_tab() -> void:
	var rows := _page("AUDIO")
	var mute := CheckButton.new()
	mute.text = "Sound on"
	mute.button_pressed = not AudioServer.is_bus_mute(0)
	mute.toggled.connect(func(on: bool) -> void: AudioServer.set_bus_mute(0, not on))
	_row(rows, "Sound", mute)
	for k in ["master", "music", "sfx", "voices"]:
		_row(rows, { "master": "Master volume", "music": "Music", "sfx": "Effects", "voices": "Voices" }[k], _slider(k, 0.0, 1.0, 0.05, true))

func _controls_tab() -> void:
	var rows := _page("CONTROLS")
	_row(rows, "Look sensitivity", _slider("sensitivity", 0.3, 3.0, 0.1))
	_row(rows, "Invert look", _check("invert_look", "Up / down inverted"))
	_row(rows, "Aim assist", _choice("aim_assist", ["off", "standard", "strong"]))
	var keys := Label.new()
	keys.text = "Keyboard: WASD move · mouse look · LMB fire · RMB aim · R reload · E use · Q / F abilities · Esc / P pause\nController: sticks move and look · RT fire · LT aim · X reload · A jump · START pause"
	keys.modulate = Color(0.7, 0.74, 0.8, 0.85)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(keys)

# --------------------------------------------------------------------------------------------- open / close
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE or k == KEY_P:
			close()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
		close()
		get_viewport().set_input_as_handled()

func close() -> void:
	if _froze:
		get_tree().paused = false
		_froze = false
	resumed.emit()
	queue_free()

## a view closing under the menu (LEAVE from somewhere else) must never leave the tree stopped
func _exit_tree() -> void:
	if _froze and get_tree():
		get_tree().paused = false
