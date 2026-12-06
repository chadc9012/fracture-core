extends Control
const Outfits := preload("res://scripts/character/outfits.gd")
const Wardrobe := preload("res://scripts/character/wardrobe.gd")
const Phone := preload("res://scripts/phone.gd")
## The operator creator (owner, Dec 5: "think GTA online mixed with destiny character creation"). GTA Online's flow and
## Destiny's staging:
##   1 BODY        sex and build
##   2 HERITAGE    two parents from the named faces (their portraits, textures/ui/faces), how much you take after each and
##                 the skin tone between them (scripts/character/heritage.gd); a robot picks its head here
##   3 FEATURES    the ten sculpt sliders, the camera on the face, a profile view for the nose and jaw
##   4 APPEARANCE  skin, hairstyle and colour, facial hair, markings
##   5 APPAREL     the clothes they wear in the city
##   6 IDENTITY    the name, and the registry mugshot: the camera square on, the placard under them
## Every option is a GTA row — its name, then ‹ value › — on Destiny's dark glass to the right; the steps run across the
## top. The stage is a dark processing room: the lineup's height wall behind, a cool overhead key, a warm and a cyan rim,
## a little haze. The camera goes to what you edit. Saved to user://character.json (character_store.gd) on CONFIRM.

signal closed
signal confirmed(look: Dictionary)

const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const FaceMorphs := preload("res://scripts/character/face_morphs.gd")
const Heritage := preload("res://scripts/character/heritage.gd")
const TABS := ["BODY", "HERITAGE", "FEATURES", "APPEARANCE", "APPAREL", "IDENTITY"]
const BLURBS := {
	"BODY": "Who walks out of the lineup: sex and build.",
	"HERITAGE": "Two parents. Slide toward the one you take after.",
	"FEATURES": "Sculpt the face. Drag the stage to turn it; PROFILE for the side.",
	"APPEARANCE": "Skin, hair, facial hair and the marks you carry.",
	"APPAREL": "What you wear on the street. More in the city's stores.",
	"IDENTITY": "Your name on the registry. This is who the city sees.",
}
## the steps that frame the face; the old tab names (main.gd --shot creator:<tab>, older saves) map onto the steps
const FACE_TABS := ["HERITAGE", "FEATURES", "APPEARANCE"]
const OLD := { "FACE": "HERITAGE", "SCULPT": "FEATURES", "SKIN": "APPEARANCE", "HAIR": "APPEARANCE", "BEARD & MARKS": "APPEARANCE", "OUTFIT": "APPAREL" }
const PANEL_W := 420.0
const GLASS := Color(0.02, 0.045, 0.07, 0.82)
const LINE := Color(1, 1, 1, 0.12)
const ROW_ON := Color(1, 1, 1, 0.09)
const CYAN := Color(0.45, 0.88, 1.0)
const GOLD := Color(1.0, 0.82, 0.4)
const DIM := Color(0.66, 0.72, 0.8)

var look: Dictionary = {}
var tab := "BODY"
## first run (NEW GAME): BACK returns to the title, CONFIRM goes on into Mission 01
var onboarding := false
var rig: Node3D
var cam: Camera3D
const START_TURN := -0.35
var turn := START_TURN
var _shown_turn := START_TURN
var _spin := 0.0
var _pan := 0.0
var _touches := {}
var _pinch := 0.0
var _drag := false
var _dirty := false
var _since := 0.0
var _content: VBoxContainer
var _name: LineEdit
var _title: Label
var _blurb: Label
var _zoom := 0.0
var _tab_buttons := {}
var _cam_target := Vector3.ZERO
var _panel: PanelContainer
var _steps: HBoxContainer
var _next: Button
var _back: Button
var _placard: Control
var _placard_name: Label
var _profile := false
var _spaced: FontVariation
var _wide: FontVariation
var _svc: SubViewportContainer

func _ready() -> void:
	tab = tab.to_upper()
	tab = String(OLD.get(tab, tab))
	if not tab in TABS:
		tab = "BODY"
	if look.is_empty():
		look = Store.load_look() if Store.exists() else Store.default_look()
	_spaced = FontVariation.new()
	_spaced.base_font = ThemeDB.fallback_font
	_spaced.spacing_glyph = 3
	_wide = FontVariation.new()
	_wide.base_font = ThemeDB.fallback_font
	_wide.spacing_glyph = 7
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# the stage fills the screen; the camera keeps the operator left of the panel
	_svc = SubViewportContainer.new()
	_svc.stretch = true
	_svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_svc.gui_input.connect(_stage_input)
	add_child(_svc)
	var vp := SubViewport.new()
	Phone.fit_viewport(vp)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_svc.add_child(vp)
	_stage(vp)
	_shade_edges()
	_top_bar()
	_build_panel()
	_build_placard()
	_view_buttons(self)
	_rebuild()
	_fill()
	resized.connect(_layout)
	_layout.call_deferred()

# ------------------------------------------------------------------------------------------------------ the frame

