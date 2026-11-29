extends RefCounted
## The street's loud screens (owner, Nov 29: "Black market and racing … Jetset radio style"): the black market, the street
## races, the skate races and the pirate radio share one look in the spirit of early-2000s street-culture games — flat
## candy colours, thick black outlines, panels sheared like stickers, everything in capitals, a sprayed backdrop. An
## original look built from Godot's own boxes and fonts: no logos, characters or art from any game.
##
## Use: `JSR.backdrop(parent)` for a full screen; `JSR.sticker(text, colour)` for a sheared label panel; `JSR.button(b, colour)`
## to skin a Button; `JSR.title(label, size)` for outlined headline text.

const INK := Color(0.04, 0.03, 0.05)
const YELLOW := Color(1.0, 0.86, 0.1)
const PINK := Color(1.0, 0.24, 0.62)
const LIME := Color(0.55, 1.0, 0.18)
const CYAN := Color(0.15, 0.85, 1.0)
const ORANGE := Color(1.0, 0.5, 0.08)
const PURPLE := Color(0.58, 0.28, 1.0)
const PALETTE := [YELLOW, PINK, LIME, CYAN, ORANGE, PURPLE]
const SKEW := 0.22

static func box(c: Color, border := 4, skew := SKEW) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.border_color = INK
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(3)
	sb.skew = Vector2(skew, 0.0)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(6, 6)
	return sb

## outlined headline text: white with a thick black edge (or `fill`)
static func title(l: Label, size := 34, fill := Color.WHITE) -> Label:
	l.text = l.text.to_upper()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", fill)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(4, size / 5))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l

## a sheared sticker: a coloured panel with outlined capitals on it
static func sticker(text: String, c: Color, size := 22, text_c := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(c))
	var l := Label.new()
	l.text = text
	title(l, size, text_c)
	p.add_child(l)
	return p

## a Button in the look: candy panel, black edge, a shade darker pressed, lighter hovered
static func button(b: Button, c: Color, size := 16) -> Button:
	b.add_theme_stylebox_override("normal", box(c))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", box(c.darkened(0.25)))
	b.add_theme_stylebox_override("focus", box(c.lightened(0.1), 5))
	b.add_theme_stylebox_override("disabled", box(Color(0.35, 0.35, 0.38)))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.5))
	b.add_theme_constant_override("outline_size", 2)
	return b

## the sprayed backdrop behind a full screen: a dark wall, slanted stripes of colour and drips
static func backdrop(parent: Control, seed_i := 7) -> Control:
	var w := Backdrop.new()
	w.seed_i = seed_i
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(w)
	return w

class Backdrop extends Control:
	var seed_i := 7

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = seed_i
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.09))
		# brick courses, faint
		var row := 26.0
		var y := 0.0
		var odd := false
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.035), 2.0)
			var x := 30.0 if odd else 0.0
			while x < size.x:
				draw_line(Vector2(x, y), Vector2(x, y + row), Color(1, 1, 1, 0.03), 2.0)
				x += 60.0
			y += row
			odd = not odd
		# three broad sprayed slashes across the wall
		for i in 3:
			var c: Color = PALETTE[(seed_i + i * 2) % PALETTE.size()]
			c.a = 0.22
			var y0 := size.y * (0.18 + 0.3 * i) + r.randf_range(-30, 30)
			var pts := PackedVector2Array([Vector2(-40, y0 + 120), Vector2(size.x * 0.55, y0 - 40), Vector2(size.x + 40, y0 - 120),
				Vector2(size.x + 40, y0 - 40), Vector2(size.x * 0.55, y0 + 40), Vector2(-40, y0 + 200)])
			draw_colored_polygon(pts, c)
			# drips off the slash
			for j in 9:
				var dx := r.randf_range(0.0, size.x)
				var t := dx / maxf(size.x, 1.0)
				var dy := lerpf(y0 + 160, y0 - 80, t)
				var L := r.randf_range(18.0, 90.0)
				draw_line(Vector2(dx, dy), Vector2(dx, dy + L), c, r.randf_range(3.0, 6.0))
				draw_circle(Vector2(dx, dy + L), r.randf_range(3.0, 5.0), c)
		# spatter
		for i in 160:
			var c2: Color = PALETTE[r.randi() % PALETTE.size()]
			c2.a = r.randf_range(0.08, 0.3)
			draw_circle(Vector2(r.randf() * size.x, r.randf() * size.y), r.randf_range(1.0, 4.0), c2)
