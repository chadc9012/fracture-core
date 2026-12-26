extends Control
## The DIRECTOR (owner, Dec 1: "I need the game to function more like destiny menus game play" — too many scattered
## buttons, cheap-looking menus, no clear loop). One screen replaces the globe's ☰ MENU dock, the way Destiny's Director is
## the one place you pick what to play:
##   DESTINATIONS  the world as Destiny's map: five SYSTEMS (the Core, the Wilds, the Frontier, the Ice, Sea & Sky) on a
##                 star chart; open one and its destinations come up as cards, each with what you can do there — PATROL
##                 (the land on foot, its Unique Scenarios), the story chapter that plays there, Nexus City's hub doors.
##   PLAYLISTS     Vanguard Strikes (the Rift Gate), the Crucible (Killbox), Fracture Royale, Raids, Races, Skyways.
##   STORY         continue the main story where you are, Mission 1, the Fracture Descent, side missions, the journal.
##   CHARACTER     gear & loadout (character_menu.gd), the operator, progress and your life in the city.
##   SYSTEM        settings, account.
## Picking an activity opens its LAUNCH screen: the name, the place, what it is, the recommended Power against yours, today's
## modifiers, the rewards, and LAUNCH. LAUNCH emits `launch(action, arg)`; main.gd runs it (`_director_launch`).
## Destiny's look: dark glass over the world, thin white rules, spaced capitals, a diamond for Power, a soft slide in.

signal launch(action: String, arg: String)
signal closed