## the edges fall dark under the steps and along the foot, so the words sit on something quiet
func _shade_edges() -> void:
	for spec in [[Vector2(0, 1), [Color(0, 0, 0, 0.7), Color(0, 0, 0, 0.0)], [0.0, 0.16]], [Vector2(0, -1), [Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55)], [0.8, 1.0]]]:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(spec[2])
		g.colors = PackedColorArray(spec[1])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 8
		gt.height = 256
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		var tr := TextureRect.new()
		tr.texture = gt
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)

## the steps across the top, GTA's category bar: the number, the name, a bar under the one you are on
func _top_bar() -> void:
	var mark := Label.new()
	mark.name = "Registry"
	mark.text = "NEXUS PD  ·  OPERATOR REGISTRY" if onboarding else "OPERATOR  ·  APPEARANCE"
	mark.add_theme_font_override("font", _spaced)
	mark.add_theme_font_size_override("font_size", 12)
	mark.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0, 0.85))
	mark.position = Vector2(28, 14)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	_steps = HBoxContainer.new()
	_steps.name = "Steps"
	_steps.add_theme_constant_override("separation", 4)
	add_child(_steps)
	for i in TABS.size():
		var t: String = TABS[i]
		var b := Button.new()
		b.name = "Step_" + t
		b.text = t
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, 44)
		b.clip_text = true
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(fc, Color(0, 0, 0, 0))
		b.set_meta("n", i + 1)
		b.draw.connect(func() -> void: _draw_step(b, t))
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		b.pressed.connect(func() -> void: _set_tab(t))
		_steps.add_child(b)
		_tab_buttons[t] = b

func _draw_step(b: Button, t: String) -> void:
	var on := t == tab
	var past := TABS.find(t) < TABS.find(tab)
	var hover := b.is_hovered()
	var w := b.size.x
	var col := Color.WHITE if on else (Color(0.85, 0.9, 0.96) if hover else (Color(0.62, 0.7, 0.78) if past else Color(0.48, 0.54, 0.62)))
	var num := str(int(b.get_meta("n")))
	b.draw_string(_spaced, Vector2(8, 27), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD if on else Color(col.r, col.g, col.b, 0.8))
	b.draw_string(_spaced, Vector2(24, 27), t, HORIZONTAL_ALIGNMENT_LEFT, w - 26, 13, col)
	b.draw_rect(Rect2(0, b.size.y - 3, w, 3), GOLD if on else (Color(1, 1, 1, 0.28) if past else Color(1, 1, 1, 0.08)))

## the panel: dark glass down the right, the step's name and line, its options, BACK and NEXT at the foot
func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = GLASS
	sb.border_color = LINE
	sb.border_width_left = 1
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)
	_title = Label.new()
	_title.add_theme_font_override("font", _wide)
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(_title)
	_blurb = Label.new()
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.add_theme_font_size_override("font_size", 13)
	_blurb.add_theme_color_override("font_color", DIM)
	col.add_child(_blurb)
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 2)
	scroll.add_child(_content)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	col.add_child(foot)
	_back = _foot_button("BACK", false)
	_back.pressed.connect(_go_back)
	foot.add_child(_back)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	_next = _foot_button("NEXT", true)
	_next.pressed.connect(_go_next)
	foot.add_child(_next)
	# the name lives on the IDENTITY step; the field exists from the start so the look keeps its name throughout
	_name = LineEdit.new()
	_name.name = "Name"
	_name.placeholder_text = "Operator name"
	_name.max_length = 18
	_name.text = String(look.get("name", ""))
	_name.custom_minimum_size = Vector2(0, 52)
	_name.add_theme_font_size_override("font_size", 20)
	var nb := StyleBoxFlat.new()
	nb.bg_color = Color(1, 1, 1, 0.06)
	nb.border_color = GOLD
	nb.border_width_bottom = 2
	nb.content_margin_left = 12
	_name.add_theme_stylebox_override("normal", nb)
	_name.add_theme_stylebox_override("focus", nb)
	_name.text_changed.connect(func(t: String) -> void:
		look.name = t
		_placard_refresh())

func _foot_button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(120 if primary else 96, 48)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 14)
	var n := StyleBoxFlat.new()
	n.bg_color = GOLD if primary else Color(1, 1, 1, 0.06)
	n.border_color = GOLD if primary else Color(1, 1, 1, 0.22)
	n.set_border_width_all(1)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = GOLD.lightened(0.15) if primary else Color(1, 1, 1, 0.14)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", h)
	var fc := Color(0.06, 0.05, 0.02) if primary else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fc)
	return b

