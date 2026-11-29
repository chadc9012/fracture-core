extends Control
const Phone := preload("res://scripts/phone.gd")
## The planet map (owner, Nov 29: "Fix planet map i can't click on it for new location to fast travel ... spread out regions
## more continents ... its to much going on make map look more like destiny and gta together").
##
## Destiny's director and GTA's map together: the planet Veyra fills the screen (spin by dragging, zoom with the wheel,
## a pinch or + / −), every continent is a marker with its name, and nothing else sits on the globe until you pick one.
## Tap a continent and the travel panel slides in — its regions, the places in each (a GTA-style list with a marker
## for each kind of place) and FAST TRAVEL, which puts you on foot at the place you picked (main.gd `_fast_travel` →
## arrival_view.gd `spawn_poi`), or MAP for the region's 2D map. Tap open sea or ✕ to close the panel. Air routes show
## only from the continent you picked. The surface is tools/planet/bake_planet.py's painting of data/planet_layout.json
## (the owner's painted continents cut from their board art and spread over the planet, each with its painted name; the
## eight lands promoted to continents are cut from unnamed painted land and named by their markers).

signal open_map(map_id: String)
signal fast_travel(map_id: String, poi_id: String)

const START_WORLD := "aetheria"
const PIN_OPEN := Color("#7ee8ff")
const PIN_LANDFALL := Color("#ffc860")
const PIN_MAP := Color("#8a97a3")
const PANEL_BG := Color(0.02, 0.045, 0.08, 0.96)
## a place's marker by its kind (the maps' `cat`)
const CAT_MARK := { "airport": "✈", "terminal": "✈", "port": "⚓", "dock": "⚓", "store": "$", "mall": "$", "garage": "⚙",
	"village": "⌂", "outpost": "▲", "camp": "▲", "station": "▲", "landmark": "★", "temple": "★", "spire": "★",
	"ruins": "◇", "wreck": "◇", "park": "♣", "lake": "≈", "falls": "≈", "peak": "△", "viewpoint": "◎", "cave": "●",
	"hazard": "☠", "lava": "☠", "research": "⚗", "university": "⚗", "school": "⚗", "civic": "■", "transit": "■",
	"entertainment": "♪", "nightclub": "♪", "casino": "♪", "arena": "⚔" }

var selected := ""
var here := "nexus-city"
var region := ""        # the map open in the panel
var place := ""         # the poi picked in it ("" = the region's own arrival point)

var _vp: SubViewport
var _cam: Camera3D
var _globe: Node3D
var _overlay: Control
var _area: Control
var _pins := {}
var _ocean_labels := {}
var _panel: PanelContainer
var _pbody: VBoxContainer
var _travel_b: Button
var _cam_dir := Vector3(0, 0, -1)
var _dist := 3.4
var _goal: Variant = null
var _touches := {}
var _pinch_d := 0.0
var _press_at := Vector2.ZERO
var _press_t := 0
var _moved := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_area = Control.new()
	_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_area.clip_contents = true
	add_child(_area)
	_build_globe(_area)
	_build_title()
	_build_panel()
	resized.connect(_layout)
	_layout()
	var start = Data.continent(here)
	if not start.is_empty():
		_cam_dir = Data.lat_lon_to_vec(start.lat, start.lon)
	_panel.visible = false

## landscape: the panel on the right; portrait: a sheet along the bottom
func _layout() -> void:
	if _panel == null:
		return
	var landscape := size.x > size.y * 1.15
	if landscape:
		var w := clampf(size.x * 0.34, 300.0, 420.0)
		_panel.anchor_left = 1.0
		_panel.anchor_right = 1.0
		_panel.anchor_top = 0.0
		_panel.anchor_bottom = 1.0
		_panel.offset_left = -w - 14.0
		_panel.offset_right = -14.0
		_panel.offset_top = 14.0
		_panel.offset_bottom = -14.0
	else:
		_panel.anchor_left = 0.0
		_panel.anchor_right = 1.0
		_panel.anchor_top = 0.55
		_panel.anchor_bottom = 1.0
		_panel.offset_left = 10.0
		_panel.offset_right = -10.0
		_panel.offset_top = 0.0
		_panel.offset_bottom = -10.0

