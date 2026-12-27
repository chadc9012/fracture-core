extends Control
## The race HUD after Need for Speed Underground 2 (owner, Nov 28): a tachometer bottom right with the gear in its hub,
## the speed under it, a shift light that flashes at the redline and the nitrous gauge as an arc round its left side;
## position and lap big in the top left with the lap clock and best lap under them. race_view.gd sets `data` each frame.
## The gears are the HUD's (a car here has no gearbox): six bands of the car's top speed, the revs climbing through each.

const GEARS := [0.0, 0.16, 0.31, 0.47, 0.63, 0.81, 1.02]
const RED := 7600.0
const MAX_RPM := 9000.0
const CYAN := Color(0.2, 0.9, 1.0)
const PINK := Color(1.0, 0.25, 0.7)
const NOS := Color(0.3, 0.6, 1.0)

## { speed m/s, top m/s, nos 0..1, has_nos, boosting, place, cars, lap, laps, lap_time, best, extra }
var data := {}
var rpm := 900.0
var gear := 1
var _flash := 0.0
var _font: Font
## the start count in the middle of the screen (3, 2, 1, GO), "" when racing
var banner := ""
var _banner_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func set_data(d: Dictionary, dt: float) -> void:
	data = d
	var top := maxf(float(d.get("top", 30.0)), 1.0)
	var f := clampf(absf(float(d.get("speed", 0.0))) / top, 0.0, 1.01)
	var g := 1
	for i in range(1, GEARS.size() - 1):
		if f >= GEARS[i]:
			g = i + 1
	if d.has("gear"):
		g = int(d.gear)   # a drag: you shift, the revs climb to the limiter in the gear you're in
	var lo: float = GEARS[g - 1]
	var hi: float = GEARS[g]
	var want := 2600.0 + (MAX_RPM - 2900.0) * clampf((f - lo) / maxf(hi - lo, 0.01), 0.0, 1.0)
	if f < 0.02:
		want = 900.0 + absf(float(d.get("throttle", 0.0))) * 2400.0
	if g != gear:
		gear = g
	rpm = lerpf(rpm, want, minf(1.0, dt * 10.0))
	_flash += dt
	queue_redraw()

## the owner's Dec 26 plan: tabular numerals — every digit gets the same cell, so 0:03.9 never jitters sideways as it ticks
static func tabular(s: String, cell: float) -> Array:
	var out: Array = []
	var x := 0.0
	for ch in s:
		var narrow := ch == ":" or ch == "." or ch == ","
		out.append([ch, x])
		x += cell * (0.45 if narrow else 1.0)
	return out

## the event banner's opacity: bright for 3 s after the start, then a dim steady read
static func event_alpha(t_since_go: float) -> float:
	return 0.9 if t_since_go < 3.0 else lerpf(0.9, 0.38, clampf((t_since_go - 3.0) / 2.0, 0.0, 1.0))

