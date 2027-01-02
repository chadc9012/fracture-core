extends Control
## Game Modes: PvP, Raids and Races as three separate modes (the owner, Nov 8: "PvP, Raids & races are all separate game
## modes … create separate modes for each"). The hub is three big tiles in the look of the owner's boards
## (docs/reference/pvp-maps.png: navy panels with glowing cyan edges, angled title plates, a picture per map, a strip of
## modes and features along the bottom); each tile opens that mode's lobby, and the lobby launches the mode's own view:
##
##   PvP     the Killbox arenas (scripts/killbox/arena_view.gd), Clash against bot teams
##   Raids   Raid 01 · The Hollow Star (scripts/raid/raid_view.gd): an online fireteam (players, bots in the empty
##           slots) or bots only, from the gate or the checkpoint
##   Races   Nexus Speedway and the Neon Night Circuit (scripts/racing/race_view.gd) against bot racers
##
## Online play (Nov 18, the owner: "make the bots in the pvp a game mode not available in other modes"): PvP plays
## ONLINE against other players or VS BOTS — its own mode, the only one with bot opponents; Races are between the players
## on the line (alone, the track's pace); Raids are an online fireteam (Nov 22, online_raid.gd) with bots filling the
## empty slots — the bots are allies there, never opponents. The views are hosted
## here, so LEAVE in a mode comes back to its lobby.

signal closed

const ArenaView := preload("res://scripts/killbox/arena_view.gd")
const RoyaleView := preload("res://scripts/killbox/royale_view.gd")
const Arena := preload("res://scripts/killbox/arena.gd")
const Crucible := preload("res://scripts/killbox/crucible.gd")
const Trials := preload("res://scripts/killbox/trials.gd")     # ranked play (Jan 2)
const Gear := preload("res://scripts/gear/gear_store.gd")
const RaceView := preload("res://scripts/racing/race_view.gd")
const Track := preload("res://scripts/racing/track.gd")
const RaidView := preload("res://scripts/raid/raid_view.gd")
const DungeonView := preload("res://scripts/dungeon/dungeon_view.gd")
const HollowStar := preload("res://scripts/raid/hollow_star.gd")
const PICS := "res://textures/ui/modes/"

const EDGE := Color(0.25, 0.7, 1.0)
const MODES := [
	{ "id": "pvp", "name": "KILLBOX", "plate": "PVP", "accent": Color(1.0, 0.3, 0.7), "sub": "Playlists · Grit · Renown",
	  "blurb": "The pit of Neon City: Quickplay, Rumble, Competitive, the weekly rotator and the weekend Banner.", "tags": ["Grit & Renown", "Weekly challenges", "Online or vs bots"] },
	{ "id": "royale", "name": "ROYALE", "plate": "60 PLAYERS", "accent": Color(0.75, 0.3, 1.0), "sub": "Fracture Royale · the Verdant Forest",
	  "blurb": "Sixty drop in, one squad walks out. Loot, rides, the closing storm.", "tags": ["Squads", "Loot", "Bots"] },
	{ "id": "raids", "name": "RAIDS", "plate": "RAID 01", "accent": Color(0.7, 0.45, 1.0), "sub": "Six-player fireteams · 3.8 km down",
	  "blurb": "The Hollow Star: hold the Broken Gate, then break Astravore before the machine overloads.", "tags": ["Squad of 6", "Checkpoints", "Relic drops"] },
	{ "id": "dungeons", "name": "DUNGEONS", "plate": "3 DUNGEONS", "accent": Color(1.0, 0.72, 0.35), "sub": "Arcology Vaults · Glacial Crevasse · Temple of Echoes",
	  "blurb": "A sinking pre-Fracture city, a frozen thermal network and a drowned temple that remembers. Stages, hazards and a boss each.", "tags": ["Archive Warden", "Rimeheart", "The Antiphon"] },
	{ "id": "races", "name": "RACES", "plate": "CIRCUITS", "accent": Color(0.3, 0.9, 1.0), "sub": "Venues · street circuits · online",
	  "blurb": "Your garage build against other players: the Speedway, Neon City's night streets, the long tracks.", "tags": ["Your garage car", "Other players", "Prize Nex"] },
]

