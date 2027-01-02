extends Control
## A region's full map, as in the web game's street maps (same data, exported): the land cover, white streets and highways,
## buildings coloured by use, paved ground, rings (domes, arenas, hazards), places with icons and names that never overlap,
## and area names. Map / Satellite toggle (the satellite look is recoloured on the GPU from the baked data). Drag to pan,
## pinch / wheel / buttons to zoom, tap a place or building for its card. Chips switch maps and filter the places.
## Nov 18 (the owner: "clean up the map tab, it's too cluttered — make it look like Destiny and GTA … set waypoints from
## the map … airplane lines on the map"): a dark map in the GTA pause-map manner, the regions and the place filters
## folded into REGIONS and LEGEND, places as blips that merge where they crowd (a count on the blip), YOU where you last
## stood, a waypoint set from any place or spot (SET WAYPOINT) with its road route drawn from you (waypoint.gd), and
## the air routes leaving the region's airport toward each destination, a plane on each line.

signal closed
## open this region in 3D (the 3D City or Street View) at a world point (null: the map's centre)
signal open_3d(map_id: String, at: Variant, street: bool)
## Dec 1 (owner: "Work on GPS Navigation system for map like destiny"): the map is a Destiny director for its land — the
## ACTIVITIES layer (activities()): its landing zones (TRAVEL HERE drops you there), PATROL, the Vanguard strikes that run
## there, the story's way in, and the live public event while a patrol runs one (waypoint.gd get_event). Tap one for
## its card: what it is, the recommended power, SET WAYPOINT and LAUNCH / TRAVEL HERE (emitted as `launch`; main.gd
## runs it like the Director's LAUNCH). Opened over a view (`in_game`), the map has no LAUNCH or 3D: set the waypoint
## and go back — the GPS dial draws the road route and the nav marker shows it on the screen.
## Dec 1 (owner: "i dont like the menu" — the whole map look, the top bar and the bottom card): the Director's look —
## a dark, cool map with the places dimmed to dots until you zoom in, spaced capitals, a grid and a vignette; a slim
## glass header with flat text buttons; activities as Destiny's diamond nodes; and a tap on one slides in Destiny's
## LAUNCH panel (show_panel: kind, big title, art strip, recommended vs your power, today's modifiers, rewards, one big
## LAUNCH / TRAVEL HERE, the waypoint and ZOOM HERE as flat buttons under it).
const INK := Color(0.93, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.72)
const GOLD := Color(0.96, 0.82, 0.4)
const GLASS := Color(0.015, 0.02, 0.035, 0.9)
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
var _spaced: FontVariation
var panel: Control            # the LAUNCH panel (show_panel), or null
## Dec 1 (owner: "make it work like destiny and GTA"): the map is driven like both —
##   the RETICLE in the middle is the cursor (Destiny's director, GTA's pause map): drag / WASD / arrows / a stick move
##     the map under it; it snaps to an activity or a place near it and shows what it is (hovered()); a tap on it, or
##     Enter, opens it;
##   GTA's WAYPOINT: hold anywhere or double-tap (or Space at the reticle) drops the waypoint there (on the activity or
##     place under it, by name); again on it clears it; the route draws at once and a line says how far;
##   GTA's LEGEND: a list of the activities and every place on the map, by group, with the distance from you; a tap
##     flies the map there and the reticle takes it; the group headings switch a group off the map;
##   it opens over any view (nav/map_overlay.gd: M, a tap on the GPS dial, the street's ☰ MAP).
const SNAP_R := 34.0          # the reticle takes a node this near (screen px)
const HOLD_MS := 450
var hovered: Dictionary = {}  # what the reticle is on: {kind "act" | "poi", item, name, label, color} or {}
var _pressing := false
var _press_pos := Vector2.ZERO
var _hold_fired := false
var _flash := ""              # the waypoint line ("◆ WAYPOINT SET · 1.2 KM"), for a moment
var _flash_t := 0.0
var _fly: Tween
var _list: VBoxContainer      # Destiny's key: its lines
var _prompts: Control         # Destiny's prompt bar along the bottom
var places_on := true
const STRIP_H := 30.0
var _cycle := {}              # a chip's next place when held: {group id: index}
var _panel_box: VBoxContainer
signal launch(action: String, arg: String)
var in_game := false
var acts_on := true
const Strike := preload("res://scripts/mission/strike.gd")
const SafeZones := preload("res://scripts/world/safe_zones.gd")
const ACT_KINDS := {
	"landing": { "label": "SAFE ZONE", "glyph": "▼", "color": Color(0.45, 0.85, 1.0) },
	"patrol": { "label": "PATROL", "glyph": "◎", "color": Color(0.55, 1.0, 0.6) },
	"strike": { "label": "SPEARHEAD OP", "glyph": "✦", "color": Color(0.55, 0.75, 1.0) },
	"story": { "label": "STORY", "glyph": "◆", "color": Color(1.0, 0.82, 0.3) },
	"side": { "label": "SIDE MISSION", "glyph": "◇", "color": Color(0.4, 0.92, 0.85) },     # mission/world_jobs.gd: a giver standing here
	"event": { "label": "WORLD EVENT", "glyph": "!", "color": Color(1.0, 0.7, 0.25) },
	"dungeon": { "label": "DUNGEON", "glyph": "∏", "color": Color(0.72, 0.5, 1.0) },     # dungeon_entrances.gd: once found
	"lost": { "label": "LOST SECTOR", "glyph": "◇", "color": Color(1.0, 0.82, 0.35) },     # lost_sectors.gd: once found
	"cave": { "label": "CAVE", "glyph": "⌒", "color": Color(0.55, 0.9, 0.7) },     # explore/cave_mouths.gd: once found
	"place": { "label": "ATTRACTION", "glyph": "★", "color": Color(1.0, 0.5, 0.82) },     # Thalassia's park, cinema and theatre (no POI of their own)
}
## Thalassia's places of entertainment (thalassia_venues.gd sites), by site id
const VENUE_NAMES := {
	"th-park": ["TIDEWATER PARK", "Rides to board: the ferris wheel, carousel, drop tower and coaster. Walk in at the gate; buy a ticket in the cabin."],
	"th-cinema": ["PEARL CINEMA", "The dome's cinema: a ticket at the box office, popcorn at the bar, a seat in the screening room."],
	"th-theatre": ["GRAND TIDAL THEATRE", "Classical and modern stage: Romeo and Juliet to Hamilton, acted out in the hall. Buy a ticket for the show on the board."],
}
const LANDING_CATS := ["airport", "terminal", "port"]
const STRIKE_CATS := ["ruins", "hazard", "cave", "spire", "outpost", "wreck", "landmark", "research", "temple", "camp", "peak", "industrial"]
const STORY_LANDS := { "veridan": "THE FOREST RELAYS", "swamps": "THE SWAMP RELAY", "neon-city": "THE NEON CORE" }
var _acts: Array = []
var _actv: Control
var _live := false

const ROAD := {
	"highway": ["#fcd462", "#e3a93a", 4.0, ""], "main": ["#ffffff", "#c9c9c9", 3.0, ""], "street": ["#ffffff", "#d6d6d6", 2.0, ""],
	"track": ["#c8ad85", "#c8ad85", 1.6, "dash"], "runway": ["#8d9299", "#6f747b", 5.0, ""], "taxiway": ["#a7acb2", "#8d9299", 2.0, ""],
	"bridge": ["#ffffff", "#8f969d", 4.0, ""], "boardwalk": ["#c79a63", "#a07444", 2.0, ""], "rail": ["#ffffff", "#7b8188", 3.0, "rail"],
	"trail": ["#a07444", "#a07444", 1.4, "dash"], "powerline": ["#8a8f96", "#8a8f96", 1.0, "dot"], "race": ["#d0287f", "#d0287f", 1.6, "dash"],
	"skybridge": ["#e9e4f7", "#9a8fc0", 2.5, ""], "ferry": ["#1a73e8", "#1a73e8", 1.4, "dash"],
}
const AREA := {
	"city": ["#202124", 20], "district": ["#5f6368", 12], "mountain": ["#6d4c41", 16], "valley": ["#6d4c41", 13], "lake": ["#1967d2", 13],
	"sea": ["#1967d2", 14], "desert": ["#8a5a19", 15], "forest": ["#2e7d32", 14], "lava": ["#c2410c", 14], "snow": ["#546e7a", 13],
	"marsh": ["#33691e", 14], "river": ["#1967d2", 12], "hazard": ["#d93025", 12],
}
## one letter per place kind on its round icon (the default font has no emoji)
const GLYPH := {
	"store": "S", "mall": "M", "school": "Sc", "university": "U", "entertainment": "E", "casino": "$", "nightclub": "♪", "park": "P",
	"transit": "T", "dock": "D", "civic": "C", "landmark": "★", "garage": "G", "village": "V", "camp": "c", "cave": "◒", "ruins": "R",
	"peak": "▲", "lake": "L", "falls": "≈", "lava": "!", "research": "+", "temple": "Π", "spire": "◆", "airport": "✈", "outpost": "O",
	"terminal": "✈", "port": "⚓", "station": "T", "hazard": "!", "arena": "A", "viewpoint": "◉", "wreck": "×",
}
const SAT_ROOF := {
	"apartment": ["#9b948a", "#5c564e"], "house": ["#8a5a48", "#4e3328"], "store": ["#a7b0b8", "#5d656c"], "mall": ["#b9c2ca", "#6a737b"],
	"school": ["#a58e6a", "#5d4f39"], "entertainment": ["#8f6e86", "#4e3a49"], "office": ["#7f868e", "#454b51"], "civic": ["#b3aa98", "#6a6252"],
	"industrial": ["#80796f", "#4a453e"], "transport": ["#8e979f", "#525960"], "garage": ["#6e7176", "#3e4044"], "dome": ["#a8d6e2", "#5fa3b6"],
}

## the dark map (GTA's pause map, Destiny's director): the baked map texture toned down to slate, water deep blue
const DARK_WATER := Color("#040b13")
const DARK_ROAD := { "highway": Color(0.78, 0.66, 0.38, 0.55), "main": Color(0.55, 0.66, 0.76, 0.5), "street": Color(0.45, 0.55, 0.64, 0.38), "bridge": Color(0.55, 0.66, 0.76, 0.5), "boardwalk": Color(0.5, 0.42, 0.32, 0.45), "skybridge": Color(0.55, 0.52, 0.7, 0.5) }
var _dark_mat: ShaderMaterial

