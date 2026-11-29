extends SubViewport
## World Fracture television (owner, Nov 28: "nothing shows up on TV … Create tv shows for tv"): six channels drawn live
## into a 640×360 texture any screen in the game can wear (`TvStation.shared(tree)` → `texture()`, or `screen_material()`
## for a lit screen face). One station runs for the whole game, so every TV in a scene shows the same broadcast and costs
## one small viewport. `watch(parent)` opens it full screen with CH ◀ ▶, GUIDE and CLOSE.
##
## Shows (owner, Nov 29: "so players can watch tv like GTA on down time … about 8 shows and 5 episodes each", then the owner's own lineup of ten): data/tv/shows.json
## holds the owner's ten shows (five episodes each, six for No Angels with its reunion special). GUIDE lists them; an episode plays as a title card, then its scenes line by line
## (place, speaker, caption) over the show's look, voiced from audio/tv/<show>_<ep>_<line>.ogg when the clip ships (a line
## with no clip is timed by its length). The next episode of the show follows; watched episodes are kept in user://tv_seen.json.
## `play_episode(show, ep)`, `stop_episode()`, signals `episode_changed(text)` / `episode_finished(show_id, ep)`.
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
signal episode_changed(text: String)
signal episode_finished(show_id: String, ep: int)

const Sound := preload("res://scripts/audio/sound.gd")
const SHOWS_PATH := "res://data/tv/shows.json"
const SEEN_PATH := "user://tv_seen.json"
const VOICE_PATH := "res://audio/tv/%s_%d_%02d.ogg"
const TITLE_S := 3.5
## the sets the four new looks draw (news, racing, killbox and wild reuse the channel art): [base, accent]
const LOOK_COL := {
	"news": [Color(0.06, 0.16, 0.38), Color(0.85, 0.12, 0.18)],
	"racing": [Color(0.05, 0.05, 0.08), Color(1.0, 0.72, 0.1)],
	"killbox": [Color(0.08, 0.02, 0.12), Color(0.2, 0.95, 1.0)],
	"wild": [Color(0.1, 0.16, 0.1), Color(0.95, 0.75, 0.35)],
	"noir": [Color(0.03, 0.04, 0.08), Color(0.95, 0.25, 0.32)],
	"sitcom": [Color(0.86, 0.72, 0.52), Color(0.9, 0.38, 0.22)],
	"studio": [Color(0.09, 0.05, 0.2), Color(1.0, 0.76, 0.2)],
	"kitchen": [Color(0.88, 0.86, 0.8), Color(0.8, 0.36, 0.14)],
	"signal": [Color(0.02, 0.07, 0.08), Color(0.3, 1.0, 0.7)],
	"luxe": [Color(0.12, 0.08, 0.16), Color(0.95, 0.8, 0.45)],
	"pit": [Color(0.07, 0.05, 0.04), Color(1.0, 0.45, 0.1)],
	"horror": [Color(0.03, 0.02, 0.03), Color(0.75, 0.1, 0.1)],
	"street": [Color(0.03, 0.03, 0.06), Color(1.0, 0.2, 0.15)],
	"house": [Color(0.8, 0.84, 0.7), Color(0.25, 0.55, 0.7)],
	"confess": [Color(0.1, 0.04, 0.12), Color(1.0, 0.3, 0.55)],
}

var shows: Array = []
var _ep: Dictionary = {}
var _seen: Dictionary = {}

func _ready() -> void:
	size = Vector2i(W, H)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	transparent_bg = false
	disable_3d = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = ThemeDB.fallback_font
	shows = load_shows()
	_seen = _load_seen()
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
	_ep = {}
	Sound.voice_stop()
	channel = posmod(i, CHANNELS.size())
	t = 0.0
	channel_changed.emit(String(CHANNELS[channel].name))

func channel_id() -> String:
	return String(CHANNELS[channel].id)

func _process(dt: float) -> void:
	t += dt
	if not _ep.is_empty():
		_step_episode(dt)
	_pic.queue_redraw()

