extends Control
## Fracture Isle's map: a round minimap top right (north up, 300 m round you, the circle, the next circle, your squad,
## marks) and, on M or a tap on it, the whole island full screen with every named spot, the storm, the next circle
## and the dropship's line. It keeps the GPS's `rings` / `marks` so royale_view.gd fills it the same way.

const Gen := preload("res://scripts/royale/island_gen.gd")

var gen: Gen
var target: Node3D
## [{ p: Vector2, r: float, color }] — the first is the storm's circle
var rings: Array = []
## [{ node, p, color, pin }]
var marks: Array = []
## the circle the storm closes to next (drawn white), and the dropship's line ([] when gone)
var next_ring := {}
var ship_line: Array = []
## the squadmates (Vector2 + colour)
var mates: Array = []
var full := false
var heading := 0.0
var _tex: ImageTexture
const SIZE := 190.0
const RANGE := 300.0
const PX := 256
## under the hull / Nex panel top right (touch_controls.gd)
const TOP := 104.0

func setup(g: Gen, who: Node3D) -> void:
	gen = g
	target = who
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := Image.create(PX, PX, false, Image.FORMAT_RGB8)
	for j in PX:
		for i in PX:
			var x := (float(i) / (PX - 1) - 0.5) * Gen.SPAN
			var z := (float(j) / (PX - 1) - 0.5) * Gen.SPAN
			var h := gen.height(x, z)
			var c: Color
			if h < Gen.SEA - 0.3:
				c = Color(0.12, 0.3, 0.45).lerp(Color(0.2, 0.45, 0.55), clampf((h + 14.0) / 14.0, 0.0, 1.0))
			elif h < 2.0:
				c = Color(0.78, 0.72, 0.55)
			else:
				c = Color(0.32, 0.46, 0.24).lerp(Color(0.55, 0.53, 0.5), clampf((h - 30.0) / 40.0, 0.0, 1.0))
			if not gen.spot_at(Vector2(x, z)).is_empty():
				c = c.lerp(Color(0.6, 0.58, 0.55), 0.5)
			img.set_pixel(i, j, c)
	for rd in gen.roads:
		for k in rd.size() - 1:
			for s in 8:
				var q: Vector2 = rd[k].lerp(rd[k + 1], s / 8.0)
				var px := Vector2i(int((q.x / Gen.SPAN + 0.5) * (PX - 1)), int((q.y / Gen.SPAN + 0.5) * (PX - 1)))
				if px.x >= 0 and px.y >= 0 and px.x < PX and px.y < PX:
					img.set_pixelv(px, Color(0.85, 0.83, 0.78))
	for l in gen.lots:
		var q: Vector2 = l.p
		var px := Vector2i(int((q.x / Gen.SPAN + 0.5) * (PX - 1)), int((q.y / Gen.SPAN + 0.5) * (PX - 1)))
		if px.x >= 0 and px.y >= 0 and px.x < PX and px.y < PX:
			img.set_pixelv(px, Color(0.25, 0.25, 0.27))
	_tex = ImageTexture.create_from_image(img)

func _process(_dt: float) -> void:
	if Input.is_physical_key_pressed(KEY_M) and not _m_held:
		full = not full
	_m_held = Input.is_physical_key_pressed(KEY_M)
	queue_redraw()
var _m_held := false

func _gui_input(_e: InputEvent) -> void:
	pass

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		var p: Vector2 = e.position
		if full or Rect2(Vector2(size.x - SIZE - 16, TOP), Vector2(SIZE, SIZE)).has_point(p):
			full = not full
			get_viewport().set_input_as_handled()

func _me() -> Vector2:
	return Vector2(target.position.x, target.position.z) if target else Vector2.ZERO

func _draw() -> void:
	if gen == null:
		return
	if full:
		_draw_full()
	else:
		_draw_mini()

## world → minimap pixels
func _mini(p: Vector2, c: Vector2) -> Vector2:
	return c + (p - _me()) / RANGE * (SIZE * 0.5)

