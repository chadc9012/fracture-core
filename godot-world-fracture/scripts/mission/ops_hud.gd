extends Control
## The mission layer's Destiny read (ops_layer.gd owns it; owner, Nov 29: "make this more like destiny"): the bars over
## the enemies by rank (minors a thin red bar once hurt, majors a yellow bar under their name with their elemental shield
## over it, champions an orange one with the champion's kind), the damage numbers off every hit (white, yellow for a
## precision hit, the shield's colour on a shield), the boss's bar across the bottom with its phase notches and IMMUNE
## while warded, and the banners — the mission's name as it opens, MISSION COMPLETE as it ends, ENCOUNTER COMPLETE.
## One Control draws all of it (_draw), so a crowded fight is one canvas item, not a node per enemy.
const Ops := preload("res://scripts/mission/ops.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")

var layer: Control           # ops_layer.gd
var numbers: Array = []      # { at: Vector3, text, color, t, big }
var _banner: Control
var _banner_t := 0.0
var _font: Font

const MINOR_C := Color(0.92, 0.22, 0.18)
const MAJOR_C := Color(0.98, 0.82, 0.25)
const CHAMP_C := Color(1.0, 0.55, 0.15)
const BOSS_C := Color(1.0, 0.5, 0.2)
const SHIELD_C := { "VOLT": Color(0.4, 0.8, 1.0), "THERMAL": Color(1.0, 0.55, 0.15), "NULL": Color(0.72, 0.4, 1.0) }

func setup(l: Control) -> void:
	layer = l
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func number(at: Vector3, amount: float, head: bool, shield_el := "") -> void:
	if numbers.size() > 40:
		numbers.pop_front()
	var c := Color(1, 1, 1)
	if shield_el != "":
		c = SHIELD_C.get(shield_el, Color(0.6, 0.85, 1.0))
	elif head:
		c = Color(1.0, 0.85, 0.2)
	numbers.append({ "at": at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), "text": str(int(round(amount))), "color": c, "t": 0.0, "big": head })

