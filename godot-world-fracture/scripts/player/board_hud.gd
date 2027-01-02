extends Control
## The game screen from the owner's boards (Nov 22, docs/reference/nfs-night/skydeck-board-1/2.png): one frame every
## view gets through touch_controls.gd —
##   top left    the weapon card, Destiny's three (Dec 3): the gun in hand on the plate (its ammo colour down the edge,
##               PRIMARY / SPECIAL / HEAVY, the name, the magazine big and the reserve small) and the other two under
##               it as chips with their ammo colour and rounds — a tap on a chip draws that gun
##   top centre  the compass strip (W · NW · ◆ · N · NE …, turning with the camera) and the place line under it,
##               then the quest panel (gold diamond, title, checkbox lines)
##   top right   the operator plate: the chevron emblem, "Operator Lv. N", the green hull bar and the blue shield bar
##               with their numbers, Nex and shards
## Data: hull / shield come from touch_controls.show_hull; the weapon from its ammo / weapon_name labels (the views
## keep writing those); level / Nex / shards from user://profile.json (re-read every 2 s); place and quest from the
## host view (`place`, `set_quest`) — when a view sets no quest, the day's goals (progression.gd) fill the panel.
## Everything draws in _draw on this one Control (no theme, no per-element nodes): cheap on the phone.
## An upright phone (narrow(), under NARROW px wide) has no room for three blocks across the top (owner, Dec 1: "clean up
## and fix the HUD" — the plate sat over the weapon card, the compass and the views' buttons): the operator plate goes
## under the weapon card as a compact plate, the compass is dropped (the GPS dial turns with the camera and says where you
## are), and the quest panel stands in the left column under the plate and the grenade line. touch_controls.gd lays its
## GEAR / II and its labels round the same column (left_column()).

const Progression := preload("res://scripts/progress/progression.gd")
const WeaponWheel := preload("res://scripts/front/weapon_wheel.gd")

const GOLD := Color(1.0, 0.78, 0.32)
const PLATE := Color(0.03, 0.025, 0.06, 0.72)
const EDGE := Color(0.62, 0.3, 1.0, 0.9)
const GREEN := Color(0.25, 0.95, 0.45)
const BLUE := Color(0.25, 0.65, 1.0)

var source: Control            # the touch_controls.gd this sits in (ammo / weapon_name)
var place := ""                # "Neon City • Grand Casino Skydeck (380 m)"
var hull := 1.0
var shield := -1.0
var hull_max := 100.0
var shield_max := 40.0
var quest_title := ""
var quest_lines: Array = []    # [{text, done}]
var compass_on := true

var _level := 1
var _nex := 0
var _emblem: Dictionary = {}        # the worn emblem (collections.gd), drawn on the operator plate
var _shards := 0
var _profile_t := 0.0
var _font: Font
var cam: Camera3D               # the view's camera; found by itself when a view keeps its 3D in a SubViewport
var _cam_t := 0.0
## a view's own top-row buttons (LEAVE at (250, 8), CO-OP, …) under the compass push the centre block down
var _top := 0.0
var _top_t := 0.0
## upright: the bottom of a view's own lines in the left column, so the quest panel goes under them
var _left := 0.0

const NARROW := 760.0
## the upright phone's layout
func narrow() -> bool:
	return size.x > 0.0 and size.x < NARROW
## the left column under the weapon card. Upright: the compact plate with GEAR · II beside it, the grenade line, then a
## view's own line (view_line_y), then the quest panel under whatever the view put there. Sideways the plate and
## GEAR · II stay top right (there is room) and the grenade line sits under the card. touch_controls.gd reads it.
static func left_column(is_narrow: bool) -> Dictionary:
	if is_narrow:
		return { "plate": Rect2(12, 92 + CHIPS_H, 200, 56), "buttons": Vector2(220, 98 + CHIPS_H), "grenade": 154.0 + CHIPS_H, "quest": 180.0 + CHIPS_H }
	return { "buttons": Vector2(-458, 82), "grenade": 100.0 + CHIPS_H, "quest": -1.0 }

## the HUD rule for a view's own line at the top left (a scenario's line, the boss bar, a race's box): this y and down
static func view_line_y(width: float) -> float:
	return (178.0 if width > 0.0 and width < NARROW else 118.0) + CHIPS_H

## the chips row under the weapon card (the two guns not in hand) and its height in the left column
const CHIPS_H := 30.0
const CHIPS_Y := 90.0
static func chip_rects(is_narrow: bool) -> Array:
	var cw := 200.0 if is_narrow else 230.0
	var w := (cw - 18.0) * 0.5
	return [Rect2(16, CHIPS_Y, w, 24), Rect2(16 + w + 6.0, CHIPS_Y, w, 24)]