func _draw_mini() -> void:
	var c := Vector2(size.x - SIZE * 0.5 - 16, SIZE * 0.5 + TOP)
	draw_circle(c, SIZE * 0.5 + 3, Color(0, 0, 0, 0.7))
	# the island under you: the texture's patch round you, clipped to the disc by drawing it in rings of quads
	var me := _me()
	var uv_r := RANGE / Gen.SPAN
	var uv_c := Vector2(me.x / Gen.SPAN + 0.5, me.y / Gen.SPAN + 0.5)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		pts.append(c + Vector2(cos(a), sin(a)) * SIZE * 0.5)
		uvs.append(uv_c + Vector2(cos(a), sin(a)) * uv_r)
	draw_colored_polygon(pts, Color.WHITE, uvs, _tex)
	_draw_rings(func(p: Vector2) -> Vector2: return _mini(p, c), SIZE * 0.5 / RANGE, c, SIZE * 0.5)
	for m in marks:
		var p: Vector2 = _mark_p(m)
		var q := _mini(p, c)
		if q.distance_to(c) < SIZE * 0.5 - 4 or bool(m.get("pin", false)):
			if q.distance_to(c) > SIZE * 0.5 - 4:
				q = c + (q - c).normalized() * (SIZE * 0.5 - 4)
			draw_circle(q, 3.5, m.color)
	for mt in mates:
		draw_circle(_mini(mt[0], c), 4.0, mt[1])
	_arrow(c, heading, Color(1, 0.95, 0.4))
	draw_arc(c, SIZE * 0.5 + 1, 0, TAU, 48, Color(0.9, 0.95, 1.0, 0.6), 2.0)
	draw_string(ThemeDB.fallback_font, c + Vector2(-4, -SIZE * 0.5 + 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))

func _mark_p(m: Dictionary) -> Vector2:
	var n: Variant = m.get("node")
	if is_instance_valid(n) and n is Node3D:
		return Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z)
	return m.get("p", Vector2.ZERO)

func _draw_rings(to: Callable, scale_px: float, clip_c: Vector2, clip_r: float) -> void:
	if not next_ring.is_empty() and float(next_ring.r) > 0.0:
		draw_arc(to.call(next_ring.p), float(next_ring.r) * scale_px, 0, TAU, 72, Color(1, 1, 1, 0.85), 1.5)
	for r in rings:
		draw_arc(to.call(r.p), maxf(1.0, float(r.r) * scale_px), 0, TAU, 96, r.color, 2.5)

func _arrow(at: Vector2, yaw: float, col: Color) -> void:
	var f := Vector2(-sin(yaw), -cos(yaw))
	var r := Vector2(-f.y, f.x)
	draw_colored_polygon(PackedVector2Array([at + f * 9, at - f * 6 + r * 6, at - f * 3, at - f * 6 - r * 6]), col)

func _draw_full() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var side := minf(size.x, size.y) * 0.9
	var o := (size - Vector2(side, side)) * 0.5
	var to := func(p: Vector2) -> Vector2: return o + (p / Gen.SPAN + Vector2(0.5, 0.5)) * side
	draw_texture_rect(_tex, Rect2(o, Vector2(side, side)), false)
	draw_rect(Rect2(o, Vector2(side, side)), Color(0.9, 0.95, 1.0, 0.7), false, 2.0)
	if ship_line.size() == 2:
		draw_line(to.call(ship_line[0]), to.call(ship_line[1]), Color(1, 1, 1, 0.8), 2.0)
		draw_circle(to.call(ship_line[0]), 5, Color(1, 1, 1))
	_draw_rings(to, side / Gen.SPAN, Vector2.ZERO, 0.0)
	var font := ThemeDB.fallback_font
	for s in gen.spots:
		var q: Vector2 = to.call(s.p)
		var name := String(s.name).to_upper()
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string_outline(font, q - Vector2(w * 0.5, 0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.85))
		draw_string(font, q - Vector2(w * 0.5, 0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))
	for m in marks:
		draw_circle(to.call(_mark_p(m)), 4.0, m.color)
	for mt in mates:
		draw_circle(to.call(mt[0]), 5.0, mt[1])
	_arrow(to.call(_me()), heading, Color(1, 0.95, 0.4))
	draw_string(font, o + Vector2(8, -8), "FRACTURE ISLE   ·   M or tap to close", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.95, 1.0))