func _build_title() -> void:
	var t := VBoxContainer.new()
	t.position = Vector2(22, 16)
	t.add_theme_constant_override("separation", -2)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := Data.label("VEYRA", 26, Color(0.92, 0.96, 1.0))
	a.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	a.add_theme_constant_override("outline_size", 4)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(a)
	var b := Data.label("DIRECTOR  ·  %d CONTINENTS" % Data.continents().size(), 11, Color(0.62, 0.74, 0.85))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(b)
	add_child(t)
	# zoom, small, under the title
	var tools := HBoxContainer.new()
	tools.position = Vector2(20, 74)
	tools.add_theme_constant_override("separation", 6)
	for z in [["+", 0.8], ["−", 1.25]]:
		var zb := Data.button(z[0])
		zb.custom_minimum_size = Vector2(44, 40)
		zb.pressed.connect(func(): _dist = clampf(_dist * z[1], 1.35, 5.0))
		tools.add_child(zb)
	add_child(tools)

func _build_globe(area: Control) -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.gui_input.connect(_globe_input)
	area.add_child(svc)
	_vp = SubViewport.new()
	Phone.fit_viewport(_vp)
	_vp.own_world_3d = true
	svc.add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stars.gdshader")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.04
	env.environment = e
	_vp.add_child(env)
	_globe = Node3D.new()
	_vp.add_child(_globe)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 128
	sphere.rings = 64
	mesh.mesh = sphere
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/planet.gdshader")
	var tex: Texture2D = load("res://textures/planet/veyra.jpg") if ResourceLoader.exists("res://textures/planet/veyra.jpg") else Data.texture("veyra.jpgb", true)
	if tex:
		mat.set_shader_parameter("albedo", tex)
	mesh.material_override = mat
	_globe.add_child(mesh)
	var atm := MeshInstance3D.new()
	var asphere := SphereMesh.new()
	asphere.radius = 1.09
	asphere.height = 2.18
	asphere.radial_segments = 64
	asphere.rings = 32
	atm.mesh = asphere
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/atmosphere.gdshader")
	atm.material_override = am
	_globe.add_child(atm)
	_cam = Camera3D.new()
	_cam.fov = 38
	_cam.near = 0.05
	_vp.add_child(_cam)
	# overlay: the selected continent's routes, ocean names and the markers in screen space
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	area.add_child(_overlay)
	for o in Data.planet.get("oceans", []):
		var l := Data.label(String(o.name).to_upper(), 10, Color(0.62, 0.78, 0.95, 0.5))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(l)
		_ocean_labels[o.id] = l
	for c in Data.continents():
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(56, 56)   # a thumb-sized target round the marker
		b.size = b.custom_minimum_size
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(select.bind(c.id))
		b.draw.connect(_draw_pin.bind(b, c.id))
		var name := Data.label(String(c.name).to_upper(), 12)
		name.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.06, 0.95))
		name.add_theme_constant_override("outline_size", 5)
		name.position = Vector2(42, 18)
		name.size = Vector2(200, 20)
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name)
		_overlay.add_child(b)
		_pins[c.id] = b

## the travel panel: the continent, its regions, the places, FAST TRAVEL
func _build_panel() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(0.45, 0.85, 1.0, 0.55)
	sb.border_width_left = 2
	sb.corner_radius_top_left = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 18
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	_pbody = VBoxContainer.new()
	_pbody.add_theme_constant_override("separation", 8)
	_panel.add_child(_pbody)

func _state(c: Dictionary) -> Color:
	if c.get("tier", "") == "BACKDROP":
		return PIN_MAP
	return PIN_OPEN if c.get("world", "") == START_WORLD else PIN_LANDFALL