var map_id := ""
var m: Dictionary = {}
var sat := false
var cx := 0.0
var cz := 0.0
var zoom := 1.0
var _map_tex: Texture2D
var _data_tex: Texture2D
var _sat_mat: ShaderMaterial
var _atlas_mat: ShaderMaterial
var _atlas_ok := false
var _area: Control
var _ground: Control
var _vec: Control
var _title: Label
var _sub: Label
var _sat_btn: Button
var _chips: HBoxContainer
var _filters: VBoxContainer
var _card: PanelContainer
var _off := {}
var _picked: Variant = null
var _touches := {}
var _pinch_d := 0.0
var _moved := 0.0
var _press_t := 0
var _last_tap := 0
var _font: Font
var _touched := false
var _regions_box: Control
var _legend: Control
var _route := PackedVector2Array()
var _route_key := ""
const WP_COL := Color(0.95, 0.3, 0.85)
const Waypoint := preload("res://scripts/nav/waypoint.gd")
const AtlasLook := preload("res://scripts/nav/atlas_look.gd")

func _ready() -> void:
	_font = get_theme_default_font()
	_spaced = FontVariation.new()
	_spaced.base_font = ThemeDB.fallback_font
	_spaced.spacing_glyph = 2
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	# header: back, name, satellite
	var head := PanelContainer.new()
	var hs := _glass_box(0)
	hs.border_width_bottom = 1
	hs.border_color = Color(1, 1, 1, 0.16)
	hs.content_margin_left = 10
	hs.content_margin_right = 10
	hs.content_margin_top = 8
	hs.content_margin_bottom = 8
	head.add_theme_stylebox_override("panel", hs)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	head.add_child(hb)
	var back := _flat("◂", 22)
	back.custom_minimum_size = Vector2(44, 44)
	back.pressed.connect(func(): closed.emit())
	hb.add_child(back)
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = Data.label("", 19, INK)
	_title.add_theme_font_override("font", _spaced)
	_sub = Data.label("", 10, DIM)
	_sub.add_theme_font_override("font", _spaced)
	_title.clip_text = true
	_sub.clip_text = true
	_title.custom_minimum_size.x = 60
	_sub.custom_minimum_size.x = 60
	t.add_child(_title)
	t.add_child(_sub)
	hb.add_child(t)
	var rb := _flat("REGIONS")
	rb.pressed.connect(func(): _regions_box.visible = not _regions_box.visible)
	hb.add_child(rb)
	_sat_btn = _flat("SAT")
	_sat_btn.pressed.connect(func(): set_satellite(not sat))
	hb.add_child(_sat_btn)
	col.add_child(head)
	# map chips
	var cs := ScrollContainer.new()
	cs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cs.custom_minimum_size = Vector2(0, 54)
	var csbg := PanelContainer.new()
	csbg.add_theme_stylebox_override("panel", _glass_box(0))
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	cs.add_child(_chips)
	csbg.add_child(cs)
	csbg.visible = false     # REGIONS opens it
	_regions_box = csbg
	col.add_child(csbg)
	for mi in Data.map_index:
		var b := _btn(String(mi.name).to_upper())
		b.set_meta("id", mi.id)
		b.pressed.connect(func(): show_map(mi.id); _regions_box.visible = false)
		_chips.add_child(b)
	# the map
	_area = Control.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_map_input)
	_area.resized.connect(func():
		if not _touched:
			_fit()
		_clamp(); _redraw())
	col.add_child(_area)
	var water := ColorRect.new()
	water.color = DARK_WATER
	water.set_anchors_preset(Control.PRESET_FULL_RECT)
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water.name = "Water"
	_area.add_child(water)
	_ground = Control.new()
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.draw.connect(_draw_ground)
	_area.add_child(_ground)
	_vec = Control.new()
	_vec.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vec.draw.connect(_draw_vectors)
	_area.add_child(_vec)
	var fx := Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.draw.connect(func():
		# the Director's grid, faint
		var gs := 90.0
		var c := Color(0.55, 0.75, 0.95, 0.045)
		var x := fmod(fx.size.x * 0.5, gs)
		while x < fx.size.x:
			fx.draw_line(Vector2(x, 0), Vector2(x, fx.size.y), c, 1.0)
			x += gs
		var y := fmod(fx.size.y * 0.5, gs)
		while y < fx.size.y:
			fx.draw_line(Vector2(0, y), Vector2(fx.size.x, y), c, 1.0)
			y += gs)
	fx.resized.connect(fx.queue_redraw)
	_area.add_child(fx)
	var vig := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0.0))
	gr.set_color(1, Color(0, 0, 0, 0.7))
	gr.add_point(0.55, Color(0, 0, 0, 0.08))
	gt.gradient = gr
	vig.texture = gt
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(vig)
	_actv = Control.new()
	_actv.set_anchors_preset(Control.PRESET_FULL_RECT)
	_actv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_actv.draw.connect(_draw_acts)
	_area.add_child(_actv)
	# the legend: Destiny's key (owner, Dec 1: "dont like it make like destiny" — the GTA strip went): a small glass key
	# in the corner, one line per kind of node on the land with its count — a tap jumps the map to the next of them —
	# and a PLACES line for the place dots; Destiny's prompt bar runs along the bottom
	var lp := PanelContainer.new()
	var ks := _glass_box(1)
	ks.bg_color = Color(0.01, 0.014, 0.024, 0.82)
	ks.content_margin_left = 10
	ks.content_margin_right = 10
	ks.content_margin_top = 8
	ks.content_margin_bottom = 8
	lp.add_theme_stylebox_override("panel", ks)
	lp.position = Vector2(10, 10)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	lp.add_child(_list)
	var bar := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.01, 0.014, 0.024, 0.78)
	bs.border_color = Color(1, 1, 1, 0.12)
	bs.border_width_top = 1
	bar.add_theme_stylebox_override("panel", bs)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -STRIP_H
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 22)
	bar.add_child(bh)
	for pr in [["◎", "DRAG", "MOVE"], ["◉", "TAP", "SELECT"], ["◆", "HOLD", "WAYPOINT"]]:
		var pl := _lbl("%s %s  %s" % pr, 10, DIM)
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.custom_minimum_size.y = STRIP_H
		bh.add_child(pl)
	_area.add_child(bar)
	_prompts = bar
	_legend = lp
	_area.add_child(lp)
	# zoom
	var zb := VBoxContainer.new()
	zb.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	zb.position = Vector2(-62, -50)
	for z in [["+", 1.6], ["−", 0.625]]:
		var b := _btn(z[0])
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(46, 46)
		b.pressed.connect(zoom_by.bind(z[1]))
		zb.add_child(b)
	_area.add_child(zb)
	# the place card
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _glass_box(1))
	_card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_card.visible = false
	_area.add_child(_card)
	_dark_mat = ShaderMaterial.new()
	var dsh := Shader.new()
	dsh.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 slate = mix(vec3(0.03, 0.045, 0.06), vec3(0.15, 0.19, 0.23), lum);
	bool water = c.b > c.r + 0.12 && c.b > c.g;
	vec3 o = water ? vec3(0.02, 0.05, 0.08) + c.rgb * 0.03 : mix(slate, c.rgb * 0.3, 0.18);
	COLOR = vec4(o, c.a);
}
"""
	_dark_mat.shader = dsh
	_ground.material = _dark_mat
	_sat_mat = ShaderMaterial.new()
	_sat_mat.shader = load("res://shaders/satellite.gdshader")
	var covers: Array = Data.styles.get("covers", [])
	var pal := PackedVector3Array()
	for cv in covers:
		var rgb: Array = Data.styles.satColor[cv]
		pal.append(Vector3(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0))
	while pal.size() < 32:
		pal.append(Vector3(0.07, 0.19, 0.32))
	_sat_mat.set_shader_parameter("pal", pal)
	for pair in [["i_deep", "deep"], ["i_sea", "sea"], ["i_shallow", "shallow"], ["i_lake", "lake"], ["i_river", "river"], ["i_forest", "forest"],
			["i_dense", "denseForest"], ["i_marsh", "marsh"], ["i_meadow", "meadow"], ["i_grass", "grass"], ["i_scrub", "scrub"], ["i_desert", "desert"],
			["i_dunes", "dunes"], ["i_sandstone", "sandstone"], ["i_wash", "wash"], ["i_lava", "lava"], ["i_magma", "magma"]]:
		_sat_mat.set_shader_parameter(pair[0], covers.find(pair[1]))
	_atlas_mat = AtlasLook.material(Data)

func show_map(id: String) -> void:
	map_id = id
	m = Data.map(id)
	if m.is_empty():
		return
	_title.text = String(m.name).to_upper()
	_sub.text = String(m.sub).to_upper()
	_map_tex = Data.texture("maps/%s.map.pngb" % id, true)
	_data_tex = Data.texture("maps/%s.data.pngb" % id)
	var b: Dictionary = m.bounds
	cx = b.x0 + b.span / 2.0
	cz = b.z0 + b.span / 2.0
	_touched = false
	_fit()
	_picked = null
	_card.visible = false
	_sat_mat.set_shader_parameter("bounds", Vector4(b.x0, b.z0, b.span, 0))
	_atlas_ok = AtlasLook.configure(_atlas_mat, Data, id, m, _data_tex)
	for ch in _chips.get_children():
		ch.add_theme_color_override("font_color", Data.GOLD if ch.get_meta("id") == id else Data.TEXT)
	_acts = activities(id, m)
	_build_filters()
	_route_key = ""
	_sub_line()
	set_satellite(sat)     # picks the atlas look (or the satellite) for this land and redraws

func _sub_line() -> void:
	var w := Waypoint.get_waypoint()
	if String(w.get("map", "")) == map_id:
		_sub.text = ("◆ waypoint  ·  %s" % (String(w.get("name", "")) if String(w.get("name", "")) != "" else "set")).to_upper()     # one short line (a phone clipped the long one)
	else:
		_sub.text = String(m.sub).to_upper()

## open filling the screen (a portrait phone would otherwise show water above and below the square map)
func _fit() -> void:
	var s := _area.size
	zoom = maxf(1.0, maxf(s.x, s.y) / maxf(1.0, minf(s.x, s.y))) if s.x > 0 else 1.0
	_redraw()

func set_satellite(on: bool) -> void:
	sat = on and _data_tex != null
	_sat_btn.text = "MAP" if sat else "SAT"
	_ground.material = _sat_mat if sat else null
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if sat else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	(_area.get_node("Water") as ColorRect).color = Color("#12304f") if sat else DARK_WATER
	_ground.material = _sat_mat if sat else (_atlas_mat if _atlas_on() else _dark_mat)
	if not sat and _atlas_on():
		_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		(_area.get_node("Water") as ColorRect).color = Color("#162c4a")
	_redraw()

func _build_filters() -> void:
	if _list == null:
		return
	for ch in _list.get_children():
		ch.queue_free()
	var head := _lbl("◆  ATLAS", 10, DIM)
	head.custom_minimum_size.y = 22
	_list.add_child(head)
	for kk in ACT_KINDS:
		var of_kind: Array = _acts.filter(func(a): return String(a.act) == kk)
		if of_kind.is_empty():
			continue
		var kd: Dictionary = ACT_KINDS[kk]
		var spots: Array = of_kind.map(func(a): return Vector2(float(a.x), float(a.z)))
		_list.add_child(_key_line(String(kd.glyph), String(kd.label), kd.color, of_kind.size(), func(): cycle("act:" + kk, spots), acts_on))
	var n := (m.pois as Array).size()
	if n > 0:
		_list.add_child(_key_line("•", "PLACES", Color(0.62, 0.7, 0.78), n, func():
			places_on = not places_on
			for g in Data.styles.get("groups", []):
				if places_on:
					_off.erase(g.id)
				else:
					_off[g.id] = true
			_build_filters()
			_redraw(), places_on))

## one line of Destiny's key: the node's glyph in its colour, its kind in spaced capitals, how many; a tap does `act`
func _key_line(glyph: String, label: String, col: Color, n: int, act: Callable, on: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(196, 30)
	b.set_meta("kind", label)
	b.set_meta("on", on)
	var hv := StyleBoxFlat.new()
	hv.bg_color = Color(1, 1, 1, 0.07)
	hv.border_color = col
	hv.border_width_left = 2
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.draw.connect(func():
		var c := col if on else Color(DIM.r, DIM.g, DIM.b, 0.5)
		b.draw_string(_font, Vector2(6, 21), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
		b.draw_string(_spaced, Vector2(28, 20), label, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 70, 10, INK if on else c)
		var t := str(n)
		var w := _spaced.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		b.draw_string(_spaced, Vector2(b.size.x - w - 20, 20), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
		b.draw_string(_font, Vector2(b.size.x - 12, 20), "▸", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(c.r, c.g, c.b, 0.7)))
	b.pressed.connect(act)
	return b

## a key line tapped: the map flies to the next of its kind (showing them if they were hidden), round and round
func cycle(gid: String, spots: Array) -> void:
	if spots.is_empty():
		return
	if (gid == "" or gid.begins_with("act:")) and not acts_on:
		acts_on = true
		_build_filters()
	elif gid != "" and not gid.begins_with("act:") and _off.has(gid):
		_toggle_group(true, gid)
		_build_filters()
	var k := int(_cycle.get(gid, 0)) % spots.size()
	_cycle[gid] = k + 1
	fly_to(spots[k], maxf(zoom, 3.0))

static func _km(d: float) -> String:
	return ("%.1f KM" % (d / 1000.0)) if d >= 1000.0 else ("%d M" % int(d))

## the strip on / off (it is on by default)
func toggle_legend() -> void:
	_legend.visible = not _legend.visible

## GTA's and Destiny's map move: the map glides to a point (and zoom), the reticle takes what is there
func fly_to(at: Vector2, z := -1.0) -> void:
	_touched = true
	if _fly and _fly.is_valid():
		_fly.kill()
	_fly = create_tween().set_parallel()
	_fly.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fly.tween_property(self, "cx", at.x, 0.35)
	_fly.tween_property(self, "cz", at.y, 0.35)
	if z > 0.0:
		_fly.tween_property(self, "zoom", clampf(z, 1.0, 24.0), 0.35)
	_fly.finished.connect(_redraw)

func _toggle_group(on: bool, gid: String) -> void:
	if on:
		_off.erase(gid)
	else:
		_off[gid] = true
	_redraw()

func _hidden_cat(cat: String) -> bool:
	for g in Data.styles.get("groups", []):
		if _off.has(g.id) and cat in g.cats:
			return true
	return false

# ---------------- view ----------------

func _ppm() -> float:
	var s := _area.size
	return minf(s.x, s.y) / float(m.bounds.span) * zoom

func w2s(x: float, z: float) -> Vector2:
	var k := _ppm()
	return Vector2((x - cx) * k + _area.size.x / 2.0, (z - cz) * k + _area.size.y / 2.0)

func s2w(p: Vector2) -> Vector2:
	var k := _ppm()
	return Vector2((p.x - _area.size.x / 2.0) / k + cx, (p.y - _area.size.y / 2.0) / k + cz)

func zoom_by(f: float, at: Variant = null) -> void:
	_touched = true
	if _area.size.x < 1.0 or m.is_empty():
		zoom = clampf(zoom * f, 1.0, 24.0)
		return
	var p: Vector2 = at if at != null else _area.size / 2.0
	var before := s2w(p)
	zoom = clampf(zoom * f, 1.0, 24.0)
	var after := s2w(p)
	cx += before.x - after.x
	cz += before.y - after.y
	_clamp()
	_redraw()

func _clamp() -> void:
	if m.is_empty():
		return
	var b: Dictionary = m.bounds
	cx = clampf(cx, b.x0, b.x0 + b.span)
	cz = clampf(cz, b.z0, b.z0 + b.span)

func _redraw() -> void:
	_ground.queue_redraw()
	_vec.queue_redraw()
	if _actv:
		_actv.queue_redraw()

# ---------------- drawing ----------------

func _draw_ground() -> void:
	if m.is_empty():
		return
	var b: Dictionary = m.bounds
	var a := w2s(b.x0, b.z0)
	var size := Vector2.ONE * float(b.span) * _ppm()
	var tex := _data_tex if (sat or _atlas_on()) else _map_tex
	if not sat and _atlas_on():
		_atlas_mat.set_shader_parameter("px_per_m", _ppm())
	if tex:
		_ground.draw_texture_rect(tex, Rect2(a, size), false)

## the atlas look runs when the map has its data image and a height grid (every land does); else the old slate recolour
func _atlas_on() -> bool:
	return _data_tex != null and _atlas_mat != null and _atlas_ok

func _rect_pts(x: float, z: float, hx: float, hz: float, yaw: float) -> PackedVector2Array:
	var c := cos(yaw)
	var s := sin(yaw)
	var out := PackedVector2Array()
	for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var lx: float = uv.x * hx
		var lz: float = uv.y * hz
		out.append(w2s(x + lx * c + lz * s, z - lx * s + lz * c))
	return out

func _onscreen(pts: PackedVector2Array, pad := 40.0) -> bool:
	var r := Rect2(Vector2.ZERO, _area.size).grow(pad)
	for p in pts:
		if r.has_point(p):
			return true
	return false

func _draw_vectors() -> void:
	if m.is_empty():
		return
	var k := _ppm()
	var view := Rect2(Vector2.ZERO, _area.size).grow(60)
	# paved ground
	for p in m.pavements:
		var pts := _rect_pts(p[0], p[1], p[2], p[3], p[4])
		if not _onscreen(pts, 200):
			continue
		var fill := Color("#20272e")
		if sat:
			fill = Color("#8d8a84") if p[5] == "plaza" else (Color("#6a6e73") if p[5] == "apron" else Color("#3e4247"))
		elif p[5] == "apron":
			fill = Color("#2a3138")
		elif p[5] == "plaza":
			fill = Color("#262c33")
		_vec.draw_colored_polygon(pts, fill)
	# rings
	for r in m.rings:
		var c := w2s(r[0], r[1])
		var rad: float = r[2] * k
		match r[3]:
			"hazard":
				_vec.draw_circle(c, rad, Color("#d93025", 0.1))
				_vec.draw_arc(c, rad, 0, TAU, 48, Color("#d93025", 0.75), 1.5, true)
			"arena":
				_vec.draw_circle(c, rad, Color("#e8d6b8"))
				_vec.draw_arc(c, rad, 0, TAU, 48, Color("#a07444"), 2.0, true)
			"pad":
				_vec.draw_circle(c, maxf(3.0, rad), Color("#e2e6ea"))
				_vec.draw_arc(c, maxf(3.0, rad), 0, TAU, 32, Color("#8f969d"), 1.5, true)
			"fence":
				_vec.draw_arc(c, rad, 0, TAU, 48, Color("#8d6e63"), 1.2, true)
			"dome":
				_vec.draw_circle(c, rad, Color("#c9ecf5", 0.85))
				_vec.draw_arc(c, rad, 0, TAU, 48, Color("#5fb4cc"), 1.5, true)
			"dock":
				_vec.draw_circle(c, rad, Color("#e2e6ea"))
			_:
				_vec.draw_arc(c, rad, 0, TAU, 64, Color.WHITE, maxf(3.0, 6.0 * k), true)
	# roads: casings, then fills
	for layer in ["casing", "fill"]:
		for r in m.roads:
			var st: Array = ROAD.get(r.cls, ROAD.street)
			var pts := PackedVector2Array()
			for q in r.pts:
				pts.append(w2s(q[0], q[1]))
			if pts.size() < 2 or not _onscreen(pts, 400):
				continue
			var w := maxf(st[2], float(r.w) * k)
			var style: String = st[3]
			var casing := Color(r.color) if r.color != "" else Color(st[1])
			if layer == "casing":
				if style == "dash" or style == "dot":
					# thin solid lines, never dashes (owner, Nov 29: "remove dotted lines from map")
					_vec.draw_polyline(pts, casing, clampf(w, 1.2, 4.0) * (0.6 if style == "dot" else 0.8), true)
				elif sat and r.color != "":
					_vec.draw_polyline(pts, casing, w + 2.0, true)     # the dark map has no black casings (the Director's thin lines)
			elif style != "dash" and style != "dot":
				var fill: Color = DARK_ROAD.get(r.cls, Color("#6f7a85")) if not sat and r.color == "" else Color(st[0])
				if r.cls == "runway" and not sat:
					fill = Color(0.3, 0.36, 0.42, 0.5)
				if sat:
					fill = Color("#f2c94c") if r.cls == "highway" else (Color("#b48a5a") if r.cls == "boardwalk" else (Color("#55595e") if r.cls == "runway" else Color("#d9d4c8")))
					fill.a = 0.85
				if style == "rail":
					_vec.draw_polyline(pts, Color(1, 1, 1, 0.75), maxf(1.0, w * 0.35), true)
				else:
					_vec.draw_polyline(pts, fill, maxf(1.0, w * 0.55) if not sat else maxf(1.2, w * 0.7), true)
	# buildings
	if k > 0.35:
		for bd in m.buildings:
			var pts := _rect_pts(bd[0], bd[1], bd[2], bd[3], bd[4])
			if not _onscreen(pts):
				continue
			var use: String = bd[5]
			var fill: Color
			var line: Color
			if sat:
				fill = Color(SAT_ROOF.get(use, SAT_ROOF.office)[0])
				line = Color(SAT_ROOF.get(use, SAT_ROOF.office)[1])
			else:
				fill = Color(0.07, 0.09, 0.115, 0.85)
				line = Color(0.45, 0.56, 0.66, 0.28)
			if sat and bd[6] > 0.25 and k > 1.0:
				var sh := PackedVector2Array()
				for p in pts:
					sh.append(p + Vector2(1, 1) * float(bd[6]) * 2.2 * k)
				_vec.draw_colored_polygon(sh, Color(0, 0, 0, 0.12))
			_vec.draw_colored_polygon(pts, fill)
			var outline := pts.duplicate()
			outline.append(pts[0])
			_vec.draw_polyline(outline, Color("#1a73e8") if _picked is Array and _picked == bd else line, 2.5 if _picked is Array and _picked == bd else 1.0, true)
	# places and names (labels never overlap; detail grows with zoom)
	var max_rank := 1 if zoom < 1.6 else (2 if zoom < 3.2 else 3)
	var placed: Array[Rect2] = []
	var labels := []
	# blips: a crowd of places merges into one blip with a count (the best-ranked one's)
	var blips: Array = []
	var ordered: Array = m.pois.duplicate()
	ordered.sort_custom(func(a, b): return int(a.rank) < int(b.rank))
	for p in ordered:
		if _hidden_cat(p.cat) or p.rank > max_rank:
			continue
		var s := w2s(p.x, p.z)
		if not view.has_point(s):
			continue
		if acts_on and _under_act(s):
			continue     # the activity's node stands for the place (its own name was drawn over the node)
		var merged := false
		for bl in blips:
			if (bl.s as Vector2).distance_to(s) < 22.0:
				bl.n += 1
				merged = true
				break
		if not merged:
			blips.append({ "p": p, "s": s, "n": 1 })
	for bl in blips:
		var p: Dictionary = bl.p
		var s: Vector2 = bl.s
		var col := Color(Data.styles.poi.get(p.cat, {"color": "#5f6368"}).color).lightened(0.15)
		if zoom < 2.2 and not (_picked is Dictionary and _picked.get("id", "") == p.id):
			# far out: a dim dot, the name only for the land's main places (the activities are the map's point)
			_vec.draw_circle(s, 3.5, Color(0, 0, 0, 0.7))
			_vec.draw_circle(s, 2.5, Color(col.r, col.g, col.b, 0.75))
			placed.append(Rect2(s - Vector2(4, 4), Vector2(8, 8)))
			if int(p.rank) <= 1:
				labels.append({"text": String(p.name).to_upper(), "pos": s + Vector2(7, 4), "rank": p.rank, "color": DIM, "size": 10, "left": true})
			continue
		var r := 12.0 if _picked is Dictionary and _picked.get("id", "") == p.id else 10.0
		_vec.draw_circle(s, r + 2.0, Color(0, 0, 0, 0.75))
		_vec.draw_circle(s, r, Color("#0e141a"))
		_vec.draw_arc(s, r, 0, TAU, 24, col, 2.0, true)
		var g: String = GLYPH.get(p.cat, "•")
		var gs := _font.get_string_size(g, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
		_vec.draw_string(_font, s + Vector2(-gs.x / 2.0, 4), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
		if int(bl.n) > 1:
			_vec.draw_circle(s + Vector2(r * 0.8, -r * 0.8), 7.0, col)
			_vec.draw_string(_font, s + Vector2(r * 0.8 - 3.5, -r * 0.8 + 4), str(bl.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#0e141a"))
		placed.append(Rect2(s - Vector2(r, r), Vector2(r, r) * 2))
		labels.append({"text": (p.name if int(bl.n) == 1 else "%s +%d" % [p.name, int(bl.n) - 1]).to_upper(), "pos": s + Vector2(r + 4, 4), "rank": p.rank, "color": INK, "size": 11, "left": true})
	for a in m.areas:
		if a.rank > max_rank:
			continue
		var st: Array = AREA.get(a.kind, ["#3c4043", 12])
		var txt: String = String(a.name).to_upper()
		labels.append({"text": txt, "pos": w2s(a.x, a.z), "rank": a.rank - 0.5, "color": Color(0.5, 0.58, 0.66, 0.75), "size": mini(int(st[1]), 13), "left": false})
	labels.sort_custom(func(x, y): return x.rank < y.rank)
	var ar: Array = _act_rects() if acts_on else []
	for l in labels:
		var sz := _spaced.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size)
		var origin: Vector2 = l.pos if l.left else l.pos - Vector2(sz.x / 2.0, -sz.y / 4.0)
		var rect := Rect2(origin - Vector2(0, sz.y * 0.8), sz).grow(2)
		if not Rect2(Vector2.ZERO, _area.size).encloses(rect):
			continue
		if ar.any(func(q): return q.intersects(rect)):
			continue     # the activities' names come first
		var clash := false
		for q in placed:
			if q.intersects(rect):
				clash = true
				break
		if clash:
			continue
		placed.append(rect)
		var fill: Color = Color.WHITE if sat else l.color
		var outline := Color(0.01, 0.015, 0.025, 0.9)
		_vec.draw_string_outline(_spaced, origin, l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size, 4, outline)
		_vec.draw_string(_spaced, origin, l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size, fill)
	_draw_nav(k)
	# scale bar
	var target := 90.0 / k
	var step := 1.0
	for v in [1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000, 2000]:
		if v <= target:
			step = v
	var y := _area.size.y - STRIP_H - 34.0     # over the legend strip
	_vec.draw_rect(Rect2(10, y - 18, step * k + 16, 24), GLASS)
	_vec.draw_line(Vector2(18, y), Vector2(18 + step * k, y), Color(0.8, 0.85, 0.9), 2.0)
	_vec.draw_string(_font, Vector2(18, y - 4), ("%d km" % int(step / 1000)) if step >= 1000 else ("%d m" % int(step)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.85, 0.9))

## the navigation layer: the route to the waypoint, the waypoint, you
func _draw_nav(k: float) -> void:
	var sz := _area.size
	var w := Waypoint.get_waypoint()
	var here := Waypoint.get_here()
	var has_w := String(w.get("map", "")) == map_id
	var has_h := String(here.get("map", "")) == map_id
	if has_w and has_h:
		var key := "%s,%s,%s,%s" % [w.x, w.z, here.x, here.z]
		if key != _route_key:
			_route_key = key
			_route = Waypoint.route(m, Vector2(float(here.x), float(here.z)), Vector2(float(w.x), float(w.z)))
		if _route.size() >= 2:
			var rp := PackedVector2Array()
			for q in _route:
				rp.append(w2s(q.x, q.y))
			_vec.draw_polyline(rp, Color(0, 0, 0, 0.6), 7.0, true)
			_vec.draw_polyline(rp, WP_COL, 4.0, true)
	if has_w:
		var c := w2s(float(w.x), float(w.z))
		var dia := PackedVector2Array([c + Vector2(0, -13), c + Vector2(10, 0), c + Vector2(0, 13), c + Vector2(-10, 0)])
		_vec.draw_colored_polygon(dia, WP_COL)
		dia.append(dia[0])
		_vec.draw_polyline(dia, Color.WHITE, 2.0, true)
	if has_h:
		var c2 := w2s(float(here.x), float(here.z))
		var yaw := float(here.get("yaw", 0.0))
		var f2 := Vector2(sin(yaw), cos(yaw))
		var s2 := Vector2(f2.y, -f2.x)
		var tri := PackedVector2Array([c2 + f2 * 12.0, c2 - f2 * 8.0 + s2 * 8.0, c2 - f2 * 4.0, c2 - f2 * 8.0 - s2 * 8.0])
		_vec.draw_colored_polygon(tri, Color.WHITE)
		tri.append(tri[0])
		_vec.draw_polyline(tri, Color(0, 0, 0, 0.8), 1.5, true)

# ---------------- input ----------------

func _map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(1.15, ev.position)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.0 / 1.15, ev.position)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			_press(ev.pressed, ev.position)
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_pan(ev.relative)
	elif ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
		_pinch_d = 0.0
		if _touches.size() <= 1:
			_press(ev.pressed, ev.position)
	elif ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var ks := _touches.keys()
			var a: Vector2 = _touches[ks[0]]
			var b: Vector2 = _touches[ks[1]]
			var d := a.distance_to(b)
			if _pinch_d > 0.0:
				zoom_by(d / _pinch_d, (a + b) / 2.0)
			_pinch_d = d
			_moved += 100.0
		else:
			_pan(ev.relative)
	elif ev is InputEventMagnifyGesture:
		zoom_by(ev.factor, ev.position)
	elif ev is InputEventPanGesture:
		_pan(-ev.delta * 8.0)

func _pan(rel: Vector2) -> void:
	_touched = true
	_moved += rel.length()
	var k := _ppm()
	cx -= rel.x / k
	cz -= rel.y / k
	_clamp()
	_redraw()

func _press(down: bool, pos: Vector2) -> void:
	if down:
		_moved = 0.0
		_press_t = Time.get_ticks_msec()
		_pressing = true
		_press_pos = pos
		_hold_fired = false
		if _fly and _fly.is_valid():
			_fly.kill()
		return
	_pressing = false
	if _hold_fired or _moved > 12.0:
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap < 300:
		# GTA: a double-tap drops (or clears) the waypoint there; whatever the first tap opened goes
		_last_tap = 0
		close_panel()
		_picked = null
		_card.visible = false
		toggle_waypoint_at(pos)
		return
	_last_tap = now
	# a tap on the reticle opens what it is on (Destiny's director); anywhere else picks what's under the finger
	if not hovered.is_empty() and pos.distance_to(_area.size * 0.5) < SNAP_R:
		open_hovered()
		return
	_pick(pos)

func _pick(pos: Vector2) -> void:
	# an activity first (the director's nodes), then a place (icons are the touch targets), then the building
	var best: Variant = null
	var bd := 22.0
	if acts_on:
		var ad := 26.0
		for a in _acts:
			var d := w2s(float(a.x), float(a.z)).distance_to(pos)
			if d < ad:
				ad = d
				best = a
		if best != null:
			_picked = null
			_card.visible = false
			show_panel(best)
			return
	if panel:
		close_panel()      # a tap on the map closes the panel first
		return
	var max_rank := 1 if zoom < 1.6 else (2 if zoom < 3.2 else 3)
	for p in m.pois:
		if _hidden_cat(p.cat) or p.rank > max_rank:
			continue
		var d := w2s(p.x, p.z).distance_to(pos)
		if d < bd:
			bd = d
			best = p
	if best == null:
		var w := s2w(pos)
		for b in m.buildings:
			var c := cos(-float(b[4]))
			var s := sin(-float(b[4]))
			var dx := w.x - float(b[0])
			var dz := w.y - float(b[1])
			var lx := dx * c + dz * s
			var lz := -dx * s + dz * c
			if absf(lx) <= b[2] and absf(lz) <= b[3]:
				best = b
				break
	if best == null:
		# open ground: a spot to send the waypoint to
		var w2 := s2w(pos)
		best = { "id": "", "spot": true, "name": "Marked spot", "cat": "", "x": w2.x, "z": w2.y, "blurb": "", "rank": 9 }
	_picked = best
	_show_card()
	_redraw()

func _show_card() -> void:
	for ch in _card.get_children():
		ch.queue_free()
	if _picked == null:
		_card.visible = false
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_card.add_child(v)
	var act: bool = _picked is Dictionary and _picked.has("act")
	if act:
		_act_card(v)
	elif _picked is Dictionary and bool(_picked.get("spot", false)):
		var mt := Data.label("MARKED SPOT", 18, INK)
		mt.add_theme_font_override("font", _spaced)
		v.add_child(mt)
		v.add_child(Data.label("%s · %d, %d" % [m.name, int(_picked.x), int(_picked.z)], 12, Data.MUTED))
	elif _picked is Dictionary:
		var p: Dictionary = _picked
		var style: Dictionary = Data.styles.poi.get(p.cat, {"color": "#9dbed2", "label": p.cat})
		var pt := Data.label(String(p.name).to_upper(), 18, INK)
		pt.add_theme_font_override("font", _spaced)
		v.add_child(pt)
		v.add_child(Data.label("%s · %s" % [style.label, m.name], 12, Color(style.color).lightened(0.35)))
		if p.blurb != "":
			var bl := Data.label(p.blurb, 12, Data.MUTED)
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bl.custom_minimum_size.x = maxf(200.0, _area.size.x - 48.0)
			v.add_child(bl)
	else:
		var b: Array = _picked
		var us: Dictionary = Data.styles.use.get(b[5], {"label": "Building"})
		var kind: String = String(us.label).trim_suffix("s")
		v.add_child(Data.label(b[7] if b[7] != "" else kind, 18))
		v.add_child(Data.label("%s · %d × %d m" % [kind, int(b[2] * 2), int(b[3] * 2)], 12, Data.MUTED))
	var row := HFlowContainer.new()     # wraps on an upright phone (LAUNCH, SET WAYPOINT, ZOOM HERE, CLOSE)
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	row.custom_minimum_size.x = maxf(200.0, _area.size.x - 48.0)
	var at := Vector2(_picked.x, _picked.z) if _picked is Dictionary else Vector2(_picked[0], _picked[1])
	var wname: String = String(_picked.name) if _picked is Dictionary and not bool(_picked.get("spot", false)) else (String(_picked[7]) if _picked is Array and String(_picked[7]) != "" else "")
	if act:
		var go_txt := ""
		match String(_picked.act):
			"landing": go_txt = "▼ FAST TRAVEL" if bool(_picked.get("safe", false)) else "▼ TRAVEL IN FROM THE BORDER"
			"patrol": go_txt = "LAUNCH PATROL"
			"strike": go_txt = "LAUNCH STRIKE"
			"story": go_txt = "LAUNCH"
			"side": go_txt = "LAUNCH"
			"dungeon": go_txt = "LAUNCH DUNGEON"
			"lost": go_txt = "LAUNCH LOST SECTOR"
		if go_txt != "" and not in_game:
			var gb := _btn(go_txt)
			gb.add_theme_color_override("font_color", (ACT_KINDS[String(_picked.act)].color as Color).lightened(0.2))
			var pa: Dictionary = _picked
			gb.pressed.connect(func(): (launch.emit(String(pa.action), String(pa.arg)) if String(pa.act) == "landing" else open_launch(pa)))
			row.add_child(gb)
	var w := Waypoint.get_waypoint()
	var here_w: bool = String(w.get("map", "")) == map_id and Vector2(float(w.x), float(w.z)).distance_to(at) < 1.0
	var wb := _btn("◆ CLEAR WAYPOINT" if here_w else "◆ SET WAYPOINT")
	wb.add_theme_color_override("font_color", WP_COL.lightened(0.3))
	wb.pressed.connect(func():
		if here_w:
			Waypoint.clear_waypoint()
		else:
			Waypoint.set_waypoint(map_id, at.x, at.y, wname)
		_route_key = ""
		_sub_line()
		_show_card()
		_redraw())
	row.add_child(wb)
	var zh := _btn("ZOOM HERE")
	zh.pressed.connect(func(): cx = at.x; cz = at.y; zoom = maxf(zoom, 4.0); _clamp(); _redraw())
	row.add_child(zh)
	if not in_game and not act:
		var v3 := _btn("3D")
		v3.pressed.connect(func(): open_3d.emit(map_id, at, false))
		row.add_child(v3)
		var sv := _btn("STREET VIEW")
		sv.pressed.connect(func(): open_3d.emit(map_id, at, true))
		row.add_child(sv)
	var cl := _btn("CLOSE")
	cl.pressed.connect(func(): _picked = null; _show_card(); _redraw())
	row.add_child(cl)
	v.add_child(row)
	_card.visible = true
	_place_card()
	_place_card.call_deferred()     # again once the wrapped lines and the button rows have their size

func _place_card() -> void:
	if not _card.visible:
		return
	_card.reset_size()
	_card.size.x = _area.size.x - 16
	_card.position = Vector2(8, _area.size.y - _card.size.y - STRIP_H - 22.0)     # over the legend strip

# ---------------- the director layer (activities) ----------------

## a land's activities on its map: [{act, name, x, z, action, arg, power, desc}] — landing zones (its airport and port),
## PATROL, the strikes that run there, the story's way in, the live public event. Map coordinates.
static func activities(id: String, md: Dictionary) -> Array:
	var out: Array = []
	if md.is_empty():
		return out
	var pois: Array = md.get("pois", [])
	var b: Dictionary = md.bounds
	var centre := Vector2(float(b.x0) + float(b.span) * 0.5, float(b.z0) + float(b.span) * 0.5)
	var used := {}
	# landing zones = the safe zones you have found here (owner, Dec 1; scripts/world/safe_zones.gd): FAST TRAVEL lands
	# you there. With none found, one way in: on foot from the border, to find one. Every safe zone's place is kept out
	# of the strikes' picks whether found or not, so they sit in the same place whatever you have found.
	var prof := preload("res://scripts/gear/gear_store.gd").profile_load()
	var zone_ids := SafeZones.zones(id).map(func(z): return String(z.id))
	for p in pois:
		if zone_ids.has(String(p.get("id", ""))):
			used[_key(p)] = true
	for z in SafeZones.found_in(prof, id):
		out.append({ "act": "landing", "name": String(z.name), "x": float(z.x), "z": float(z.z), "action": "travel",
			"arg": "%s|%s" % [id, String(z.id)], "power": 0, "safe": true,
			"desc": "A safe zone you have found: fast travel lands you here. No one can hurt you inside it." })
	if not out.any(func(a): return a.act == "landing"):
		var bc := centre + Vector2(float(b.span) * 0.42, 0.0)
		out.append({ "act": "landing", "name": "BORDER · " + String(md.get("name", id)).to_upper(), "x": bc.x, "z": bc.y,
			"action": "travel", "arg": "%s|" % id, "power": 0, "safe": false,
			"desc": "No safe zone found here yet: travel in on foot from the border and walk to an amber light to unlock fast travel." })
	# the patrol: on the best open place nearest the middle
	var pick := _nearest_poi(pois, centre, used, ["park", "village", "landmark", "falls", "lake", "camp", "ruins", "store", "mall", "university"])
	var pp := Vector2(float(pick.x), float(pick.z)) if not pick.is_empty() else centre
	if not pick.is_empty():
		used[_key(pick)] = true
	out.append({ "act": "patrol", "name": "PATROL · " + String(md.get("name", id)).to_upper(), "x": pp.x, "z": pp.y, "action": "patrol", "arg": id,
		"power": 0, "desc": "Free roam on foot: squads on the land, world events every few minutes, Unique Scenarios on their own conditions." })
	# the strikes that run here, each at its own place (the same every time: picked by its id)
	for sid in Strike.STRIKES:
		var sd: Dictionary = Strike.STRIKES[sid]
		if String(sd.land) != id:
			continue
		var inner := Rect2(float(b.x0), float(b.z0), float(b.span), float(b.span)).grow(-float(b.span) * 0.1)     # not on the map's edge
		var cands: Array = pois.filter(func(p): return String(p.cat) in STRIKE_CATS and int(p.rank) <= 2 and not used.has(_key(p)) and inner.has_point(Vector2(float(p.x), float(p.z))))
		if cands.is_empty():
			cands = pois.filter(func(p): return not used.has(_key(p)) and not String(p.cat) in LANDING_CATS)
		var sp := centre + Vector2(float(b.span) * 0.2, float(b.span) * 0.15)
		if not cands.is_empty():
			var c: Dictionary = cands[absi(String(sid).hash()) % cands.size()]
			sp = Vector2(float(c.x), float(c.z))
			used[_key(c)] = true
		out.append({ "act": "strike", "name": String(sd.name), "x": sp.x, "z": sp.y, "action": "strike", "arg": sid,
			"power": int(sd.power), "desc": String(sd.brief) })
	# the story's way in (Fracture Descent's lands)
	if STORY_LANDS.has(id):
		var st := _nearest_poi(pois, centre, used, ["wreck", "hazard", "ruins", "landmark", "casino", "nightclub"])
		var stp := Vector2(float(st.x), float(st.z)) if not st.is_empty() else centre - Vector2(float(b.span) * 0.2, 0)
		out.append({ "act": "story", "name": "FRACTURE DESCENT · " + String(STORY_LANDS[id]), "x": stp.x, "z": stp.y, "action": "descent", "arg": "",
			"power": 0, "desc": "The story's road out of Nexus: the forest relays, the swamps, the Neon core and the Lockdown Warden." })
	# the missions that begin here (mission/world_jobs.gd, Dec 30): the story's next one and the side missions open now,
	# each where its giver stands
	for j in load("res://scripts/mission/world_jobs.gd").jobs(id):
		var jm: Vector2 = j.map
		var gv := String(j.giver).capitalize()
		if String(j.kind) == "story":
			out.append({ "act": "story", "name": String(j.title), "x": jm.x, "z": jm.y, "action": "story", "arg": String(j.id), "power": int(j.power), "rewards": "XP  ·  Nex  ·  a Legendary Cipher  ·  the story goes on",
				"desc": ("The main story goes on here. %s is waiting." % gv) if gv != "" else "The main story goes on here." })
		else:
			out.append({ "act": "side", "name": String(j.title), "x": jm.x, "z": jm.y, "action": "side_one", "arg": String(j.id), "power": int(j.power), "rewards": String(j.rewards),
				"desc": ("%s has a job for you. Find them here, or launch it from the map." % gv) if gv != "" else "A job waits here." })
	# the land's dungeon, once its way in has been found out here (dungeon_entrances.gd, owner Dec 2)
	var DE := load("res://scripts/dungeon/dungeon_entrances.gd")
	if DE.LANDS.has(id) and DE.is_found(String(DE.LANDS[id].id)):
		var taken: Array = out.map(func(a): return Vector2(float(a.x), float(a.z)))
		var dp: Vector2 = DE.map_spot(id, md, taken)
		var dd: Dictionary = load("res://scripts/dungeon/dungeon_view.gd").dungeon(String(DE.LANDS[id].id))
		out.append({ "act": "dungeon", "name": String(dd.get("name", "Dungeon")).to_upper(), "x": dp.x, "z": dp.y, "action": "dungeon",
			"arg": String(DE.LANDS[id].id), "power": 0, "desc": String(dd.get("blurb", "A dungeon. Its way in stands here, sealed."))})
	# the land's lost sector, once its hatch has been found (dungeon/lost_sectors.gd): where it was found
	var LS := load("res://scripts/dungeon/lost_sectors.gd")
	var lfound: Dictionary = Gear.profile_load().get("dungeons_found", {})
	var lid: String = LS.sector_id(id)
	if LS.LANDS.has(id) and lfound.has(lid):
		var ld: Dictionary = LS.dungeon(lid)
		out.append({ "act": "lost", "name": String(ld.name).to_upper(), "x": float(lfound[lid].x), "z": float(lfound[lid].z), "action": "dungeon",
			"arg": lid, "power": 0, "desc": "A lost sector: two rooms and a keeper, for one operator. The keeper can drop a relic — the first clear each day always does." })
	# the land's cave, once its mouth has been found out here (explore/cave_mouths.gd): where it was found
	var cspots: Dictionary = Gear.profile_load().get("cave_spots", {})
	for cid in cspots:
		var cs: Array = cspots[cid]
		if String(cs[0]) == id:
			var CV := load("res://scripts/explore/caves.gd")
			var pr: Dictionary = CV.progress(Gear.profile_load(), String(cid))
			out.append({ "act": "cave", "name": String(CV.site(String(cid)).name), "x": float(cs[1]), "z": float(cs[2]), "action": "", "arg": String(cid),
				"power": 0, "desc": "%s %d of %d secrets found; %d of %d chambers open." % [String(CV.site(String(cid)).line), int(pr.taken), int(pr.secrets), int(pr.chambers_open), int(pr.chambers)] })
	# Thalassia's places of entertainment: sites of their own inside the dome, not map places
	if id == "thalassia":
		var dome := Vector2.ZERO
		for r in md.get("rings", []):
			if r.size() > 3 and r[3] == "dome":
				dome = Vector2(float(r[0]), float(r[1]))
		if dome != Vector2.ZERO:
			var sites: Dictionary = load("res://scripts/thalassia_venues.gd").sites(dome)
			for k in VENUE_NAMES:
				var sp: Vector2 = sites[k]
				out.append({ "act": "place", "name": String(VENUE_NAMES[k][0]), "x": sp.x, "z": sp.y, "action": "", "arg": "", "power": 0, "desc": String(VENUE_NAMES[k][1]) })
	# the live public event, while a patrol runs one here
	var ev := Waypoint.get_event()
	if String(ev.get("map", "")) == id:
		out.append({ "act": "event", "name": String(ev.name), "x": float(ev.x), "z": float(ev.z), "action": "", "arg": "", "power": 0,
			"desc": "World event %s. Go there and hold the zone or take the target down; do its extra thing for OVERDRIVE." % ("under way" if String(ev.get("state", "")) == "running" else "starting soon") })
	return out

static func _key(p: Dictionary) -> String:
	return String(p.get("id", p.get("name", "")))

static func _nearest_poi(pois: Array, to: Vector2, used: Dictionary, cats: Array) -> Dictionary:
	var best := {}
	var bd := INF
	for p in pois:
		if used.has(_key(p)) or not String(p.cat) in cats or int(p.rank) > 2:
			continue
		var d := Vector2(float(p.x), float(p.z)).distance_to(to) + float(cats.find(String(p.cat))) * 20.0
		if d < bd:
			bd = d
			best = p
	return best

## the activities as Destiny's director nodes: a dark hexagon, the kind's ring and glyph, the name under it; a live event
## pulses
func _draw_acts() -> void:
	if m.is_empty():
		return
	if not acts_on:
		_draw_reticle()
		_draw_flash()
		return
	var t := Time.get_ticks_msec() / 1000.0
	var ev := Waypoint.get_event()
	if String(ev.get("map", "")) == map_id and not _acts.any(func(a): return a.act == "event"):
		_acts = activities(map_id, m)        # an event announced since the map opened
	var live := false
	for a in _acts:
		var s := w2s(float(a.x), float(a.z))
		if not Rect2(Vector2.ZERO, _area.size).grow(30).has_point(s):
			continue
		var kd: Dictionary = ACT_KINDS[String(a.act)]
		var col: Color = kd.color
		var r := 12.0
		if String(a.act) == "event":
			live = true
			var pulse := fmod(t, 1.4) / 1.4
			_actv.draw_arc(s, r + 4.0 + pulse * 16.0, 0, TAU, 32, Color(col.r, col.g, col.b, 0.8 * (1.0 - pulse)), 2.0, true)
		var sel: bool = panel != null and panel.get_meta("act", {}) == a
		var dq := func(rr: float) -> PackedVector2Array:
			return PackedVector2Array([s + Vector2(0, -rr), s + Vector2(rr, 0), s + Vector2(0, rr), s + Vector2(-rr, 0)])
		_actv.draw_colored_polygon(dq.call(r + 5.0), Color(0, 0, 0, 0.6))
		_actv.draw_colored_polygon(dq.call(r + 2.0), Color(0.02, 0.03, 0.045, 0.95))
		var ring: PackedVector2Array = dq.call(r + 2.0)
		ring.append(ring[0])
		_actv.draw_polyline(ring, col, 2.0, true)
		var core: PackedVector2Array = dq.call(r * 0.55)
		_actv.draw_colored_polygon(core, Color(col.r, col.g, col.b, 0.22))
		var g: String = kd.glyph
		var gs := _font.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		_actv.draw_string(_font, s + Vector2(-gs.x / 2.0, 5), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.2))
		if sel:
			# picked: Destiny's corner brackets round it
			var q := r + 10.0
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var cpt := s + Vector2(sx, sy) * q
					_actv.draw_line(cpt, cpt - Vector2(sx * 7.0, 0), Color.WHITE, 2.0)
					_actv.draw_line(cpt, cpt - Vector2(0, sy * 7.0), Color.WHITE, 2.0)
		var nm := String(a.name).to_upper()
		var ns := _spaced.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		var np := s + Vector2(-ns.x / 2.0, r + 20.0)
		np.x = clampf(np.x, 6.0, _actv.size.x - ns.x - 6.0)     # never off the map's edge
		_actv.draw_string_outline(_spaced, np, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 5, Color(0.01, 0.015, 0.025, 0.95))
		_actv.draw_string(_spaced, np, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK if sel else col.lightened(0.3))
	_live = live
	_draw_reticle()
	_draw_flash()

func _process(dt: float) -> void:
	_tick(dt)
	if _live and _actv:
		_actv.queue_redraw()     # the live event's pulse

## an activity's card: its kind, its name, what it is, the power it asks for
func _act_card(v: VBoxContainer) -> void:
	var a: Dictionary = _picked
	var kd: Dictionary = ACT_KINDS[String(a.act)]
	v.add_child(Data.label(String(kd.label), 11, kd.color))
	v.add_child(Data.label(String(a.name), 18))
	var d := Data.label(String(a.desc), 12, Data.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = maxf(200.0, _area.size.x - 48.0)     # a wrapped line needs a width, or the card fills the map
	v.add_child(d)
	if int(a.power) > 0:
		v.add_child(Data.label("RECOMMENDED POWER  ◆ %d" % int(a.power), 12, Data.GOLD))


# ---------------- the Director's look ----------------

func _glass_box(border_w := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = GLASS
	b.border_color = Color(1, 1, 1, 0.16)
	b.set_border_width_all(border_w)
	b.set_content_margin_all(12)
	return b

## a flat text button in spaced capitals (the header)
func _flat(t: String, sz := 12) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", sz)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", GOLD)
	var u := StyleBoxFlat.new()
	u.bg_color = Color(0, 0, 0, 0)
	u.border_color = Color(1, 1, 1, 0.8)
	u.border_width_bottom = 2
	u.set_content_margin_all(8)
	b.add_theme_stylebox_override("hover", u)
	var n := StyleBoxEmpty.new()
	n.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("pressed", u)
	return b

## a boxed button in the Director's style: dark glass, a thin edge, spaced capitals (`col` tints a primary one)
func _btn(t: String, col := Color(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 12)
	var tint := col.a > 0.0
	b.add_theme_color_override("font_color", col.lightened(0.25) if tint else INK)
	for st in [["normal", 0.0], ["hover", 1.0], ["pressed", 1.0], ["focus", 0.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.r, col.g, col.b, 0.18 + 0.12 * float(st[1])) if tint else Color(1, 1, 1, 0.04 + 0.08 * float(st[1]))
		sb.border_color = Color(col.r, col.g, col.b, 0.85) if tint else Color(1, 1, 1, 0.18 + 0.6 * float(st[1]))
		sb.set_border_width_all(1)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(String(st[0]), sb)
	return b

func _lbl(t: String, sz: int, c: Color, spaced := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	if spaced:
		l.add_theme_font_override("font", _spaced)
	return l

## Destiny's LAUNCH panel for an activity: sideways it stands down the right of the map, upright it rises over the
## bottom of it; the map stays live round it (a tap on the map closes it)
## LAUNCH on a mission's node: Destiny's full launch card (front/launch_card.gd), the land's map round the place as its
## art; its LAUNCH travels, then `launch` goes out as before
const LaunchCard := preload("res://scripts/front/launch_card.gd")
const REWARDS := { "patrol": "XP  ·  Nex  ·  Ciphers", "strike": "Legendary Ciphers  ·  Relic chance  ·  the job's chest",
	"dungeon": "Relic chance  ·  the dungeon's own gear", "lost": "Relic chance (first clear each day: a relic)  ·  gear", "cave": "Materials  ·  Ciphers" }
var launch_card: Control

func open_launch(a: Dictionary) -> void:
	if is_instance_valid(launch_card):
		launch_card.queue_free()
	var kd: Dictionary = ACT_KINDS.get(String(a.act), ACT_KINDS["story"])
	var b: Dictionary = m.get("bounds", {})
	var uv := Rect2(0, 0, 1, 1)
	if not b.is_empty():
		var span := float(b.span)
		var u := (float(a.x) - float(b.x0)) / span
		var v := (float(a.z) - float(b.z0)) / span
		var half := clampf(360.0 / span, 0.04, 0.5)
		uv = Rect2(u - half, v - half * 0.62, half * 2.0, half * 1.24)
	var mine := 0
	var mods: Array = []
	if String(a.act) in ["patrol", "strike", "story"]:
		var Director = load("res://scripts/front/director.gd")
		var Ops = load("res://scripts/mission/ops.gd")
		for k in Director.today_modifiers():
			mods.append([String(Ops.MODIFIERS[k].name), String(Ops.MODIFIERS[k].say)])
	if int(a.get("power", 0)) > 0:
		var gear := Gear.load_save()
		var prof := Gear.profile_load()
		mine = int(Gear.operator_power(gear, int(prof.get("level", Progression.level_for(int(prof.get("xp", 0)))))))
	var info := { "kind": String(kd.label), "glyph": String(kd.glyph), "col": kd.color, "land": String(m.get("name", map_id)),
		"sub": String(a.get("place", "")), "tex": _map_tex, "uv": uv, "power": int(a.get("power", 0)), "mine": mine, "mods": mods,
		"rewards": String(a.get("rewards", REWARDS.get(String(a.act), ""))) }
	var pa := a
	launch_card = LaunchCard.open(self, a, info, func(): launch.emit(String(pa.action), String(pa.arg)))

func show_panel(a: Dictionary) -> void:
	if panel:
		panel.queue_free()
	var kd: Dictionary = ACT_KINDS[String(a.act)]
	var col: Color = kd.color
	var vw := size if size.x > 0.0 else get_viewport_rect().size
	var upright := vw.x < 760.0
	var p := PanelContainer.new()
	var sb := _glass_box(0)
	sb.bg_color = Color(0.01, 0.014, 0.024, 0.96)
	sb.border_color = Color(col.r, col.g, col.b, 0.9)
	if upright:
		sb.border_width_top = 3
	else:
		sb.border_width_left = 3
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	p.set_meta("act", a)
	var w := vw.x if upright else minf(520.0, vw.x * 0.36)
	p.custom_minimum_size = Vector2(w, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = w - 44.0
	p.add_child(box)
	_panel_box = box
	# the kind, and the close
	var top := HBoxContainer.new()
	var kl := _lbl(String(kd.label), 11, col)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(kl)
	var x := _flat("✕", 16)
	x.pressed.connect(close_panel)
	top.add_child(x)
	box.add_child(top)
	var tl := _lbl(String(a.name).to_upper(), 26 if not upright else 22, INK)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size.x = w - 44.0
	box.add_child(tl)
	box.add_child(_lbl(String(m.get("name", map_id)).to_upper() + ("  ·  " + String(m.get("sub", "")).to_upper() if String(m.get("sub", "")) != "" else ""), 10, DIM))
	# the art strip: the kind's colour, slanted bands and its glyph, Destiny's key-art band
	var art := Control.new()
	art.custom_minimum_size = Vector2(w - 44.0, 96 if upright else 132)
	art.draw.connect(func():
		var sz := art.size
		art.draw_rect(Rect2(Vector2.ZERO, sz), Color(col.r * 0.16, col.g * 0.16, col.b * 0.2, 1.0))
		for i in 14:
			var x0 := -sz.y + i * 46.0
			art.draw_colored_polygon(PackedVector2Array([Vector2(x0, sz.y), Vector2(x0 + 18.0, sz.y), Vector2(x0 + 18.0 + sz.y, 0), Vector2(x0 + sz.y, 0)]),
				Color(col.r, col.g, col.b, 0.05 + 0.04 * float(i % 3)))
		art.draw_rect(Rect2(0, sz.y - 3, sz.x, 3), Color(col.r, col.g, col.b, 0.8))
		var gl := String(kd.glyph)
		var gsz := 64 if sz.y > 110 else 48
		var gw := _font.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, gsz).x
		art.draw_string(_font, Vector2(sz.x - gw - 26.0, sz.y * 0.5 + gsz * 0.36), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, gsz, Color(col.r, col.g, col.b, 0.55))
		art.draw_string(_spaced, Vector2(18, sz.y - 18), String(kd.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7)))
	box.add_child(art)
	var d := _lbl(String(a.desc), 14, Color(0.85, 0.87, 0.9), false)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = w - 44.0
	box.add_child(d)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.18)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	var act := String(a.act)
	if int(a.power) > 0:
		var gear := Gear.load_save()
		var prof := Gear.profile_load()
		var mine := int(Gear.operator_power(gear, int(prof.get("level", Progression.level_for(int(prof.get("xp", 0)))))))
		var pl := _lbl("RECOMMENDED  ◆ %d        YOUR POWER  ◆ %d" % [int(a.power), mine], 12, GOLD if mine >= int(a.power) else Color(1.0, 0.5, 0.4))
		box.add_child(pl)
	if act in ["patrol", "strike", "story"]:
		var Director = load("res://scripts/front/director.gd")
		var Ops = load("res://scripts/mission/ops.gd")
		var mods: Array = Director.today_modifiers()
		var ml := _lbl("MODIFIERS  ·  " + "  ·  ".join(mods.map(func(k): return String(Ops.MODIFIERS[k].name).to_upper())), 11, DIM)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.custom_minimum_size.x = w - 44.0
		box.add_child(ml)
		box.add_child(_lbl("REWARDS  ·  LEGENDARY CIPHERS  ·  RELIC CHANCE", 11, Color(0.72, 0.5, 1.0)))
	# the one big button, then the waypoint and ZOOM HERE as flat ones
	var here := Vector2(float(a.x), float(a.z))
	var w0 := Waypoint.get_waypoint()
	var wp_here: bool = String(w0.get("map", "")) == map_id and Vector2(float(w0.get("x", 0)), float(w0.get("z", 0))).distance_to(here) < 1.0
	var go_txt := ""
	if not in_game:
		match act:
			"landing": go_txt = "FAST TRAVEL" if bool(a.get("safe", false)) else "TRAVEL IN FROM THE BORDER"
			"patrol", "strike", "story", "side": go_txt = "LAUNCH"
	var wp_btn := _btn("◆ CLEAR WAYPOINT" if wp_here else "◆ SET WAYPOINT", WP_COL if go_txt == "" else Color(0, 0, 0, 0))
	wp_btn.pressed.connect(func():
		if wp_here:
			Waypoint.clear_waypoint()
		else:
			Waypoint.set_waypoint(map_id, here.x, here.y, String(a.name))
		_route_key = ""
		_sub_line()
		_redraw()
		show_panel(a))
	if go_txt != "":
		var go := _btn(go_txt, col)
		go.custom_minimum_size = Vector2(0, 58)
		go.add_theme_font_size_override("font_size", 20)
		go.pressed.connect(func(): (launch.emit(String(a.action), String(a.arg)) if act == "landing" else open_launch(a)))
		box.add_child(go)
	else:
		wp_btn.custom_minimum_size = Vector2(0, 54)
		wp_btn.add_theme_font_size_override("font_size", 16)
		box.add_child(wp_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if go_txt != "":
		wp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(wp_btn)
	var zh := _btn("ZOOM HERE")
	zh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zh.pressed.connect(func(): cx = here.x; cz = here.y; zoom = maxf(zoom, 4.0); _clamp(); _redraw())
	row.add_child(zh)
	box.add_child(row)
	add_child(p)
	panel = p
	_place_panel()
	_place_panel.call_deferred()
	# slide in
	var to := p.position
	p.position += Vector2(0, 60) if upright else Vector2(60, 0)
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "position", to, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	_redraw()

func _place_panel() -> void:
	if panel == null or not is_instance_valid(panel):
		return
	var vw := size if size.x > 0.0 else get_viewport_rect().size
	panel.reset_size()
	var top := _area.global_position.y - global_position.y if _area else 60.0
	if vw.x < 760.0:
		panel.size.x = vw.x
		panel.position = Vector2(0, vw.y - panel.size.y)
	else:
		panel.size.y = vw.y - top
		panel.position = Vector2(vw.x - panel.size.x, top)

func close_panel() -> void:
	if panel and is_instance_valid(panel):
		panel.queue_free()
	panel = null
	_redraw()

## a screen point under an activity's node (its place's own dot and name are left off)
func _under_act(sp: Vector2) -> bool:
	for a in _acts:
		if w2s(float(a.x), float(a.z)).distance_to(sp) < 26.0:
			return true
	return false

## the activities' nodes and names on the screen (the map's own labels keep off them)
func _act_rects() -> Array:
	var out: Array = []
	for a in _acts:
		var sp := w2s(float(a.x), float(a.z))
		var nw := _spaced.get_string_size(String(a.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		out.append(Rect2(sp - Vector2(16, 16), Vector2(32, 32)))
		out.append(Rect2(sp + Vector2(-nw * 0.5 - 4.0, 20.0), Vector2(nw + 8.0, 16.0)))
	return out


# ---------------- the reticle, the waypoint (Destiny + GTA) ----------------

## what the reticle is on: the nearest activity, else the nearest place shown, within SNAP_R of the middle
func _hover_scan() -> Dictionary:
	if m.is_empty() or _area == null:
		return {}
	var c := _area.size * 0.5
	var best := {}
	var bd := SNAP_R
	if acts_on:
		for a in _acts:
			var d := w2s(float(a.x), float(a.z)).distance_to(c)
			if d < bd:
				bd = d
				var kd: Dictionary = ACT_KINDS[String(a.act)]
				best = { "kind": "act", "item": a, "name": String(a.name), "label": String(kd.label), "color": kd.color, "at": Vector2(float(a.x), float(a.z)) }
	if best.is_empty():
		var max_rank := 1 if zoom < 1.6 else (2 if zoom < 3.2 else 3)
		for p in m.pois:
			if _hidden_cat(p.cat) or int(p.rank) > max_rank:
				continue
			var d := w2s(float(p.x), float(p.z)).distance_to(c)
			if d < bd:
				bd = d
				var st: Dictionary = Data.styles.poi.get(String(p.cat), {"color": "#9dbed2", "label": String(p.cat)})
				best = { "kind": "poi", "item": p, "name": String(p.name), "label": String(st.get("label", p.cat)).to_upper(), "color": Color(st.color).lightened(0.2), "at": Vector2(float(p.x), float(p.z)) }
	return best

## Enter / a tap on the reticle: an activity's LAUNCH panel, a place's card
func open_hovered() -> void:
	if hovered.is_empty():
		return
	if String(hovered.kind) == "act":
		show_panel(hovered.item)
	else:
		close_panel()
		_picked = hovered.item
		_show_card()
		_redraw()

## GTA's waypoint at a screen point: on the activity or place there (by name), else the spot; on the waypoint, cleared
func toggle_waypoint_at(pos: Vector2) -> void:
	if m.is_empty() or _ppm() <= 0.0:
		return
	var w := Waypoint.get_waypoint()
	if String(w.get("map", "")) == map_id and w2s(float(w.x), float(w.z)).distance_to(pos) < SNAP_R:
		Waypoint.clear_waypoint()
		_say("◆ WAYPOINT CLEARED")
	else:
		var at := s2w(pos)
		var nm := ""
		var bd := SNAP_R
		for a in (_acts if acts_on else []):
			var d := w2s(float(a.x), float(a.z)).distance_to(pos)
			if d < bd:
				bd = d
				at = Vector2(float(a.x), float(a.z))
				nm = String(a.name)
		if nm == "":
			for p in m.pois:
				if _hidden_cat(p.cat):
					continue
				var d := w2s(float(p.x), float(p.z)).distance_to(pos)
				if d < bd:
					bd = d
					at = Vector2(float(p.x), float(p.z))
					nm = String(p.name)
		Waypoint.set_waypoint(map_id, at.x, at.y, nm)
		var here := Waypoint.get_here()
		var far := ""
		if String(here.get("map", "")) == map_id:
			far = "  ·  " + _km(Vector2(float(here.x), float(here.z)).distance_to(at))
		_say("◆ WAYPOINT SET" + ("  ·  " + nm.to_upper() if nm != "" else "") + far)
	_route_key = ""
	_sub_line()
	if panel:
		show_panel(panel.get_meta("act"))     # its waypoint button follows
	_redraw()

func _say(t: String) -> void:
	_flash = t
	_flash_t = 2.2

## keys and a pad (the map is the screen while it is open): WASD / arrows / left stick pan, Q / E or the triggers zoom,
## Enter / A opens what the reticle is on, Space / X drops the waypoint there, M / Esc / B close
func _unhandled_input(ev: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := ev as InputEventKey
	var jb := ev as InputEventJoypadButton
	if (k and k.pressed and not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER]) or (jb and jb.pressed and jb.button_index == JOY_BUTTON_A):
		open_hovered()
	elif (k and k.pressed and not k.echo and k.keycode == KEY_SPACE) or (jb and jb.pressed and jb.button_index == JOY_BUTTON_X):
		toggle_waypoint_at(_area.size * 0.5)
	elif (k and k.pressed and not k.echo and k.keycode in [KEY_M, KEY_ESCAPE]) or (jb and jb.pressed and jb.button_index == JOY_BUTTON_B):
		if panel:
			close_panel()
		else:
			closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()

func _steer(dt: float) -> void:
	var v := Vector2.ZERO
	v.x = (1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0)
	v.y = (1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0)
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if pad.length() > 0.2:
		v += pad
	var z := (1.0 if Input.is_key_pressed(KEY_E) else 0.0) - (1.0 if Input.is_key_pressed(KEY_Q) else 0.0) + Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if v.length() > 0.05 and m.size() > 0:
		if _fly and _fly.is_valid():
			_fly.kill()
		_touched = true
		var k := _ppm()
		cx += v.x * 520.0 * dt / k
		cz += v.y * 520.0 * dt / k
		_clamp()
		_redraw()
	if absf(z) > 0.1:
		zoom_by(1.0 + z * 1.6 * dt)

## each frame: the hold (GTA's waypoint), the keys, the reticle's snap and what it's on, the waypoint line
func _tick(dt: float) -> void:
	if m.is_empty() or _area == null:
		return
	if _fly and _fly.is_valid() and _fly.is_running():
		_redraw()
	if _pressing and not _hold_fired and _moved < 12.0 and _touches.size() <= 1 and Time.get_ticks_msec() - _press_t >= HOLD_MS:
		_hold_fired = true
		toggle_waypoint_at(_press_pos)
	if not _pressing:
		_steer(dt)
	var h := _hover_scan()
	if not h.is_empty() and not _pressing and _touches.is_empty() and not (_fly and _fly.is_valid()):
		# the snap: the map eases the node under the reticle (Destiny's sticky cursor)
		var sp := w2s(float(h.at.x), float(h.at.y))
		var off := sp - _area.size * 0.5
		if off.length() > 0.6:
			var k := _ppm()
			var f := minf(1.0, dt * 12.0)
			cx += off.x * f / k
			cz += off.y * f / k
			_redraw()
	if h.get("item") != hovered.get("item"):
		hovered = h
		_actv.queue_redraw()
	if _flash_t > 0.0:
		_flash_t -= dt
		_actv.queue_redraw()

## the reticle (GTA's cursor, Destiny's) and what it is on, drawn over the map
func _draw_reticle() -> void:
	if m.is_empty():
		return
	var c := _actv.size * 0.5
	var on := not hovered.is_empty()
	var col: Color = hovered.get("color", Color(1, 1, 1)) if on else Color(1, 1, 1, 0.85)
	var r := 22.0 if on else 16.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p := c + Vector2(sx, sy) * r
			_actv.draw_line(p, p - Vector2(sx * 8.0, 0), Color(0, 0, 0, 0.6), 4.0)
			_actv.draw_line(p, p - Vector2(0, sy * 8.0), Color(0, 0, 0, 0.6), 4.0)
			_actv.draw_line(p, p - Vector2(sx * 8.0, 0), col, 2.0)
			_actv.draw_line(p, p - Vector2(0, sy * 8.0), col, 2.0)
	if not on:
		_actv.draw_circle(c, 2.5, Color(1, 1, 1, 0.9))
		return
	# the tooltip: what it is, its name, how far, what a tap does
	var here := Waypoint.get_here()
	var far := ""
	if String(here.get("map", "")) == map_id:
		far = _km(Vector2(float(here.x), float(here.z)).distance_to(hovered.at))
	var l1 := String(hovered.label)
	var l2 := String(hovered.name).to_upper()
	var l3 := ("TAP · OPEN" if String(hovered.kind) == "act" else "TAP · INFO") + "    HOLD · WAYPOINT"
	var wdt := maxf(_spaced.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, _spaced.get_string_size(l3, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x) + 28.0
	if far != "":
		wdt += 50.0
	var box := Rect2(c + Vector2(r + 14.0, -30.0), Vector2(wdt, 62.0))
	if box.end.x > _actv.size.x - 64.0:         # the +/− zoom buttons stand in the right-hand 56 px: keep the card clear of them
		box.position.x = c.x - r - 14.0 - wdt     # on the other side near the right edge
	if box.position.x < 8.0:
		# no room either side (an upright phone): above the reticle, centred
		box.position = Vector2(clampf(c.x - wdt * 0.5, 8.0, _actv.size.x - wdt - 8.0), c.y - r - 22.0 - box.size.y)
	_actv.draw_rect(box, Color(0.01, 0.015, 0.025, 0.94))
	_actv.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), col)
	_actv.draw_string(_spaced, box.position + Vector2(14, 16), l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	_actv.draw_string(_spaced, box.position + Vector2(14, 34), l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	_actv.draw_string(_spaced, box.position + Vector2(14, 52), l3, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, DIM)
	if far != "":
		var fw := _font.get_string_size(far, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_actv.draw_string(_font, box.position + Vector2(box.size.x - fw - 10, 34), far, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

func _draw_flash() -> void:
	if _flash_t <= 0.0 or _flash == "":
		return
	var a := clampf(_flash_t / 0.4, 0.0, 1.0)
	var w := _spaced.get_string_size(_flash, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 32.0
	var r := Rect2(Vector2((_actv.size.x - w) * 0.5, 14.0), Vector2(w, 34))
	_actv.draw_rect(r, Color(0.01, 0.015, 0.025, 0.92 * a))
	_actv.draw_rect(Rect2(r.position, Vector2(w, 2)), Color(WP_COL.r, WP_COL.g, WP_COL.b, a))
	_actv.draw_string(_spaced, r.position + Vector2(16, 22), _flash, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, a))