## the carried guns (gunplay.gd hud_weapons), re-read each frame from the operator's gunplay
var weapons: Array = []
const AMMO_COLOR := { "primary": Color(0.93, 0.93, 0.9), "special": Color(0.35, 0.95, 0.45), "heavy": Color(0.72, 0.42, 1.0) }
const AMMO_LABEL := { "primary": "PRIMARY", "special": "SPECIAL", "heavy": "HEAVY" }
## a gun's kind on a chip, short enough to leave room for its rounds
const SHORT := { "Assault Rifle": "Rifle", "Sniper Rifle": "Sniper", "Fusion Rifle": "Fusion", "Submachine Gun": "SMG",
	"Light Machine Gun": "LMG", "Hand Cannon": "Hand Cannon", "Heavy Cannon": "Cannon", "Marksman Rifle": "Marksman",
	"Rocket Launcher": "Rockets", "Grenade Launcher": "Grenades", "Combat Bow": "Bow" }
## the guns not in hand, in slot order (what the chips show)
func others() -> Array:
	return weapons.filter(func(w: Dictionary) -> bool: return not bool(w.current))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_read_profile()

var _view_quest := false
## the day's goals (when no view sets a quest) stand open DAILY_OPEN seconds when a view opens and whenever a goal moves,
## then fold to a chip — open, they sat over the middle of every race, fight and arena (look review, Nov 24)
const DAILY_OPEN := 6.0
var _daily_open := DAILY_OPEN
var _daily_sig := ""
func set_quest(title: String, lines: Array) -> void:
	quest_title = title
	quest_lines = lines
	_view_quest = title != ""
	queue_redraw()

## the ability tiles (close_combat → touch_controls.show_abilities): [{name, ready 0..1, color, super}]
var abilities: Array = []
## Destiny's kit row (touch_controls.show_kit): grenade, class ability, jump — drawn left of the ability tiles
var kit: Array = []
const KIT_KEYS := { "grenade": "J", "dodge": "C", "jump": "SP" }
var ability_keys := ["1", "2", "3"]
var tiles_on := true

## Destiny's Crucible screen (owner, Jan 1: "remove HUD display and make it look and run like destiny"): on a wide screen
## the board strips to what the Crucible shows — the radar top left, the score and clock top centre, the three guns top
## right, the health bar only while you are hurt, the grenade / class / jump and ability tiles bottom left over the super
## bar. No quest panel, compass or operator plate. A view turns it on (arena_view.gd); an upright phone keeps its layout.
var crucible := false
## nothing drawn at all (H in the arena; WF_KB_NOHUD for clean captures)
var hud_hidden := false
## the Crucible score: { us, them, clock, mode, target, zones: [{id, owner}] } (owner 1 ours, 0 theirs, -1 nobody)
var score: Dictionary = {}
## the radar: [{p: Vector2 metres (x right, y ahead of the camera), foe: bool}] within RADAR_M
var radar: Array = []
const RADAR_M := 40.0
var _hurt_show := 0.0
var _last_hp := -1.0

func _process(dt: float) -> void:
	_hurt_show -= dt
	_daily_open -= dt
	_profile_t -= dt
	_top_t -= dt
	if _top_t <= 0.0:
		_top_t = 1.0
		_top = _clear_top()
		_left = _clear_left()
	if _profile_t <= 0.0:
		_profile_t = 2.0
		_read_profile()
	weapons = []
	var gp := WeaponWheel.find_gunplay(get_tree()) if is_inside_tree() else null
	if gp and gp.has_method("hud_weapons") and (gp.get("guns") as Array).size() <= 3 and not bool(gp.get("holstered")):
		weapons = gp.hud_weapons()
	queue_redraw()

func _clear_top() -> float:
	var host := source.get_parent() if source else null
	if host == null:
		return 0.0
	var cx := size.x * 0.5
	var lo := 0.0
	for b in host.find_children("*", "BaseButton", true, false):
		var c := b as Control
		if c == null or not c.is_visible_in_tree() or c.is_ancestor_of(self) or (source and source.is_ancestor_of(c)):
			continue
		var r := c.get_global_rect()
		if r.position.y < 50.0 and r.end.x > cx - 180.0 and r.position.x < cx + 180.0:
			lo = maxf(lo, r.end.y + 4.0)
	return lo

func _clear_left() -> float:
	var host := source.get_parent() if source else null
	if host == null or not narrow():
		return 0.0
	var lo := 0.0
	for n in host.find_children("*", "Control", true, false):
		var c := n as Control
		if c is BaseButton or c is Container or c == self or c.is_ancestor_of(self) or (source and (source == c or source.is_ancestor_of(c))):
			continue
		if not c.is_visible_in_tree() or (c is Label and (c as Label).text == ""):
			continue
		var r := c.get_global_rect()
		if r.position.x < 230.0 and r.position.y >= 150.0 and r.position.y < 420.0 and r.size.y < 200.0 and r.size.x < size.x * 0.9:
			lo = maxf(lo, r.end.y + 6.0)
	return lo

func _read_profile() -> void:
	var f := FileAccess.open("user://profile.json", FileAccess.READ)
	if f == null:
		return
	var p = JSON.parse_string(f.get_as_text())
	if not (p is Dictionary):
		return
	_level = Progression.level_for(int(p.get("xp", 0)))
	_nex = int(p.get("nex", 0))
	_shards = int(p.get("shards", 0))
	_emblem = load("res://scripts/progress/collections.gd").emblem(p)
	if not _view_quest:
		var lines: Array = []
		for g in Progression.daily(p):
			lines.append({ "text": "%s  %d/%d" % [g.label, g.progress, g.target], "done": g.done })
		quest_title = "Daily Goals"
		quest_lines = lines
		var sig := str(lines)
		if sig != _daily_sig:
			if _daily_sig != "":
				_daily_open = DAILY_OPEN   # a goal moved: show it, then fold again
			_daily_sig = sig