func _txt(s: String, at: Vector2, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(_font, at + Vector2(2, 2), s, align, w, size, Color(0, 0, 0, 0.7))
	draw_string(_font, at, s, align, w, size, c)

func show_banner(s: String) -> void:
	if s != banner:
		_banner_t = 0.0
	banner = s
	queue_redraw()

func _process(dt: float) -> void:
	if banner != "":
		_banner_t += dt
		if banner == "GO" and _banner_t > 1.0:
			banner = ""
		queue_redraw()

func _draw() -> void:
	if banner != "":
		var k := clampf(1.0 - _banner_t * 1.4, 0.0, 1.0)
		var sz := int(110 + 60 * k)
		var col := Color(0.3, 1.0, 0.5) if banner == "GO" else PINK
		col.a = 1.0 - clampf(_banner_t - 0.6, 0.0, 0.4) * 2.0 if banner == "GO" else 1.0
		_txt(banner, Vector2(0, size.y * 0.42 + sz * 0.35), sz, col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if data.is_empty():
		return
	var vs := size
	var compact := vs.x < 700.0
	var r := 70.0 if compact else 92.0
	var c := Vector2(vs.x - r - 26.0, vs.y - r - (170.0 if compact else 74.0))
	# the dial: a dark disc, ticks 0..9 over 240 degrees, the redline in red
	draw_circle(c, r + 6.0, Color(0.02, 0.02, 0.06, 0.72))
	var a0 := deg_to_rad(150.0)
	var span := deg_to_rad(240.0)
	draw_arc(c, r - 3.0, a0 + span * RED / MAX_RPM, a0 + span, 24, Color(1.0, 0.15, 0.2, 0.9), 6.0)
	for i in 10:
		var a := a0 + span * float(i) / 9.0
		var dir := Vector2(cos(a), sin(a))
		var hot := float(i) * 1000.0 >= RED
		draw_line(c + dir * (r - 14.0), c + dir * (r - 2.0), PINK if hot else Color(0.85, 0.9, 1.0), 3.0)
		_txt(str(i), c + dir * (r - 27.0) + Vector2(-5, 6), 13 if compact else 15, PINK if hot else Color(0.8, 0.85, 0.95))
		if i < 9:
			var am := a0 + span * (float(i) + 0.5) / 9.0
			var dm := Vector2(cos(am), sin(am))
			draw_line(c + dm * (r - 8.0), c + dm * (r - 2.0), Color(0.6, 0.65, 0.8), 1.5)
	# the needle
	var an := a0 + span * clampf(rpm / MAX_RPM, 0.0, 1.0)
	var nd := Vector2(cos(an), sin(an))
	draw_line(c - nd * 10.0, c + nd * (r - 10.0), Color(1.0, 0.35, 0.2), 4.0)
	draw_circle(c, 9.0, Color(0.1, 0.1, 0.14))
	# the gear in the hub, the speed under it
	var gtxt := "R" if float(data.get("speed", 0.0)) < -0.5 else ("N" if absf(float(data.get("speed", 0.0))) < 0.3 and float(data.get("throttle", 0.0)) == 0.0 else str(gear))
	_txt(gtxt, c + Vector2(-46, 30 if compact else 38), 34 if compact else 44, CYAN, HORIZONTAL_ALIGNMENT_CENTER, 92)
	var kmh := int(absf(float(data.get("speed", 0.0))) * 3.6)
	_txt("%03d" % kmh, c + Vector2(-60, r + (2.0 if compact else -2.0) + 26.0), 30 if compact else 36, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 120)
	_txt("KM/H", c + Vector2(-60, r + 40.0), 12, Color(0.7, 0.8, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 120)
	# the shift light: flashes at the redline
	var shift := rpm >= RED and fmod(_flash, 0.16) < 0.08
	draw_circle(c + Vector2(0, -r * 0.45), 7.0, Color(1.0, 0.15, 0.2) if shift else Color(0.25, 0.05, 0.08))
	# nitrous: an arc round the left of the dial
	if bool(data.get("has_nos", false)):
		var n := clampf(float(data.get("nos", 0.0)), 0.0, 1.0)
		var b0 := deg_to_rad(110.0)
		var b1 := deg_to_rad(250.0)
		draw_arc(c, r + 15.0, b0, b1, 24, Color(0.1, 0.15, 0.3, 0.8), 7.0)
		if n > 0.0:
			var col := Color(0.6, 0.85, 1.0) if bool(data.get("boosting", false)) else NOS
			draw_arc(c, r + 15.0, b1 - (b1 - b0) * n, b1, 24, col, 7.0)
		_txt("NOS", c + Vector2(-r - 46.0, 6.0), 13, NOS)
	# position and lap, big in the top left
	var x := 18.0
	var y := 104.0
	_txt("%d" % int(data.get("place", 1)), Vector2(x, y + 18), 54, PINK)
	_txt("/%d  POS" % int(data.get("cars", 1)), Vector2(x + (34.0 if int(data.get("place", 1)) < 10 else 60.0), y + 6), 18, Color(0.85, 0.85, 0.95))
	if int(data.get("laps", 1)) > 1:
		_txt("LAP %d/%d" % [int(data.get("lap", 1)), int(data.get("laps", 1))], Vector2(x + (34.0 if int(data.get("place", 1)) < 10 else 60.0), y + 26), 18, CYAN)
	var cell := 12.0
	for g in tabular(String(data.get("lap_time", "")), cell):
		_txt(String(g[0]), Vector2(x + float(g[1]), y + 54), 20, Color(1, 1, 1))
	# bottom centre: the event's name in tracked caps over a low-alpha strip (picture 04's NEXUS GRAND PRIX)
	var ev := String(data.get("event", "")).to_upper()
	if ev != "":
		var spaced := " ".join(Array(ev.split("")))
		var a := event_alpha(float(data.get("t_go", 99.0)))
		var w := 16.0 * 0.62 * spaced.length() + 36.0
		draw_rect(Rect2(vs.x * 0.5 - w * 0.5, vs.y - 52.0, w, 26.0), Color(0, 0, 0, 0.28 * a))
		draw_string(_font, Vector2(0, vs.y - 33.0), spaced, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 16, Color(0.95, 0.97, 1.0, a))
	if String(data.get("best", "")) != "":
		_txt("BEST " + String(data.best), Vector2(x, y + 76), 15, Color(0.75, 0.8, 0.9))
	if String(data.get("extra", "")) != "":
		_txt(String(data.extra), Vector2(x, y + 98), 15, Color(0.75, 0.8, 0.9))