# ----------------------------------------------------------------------------------------------------- drawing
func _txt(s: String, p: Vector2, size_px: int, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_pic.draw_string(_font, p, s, align, width, size_px, col)

func _paint() -> void:
	var ch: Dictionary = CHANNELS[channel]
	if not _ep.is_empty():
		_episode_frame()
		_pic.draw_rect(Rect2(W - 190, 12, 178, 26), Color(0, 0, 0, 0.45))
		_txt(String(shows[_ep.si].channel), Vector2(W - 184, 31), 14, Color(1, 1, 1, 0.9))
		return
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


# ----------------------------------------------------------------------------------------------------- the shows
static func load_shows() -> Array:
	if not FileAccess.file_exists(SHOWS_PATH):
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHOWS_PATH))
	if d is Dictionary and (d as Dictionary).get("shows") is Array:
		return (d as Dictionary).shows
	return []

## an episode's scenes as one list of {place, who, text}, in order
## (a scene's optional third entry is its runtime in seconds: the lines are spaced out to fill it; a line with no speaker is a
## stage direction, shown on screen and not voiced)
static func flatten(episode: Dictionary) -> Array:
	var out: Array = []
	for sc: Array in episode.get("scenes", []):
		var first := out.size()
		var est := 0.0
		for l: Array in sc[1]:
			out.append({ "place": String(sc[0]), "who": String(l[0]), "text": String(l[1]), "pause": 0.0 })
			est += estimate(String(l[1]))
		var n: int = (sc[1] as Array).size()
		if sc.size() > 2 and n > 0 and float(sc[2]) > est:
			var gap := (float(sc[2]) - est) / n
			for k in n:
				out[first + k].pause = gap
	return out

## seconds a line holds with no clip: reading time
static func estimate(text: String) -> float:
	return maxf(2.6, text.length() * 0.055 + 1.2)

## how long a line holds: its clip (when it has one) plus a beat, plus the scene's share of its runtime
static func line_len(ln: Dictionary, clip_secs: float) -> float:
	var base := clip_secs + 0.6 if clip_secs > 0.0 else estimate(String(ln.text))
	return base + float(ln.get("pause", 0.0))

static func voice_file(show_id: String, ep: int, line: int) -> String:
	return VOICE_PATH % [show_id, ep, line]

func _load_seen() -> Dictionary:
	if not FileAccess.file_exists(SEEN_PATH):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SEEN_PATH))
	return d if d is Dictionary else {}

func _save_seen() -> void:
	var f := FileAccess.open(SEEN_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_seen))

func seen(show_id: String, ep: int) -> bool:
	return _seen.has("%s:%d" % [show_id, ep])

func playing() -> bool:
	return not _ep.is_empty()

## "THE MORNING DESK · E2 The Parking Dispute"
func now_playing() -> String:
	if _ep.is_empty():
		return ""
	var sh: Dictionary = shows[_ep.si]
	return "%s · E%d %s" % [String(sh.title), int(_ep.ei) + 1, String(sh.episodes[_ep.ei].title)]

func play_episode(si: int, ei: int) -> bool:
	if si < 0 or si >= shows.size():
		return false
	var eps: Array = shows[si].episodes
	if ei < 0 or ei >= eps.size():
		return false
	var lines := flatten(eps[ei])
	if lines.is_empty():
		return false
	Sound.voice_stop()
	_ep = { "si": si, "ei": ei, "lines": lines, "i": -1, "t": 0.0, "len": TITLE_S }
	t = 0.0
	episode_changed.emit(now_playing())
	return true

func stop_episode() -> void:
	if _ep.is_empty():
		return
	_ep = {}
	Sound.voice_stop()
	channel_changed.emit(String(CHANNELS[channel].name))

## skip to the next line (or the next episode at the last line)
func skip_line() -> void:
	if not _ep.is_empty():
		_ep.t = float(_ep.len)

