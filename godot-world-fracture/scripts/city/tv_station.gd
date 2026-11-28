extends SubViewport
## World Fracture television (owner, Nov 28: "nothing shows up on TV … Create tv shows for tv"): six channels drawn live
## into a 640×360 texture any screen in the game can wear (`TvStation.shared(tree)` → `texture()`, or `screen_material()`
## for a lit screen face). One station runs for the whole game, so every TV in a scene shows the same broadcast and costs
## one small viewport. `watch(parent)` opens it full screen with CH ◀ ▶ and CLOSE.
##
## Channels and their shows, in the world's own voice (no real brands, no protected characters):
##   NEXUS NEWS 24   the morning desk: headlines with a lower third, the ticker, the weather map
##   GRID RACING     "Grid Racing Tonight": the Nexus Grand Prix board, a live lap map, the order
##   KILLBOX LIVE    the arena feed: the score, the round clock, the kill feed
##   WILD FRACTURE   the nature documentary: dusk over the Verdant Forest, the narrator's lines as subtitles
##   HAVEN HOME      the home-shopping hour: Haven Home pieces with their Nex price and CALL NOW
##   NOVA CHANNEL    ads and the city's notices between shows (the billboards' art)

const W := 640
const H := 360

const CHANNELS := [
	{ "id": "news", "name": "NEXUS NEWS 24", "num": 1, "a": Color(0.06, 0.16, 0.38), "b": Color(0.85, 0.12, 0.18) },
	{ "id": "racing", "name": "GRID RACING", "num": 2, "a": Color(0.05, 0.05, 0.08), "b": Color(1.0, 0.72, 0.1) },
	{ "id": "killbox", "name": "KILLBOX LIVE", "num": 3, "a": Color(0.08, 0.02, 0.12), "b": Color(0.2, 0.95, 1.0) },
	{ "id": "wild", "name": "WILD FRACTURE", "num": 4, "a": Color(0.1, 0.16, 0.1), "b": Color(0.95, 0.75, 0.35) },
	{ "id": "home", "name": "HAVEN HOME", "num": 5, "a": Color(0.92, 0.89, 0.84), "b": Color(0.75, 0.45, 0.25) },
	{ "id": "ads", "name": "NOVA CHANNEL", "num": 6, "a": Color(0.03, 0.03, 0.06), "b": Color(0.6, 0.3, 1.0) },
]

const HEADLINES := [
	["GRID MAINTENANCE TODAY", "Crews work near the stability towers. Expect flickers across the Central District."],
	["NEXUS GRAND PRIX", "Qualifying moves to Saturday night. The circuit opens to the public at noon."],
	["METRO LINE 3 BACK ON TIME", "The signal fault under Central Transit Plaza is cleared after a night's work."],
	["LIGHTS OVER FROSTVEIL", "Rangers report a green aurora brighter than any on record. Scientists are on the way."],
	["THALASSIA DOME EXPANDS", "Two new research labs open under the reef. Tours resume next week."],
	["MARKET WATCH", "Nex holds steady. Solara solar shares up four per cent on the new array."],
]
const TICKER := "NEXUS CITY 18°C CLEAR · METRO ALL LINES RUNNING · SOLARA 34°C · FROSTVEIL -6°C SNOW · VERDANT 22°C SHOWERS · AZURE ISLES 27°C SUN · GRID ADVISORY: STABILITY TOWERS ON MAINTENANCE · "
const WEATHER := [["NEXUS CITY", "18°", Vector2(0.48, 0.45)], ["NEON CITY", "17°", Vector2(0.6, 0.4)], ["SOLARA", "34°", Vector2(0.3, 0.7)],
	["FROSTVEIL", "-6°", Vector2(0.5, 0.14)], ["VERDANT", "22°", Vector2(0.72, 0.62)], ["AZURE ISLES", "27°", Vector2(0.85, 0.82)]]
