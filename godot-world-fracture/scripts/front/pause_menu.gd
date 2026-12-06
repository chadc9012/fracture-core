extends CanvasLayer
## The pause screen (owner, Nov 28: "In game needs a pause button for offline"). touch_controls.gd's ⏸ button (P / Esc on
## a keyboard, START on a pad) opens it over whatever view is playing. Offline it stops the whole tree — fights, traffic,
## timers, the story — until RESUME; online the world goes on for the other players, so it only covers the screen and
## says so. It runs with PROCESS_MODE_ALWAYS so it can unpause what it paused.

signal resumed

var _froze := false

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
	dim.color = Color(0.01, 0.02, 0.04, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(320, 0)
	box.position -= Vector2(160, 120)
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	var t := Label.new()
	t.text = "PAUSED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	box.add_child(t)
	var note := Label.new()
	note.text = "Online — the world keeps going for the other players" if online else "The game is stopped"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.7, 0.85, 1.0)
	box.add_child(note)
	var resume := Button.new()
	resume.text = "▶  RESUME"
	resume.custom_minimum_size = Vector2(320, 64)
	resume.add_theme_font_size_override("font_size", 22)
	resume.pressed.connect(close)
	box.add_child(resume)
	var char_b := Button.new()
	char_b.text = "CHARACTER · GEAR"
	char_b.custom_minimum_size = Vector2(320, 56)
	char_b.add_theme_font_size_override("font_size", 18)
	char_b.pressed.connect(func() -> void:
		close()
		load("res://scripts/front/character_menu.gd").open(get_tree()))
	box.add_child(char_b)
	# PROPERTIES (owner, Dec 5): businesses, bunkers, hangars and garages to buy and run (property_screen.gd)
	var prop_b := Button.new()
	prop_b.text = "PROPERTIES"
	prop_b.custom_minimum_size = Vector2(320, 56)
	prop_b.add_theme_font_size_override("font_size", 18)
	prop_b.pressed.connect(func() -> void:
		close()
		load("res://scripts/property/property_screen.gd").open(get_tree()))
	box.add_child(prop_b)
	var mute := Button.new()
	mute.toggle_mode = true
	mute.button_pressed = AudioServer.is_bus_mute(0)
	mute.text = "SOUND OFF" if mute.button_pressed else "SOUND ON"
	mute.custom_minimum_size = Vector2(320, 52)
	mute.toggled.connect(func(on: bool) -> void:
		AudioServer.set_bus_mute(0, on)
		mute.text = "SOUND OFF" if on else "SOUND ON")
	box.add_child(mute)
	if not online and not get_tree().paused:
		get_tree().paused = true
		_froze = true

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