func _draw() -> void:
	var w := size.x
	if hud_hidden:
		return
	if crucible and not narrow():
		_crucible_screen()
		return
	_weapon_card()
	if narrow():
		_quest(w * 0.5)
		_operator_compact(left_column(true).plate)
	else:
		if compass_on:
			_compass(w * 0.5)
		_quest(w * 0.5)
		_operator(w - 92.0)
	if tiles_on and not abilities.is_empty():
		for i in abilities.size():
			var r := Rect2(w - 20.0 - (abilities.size() - i) * 74.0, size.y - 86.0, 66.0, 66.0)
			tile(self, r, abilities[i], i, ability_keys[i] if i < ability_keys.size() else "", _font)
	if tiles_on and not kit.is_empty():
		# the grenade, the class ability and the jump: smaller, left of the abilities with a gap
		var right := w - 20.0 - abilities.size() * 74.0 - 18.0
		for i in kit.size():
			var r := Rect2(right - (kit.size() - i) * 60.0, size.y - 76.0, 52.0, 52.0)
			tile(self, r, kit[i], i, String(KIT_KEYS.get(String(kit[i].get("glyph", "")), "")), _font)

# --------------------------------------------------------------------------------------------- the Crucible screen
const FOE := Color(0.95, 0.28, 0.24)
const ALLY := Color(0.3, 0.66, 1.0)
func _crucible_screen() -> void:
	var w := size.x
	var h := size.y
	_radar(Vector2(86, 86), 66.0)
	_score_bar(w * 0.5)
	_gun_stack(w - 24.0)
	_health(w * 0.5, 96.0)
	# bottom left: the kit row (grenade, class, jump) then the ability tiles, the super bar under them
	var x := 24.0
	var y := h - 98.0
	for i in kit.size():
		tile(self, Rect2(x, y + 10.0, 48.0, 48.0), kit[i], i, String(KIT_KEYS.get(String(kit[i].get("glyph", "")), "")), _font)
		x += 56.0
	x += 10.0
	var sup: Dictionary = {}
	for i in abilities.size():
		var a: Dictionary = abilities[i]
		if bool(a.get("super", false)) or i == 2:
			sup = a
		tile(self, Rect2(x, y + 4.0, 56.0, 56.0), a, i, ability_keys[i] if i < ability_keys.size() else "", _font)
		x += 64.0
	if not sup.is_empty():
		var bw := x - 34.0
		var ready := clampf(float(sup.get("ready", 0.0)), 0.0, 1.0)
		var sc: Color = sup.get("color", Color(0.7, 0.4, 1.0))
		draw_rect(Rect2(24, h - 28, bw, 6), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(24, h - 28, bw * ready, 6), sc if ready >= 1.0 else Color(sc.r, sc.g, sc.b, 0.75))
		if ready >= 1.0:
			draw_rect(Rect2(22, h - 30, bw + 4, 10), Color(sc.r, sc.g, sc.b, 0.4), false, 2.0)
			_text("SUPER READY", Vector2(24, h - 34), 11, sc.lerp(Color.WHITE, 0.4))

## Destiny's radar: a dark disc, a forward cone lighter, rings at half and full range, foes as red wedges, allies as blue
## dots, you as the chevron in the middle
func _radar(c: Vector2, r: float) -> void:
	draw_circle(c, r, Color(0.02, 0.02, 0.05, 0.5))
	var cone := PackedVector2Array([c])
	for k in 13:
		cone.append(c + Vector2.from_angle(-PI / 2 - 0.6 + 1.2 * k / 12.0) * r)
	draw_colored_polygon(cone, Color(1, 1, 1, 0.05))
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.35), 1.5, true)
	draw_arc(c, r * 0.5, 0, TAU, 32, Color(1, 1, 1, 0.14), 1.0, true)
	for b in radar:
		var p: Vector2 = b.p
		if p.length() > RADAR_M:
			continue
		var q := c + Vector2(p.x, -p.y) / RADAR_M * r
		if bool(b.foe):
			# a wedge pointing at the foe, brighter the closer
			var d := (q - c).normalized() if (q - c).length() > 1.0 else Vector2.UP
			var side := Vector2(-d.y, d.x) * 6.0
			var near := 1.0 - p.length() / RADAR_M
			draw_colored_polygon(PackedVector2Array([q + d * 6.0, q - d * 4.0 + side, q - d * 4.0 - side]), Color(FOE.r, FOE.g, FOE.b, 0.55 + 0.45 * near))
		else:
			draw_circle(q, 3.5, ALLY)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(0, 3), c + Vector2(-6, 6)]), Color(1, 1, 1, 0.95))