const RACERS := ["VEX", "KAIRO", "M. OKAFOR", "LUNA R.", "SILAS", "DRAKE", "NOOR", "J. PARK"]
const KILLFEED := [["NYX-7", "RAZORBACK"], ["HALCYON", "VOLT"], ["RAZORBACK", "GHOSTLINE"], ["CIPHER-ONE", "NYX-7"], ["IRONSIDE", "HALCYON"], ["VOLT", "IRONSIDE"]]
const WILD_LINES := [
	"Dusk in the Verdant Forest. For the creatures that live here, the day is only beginning.",
	"Since the Fracture, the canopy grows faster than any forest on record.",
	"A herd moves along the river. The young stay in the middle, where it is safest.",
	"Above them, the eagles circle. They have learned to ride the warm air off the rift.",
	"Night brings the hunters. Nothing in this forest wastes a sound.",
]
const PRODUCTS := [["Velvet Sofa", "Deep green velvet, brass feet", 2400], ["Platform Bed", "Low walnut, linen throw", 1800],
	["Glass Coffee Table", "Smoked glass, steel legs", 900], ["Arc Floor Lamp", "Brushed steel, warm light", 650], ["Circuit Rug", "Wool with cyan inlay", 750]]
const ADS := [
	["res://textures/billboards/nova-tech.jpg", "NOVA TECH", "The future is already in your pocket."],
	["res://textures/billboards/enlist.jpg", "JOIN THE GUARD", "Nexus City needs operators. Enlist today."],
	["res://textures/billboards/wf-nexus.jpg", "NEXUS CITY", "One city. Every future."],
	["res://textures/billboards/arc-face.jpg", "ARC FACE", "See the city the way it sees you."],
]

static func shared(tree: SceneTree) -> SubViewport:
	var s := tree.root.get_node_or_null("TvStation") as SubViewport
	if s:
		return s
	s = load("res://scripts/city/tv_station.gd").new()
	s.name = "TvStation"
	tree.root.add_child(s)
	return s

var channel := 0
var t := 0.0
var _pic: Control
var _ads: Array = []
var _font: Font
signal channel_changed(name: String)

func _ready() -> void:
	size = Vector2i(W, H)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	transparent_bg = false
	disable_3d = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = ThemeDB.fallback_font
	for a: Array in ADS:
		var tex: Texture2D = load(a[0]) if ResourceLoader.exists(a[0]) else null
		_ads.append(tex)
	_pic = Control.new()
	_pic.size = Vector2(W, H)
	_pic.draw.connect(_paint)
	add_child(_pic)

func texture() -> ViewportTexture:
	return get_texture()

## a lit screen face showing the station (unshaded, a little over-bright the way a panel reads in a dim room)
func screen_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = get_texture()
	m.albedo_color = Color(1.15, 1.15, 1.15)
	return m

func set_channel(i: int) -> void:
	channel = posmod(i, CHANNELS.size())
	t = 0.0
	channel_changed.emit(String(CHANNELS[channel].name))

func channel_id() -> String:
	return String(CHANNELS[channel].id)

func _process(dt: float) -> void:
	t += dt
	_pic.queue_redraw()