## a marker: a diamond (gold where you are, pulsing), ringed when picked
func _draw_pin(b: Button, id: String) -> void:
	var c = Data.continent(id)
	var col := Data.YOU if id == here else _state(c)
	var ctr := b.size / 2
	var sel := id == selected
	var r := 9.0 if sel else 6.5
	if id == here:
		var t := fmod(Time.get_ticks_msec() / 1300.0, 1.0)
		b.draw_arc(ctr, 8.0 + t * 14.0, 0, TAU, 32, Color(Data.YOU, 0.5 * (1.0 - t)), 2.0, true)
	if sel:
		b.draw_arc(ctr, 16.0, 0, TAU, 40, Color(col, 0.9), 2.0, true)
	var pts := PackedVector2Array([ctr + Vector2(0, -r), ctr + Vector2(r, 0), ctr + Vector2(0, r), ctr + Vector2(-r, 0)])
	b.draw_colored_polygon(pts, Color(0.02, 0.05, 0.09, 0.85))
	var inner := PackedVector2Array([ctr + Vector2(0, -r * 0.55), ctr + Vector2(r * 0.55, 0), ctr + Vector2(0, r * 0.55), ctr + Vector2(-r * 0.55, 0)])
	b.draw_colored_polygon(inner, col)
	pts.append(pts[0])
	b.draw_polyline(pts, col, 2.0, true)

func _process(delta: float) -> void:
	if _goal != null:
		var g: Vector3 = _goal
		var ang := _cam_dir.angle_to(g)
		if ang < 0.002:
			_goal = null
		else:
			_cam_dir = _cam_dir.slerp(g, minf(1.0, delta * 3.2)).normalized()
	var aspect := _vp.size.x / maxf(1.0, _vp.size.y)
	_cam.keep_aspect = Camera3D.KEEP_WIDTH if aspect < 1.0 else Camera3D.KEEP_HEIGHT
	# with the panel open the planet slides left (landscape) / up (portrait) so the picked continent is not under it:
	# the camera's frame moves the other way (eased)
	var landscape := size.x > size.y * 1.15
	var want_h := 0.62 * _dist / 3.4 if _panel.visible and landscape else 0.0
	var want_v := -0.55 * _dist / 3.4 if _panel.visible and not landscape else 0.0
	var k := minf(1.0, delta * 6.0)
	_cam.h_offset = lerpf(_cam.h_offset, want_h, k)
	_cam.v_offset = lerpf(_cam.v_offset, want_v, k)
	_cam.position = _cam_dir * _dist
	_cam.look_at(Vector3.ZERO, Vector3.UP if absf(_cam_dir.y) < 0.98 else Vector3.FORWARD)
	_place_labels()
	_overlay.queue_redraw()

func _visible_at(p: Vector3) -> float:
	return p.normalized().dot(_cam_dir)

## markers face-on only; names hidden where they would overlap a name already placed (the picked one first)
func _place_labels() -> void:
	var placed: Array[Rect2] = []
	var order := Data.continents().duplicate()
	order.sort_custom(func(a, b): return (a.id == selected) or (b.id != selected and _visible_at(Data.lat_lon_to_vec(a.lat, a.lon)) > _visible_at(Data.lat_lon_to_vec(b.lat, b.lon))))
	for c in order:
		var b: Button = _pins[c.id]
		var p := Data.lat_lon_to_vec(c.lat, c.lon) * 1.012
		var f := _visible_at(p)
		b.visible = f > 0.18
		if not b.visible:
			continue
		b.position = _cam.unproject_position(p) - b.size / 2
		b.modulate.a = clampf((f - 0.18) / 0.25, 0.0, 1.0)
		var lab: Label = b.get_child(0)
		var rect := Rect2(b.position + lab.position, Vector2(lab.get_minimum_size().x, 20))
		var free := true
		for q in placed:
			if q.intersects(rect.grow(4.0)):
				free = false
				break
		# the twelve painted continents carry their names in the owner's art: their markers name them only when picked
		lab.visible = (free and c.get("promoted", false)) or c.id == selected
		if lab.visible:
			placed.append(rect)
		b.queue_redraw()
	for o in Data.planet.get("oceans", []):
		var l: Label = _ocean_labels[o.id]
		var p := Data.lat_lon_to_vec(o.lat, o.lon) * 1.005
		var f := _visible_at(p)
		l.visible = f > 0.3 and _dist < 4.2
		if l.visible:
			l.position = _cam.unproject_position(p) - l.size / 2
			l.modulate.a = clampf((f - 0.3) / 0.3, 0.0, 1.0)