var page: Control
var view: Control
## opened straight onto one mode (the main menu's KILLBOX: "pvp"): its BACK closes the hub instead of showing it
var direct := ""
var _mode := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.material = _backdrop()
	add_child(bg)
	_was_upright = _upright()
	if direct != "":
		open_mode(direct)
	else:
		show_hub()
	get_viewport().size_changed.connect(_turned)

# --------------------------------------------------------------------------------------------- the look
## the board's backdrop: deep navy, a faint grid, a fracture glow low on the horizon
func _backdrop() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	vec3 top = vec3(0.012, 0.03, 0.07);
	vec3 low = vec3(0.03, 0.06, 0.13);
	vec3 col = mix(top, low, uv.y);
	vec2 g = abs(fract(uv * vec2(48.0, 27.0)) - 0.5);
	float grid = 1.0 - smoothstep(0.0, 0.03, min(g.x, g.y));
	col += vec3(0.05, 0.12, 0.2) * grid * 0.35;
	float glow = exp(-pow((uv.y - 0.98) * 6.0, 2.0)) * (0.6 + 0.4 * sin(uv.x * 9.0 + TIME * 0.4));
	col += vec3(0.25, 0.1, 0.45) * glow * 0.5;
	COLOR = vec4(col, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

## the boards' panel: navy glass, a bright cyan edge, cut corners
static func panel(edge: Color = EDGE, fill := Color(0.02, 0.06, 0.12, 0.9), w := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	s.corner_radius_top_left = 2
	s.corner_radius_bottom_right = 2
	s.corner_radius_top_right = 14
	s.corner_radius_bottom_left = 14
	s.shadow_color = Color(edge.r, edge.g, edge.b, 0.35)
	s.shadow_size = 8
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	return s

static func text(t: String, size: int, col := Color(0.92, 0.97, 1.0), italic := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	if italic:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
		fv.variation_embolden = 0.9 if size >= 20 else 0.4
		l.add_theme_font_override("font", fv)
	return l

## the angled title plate across a picture's top-left corner
func _plate(title: String, sub: String, accent: Color, size := 30) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.01, 0.03, 0.07, 0.82)
	s.border_color = accent
	s.border_width_left = 4
	s.corner_radius_bottom_right = 18
	s.content_margin_left = 14
	s.content_margin_right = 22
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(text(title, size))
	if sub != "":
		v.add_child(text(sub, 14, Color(0.75, 0.85, 0.95), false))
	return p

## a picture for a tile: the mode's screenshot when it is shipped, otherwise a painted gradient in its colours
func _picture(id: String, accent: Color) -> Control:
	var path := PICS + id + ".jpg"
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var cr := ColorRect.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec3 accent : source_color;
void fragment() {
	vec3 col = mix(vec3(0.02, 0.03, 0.08), accent * 0.5, pow(1.0 - UV.y, 2.0));
	col += accent * 0.25 * smoothstep(0.02, 0.0, abs(fract(UV.x * 8.0 + UV.y * 2.0 + TIME * 0.1) - 0.5) - 0.47);
	COLOR = vec4(col, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("accent", accent)
	cr.material = m
	cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr

## a picture tile: the picture filling a glowing panel, the title plate on it, a dark band of text under it
func _tile(pic_id: String, title: String, sub: String, body: String, accent: Color, act: Callable, enabled := true, title_size := 30) -> Control:
	var b := Button.new()
	b.flat = true
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, panel(accent if enabled else Color(0.25, 0.32, 0.4), Color(0.02, 0.05, 0.1, 0.95)))
	b.add_theme_stylebox_override("hover", panel(Color(1.0, 0.85, 0.45), Color(0.03, 0.07, 0.13, 0.95), 3))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.disabled = not enabled
	b.pressed.connect(act)
	var pic := _picture(pic_id, accent)
	pic.offset_left = 3
	pic.offset_top = 3
	pic.offset_right = -3
	pic.offset_bottom = -66 if body != "" else -3
	if not enabled:
		pic.modulate = Color(0.45, 0.5, 0.6)
	b.add_child(pic)
	var plate := _plate(title, sub, accent, title_size)
	plate.position = Vector2(3, 10)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(plate)
	if body != "":
		var l := text(body, 14, Color(0.82, 0.9, 1.0), false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.anchor_left = 0.0
		l.anchor_right = 1.0
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
		l.offset_left = 14
		l.offset_right = -14
		l.offset_top = -62
		l.offset_bottom = -6
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	return b

## the board's header: WORLD FRACTURE on the left, the page title and its strap line on an angled bar
func _header(title: String, strap: String, back: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var bb := Data.button("← BACK")
	bb.custom_minimum_size = Vector2(96, 46)
	bb.pressed.connect(back)
	h.add_child(bb)
	var wf := text("WORLD\nFRACTURE", 15, Color(0.75, 0.9, 1.0))
	wf.add_theme_constant_override("line_spacing", -4)
	h.add_child(wf)
	var bar := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.07, 0.15, 0.85)
	s.border_color = EDGE
	s.border_width_bottom = 2
	s.border_width_left = 2
	s.corner_radius_top_left = 16
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 2
	s.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", s)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	bar.add_child(v)
	v.add_child(text(title, 32))
	var st := text(strap, 13, Color(0.6, 0.85, 1.0), false)
	st.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # an upright phone has no room for the whole strap
	st.clip_text = true
	v.add_child(st)
	h.add_child(bar)
	return h

## the strip along the bottom: a label plate and a row of ticks
func _strip(label: String, items: Array, accent := EDGE) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel(accent, Color(0.02, 0.05, 0.11, 0.9), 1))
	# the ticks wrap onto a second line on an upright phone instead of pushing the page off the screen's edge
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 22)
	h.add_theme_constant_override("v_separation", 2)
	p.add_child(h)
	var l := text("  " + label, 16, accent)
	h.add_child(l)
	for it in items:
		h.add_child(text(String(it), 13, Color(0.82, 0.9, 1.0), false))
	return p

## an upright phone stacks the tiles one above the other (each keeps its wide picture); sideways they stand in a row.
## Upright, three tall slivers each showed a tenth of its picture blown up until it was all pixels (owner's phone test)
func _upright() -> bool:
	var vs := get_viewport_rect().size
	return vs.y > vs.x

func _row() -> BoxContainer:
	var row := BoxContainer.new()
	row.vertical = _upright()
	row.add_theme_constant_override("separation", 12 if row.vertical else 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return row

var _was_upright := true
## the phone turned: lay the page out again for the new shape (not while a mode is running over it)
func _turned() -> void:
	if _upright() == _was_upright:
		return
	_was_upright = _upright()
	if view or not page:
		return
	if _mode == "":
		show_hub()
	else:
		open_mode(_mode)

func _page() -> VBoxContainer:
	if page:
		page.queue_free()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 22)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)
	page = m
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	return v

# --------------------------------------------------------------------------------------------- the hub
func show_hub() -> void:
	_mode = ""
	var v := _page()
	v.add_child(_header("GAME MODES", "KILLBOX   /   ROYALE   /   RAIDS   /   DUNGEONS   /   RACES", func(): closed.emit()))
	var row := _row()
	v.add_child(row)
	for md in MODES:
		var id: String = md.id
		var t := _tile(id, String(md.name), String(md.sub), String(md.blurb), md.accent, func(): open_mode(id), true, 30 if _upright() else 32)
		row.add_child(t)
	v.add_child(_strip("EVERY MODE", ["✓ Your operator, guns and gear", "✓ Nex and XP into your profile", "✓ Online with other players", "Bots: Killbox VS BOTS and Royale only"]))

func open_mode(id: String) -> void:
	_mode = id
	match id:
		"pvp":
			_pvp()
		"royale":
			_royale()
		"raids":
			_raids()
		"races":
			_races()
		"dungeons":
			_host(DungeonView.new())

# --------------------------------------------------------------------------------------------- the Killbox
## The Killbox as its own mode, like Destiny's Crucible (owner, Dec 1): playlists, Valor and Glory, the week's challenges
## (scripts/killbox/crucible.gd). The main menu's KILLBOX opens this page on its own (`direct`), BACK closing it.

## ONLINE (players, no bots) or VS BOTS (the bot squads: the only mode with bots in it)
var pvp_bots := false
## the Killbox page's private-match arena list is open
var _private := false
## each playlist's tile wears one of the arenas' pictures
const PLAYLIST_PICS := { "quickplay": "pvp-kaiju-complex", "rumble": "pvp-neon-yard", "competitive": "pvp-fracture-floor", "trials": "pvp-glass-spire",
	"rotator": "pvp-skydock", "banner": "pvp-celestial-span", "private": "pvp-killbox-prime" }

func _pvp() -> void:
	var v := _page()
	var back := func():
		if direct == "pvp":
			closed.emit()
		else:
			show_hub()
	if _private:
		_private_match(v)
		return
	v.add_child(_header("KILLBOX", "THE PIT OF NEON CITY   ·   %s" % ("VS BOTS · OFFLINE PRACTICE" if pvp_bots else "ONLINE · PLAYERS ONLY"), back))
	var sw := HBoxContainer.new()
	sw.add_theme_constant_override("separation", 10)
	for opt in [[false, "ONLINE · PLAYERS"], [true, "VS BOTS"]]:
		var bt := Data.button(String(opt[1]), pvp_bots == bool(opt[0]))
		bt.custom_minimum_size = Vector2(200, 44)
		var want: bool = opt[0]
		bt.pressed.connect(func(): pvp_bots = want; open_mode("pvp"))
		sw.add_child(bt)
	v.add_child(sw)
	var row := _row()
	v.add_child(row)
	# the playlists
	var grid := GridContainer.new()
	grid.columns = 2 if _upright() else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio = 2.2
	var now := int(Time.get_unix_time_from_system())
	for pl in Crucible.PLAYLISTS:
		var id := String(pl.id)
		var sub := String(pl.sub)
		var on := true
		if id == "rotator":
			sub = "This week: " + String(Arena.mode(Crucible.rotator_mode(now)).get("name", Crucible.rotator_mode(now)))
		if id == "banner" and not Crucible.banner_live(now):
			on = false
			sub = "Opens in %d day%s · Friday to Monday" % [Crucible.banner_in(now), "" if Crucible.banner_in(now) == 1 else "s"]
		if not pvp_bots and not bool(pl.online):
			on = false
			sub = "VS BOTS for now · online soon"
		if id == "trials":
			var tp := Gear.profile_load()
			if not Trials.open(tp):
				on = false
				sub = "Opens at level %d" % Trials.LEVEL_GATE
			else:
				sub = "%s · %d SR · next: %s" % [Trials.rank_name(int(Trials.state(tp, now).sr)), int(Trials.state(tp, now).sr), String(Arena.mode(Trials.next_mode(tp, now)).get("name", ""))]
		var t := _tile(String(PLAYLIST_PICS.get(id, "pvp")), String(pl.name), sub, "", Color(1.0, 0.3, 0.7) if on else Color(0.45, 0.4, 0.5), func(): _queue(id), on, 22)
		t.custom_minimum_size = Vector2(0, 118)
		grid.add_child(t)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 2.2
	sc.add_child(grid)
	row.add_child(sc)
	row.add_child(_ranks_panel(now))
	var extra := ["✓ Grit: Quickplay, Rumble, Rotator, Banner", "✓ Renown: Competitive", "✓ Rank-ups pay Nex + an elite drop"]
	if pvp_bots:
		extra.append("Fracture Royale: GAME MODES")
	v.add_child(_strip("KILLBOX", extra, Color(1.0, 0.3, 0.7)))

## Valor, Glory, the record and the week's challenges, down the right of the Killbox page
func _ranks_panel(now: int) -> Control:
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", panel(Color(1.0, 0.3, 0.7)))
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mg := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + k, 12)
	side.add_child(mg)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	mg.add_child(sv)
	var p := Gear.profile_load()
	var k := Crucible.state(p)
	for r in [["VALOR", int(k.valor), false, Color(1.0, 0.55, 0.25)], ["GLORY", int(k.glory), true, Color(0.95, 0.85, 0.35)]]:
		sv.add_child(text("%s  ·  %s" % [r[0], Crucible.rank_name(r[1], r[2]).to_upper()], 16, r[3]))
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.value = Crucible.tier_progress(r[1], r[2])
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		bar.modulate = r[3]
		sv.add_child(bar)
	# Trials: SR, the division and the tier, the season (trials.gd)
	var tr := Trials.state(p, now)
	for line in Trials.take_pending(p, now):
		sv.add_child(text(String(line), 12, Color(1.0, 0.85, 0.4), false))
		Gear.profile_save(p)
	sv.add_child(text("TRIALS  ·  %s  ·  %d SR" % [Trials.rank_name(int(tr.sr)).to_upper(), int(tr.sr)], 16, Trials.color(int(tr.sr))))
	var tbar := ProgressBar.new()
	tbar.name = "TrialsBar"
	tbar.max_value = 1.0
	tbar.step = 0.001
	tbar.value = Trials.progress(int(tr.sr))
	tbar.show_percentage = false
	tbar.custom_minimum_size = Vector2(0, 10)
	tbar.modulate = Trials.color(int(tr.sr))
	sv.add_child(tbar)
	var days := Trials.season_ends_in(now) / 86400
	sv.add_child(text("Season %d · ends in %d day%s · %d – %d · streak %d · best %s" % [int(tr.season) + 1, days, "" if days == 1 else "s", int(tr.wins), int(tr.losses), int(tr.streak), Trials.rank_name(int(tr.best))], 12, Color(0.75, 0.82, 0.92), false))
	sv.add_child(text("Record %d – %d   ·   streak %d   ·   %d eliminations%s" % [int(k.wins), int(k.losses), int(k.streak), int(k.kills), ("   ·   resets %d" % int(k.resets)) if int(k.resets) > 0 else ""], 12, Color(0.75, 0.82, 0.92), false))
	if Crucible.can_reset(p):
		var rb := Data.button("RESET VALOR · LEGEND", true)
		rb.pressed.connect(func():
			var pp := Gear.profile_load()
			if Crucible.reset_valor(pp):
				Gear.profile_save(pp)
			open_mode("pvp"))
		sv.add_child(rb)
	sv.add_child(text("THIS WEEK", 15, Color(1.0, 0.6, 0.85)))
	for c in Crucible.challenges(p, now):
		var mark := "✓" if c.done else "·"
		sv.add_child(text("%s %s  %d/%d" % [mark, c.name, int(c.have), int(c.goal)], 12, Color(0.6, 1.0, 0.7) if c.done else Color(0.85, 0.9, 1.0), false))
		sv.add_child(text("    +%d Nex  +%d XP" % [int(c.nex), int(c.xp)], 11, Color(0.6, 0.68, 0.8), false))
	return side

