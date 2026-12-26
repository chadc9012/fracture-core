extends CanvasLayer
## PHOTO MODE (owner's review list Dec 25): a small PHOTO chip on the HUD; tapping it pauses the world, hides the HUD and
## opens a panel with looks (photo_rules.gd), a field-of-view slider, HUD on/off and a SHOT button that saves the frame to
## user://photos/. `attach(host)` adds the chip; the chip lives on its own layer so it never touches the touch controls.
const Rules := preload("res://scripts/front/photo_rules.gd")
const DIR := "user://photos"
const SHADER := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float sat = 1.0;
uniform float contrast = 1.0;
uniform float grain = 0.0;
uniform float vignette = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb * tint;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(g), c, sat);
	c = (c - 0.5) * contrast + 0.5;
	c += (h(SCREEN_UV * 900.0) - 0.5) * grain;
	float v = smoothstep(0.35, 0.95, distance(SCREEN_UV, vec2(0.5)) * 1.25);
	c *= 1.0 - v * vignette;
	COLOR = vec4(c, 1.0);
}
"""

var _chip: Button
var _panel: Control
var _filter: ColorRect
var _look := 0
var _fov0 := 0.0
var _hud_hidden: Array = []
var _on := false
var _toast: Label
var last_path := ""

static func attach(host: Node) -> Node:
	var p: Node = (load("res://scripts/front/photo_mode.gd") as GDScript).new()
	host.add_child(p)
	p._build()
	return p

func _build() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_chip = Button.new()
	_chip.name = "PhotoChip"
	_chip.text = "PHOTO"
	_chip.focus_mode = Control.FOCUS_NONE
	_chip.add_theme_font_size_override("font_size", 13)
	_chip.set_anchors_preset(Control.PRESET_TOP_LEFT)   # under the daily goals, clear of the menu and the minimap
	_chip.offset_left = 12.0
	_chip.offset_right = 94.0
	_chip.offset_top = 318.0
	_chip.offset_bottom = 350.0
	_chip.modulate = Color(1, 1, 1, 0.8)
	_chip.pressed.connect(open)
	add_child(_chip)
	_filter = ColorRect.new()
	_filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_filter.material = mat
	_filter.visible = false
	add_child(_filter)
	move_child(_filter, 0)

func is_open() -> bool:
	return _on

func open() -> void:
	if _on:
		return
	_on = true
	_chip.visible = false
	var cam := get_viewport().get_camera_3d()
	_fov0 = cam.fov if cam else 0.0
	_hud_hidden.clear()
	for n in get_parent().get_children():
		if n is Control and n.visible:
			n.visible = false
			_hud_hidden.append(n)
	get_tree().paused = true
	_look = 0
	_apply_look()
	_filter.visible = true
	_panel = _make_panel()
	add_child(_panel)

func close() -> void:
	if not _on:
		return
	_on = false
	get_tree().paused = false
	var cam := get_viewport().get_camera_3d()
	if cam and _fov0 > 0.0:
		cam.fov = _fov0
	for n in _hud_hidden:
		if is_instance_valid(n):
			n.visible = true
	_hud_hidden.clear()
	_filter.visible = false
	if _panel:
		_panel.queue_free()
		_panel = null
	_chip.visible = true

func cycle_look(d := 1) -> void:
	_look = posmod(_look + d, Rules.LOOKS.size())
	_apply_look()

func _apply_look() -> void:
	var l: Dictionary = Rules.look_at(_look)
	var m := _filter.material as ShaderMaterial
	var t: Color = l.tint
	m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	m.set_shader_parameter("sat", float(l.sat))
	m.set_shader_parameter("contrast", float(l.contrast))
	m.set_shader_parameter("grain", float(l.grain))
	m.set_shader_parameter("vignette", float(l.vignette))
	var lab := _panel.find_child("LookName", true, false) as Label if _panel else null
	if lab:
		lab.text = String(l.name)

func _make_panel() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -330.0
	bar.offset_right = 330.0
	bar.offset_top = -78.0
	bar.offset_bottom = -16.0
	bar.add_theme_constant_override("separation", 10)
	root.add_child(bar)
	var prev := _btn("◀")
	prev.pressed.connect(cycle_look.bind(-1))
	bar.add_child(prev)
	var name := Label.new()
	name.name = "LookName"
	name.custom_minimum_size = Vector2(120, 0)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", 15)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	name.add_theme_constant_override("outline_size", 6)
	bar.add_child(name)
	var nxt := _btn("▶")
	nxt.pressed.connect(cycle_look.bind(1))
	bar.add_child(nxt)
	var fov := HSlider.new()
	fov.name = "Fov"
	fov.min_value = Rules.FOV_MIN
	fov.max_value = Rules.FOV_MAX
	fov.value = _fov0 if _fov0 > 0.0 else 75.0
	fov.custom_minimum_size = Vector2(150, 40)
	fov.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fov.value_changed.connect(func(v: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam:
			cam.fov = Rules.clamp_fov(v))
	bar.add_child(fov)
	var shot := _btn("SHOT")
	shot.name = "Shot"
	shot.custom_minimum_size = Vector2(90, 56)
	shot.pressed.connect(shoot)
	bar.add_child(shot)
	var x := _btn("✕")
	x.pressed.connect(close)
	bar.add_child(x)
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -300.0
	_toast.offset_right = 300.0
	_toast.offset_top = 24.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast.add_theme_constant_override("outline_size", 6)
	root.add_child(_toast)
	return root

func _btn(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(56, 56)
	return b

## hide the panel for one frame, grab the viewport (look included), save it; returns the file path ("" on failure)
func shoot() -> String:
	if not _on or _panel == null:
		return ""
	_panel.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_panel.visible = true
	DirAccess.make_dir_recursive_absolute(DIR)
	var taken: Array = Array(DirAccess.get_files_at(DIR))
	var path := "%s/%s" % [DIR, Rules.unique_name(int(Time.get_unix_time_from_system()), taken)]
	var err := img.save_png(path)
	last_path = path if err == OK else ""
	if _toast:
		_toast.text = "SAVED  ·  %s" % path.get_file() if err == OK else "COULD NOT SAVE"
	return last_path