## the registry placard under the operator (GTA's lineup board, Destiny's name plate): small on the way, large on IDENTITY
func _build_placard() -> void:
	_placard = PanelContainer.new()
	_placard.name = "Placard"
	_placard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.035, 0.92)
	sb.border_color = Color(1, 1, 1, 0.75)
	sb.set_border_width_all(2)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_placard.add_theme_stylebox_override("panel", sb)
	add_child(_placard)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placard.add_child(v)
	var top := Label.new()
	top.text = "NEXUS CITY POLICE  ·  REGISTRY"
	top.add_theme_font_override("font", _spaced)
	top.add_theme_font_size_override("font_size", 11)
	top.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	v.add_child(top)
	_placard_name = Label.new()
	_placard_name.add_theme_font_override("font", _wide)
	_placard_name.add_theme_font_size_override("font_size", 28)
	_placard_name.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(_placard_name)
	var meta := Label.new()
	meta.name = "Meta"
	meta.add_theme_font_override("font", _spaced)
	meta.add_theme_font_size_override("font_size", 11)
	meta.add_theme_color_override("font_color", Color(0.78, 0.78, 0.78))
	v.add_child(meta)
	_placard_refresh()

func _placard_refresh() -> void:
	if not _placard_name:
		return
	var nm := String(look.get("name", "")).strip_edges()
	_placard_name.text = (nm if nm != "" else "UNNAMED").to_upper()
	var meta: Label = _placard.find_child("Meta", true, false)
	if meta:
		var d := Time.get_date_dict_from_system()
		var build: Array = Catalog.BUILDS.get(String(look.get("frame", "goliath")), ["", ""])
		meta.text = "%s · %s   #%05d   %02d.%02d.%04d" % [String(look.get("body", "male")).to_upper(), String(build[0]), absi(hash(nm + String(look.get("body", "")))) % 100000, d.day, d.month, d.year]

func _layout() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0:
		return
	var pw := clampf(w * 0.34, 340.0, PANEL_W) if w >= 760.0 else w * 0.5
	_panel.position = Vector2(w - pw, 0)
	_panel.size = Vector2(pw, h)
	var stage_w := w - pw
	_steps.position = Vector2(24, 34)
	for t in TABS:
		(_tab_buttons[t] as Button).custom_minimum_size.x = maxf(60.0, (stage_w - 48.0 - 4.0 * (TABS.size() - 1)) / TABS.size())
	var big := tab == "IDENTITY"
	_placard.scale = Vector2.ONE * (1.0 if big else 0.72)
	var ps: Vector2 = _placard.get_combined_minimum_size() * _placard.scale
	_placard.position = Vector2(stage_w * 0.5 - ps.x * 0.5, h - ps.y - (82.0 if big else 70.0))
	var vb: Control = get_node_or_null("ViewButtons")
	if vb:
		var vs := vb.get_combined_minimum_size()
		vb.position = Vector2(stage_w * 0.5 - vs.x * 0.5, h - 58)

# ------------------------------------------------------------------------------------------------------ the stage