# ----------------------------------------------------------------------------------------------------- drawing
func _txt(s: String, p: Vector2, size_px: int, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_pic.draw_string(_font, p, s, align, width, size_px, col)

func _paint() -> void:
	var ch: Dictionary = CHANNELS[channel]
	match String(ch.id):
		"news": _news(ch)
		"racing": _racing(ch)
		"killbox": _killbox(ch)
		"wild": _wild(ch)
		"home": _home(ch)
		_: _adbreak(ch)
	# the channel bug, top right, on every channel
	_pic.draw_rect(Rect2(W - 150, 12, 138, 26), Color(0, 0, 0, 0.45))
	_txt("%d  %s" % [ch.num, ch.name], Vector2(W - 144, 31), 14, Color(1, 1, 1, 0.9))
	# the channel number big for a moment after a flip
	if t < 1.2:
		_txt("CH %d" % ch.num, Vector2(24, 52), 34, Color(0.3, 1.0, 0.4, 1.2 - t))

func _news(ch: Dictionary) -> void:
	var seg := int(t / 7.0) % (HEADLINES.size() + 1)
	_pic.draw_rect(Rect2(0, 0, W, H), ch.a)
	for k in 9:      # the studio's light panels behind the desk
		var x := 20.0 + k * 70.0
		_pic.draw_rect(Rect2(x, 40, 50, 170), Color(0.12, 0.3, 0.6, 0.35 + 0.2 * sin(t * 0.7 + k)))
	if seg < HEADLINES.size():
		# the anchor at the desk
		var ax := 200.0
		_pic.draw_circle(Vector2(ax, 132), 30, Color(0.55, 0.4, 0.32))
		_pic.draw_rect(Rect2(ax - 22, 100, 44, 20), Color(0.12, 0.08, 0.06))
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(ax - 62, 250), Vector2(ax - 40, 168), Vector2(ax + 40, 168), Vector2(ax + 62, 250)]), Color(0.1, 0.12, 0.18))
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(ax - 8, 168), Vector2(ax + 8, 168), Vector2(ax, 196)]), Color(0.85, 0.85, 0.9))
		_pic.draw_rect(Rect2(60, 238, 330, 40), Color(0.15, 0.18, 0.25))
		# the story's picture on the wall screen
		_pic.draw_rect(Rect2(410, 70, 200, 130), Color(0.02, 0.04, 0.08))
		_story_picture(seg, Rect2(414, 74, 192, 122))
		var h: Array = HEADLINES[seg]
		_pic.draw_rect(Rect2(0, 262, W, 34), ch.b)
		_txt(String(h[0]), Vector2(16, 286), 20, Color.WHITE)
		_pic.draw_rect(Rect2(0, 296, W, 26), Color(0.95, 0.95, 0.97))
		_txt(String(h[1]), Vector2(16, 314), 13, Color(0.1, 0.1, 0.15), W - 30)
	else:
		_weather_map(ch)
	# the ticker
	_pic.draw_rect(Rect2(0, 324, W, 36), Color(0.02, 0.05, 0.12))
	_pic.draw_rect(Rect2(0, 324, 86, 36), ch.b)
	_txt("LIVE", Vector2(18, 348), 18, Color.WHITE)
	var off := fmod(t * 70.0, 1400.0)
	_txt(TICKER + TICKER, Vector2(96 - off, 348), 15, Color(1, 1, 1, 0.95))
	_pic.draw_rect(Rect2(0, 324, 86, 36), ch.b)
	_txt("LIVE", Vector2(18, 348), 18, Color.WHITE)

func _story_picture(seg: int, r: Rect2) -> void:
	match seg:
		0, 2:   # the city skyline at dusk
			_pic.draw_rect(r, Color(0.25, 0.18, 0.4))
			for k in 12:
				var bw := r.size.x / 12.0
				var bh := r.size.y * (0.3 + 0.55 * fposmod(sin(k * 12.9898) * 43.7, 1.0))
				_pic.draw_rect(Rect2(r.position.x + k * bw, r.end.y - bh, bw - 2, bh), Color(0.08, 0.09, 0.14))
				for w in 4:
					_pic.draw_rect(Rect2(r.position.x + k * bw + 3, r.end.y - bh + 6 + w * 10, 3, 3), Color(1.0, 0.85, 0.5, 0.8))
		1:      # the circuit
			_pic.draw_rect(r, Color(0.05, 0.05, 0.07))
			var c := r.get_center()
			_pic.draw_arc(c, 48, 0, TAU, 40, Color(0.5, 0.5, 0.55), 10)
			var a := t * 1.5
			_pic.draw_circle(c + Vector2(cos(a), sin(a)) * 48, 6, Color(1.0, 0.7, 0.1))
		3:      # the aurora
			_pic.draw_rect(r, Color(0.02, 0.04, 0.1))
			for k in 5:
				var y := r.position.y + 30 + k * 10 + sin(t + k) * 6
				_pic.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y - 20), Color(0.2, 1.0, 0.6, 0.4), 6)
		4:      # the dome
			_pic.draw_rect(r, Color(0.02, 0.2, 0.35))
			_pic.draw_arc(r.get_center() + Vector2(0, 40), 60, PI, TAU, 30, Color(0.7, 0.95, 1.0), 4)
		_:      # the market line
			_pic.draw_rect(r, Color(0.05, 0.08, 0.1))
			var pts := PackedVector2Array()
			for k in 20:
				pts.append(Vector2(r.position.x + k * r.size.x / 19.0, r.get_center().y + sin(k * 0.8 + t) * 18 - k * 1.5))
			_pic.draw_polyline(pts, Color(0.3, 1.0, 0.5), 3)