const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Ops := preload("res://scripts/mission/ops.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const TABS := ["DESTINATIONS", "PLAYLISTS", "STORY", "PURSUITS", "CHARACTER", "SYSTEM"]
const Bounties := preload("res://scripts/progress/bounties.gd")
const INK := Color(0.93, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.72)
const GOLD := Color(0.96, 0.82, 0.4)
const RULE := Color(1, 1, 1, 0.22)

## the systems and their destinations (map ids from the export; a destination with no exported map is left off)
const SYSTEMS := [
	{ "id": "core", "name": "THE CORE", "sub": "Nexus City and its neighbours", "at": Vector2(0.5, 0.42), "power": 100, "color": Color(0.45, 0.8, 1.0),
		"dest": ["nexus", "neon-city", "riverdale", "goldenreach", "old-harrow"] },
	{ "id": "wilds", "name": "THE WILDS", "sub": "Forest, swamp and old growth", "at": Vector2(0.24, 0.26), "power": 120, "color": Color(0.5, 0.95, 0.55),
		"dest": ["veridan", "eldergrove", "swamps"] },
	{ "id": "frontier", "name": "THE FRONTIER", "sub": "Deserts, peaks and the badlands", "at": Vector2(0.76, 0.24), "power": 160, "color": Color(1.0, 0.65, 0.3),
		"dest": ["solara", "ember", "wastelands", "crystal-badlands", "horizon-gate"] },
	{ "id": "ice", "name": "THE ICE", "sub": "Mountains, the cap and the aurora", "at": Vector2(0.26, 0.68), "power": 200, "color": Color(0.7, 0.9, 1.0),
		"dest": ["frostspire", "frostveil", "aurora-gate"] },
	{ "id": "sea", "name": "SEA & SKY", "sub": "Coasts, reefs and the floating isles", "at": Vector2(0.74, 0.7), "power": 240, "color": Color(0.55, 0.7, 1.0),
		"dest": ["thalassia", "azure-isles", "shattered-reefs", "skyhaven", "storm"] },
]
## a line on each destination's card
const BLURB := {
	"nexus": "The hub. The avenue, the garage, the airport — and the crash-site transport the story leaves from.",
	"neon-city": "Wet streets and neon under a district that never sleeps. The underground runs the races.",
	"riverdale": "A river town on the Core's edge. Quiet streets, old bridges.",
	"goldenreach": "Farmland gone wild between the cities. Raiders work the roads.",
	"old-harrow": "The old town the Fracture skipped — mostly.",
	"veridan": "The Verdant Forest. Rock spires, glades and the first relays the Fracture took.",
	"eldergrove": "Old growth and falls. Something keeps the trees awake.",
	"swamps": "The Shrouded Swamps. Fog, drowned relays and things that hunt in it.",
	"solara": "Salt flats, mesas and the Ribcage crater. Salvage crews go quiet out here.",
	"ember": "Ember Peaks. Lava light and ash on the wind.",
	"wastelands": "Open ground, raider camps and long sight lines.",
	"crystal-badlands": "Crystal gorges that sing when the wind is right.",
	"horizon-gate": "The badlands' airport, at the end of the long road.",
	"frostspire": "Frostspire Mountains. Ice gorges, the station and the cold.",
	"frostveil": "The Ice Cap. White to the horizon and a relay that talks to someone.",
	"aurora-gate": "The aurora's gate, lit all night.",
	"thalassia": "The coast and the sea dome. The tide brings things in.",
	"azure-isles": "Islands, reefs and a falling islet off the shore.",
	"shattered-reefs": "Reefs broken by the Fracture. The water's wrong here.",
	"skyhaven": "Floating isles over the clouds. Long drop, short fuse.",
	"storm": "The Storm Islands. Lightning and wreckage.",
}
## the playlists (Destiny's Vanguard / Crucible / Gambit row)
const PLAYLISTS := [
	{ "id": "strike", "name": "SPEARHEAD OPS", "sub": "Squad ops · the Rift Gate", "color": Color(0.45, 0.75, 1.0), "power": 150, "action": "strike",
		"desc": "A spearhead squad into the Rift Gate: fight through to the boss at the far end. Primes, a warded boss, a chest at the end." },
	{ "id": "crucible", "name": "THE KILLBOX", "sub": "Killbox · player vs player", "color": Color(1.0, 0.35, 0.35), "power": 0, "action": "crucible",
		"desc": "Six versus six on the Killbox arenas — Clash, Dominion, Extraction, Ranked. Online, or against bot squads." },
	{ "id": "royale", "name": "FRACTURE ROYALE", "sub": "Last squad standing · Verdant Forest", "color": Color(1.0, 0.6, 0.25), "power": 0, "action": "royale",
		"desc": "Drop into the Verdant Forest with sixty in the lobby. The circle closes in five phases." },
	{ "id": "raid", "name": "RAIDS", "sub": "Six-player fireteams · The Hollow Star", "color": Color(0.72, 0.45, 1.0), "power": 260, "action": "raid",
		"desc": "Beneath Nexus City an ancient machine has woken. Descend 3.8 km, shut it down, break the intelligence that runs it." },
	{ "id": "race", "name": "RACES", "sub": "Circuits, sprints and the Track Pack", "color": Color(0.95, 0.85, 0.35), "power": 0, "action": "race",
		"desc": "The circuits and the owner's track pack: laps, the board's length or endurance." },
	{ "id": "skyways", "name": "SKYWAYS", "sub": "Fly the regions · rings and runs", "color": Color(0.5, 0.9, 1.0), "power": 0, "action": "skyways",
		"desc": "Take a craft over the regions: ring runs, low passes and the long way home." },
]

var tab := "DESTINATIONS"
var system := ""                 # an open system on DESTINATIONS
var profile: Dictionary
var gear: Dictionary
var power := 0
var _body: Control               # the tab's page
var _tabs_row: HBoxContainer
var _launch_panel: Control
var _font_spaced: FontVariation
var _stars: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	profile = Gear.profile_load()
	gear = Gear.load_save()
	power = int(Gear.operator_power(gear, int(profile.get("level", Progression.level_for(int(profile.get("xp", 0)))))))
	_font_spaced = FontVariation.new()
	_font_spaced.base_font = ThemeDB.fallback_font
	_font_spaced.spacing_glyph = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 140:
		_stars.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.6, 1.8), rng.randf_range(0.15, 0.6)])
	# the dark glass over the world
	var glass := ColorRect.new()
	glass.color = Color(0.01, 0.015, 0.03, 0.94)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass)
	var top := _top_bar()
	add_child(top)
	_body = Control.new()
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.offset_top = 112
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_show(tab)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	Sound.sfx("confirm", -10.0)

# --------------------------------------------------------------------------------------------- the top bar
func _top_bar() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	v.offset_left = 18
	v.offset_right = -18
	v.offset_top = 14
	v.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	v.add_child(row)
	var emblem := Label.new()
	var name: String = String(CharacterStore.load_look().get("name", "")) if CharacterStore.exists() else ""
	if name == "":
		name = "OPERATOR"
	emblem.text = "%s   ·   LEVEL %d" % [String(name).to_upper(), int(profile.get("level", Progression.level_for(int(profile.get("xp", 0)))))]
	emblem.add_theme_font_override("font", _font_spaced)
	emblem.add_theme_font_size_override("font_size", 15)
	emblem.add_theme_color_override("font_color", INK)
	emblem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(emblem)
	var pw := Label.new()
	pw.text = "◆ %d" % power
	pw.add_theme_font_size_override("font_size", 20)
	pw.add_theme_color_override("font_color", GOLD)
	row.add_child(pw)
	var x := Button.new()
	x.text = "✕"
	x.flat = true
	x.custom_minimum_size = Vector2(48, 36)
	x.add_theme_font_size_override("font_size", 20)
	x.pressed.connect(close)
	row.add_child(x)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER     # swipe the tabs on a narrow phone
	scroll.custom_minimum_size = Vector2(0, 44)
	v.add_child(scroll)
	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 22)
	scroll.add_child(_tabs_row)
	for t in TABS:
		var b := Button.new()
		b.text = t
		b.flat = true
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_override("font", _font_spaced)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func(): _show(t))
		b.set_meta("tab", t)
		_tabs_row.add_child(b)
	var rule := ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size = Vector2(0, 1)
	v.add_child(rule)
	# the ladder: the one next thing and the three tracks (progress/ladder.gd)
	var Strip := preload("res://scripts/front/ladder_strip.gd")
	v.add_child(Strip.strip(profile, Gear.load_save(), float(power), SYSTEMS, preload("res://scripts/front/title.gd").story_line(profile)))
	return v