## The processing room: the lineup's height wall behind (lines every 10 cm, heavier each half metre, the marks on the
## left), a cool overhead key like a lineup's strip light, a warm rim one side and a cyan rim the other (Destiny's
## character screens), a little haze between, a soft contact shadow under the feet. The far wall falls out of focus.
func _stage(vp: SubViewport) -> void:
	var world := Node3D.new()
	vp.add_child(world)
	var hi := Phone.tier() != "low"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.68)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.03
	env.fog_enabled = hi
	env.fog_light_color = Color(0.32, 0.38, 0.46)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.0
	env.ssao_enabled = hi and not Phone.on_phone()
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var cyc := MeshInstance3D.new()
	cyc.mesh = _cyclorama()
	var cm := ShaderMaterial.new()
	cm.shader = Shader.new()
	cm.shader.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// a concrete floor and wall, dark, a pool of light round the operator
	float up = clamp(wp.y / 5.0, 0.0, 1.0);
	float pool = 1.0 - smoothstep(0.4, 3.6, length(vec2(wp.x, wp.z + 0.6)));
	vec3 c = mix(vec3(0.15, 0.16, 0.18), vec3(0.06, 0.065, 0.075), smoothstep(0.05, 0.7, up));
	c *= 0.55 + 0.75 * pool;
	// the height wall: on the back wall only, a line every 10 cm, heavier every half metre, up to 2.2 m
	float wall = smoothstep(-1.8, -2.3, wp.z) * step(0.02, wp.y) * (1.0 - step(2.25, wp.y)) * (1.0 - smoothstep(2.0, 2.6, abs(wp.x)));
	float f10 = abs(fract(wp.y * 10.0 + 0.5) - 0.5) / max(fwidth(wp.y * 10.0), 1e-4);
	float f50 = abs(fract(wp.y * 2.0 + 0.5) - 0.5) / max(fwidth(wp.y * 2.0), 1e-4);
	float lines = (1.0 - clamp(f10 - 0.2, 0.0, 1.0)) * 0.35 + (1.0 - clamp(f50 - 0.6, 0.0, 1.0)) * 0.65;
	c = mix(c, vec3(0.6, 0.62, 0.64), clamp(lines, 0.0, 1.0) * wall * 0.55);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}"""
	cyc.material_override = cm
	world.add_child(cyc)
	# the height marks on the wall's left: 100, 150, 200 cm
	for m in [1.0, 1.5, 2.0]:
		var l3 := Label3D.new()
		l3.text = "%d" % int(m * 100.0)
		l3.font_size = 64
		l3.pixel_size = 0.0022
		l3.modulate = Color(0.7, 0.72, 0.75, 0.75)
		l3.position = Vector3(-1.75, m + 0.07, -2.38)
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l3.add_to_group("height_marks")
		world.add_child(l3)
	var blob := Decal.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0.6))
	gr.set_color(1, Color(0, 0, 0, 0.0))
	gt.gradient = gr
	gt.width = 128
	gt.height = 128
	blob.texture_albedo = gt
	blob.size = Vector3(1.1, 0.4, 0.9)
	world.add_child(blob)
	# key: cool, high and a little to the left — the lineup's strip light, soft
	var key := DirectionalLight3D.new()
	key.light_color = Color(0.94, 0.96, 1.0)
	key.light_energy = 1.9
	key.shadow_enabled = true
	key.light_angular_distance = 4.0
	key.shadow_blur = 2.0
	key.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-22), 0)
	world.add_child(key)
	# fill: warm and low from the right, so the shadow side keeps the skin's colour
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.86, 0.72)
	fill.light_energy = 0.55
	fill.omni_range = 7.0
	fill.position = Vector3(2.2, 1.2, 2.0)
	world.add_child(fill)
	# the rims: warm amber from behind left, Destiny's cyan from behind right
	for spec in [[-1.0, Color(1.0, 0.72, 0.42), 3.0], [1.0, Color(0.45, 0.85, 1.0), 3.4]]:
		var rim := SpotLight3D.new()
		rim.light_color = spec[1]
		rim.light_energy = spec[2]
		rim.spot_range = 6.0
		rim.spot_angle = 28.0
		rim.position = Vector3(float(spec[0]) * 1.7, 2.3, -1.6)
		world.add_child(rim)
		rim.look_at(Vector3(0, 1.3, 0))
	var top := SpotLight3D.new()
	top.light_energy = 1.2
	top.spot_range = 4.0
	top.spot_angle = 22.0
	top.position = Vector3(0, 3.4, -0.4)
	world.add_child(top)
	top.look_at(Vector3(0, 1.6, 0))
	rig = Rig.new()
	rig.hair_shells = 4 if Phone.tier() != "low" else 2
	world.add_child(rig)
	cam = Camera3D.new()
	cam.fov = 30
	cam.current = true
	if hi:
		var ca := CameraAttributesPractical.new()
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = 4.0
		ca.dof_blur_far_transition = 2.5
		ca.dof_blur_amount = 0.07
		cam.attributes = ca
	world.add_child(cam)

## the room's sweep: a flat floor in front that bends up into the wall behind (a tight radius, so the wall stands
## upright behind the operator like a lineup's), 14 m wide
func _cyclorama() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof: Array[Vector2] = []
	prof.append(Vector2(8.0, 0.0))
	prof.append(Vector2(-2.0, 0.0))
	for k in range(1, 13):
		var a := float(k) / 12.0 * PI * 0.5
		prof.append(Vector2(-2.0 - sin(a) * 0.4, 0.4 - cos(a) * 0.4))
	prof.append(Vector2(-2.4, 9.0))
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		var n0 := Vector3(0, p1.x - p0.x, -(p1.y - p0.y)).normalized() * -1.0
		for q in [[-7.0, p0], [7.0, p1], [7.0, p0], [-7.0, p0], [-7.0, p1], [7.0, p1]]:
			var pp: Vector2 = q[1]
			st.set_normal(Vector3(0, absf(n0.y), absf(n0.z)))
			st.add_vertex(Vector3(q[0], pp.y, pp.x))
	return st.commit()

## the view by step: the whole body, the face (in profile on FEATURES' PROFILE), the outfit at three-quarters, the
## registry mugshot square on from the chest; the player's zoom and height on top. The operator sits left of the panel.
func _frame_camera() -> void:
	var face := tab in FACE_TABS
	var mug := tab == "IDENTITY"
	var hp: Vector3 = rig.head_world() if rig else Vector3(0, 1.6, 0)
	var tall: float = rig.head_point.y if rig else 1.7
	var base_d := 1.05 if face else (2.1 if mug else (3.9 if tab == "APPAREL" else 4.6))
	var close_d := 0.55 if face else 1.2
	var dist := lerpf(base_d, close_d, _zoom)
	var aim_y := hp.y + 0.1 if face else (hp.y - 0.22 if mug else lerpf(tall * 0.5, hp.y - 0.1, _zoom * 0.7))
	aim_y = clampf(aim_y + _pan, 0.25, hp.y + 0.2)
	var target := Vector3(0, aim_y, 0)
	_cam_target = target if _cam_target == Vector3.ZERO else _cam_target.lerp(target, 0.12)
	var want := _cam_target + Vector3(0, 0.02 if face else 0.1, dist)
	cam.position = want if cam.position == Vector3.ZERO else cam.position.lerp(want, 0.15)
	cam.look_at(_cam_target)
	# the operator at the stage's middle: the camera slides over by half the panel's share of the screen
	var vw := maxf(size.x, 1.0)
	var pw := _panel.size.x if _panel else PANEL_W
	var half_w := dist * tan(deg_to_rad(cam.fov * 0.5)) * (vw / maxf(size.y, 1.0))
	cam.h_offset = lerpf(cam.h_offset, half_w * (pw / vw), 0.2)

func _process(delta: float) -> void:
	_since += delta
	if _dirty and _since > 0.12:
		_dirty = false
		_since = 0.0
		_rebuild()
	if rig:
		var want_turn := turn
		if tab == "IDENTITY":
			want_turn = 0.0
		elif tab == "FEATURES" and _profile:
			want_turn = -PI * 0.5
		if absf(_spin) > 0.0:
			turn += _spin * delta * 1.6
			want_turn = turn
		_shown_turn = lerp_angle(_shown_turn, want_turn, minf(1.0, delta * 8.0))
		rig.rotation.y = _shown_turn
	_frame_camera()

func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom = clampf(_zoom + 0.08, 0.0, 1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom = clampf(_zoom - 0.08, 0.0, 1.0)
	elif e is InputEventMagnifyGesture:
		_zoom = clampf(_zoom + ((e as InputEventMagnifyGesture).factor - 1.0) * 0.8, 0.0, 1.0)
	elif e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
		_pinch = 0.0
		_drag = _touches.size() == 1
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		_touches[d.index] = d.position
		if _touches.size() >= 2:
			var ks := _touches.keys()
			var gap: float = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]])
			if _pinch > 0.0:
				_zoom = clampf(_zoom + (gap - _pinch) * 0.004, 0.0, 1.0)
			_pinch = gap
		else:
			_drag_by(d.relative)
	elif e is InputEventMouseMotion and _drag:
		_drag_by((e as InputEventMouseMotion).relative)

## a drag: sideways turns the character, up and down moves the view along the body
func _drag_by(rel: Vector2) -> void:
	turn += rel.x * 0.012
	_profile = false
	_pan = clampf(_pan + rel.y * 0.003, -1.2, 0.4)

func _view_button(what: String) -> void:
	if what == "in":
		_zoom = clampf(_zoom + 0.25, 0.0, 1.0)
	elif what == "out":
		_zoom = clampf(_zoom - 0.25, 0.0, 1.0)
	else:
		_zoom = 0.0
		_pan = 0.0
		_profile = false
		turn = START_TURN

## the view buttons under the operator: turn left / right (held), zoom out / in, back to the step's framing
func _view_buttons(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.name = "ViewButtons"
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	for spec in [["⟲", "turn_l"], ["⟳", "turn_r"], ["−", "out"], ["+", "in"], ["RESET", "reset"]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(64 if spec[1] == "reset" else 46, 44)
		b.add_theme_font_size_override("font_size", 18 if spec[1] != "reset" else 12)
		var n := StyleBoxFlat.new()
		n.bg_color = Color(0, 0, 0, 0.45)
		n.border_color = Color(1, 1, 1, 0.18)
		n.set_border_width_all(1)
		n.set_corner_radius_all(22)
		var h := n.duplicate() as StyleBoxFlat
		h.border_color = CYAN
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		b.add_theme_stylebox_override("focus", h)
		var what: String = spec[1]
		if what in ["turn_l", "turn_r"]:
			b.button_down.connect(func() -> void: _spin = -1.0 if what == "turn_l" else 1.0)
			b.button_up.connect(func() -> void: _spin = 0.0)
		else:
			b.pressed.connect(_view_button.bind(what))
		row.add_child(b)

func _rebuild() -> void:
	# the person in their own clothes (urban streetwear): no armour, no helmet
	rig.build(Wardrobe.civ(look))

func _changed(rebuild_panel := false) -> void:
	_dirty = true
	_placard_refresh()
	if rebuild_panel:
		# after the press that asked for it: the row it came from is freed by the rebuild
		_fill.call_deferred()

func _set_tab(t: String) -> void:
	tab = t
	_zoom = 0.0
	_pan = 0.0
	_profile = false
	_fill()
	_layout()

func show_tab(t: String) -> void:
	t = t.to_upper()
	tab = String(OLD.get(t, t)) if String(OLD.get(t, t)) in TABS else "BODY"
	if _content:
		_fill()
		_layout()

func _go_next() -> void:
	var i := TABS.find(tab)
	if i >= TABS.size() - 1:
		_confirm()
	else:
		_set_tab(TABS[i + 1])

func _go_back() -> void:
	var i := TABS.find(tab)
	if i <= 0:
		closed.emit()
	else:
		_set_tab(TABS[i - 1])

func _confirm() -> void:
	look.name = _name.text.strip_edges()
	Store.save_look(look)
	confirmed.emit(Store.clean(look))

# ------------------------------------------------------------------------------------------------------ the rows

func _section(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _spaced)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", CYAN)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 4)
	m.add_child(l)
	_content.add_child(m)

## a GTA option row: the name on the left, ‹ value › on the right; the arrows step through `values`, `on_pick(i)` takes
## the index
func _cycler(label: String, values: Array, current: int, on_pick: Callable, note := "") -> Control:
	var row := PanelContainer.new()
	row.name = "Row_" + label.replace(" ", "_")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.035)
	sb.content_margin_left = 12
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = ROW_ON
	sh.border_color = GOLD
	sh.border_width_left = 3
	row.add_theme_stylebox_override("panel", sb)
	row.mouse_entered.connect(func() -> void: row.add_theme_stylebox_override("panel", sh))
	row.mouse_exited.connect(func() -> void: row.add_theme_stylebox_override("panel", sb))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	row.add_child(h)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	var n := values.size()
	var idx := clampi(current, 0, maxi(n - 1, 0))
	var val := Label.new()
	val.name = "Value"
	val.text = String(values[idx]) if n > 0 else "—"
	val.custom_minimum_size = Vector2(140, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 15)
	val.add_theme_color_override("font_color", GOLD)
	val.clip_text = true
	for dir in [-1, 1]:
		var b := Button.new()
		b.name = "Prev" if dir < 0 else "Next"
		b.text = "‹" if dir < 0 else "›"
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(40, 40)
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		b.add_theme_color_override("font_hover_color", GOLD)
		b.disabled = n < 2
		var d: int = dir
		b.pressed.connect(func() -> void:
			if n > 0:
				on_pick.call(posmod(idx + d, n)))
		h.add_child(b)
		if dir < 0:
			h.add_child(val)
	_content.add_child(row)
	if note != "":
		var nl := Label.new()
		nl.text = note
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.add_theme_font_size_override("font_size", 12)
		nl.add_theme_color_override("font_color", DIM)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_bottom", 4)
		m.add_child(nl)
		_content.add_child(m)
	return row

## a slider row with its two ends named (GTA's RESEMBLANCE: one parent ← → the other)
func _slider(label: String, low: String, high: String, v: float, lo: float, hi: float, on_change: Callable) -> HSlider:
	var top := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var ends := Label.new()
	ends.text = "%s  ·  %s" % [low, high]
	ends.add_theme_font_size_override("font_size", 11)
	ends.add_theme_color_override("font_color", DIM)
	top.add_child(ends)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 6)
	m.add_theme_constant_override("margin_top", 6)
	m.add_child(top)
	_content.add_child(m)
	var s := HSlider.new()
	s.name = "Slider_" + label.replace(" ", "_")
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = v
	s.custom_minimum_size = Vector2(0, 32)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.14)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	s.value_changed.connect(func(x: float) -> void: on_change.call(x))
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 12)
	sm.add_theme_constant_override("margin_right", 6)
	sm.add_child(s)
	_content.add_child(sm)
	return s

func _swatches(key: String, current: String, f: Callable) -> void:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 6)
	m.add_child(g)
	_content.add_child(m)
	for s: Dictionary in Catalog.list(key):
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = s.label
		var c: Color = Color(s.hex) if s.hex != "" else Color("#3a4752")
		var on: bool = s.id == current
		b.add_theme_stylebox_override("normal", Data.box(c, GOLD if on else Color(0, 0, 0, 0.4), 20, 3 if on else 1))
		b.add_theme_stylebox_override("hover", Data.box(c.lightened(0.15), GOLD, 20, 2))
		b.add_theme_stylebox_override("pressed", Data.box(c, Color.WHITE, 20, 3))
		if s.hex == "":
			b.text = "AUTO"
			b.add_theme_font_size_override("font_size", 10)
		var id: String = s.id
		b.pressed.connect(func() -> void: f.call(id))
		g.add_child(b)

## a strip of face portraits (textures/ui/faces/<id>.jpg, tools/face_portraits.gd), the picked one outlined
func _portraits(label: String, faces: Array, current: String, on_pick: Callable) -> void:
	_section(label)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 112)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	sc.add_child(row)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_child(sc)
	_content.add_child(m)
	var picked: Control = null
	for f: Dictionary in faces:
		var id := String(f.id)
		var b := Button.new()
		b.name = "Face_" + id
		b.custom_minimum_size = Vector2(76, 96)
		b.tooltip_text = "%s — %s" % [String(f.label), String(f.get("blurb", ""))]
		b.focus_mode = Control.FOCUS_ALL
		var on := id == current
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0.3)
		st.border_color = GOLD if on else Color(1, 1, 1, 0.12)
		st.set_border_width_all(3 if on else 1)
		b.add_theme_stylebox_override("normal", st)
		var stf := st.duplicate() as StyleBoxFlat
		stf.border_color = GOLD if on else CYAN
		b.add_theme_stylebox_override("hover", stf)
		b.add_theme_stylebox_override("focus", stf)
		b.add_theme_stylebox_override("pressed", stf)
		var path := "res://textures/ui/faces/%s.jpg" % id
		if ResourceLoader.exists(path):
			var tr := TextureRect.new()
			tr.texture = load(path)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 3
			tr.offset_top = 3
			tr.offset_right = -3
			tr.offset_bottom = -3
			b.add_child(tr)
		else:
			b.text = String(f.label)
		b.pressed.connect(func() -> void: on_pick.call(id))
		row.add_child(b)
		if on:
			picked = b
	var name_l := Label.new()
	var cur := Catalog.face(String(look.body), current)
	name_l.text = "%s  ·  %s" % [String(cur.get("label", "")), String(cur.get("blurb", ""))] if not cur.is_empty() else ""
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.add_theme_color_override("font_color", DIM)
	name_l.clip_text = true
	var nm := MarginContainer.new()
	nm.add_theme_constant_override("margin_left", 12)
	nm.add_child(name_l)
	_content.add_child(nm)
	if picked:
		sc.ensure_control_visible.call_deferred(picked)

# ------------------------------------------------------------------------------------------------------ the steps

func _fill() -> void:
	for t: String in _tab_buttons:
		(_tab_buttons[t] as Button).queue_redraw()
	if _name.get_parent():
		_name.get_parent().remove_child(_name)
	for c in _content.get_children():
		c.free()
	_title.text = tab
	_blurb.text = String(BLURBS.get(tab, ""))
	# the wall's height marks only where the whole body is in view (close on the face they cut at the frame's edge)
	for l3 in get_tree().get_nodes_in_group("height_marks") if is_inside_tree() else []:
		(l3 as Node3D).visible = not tab in FACE_TABS
	_next.text = ("CONFIRM" if onboarding else "SAVE") if tab == "IDENTITY" else "NEXT"
	_back.text = "EXIT" if tab == TABS[0] else "BACK"
	var robot: bool = look.body == "robot"
	match tab:
		"BODY":
			var sexes := ["male", "female", "robot"]
			_cycler("Sex", ["MALE", "FEMALE", "ROBOT"], sexes.find(String(look.body)), func(i: int) -> void:
				var b: String = sexes[i]
				look = Store.clean({"frame": look.frame, "body": b, "name": look.get("name", ""), "face": Catalog.faces(b)[0].id if Catalog.faces(b).size() else ""}, true)
				_changed(true))
			var frames := ["nyx", "cipher", "goliath"]
			var labels: Array = frames.map(func(f: String) -> String: return String(Catalog.BUILDS[f][0]))
			_cycler("Build", labels, frames.find(String(look.frame)), func(i: int) -> void:
				look.frame = frames[i]
				if robot:
					look.head = Catalog.default_head(frames[i], "robot")
				_changed(true), String(Catalog.BUILDS.get(String(look.frame), ["", ""])[1]))
		"HERITAGE":
			if robot:
				_section("CHASSIS HEAD")
				var heads := Catalog.heads("robot")
				var ids: Array = heads.map(func(e: Dictionary) -> String: return String(e.id))
				_cycler("Head", heads.map(func(e: Dictionary) -> String: return String(e.label)), ids.find(String(look.head)), func(i: int) -> void:
					look.head = ids[i]
					_changed(true))
			else:
				var h := Heritage.of(look)
				var faces := Catalog.faces(String(look.body))
				var fresh: bool = look.get("heritage") == null
				_portraits("PARENT ONE", faces, String(h.a), func(id: String) -> void:
					h.a = id
					look = Heritage.apply(look, h, fresh)
					_changed(true))
				_portraits("PARENT TWO", faces, String(h.b), func(id: String) -> void:
					h.b = id
					look = Heritage.apply(look, h, fresh)
					_changed(true))
				_section("BLEND")
				var na := String(Catalog.face(String(look.body), String(h.a)).get("label", "One"))
				var nb := String(Catalog.face(String(look.body), String(h.b)).get("label", "Two"))
				_slider("Resemblance", na, nb, float(h.mix), 0.0, 1.0, func(x: float) -> void:
					h.mix = x
					look = Heritage.apply(look, h)
					_changed())
				_slider("Skin tone", na, nb, float(h.skin), 0.0, 1.0, func(x: float) -> void:
					h.skin = x
					look = Heritage.apply(look, h)
					_changed())
		"FEATURES":
			if robot:
				_note("A chassis keeps its plates: pick its head in HERITAGE.")
			else:
				var pr := Button.new()
				pr.name = "Profile"
				pr.text = "FRONT VIEW" if _profile else "PROFILE VIEW"
				pr.custom_minimum_size = Vector2(0, 40)
				pr.pressed.connect(func() -> void:
					_profile = not _profile
					_fill.call_deferred())
				_content.add_child(pr)
				for m: Dictionary in Catalog.list("morphs"):
					var mid: String = m.id
					_slider(String(m.label), String(m.low), String(m.high), float(look.morphs.get(mid, 0.0)), -1.0, 1.0, func(v: float) -> void:
						var mm: Dictionary = look.morphs.duplicate()
						mm[mid] = v
						look.morphs = FaceMorphs.clean(mm)
						look.face = ""
						_changed())
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 6)
				var rnd := Button.new()
				rnd.name = "Randomize"
				rnd.text = "RANDOMIZE"
				rnd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rnd.custom_minimum_size = Vector2(0, 40)
				rnd.pressed.connect(func() -> void:
					var mm := {}
					for mo: Dictionary in Catalog.list("morphs"):
						mm[mo.id] = snappedf(randf_range(-0.6, 0.6), 0.05)
					look.morphs = FaceMorphs.clean(mm)
					look.face = ""
					_changed(true))
				row.add_child(rnd)
				var rs := Button.new()
				rs.text = "RESET"
				rs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rs.custom_minimum_size = Vector2(0, 40)
				rs.pressed.connect(func() -> void:
					look = Heritage.apply(look, Heritage.of(look))
					_changed(true))
				row.add_child(rs)
				var mr := MarginContainer.new()
				mr.add_theme_constant_override("margin_top", 10)
				mr.add_child(row)
				_content.add_child(mr)
		"APPEARANCE":
			if robot:
				_section("PLATING")
				_swatches("plating", look.skin, func(id: String) -> void:
					look.skin = id
					_changed(true))
				_section("OPTICS")
				_swatches("optics", look.eyes, func(id: String) -> void:
					look.eyes = id
					_changed(true))
			else:
				_section("SKIN")
				_swatches("skin", look.skin, func(id: String) -> void:
					look.skin = id
					look.face = ""
					_changed(true))
				_section("HAIR")
				if look.head in Store.WILD_HEADS:
					_note("This face keeps its own hair: pick other parents in HERITAGE for new styles.")
				else:
					var hs := Catalog.hair_for(String(look.body))
					var hids: Array = hs.map(func(e: Dictionary) -> String: return String(e.id))
					_cycler("Hairstyle", hs.map(func(e: Dictionary) -> String: return String(e.label)), hids.find(String(look.hair)), func(i: int) -> void:
						look.hair = hids[i]
						look = Store.clean(look)
						_changed(true))
				_swatches("hairColors", look.hairColor, func(id: String) -> void:
					look.hairColor = id
					_changed(true))
				_section("FACIAL HAIR")
				var bs := Catalog.list("beards")
				var bids: Array = bs.map(func(e: Dictionary) -> String: return String(e.id))
				_cycler("Style", bs.map(func(e: Dictionary) -> String: return String(e.label)), bids.find(String(look.beard)), func(i: int) -> void:
					look.beard = bids[i]
					_changed(true))
				var cap := int(Catalog.data().get("maxMarkings", 4))
				_section("MARKINGS  ·  %d OF %d" % [(look.marks as Array).size(), cap])
				for mk: Dictionary in Catalog.list("markings"):
					var mid: String = mk.id
					var on: bool = mid in look.marks
					_cycler(String(mk.label), ["OFF", "ON"], 1 if on else 0, func(_i: int) -> void:
						var marks: Array = look.marks.duplicate()
						if mid in marks:
							marks.erase(mid)
						elif marks.size() < cap:
							marks.append(mid)
						look.marks = marks
						_changed(true))
		"APPAREL":
			var ids: Array = []
			var names: Array = []
			var locked := 0
			for it: Dictionary in Wardrobe.ITEMS:
				if it.kind != "outfit":
					continue
				if Wardrobe.owns(look, String(it.id)):
					ids.append(String(it.id))
					names.append(Wardrobe.item_name(it))
				else:
					locked += 1
			_cycler("Outfit", names, ids.find(String(look.get("outfit", ""))), func(i: int) -> void:
				look.outfit = ids[i]
				_changed(true), ("%d more in the city's stores: Nova Threads and Lumen Luxe in the Galleria, Block Supply on the avenue." % locked) if locked > 0 else "")
		"IDENTITY":
			_section("NAME")
			var nm := MarginContainer.new()
			nm.add_theme_constant_override("margin_left", 12)
			nm.add_theme_constant_override("margin_right", 6)
			nm.add_child(_name)
			_content.add_child(nm)
			_section("ON FILE")
			var build: Array = Catalog.BUILDS.get(String(look.frame), ["", ""])
			var hh := Heritage.of(look)
			var outfit := Wardrobe.item(String(look.get("outfit", "")))
			var lines := [["Sex", String(look.body).to_upper()], ["Build", String(build[0])],
				["Heritage", ("%s / %s" % [String(Catalog.face(String(look.body), String(hh.a)).get("label", "—")), String(Catalog.face(String(look.body), String(hh.b)).get("label", "—"))]) if not robot else "Chassis"],
				["Skin", String(Catalog.find("plating" if robot else "skin", String(look.skin)).get("label", "—"))],
				["Outfit", Wardrobe.item_name(outfit) if not outfit.is_empty() else "—"]]
			for kv in lines:
				var r := HBoxContainer.new()
				var a := Label.new()
				a.text = kv[0]
				a.add_theme_color_override("font_color", DIM)
				a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				r.add_child(a)
				var b := Label.new()
				b.text = kv[1]
				r.add_child(b)
				var rm := MarginContainer.new()
				rm.add_theme_constant_override("margin_left", 12)
				rm.add_theme_constant_override("margin_right", 6)
				rm.add_child(r)
				_content.add_child(rm)
	_placard_refresh()

func _note(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", DIM)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_top", 6)
	m.add_child(l)
	_content.add_child(m)
