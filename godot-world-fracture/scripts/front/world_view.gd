extends Control
## The Director's DESTINATIONS as Destiny's world view (owner, Dec 1: "next" → the Director world map): the planet in the
## middle (Veyra's own map, toned down to the Director's slate, a lat / long grid and a cyan rim, turning slowly), every
## land with an exported map as a glowing node in its SYSTEM's colour, named while it faces you. Drag to turn the world.
## A tap on a land turns it to the front and opens its card — the system, the name, the line, the Power it asks against
## yours, what's there (PATROL, the strikes that run there, the story, a live public event) — with OPEN MAP (the land's
## map, region_map.gd: its activities to launch from), LAUNCH PATROL and ALL ACTIVITIES (the Director's activity list).
## The five systems sit along the top as chips: a tap turns the world to them.
## One Control: the globe is a canvas shader on a square (no 3D viewport), the nodes and names are drawn over it.

const Strike := preload("res://scripts/mission/strike.gd")
const Waypoint := preload("res://scripts/nav/waypoint.gd")
const INK := Color(0.93, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.72)
const GOLD := Color(0.96, 0.82, 0.4)

var director: Control           # director.gd (its power, fonts, launch, the activity list)
var yaw := 0.0
var tilt := 0.25
var selected := ""
var lands: Array = []          # [{id, name, sys (Dictionary), v (Vector3), rec}]
var shown: Array = []          # what was drawn last frame: [{id, at: Vector2, front}]
var _globe: ColorRect
var _mat: ShaderMaterial
var _font: Font
var _spaced: FontVariation
var _card: PanelContainer
var _chips: HBoxContainer
var _drag := false
var _moved := 0.0
var _idle := 0.0
var _tw: Tween

const SHADER := """
shader_type canvas_item;
uniform sampler2D albedo : filter_linear_mipmap, repeat_enable;
uniform float yaw = 0.0;
uniform float tilt = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float r2 = dot(p, p);
	if (r2 > 1.0) {
		// the rim's glow, just outside the sphere
		float d = sqrt(r2) - 1.0;
		COLOR = vec4(0.35, 0.75, 1.0, 0.45 * exp(-d * 40.0));
	} else {
		vec3 nv = vec3(p.x, p.y, sqrt(1.0 - r2));
		// view → world: undo the tilt (about X) and then the yaw (about Y)
		float ct = cos(tilt), st = sin(tilt);
		vec3 a = vec3(nv.x, nv.y * ct - nv.z * st, nv.y * st + nv.z * ct);
		float cy = cos(yaw), sy = sin(yaw);
		vec3 w = vec3(a.x * cy + a.z * sy, a.y, -a.x * sy + a.z * cy);
		float lat = degrees(asin(clamp(w.y, -1.0, 1.0)));
		float lon = degrees(atan(-w.x, -w.z));
		vec3 c = texture(albedo, vec2(lon / 360.0 + 0.5, 0.5 - lat / 180.0)).rgb;
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		bool water = c.b > c.r + 0.08 && c.b >= c.g;
		vec3 land = mix(vec3(0.07, 0.09, 0.11), vec3(0.36, 0.42, 0.48), lum);
		vec3 o = water ? vec3(0.02, 0.05, 0.09) + c * 0.06 : mix(land, c * 0.55, 0.25);
		// the grid: every 30 degrees, faint
		float g = min(abs(fract(lat / 30.0 + 0.5) - 0.5) * 30.0, abs(fract(lon / 30.0 + 0.5) - 0.5) * 30.0 * cos(radians(lat)));
		o += vec3(0.35, 0.6, 0.85) * (1.0 - smoothstep(0.0, 0.45, g)) * 0.12;
		// light from the upper left, a dark limb, the cyan rim inside the edge
		float light = clamp(dot(nv, normalize(vec3(-0.45, 0.4, 0.8))), 0.0, 1.0);
		o *= 0.35 + 0.85 * light;
		float rim = pow(1.0 - nv.z, 3.0);
		o += vec3(0.25, 0.6, 0.95) * rim * 0.55;
		COLOR = vec4(o, 1.0);
	}
}
"""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_font = ThemeDB.fallback_font
	_spaced = FontVariation.new()
	_spaced.base_font = _font
	_spaced.spacing_glyph = 3
	_collect()
	# space: solid, with faint stars (the globe screen behind the Director must not show through)
	var space := ColorRect.new()
	space.color = Color(0.006, 0.01, 0.02)
	space.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stars: Array = []
	for i in 160:
		stars.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.5, 1.6), rng.randf_range(0.1, 0.55)])
	space.draw.connect(func():
		for st in stars:
			space.draw_circle(Vector2(st[0].x * space.size.x, st[0].y * space.size.y), float(st[1]), Color(1, 1, 1, float(st[2]))))
	space.resized.connect(space.queue_redraw)
	add_child(space)
	_globe = ColorRect.new()
	_globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	var data := get_node_or_null("/root/Data")
	if data:
		_mat.set_shader_parameter("albedo", data.texture("veyra.jpgb", true))
	_globe.material = _mat
	add_child(_globe)
	var over := Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_nodes.bind(over))
	over.name = "Over"
	add_child(over)
	# the systems along the top: a tap turns the world to them
	var cs := ScrollContainer.new()
	cs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	cs.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cs.offset_left = 14
	cs.offset_right = -14
	cs.offset_top = 6
	cs.offset_bottom = 46
	add_child(cs)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	cs.add_child(_chips)
	for sy in director.SYSTEMS if director else []:
		_chips.add_child(_system_chip(sy))
	resized.connect(_layout)
	_layout.call_deferred()
	# start on Nexus City
	_face(_land("nexus"), false)

