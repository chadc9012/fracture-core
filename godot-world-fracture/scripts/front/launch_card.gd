extends Control
## Destiny's launch screen (owner, Dec 30 11:32 "I wanna start missions like destiny and gta", 12:21 picked "Destiny
## launch screen"): LAUNCH on a mission's node on a land's map (region_map.gd show_panel) opens this full-screen card —
## the land's own map round the place as its art, tinted the activity's colour; the kind, the big title, the land and the
## place; what it is; the recommended Power against yours; today's modifiers; the rewards — and LAUNCH takes you through
## the travel: the stars streaking by, TRAVELLING TO the land, a bar filling; then the mission (`on_go`). BACK closes it.
##   LaunchCard.open(host, activity, { land, sub, tex, uv, col, power, mods: [[name, say]], rewards }, on_go)
signal went
const TRAVEL_T := 1.8
const INK := Color(0.93, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.72)
const GOLD := Color(1.0, 0.82, 0.3)

var act: Dictionary = {}
var info: Dictionary = {}
var on_go: Callable = Callable()
var travelling := false
var _t := 0.0
var _stars: Array = []
var _travel: Control
var _bar: ColorRect

static func open(host: Control, a: Dictionary, inf: Dictionary, go: Callable) -> Control:
	var c: Control = load("res://scripts/front/launch_card.gd").new()
	c.act = a
	c.info = inf
	c.on_go = go
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(c)
	return c

func _lbl(t: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ready() -> void:
	var col: Color = info.get("col", GOLD)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.014, 0.024, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vw := get_viewport_rect().size
	var upright := vw.x < 760.0
	var split := BoxContainer.new()
	split.vertical = upright
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)
	# the art: the land's map round the place, tinted, with the kind's bands and glyph
	var art := Control.new()
	art.name = "Art"
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.size_flags_stretch_ratio = 1.0 if upright else 1.35
	art.clip_contents = true
	split.add_child(art)
	var tex: Texture2D = info.get("tex", null)
	if tex:
		var tr := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = tex
		var uv: Rect2 = info.get("uv", Rect2(0, 0, 1, 1))
		var ts := tex.get_size()
		at.region = Rect2(uv.position * ts, uv.size * ts)
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.modulate = Color(0.75, 0.78, 0.85)
		art.add_child(tr)
	var over := Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(over)
	over.draw.connect(func():
		var sz := over.size
		over.draw_rect(Rect2(Vector2.ZERO, sz), Color(col.r * 0.25, col.g * 0.25, col.b * 0.3, 0.45))
		for i in 18:
			var x0 := -sz.y + i * 64.0
			over.draw_colored_polygon(PackedVector2Array([Vector2(x0, sz.y), Vector2(x0 + 22.0, sz.y), Vector2(x0 + 22.0 + sz.y, 0), Vector2(x0 + sz.y, 0)]),
				Color(col.r, col.g, col.b, 0.04 + 0.03 * float(i % 3)))
		# the place: a reticle on it
		var c := sz * 0.5
		over.draw_arc(c, 26.0, 0, TAU, 48, Color(col.r, col.g, col.b, 0.9), 2.0)
		over.draw_arc(c, 40.0, 0, TAU, 48, Color(col.r, col.g, col.b, 0.35), 1.0)
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5)
			over.draw_line(c + d * 30.0, c + d * 48.0, Color(col.r, col.g, col.b, 0.9), 2.0)
		over.draw_rect(Rect2(0, sz.y - 4, sz.x, 4) if upright else Rect2(sz.x - 4, 0, 4, sz.y), Color(col.r, col.g, col.b, 0.85))
		var gl := String(info.get("glyph", "◆"))
		var f := ThemeDB.fallback_font
		over.draw_string(f, Vector2(28, sz.y - 30), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color(col.r, col.g, col.b, 0.5)))
	# the words
	var side := MarginContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]:
		side.add_theme_constant_override("margin_" + k, 28)
	split.add_child(side)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(box)
	box.add_child(_lbl(String(info.get("kind", "MISSION")), 13, col))
	var tl := _lbl(String(act.get("name", "")).to_upper(), 34 if not upright else 28, INK)
	tl.name = "Title"
	box.add_child(tl)
	box.add_child(_lbl(String(info.get("land", "")).to_upper() + ("  ·  " + String(info.sub).to_upper() if String(info.get("sub", "")) != "" else ""), 12, DIM))
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.18)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	box.add_child(_lbl(String(act.get("desc", "")), 15, Color(0.85, 0.87, 0.9)))
	var rec := int(info.get("power", 0))
	if rec > 0:
		var mine := int(info.get("mine", 0))
		var pw := _lbl("RECOMMENDED  ◆ %d        YOUR POWER  ◆ %d" % [rec, mine], 14, GOLD if mine >= rec else Color(1.0, 0.5, 0.4))
		pw.name = "Power"
		box.add_child(pw)
	var mods: Array = info.get("mods", [])
	if not mods.is_empty():
		box.add_child(_lbl("MODIFIERS", 11, DIM))
		for md in mods:
			box.add_child(_lbl("◇ %s — %s" % [String(md[0]), String(md[1])], 13, Color(0.8, 0.84, 0.9)))
	if String(info.get("rewards", "")) != "":
		var rw := _lbl("REWARDS  ·  " + String(info.rewards), 13, Color(0.72, 0.5, 1.0))
		rw.name = "Rewards"
		box.add_child(rw)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var go := Button.new()
	go.name = "Launch"
	go.text = "LAUNCH"
	go.custom_minimum_size = Vector2(220, 60)
	go.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.95)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	go.add_theme_stylebox_override("normal", sb)
	go.add_theme_stylebox_override("hover", sb)
	go.add_theme_stylebox_override("pressed", sb)
	go.pressed.connect(launch)
	row.add_child(go)
	var back := Button.new()
	back.name = "Back"
	back.text = "BACK"
	back.flat = true
	back.custom_minimum_size = Vector2(120, 60)
	back.pressed.connect(queue_free)
	row.add_child(back)