func _weather_map(ch: Dictionary) -> void:
	_pic.draw_rect(Rect2(0, 0, W, 324), Color(0.04, 0.1, 0.22))
	_pic.draw_rect(Rect2(60, 50, 520, 260), Color(0.12, 0.28, 0.2))
	_txt("WEATHER · TODAY", Vector2(60, 40), 22, Color.WHITE)
	for w: Array in WEATHER:
		var p := Vector2(60, 50) + (w[2] as Vector2) * Vector2(520, 260)
		var warm := float(String(w[1]).trim_suffix("°")) > 20.0
		_pic.draw_circle(p, 16, Color(1.0, 0.6, 0.2) if warm else Color(0.6, 0.85, 1.0))
		_txt(String(w[1]), p + Vector2(-12, 6), 14, Color(0.05, 0.05, 0.1))
		_txt(String(w[0]), p + Vector2(20, 5), 13, Color.WHITE)

func _racing(ch: Dictionary) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), ch.a)
	_txt("GRID RACING TONIGHT", Vector2(24, 44), 26, ch.b)
	_txt("NEXUS GRAND PRIX · LAP %d / 12" % (1 + int(t / 6.0) % 12), Vector2(24, 70), 15, Color(1, 1, 1, 0.8))
	# the lap map
	var c := Vector2(200, 210)
	var pts := PackedVector2Array()
	for k in 33:
		var a := k * TAU / 32.0
		pts.append(c + Vector2(cos(a) * 140 + sin(a * 2.0) * 25, sin(a) * 90))
	_pic.draw_polyline(pts, Color(0.35, 0.35, 0.4), 12)
	_pic.draw_polyline(pts, Color(0.15, 0.15, 0.18), 6)
	for i in 6:
		var a := t * 0.9 - i * 0.22
		var p := c + Vector2(cos(a) * 140 + sin(a * 2.0) * 25, sin(a) * 90)
		_pic.draw_circle(p, 7, Color.from_hsv(i / 6.0, 0.8, 1.0))
	# the order
	_pic.draw_rect(Rect2(400, 96, 220, 210), Color(0, 0, 0, 0.55))
	for i in 6:
		var who: String = RACERS[(i + int(t / 9.0)) % RACERS.size()]
		_pic.draw_rect(Rect2(406, 104 + i * 33, 6, 26), Color.from_hsv(i / 6.0, 0.8, 1.0))
		_txt("%d  %s" % [i + 1, who], Vector2(420, 124 + i * 33), 17, Color.WHITE)
		_txt("+%.1f" % (i * 1.37 + fmod(t, 1.0) * 0.1) if i > 0 else "LEADER", Vector2(540, 124 + i * 33), 13, Color(1, 1, 1, 0.6))