## the lands on the world: every destination of a system that has a map, where its continent is (Data.continents)
func _collect() -> void:
	lands.clear()
	var data := get_node_or_null("/root/Data")
	if data == null or director == null:
		return
	var where := {}
	var dirs := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	for c in data.continents():
		var maps: Array = c.get("maps", [])
		for i in maps.size():
			var lat := float(c.lat)
			var lon := float(c.lon)
			if i > 0:
				var d: Vector2 = dirs[(i - 1) % dirs.size()] * 8.0
				lat += d.x
				lon += d.y / maxf(0.2, cos(deg_to_rad(lat)))
			where[String(maps[i])] = Vector2(lat, lon)
	for sy in director.SYSTEMS:
		var k := 0
		for d in sy.dest:
			var id := String(d)
			if (data.map(id) as Dictionary).is_empty() or not where.has(id):
				continue
			var ll: Vector2 = where[id]
			lands.append({ "id": id, "name": String(data.map_name(id)), "sys": sy, "v": data.lat_lon_to_vec(ll.x, ll.y), "rec": int(sy.power) + 5 * k })
			k += 1

func _land(id: String) -> Dictionary:
	for l in lands:
		if String(l.id) == id:
			return l
	return {}

func _layout() -> void:
	var s := size
	var upright := s.x < 760.0
	var r := minf(s.x * (0.42 if upright else 0.3), s.y * (0.3 if upright else 0.36))
	var c := Vector2(s.x * 0.5, s.y * (0.36 if upright else 0.52))
	if not upright and _card and _card.visible:
		c.x = s.x * 0.38
	_globe.position = c - Vector2(r, r) * 1.06
	_globe.size = Vector2(r, r) * 2.12
	_globe.set_meta("c", c)
	_globe.set_meta("r", r)
	if _card and _card.visible:
		_place_card()

## the world's rotation of a unit vector (the shader's, the other way round): world → view
func _view(v: Vector3) -> Vector3:
	var cy := cos(yaw)
	var sy := sin(yaw)
	var a := Vector3(v.x * cy - v.z * sy, v.y, v.x * sy + v.z * cy)
	var ct := cos(tilt)
	var st := sin(tilt)
	return Vector3(a.x, a.y * ct + a.z * st, -a.y * st + a.z * ct)