func _step_episode(dt: float) -> void:
	_ep.t = float(_ep.t) + dt
	if float(_ep.t) < float(_ep.len):
		return
	var n: int = int(_ep.i) + 1
	var lines: Array = _ep.lines
	if n >= lines.size():
		_finish_episode()
		return
	_ep.i = n
	_ep.t = 0.0
	var ln: Dictionary = lines[n]
	var voiced := 0.0
	if not String(ln.who).is_empty():
		voiced = Sound.voice_path(voice_file(String(shows[_ep.si].id), int(_ep.ei) + 1, n + 1))
	_ep.len = line_len(ln, voiced)

func _finish_episode() -> void:
	var si: int = _ep.si
	var ei: int = _ep.ei
	var sid := String(shows[si].id)
	_seen["%s:%d" % [sid, ei]] = true
	_save_seen()
	episode_finished.emit(sid, ei)
	if ei + 1 < (shows[si].episodes as Array).size():
		play_episode(si, ei + 1)
	else:
		stop_episode()

# ----------------------------------------------------------------------------------------------------- an episode on screen
func _episode_frame() -> void:
	var sh: Dictionary = shows[_ep.si]
	var look := String(sh.look)
	var col: Array = LOOK_COL.get(look, LOOK_COL.news)
	var base: Color = col[0]
	var acc: Color = col[1]
	var i: int = _ep.i
	if i < 0:
		_title_card(sh, base, acc)
		return
	var ln: Dictionary = (_ep.lines as Array)[i]
	match look:
		"news": _set_news(base, acc)
		"racing": _racing({ "a": base, "b": acc })
		"killbox": _killbox({ "a": base, "b": acc })
		"wild": _wild({ "a": base, "b": acc })
		"noir": _set_noir(base, acc)
		"sitcom": _set_sitcom(base, acc)
		"studio": _set_studio(base, acc)
		"signal": _set_signal(base, acc)
		"luxe": _set_luxe(base, acc)
		"pit": _set_pit(base, acc)
		"horror": _set_horror(base, acc)
		"street": _set_street(base, acc)
		"house": _set_sitcom(base, acc)
		"confess": _set_confess(base, acc)
		_: _set_kitchen(base, acc)
	if not String(ln.who).is_empty() and look == "noir":
		_silhouettes(String(ln.who), acc)
	# the place card, the speaker's name and the caption
	_pic.draw_rect(Rect2(0, 0, 8, H), acc)
	_pic.draw_rect(Rect2(24, 258, 14 + 7.4 * String(ln.place).length(), 20), Color(0, 0, 0, 0.7))
	_txt(String(ln.place).to_upper(), Vector2(30, 273), 12, Color(1, 1, 1, 0.9))
	var action := String(ln.who).is_empty()
	var who := String(ln.who).replace("_", " ").to_upper()
	var tag := Color(0.6, 0.65, 0.75) if action else Color.from_hsv(float(posmod(hash(String(ln.who)), 360)) / 360.0, 0.55, 1.0)
	_pic.draw_rect(Rect2(24, 282, W - 48, 70), Color(0.02, 0.02, 0.04, 0.95))
	_pic.draw_rect(Rect2(24, 282, 6, 70), tag)
	_txt("SCENE" if action else who, Vector2(40, 300), 13, tag)
	_pic.draw_multiline_string(_font, Vector2(40, 320), String(ln.text), HORIZONTAL_ALIGNMENT_LEFT, W - 84, 15, 2, Color(0.82, 0.86, 0.95) if action else Color.WHITE)

	# the bar: how far through the episode
	var n := float((_ep.lines as Array).size())
	_pic.draw_rect(Rect2(0, H - 4, W, 4), Color(0, 0, 0, 0.5))
	_pic.draw_rect(Rect2(0, H - 4, W * (i + 1) / n, 4), acc)