func _killbox(ch: Dictionary) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), ch.a)
	# the arena from the drone: decks, cover, the zone
	for k in 7:
		_pic.draw_rect(Rect2(40 + k * 82, 140 + (k % 3) * 30, 60, 90), Color(0.15, 0.1, 0.25))
		_pic.draw_rect(Rect2(40 + k * 82, 140 + (k % 3) * 30, 60, 4), ch.b * Color(1, 1, 1, 0.8))
	var zx := 320.0 + sin(t * 0.3) * 60.0
	_pic.draw_arc(Vector2(zx, 230), 60, 0, TAU, 40, Color(1.0, 0.8, 0.2, 0.8), 3)
	for i in 8:
		var p := Vector2(80 + fmod(i * 97.0 + t * (20 + i * 5), 480.0), 200 + sin(t + i) * 50)
		_pic.draw_circle(p, 5, Color(0.2, 0.7, 1.0) if i % 2 == 0 else Color(1.0, 0.3, 0.3))
		if fmod(t * 3.0 + i, 4.0) < 0.15:
			_pic.draw_line(p, p + Vector2(40, -10), Color(1, 1, 0.6), 2)
	# the score bar
	_pic.draw_rect(Rect2(180, 14, 280, 44), Color(0, 0, 0, 0.7))
	var blue := 3 + int(t / 11.0) % 4
	var red := 2 + int(t / 13.0) % 4
	_txt("%d" % blue, Vector2(200, 46), 28, Color(0.3, 0.7, 1.0))
	_txt("%d" % red, Vector2(424, 46), 28, Color(1.0, 0.35, 0.35))
	var clock := 120 - int(t) % 120
	_txt("ROUND %d · %d:%02d" % [1 + blue + red, clock / 60, clock % 60], Vector2(248, 42), 15, Color.WHITE)
	# the kill feed
	for i in 4:
		var kf: Array = KILLFEED[(i + int(t / 3.0)) % KILLFEED.size()]
		_pic.draw_rect(Rect2(410, 74 + i * 26, 220, 22), Color(0, 0, 0, 0.5))
		_txt("%s  »  %s" % [kf[0], kf[1]], Vector2(418, 90 + i * 26), 13, Color(1, 1, 1, 0.9))
	_txt("KILLBOX LIVE · FRACTURE FLOOR", Vector2(24, 340), 15, ch.b)

func _wild(ch: Dictionary) -> void:
	# dusk: sky, sun, three ridges, the river, birds
	for k in 18:
		var y := k * 12.0
		_pic.draw_rect(Rect2(0, y, W, 13), Color(0.95, 0.55, 0.3).lerp(Color(0.25, 0.2, 0.45), k / 17.0).lerp(Color(0.95, 0.75, 0.4), 0.0))
	_pic.draw_circle(Vector2(430, 170 + sin(t * 0.05) * 4), 34, Color(1.0, 0.85, 0.5))
	for r in 3:
		var pts := PackedVector2Array([Vector2(0, H)])
		for k in 17:
			var x := k * W / 16.0
			pts.append(Vector2(x, 170 + r * 40 + sin(k * (0.7 + r * 0.3) + r + t * 0.02) * (24 - r * 5)))
		pts.append(Vector2(W, H))
		_pic.draw_colored_polygon(pts, Color(0.12, 0.2, 0.14).darkened(0.25 * r))
	_pic.draw_rect(Rect2(0, 300, W, 60), Color(0.2, 0.28, 0.4))
	for i in 5:
		var bx := fmod(60.0 + i * 120.0 + t * 25.0, W + 40.0) - 20.0
		var by := 90.0 + i * 13.0 + sin(t * 2.0 + i) * 5.0
		var flap := sin(t * 6.0 + i) * 6.0
		_pic.draw_polyline(PackedVector2Array([Vector2(bx - 10, by - flap), Vector2(bx, by), Vector2(bx + 10, by - flap)]), Color(0.08, 0.06, 0.08), 2)
	# the herd along the far bank
	for i in 4:
		var hx := fmod(120.0 + i * 36.0 + t * 8.0, W + 80.0) - 40.0
		_pic.draw_rect(Rect2(hx, 282, 24, 10), Color(0.1, 0.08, 0.06))
		_pic.draw_rect(Rect2(hx + 20, 276, 7, 9), Color(0.1, 0.08, 0.06))
	var line: String = WILD_LINES[int(t / 6.0) % WILD_LINES.size()]
	_pic.draw_rect(Rect2(40, 300, W - 80, 36), Color(0, 0, 0, 0.55))
	_txt(line, Vector2(52, 324), 14, Color(1, 1, 0.92), W - 104)
	_txt("WILD FRACTURE", Vector2(24, 44), 24, ch.b)