func _screen(v: Vector3) -> Vector3:
	var p := _view(v)
	var c: Vector2 = _globe.get_meta("c", size * 0.5)
	var r: float = _globe.get_meta("r", 200.0)
	return Vector3(c.x + p.x * r, c.y - p.y * r, p.z)

## turn the world so a land faces you
func _face(l: Dictionary, animate := true) -> void:
	if l.is_empty():
		return
	var v: Vector3 = l.v
	# yaw brings it to x = 0 facing you, then tilt brings its height to the middle (the inverse of _view)
	var to_yaw := atan2(v.x, v.z)
	var d := sqrt(v.x * v.x + v.z * v.z)
	var to_tilt := atan2(-v.y, d)
	# the short way round
	while to_yaw - yaw > PI:
		to_yaw -= TAU
	while to_yaw - yaw < -PI:
		to_yaw += TAU
	if not animate:
		yaw = to_yaw
		tilt = to_tilt
		_push()
		return
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "yaw", to_yaw, 0.6)
	_tw.tween_property(self, "tilt", to_tilt, 0.6)

func _push() -> void:
	_mat.set_shader_parameter("yaw", yaw)
	_mat.set_shader_parameter("tilt", tilt)
	get_node("Over").queue_redraw()

func _process(dt: float) -> void:
	_idle += dt
	if not _drag and _idle > 2.0 and selected == "" and not (_tw and _tw.is_valid() and _tw.is_running()):
		yaw += dt * 0.05       # the slow turn when you're only looking
	_push()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_drag = true
			_moved = 0.0
		else:
			_drag = false
			if _moved < 10.0:
				_tap(ev.position)
		accept_event()
	elif ev is InputEventMouseMotion and _drag:
		var rel: Vector2 = (ev as InputEventMouseMotion).relative
		_moved += rel.length()
		var r: float = _globe.get_meta("r", 200.0)
		yaw += rel.x / r
		tilt = clampf(tilt + rel.y / r, -1.2, 1.2)
		_idle = 0.0
		if _tw and _tw.is_valid():
			_tw.kill()
		accept_event()

func _tap(pos: Vector2) -> void:
	var best := {}
	var bd := 34.0
	for e in shown:
		if not bool(e.front):
			continue
		var d := (e.at as Vector2).distance_to(pos)
		if d < bd:
			bd = d
			best = _land(String(e.id))
	if best.is_empty():
		if _card and _card.visible:
			close_card()
		return
	select(String(best.id))

## a land picked: it turns to the front and its card opens
func select(id: String) -> void:
	var l := _land(id)
	if l.is_empty():
		return
	selected = id
	_idle = 0.0
	_face(l)
	_show_card(l)
	Sound_click()

func Sound_click() -> void:
	var S = load("res://scripts/audio/sound.gd")
	if S:
		S.sfx("click", -12.0)

func close_card() -> void:
	selected = ""
	if _card:
		_card.visible = false
	_layout()