## queue a playlist: a random arena that plays one of its modes (private match: the arena list)
func _queue(id: String) -> void:
	if id == "private":
		_private = true
		open_mode("pvp")
		return
	var pick := Crucible.pick_match(id, Arena.data().get("arenas", []), int(Time.get_unix_time_from_system()), randf(), not pvp_bots)
	if id == "trials":
		# ranked (trials.gd): from level 10, the mode the rotation is on, always against bots for now
		var tp := Gear.profile_load()
		if not Trials.open(tp):
			return
		var tm := Trials.next_mode(tp, int(Time.get_unix_time_from_system()))
		var ids := Crucible.arenas_for([tm], Arena.data().get("arenas", []))
		if ids.is_empty():
			return
		pick = [ids[randi() % ids.size()], tm]
	if pick.is_empty():
		return
	var av := ArenaView.new()
	av.arena_id = String(pick[0])
	av.mode_id = String(pick[1])
	av.playlist = id
	av.online = not pvp_bots
	_host(av)

## PRIVATE MATCH: every arena, then the arena's own mode list (arena_view.gd's picker); no rank, no challenges
func _private_match(v: VBoxContainer) -> void:
	v.add_child(_header("KILLBOX · PRIVATE MATCH", "ANY ARENA   /   ANY MODE   /   PRACTICE · NO RANK", func(): _private = false; open_mode("pvp")))
	var grid := GridContainer.new()
	grid.columns = 2 if _upright() else 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	v.add_child(sc)
	for id in Arena.arena_ids():
		var a := Arena.new(String(id))
		var aid := String(id)
		var t := _tile("pvp-" + aid, String(a.def.name).to_upper(), String(a.def.get("tag", "Clash · 6 v 6")) if pvp_bots else "Clash · online, players only", "", Color(1.0, 0.3, 0.7), func(): _launch_arena(aid), true, 22)
		t.custom_minimum_size = Vector2(0, 150)
		grid.add_child(t)