func _title_card(sh: Dictionary, base: Color, acc: Color) -> void:
	var a := clampf(minf(float(_ep.t) / 0.5, (TITLE_S - float(_ep.t)) / 0.5), 0.0, 1.0)
	_pic.draw_rect(Rect2(0, 0, W, H), base.darkened(0.6))
	_pic.draw_rect(Rect2(0, 150, W, 4), Color(acc, a))
	_txt(String(sh.title).to_upper(), Vector2(40, 130), 34, Color(1, 1, 1, a), W - 80)
	_txt("EPISODE %d" % (int(_ep.ei) + 1), Vector2(40, 190), 15, Color(acc, a))
	_txt(String(sh.episodes[_ep.ei].title), Vector2(40, 222), 24, Color(1, 1, 1, a), W - 80)
	_txt("%s · %s" % [String(sh.genre), String(sh.channel)], Vector2(40, 262), 14, Color(1, 1, 1, 0.7 * a))

func _set_news(base: Color, acc: Color) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	for k in 9:
		_pic.draw_rect(Rect2(20.0 + k * 70.0, 40, 50, 170), Color(0.12, 0.3, 0.6, 0.35 + 0.2 * sin(t * 0.7 + k)))
	for ax in [220.0, 420.0]:
		_pic.draw_circle(Vector2(ax, 128), 28, Color(0.55, 0.4, 0.32))
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(ax - 58, 262), Vector2(ax - 38, 164), Vector2(ax + 38, 164), Vector2(ax + 58, 262)]), Color(0.1, 0.12, 0.18))
	_pic.draw_rect(Rect2(120, 236, 400, 28), Color(0.15, 0.18, 0.25))
	_pic.draw_rect(Rect2(0, 262, W, 8), acc)

func show_look() -> String:
	return String(shows[_ep.si].look) if not _ep.is_empty() else ""

## the room behind a noir scene, from its place card: an office or the precinct, a warehouse or garage, else the rainy street
func _noir_room() -> String:
	if _ep.is_empty() or int(_ep.i) < 0:
		return "street"
	var pl := String(((_ep.lines as Array)[_ep.i] as Dictionary).place).to_lower()
	for w in ["warehouse", "storage", "garage", "loading", "yard", "harbor"]:
		if pl.contains(w):
			return "warehouse"
	for w in ["precinct", "office", "records", "interrogation", "evidence", "apartment", "residence", "restaurant", "room"]:
		if pl.contains(w):
			return "office"
	return "street"

## whoever is speaking, as a lit silhouette on one side of the frame (a different side and skin tone per name)
func _silhouettes(who: String, acc: Color) -> void:
	var h := absi(hash(who))
	var x := 170.0 if h % 2 == 0 else 470.0
	var skin := Color.from_hsv(0.07, 0.35 + float(h % 3) * 0.08, 0.3 + float(h % 4) * 0.07)
	var bob := sin(t * 7.0) * 1.5
	_pic.draw_colored_polygon(PackedVector2Array([Vector2(x - 66, 282), Vector2(x - 44, 214 + bob), Vector2(x + 44, 214 + bob), Vector2(x + 66, 282)]), Color(0.05, 0.06, 0.1))
	_pic.draw_circle(Vector2(x, 186 + bob), 25, skin)
	_pic.draw_rect(Rect2(x - 26, 158 + bob, 52, 14), Color(0.05, 0.04, 0.05))
	_pic.draw_rect(Rect2(x - 2, 214 + bob, 4, 40), Color(acc, 0.55))

func _set_noir(base: Color, acc: Color) -> void:
	match _noir_room():
		"office":
			_noir_office(base, acc)
			return
		"warehouse":
			_noir_warehouse(base, acc)
			return
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	# the window: a skyline of lit panes behind rain
	for k in 14:
		var bh := 70.0 + 120.0 * fposmod(sin(k * 12.9898) * 43.7, 1.0)
		_pic.draw_rect(Rect2(20.0 + k * 44.0, 250 - bh, 38, bh), Color(0.07, 0.08, 0.13))
		for w in 5:
			if fposmod(sin(k * 7.1 + w) * 91.0, 1.0) > 0.55:
				_pic.draw_rect(Rect2(26.0 + k * 44.0, 258 - bh + w * 18, 6, 8), Color(1.0, 0.8, 0.4, 0.8))
	_pic.draw_rect(Rect2(500, 70, 110, 34), Color(acc, 0.85 + 0.15 * sin(t * 9.0)))
	for d in 70:
		var x := fposmod(d * 53.0 + t * 40.0, W)
		var y := fposmod(d * 29.0 + t * 380.0, 270.0)
		_pic.draw_line(Vector2(x, y), Vector2(x - 4, y + 16), Color(0.7, 0.8, 1.0, 0.35), 1)