func _draw_nodes(over: Control) -> void:
	shown.clear()
	var c: Vector2 = _globe.get_meta("c", size * 0.5)
	var r: float = _globe.get_meta("r", 200.0)
	# lines between a system's lands (front only)
	var by_sys := {}
	for l in lands:
		var sp := _screen(l.v)
		shown.append({ "id": String(l.id), "at": Vector2(sp.x, sp.y), "front": sp.z > 0.05 })
		by_sys[String(l.sys.id)] = by_sys.get(String(l.sys.id), []) + [[Vector2(sp.x, sp.y), sp.z, l]]
	for sid in by_sys:
		var pts: Array = by_sys[sid]
		for i in range(1, pts.size()):
			if float(pts[0][1]) > 0.05 and float(pts[i][1]) > 0.05:
				var col: Color = (pts[0][2].sys as Dictionary).color
				over.draw_line(pts[0][0], pts[i][0], Color(col.r, col.g, col.b, 0.18), 1.0, true)
	var ev := Waypoint.get_event()
	var t := Time.get_ticks_msec() / 1000.0
	var placed: Array[Rect2] = []
	var order := shown.duplicate()
	order.sort_custom(func(a, b): return (String(a.id) == selected) or (String(b.id) != selected and _screen(_land(String(a.id)).v).z > _screen(_land(String(b.id)).v).z))
	for e in order:
		var l := _land(String(e.id))
		var sp := _screen(l.v)
		if sp.z <= 0.0:
			continue
		var at := Vector2(sp.x, sp.y)
		var col: Color = (l.sys as Dictionary).color
		var a := clampf(sp.z * 2.0, 0.0, 1.0)
		var sel := String(l.id) == selected
		var q := (9.0 if sel else 6.0) * (0.6 + 0.4 * sp.z)
		var halo := 0.5 + 0.5 * sin(t * 2.0 + float(String(l.id).hash() % 7))
		over.draw_circle(at, q * 2.6, Color(col.r, col.g, col.b, 0.08 * a * (0.6 + 0.4 * halo)))
		var dia := PackedVector2Array([at + Vector2(0, -q), at + Vector2(q, 0), at + Vector2(0, q), at + Vector2(-q, 0)])
		over.draw_colored_polygon(dia, Color(0.02, 0.03, 0.05, 0.9 * a))
		var ring := dia.duplicate()
		ring.append(dia[0])
		over.draw_polyline(ring, Color(col.r, col.g, col.b, a), 2.0, true)
		over.draw_circle(at, q * 0.3, Color(col.r, col.g, col.b, a))
		if String(ev.get("map", "")) == String(l.id):
			var pulse := fmod(t, 1.4) / 1.4
			over.draw_arc(at, q + 4.0 + pulse * 14.0, 0, TAU, 24, Color(1.0, 0.7, 0.25, 0.8 * (1.0 - pulse) * a), 2.0, true)
		if sel:
			var k := q + 8.0
			for sx in [-1.0, 1.0]:
				for sy2 in [-1.0, 1.0]:
					var cp := at + Vector2(sx, sy2) * k
					over.draw_line(cp, cp - Vector2(sx * 6.0, 0), Color.WHITE, 2.0)
					over.draw_line(cp, cp - Vector2(0, sy2 * 6.0), Color.WHITE, 2.0)
		if sp.z > 0.35:
			var nm := String(l.name).to_upper()
			var w := _spaced.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			var np := at + Vector2(-w * 0.5, q + 16.0)
			var lr := Rect2(np - Vector2(2, 11), Vector2(w + 4, 14))
			if placed.any(func(pr): return pr.intersects(lr)):
				continue     # names never overlap: the picked one and the nearest win
			placed.append(lr)
			over.draw_string_outline(_spaced, np, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(0.01, 0.015, 0.025, 0.9 * a))
			over.draw_string(_spaced, np, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK.r, INK.g, INK.b, a) if sel else Color(col.r, col.g, col.b, a).lightened(0.3))
	# the hint
	var hint := "DRAG · TURN THE WORLD     TAP · SELECT A DESTINATION"
	var hw := _spaced.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	over.draw_string(_spaced, Vector2((size.x - hw) * 0.5, c.y + r + 56.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)

## a system's chip along the top
func _system_chip(sy: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = "%s  ◆ %d" % [String(sy.name), int(sy.power)]
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 10)
	var col: Color = sy.color
	b.add_theme_color_override("font_color", col.lightened(0.2))
	for st in [["normal", 0.0], ["hover", 1.0], ["pressed", 1.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.01, 0.015, 0.025, 0.75) if float(st[1]) == 0.0 else Color(col.r, col.g, col.b, 0.18)
		sb.border_color = Color(col.r, col.g, col.b, 0.5 + 0.4 * float(st[1]))
		sb.set_border_width_all(1)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		b.add_theme_stylebox_override(String(st[0]), sb)
	b.set_meta("sys", String(sy.id))
	b.pressed.connect(func():
		# turn to the system's first land (its middle)
		var ls: Array = lands.filter(func(l): return String(l.sys.id) == String(sy.id))
		if ls.is_empty():
			return
		var sum := Vector3.ZERO
		for l in ls:
			sum += l.v
		close_card()
		_face({ "v": sum.normalized() }))
	return b

## the land's card: Destiny's destination card
func _show_card(l: Dictionary) -> void:
	if _card:
		_card.queue_free()
	var sy: Dictionary = l.sys
	var col: Color = sy.color
	var upright := size.x < 760.0
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.014, 0.024, 0.95)
	sb.border_color = col
	if upright:
		sb.border_width_top = 3
	else:
		sb.border_width_left = 3
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_card.add_theme_stylebox_override("panel", sb)
	var w := size.x - 24.0 if upright else minf(500.0, size.x * 0.34)
	_card.custom_minimum_size = Vector2(w, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	_card.add_child(v)
	var top := HBoxContainer.new()
	var sl := _lbl(String(sy.name) + "  ·  " + String(sy.sub).to_upper(), 10, col)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.clip_text = true
	top.add_child(sl)
	var x := Button.new()
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close_card)
	top.add_child(x)
	v.add_child(top)
	v.add_child(_lbl(String(l.name).to_upper(), 24 if not upright else 20, INK))
	var bl := _lbl(String(director.BLURB.get(String(l.id), "")), 13, Color(0.85, 0.87, 0.9), false)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.custom_minimum_size.x = w - 40.0
	v.add_child(bl)
	var mine := int(director.power)
	v.add_child(_lbl("RECOMMENDED  ◆ %d        YOUR POWER  ◆ %d" % [int(l.rec), mine], 11, GOLD if mine >= int(l.rec) else Color(1.0, 0.5, 0.4)))
	# what's there
	var there: Array = ["PATROL"]
	for sid in Strike.STRIKES:
		if String(Strike.STRIKES[sid].land) == String(l.id):
			there.append("STRIKE · " + String(Strike.STRIKES[sid].name))
	if String(l.id) in ["veridan", "swamps", "neon-city"]:
		there.append("STORY · FRACTURE DESCENT")
	if String(l.id) == "nexus":
		there = ["THE TOWER", "HUB", "STREET", "GARAGE", "STORY"]
	if String(Waypoint.get_event().get("map", "")) == String(l.id):
		there.append("PUBLIC EVENT LIVE")
	var tl := _lbl("  ·  ".join(there), 10, DIM)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size.x = w - 40.0
	v.add_child(tl)
	var go := _big("◈  OPEN MAP", col)
	go.pressed.connect(func(): director.go_launch("map", String(l.id)))
	v.add_child(go)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pb := _small("LAUNCH PATROL")
	pb.pressed.connect(func(): director.go_launch("patrol", String(l.id)))
	row.add_child(pb)
	var ab := _small("ALL ACTIVITIES")
	ab.pressed.connect(func(): director._destination_panel(String(l.id), sy, int(l.rec)))
	row.add_child(ab)
	v.add_child(row)
	add_child(_card)
	_card.visible = true
	_layout()
	_place_card.call_deferred()

func _place_card() -> void:
	if _card == null or not _card.visible:
		return
	_card.reset_size()
	if size.x < 760.0:
		_card.position = Vector2(12, size.y - _card.size.y - 12)
	else:
		_card.position = Vector2(size.x - _card.size.x - 20, (size.y - _card.size.y) * 0.5)

func _lbl(t: String, sz: int, c: Color, spaced := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	if spaced:
		l.add_theme_font_override("font", _spaced)
	return l

func _big(t: String, col: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", INK)
	for st in [["normal", 0.0], ["hover", 1.0], ["pressed", 1.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.r, col.g, col.b, 0.16 + 0.14 * float(st[1]))
		sb.border_color = Color(col.r, col.g, col.b, 0.9)
		sb.set_border_width_all(1)
		b.add_theme_stylebox_override(String(st[0]), sb)
	return b

func _small(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", _spaced)
	b.add_theme_font_size_override("font_size", 11)
	for st in [["normal", 0.0], ["hover", 1.0], ["pressed", 1.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.04 + 0.08 * float(st[1]))
		sb.border_color = Color(1, 1, 1, 0.2 + 0.5 * float(st[1]))
		sb.set_border_width_all(1)
		b.add_theme_stylebox_override(String(st[0]), sb)
	return b