func _launch_arena(id: String) -> void:
	var av := ArenaView.new()
	av.arena_id = id
	if not pvp_bots:
		av.online = true
		av.mode_id = "clash"
	_host(av)

# --------------------------------------------------------------------------------------------- Fracture Royale
## Fracture Royale on Fracture Isle (owner, Dec 1: a battle royale like Warzone / Fortnite / Battlefield): pick Solo, Duo
## or Squads; 48 players drop from the dropship; buildings come down under rockets (scripts/killbox/royale_view.gd)
func _royale() -> void:
	var v := _page()
	v.add_child(_header("FRACTURE ROYALE", "FRACTURE ISLE   /   48 PLAYERS   /   THE STORM CLOSES   /   BRING THE BUILDINGS DOWN", show_hub))
	var row := _row()
	v.add_child(row)
	for opt in [[1, "SOLO", "48 players · every one for themselves", "No squad, no revives. Land, loot, last one standing."],
			[2, "DUO", "24 teams of two", "You and one squadmate. Get each other up when you go down."],
			[3, "SQUADS", "16 squads of three", "You and two squadmates. Revive at the beacon, spectate them when you are out."]]:
		var n: int = opt[0]
		var t := _tile(["", "royale-solo", "royale-duo", "royale-squads"][n], String(opt[1]), String(opt[2]), String(opt[3]), Color(0.75, 0.3, 1.0), func(): _launch_royale(n), true, 34)
		row.add_child(t)
	v.add_child(_strip("FRACTURE ISLE", ["Port Veyra", "Fort Ridgeback", "Saltmarsh", "Rustwater Docks", "Greenfield", "Pinecrest", "Quarry Nine", "Hollow Dam", "Signal Hill", "✓ Rockets bring buildings down", "M: the map"], Color(0.75, 0.3, 1.0)))