func _noir_office(base: Color, acc: Color) -> void:
	# a precinct office: a blind of light across the wall, a desk, a lamp
	_pic.draw_rect(Rect2(0, 0, W, H), Color(0.09, 0.08, 0.1))
	_pic.draw_rect(Rect2(0, 230, W, 130), Color(0.13, 0.1, 0.09))
	_pic.draw_rect(Rect2(380, 40, 190, 150), Color(0.03, 0.05, 0.1))
	for k in 9:
		_pic.draw_rect(Rect2(380, 44.0 + k * 17.0, 190, 6), Color(0.5, 0.6, 0.8, 0.45))
	_pic.draw_rect(Rect2(60, 200, 300, 14), Color(0.2, 0.14, 0.1))
	_pic.draw_rect(Rect2(80, 214, 10, 40), Color(0.2, 0.14, 0.1))
	_pic.draw_rect(Rect2(330, 214, 10, 40), Color(0.2, 0.14, 0.1))
	_pic.draw_circle(Vector2(300, 176), 20, Color(1.0, 0.85, 0.5, 0.18))
	_pic.draw_rect(Rect2(296, 180, 4, 20), Color(0.35, 0.35, 0.38))
	_pic.draw_rect(Rect2(0, 0, 8, H), acc)

func _noir_warehouse(base: Color, acc: Color) -> void:
	# a warehouse or garage: concrete pillars, hanging lamps, a pool of light on the floor
	_pic.draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.05, 0.07))
	_pic.draw_rect(Rect2(0, 240, W, 120), Color(0.1, 0.1, 0.12))
	for k in 5:
		_pic.draw_rect(Rect2(40.0 + k * 140.0, 40, 26, 200), Color(0.12, 0.12, 0.15))
	for k in 3:
		var lx := 140.0 + k * 180.0
		_pic.draw_line(Vector2(lx, 0), Vector2(lx, 60), Color(0.3, 0.3, 0.3), 2)
		_pic.draw_circle(Vector2(lx, 66), 10, Color(1.0, 0.85, 0.55, 0.9 - 0.25 * float(fposmod(sin(t * 11.0 + k) * 31.0, 1.0) > 0.85)))
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(lx - 8, 70), Vector2(lx + 8, 70), Vector2(lx + 70, 250), Vector2(lx - 70, 250)]), Color(1.0, 0.85, 0.55, 0.06))
	for k in 6:
		_pic.draw_rect(Rect2(60.0 + k * 90.0, 224, 52, 26), Color(0.22, 0.17, 0.1))

func _set_sitcom(base: Color, acc: Color) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	_pic.draw_rect(Rect2(0, 230, W, 130), base.darkened(0.25))
	_pic.draw_rect(Rect2(60, 50, 150, 110), Color(0.6, 0.8, 0.95))
	_pic.draw_rect(Rect2(133, 50, 4, 110), base.darkened(0.3))
	_pic.draw_rect(Rect2(300, 150, 250, 80), acc.darkened(0.2))
	_pic.draw_rect(Rect2(290, 120, 270, 42), acc)
	_pic.draw_rect(Rect2(580, 90, 12, 140), Color(0.3, 0.2, 0.15))
	_pic.draw_circle(Vector2(586, 86), 24, Color(1.0, 0.92, 0.6))

