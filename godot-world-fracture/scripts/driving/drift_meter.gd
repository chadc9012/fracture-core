extends Control
## The drift counter for free driving (owner, Jan 2, an Oversteer reel: "break these videos down and add what needs to be
## added"): the street's drift battles scored slides, but driving the city scored nothing. Now every slide scores the
## way the reel's does — a big number at the top of the screen counting up while the car is sideways (angle × speed),
## the combo multiplier under it growing the longer the chain holds, a thin bar for the grace second before the chain is
## banked. A clean end banks it (the number flies to the total and the best); a hit on anything loses it ("CHAIN LOST").
## The street hides it during a race (street_life.gd keeps its own battle score). `Rules` is the pure scorer
## (drift_meter_test.gd).

## the scorer, no nodes
class Rules:
	const MIN_SLIP := 0.2          # rad (~11°): less is just cornering
	const MIN_SPEED := 7.0         # m/s
	const GRACE := 1.0             # s after a slide ends before the chain banks
	const PTS := 0.6               # points per degree × m/s × s, as the drift battles count
	var chain := 0.0               # s the chain has held
	var pts := 0.0                 # the chain's points so far
	var idle := 0.0                # s since the last slide
	var total := 0.0               # banked this drive
	var best := 0.0                # the best single chain
	var hits_seen := 0

	func multiplier() -> float:
		return 1.0 + minf(chain / 2.0, 4.0)

	func sliding(slip: float, speed: float) -> bool:
		return slip > MIN_SLIP and absf(speed) > MIN_SPEED

	## one step: returns "" or what happened ("banked", "lost")
	func step(dt: float, slip: float, speed: float, hits: int) -> String:
		if hits > hits_seen:
			hits_seen = hits
			var had := pts > 0.0
			pts = 0.0
			chain = 0.0
			idle = GRACE
			return "lost" if had else ""
		if sliding(slip, speed):
			chain += dt
			idle = 0.0
			pts += rad_to_deg(slip) * absf(speed) * dt * PTS * multiplier()
			return ""
		idle += dt
		if idle >= GRACE and pts > 0.0:
			total += pts
			best = maxf(best, pts)
			pts = 0.0
			chain = 0.0
			return "banked"
		return ""

	## the grace bar's fill: full while sliding, draining over the grace second
	func grace_left() -> float:
		return 0.0 if pts <= 0.0 else clampf(1.0 - idle / GRACE, 0.0, 1.0)

var rules := Rules.new()
var _score: Label
var _mult: Label
var _bar: ColorRect
var _bar_bg: ColorRect
var _flash: Label
var _shown := 0.0               # the number drawn, easing up to the real one (the reel's fast count)
var _pop := 0.0
var _flash_t := 0.0
var _last_mult := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	position = Vector2(-220, 70)
	size = Vector2(440, 140)
	_score = _label(64, Color(1, 1, 1))
	_score.position = Vector2(0, 0)
	_mult = _label(24, Color(1.0, 0.82, 0.35))
	_mult.position = Vector2(0, 72)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.18)
	_bar_bg.position = Vector2(150, 108)
	_bar_bg.size = Vector2(140, 4)
	add_child(_bar_bg)
	_bar = ColorRect.new()
	_bar.color = Color(1.0, 0.82, 0.35, 0.95)
	_bar.position = _bar_bg.position
	_bar.size = _bar_bg.size
	add_child(_bar)
	_flash = _label(30, Color(0.55, 1.0, 0.6))
	_flash.position = Vector2(0, 118)
	visible = false

func _label(px: int, col: Color) -> Label:
	var l := Label.new()
	l.size = Vector2(440, px + 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.pivot_offset = Vector2(220, (px + 8) * 0.5)
	add_child(l)
	return l

## a frame of driving: the car's slide angle (rad), speed (m/s) and hit count; `on` false hides it (a race, on foot)
func drive(dt: float, slip: float, speed: float, hits: int, on := true) -> String:
	if not on:
		visible = false
		rules.hits_seen = hits
		return ""
	var what := rules.step(dt, slip, speed, hits)
	if what == "banked":
		_flash.text = "+%s" % _commas(int(_shown))
		_flash.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6))
		_flash_t = 1.6
	elif what == "lost":
		_flash.text = "CHAIN LOST"
		_flash.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
		_flash_t = 1.4
		_shown = 0.0
	var live := rules.pts > 0.0
	_shown = lerpf(_shown, rules.pts, minf(1.0, dt * 12.0)) if live else (_shown if _flash_t > 0.0 and what != "lost" else 0.0)
	var m := rules.multiplier()
	if live and int(m * 10.0) != int(_last_mult * 10.0) and m > _last_mult:
		_pop = 1.0
	_last_mult = m
	_pop = maxf(0.0, _pop - dt * 4.0)
	_score.text = _commas(int(_shown)) if live or _flash_t > 0.0 else ""
	_score.scale = Vector2.ONE * (1.0 + 0.18 * _pop)
	_mult.text = ("×%.1f" % m) if live else ""
	_bar.size.x = _bar_bg.size.x * rules.grace_left()
	_bar.visible = live
	_bar_bg.visible = live
	_flash_t = maxf(0.0, _flash_t - dt)
	_flash.visible = _flash_t > 0.0
	_flash.modulate.a = clampf(_flash_t / 0.4, 0.0, 1.0)
	if not live and _flash_t <= 0.0:
		_score.text = ""
	visible = live or _flash_t > 0.0
	return what

static func _commas(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