func _launch_royale(size: int) -> void:
	var rv := RoyaleView.new()
	rv.team_size = size
	_host(rv)

# --------------------------------------------------------------------------------------------- Raids
## raids join the encounter's online fireteam (bots fill the empty slots); off: you and five bots, offline
var raids_online := true

func _raids() -> void:
	var v := _page()
	v.add_child(_header("RAIDS", "SIX-PLAYER SQUADS   /   CHECKPOINTS   /   %s" % ("ONLINE · PLAYERS + BOTS IN THE EMPTY SLOTS" if raids_online else "YOU + FIVE BOTS · OFFLINE"), show_hub))
	var sw := HBoxContainer.new()
	sw.add_theme_constant_override("separation", 10)
	for opt in [[true, "ONLINE SQUAD"], [false, "BOTS ONLY"]]:
		var b := Data.button(String(opt[1]), raids_online == bool(opt[0]))
		b.custom_minimum_size = Vector2(200, 44)
		var want: bool = opt[0]
		b.pressed.connect(func(): raids_online = want; open_mode("raids"))
		sw.add_child(b)
	v.add_child(sw)
	var row := _row()
	v.add_child(row)
	var save := HollowStar.load_save()
	var hero := _tile("raid-hollow-star", "RAID 01 · THE HOLLOW STAR", "Nexus City · Underground Fracture · 3.8 km", "Beneath Nexus City an ancient machine has woken. Descend, shut it down, and break the intelligence that runs it.", Color(0.7, 0.45, 1.0), func(): _launch_raid("broken-gate"), true, 26)
	hero.size_flags_stretch_ratio = 1.6
	row.add_child(hero)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", panel(Color(0.7, 0.45, 1.0)))
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	var mg := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + k, 14)
	side.add_child(mg)
	mg.add_child(sv)
	sv.add_child(text("ENCOUNTERS", 18, Color(0.8, 0.65, 1.0)))
	var n := 1
	for e in HollowStar.ENCOUNTERS:
		var on: bool = e.playable
		var mark := "✓" if on else "·"
		var l := text("%s  %d  %s%s" % [mark, n, String(e.name).to_upper(), "" if on else "  (coming)"], 14, Color(0.9, 0.92, 1.0) if on else Color(0.5, 0.55, 0.65), false)
		sv.add_child(l)
		n += 1
	sv.add_child(text(("Squad: the players in the encounter, bots in the empty slots\nThe first one in leads" if raids_online else "Squad: you + Vance, Iko, Sable, Ren, Tamsin") + "\nLives: %d shared · Clears: %d%s" % [HollowStar.LIVES, int(save.clears), ("\nBest: %d:%02d" % [int(float(save.best) / 60.0), int(fmod(float(save.best), 60.0))]) if float(save.best) > 0.0 else ""], 13, Color(0.75, 0.82, 0.92), false))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(spacer)
	var go := Data.button("▶ LAUNCH · THE BROKEN GATE", true)
	go.custom_minimum_size = Vector2(0, 50)
	go.pressed.connect(func(): _launch_raid("broken-gate"))
	sv.add_child(go)
	if String(save.checkpoint) == "hollow-star-boss":
		var cp := Data.button("▶ CHECKPOINT · THE HOLLOW STAR", true)
		cp.custom_minimum_size = Vector2(0, 50)
		cp.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
		cp.pressed.connect(func(): _launch_raid("hollow-star-boss"))
		sv.add_child(cp)
	v.add_child(_strip("RAID RULES", ["✓ First clear: Hollow Star Lens + Starbreaker title", "✓ Wipe = encounter restarts", "✓ No map: follow the light down"], Color(0.7, 0.45, 1.0)))