func _set_studio(base: Color, acc: Color) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	_pic.draw_rect(Rect2(110, 40, 420, 150), Color(0.05, 0.1, 0.25))
	for k in 16:
		var bh := 20.0 + 100.0 * fposmod(sin(k * 3.7) * 47.0, 1.0)
		_pic.draw_rect(Rect2(110.0 + k * 26.0, 190 - bh, 24, bh), Color(0.1, 0.12, 0.3))
		_pic.draw_rect(Rect2(116.0 + k * 26.0, 196 - bh, 4, 4), Color(acc, 0.9))
	_pic.draw_rect(Rect2(0, 0, 90, H), base.darkened(0.3))
	_pic.draw_rect(Rect2(W - 90, 0, 90, H), base.darkened(0.3))
	_pic.draw_rect(Rect2(170, 214, 300, 46), Color(0.3, 0.18, 0.1))
	_pic.draw_circle(Vector2(240, 190), 20, Color(0.55, 0.4, 0.32))
	_pic.draw_circle(Vector2(400, 190), 20, Color(0.5, 0.36, 0.28))

func _set_signal(base: Color, acc: Color) -> void:
	# the relay station's control room: a wall of scopes, a glitching waveform, a porthole of stars
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	for k in 4:
		var r := Rect2(40.0 + k * 150.0, 60, 130, 90)
		_pic.draw_rect(r, Color(0.02, 0.12, 0.1))
		var pts := PackedVector2Array()
		for x in 14:
			pts.append(Vector2(r.position.x + x * r.size.x / 13.0, r.get_center().y + sin(x * 1.3 + t * (2.0 + k)) * 24.0 * (0.4 + 0.6 * fposmod(sin(t * 3.0 + k) * 9.0, 1.0))))
		_pic.draw_polyline(pts, acc, 2)
	_pic.draw_circle(Vector2(320, 205), 42, Color(0.01, 0.02, 0.06))
	for k in 18:
		_pic.draw_circle(Vector2(320.0 + sin(k * 5.1) * 34.0, 205.0 + cos(k * 3.3) * 34.0), 1.2, Color(1, 1, 1, 0.8))
	_pic.draw_arc(Vector2(320, 205), 42, 0, TAU, 32, Color(0.35, 0.4, 0.45), 5)
	for k in 5:
		_pic.draw_rect(Rect2(0, fposmod(t * 90.0 + k * 61.0, 280.0), W, 2), Color(acc, 0.12))

func _set_luxe(base: Color, acc: Color) -> void:
	# a penthouse terrace at dusk: the skyline through glass, a champagne tower, string lights
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	for k in 20:
		var bh := 40.0 + 120.0 * fposmod(sin(k * 4.3) * 41.0, 1.0)
		_pic.draw_rect(Rect2(k * 32.0, 220 - bh, 30, bh), Color(0.16, 0.12, 0.26))
		_pic.draw_rect(Rect2(k * 32.0 + 6, 226 - bh, 4, 4), Color(acc, 0.9))
	_pic.draw_rect(Rect2(0, 220, W, 140), Color(0.2, 0.15, 0.2))
	_pic.draw_rect(Rect2(0, 216, W, 6), acc)
	for k in 12:
		_pic.draw_circle(Vector2(30.0 + k * 54.0, 40 + sin(k + t) * 4.0), 5, Color(1.0, 0.9, 0.6, 0.9))
	for r in 4:
		for c in r + 1:
			_pic.draw_rect(Rect2(300.0 - r * 12.0 + c * 24.0, 150.0 + r * 16.0, 14, 14), Color(acc, 0.7))

func _set_pit(base: Color, acc: Color) -> void:
	# a basement fight pit: bare bulbs, a rope ring, the crowd's heads along the wall
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	_pic.draw_rect(Rect2(0, 160, W, 200), Color(0.15, 0.11, 0.09))
	for k in 30:
		_pic.draw_circle(Vector2(10.0 + k * 22.0, 150.0 + sin(t * 3.0 + k) * 5.0), 9, Color(0.1, 0.06, 0.05))
	for k in 3:
		_pic.draw_circle(Vector2(120.0 + k * 200.0, 36), 14, Color(1.0, 0.8, 0.4, 0.5 + 0.2 * sin(t * 4.0 + k)))
		_pic.draw_line(Vector2(120.0 + k * 200.0, 0), Vector2(120.0 + k * 200.0, 28), Color(0.3, 0.3, 0.3), 2)
	_pic.draw_rect(Rect2(150, 190, 340, 70), Color(0.26, 0.2, 0.16))
	for k in 3:
		_pic.draw_line(Vector2(150, 188.0 - k * 22.0), Vector2(490, 188.0 - k * 22.0), acc, 3)
	for px in [220.0, 420.0]:
		_pic.draw_circle(Vector2(px + sin(t * 2.0) * 8.0, 168), 16, Color(0.5, 0.36, 0.28))
		_pic.draw_rect(Rect2(px - 18 + sin(t * 2.0) * 8.0, 184, 36, 50), Color(0.15, 0.15, 0.2))