## the big centred banner: a mission opening (title, a line under it), MISSION COMPLETE, ENCOUNTER COMPLETE
func banner(title: String, sub: String, color := Color(1, 1, 1), secs := 4.0) -> void:
	if _banner:
		_banner.queue_free()
	_banner = VBoxContainer.new()
	var vw := get_viewport_rect().size
	_banner.position = Vector2(0, maxf(270.0, vw.y * 0.3))     # under the minimap and the HUD's top rows
	if vw.x < 760.0:
		_banner.position.y = vw.y * 0.42     # upright: under the quest column and the contract card's top, over the crosshair
	_banner.size = Vector2(vw.x, 120)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule := ColorRect.new()
	rule.color = Color(color.r, color.g, color.b, 0.7)
	rule.custom_minimum_size = Vector2(minf(vw.x * 0.5, 420.0), 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_banner.add_child(rule)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", color)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	t.add_theme_constant_override("outline_size", 6)
	_banner.add_child(t)
	var s := Label.new()
	s.text = sub
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_font_size_override("font_size", 14)
	s.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	s.add_theme_constant_override("outline_size", 4)
	_banner.add_child(s)
	var rule2 := rule.duplicate()
	_banner.add_child(rule2)
	add_child(_banner)
	_banner_t = secs

func banner_text() -> String:
	if _banner == null:
		return ""
	return " ".join(_banner.find_children("*", "Label", true, false).map(func(l): return (l as Label).text))

func step(dt: float) -> void:
	dt = minf(dt, 0.05)     # the frame after a land loads can be seconds long: a banner must not vanish in it
	visible = not layer._scene_on() if layer and layer.host else true
	for n in numbers:
		n.t = float(n.t) + dt
	numbers = numbers.filter(func(n): return float(n.t) < 0.9)
	if _banner:
		_banner_t -= dt
		_banner.modulate.a = clampf(_banner_t / 0.8, 0.0, 1.0)
		if _banner_t <= 0.0:
			_banner.queue_free()
			_banner = null
	queue_redraw()

func _cam() -> Camera3D:
	var h: Node = layer.host if layer else null
	if h == null or h.get("region") == null or not is_instance_valid(h.region):
		return null
	return h.region.camera()

func _draw() -> void:
	var cam := _cam()
	if cam == null or layer == null:
		return
	var h: Node = layer.host
	var en: Node3D = h.get("enemies")
	if en:
		for e in en.enemies:
			if e.team != 0 or e.state == Enemies.State.DOWN or not e.target.alive() or e.mover == null or not is_instance_valid(e.mover):
				continue
			var champ: bool = e.target.has_meta("champion")
			var tier := Ops.tier(String(e.type), champ)
			var hurt: bool = e.target.hp < e.target.max_hp - 0.5 or e.target.shield < e.target.shield_max - 0.5
			if tier == "minor" and not hurt:
				continue
			var top: Vector3 = e.mover.position + Vector3(0, e.target.box.size.y + 0.45, 0)
			if cam.is_position_behind(top) or cam.global_position.distance_to(top) > 70.0:
				continue
			var p := cam.unproject_position(top)
			var w := 46.0 if tier == "minor" else 78.0
			var col := MINOR_C if tier == "minor" else (CHAMP_C if tier == "champion" else MAJOR_C)
			var r := Rect2(p - Vector2(w * 0.5, 0), Vector2(w, 5))
			draw_rect(r.grow(1.0), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(r.position, Vector2(w * clampf(e.target.hp / e.target.max_hp, 0, 1), 5)), col)
			if e.target.shield_max > 0.0 and e.target.shield > 0.0:
				var sc: Color = SHIELD_C.get(String(e.target.get_meta("shield_el", "")), Color(0.6, 0.85, 1.0))
				draw_rect(Rect2(r.position - Vector2(0, 4), Vector2(w * clampf(e.target.shield / e.target.shield_max, 0, 1), 3)), sc)
			if tier != "minor":
				var name := String(e.def.get("name", e.type)).to_upper()
				if champ:
					name = String(Ops.CHAMPIONS[String(e.target.get_meta("champion"))].name)
				draw_string(_font, p + Vector2(-w * 0.5, -8), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	for n in numbers:
		var at: Vector3 = n.at + Vector3(0, 2.2 + float(n.t) * 1.4, 0)
		if cam.is_position_behind(at):
			continue
		var q := cam.unproject_position(at) + Vector2(30, -24)     # off to the side of the bar and the name
		var c: Color = n.color
		c.a = clampf(1.0 - (float(n.t) - 0.5) / 0.4, 0.0, 1.0)
		draw_string_outline(_font, q, String(n.text), HORIZONTAL_ALIGNMENT_CENTER, -1, 20 if n.big else 15, 4, Color(0, 0, 0, c.a * 0.8))
		draw_string(_font, q, String(n.text), HORIZONTAL_ALIGNMENT_CENTER, -1, 20 if n.big else 15, c)
	_boss_bar()

## the boss across the bottom: its name, the bar, the 66 % / 30 % phase notches, IMMUNE while the ward is up
func _boss_bar() -> void:
	var b: Node3D = layer._the_boss()
	if b == null or b.get("rules") == null or b.rules.dead:
		return
	var vw := get_viewport_rect().size
	var w := minf(vw.x - 60.0, 560.0)
	var x := (vw.x - w) * 0.5
	var y := vw.y - 150.0
	var name := String(b.rules.def.name).to_upper()
	draw_string_outline(_font, Vector2(x, y - 8), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.8))
	draw_string(_font, Vector2(x, y - 8), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
	var frac := clampf(float(b.rules.hull) / maxf(float(b.rules.hull_max), 1.0), 0.0, 1.0)
	draw_rect(Rect2(x - 1, y - 1, w + 2, 10), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(x, y, w * frac, 8), BOSS_C if not bool(b.rules.warded) else BOSS_C.lerp(Color(0.6, 0.6, 0.65), 0.6))
	for notch in [0.66, 0.3]:
		draw_rect(Rect2(x + w * notch - 1, y - 2, 2, 12), Color(1, 1, 1, 0.8))
	if bool(b.rules.warded):
		var s := "IMMUNE"
		draw_string_outline(_font, Vector2(x + w - 60, y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(_font, Vector2(x + w - 60, y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.85, 0.3))