func _launch_raid(at: String) -> void:
	var rv := RaidView.new()
	rv.start_at = at
	rv.online = raids_online
	rv.next.connect(func(enc: String): _launch_raid(enc))
	_host(rv)

# --------------------------------------------------------------------------------------------- Races
func _races() -> void:
	var v := _page()
	v.add_child(_header("RACES", "VENUES   /   STREET CIRCUITS   /   ONLINE · YOUR GARAGE CAR VS THE PLAYERS ON THE LINE", show_hub))
	var row := _row()
	v.add_child(row)
	for id in Track.TRACKS.keys():
		var tr := Track.new(String(id))
		var tid := String(id)
		var street := tr.street()
		var sub := "%s · %d laps · %.1f km" % ["Street circuit, night" if street else "Racing venue, day", int(tr.def.laps), tr.length / 1000.0]
		var body := "Neon City's blocks at night: barriers, right-angle corners, the market jog. Win: %d Nex." % int(tr.def.prize[0]) if street else "Stands, pit lane and start lights; a grand-prix lap with a hairpin and esses. Win: %d Nex." % int(tr.def.prize[0])
		row.add_child(_tile("race-" + tid, String(tr.def.name).to_upper(), sub, body, Color(0.3, 0.9, 1.0), func(): _launch_race(tid), true, 28))
	v.add_child(_championship())
	v.add_child(_track_pack())
	# the air race (air_race.gd): the Skyways ring course over Nexus City against three rival jets
	var air := _row()
	v.add_child(air)
	air.add_child(_tile("race-air", "AIR RACE · NEXUS SKYLINE", "Skyways · 8 rings · the F-39 Jupiter", "Lift off the runway and the field lifts with you: three rival jets fly the rings at their own pace. First through the last ring wins %d Nex." % int(load("res://scripts/flying/air_race.gd").PURSE[0]), Color(0.3, 0.9, 1.0), _launch_air_race, true, 28))
	v.add_child(_strip("RACE CLASSES", ["✓ Street", "✓ Supercar", "✓ Motorcycle", "✓ Off-road / mud", "✓ Air races"], Color(0.3, 0.9, 1.0)))