func _set_horror(base: Color, acc: Color) -> void:
	# a corridor with a flickering light and a figure at the far door
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	var lit := 0.35 + 0.65 * float(fposmod(sin(t * 17.0) * 43.0, 1.0) > 0.3)
	for k in 8:
		var inset := k * 34.0
		_pic.draw_rect(Rect2(inset, inset * 0.55, W - inset * 2.0, H - inset * 1.1), Color(0.07, 0.06, 0.07).lerp(Color(0.02, 0.02, 0.03), k / 8.0), false, 2)
	_pic.draw_rect(Rect2(270, 120, 100, 150), Color(0.01, 0.01, 0.02))
	var fy := 130.0 + sin(t * 0.8) * 3.0
	_pic.draw_circle(Vector2(320, fy), 10, Color(0.06, 0.06, 0.08))
	_pic.draw_rect(Rect2(310, fy + 8, 20, 70), Color(0.06, 0.06, 0.08))
	_pic.draw_circle(Vector2(320, 14), 28, Color(1.0, 0.9, 0.7, 0.16 * lit))
	_pic.draw_rect(Rect2(0, 0, W, H), Color(acc, 0.04 * lit))

func _set_street(base: Color, acc: Color) -> void:
	# a night road in motion: lane lines streaming past, a skyline, tail lights ahead
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	for k in 14:
		var bh := 30.0 + 100.0 * fposmod(sin(k * 6.1) * 37.0, 1.0)
		_pic.draw_rect(Rect2(k * 48.0, 160 - bh, 44, bh), Color(0.08, 0.07, 0.13))
	_pic.draw_colored_polygon(PackedVector2Array([Vector2(0, H), Vector2(W, H), Vector2(360, 160), Vector2(280, 160)]), Color(0.1, 0.1, 0.12))
	for k in 8:
		var d := fposmod(t * 1.4 + k / 8.0, 1.0)
		var y := 160.0 + d * d * 200.0
		var w := 3.0 + d * 12.0
		_pic.draw_rect(Rect2(320.0 - w * 0.5, y, w, 6.0 + d * 30.0), Color(1, 1, 1, 0.55))
	_pic.draw_rect(Rect2(290, 190, 60, 24), Color(0.12, 0.12, 0.14))
	_pic.draw_circle(Vector2(298, 202), 5, acc)
	_pic.draw_circle(Vector2(342, 202), 5, acc)
	for k in 16:
		var x := fposmod(k * 71.0 - t * 500.0, W)
		_pic.draw_line(Vector2(x, 262.0 + sin(k) * 10.0), Vector2(x + 50, 262.0 + sin(k) * 10.0), Color(1, 1, 1, 0.12), 1)

func _set_confess(base: Color, acc: Color) -> void:
	# the confessional booth: a sofa, a lit ON AIR sign, a single hot light and the mic on its arm
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	_pic.draw_rect(Rect2(0, 230, W, 130), base.darkened(0.3))
	_pic.draw_rect(Rect2(150, 170, 340, 70), acc.darkened(0.3))
	_pic.draw_rect(Rect2(140, 130, 360, 50), acc.darkened(0.15))
	_pic.draw_rect(Rect2(250, 40, 140, 38), Color(acc, 0.7 + 0.3 * sin(t * 3.0)))
	_txt("RECORDING", Vector2(268, 66), 18, Color.WHITE)
	_pic.draw_circle(Vector2(560, 100), 7, Color(0.2, 0.2, 0.22))
	_pic.draw_line(Vector2(560, 100), Vector2(520, 140), Color(0.3, 0.3, 0.32), 3)
	_pic.draw_circle(Vector2(320, 200), 30, Color(1.0, 0.85, 0.6, 0.08))