## the score: our blue block and number, the clock, their red block and number; the mode and the target under; the
## zones as letters in their holder's colour
func _score_bar(cx: float) -> void:
	if score.is_empty():
		return
	var y := 14.0
	var bw := 74.0
	draw_rect(Rect2(cx - 48 - bw, y, bw, 34), Color(ALLY.r, ALLY.g, ALLY.b, 0.78))
	draw_rect(Rect2(cx + 48, y, bw, 34), Color(FOE.r, FOE.g, FOE.b, 0.78))
	draw_rect(Rect2(cx - 48, y, 96, 34), Color(0.02, 0.02, 0.05, 0.62))
	_text(str(score.get("us", 0)), Vector2(cx - 48 - bw, y + 27), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, bw)
	_text(str(score.get("them", 0)), Vector2(cx + 48, y + 27), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, bw)
	_text(String(score.get("clock", "")), Vector2(cx - 48, y + 24), 17, Color(0.92, 0.93, 0.97), HORIZONTAL_ALIGNMENT_CENTER, 96)
	var sub := String(score.get("mode", "")).to_upper()
	if int(score.get("target", 0)) > 0:
		sub += "  ·  FIRST TO %d" % int(score.target)
	_text(sub, Vector2(cx - 150, y + 50), 11, Color(0.85, 0.86, 0.92, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 300)
	var zs: Array = score.get("zones", [])
	for i in zs.size():
		var z: Dictionary = zs[i]
		var zc := Vector2(cx + (i - (zs.size() - 1) * 0.5) * 30.0, y + 72.0)
		var own := int(z.get("owner", -1))
		var col := ALLY if own == 1 else (FOE if own == 0 else Color(0.8, 0.8, 0.85))
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(zc + Vector2.from_angle(k * TAU / 6.0 - PI / 2) * 11.0)
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.35 if own < 0 else 0.7))
		draw_polyline(pts, col, 1.5, true)
		_text(String(z.get("id", "")), zc + Vector2(-11, 5), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 22)

