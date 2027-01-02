extends Control
const Sound := preload("res://scripts/audio/sound.gd")
## The front door — the main menu (owner, Dec 1: "work on main menu"; Destiny's front menu as the brief). The owner's
## Nexus City art drifts behind; your operator stands on the right in their armour, turning slowly in a ring of light,
## with their card under them (name, frame, level, power, today's goals); the menu runs down the left, each item with a
## line of what it opens:
##   CONTINUE      → the Nexus street hub (every mode has a door there)
##   STORY         → the main story at the next mission (main.gd "story": the street, then the crash-site transport)
##   DIRECTOR      → bounties, patrols and activities
##   GAME MODES    → Killbox PvP, raids, races
##   WORLD MAP     → the globe
##   OPERATOR      → the operator's profile
## and SETTINGS · ACCOUNT · NEW OPERATOR on a small row under them. GTA Online's landing on top of that (owner, Dec 5:
## "GTA online mixed with destiny"): the operator's status top right (rank badge, name, Nex, power, goals) and picture
## tiles along the foot for CONTINUE, GAME MODES and WORLD MAP; the operator stands on lit ground, not cut out over the
## art (a pool of light and a soft shadow under the feet, the art's own neon on the armour). The first launch has no operator: NEW OPERATOR and
## SETTINGS only, no stand. Keyboard / controller: up / down and accept move through the items (they take focus);
## a phone held upright puts the operator above and the menu below. `pressed(action)` goes to main.gd `_title_action`.

signal pressed(action: String)

const CharacterStore := preload("res://scripts/character/character_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
## the owner's Nexus City board (docs/reference/nexus-city-b.png), the title's backdrop; the old portrait art is the fallback
const ART := "res://textures/ui/title-nexus.jpg"
const ART_OLD := "res://textures/billboards/wf-nexus.jpg"
const STORY := "res://data/dialogue/aftershock.json"

## the menu music (owner, Nov 13: "Change main menu music"): Kinggg Dream, "Write Your Own Name" (owner, then: "Choose a different kinggg dream song" than New Day)
const MUSIC := "res://audio/radio/kinggg-dream-write-your-own-name.mp3"

const CYAN := Color(0.35, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.4)
const DIM := Color(0.68, 0.72, 0.8)
const MENU_W := 430.0

## false in headless tests: no 3D stand (it builds the operator's model)
var stand_on := true
var items: Array[Button] = []      # the menu, in order (tests read it)
var _art: TextureRect
var _menu: VBoxContainer
var _card: VBoxContainer
var _frame: SubViewportContainer
var _model: Node3D
const FACE := -0.3             # a little turned toward the menu (the body faces the camera at 0)
static var face_override := INF   # look-dev (tests/tools/title_shot FACE=)
var _t := 0.0
var _spaced: FontVariation
var _wide: FontVariation

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sound.ambience("")
	Sound.music(MUSIC, -8.0)
	_spaced = FontVariation.new()
	_spaced.base_font = ThemeDB.fallback_font
	_spaced.spacing_glyph = 3
	_wide = FontVariation.new()
	_wide.base_font = ThemeDB.fallback_font
	_wide.spacing_glyph = 8
	_backdrop()
	var has_operator := CharacterStore.exists()
	if has_operator and stand_on:
		_stand()
	_wordmark()
	_build_menu(has_operator)
	if has_operator:
		_operator_card()
		_feature_tiles()
	var build := Label.new()
	build.text = "WORLD FRACTURE · GODOT %s" % Engine.get_version_info().string
	build.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	build.offset_top = -28
	build.offset_left = 16
	build.add_theme_font_override("font", _spaced)
	build.add_theme_font_size_override("font_size", 11)
	build.modulate = Color(0.5, 0.55, 0.62)
	add_child(build)
	resized.connect(_layout)
	_layout.call_deferred()
	_enter()

# ------------------------------------------------------------------------------------------------- the backdrop
func _backdrop() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var path := ART if ResourceLoader.exists(ART) else ART_OLD
	if ResourceLoader.exists(path):
		_art = TextureRect.new()
		_art.texture = load(path)
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.modulate = Color(0.72, 0.72, 0.82)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art)
	# the left falls into shadow for the menu, the bottom for the card; a vignette round the edges
	add_child(_shade(Vector2(1, 0), [Color(0.01, 0.01, 0.04, 0.92), Color(0.01, 0.01, 0.04, 0.55), Color(0.01, 0.01, 0.04, 0.0)], [0.0, 0.38, 0.7]))
	add_child(_shade(Vector2(0, 1), [Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0.01, 0.01, 0.03, 0.85)], [0.0, 0.55, 1.0]))
	add_child(_shade(Vector2(0, -1), [Color(0, 0, 0, 0.0), Color(0.01, 0.01, 0.03, 0.55)], [0.75, 1.0]))