## LAUNCH: the travel, then the mission
func launch() -> void:
	if travelling:
		return
	travelling = true
	_t = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 160:
		_stars.append([Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.02, 1.0), rng.randf_range(0.4, 1.4)])
	_travel = Control.new()
	_travel.name = "Travel"
	_travel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_travel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_travel)
	_travel.draw.connect(_draw_travel)
	_ship_pass()
	var col: Color = info.get("col", GOLD)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	v.position.y -= 140
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_travel.add_child(v)
	var l1 := _lbl("TRAVELLING TO", 13, DIM)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l1)
	var l2 := _lbl(String(info.get("land", "")).to_upper(), 30, INK)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l2)
	var l3 := _lbl(String(act.get("name", "")).to_upper(), 13, col)
	l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l3)
	var Flair = load("res://scripts/gear/flair.gd")
	var l4 := _lbl("ABOARD THE " + String(Flair.ship_name(String(info.get("ship", Flair.ship(load("res://scripts/gear/gear_store.gd").profile_load()))))).to_upper(), 11, DIM)
	l4.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l4.name = "Aboard"
	v.add_child(l4)
	_bar = ColorRect.new()
	_bar.color = col
	_bar.custom_minimum_size = Vector2(0, 3)
	v.add_child(_bar)

## your jumpship (gear/flair.gd) across the jump: the ship in its own little 3D stage over the stars, banking past
var ship: Node3D
var ship_id := ""
func _ship_pass() -> void:
	var Flair = load("res://scripts/gear/flair.gd")
	ship_id = String(info.get("ship", Flair.ship(load("res://scripts/gear/gear_store.gd").profile_load())))
	var path: String = Flair.ship_model(ship_id)
	if not ResourceLoader.exists(path):
		return
	var svc := SubViewportContainer.new()
	svc.name = "ShipPass"
	svc.stretch = true
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_travel.add_child(svc)
	_travel.move_child(svc, 0)
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.own_world_3d = true
	svc.add_child(sv)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 14)
	cam.fov = 50
	sv.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_energy = 1.6
	sv.add_child(sun)
	ship = (load(path) as PackedScene).instantiate() as Node3D
	# its size fitted to the stage whatever its length
	var box := _bounds(ship)
	var k := 8.0 / maxf(0.01, maxf(box.size.x, box.size.z))
	ship.scale = Vector3.ONE * k
	sv.add_child(ship)

static func _bounds(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

func _process(dt: float) -> void:
	if not travelling:
		return
	_t += dt
	if ship:
		# it comes in from behind, passes under the camera and away into the streaks, banking as it goes
		var k := clampf(_t / TRAVEL_T, 0.0, 1.0)
		ship.position = Vector3(lerpf(-6.0, 3.0, k), lerpf(-2.5, 0.5, k), lerpf(10.0, -30.0, k * k))
		ship.rotation = Vector3(0.05, PI * 0.5 + lerpf(0.5, -0.2, k), lerpf(0.35, -0.15, k))
	if _travel:
		_travel.queue_redraw()
	if _bar:
		_bar.custom_minimum_size.x = 320.0 * clampf(_t / TRAVEL_T, 0.0, 1.0)
	if _t >= TRAVEL_T:
		travelling = false
		went.emit()
		if on_go.is_valid():
			on_go.call()
		queue_free()

## the stars streaking out from the middle, faster as the jump builds
func _draw_travel() -> void:
	var sz := _travel.size
	_travel.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.0, 0.004, 0.012, 1.0))
	var c := sz * 0.5
	var k := clampf(_t / TRAVEL_T, 0.0, 1.0)
	var spd := 0.15 + 2.6 * k * k
	var col: Color = info.get("col", GOLD)
	for s in _stars:
		var d: Vector2 = s[0]
		var r0 := fposmod(d.length() + _t * spd * float(s[1]), 1.0)
		var a := d.normalized() * r0 * sz.length() * 0.55
		var b := a * (1.0 + 0.08 + 0.5 * k)
		var w := 1.0 + 1.5 * r0
		_travel.draw_line(c + a, c + b, Color(0.8, 0.88, 1.0, 0.25 + 0.7 * r0), w)
	# the flash as it drops out
	if k > 0.85:
		_travel.draw_rect(Rect2(Vector2.ZERO, sz), Color(col.r, col.g, col.b, (k - 0.85) / 0.15 * 0.6))