func _show(t: String) -> void:
	tab = t
	if t != "DESTINATIONS":
		system = ""
	for b in _tabs_row.get_children():
		var on: bool = String(b.get_meta("tab")) == t
		b.button_pressed = on
		b.add_theme_color_override("font_color", INK if on else DIM)
		b.add_theme_color_override("font_pressed_color", INK)
		b.add_theme_stylebox_override("pressed", _underline())
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", _underline(Color(1, 1, 1, 0.35)))
	for c in _body.get_children():
		c.queue_free()
	var page: Control
	match t:
		"DESTINATIONS": page = _destinations() if system == "" else _system_page(system)
		"PLAYLISTS": page = _playlists()
		"STORY": page = _story()
		"PURSUITS": page = _pursuits()
		"CHARACTER": page = _character()
		"SYSTEM": page = _system_tab()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(page)
	page.position.x = 30.0
	page.modulate.a = 0.0
	var tw := page.create_tween().set_parallel(true)
	tw.tween_property(page, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(page, "modulate:a", 1.0, 0.2)
	Sound.sfx("click", -14.0)

# --------------------------------------------------------------------------------------------- DESTINATIONS
## DESTINATIONS: Destiny's world view (front/world_view.gd, Dec 1): the planet, the lands on it as nodes by system, a
## card per land with OPEN MAP / LAUNCH PATROL / ALL ACTIVITIES; the systems as chips along the top
func _destinations() -> Control:
	var wv: Control = load("res://scripts/front/world_view.gd").new()
	wv.director = self
	return wv

## the old star chart of the five systems (kept for a system's page heading; not shown since the world view)
func _star_chart() -> Control:
	var map := Control.new()
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.draw.connect(func():
		var s := map.size
		for st in _stars:
			map.draw_circle(Vector2(st[0].x * s.x, st[0].y * s.y), float(st[1]), Color(1, 1, 1, float(st[2])))
		var pts: Array = SYSTEMS.map(func(sy): return Vector2(sy.at.x * s.x, sy.at.y * s.y))
		for i in pts.size():
			if i != 0:
				map.draw_line(pts[0], pts[i], Color(1, 1, 1, 0.12), 1.0, true)
		map.draw_arc(pts[0], minf(s.x, s.y) * 0.34, 0, TAU, 96, Color(1, 1, 1, 0.06), 1.0, true))
	map.resized.connect(func(): _place_nodes(map))
	for sy in SYSTEMS:
		var n := _node_button(sy)
		map.add_child(n)
	var hint := Label.new()
	hint.text = "SELECT A SYSTEM"
	hint.add_theme_font_override("font", _font_spaced)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", DIM)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(20, -40)
	map.add_child(hint)
	_place_nodes.call_deferred(map)
	return map

func _place_nodes(map: Control) -> void:
	var i := 0
	for c in map.get_children():
		if c is Button:
			var sy: Dictionary = SYSTEMS[i]
			c.position = Vector2(sy.at.x * map.size.x, sy.at.y * map.size.y) - c.size * 0.5
			i += 1
	map.queue_redraw()

func _node_button(sy: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(170, 116)
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var col: Color = sy.color
	var count := (sy.dest as Array).filter(func(d): return _has_map(String(d))).size()
	b.draw.connect(func():
		var c := b.size * Vector2(0.5, 0.36)
		var r := 26.0 + (4.0 if b.is_hovered() else 0.0)
		var dia := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		b.draw_colored_polygon(dia, Color(col.r, col.g, col.b, 0.16))
		b.draw_polyline(dia + PackedVector2Array([dia[0]]), col, 2.0, true)
		b.draw_circle(c, 5.0, col)
		var f := _font_spaced
		var nm := String(sy.name)
		var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		b.draw_string(f, Vector2((b.size.x - w) * 0.5, c.y + r + 22), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
		var sub := "◆ %d  ·  %d DESTINATIONS" % [int(sy.power), count]
		var w2 := ThemeDB.fallback_font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		b.draw_string(ThemeDB.fallback_font, Vector2((b.size.x - w2) * 0.5, c.y + r + 40), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD if power >= int(sy.power) else Color(1.0, 0.5, 0.4)))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		system = String(sy.id)
		_show("DESTINATIONS"))
	return b

func _has_map(id: String) -> bool:
	var data: Node = get_node_or_null("/root/Data")
	return data != null and not data.map(id).is_empty()

func _place_name(id: String) -> String:
	var data: Node = get_node_or_null("/root/Data")
	var n := String(data.map_name(id)) if data else ""
	return n if n != "" else id.replace("-", " ").capitalize()

## a system opened: its destinations as cards
func _system_page(id: String) -> Control:
	var sy: Dictionary = SYSTEMS.filter(func(s): return s.id == id)[0]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	var back := Button.new()
	back.text = "◂  ATLAS"
	back.flat = true
	back.add_theme_font_override("font", _font_spaced)
	back.add_theme_font_size_override("font_size", 13)
	back.pressed.connect(func():
		system = ""
		_show("DESTINATIONS"))
	head.add_child(back)
	v.add_child(_pad(head))
	v.add_child(_pad(_title(String(sy.name), String(sy.sub), sy.color)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := _card_grid()
	scroll.add_child(_pad(grid))
	v.add_child(scroll)
	var i := 0
	for d in sy.dest:
		var mid := String(d)
		if not _has_map(mid):
			continue
		var rec := int(sy.power) + 5 * i
		grid.add_child(_card(_place_name(mid).to_upper(), String(BLURB.get(mid, "")), sy.color, rec,
			_activity_chips(mid), func(): _destination_panel(mid, sy, rec)))
		i += 1
	return v

func _activity_chips(mid: String) -> String:
	var chips: Array = ["PATROL"]
	if mid == "nexus":
		chips = ["HUB", "STREET", "GARAGE", "STORY"]
	elif mid in ["veridan", "swamps", "neon-city"]:
		chips.append("FRACTURE DESCENT")
	var s := preload("res://scripts/mission/scenarios.gd")
	var n := 0
	for row in s.SCENARIOS:
		if mid in (row.when.get("worlds", []) as Array):
			n += 1
	if n > 0:
		chips.append("%d SCENARIOS" % n)
	return "  ·  ".join(chips)

## a destination's activities, then the launch screen for the one picked
func _destination_panel(mid: String, sy: Dictionary, rec: int) -> void:
	var acts: Array = []
	# the destination's map first (owner, Dec 1: "GPS Navigation system for map like destiny"): region_map.gd as the
	# director's view of the land — its landing zones, patrol, strikes, the story and a live event, to launch from
	acts.append({ "name": "◈ OPEN MAP", "kind": "MAP · LANDING ZONES · ACTIVITIES", "action": "map", "arg": mid, "power": 0, "direct": true })
	if mid == "nexus":
		acts.append({ "name": "HIGHWATCH", "kind": "SOCIAL · VENDORS", "desc": "The terrace on top of the Spearhead citadel, high over the city: the vendors with today's stock and your reputation (Spearhead Command, the Killbox, the weaponsmith, the armorer, the hangar, the cipher decoder, the Peddler on weekends), the bounty board, the Dead Drop and the Locker.", "power": 0, "action": "tower", "arg": "" })
		acts.append({ "name": "NEXUS CITY · THE HUB", "kind": "SOCIAL", "desc": "Walk the avenue: the shops, the garage, the airport, the doors into the city, the crash-site transport the story leaves from.", "power": 0, "action": "street", "arg": "" })
		acts.append({ "name": "THE GARAGE", "kind": "VEHICLES", "desc": "Your cars, parts and paint.", "power": 0, "action": "garage", "arg": "" })
		acts.append({ "name": "OPEN ROAD", "kind": "DRIVE", "desc": "Take a car out on the open road.", "power": 0, "action": "drive", "arg": "" })
	acts.append({ "name": "PATROL · " + _place_name(mid).to_upper(), "kind": "PATROL", "desc": "%s Free roam on foot. Unique Scenarios wake on their own conditions — the place, the hour, the weather, being alone." % String(BLURB.get(mid, "")), "power": rec, "action": "patrol", "arg": mid })
	if mid in ["veridan", "swamps", "neon-city"]:
		acts.append({ "name": "FRACTURE DESCENT · ACT 1", "kind": "STORY", "desc": "The road out of Nexus: the forest relays, the swamps, the Neon core and the Lockdown Warden.", "power": rec, "action": "descent", "arg": "" })
	var Strike = load("res://scripts/mission/strike.gd")
	for sid in Strike.STRIKES:
		var sd: Dictionary = Strike.STRIKES[sid]
		if String(sd.land) == mid:
			acts.append({ "name": "SPEARHEAD OP · " + String(sd.name), "kind": "SPEARHEAD", "desc": String(sd.brief), "power": int(sd.power), "action": "strike", "arg": sid })
	_activity_list(_place_name(mid).to_upper(), sy.color, acts)

func _activity_list(title: String, col: Color, acts: Array) -> void:
	if acts.size() == 1:
		_launch_screen(acts[0], col)
		return
	var p := _modal()
	var v: VBoxContainer = p.get_meta("box")
	v.add_child(_title(title, "SELECT AN ACTIVITY", col))
	for a in acts:
		var b := _row_button(String(a.name), "%s%s" % [String(a.kind), ("   ◆ %d" % int(a.power)) if int(a.power) > 0 else ""], col)
		b.pressed.connect(func():
			if a.get("direct", false):
				go_launch(String(a.action), String(a.arg))
			else:
				_launch_screen(a, col))
		v.add_child(b)
	v.add_child(_back_button())

## the LAUNCH screen
func _launch_screen(a: Dictionary, col: Color) -> void:
	var p := _modal()
	var v: VBoxContainer = p.get_meta("box")
	v.add_child(_title(String(a.name), String(a.kind), col))
	var d := Label.new()
	d.text = String(a.desc)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", INK)
	v.add_child(d)
	v.add_child(_rule())
	var rec := int(a.get("power", 0))
	if rec > 0:
		var pw := Label.new()
		pw.text = "RECOMMENDED POWER  ◆ %d        YOUR POWER  ◆ %d" % [rec, power]
		pw.add_theme_font_size_override("font_size", 13)
		pw.add_theme_color_override("font_color", GOLD if power >= rec else Color(1.0, 0.5, 0.4))
		v.add_child(pw)
	if String(a.kind) in ["PATROL", "STORY", "SPEARHEAD"]:
		var mods := today_modifiers()
		var m := Label.new()
		m.text = "MODIFIERS  ·  " + "  ·  ".join(mods.map(func(k): return "%s — %s" % [String(Ops.MODIFIERS[k].name), String(Ops.MODIFIERS[k].say)]))
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add_theme_font_size_override("font_size", 12)
		m.add_theme_color_override("font_color", DIM)
		v.add_child(m)
		var r := Label.new()
		r.text = "REWARDS  ·  Legendary ciphers  ·  Relic chance  ·  the job's chest"
		r.add_theme_font_size_override("font_size", 12)
		r.add_theme_color_override("font_color", Color(0.72, 0.5, 1.0))
		v.add_child(r)
	var go := Button.new()
	go.text = "LAUNCH"
	go.custom_minimum_size = Vector2(0, 58)
	go.add_theme_font_override("font", _font_spaced)
	go.add_theme_font_size_override("font_size", 20)
	go.add_theme_stylebox_override("normal", _box(Color(col.r, col.g, col.b, 0.22), col, 2))
	go.add_theme_stylebox_override("hover", _box(Color(col.r, col.g, col.b, 0.4), Color(1, 1, 1), 2))
	go.add_theme_stylebox_override("pressed", _box(Color(col.r, col.g, col.b, 0.5), Color(1, 1, 1), 2))
	go.pressed.connect(func(): go_launch(String(a.action), String(a.get("arg", ""))))
	v.add_child(go)
	v.add_child(_back_button())

## LAUNCH: the director goes, main.gd runs the activity
func go_launch(action: String, arg: String) -> void:
	Sound.sfx("portal", -6.0)
	launch.emit(action, arg)

## today's modifiers (one burn and one other, the same for everyone that day — Destiny's daily rotation)
static func today_modifiers() -> Array:
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	var burns := ["THERMAL", "VOLT", "NULL", "CRYO", "PLASMA"]
	var others := ["brawler", "precision"]
	return [burns[day % burns.size()], others[(day / 5) % others.size()]]

# --------------------------------------------------------------------------------------------- PLAYLISTS / STORY / CHARACTER / SYSTEM
func _playlists() -> Control:
	var v := _page("PLAYLISTS", "SPEARHEAD  ·  KILLBOX  ·  RAIDS  ·  RACES")
	var grid: GridContainer = v.get_meta("grid")
	for pl in PLAYLISTS:
		var a := { "name": String(pl.name), "kind": "SPEARHEAD" if pl.id == "strike" else String(pl.sub).to_upper(), "desc": String(pl.desc), "power": int(pl.power), "action": String(pl.action), "arg": "" }
		if pl.id == "strike":
			grid.add_child(_card(String(pl.name), String(pl.sub), pl.color, int(pl.power), String(pl.desc).split(".")[0].to_upper(), func(): _activity_list("SPEARHEAD OPS", pl.color, _strike_acts())))
			continue
		grid.add_child(_card(String(pl.name), String(pl.sub), pl.color, int(pl.power), String(pl.desc).split(".")[0].to_upper(), func(): _launch_screen(a, pl.color)))
	return v

## the strikes (strike.gd STRIKES): the playlist (a pick), each strike by name, and the Rift Gate's boss arena
func _strike_acts() -> Array:
	var Strike = load("res://scripts/mission/strike.gd")
	var acts: Array = [{ "name": "SPEARHEAD OPS · PLAYLIST", "kind": "SPEARHEAD", "desc": "An op from the playlist, picked for you: fight through two positions to the boss at the end. Primes, a warded boss, the report and its chest.", "power": 140, "action": "strike", "arg": "" }]
	for sid in Strike.STRIKES:
		var st: Dictionary = Strike.STRIKES[sid]
		acts.append({ "name": String(st.name), "kind": "SPEARHEAD", "desc": "%s  —  %s" % [_place_name(String(st.land)), String(st.brief)], "power": int(st.power), "action": "strike", "arg": String(sid) })
	acts.append({ "name": "THE RIFT GATE", "kind": "BOSS ARENA", "desc": "The six Fracture bosses, one at a time, in the Rift Gate's arena.", "power": 150, "action": "strike", "arg": "rift" })
	return acts

func _story() -> Control:
	var v := _page("STORY", "THE FRACTURE  ·  THE AFTERSHOCK  ·  WHAT THE WORLD HIDES")
	var grid: GridContainer = v.get_meta("grid")
	var nm: String = load("res://scripts/mission/aftershock.gd").next_mission() if bool(profile.get("m1_drop", false)) else ""
	var col := Color(0.96, 0.82, 0.4)
	if not bool(profile.get("m1_drop", false)):
		var a0 := { "name": "MISSION 01 · THE FRACTURE", "kind": "STORY", "desc": "Wake up in Apartment 12-04. The city breaks the same night.", "power": 0, "action": "story", "arg": "" }
		grid.add_child(_card(String(a0.name), "Where it starts", col, 0, "CONTINUE", func(): _launch_screen(a0, col)))
	else:
		var a1 := { "name": ("THE AFTERSHOCK · MISSION %s" % nm) if nm != "" else "THE AFTERSHOCK · COMPLETE", "kind": "STORY", "desc": "The main story, from the crash site on. It picks up where you left off.", "power": 100 + 5 * int(nm) if nm != "" else 0, "action": "story", "arg": "" }
		grid.add_child(_card(String(a1.name), "The main story · continue", col, int(a1.power), "CONTINUE", func(): _launch_screen(a1, col)))
	var a2 := { "name": "FRACTURE DESCENT · ACT 1", "kind": "STORY", "desc": "The forest relays, the swamps, the Neon core and the Lockdown Warden.", "power": 120, "action": "descent", "arg": "" }
	grid.add_child(_card(String(a2.name), "Verdant Forest → Neon City", Color(0.5, 0.95, 0.55), 120, "", func(): _launch_screen(a2, Color(0.5, 0.95, 0.55))))
	var a3 := { "name": "SIDE MISSIONS", "kind": "QUESTS", "desc": "Characters, factions, world events and the army — the board of what's open.", "power": 0, "action": "side", "arg": "" }
	grid.add_child(_card(String(a3.name), "Quests · factions · events · the army", Color(0.45, 0.8, 1.0), 0, "", func(): _launch_screen(a3, Color(0.45, 0.8, 1.0))))
	var a4 := { "name": "ENCOUNTER JOURNAL", "kind": "HIDDEN", "desc": "The hidden unique encounters you've found the trail of.", "power": 0, "action": "journal", "arg": "" }
	grid.add_child(_card(String(a4.name), "What the world hides", Color(0.72, 0.45, 1.0), 0, "", func(): _launch_screen(a4, Color(0.72, 0.45, 1.0))))
	return v

## the trophy list over the director, scrollable, with a close button
var trophy_panel: Control
func show_trophies() -> void:
	if is_instance_valid(trophy_panel):
		trophy_panel.queue_free()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Data.box(Color(0.02, 0.03, 0.05, 0.97), Data.RULE, 12))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var close := Data.button("✕ CLOSE", false)
	close.pressed.connect(func(): panel.queue_free())
	col.add_child(close)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sc)
	var list: Control = preload("res://scripts/progress/trophy_popup.gd").screen(Gear.profile_load())
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	add_child(panel)
	trophy_panel = panel

## PURSUITS: the bounties you hold (turn the finished ones in), today's board (pick up to six), the daily goals
func _pursuits() -> Control:
	profile = Gear.profile_load()
	var held := Bounties.held(profile)
	var v := _page("PURSUITS", "BOUNTIES  ·  %d / %d HELD  ·  THE BOARD RESETS DAILY" % [held.size(), Bounties.HOLD])
	var grid: GridContainer = v.get_meta("grid")
	# the trophies (trophies.gd, owner Dec 25: "trophies and rewards for game like Playstation"): one card opens the list
	var tp := preload("res://scripts/progress/trophies.gd").progress(profile)
	grid.add_child(_card("TROPHIES", "Bronze · silver · gold · platinum", GOLD, 0,
		"%d / %d EARNED   ·   PLATINUM %d · GOLD %d · SILVER %d · BRONZE %d" % [tp.earned, tp.all, tp.platinum, tp.gold, tp.silver, tp.bronze],
		func(): show_trophies()))
	for r in held:
		var id := String(r.id)
		var col := GOLD if bool(r.done) else Color(0.45, 0.8, 1.0)
		var chips := ("✓ COMPLETE — TAP TO TURN IN" if bool(r.done) else "%d / %d" % [int(r.progress), int(r.target)]) + "   ·   +%d NEX · LEGENDARY CIPHER" % int(r.nex)
		grid.add_child(_card(String(r.label).to_upper(), "Bounty  ·  held", col, 0, chips, func():
			if bool(r.done):
				_turn_in(id)))
	var on_board := Bounties.board().filter(func(b): return not held.any(func(h): return String(h.id) == String(b.id)))
	for r in on_board:
		var id2 := String(r.id)
		grid.add_child(_card(String(r.label).to_upper(), "Today's board  ·  tap to pick up", Color(0.62, 0.66, 0.72), 0,
			"+%d NEX  ·  +%d XP  ·  LEGENDARY CIPHER" % [int(r.nex), int(r.xp)], func(): _pick_up(id2)))
	for g in Progression.daily(profile):
		grid.add_child(_card("DAILY · " + String(g.label).to_upper(), "Daily goal  ·  pays when done", Color(0.5, 0.95, 0.55), 0,
			("✓ DONE" if bool(g.done) else "%d / %d" % [int(g.progress), int(g.target)]) + "   ·   +%d NEX" % int(g.nex), func(): pass))
	return v

func _pick_up(id: String) -> void:
	profile = Gear.profile_load()
	if Bounties.pick_up(profile, id):
		Gear.profile_save(profile)
		Sound.sfx("capture", -8.0)
	_show("PURSUITS")

## turned in: paid (Progression source "bounty") and its Legendary engram opened on the spot
func _turn_in(id: String) -> void:
	profile = Gear.profile_load()
	var res := Bounties.turn_in(profile, id)
	if not bool(res.get("ok", false)):
		return
	Gear.profile_save(profile)
	gear = Gear.load_save()
	var it := Gear.roll_drop(gear, "elite", 0.0, Gear.operator_power(gear, int(profile.get("level", 1))), randi())
	if not it.is_empty():
		Gear.save(gear)
	Sound.sfx("capture", -2.0)
	_show("PURSUITS")
	var p := _modal()
	var v: VBoxContainer = p.get_meta("box")
	v.add_child(_title("BOUNTY COMPLETE", String(Bounties.row(id).label).to_upper(), GOLD))
	var l := Label.new()
	l.text = "+%d Nex  ·  +%d XP%s" % [int(res.nex), int(res.xp), ("\n%s  ·  decrypt it in your inventory" % Gear.drop_text(it).to_upper()) if not it.is_empty() else ""]
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", INK)
	v.add_child(l)
	v.add_child(_back_button())

func _character() -> Control:
	var v := _page("CHARACTER", "GEAR  ·  OPERATOR  ·  PROGRESS")
	var grid: GridContainer = v.get_meta("grid")
	grid.add_child(_card("GEAR & LOADOUT", "Weapons, armour, outfits", GOLD, power, "◆ %d POWER" % power, func(): go_launch("character", "")))
	grid.add_child(_card("PROGRESS", Progression.line(profile), Color(0.45, 0.8, 1.0), 0, "Daily goals · titles · clears", func(): go_launch("profile", "")))
	grid.add_child(_card("OPERATOR", "Face, body and frame", Color(0.82, 0.84, 0.88), 0, "", func(): go_launch("operator", "")))
	grid.add_child(_card("LIFE", "Business · crew · family · faction", Color(0.5, 0.95, 0.55), 0, "", func(): go_launch("life", "")))
	return v

func _system_tab() -> Control:
	var v := _page("SYSTEM", "SETTINGS  ·  ACCOUNT  ·  THE WORLD MAP")
	var grid: GridContainer = v.get_meta("grid")
	grid.add_child(_card("SETTINGS", "Graphics, sound, controls", Color(0.82, 0.84, 0.88), 0, "", func(): go_launch("settings", "")))
	grid.add_child(_card("ACCOUNT", "Cloud save and sign-in", Color(0.45, 0.8, 1.0), 0, "", func(): go_launch("cloud", "")))
	grid.add_child(_card("WORLD MAP", "The planet and fast travel", Color(0.5, 0.9, 1.0), 0, "", func(): close()))
	return v

# --------------------------------------------------------------------------------------------- the look
func _page(title: String, sub: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(_pad(_title(title, sub, INK)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := _card_grid()
	scroll.add_child(_pad(grid))
	v.add_child(scroll)
	v.set_meta("grid", grid)
	return v

func _card_grid() -> GridContainer:
	var g := GridContainer.new()
	var w := get_viewport_rect().size.x
	g.columns = 3 if w > 1100 else (2 if w > 700 else 1)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	return g

func _pad(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_child(c)
	return m

func _title(t: String, sub: String, col: Color) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var a := Label.new()
	a.text = t
	a.add_theme_font_override("font", _font_spaced)
	a.add_theme_font_size_override("font_size", 24)
	a.add_theme_color_override("font_color", INK)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(a)
	var b := Label.new()
	b.text = sub
	b.add_theme_font_override("font", _font_spaced)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", col if col != INK else DIM)
	b.clip_text = true          # a long line never widens the page past a phone's width
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(b)
	return v

## a Destiny card: a coloured edge, the name in spaced capitals, a line, the chips, Power in the corner
func _card(t: String, sub: String, col: Color, rec: int, chips: String, on: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 128)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _box(Color(0.06, 0.07, 0.1, 0.92), Color(1, 1, 1, 0.14), 1, col))
	b.add_theme_stylebox_override("hover", _box(Color(0.1, 0.11, 0.15, 0.95), Color(1, 1, 1, 0.9), 1, col))
	b.add_theme_stylebox_override("pressed", _box(Color(0.14, 0.15, 0.2, 0.95), Color(1, 1, 1), 2, col))
	b.add_theme_stylebox_override("focus", _box(Color(0.1, 0.11, 0.15, 0.95), Color(1, 1, 1, 0.9), 1, col))
	b.draw.connect(func():
		var x := 20.0
		b.draw_rect(Rect2(0, 0, 4, b.size.y), col)     # the card's coloured edge
		b.draw_string(_font_spaced, Vector2(x, 34), t, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 80, 16, INK)
		b.draw_string(ThemeDB.fallback_font, Vector2(x, 58), sub, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 16, 13, DIM)
		if chips != "":
			b.draw_string(ThemeDB.fallback_font, Vector2(x, b.size.y - 22), chips, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 16, 11, col)
		if rec > 0:
			var s := "◆ %d" % rec
			var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			b.draw_string(ThemeDB.fallback_font, Vector2(b.size.x - w - 14, 30), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD if power >= rec else Color(1.0, 0.5, 0.4)))
	b.pressed.connect(func():
		Sound.sfx("click", -10.0)
		on.call())
	return b

func _row_button(t: String, sub: String, col: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_stylebox_override("normal", _box(Color(0.06, 0.07, 0.1, 0.9), Color(1, 1, 1, 0.14), 1, col))
	b.add_theme_stylebox_override("hover", _box(Color(0.1, 0.11, 0.15, 0.95), Color(1, 1, 1, 0.9), 1, col))
	b.add_theme_stylebox_override("pressed", _box(Color(0.14, 0.15, 0.2, 0.95), Color(1, 1, 1), 2, col))
	b.draw.connect(func():
		b.draw_rect(Rect2(0, 0, 4, b.size.y), col)
		b.draw_string(_font_spaced, Vector2(18, 27), t, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 30, 14, INK)
		b.draw_string(ThemeDB.fallback_font, Vector2(18, 48), sub, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 30, 11, col))
	return b

func _box(fill: Color, border: Color, w := 1, _edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(w)
	s.set_content_margin_all(12)
	return s

func _underline(c := Color(1, 1, 1)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = c
	s.border_width_bottom = 2
	s.set_content_margin_all(8)
	return s

func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = RULE
	r.custom_minimum_size = Vector2(0, 1)
	return r

## a centred panel over the page (the activity list, the launch screen); a new one replaces the last
func _modal() -> PanelContainer:
	if _launch_panel:
		_launch_panel.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_close_modal())
	add_child(shade)
	var p := PanelContainer.new()
	var vw := get_viewport_rect().size
	var w := minf(620.0, vw.x - 24.0)
	p.custom_minimum_size = Vector2(w, 0)
	p.position = Vector2((vw.x - w) * 0.5, maxf(70.0, vw.y * 0.16))
	p.add_theme_stylebox_override("panel", _box(Color(0.03, 0.04, 0.06, 0.97), Color(1, 1, 1, 0.3), 1))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	p.set_meta("box", v)
	shade.add_child(p)
	_launch_panel = shade
	shade.modulate.a = 0.0
	shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.15)
	return p

func _back_button() -> Button:
	var b := Button.new()
	b.text = "BACK"
	b.flat = true
	b.add_theme_font_override("font", _font_spaced)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(_close_modal)
	return b

func _close_modal() -> void:
	if _launch_panel:
		_launch_panel.queue_free()
		_launch_panel = null

func close() -> void:
	closed.emit()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _launch_panel:
			_close_modal()
		elif system != "":
			system = ""
			_show("DESTINATIONS")
		else:
			close()