## a full-screen gradient along `dir` (1,0 = left → right; 0,1 = top → bottom; 0,-1 = bottom → top)
func _shade(dir: Vector2, cols: Array, offs: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 256
	gt.fill_from = Vector2(0, 0) if dir.x >= 0 and dir.y >= 0 else Vector2(0, 1)
	gt.fill_to = Vector2(1, 0) if dir.x > 0 else (Vector2(0, 1) if dir.y > 0 else Vector2(0, 0))
	var tr := TextureRect.new()
	tr.texture = gt
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

# ------------------------------------------------------------------------------------------------- the operator's stand
func _stand() -> void:
	_frame = SubViewportContainer.new()
	_frame.stretch = true
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	_frame.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.85)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	# the city's light on the armour: a warm key from the front left, magenta and cyan rims from behind (the neon)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24, 35, 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.92, 0.85)
	stage.add_child(key)
	for r in [[Vector3(-12, 160, 0), Color(1.0, 0.35, 0.85), 1.1], [Vector3(-12, 215, 0), Color(0.35, 0.85, 1.0), 1.0]]:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = r[0]
		rim.light_color = r[1]
		rim.light_energy = r[2]
		stage.add_child(rim)
	# the ground they stand on (owner, Dec 5: the operator read as pasted on the art): a floor that is only light and shadow
	# — a soft shadow under the feet, a cool pool of light round them fading into the art, a thin ring at its edge — and
	# the key now casts, so the legs ground into it
	var floor := MeshInstance3D.new()
	floor.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.4, 3.4)
	floor.mesh = pm
	var fs := Shader.new()
	fs.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 pool : source_color = vec3(0.35, 0.85, 1.0);
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float shadow = (1.0 - smoothstep(0.0, 0.32, r)) * 0.75;
	float light = (1.0 - smoothstep(0.15, 1.0, r)) * 0.32;
	float ring = smoothstep(0.03, 0.0, abs(r - 0.36)) * 0.55 + smoothstep(0.02, 0.0, abs(r - 0.4)) * 0.25;
	vec3 c = mix(pool * 0.6, vec3(0.0), clamp(shadow / max(shadow + light, 1e-3), 0.0, 1.0));
	c = mix(c, pool * 1.6, ring);
	ALBEDO = c;
	ALPHA = clamp(shadow + light + ring, 0.0, 1.0);
}"""
	var fm := ShaderMaterial.new()
	fm.shader = fs
	floor.material_override = fm
	floor.position.y = 0.01
	stage.add_child(floor)
	key.shadow_enabled = true
	# the operator, in armour
	_model = Player.new()
	_model.civilian = false
	stage.add_child(_model)
	var look := CharacterStore.load_look().duplicate(true)
	look.hero = true
	_model.build(look)
	var gear := Gear.load_save()
	if _model.rig:
		OutfitLook.apply(_model.rig, Gear.outfit(str(gear.get("outfit", ""))))
	_model.rotation.y = FACE
	var cam := Camera3D.new()
	cam.fov = 28
	stage.add_child(cam)
	cam.position = Vector3(0, 1.05, 4.6)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true

func _process(dt: float) -> void:
	_t += dt
	if _model:
		# a slow sway, never the back to the camera
		_model.rotation.y = (FACE if face_override == INF else face_override) + 0.3 * sin(_t * 0.25)
	if _art:
		# the art drifts: a slow push in and across, so the front door is never a still
		var k := 0.5 + 0.5 * sin(_t * 0.05)
		var z := 1.06 + 0.04 * k
		_art.size = size * z
		_art.position = Vector2(-(z - 1.0) * size.x * (0.3 + 0.4 * k), -(z - 1.0) * size.y * 0.5)

# ------------------------------------------------------------------------------------------------- the words
func _wordmark() -> void:
	var box := VBoxContainer.new()
	box.name = "Wordmark"
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var mark := Label.new()
	mark.text = "▽"
	mark.add_theme_font_size_override("font_size", 38)
	mark.modulate = Color(0.78, 0.5, 1.0)
	row.add_child(mark)
	var title := Label.new()
	title.text = "WORLD FRACTURE"
	title.add_theme_font_override("font", _wide)
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_shadow_color", Color(0.3, 0.9, 1.0, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	row.add_child(title)
	var sub := Label.new()
	sub.text = "NEXUS CITY · CENTRAL DISTRICT"
	sub.add_theme_font_override("font", _spaced)
	sub.add_theme_font_size_override("font_size", 13)
	sub.modulate = Color(0.5, 0.85, 1.0)
	box.add_child(sub)

func _build_menu(has_operator: bool) -> void:
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	if has_operator:
		var p := Gear.profile_load()
		var look := CharacterStore.load_look()
		_item("CONTINUE", "continue", "%s · back on the Nexus street" % String(look.get("name", "Operator")), true)
		_item("STORY", "story", story_line(p))
		_item("ATLAS", "director", "Bounties, patrols and activities")
		_item("GAME MODES", "modes", "Killbox PvP · Raids · Races")
		_item("WORLD MAP", "globe", "Fly anywhere on the planet")
		_item("OPERATOR", "operator", "%s · %s" % [Progression.line(p), _goals_line(p)])
	else:
		var welcome := Label.new()
		welcome.text = "Make your operator, then wake up in Apartment 12-04."
		welcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		welcome.custom_minimum_size = Vector2(MENU_W, 0)
		welcome.add_theme_font_size_override("font_size", 16)
		welcome.modulate = Color(0.82, 0.87, 0.94)
		_menu.add_child(welcome)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		_menu.add_child(gap)
		_item("NEW OPERATOR", "new", "Make your operator and begin the story", true)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.14)
	rule.custom_minimum_size = Vector2(MENU_W, 1)
	_menu.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_menu.add_child(row)
	var small := ["SETTINGS", "settings"]
	for s in ([small, ["ACCOUNT", "cloud"], ["NEW OPERATOR", "new"]] if has_operator else [small, ["ACCOUNT", "cloud"]]):
		row.add_child(_small(s[0], s[1]))
	# up / down on a keyboard or a controller walk the whole list, small row included
	var all: Array[Control] = []
	for b in items:
		all.append(b)
	for i in all.size():
		var b: Control = all[i]
		b.focus_neighbor_top = b.get_path_to(all[(i - 1 + all.size()) % all.size()])
		b.focus_neighbor_bottom = b.get_path_to(all[(i + 1) % all.size()])
	if not items.is_empty():
		items[0].grab_focus.call_deferred()

## one menu item: its name large, a line under it of what it opens; a bar lights on the left on hover / focus
func _item(text: String, action: String, caption: String, primary := false) -> Button:
	var b := Button.new()
	b.name = "Item_" + action
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(MENU_W, 66 if primary else 58)
	b.set_meta("action", action)
	b.set_meta("label", text)
	b.set_meta("caption", caption)
	b.set_meta("primary", primary)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	# the button keeps its text (tests and screen readers read it) but draws it itself, with the caption
	b.text = text
	for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(fc, Color(0, 0, 0, 0))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.draw.connect(func(): _draw_item(b))
	b.mouse_entered.connect(func(): b.grab_focus())
	b.focus_entered.connect(func():
		Sound.sfx("click", -18.0)
		b.queue_redraw())
	b.focus_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		Sound.sfx("confirm" if primary else "click", -6.0)
		pressed.emit(action))
	_menu.add_child(b)
	items.append(b)
	return b

func _draw_item(b: Button) -> void:
	var lit := b.has_focus()
	var primary := bool(b.get_meta("primary", false))
	var w := b.size.x
	var h := b.size.y
	if lit:
		# Destiny's selection: a pale wash, a solid bar on the left, a thin rule along the top and bottom
		b.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.08))
		b.draw_rect(Rect2(0, 0, 4, h), CYAN if not primary else GOLD)
		b.draw_line(Vector2(0, 0), Vector2(w, 0), Color(1, 1, 1, 0.22), 1.0)
		b.draw_line(Vector2(0, h), Vector2(w, h), Color(1, 1, 1, 0.22), 1.0)
	var font := _spaced
	var big := 26 if primary else 22
	var col := (GOLD if primary else Color.WHITE) if lit else (Color(1.0, 0.9, 0.65) if primary else Color(0.88, 0.9, 0.95))
	b.draw_string(font, Vector2(18, big + 6), String(b.get_meta("label", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 30, big, col)
	b.draw_string(ThemeDB.fallback_font, Vector2(19, big + 26), String(b.get_meta("caption", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 30, 13, Color(DIM.r, DIM.g, DIM.b, 1.0 if lit else 0.75))
	if lit:
		b.draw_string(ThemeDB.fallback_font, Vector2(w - 26, h * 0.5 + 7), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.7))

func _small(text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = "Item_" + action + ("_new" if action == "new" else "")
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2((MENU_W - 12.0) / 3.0, 40)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(1, 1, 1, 0.05)
	n.border_color = Color(1, 1, 1, 0.12)
	n.set_border_width_all(1)
	var f := n.duplicate() as StyleBoxFlat
	f.bg_color = Color(1, 1, 1, 0.12)
	f.border_color = CYAN
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	b.mouse_entered.connect(func(): b.grab_focus())
	b.pressed.connect(func():
		Sound.sfx("click", -6.0)
		pressed.emit(action))
	items.append(b)
	return b

# ------------------------------------------------------------------------------------------------- the operator's card
## the operator's status, top right as GTA Online keeps it: the rank badge with the level in it, the name and frame, the
## Nex and power beside it, today's goals under
func _operator_card() -> void:
	var look := CharacterStore.load_look()
	var p := Gear.profile_load()
	var gear := Gear.load_save()
	var lv := Progression.level_for(int(p.get("xp", 0)))
	_card = VBoxContainer.new()
	_card.name = "Card"
	_card.add_theme_constant_override("separation", 4)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 0)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(who)
	var name_l := Label.new()
	name_l.text = String(look.get("name", "Operator")).to_upper()
	name_l.add_theme_font_override("font", _wide)
	name_l.add_theme_font_size_override("font_size", 22)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	who.add_child(name_l)
	var cls := Label.new()
	cls.text = "%s  ·  LEVEL %d" % [String(look.get("frame", "goliath")).to_upper(), lv]
	cls.add_theme_font_override("font", _spaced)
	cls.add_theme_font_size_override("font_size", 12)
	cls.modulate = Color(0.75, 0.82, 0.95)
	cls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	who.add_child(cls)
	var badge := Control.new()
	badge.name = "Rank"
	badge.custom_minimum_size = Vector2(56, 56)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(func() -> void:
		var c := Vector2(28, 28)
		badge.draw_circle(c, 27.0, Color(0.03, 0.05, 0.09, 0.85))
		badge.draw_arc(c, 26.0, 0.0, TAU, 48, CYAN, 2.5, true)
		var bar := Progression.xp_bar(p)
		var pct := clampf(float(bar.x) / maxf(float(bar.y), 1.0), 0.0, 1.0)
		if pct > 0.0:
			badge.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * pct, 48, GOLD, 3.0, true)
		var t := str(lv)
		var fs := 22 if lv < 100 else 17
		var tw := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		badge.draw_string(ThemeDB.fallback_font, Vector2(28 - tw * 0.5, 36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE))
	row.add_child(badge)
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 18)
	money.alignment = BoxContainer.ALIGNMENT_END
	money.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(money)
	var nex := Label.new()
	nex.name = "Nex"
	nex.text = "◆ %s" % _thousands(int(p.get("nex", 0)))
	nex.add_theme_font_size_override("font_size", 20)
	nex.modulate = Color(0.55, 0.95, 0.7)
	money.add_child(nex)
	var pw := Label.new()
	pw.name = "Power"
	pw.text = "✦ %d" % int(Gear.operator_power(gear, lv))
	pw.add_theme_font_size_override("font_size", 20)
	pw.modulate = GOLD
	money.add_child(pw)
	var goals := Label.new()
	goals.text = _goals_line(p).to_upper()
	goals.add_theme_font_override("font", _spaced)
	goals.add_theme_font_size_override("font_size", 11)
	goals.modulate = DIM
	goals.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_card.add_child(goals)
	# the ladder's one next thing (progress/ladder.gd)
	var nx: Label = preload("res://scripts/front/ladder_strip.gd").next_line(p, gear, story_line(p), 12)
	nx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_card.add_child(nx)

static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out

## GTA Online's landing cards along the foot: a picture, the name across its foot, a line under; they press the same
## actions as the list (CONTINUE · GAME MODES · WORLD MAP)
var _tiles: HBoxContainer
func _feature_tiles() -> void:
	_tiles = HBoxContainer.new()
	_tiles.name = "Tiles"
	_tiles.add_theme_constant_override("separation", 12)
	add_child(_tiles)
	for spec in [["CONTINUE", "continue", "res://textures/ui/title-continue.jpg", "Back on the Nexus street"],
			["GAME MODES", "modes", "res://textures/ui/modes/pvp.jpg", "Killbox · Raids · Races"],
			["WORLD MAP", "globe", "res://textures/ui/title-map.jpg", "Fly anywhere on the planet"]]:
		var b := Button.new()
		b.name = "Tile_" + String(spec[1])
		b.focus_mode = Control.FOCUS_ALL
		b.clip_contents = true
		b.custom_minimum_size = Vector2(220, 124)
		for st in ["normal", "pressed", "disabled"]:
			var e := StyleBoxFlat.new()
			e.bg_color = Color(0.03, 0.05, 0.08, 1.0)
			e.border_color = Color(1, 1, 1, 0.16)
			e.set_border_width_all(1)
			b.add_theme_stylebox_override(st, e)
		var hs := StyleBoxFlat.new()
		hs.bg_color = Color(0, 0, 0, 0)
		hs.border_color = GOLD
		hs.set_border_width_all(2)
		b.add_theme_stylebox_override("hover", hs)
		b.add_theme_stylebox_override("focus", hs)
		if ResourceLoader.exists(String(spec[2])):
			var tr := TextureRect.new()
			tr.texture = load(String(spec[2]))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			# inset so the button's border (gold when lit) shows round the picture
			tr.offset_left = 2
			tr.offset_top = 2
			tr.offset_right = -2
			tr.offset_bottom = -2
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tr)
		var shade := TextureRect.new()
		shade.texture = _shade(Vector2(0, 1), [Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.85)], [0.35, 1.0]).texture
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(shade)
		var t := Label.new()
		t.text = String(spec[0])
		t.add_theme_font_override("font", _spaced)
		t.add_theme_font_size_override("font_size", 17)
		t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		t.position = Vector2(12, 0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
		var c := Label.new()
		c.text = String(spec[3])
		c.add_theme_font_size_override("font_size", 11)
		c.modulate = DIM
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		b.set_meta("title_l", t)
		b.set_meta("cap_l", c)
		b.resized.connect(func() -> void:
			t.position = Vector2(12, b.size.y - 44)
			c.position = Vector2(13, b.size.y - 22))
		var action := String(spec[1])
		b.pressed.connect(func() -> void:
			Sound.sfx("confirm", -6.0)
			pressed.emit(action))
		_tiles.add_child(b)

func _goals_line(p: Dictionary) -> String:
	var open := 0
	for g in Progression.daily(p):
		if not bool(g.done):
			open += 1
	return "%d daily goal%s left" % [open, "" if open == 1 else "s"] if open > 0 else "Daily goals done"

## where the main story picks up: Mission 01 before the opening, the Fracture Descent between Missions 10 and 11, else
## the next mission of the main story by its number and title
static func story_line(p: Dictionary) -> String:
	if not bool(p.get("m1_drop", false)):
		return "Mission 01 · The Fracture"
	var done: Array = p.get("aftershock_done", []) if p.get("aftershock_done") is Array else []
	if done.has("10") and not preload("res://scripts/mission/descent.gd").chapter_cleared():
		return "The Fracture Descent · the road out of Nexus"
	if not FileAccess.file_exists(STORY):
		return "The main story"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY))
	if not (d is Dictionary):
		return "The main story"
	for m in (d as Dictionary).get("missions", []):
		if not done.has(String(m.id)):
			return "Mission %s · %s" % [str(int(m.no)) if m.has("no") else String(m.id), String(m.title)]
	return "The story so far — every mission played"

# ------------------------------------------------------------------------------------------------- layout
func _layout() -> void:
	var w := size.x
	var h := size.y
	var upright := h > w
	var wm: Control = get_node_or_null("Wordmark")
	if wm:
		wm.position = Vector2(24, 18) if upright else Vector2(48, 32)
	var menu_h := _menu.get_combined_minimum_size().y
	if upright:
		# a phone held upright: the operator on top, the menu along the bottom, full width
		var k := minf(1.0, (w - 32.0) / MENU_W)
		_menu.scale = Vector2(k, k)
		_menu.position = Vector2((w - MENU_W * k) * 0.5, h - menu_h * k - 40.0)
		if _frame:
			_frame.position = Vector2(w * 0.1, 80)
			_frame.size = Vector2(w * 0.8, maxf(200.0, _menu.position.y - 190.0))
		if _card:
			_card.position = Vector2(w - 360.0 - 16.0, 70.0)
			_card.size = Vector2(360, 100)
		if _tiles:
			_tiles.visible = false
	else:
		var k := minf(1.0, (h - 150.0) / maxf(menu_h, 1.0))
		_menu.scale = Vector2(k, k)
		_menu.position = Vector2(48, maxf(110.0, (h - menu_h * k) * 0.5 + 30.0))
		# the tiles along the foot right of the menu; the operator above them, the status top right
		var left := 48.0 + MENU_W * k + 32.0
		var tiles_h := clampf(h * 0.2, 96.0, 150.0)
		if _tiles:
			_tiles.position = Vector2(left, h - tiles_h - 26.0)
			_tiles.size = Vector2(w - left - 32.0, tiles_h)
			for t in _tiles.get_children():
				(t as Control).custom_minimum_size = Vector2((w - left - 32.0 - 24.0) / 3.0, tiles_h)
		if _frame:
			var fw := minf(w * 0.36, h * 0.75)
			var fh := (h - tiles_h - 30.0) if _tiles else h * 0.8
			_frame.size = Vector2(fw, fh)
			_frame.position = Vector2(w * 0.7 - fw * 0.5, 0.0)
		if _card:
			_card.size = Vector2(360, 100)
			_card.position = Vector2(w - 360.0 - 32.0, 26.0)

## the menu slides in from the left, item after item; the card fades up
func _enter() -> void:
	var i := 0
	for c in _menu.get_children():
		if c is CanvasItem:
			(c as CanvasItem).modulate.a = 0.0
			var tw := create_tween()
			tw.tween_interval(0.06 * i)
			tw.tween_property(c, "modulate:a", 1.0, 0.35)
			i += 1
	if _card:
		_card.modulate.a = 0.0
		create_tween().tween_property(_card, "modulate:a", 1.0, 0.8).set_delay(0.4)
	if _tiles:
		_tiles.modulate.a = 0.0
		create_tween().tween_property(_tiles, "modulate:a", 1.0, 0.8).set_delay(0.55)

func _exit_tree() -> void:
	Sound.music_stop()