func _set_kitchen(base: Color, acc: Color) -> void:
	_pic.draw_rect(Rect2(0, 0, W, H), base)
	_pic.draw_rect(Rect2(0, 200, W, 160), Color(0.45, 0.42, 0.4))
	_pic.draw_rect(Rect2(0, 196, W, 8), acc)
	for k in 5:
		_pic.draw_circle(Vector2(80.0 + k * 120.0, 70), 22, Color(0.55, 0.55, 0.6))
		_pic.draw_rect(Rect2(78.0 + k * 120.0, 30, 4, 18), Color(0.3, 0.3, 0.33))
	for k in 6:
		var y := 190.0 - fposmod(t * 30.0 + k * 22.0, 120.0)
		_pic.draw_circle(Vector2(300.0 + sin(t + k) * 18.0 + k * 6.0, y), 6, Color(1, 1, 1, 0.25))
	_pic.draw_rect(Rect2(250, 150, 140, 50), Color(0.35, 0.35, 0.4))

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
	name_l.custom_minimum_size = Vector2(300, 48)
	name_l.clip_text = true
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.text = "%d · %s" % [CHANNELS[channel].num, CHANNELS[channel].name]
	bar.add_child(name_l)
	var b_next := Button.new()
	b_next.text = "CH ▶"
	b_next.custom_minimum_size = Vector2(110, 48)
	b_next.pressed.connect(func(): set_channel(channel + 1))
	bar.add_child(b_next)
	var b_guide := Button.new()
	b_guide.text = "GUIDE"
	b_guide.custom_minimum_size = Vector2(110, 48)
	b_guide.pressed.connect(func(): _guide(o))
	bar.add_child(b_guide)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(120, 48)
	close.pressed.connect(func():
		stop_episode()
		o.emit_signal("closed")
		o.queue_free())
	bar.add_child(close)
	channel_changed.connect(func(n: String): if is_instance_valid(name_l): name_l.text = "%d · %s" % [CHANNELS[channel].num, n])
	episode_changed.connect(func(n: String): if is_instance_valid(name_l): name_l.text = n)
	parent.add_child(o)
	return o

## the TV guide: every show with its five episodes (✓ = watched); choosing one plays it and closes the guide
func _guide(parent: Control) -> void:
	var g := Control.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.add_child(bg)
	var head := Label.new()
	head.text = "TV GUIDE"
	head.position = Vector2(24, 12)
	head.add_theme_font_size_override("font_size", 26)
	g.add_child(head)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(110, 44)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -134
	back.offset_top = 10
	back.offset_right = -24
	back.offset_bottom = 54
	back.pressed.connect(func(): g.queue_free())
	g.add_child(back)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_top = 64
	sc.offset_left = 24
	sc.offset_right = -24
	sc.offset_bottom = -12
	g.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	sc.add_child(box)
	for si in shows.size():
		var sh: Dictionary = shows[si]
		var title := Label.new()
		title.text = "%s   ·   %s · %s" % [String(sh.title).to_upper(), String(sh.genre), String(sh.channel)]
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_color_override("font_color", (LOOK_COL.get(String(sh.look), LOOK_COL.news) as Array)[1])
		box.add_child(title)
		var blurb := Label.new()
		blurb.text = String(sh.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.custom_minimum_size = Vector2(560, 0)
		blurb.add_theme_font_size_override("font_size", 13)
		box.add_child(blurb)
		var eps: Array = sh.episodes
		for ei in eps.size():
			var b := Button.new()
			b.text = "%s  E%d · %s" % ["✓" if seen(String(sh.id), ei) else "▶", ei + 1, String(eps[ei].title)]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 40)
			b.pressed.connect(func():
				play_episode(si, ei)
				g.queue_free())
			box.add_child(b)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		box.add_child(gap)
	parent.add_child(g)