## the three guns top right, the one in hand on top and bright with its magazine big, the others dim with their rounds;
## each with its ammo colour as a bar at the right edge (Destiny 2)
func _gun_stack(right: float) -> void:
	var y := 18.0
	if weapons.is_empty():
		if source and source.ammo:
			_text(source.weapon_name.text.to_upper() if source.weapon_name else "", Vector2(right - 260, y + 14), 12, Color(0.9, 0.92, 0.97), HORIZONTAL_ALIGNMENT_RIGHT, 260)
			_text(source.ammo.text, Vector2(right - 260, y + 44), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 260)
		return
	var order: Array = weapons.filter(func(g: Dictionary) -> bool: return bool(g.current))
	order.append_array(others())
	for g in order:
		var cur := bool(g.current)
		var ac: Color = AMMO_COLOR[String(g.ammo)]
		var dim := 1.0 if cur else (0.35 if bool(g.empty) else 0.6)
		var rh := 46.0 if cur else 26.0
		draw_rect(Rect2(right - 4, y, 4, rh), Color(ac.r, ac.g, ac.b, dim))
		var nm := String(g.name).to_upper()
		if cur:
			_text(nm if nm.length() <= 24 else nm.left(23) + "…", Vector2(right - 270, y + 13), 11, Color(0.9, 0.92, 0.97), HORIZONTAL_ALIGNMENT_RIGHT, 258)
			var reload: bool = source != null and source.ammo != null and source.ammo.text == "RELOADING"
			var mag := "RELOADING" if reload else str(int(g.mag))
			_text(str(int(g.reserve)), Vector2(right - 270, y + 42), 14, Color(0.78, 0.8, 0.88), HORIZONTAL_ALIGNMENT_RIGHT, 258)
			var rw := _font.get_string_size(str(int(g.reserve)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			_text(mag, Vector2(right - 280 - rw, y + 44), 30 if not reload else 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 258)
		else:
			var kind := String(SHORT.get(String(g.category), String(g.category).get_slice(" ", 0))).to_upper()
			_text("%s   %d" % [kind, int(g.mag) + int(g.reserve)], Vector2(right - 270, y + 18), 12, Color(0.88, 0.9, 0.95, dim), HORIZONTAL_ALIGNMENT_RIGHT, 258)
		y += rh + 6.0

## the health bar under the score, only while you are hurt (and a moment after)
func _health(cx: float, y: float) -> void:
	var hp := hull + (maxf(shield, 0.0) if shield >= 0.0 else 0.0)
	if _last_hp >= 0.0 and hp < _last_hp - 0.001:
		_hurt_show = 3.0
	_last_hp = hp
	var full := hull >= 0.999 and (shield < 0.0 or shield >= 0.999)
	if full and _hurt_show <= 0.0:
		return
	var a := clampf(_hurt_show, 0.0, 1.0) if full else 1.0
	var bw := 280.0
	var x := cx - bw * 0.5
	draw_rect(Rect2(x - 1, y - 1, bw + 2, 10), Color(0, 0, 0, 0.55 * a))
	draw_rect(Rect2(x, y, bw * clampf(hull, 0.0, 1.0), 8), Color(0.95, 0.95, 0.97, 0.9 * a) if hull > 0.3 else Color(FOE.r, FOE.g, FOE.b, a))
	if shield >= 0.0:
		draw_rect(Rect2(x, y - 5, bw * clampf(shield, 0.0, 1.0), 3), Color(BLUE.r, BLUE.g, BLUE.b, 0.9 * a))

# --------------------------------------------------------------------------------------------- pieces
func _text(t: String, at: Vector2, sz: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(_font, at + Vector2(1, 1), t, align, width, sz, Color(0, 0, 0, 0.75))
	draw_string(_font, at, t, align, width, sz, c)

func _slant(x: float, y: float, w: float, h: float, fill: Color, edge: Color) -> void:
	var k := h * 0.35
	var pts := PackedVector2Array([Vector2(x + k, y), Vector2(x + w, y), Vector2(x + w - k, y + h), Vector2(x, y + h)])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, 1.5, true)

func _weapon_card() -> void:
	if source == null:
		return
	var name: String = source.weapon_name.text if source.weapon_name else ""
	var am: String = source.ammo.text if source.ammo else ""
	if name == "" and am == "":
		return
	var cw := 200.0 if narrow() else 230.0
	_slant(12, 12, cw, 74, PLATE, EDGE)   # ends before x 250, where views put their LEAVE button (HUD rule)
	var held: Dictionary = {}
	for w in weapons:
		# only while the card shows that gun (a view writing a car's name and speed there keeps its plain card)
		if bool(w.current) and String(w.name).to_upper() == name.to_upper():
			held = w
	if held.is_empty():
		draw_line(Vector2(30, 12), Vector2(cw, 12), GOLD, 2.0)
		_text(name.to_upper(), Vector2(30, 34), 14, Color(0.85, 0.88, 0.95))
	else:
		# Destiny's line: the ammo type in its colour over the name, a bar of that colour along the top
		var ac: Color = AMMO_COLOR[String(held.ammo)]
		draw_line(Vector2(30, 12), Vector2(cw, 12), ac, 3.0)
		_text(AMMO_LABEL[String(held.ammo)], Vector2(30, 27), 10, ac)
		var nm := name.to_upper()
		_text(nm if nm.length() <= 22 else nm.left(21) + "…", Vector2(30, 41), 13, Color(0.9, 0.92, 0.97))
		_chips()
	# "30 / 270" → the board's big magazine and small reserve
	var parts := am.split("/")
	if parts.size() == 2:
		var mag := parts[0].strip_edges()
		var big := 30 if not held.is_empty() else 34
		_text(mag, Vector2(30, 78) if not held.is_empty() else Vector2(30, 74), big, Color.WHITE)
		var mw := _font.get_string_size(mag, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		draw_line(Vector2(38 + mw, 50), Vector2(32 + mw, 76), Color(1, 1, 1, 0.6), 2.0)
		_text(parts[1].strip_edges(), Vector2(44 + mw, 74), 18, Color(0.8, 0.82, 0.9))
	else:
		_text(am, Vector2(30, 72), 26 if am.length() < 10 else 18, Color.WHITE)

## the two guns not in hand under the card: a dark chip each, its ammo colour as a block at the left, the gun's kind and
## its rounds (magazine + reserve); an empty one dimmed
func _chips() -> void:
	var rs := chip_rects(narrow())
	var o := others()
	for k in mini(o.size(), 2):
		var w: Dictionary = o[k]
		var r: Rect2 = rs[k]
		var ac: Color = AMMO_COLOR[String(w.ammo)]
		var dim := 0.45 if bool(w.empty) else 1.0
		draw_rect(r, Color(PLATE.r, PLATE.g, PLATE.b, 0.66))
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), Color(ac.r, ac.g, ac.b, dim))
		draw_rect(r, Color(ac.r, ac.g, ac.b, 0.35 * dim), false, 1.0)
		var kind := String(SHORT.get(String(w.category), String(w.category).get_slice(" ", 0))).to_upper()
		_text(kind, r.position + Vector2(10, 16), 10, Color(0.85, 0.88, 0.95, dim))
		_text(str(int(w.mag) + int(w.reserve)), Vector2(r.position.x, r.position.y + 17), 13, Color(ac.r, ac.g, ac.b, dim), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6.0)

func _compass(cx: float) -> void:
	_cam_t -= get_process_delta_time()
	if (cam == null or not is_instance_valid(cam) or not cam.current) and _cam_t <= 0.0:
		_cam_t = 1.0
		cam = get_viewport().get_camera_3d()
		if cam == null:
			for c in get_tree().root.find_children("*", "Camera3D", true, false):
				if (c as Camera3D).current and (c as Camera3D).is_visible_in_tree():
					cam = c
					break
	if cam == null or not is_instance_valid(cam):
		return
	var fwd := -cam.global_transform.basis.z
	var heading := rad_to_deg(atan2(fwd.x, -fwd.z))   # 0 = north (-z), clockwise
	var half := 170.0
	var y := 22.0 + _top
	draw_line(Vector2(cx - half, y + 10), Vector2(cx + half, y + 10), Color(1, 1, 1, 0.35), 1.0)
	var names := { 0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW" }
	var px_per_deg := half / 80.0
	var start := int(floor((heading - 80.0) / 15.0)) * 15
	for d in range(start, int(heading + 81.0), 15):
		var x := cx + (d - heading) * px_per_deg
		if absf(x - cx) > half:
			continue
		var a := 1.0 - absf(x - cx) / half
		var key := posmod(d, 360)
		if names.has(key):
			_text(names[key], Vector2(x - 20, y + 4), 16, Color(1, 1, 1, 0.4 + 0.6 * a), HORIZONTAL_ALIGNMENT_CENTER, 40)
		else:
			draw_line(Vector2(x, y + 4), Vector2(x, y + 10), Color(1, 1, 1, 0.5 * a), 1.0)
	# the gold diamond at the heading
	var dp := PackedVector2Array([Vector2(cx, y - 14), Vector2(cx + 6, y - 8), Vector2(cx, y - 2), Vector2(cx - 6, y - 8)])
	draw_colored_polygon(dp, GOLD)
	if place != "":
		_text(place, Vector2(cx - 300, y + 34), 16, Color(0.95, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 600)

func _quest(cx: float) -> void:
	if quest_title == "" or quest_lines.is_empty():
		return
	var x := cx - 160.0
	var y := 66.0 + _top
	var pw := 320.0
	if narrow():
		# upright: the left column, clear of the GPS dial on the right
		x = 12.0
		y = maxf(float(left_column(true).quest), _left)
		pw = minf(320.0, size.x - 200.0)
	if not _view_quest and _daily_open <= 0.0:
		# folded: one chip, the diamond and how many of the day's goals are done
		var done := 0
		for q in quest_lines:
			if (q as Dictionary).get("done", false):
				done += 1
		var cw := 176.0
		var cxx := x if narrow() else cx - cw * 0.5
		draw_rect(Rect2(cxx, y, cw, 26), Color(0.02, 0.02, 0.05, 0.5))
		draw_rect(Rect2(cxx, y, 2, 26), GOLD)
		var cd := PackedVector2Array([Vector2(cxx + 14, y + 6), Vector2(cxx + 21, y + 13), Vector2(cxx + 14, y + 20), Vector2(cxx + 7, y + 13)])
		draw_colored_polygon(cd, GOLD)
		_text("%s  %d/%d" % [quest_title, done, quest_lines.size()], Vector2(cxx + 28, y + 18), 13, GOLD)
		return
	var h := 30.0 + 22.0 * quest_lines.size()
	draw_rect(Rect2(x, y, pw, h), Color(0.02, 0.02, 0.05, 0.55))
	draw_rect(Rect2(x, y, 2, h), GOLD)
	var dp := PackedVector2Array([Vector2(x + 16, y + 8), Vector2(x + 24, y + 16), Vector2(x + 16, y + 24), Vector2(x + 8, y + 16)])
	draw_colored_polygon(dp, GOLD)
	_text(quest_title, Vector2(x + 32, y + 22), 16, GOLD)
	for i in quest_lines.size():
		var q: Dictionary = quest_lines[i]
		var ly := y + 30.0 + i * 22.0
		draw_rect(Rect2(x + 12, ly + 3, 12, 12), Color(1, 1, 1, 0.8), false, 1.5)
		if q.get("done", false):
			draw_line(Vector2(x + 14, ly + 9), Vector2(x + 17, ly + 13), GOLD, 2.0)
			draw_line(Vector2(x + 17, ly + 13), Vector2(x + 23, ly + 4), GOLD, 2.0)
		_text(String(q.get("text", "")), Vector2(x + 32, ly + 15), 13, Color(1, 1, 1, 0.55 if q.get("done", false) else 0.92))

func _operator(right: float) -> void:
	var x := right - 300.0
	var y := 2.0     # ends at 68, over the GPS dial's top at 70 (it sat on the dial's N)
	draw_rect(Rect2(x, y, 300, 66), PLATE)
	draw_line(Vector2(x, y), Vector2(x + 300, y), EDGE, 1.5)
	# the worn emblem (collections.gd: owner Jan 2, Destiny's emblems), the chevron by default
	draw_emblem(self, _emblem, Rect2(x + 4, y + 6, 44, 54))
	_text("Operator Lv. %d" % _level, Vector2(x + 54, y + 18), 15, Color.WHITE)
	# hull and shield with their numbers
	var bw := 236.0
	draw_rect(Rect2(x + 54, y + 24, bw, 11), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x + 54, y + 24, bw * clampf(hull, 0.0, 1.0), 11), GREEN if hull > 0.35 else Color(0.95, 0.35, 0.3))
	_text("%d / %d" % [roundi(hull * hull_max), roundi(hull_max)], Vector2(x + 54, y + 34), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, bw - 4)
	if shield >= 0.0:
		draw_rect(Rect2(x + 54, y + 38, bw, 8), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(x + 54, y + 38, bw * clampf(shield, 0.0, 1.0), 8), BLUE)
	# Nex (gold coin) and shards (violet crystal)
	draw_circle(Vector2(x + 62, y + 57), 6.0, GOLD)
	_text(_thousands(_nex), Vector2(x + 74, y + 63), 14, Color.WHITE)
	var sx := x + 190.0
	draw_colored_polygon(PackedVector2Array([Vector2(sx, y + 49), Vector2(sx + 6, y + 57), Vector2(sx, y + 65), Vector2(sx - 6, y + 57)]), Color(0.7, 0.4, 1.0))
	_text(_thousands(_shards), Vector2(sx + 12, y + 63), 14, Color.WHITE)

## the upright phone's operator plate, under the weapon card: level, hull and shield, Nex and shards in 200 x 56
func _operator_compact(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	draw_rect(r, PLATE)
	draw_line(r.position, Vector2(r.end.x, y), EDGE, 1.5)
	_text("Lv %d" % _level, Vector2(x + 8, y + 17), 13, Color.WHITE)
	var bx := x + 50.0
	var bw := r.size.x - 58.0
	draw_rect(Rect2(bx, y + 7, bw, 9), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bx, y + 7, bw * clampf(hull, 0.0, 1.0), 9), GREEN if hull > 0.35 else Color(0.95, 0.35, 0.3))
	if shield >= 0.0:
		draw_rect(Rect2(bx, y + 19, bw, 6), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bx, y + 19, bw * clampf(shield, 0.0, 1.0), 6), BLUE)
	_text("%d / %d" % [roundi(hull * hull_max), roundi(hull_max)], Vector2(bx, y + 37), 11, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, bw)
	draw_circle(Vector2(x + 14, y + 45), 5.0, GOLD)
	_text(_thousands(_nex), Vector2(x + 24, y + 50), 12, Color.WHITE)
	var sx := x + 120.0
	draw_colored_polygon(PackedVector2Array([Vector2(sx, y + 39), Vector2(sx + 5, y + 45), Vector2(sx, y + 51), Vector2(sx - 5, y + 45)]), Color(0.7, 0.4, 1.0))
	_text(_thousands(_shards), Vector2(sx + 10, y + 50), 12, Color.WHITE)

static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

## one ability tile in the boards' style: a dark rounded plate, a glowing rim and glyph in the ability's colour, the
## cooldown as a dark sweep closing clockwise, the key in a chip under it. Shared with the phone's ability buttons.
static func tile(ci: CanvasItem, r: Rect2, a: Dictionary, idx: int, key: String, font: Font) -> void:
	var col: Color = a.get("color", Color(0.6, 0.4, 1.0))
	var ready := clampf(float(a.get("ready", 0.0)), 0.0, 1.0)
	var c := r.get_center()
	var rad := r.size.x * 0.5
	var lit := ready >= 1.0
	ci.draw_rect(r, Color(0.03, 0.025, 0.06, 0.82))
	# the glyph: a burst for the first, a crest for the second, a vortex ring for the super; the kit row has its own
	var gc := col.lerp(Color.WHITE, 0.35) if lit else Color(col.r, col.g, col.b, 0.45)
	var glyph := String(a.get("glyph", ""))
	if glyph == "grenade":
		ci.draw_circle(c + Vector2(0, rad * 0.1), rad * 0.36, gc, false, 3.0, true)
		ci.draw_rect(Rect2(c + Vector2(-rad * 0.12, -rad * 0.46), Vector2(rad * 0.24, rad * 0.16)), gc)
		ci.draw_arc(c + Vector2(rad * 0.2, -rad * 0.42), rad * 0.12, PI, TAU * 0.95, 10, gc, 2.0, true)
	elif glyph == "dodge":
		for k in 2:
			var o := Vector2(-rad * 0.25 + k * rad * 0.32, 0)
			ci.draw_polyline(PackedVector2Array([c + o + Vector2(-rad * 0.12, -rad * 0.34), c + o + Vector2(rad * 0.18, 0), c + o + Vector2(-rad * 0.12, rad * 0.34)]), gc, 3.0, true)
	elif glyph == "jump":
		ci.draw_polyline(PackedVector2Array([c + Vector2(-rad * 0.34, rad * 0.05), c + Vector2(0, -rad * 0.34), c + Vector2(rad * 0.34, rad * 0.05)]), gc, 3.0, true)
		ci.draw_line(c + Vector2(0, -rad * 0.3), c + Vector2(0, rad * 0.42), gc, 3.0, true)
	elif bool(a.get("super", false)) or idx == 2:
		for k in 3:
			ci.draw_arc(c, rad * (0.28 + k * 0.16), k * 1.3, k * 1.3 + 4.4, 24, gc, 3.0 - k * 0.6, true)
		ci.draw_circle(c, rad * 0.12, gc)
	elif idx == 0:
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0)
			ci.draw_line(c + d * rad * 0.18, c + d * rad * (0.72 if k % 2 == 0 else 0.48), gc, 3.0, true)
		ci.draw_circle(c, rad * 0.16, gc)
	else:
		var pts := PackedVector2Array()
		for k in 6:
			pts.append(c + Vector2.from_angle(k * TAU / 6.0 - PI / 2) * rad * 0.62)
		pts.append(pts[0])
		ci.draw_polyline(pts, gc, 3.0, true)
		ci.draw_line(c + Vector2(0, -rad * 0.35), c + Vector2(-rad * 0.18, rad * 0.05), gc, 3.0, true)
		ci.draw_line(c + Vector2(-rad * 0.18, rad * 0.05), c + Vector2(rad * 0.12, rad * 0.05), gc, 3.0, true)
		ci.draw_line(c + Vector2(rad * 0.12, rad * 0.05), c + Vector2(-rad * 0.05, rad * 0.4), gc, 3.0, true)
	# cooldown sweep (what is still charging stays dark)
	if not lit:
		var pts2 := PackedVector2Array([c])
		var start := -PI / 2 + TAU * ready
		var n := 24
		for k in n + 1:
			pts2.append(c + Vector2.from_angle(start + (TAU * (1.0 - ready)) * k / n) * rad * 1.42)
		var clip := PackedVector2Array()
		for p in pts2:
			clip.append(Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y)))
		ci.draw_colored_polygon(clip, Color(0, 0, 0, 0.55))
	# rim: glowing when ready
	var rim := col if lit else Color(col.r, col.g, col.b, 0.5)
	ci.draw_rect(r, rim, false, 2.0)
	if lit:
		ci.draw_rect(r.grow(2.0), Color(col.r, col.g, col.b, 0.35), false, 2.0)
	if key != "" and font:
		var kr := Rect2(c.x - 10, r.end.y - 9, 20, 16)
		ci.draw_rect(kr, Color(0.9, 0.9, 0.95))
		ci.draw_string(font, Vector2(kr.position.x, kr.end.y - 3), key, HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Color(0.05, 0.05, 0.08))
	if not lit and font and glyph == "":
		ci.draw_string(font, Vector2(r.position.x, c.y + 6), "%d%%" % int(ready * 100.0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1, 0.9))
	# charges (grenades, dodges): a count in the corner
	if font and int(a.get("count", -1)) >= 0:
		ci.draw_string(font, r.position + Vector2(r.size.x - 14, 15), str(int(a.count)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.95))