func _home(ch: Dictionary) -> void:
	var p: Array = PRODUCTS[int(t / 8.0) % PRODUCTS.size()]
	_pic.draw_rect(Rect2(0, 0, W, H), ch.a)
	_pic.draw_rect(Rect2(0, 0, W, 60), ch.b)
	_txt("HAVEN HOME · LIVE", Vector2(24, 40), 24, Color.WHITE)
	# the piece on its turntable
	var c := Vector2(200, 210)
	_pic.draw_circle(c + Vector2(0, 70), 110, Color(0.82, 0.78, 0.72))
	var spin := sin(t * 0.8) * 20.0
	_pic.draw_rect(Rect2(c.x - 90 + spin * 0.2, c.y - 20, 180, 60), Color(0.15, 0.36, 0.26) if String(p[0]).contains("Sofa") else Color(0.35, 0.25, 0.18))
	_pic.draw_rect(Rect2(c.x - 90 + spin * 0.2, c.y - 60, 180, 44), Color(0.12, 0.3, 0.22) if String(p[0]).contains("Sofa") else Color(0.42, 0.3, 0.22))
	_txt(String(p[0]).to_upper(), Vector2(360, 140), 24, Color(0.15, 0.1, 0.08))
	_txt(String(p[1]), Vector2(360, 170), 15, Color(0.3, 0.25, 0.2), 260)
	_txt("%d NEX" % int(p[2]), Vector2(360, 220), 34, ch.b)
	var pulse := 0.6 + 0.4 * sin(t * 4.0)
	_pic.draw_rect(Rect2(360, 248, 210, 44), Color(0.85, 0.2, 0.2, pulse))
	_txt("CALL NOW · 555-HAVEN", Vector2(372, 277), 17, Color.WHITE)
	_txt("In the Galleria and on the avenue", Vector2(360, 318), 13, Color(0.3, 0.25, 0.2))

func _adbreak(ch: Dictionary) -> void:
	var i := int(t / 6.0) % ADS.size()
	var a: Array = ADS[i]
	var tex: Texture2D = _ads[i]
	_pic.draw_rect(Rect2(0, 0, W, H), ch.a)
	if tex:
		# cover the frame, drifting slowly (the Ken Burns move)
		var sz := tex.get_size()
		var k := maxf(W / sz.x, H / sz.y) * (1.08 + 0.04 * sin(t * 0.5))
		var d := sz * k
		_pic.draw_texture_rect(tex, Rect2(Vector2(W, H) * 0.5 - d * 0.5 + Vector2(sin(t * 0.3) * 10, 0), d), false)
	_pic.draw_rect(Rect2(0, 270, W, 90), Color(0, 0, 0, 0.6))
	_txt(String(a[1]), Vector2(24, 304), 26, Color.WHITE)
	_txt(String(a[2]), Vector2(24, 334), 15, Color(1, 1, 1, 0.85))

# ----------------------------------------------------------------------------------------------------- watching
## the full-screen set: the picture, CH ◀ ▶, the channel's name, CLOSE. Returns the overlay (signal `closed` on it).
func watch(parent: Node) -> Control:
	var o := Control.new()
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_user_signal("closed")
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = get_texture()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_bottom = -64
	o.add_child(pic)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -58
	bar.offset_bottom = -6
	bar.offset_left = 12
	bar.offset_right = -12
	bar.add_theme_constant_override("separation", 10)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	o.add_child(bar)
	var name_l := Label.new()
	var b_prev := Button.new()
	b_prev.text = "◀ CH"
	b_prev.custom_minimum_size = Vector2(110, 48)
	b_prev.pressed.connect(func(): set_channel(channel - 1))
	bar.add_child(b_prev)
	name_l.custom_minimum_size = Vector2(240, 48)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.text = "%d · %s" % [CHANNELS[channel].num, CHANNELS[channel].name]
	bar.add_child(name_l)
	var b_next := Button.new()
	b_next.text = "CH ▶"
	b_next.custom_minimum_size = Vector2(110, 48)
	b_next.pressed.connect(func(): set_channel(channel + 1))
	bar.add_child(b_next)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(120, 48)
	close.pressed.connect(func():
		o.emit_signal("closed")
		o.queue_free())
	bar.add_child(close)
	channel_changed.connect(func(n: String): if is_instance_valid(name_l): name_l.text = "%d · %s" % [CHANNELS[channel].num, n])
	parent.add_child(o)
	return o