func _launch_air_race() -> void:
	var sv: Control = load("res://scripts/flying/skyways_view.gd").new()
	sv.craft_id = "vanguard-jet"
	sv.air_race = true
	_host(sv)

## the World Street Championship (street_championship.gd; owner, Dec 5): the season's six rounds in order — the next one
## to race lit, the scored ones with your place, a later one still locked — and the standings; once the sixth is run, a
## new season. Rounds are raced against the season's drivers (AI), not online.
func _championship() -> Control:
	const Champ := preload("res://scripts/racing/street_championship.gd")
	var champ = Champ.load_or_fresh()
	var box := VBoxContainer.new()
	var head := HBoxContainer.new()
	head.add_child(text("  WORLD STREET CHAMPIONSHIP · SEASON %d%s" % [int(champ.season), ("   ★ ×%d" % int(champ.titles)) if int(champ.titles) > 0 else ""], 16, Color(1.0, 0.35, 0.65)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	if champ.finished():
		var again := Button.new()
		again.text = "NEW SEASON"
		again.pressed.connect(func():
			champ.new_season()
			champ.save()
			open_mode("races"))
		head.add_child(again)
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2 if _upright() else 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var nxt: String = champ.next_round()
	for id in Champ.rounds():
		var d: Dictionary = Track.def_of(String(id))
		if d.is_empty():
			continue
		var tid := String(id)
		var res: Dictionary = champ.results.get(tid, {})
		var mark := ("✓ P%d" % int(res.place)) if not res.is_empty() else ("▶ NEXT" if tid == nxt else "LOCKED")
		var laps_s := "sprint" if bool(d.get("open", false)) else "%d laps" % int(d.laps)
		var b := Button.new()
		b.text = "R%d %s · %s\n%s · %s · %.1f km · %s" % [int(d.round), String(d.name).to_upper(), mark, String(d.region), laps_s, float(d.target_km), String(d.difficulty)]
		b.tooltip_text = String(d.get("blurb", ""))
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		# the next round and the scored ones (practice) can be raced; the later ones wait their turn
		b.disabled = res.is_empty() and tid != nxt
		b.pressed.connect(func(): _launch_round(tid))
		grid.add_child(b)
	box.add_child(grid)
	var rows: Array = champ.standings()
	if not rows.is_empty():
		var line := "  STANDINGS  "
		for i in mini(3, rows.size()):
			line += "%d. %s %d   " % [i + 1, rows[i][0], rows[i][1]]
		line += "·  YOU P%d" % champ.position_of(Champ.PLAYER)
		box.add_child(text(line, 13, Color(0.85, 0.9, 1.0), false))
	return box

func _launch_round(id: String) -> void:
	var rv := RaceView.new()
	rv.track_id = id
	rv.online = false
	rv.season = true
	_host(rv)

## Track Pack 01 (the owner's eight long tracks, track_pack.gd): a button each, and how many laps — one, the board's
## shortest race, or its longest
const LAP_MODES := ["1 LAP", "BOARD", "ENDURANCE"]
var lap_mode := 1

func _track_pack() -> Control:
	const TrackPack := preload("res://scripts/racing/track_pack.gd")
	var box := VBoxContainer.new()
	var head := HBoxContainer.new()
	head.add_child(text("  TRACK PACK 01 · the owner's long tracks", 16, Color(1.0, 0.75, 0.3)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var laps_b := Button.new()
	laps_b.text = "LAPS: " + String(LAP_MODES[lap_mode])
	laps_b.pressed.connect(func():
		lap_mode = (lap_mode + 1) % LAP_MODES.size()
		open_mode("races"))
	head.add_child(laps_b)
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2 if _upright() else 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for id in TrackPack.ids():
		var d: Dictionary = Track.def_of(String(id))
		if d.is_empty():
			continue
		var n := pack_laps(d)
		var b := Button.new()
		b.text = "%s\n%s · %d lap%s · %d km" % [String(d.name).to_upper(), String(d.region), n, "" if n == 1 else "s", int(round(float(d.target_km) * n))]
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		var tid := String(id)
		b.pressed.connect(func(): _launch_race(tid, pack_laps(Track.def_of(tid))))
		grid.add_child(b)
	box.add_child(grid)
	return box

func pack_laps(d: Dictionary) -> int:
	var r: Array = d.get("lap_range", [int(d.get("laps", 1)), int(d.get("laps", 1))])
	return [1, int(r[0]), int(r[1])][lap_mode]

## the lobby's races are between players (race_view.gd `online`): no AI rivals outside the story
var races_online := true

func _launch_race(id: String, laps := 0) -> void:
	var rv := RaceView.new()
	rv.track_id = id
	rv.laps = laps
	rv.online = races_online
	_host(rv)

# --------------------------------------------------------------------------------------------- hosting a mode
func _host(v: Control) -> void:
	if view:
		view.queue_free()
	view = v
	page.visible = false
	v.closed.connect(_view_closed)
	add_child(v)

func _view_closed() -> void:
	if view:
		view.queue_free()
		view = null
	open_mode(_mode)