## an emblem (collections.gd EMBLEMS) in `r` on any CanvasItem: its ground, an edge in its colour and its glyph
static func draw_emblem(ci: CanvasItem, em: Dictionary, r: Rect2) -> void:
	var bg: Color = em.get("bg", Color(0.12, 0.14, 0.2))
	var fg: Color = em.get("fg", Color(0.92, 0.92, 1.0))
	ci.draw_rect(r, bg)
	ci.draw_rect(r, Color(fg.r, fg.g, fg.b, 0.55), false, 1.5)
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.34
	var w := maxf(2.0, s * 0.18)
	match String(em.get("glyph", "chevron")):
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.4), c + Vector2(-s * 0.5, s * 0.05),
				c + Vector2(0, -s * 0.8), c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, -s * 0.4), c + Vector2(s, s * 0.6)]), fg)
		"wave":
			for k in 2:
				var pts := PackedVector2Array()
				for i in 9:
					var t := i / 8.0
					pts.append(c + Vector2(-s + t * 2.0 * s, sin(t * TAU) * s * 0.3 + (k - 0.5) * s * 0.8))
				ci.draw_polyline(pts, fg, w, true)
		"eye":
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI * i / 16.0
				pts.append(c + Vector2(-cos(a) * s, -sin(a) * s * 0.55))
			for i in 17:
				var a := PI * i / 16.0
				pts.append(c + Vector2(cos(a) * s, sin(a) * s * 0.55))
			ci.draw_polyline(pts, fg, w, true)
			ci.draw_circle(c, s * 0.28, fg)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.8, 0),
				c + Vector2(0, s), c + Vector2(-s * 0.8, 0)]), fg)
			ci.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.6), bg, w)
		"sun":
			ci.draw_circle(c, s * 0.42, fg)
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.6, c + Vector2(cos(a), sin(a)) * s, fg, w)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.55, s * 0.1), c + Vector2(-s * 0.05, s * 0.1),
				c + Vector2(-s * 0.25, s), c + Vector2(s * 0.55, -s * 0.15), c + Vector2(s * 0.05, -s * 0.15)]), fg)
		"leaf":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.6, -s * 0.2), c + Vector2(s * 0.3, s * 0.6),
				c + Vector2(0, s), c + Vector2(-s * 0.3, s * 0.6), c + Vector2(-s * 0.6, -s * 0.2)]), fg)
			ci.draw_line(c + Vector2(0, -s * 0.7), c + Vector2(0, s), bg, w * 0.7)
		"bar":
			for k in 3:
				ci.draw_rect(Rect2(c + Vector2(-s, -s * 0.7 + k * s * 0.55), Vector2(2.0 * s, s * 0.3)), fg)
		"star", "compass":
			var pts := PackedVector2Array()
			var n := 5 if String(em.glyph) == "star" else 4
			for i in n * 2:
				var a := -PI / 2.0 + PI * i / n
				pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.42))
			ci.draw_colored_polygon(pts, fg)
		"spear":
			ci.draw_line(c + Vector2(0, s), c + Vector2(0, -s * 0.3), fg, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.35, -s * 0.25), c + Vector2(-s * 0.35, -s * 0.25)]), fg)
		"gem":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.7, -s * 0.2), c + Vector2(0, s),
				c + Vector2(-s * 0.7, -s * 0.2)]), fg)
			ci.draw_line(c + Vector2(-s * 0.7, -s * 0.2), c + Vector2(s * 0.7, -s * 0.2), bg, w * 0.6)
		_:
			for k in 2:
				var o := k * s * 0.55
				ci.draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.75 + o), c + Vector2(0, s * 0.1 + o), c + Vector2(s, -s * 0.75 + o)]), fg, w, true)