## the picked continent's air routes only: dashed great-circle arcs, hidden behind the planet
func _draw_overlay() -> void:
	if selected == "":
		return
	for r in Data.planet.get("routes", []):
		if r[0] != selected and r[1] != selected:
			continue
		var a = Data.continent(r[0])
		var b = Data.continent(r[1])
		if a.is_empty() or b.is_empty():
			continue
		var A := Data.lat_lon_to_vec(a.lat, a.lon)
		var B := Data.lat_lon_to_vec(b.lat, b.lon)
		var arc := A.angle_to(B)
		var prev: Variant = null
		for i in 41:
			var t := i / 40.0
			var p := A.slerp(B, t) * (1.01 + sin(PI * t) * arc * 0.09)
			var s := _cam.unproject_position(p)
			var vis := not _occluded(p)
			if prev != null and vis and i % 2 == 0:
				_overlay.draw_line(prev, s, Color(0.8, 0.92, 1.0, 0.55), 1.5, true)
			prev = s if vis else null

## is a point behind the planet as the camera sees it (the line of sight meets the sphere first)?
func _occluded(p: Vector3) -> bool:
	var c := _cam.position
	var d := p - c
	var a := d.dot(d)
	var b := 2.0 * c.dot(d)
	var cc := c.dot(c) - 1.0
	var disc := b * b - 4.0 * a * cc
	if disc < 0.0:
		return false
	var t := (-b - sqrt(disc)) / (2.0 * a)
	return t > 0.0 and t < 0.999

## pick a continent: the globe turns to it and the travel panel opens on its first region
func select(id: String) -> void:
	var c = Data.continent(id)
	if c.is_empty():
		return
	selected = id
	_goal = Data.lat_lon_to_vec(c.lat, c.lon)
	var maps: Array = c.get("maps", [])
	region = String(maps[0]) if maps.size() > 0 else ""
	place = ""
	_refresh()

func deselect() -> void:
	selected = ""
	_panel.visible = false
	for k in _pins:
		_pins[k].queue_redraw()

func _globe_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_dist = clampf(_dist * 0.9, 1.35, 5.0)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_dist = clampf(_dist * 1.1, 1.35, 5.0)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			_press(ev.pressed, ev.position)
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_spin(ev.relative)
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
			var k := _touches.keys()
			var d: float = (_touches[k[0]] as Vector2).distance_to(_touches[k[1]])
			if _pinch_d > 0.0:
				_dist = clampf(_dist * _pinch_d / maxf(1.0, d), 1.35, 5.0)
			_pinch_d = d
			_moved += 100.0
		else:
			_spin(ev.relative)
	elif ev is InputEventMagnifyGesture:
		_dist = clampf(_dist / ev.factor, 1.35, 5.0)

func _press(down: bool, pos: Vector2) -> void:
	if down:
		_press_at = pos
		_press_t = Time.get_ticks_msec()
		_moved = 0.0
	elif _moved < 14.0 and Time.get_ticks_msec() - _press_t < 650:
		_tap(pos)

func _spin(rel: Vector2) -> void:
	_moved += rel.length()
	_goal = null
	var k := 0.0045 * clampf(_dist / 3.7, 0.3, 1.2)
	var right := _cam_dir.cross(Vector3.UP).normalized()
	var d := _cam_dir.rotated(Vector3.UP, -rel.x * k)
	var pitched := d.rotated(right, -rel.y * k)
	if absf(pitched.y) < 0.97:
		d = pitched
	_cam_dir = d.normalized()

## a tap on the planet: the continent under it (or the nearest within reach), else open sea closes the panel
func _tap(pos: Vector2) -> void:
	var o := _cam.project_ray_origin(pos)
	var n := _cam.project_ray_normal(pos)
	var b := o.dot(n)
	var c := o.dot(o) - 1.0
	var disc := b * b - c
	if disc < 0.0:
		deselect()
		return
	var hit := o + n * (-b - sqrt(disc))
	var id := Data.continent_at(Data.vec_to_lat_lon(hit), 14.0)
	if id != "":
		select(id)
	else:
		deselect()

func _refresh() -> void:
	for k in _pins:
		_pins[k].queue_redraw()
	for ch in _pbody.get_children():
		ch.queue_free()
	var c = Data.continent(selected)
	if c.is_empty():
		_panel.visible = false
		return
	_panel.visible = true
	# head: the continent, where you stand, ✕
	var head := HBoxContainer.new()
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(Data.label("CONTINENT  ·  %s" % String(c.get("climate", "")).to_upper(), 11, Color(0.55, 0.75, 0.9)))
	hv.add_child(Data.label(c.name, 26, Color(c.get("color", "#ffffff"))))
	var status := "YOU ARE HERE" if c.id == here else String(c.get("tagline", "")).to_upper()
	hv.add_child(Data.label(status, 11, Data.YOU if c.id == here else Data.MUTED))
	head.add_child(hv)
	var x := Data.button("✕")
	x.custom_minimum_size = Vector2(44, 44)
	x.pressed.connect(deselect)
	head.add_child(x)
	_pbody.add_child(head)
	# regions: a tab each when the continent has more than one
	var maps: Array = c.get("maps", [])
	if maps.size() > 1:
		var tabs := HFlowContainer.new()
		tabs.add_theme_constant_override("h_separation", 6)
		for m in maps:
			var tb := Data.button(Data.map_name(m))
			tb.add_theme_font_size_override("font_size", 13)
			tb.add_theme_color_override("font_color", Data.GOLD if m == region else Data.TEXT)
			tb.pressed.connect(func():
				region = m
				place = ""
				_refresh())
			tabs.add_child(tb)
		_pbody.add_child(tabs)
	# the places in the region, a marker for each kind; tap one to pick where you land
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	_pbody.add_child(scroll)
	var pois: Array = Data.map(region).get("pois", []) if region != "" else []
	if pois.is_empty():
		list.add_child(Data.label("Not in the game yet" if region == "" else "Land at the region's arrival point.", 13, Data.MUTED))
	for poi in pois.slice(0, 24):
		var cat := String(poi.get("cat", "")).to_lower()
		var mark := String(CAT_MARK.get(cat, "◆"))
		if String(poi.id).contains("airport"):
			mark = "✈"
		var pb := Button.new()
		pb.flat = poi.id != place
		pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pb.text = "%s   %s" % [mark, poi.name]
		pb.add_theme_font_size_override("font_size", 14)
		pb.add_theme_color_override("font_color", Data.GOLD if poi.id == place else Data.TEXT)
		pb.custom_minimum_size = Vector2(0, 36)
		pb.clip_text = true
		var pid := String(poi.id)
		pb.pressed.connect(func():
			place = "" if place == pid else pid
			_refresh())
		list.add_child(pb)
	# FAST TRAVEL and MAP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var where := Data.map_name(region) if region != "" else ""
	if place != "":
		for poi in pois:
			if String(poi.id) == place:
				where = String(poi.name)
	_travel_b = Data.button(("FAST TRAVEL  ·  " + where) if region != "" else "NOT IN THE GAME YET", true)
	_travel_b.disabled = region == "" or Data.map(region).is_empty()
	_travel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_travel_b.custom_minimum_size = Vector2(0, 52)
	_travel_b.clip_text = true
	_travel_b.pressed.connect(func():
		if region != "":
			fast_travel.emit(region, place))
	row.add_child(_travel_b)
	var mb := Data.button("MAP")
	mb.custom_minimum_size = Vector2(76, 52)
	mb.disabled = region == ""
	mb.pressed.connect(func():
		if region != "":
			open_map.emit(region))
	row.add_child(mb)
	_pbody.add_child(row)

## where the operator now stands (a fast travel landed): its continent becomes "you are here"
func set_here_map(map_id: String) -> void:
	for c in Data.continents():
		if (c.get("maps", []) as Array).has(map_id):
			here = c.id
	for k in _pins:
		_pins[k].queue_redraw()
