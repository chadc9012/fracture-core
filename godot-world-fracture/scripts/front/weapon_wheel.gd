extends Control
## GTA's weapon wheel (owner, Nov 29: "Should work more like destiny and GTA"): hold SWAP (Q on a keyboard, Y on a pad)
## and the carried weapons fan out round the screen's middle while the world slows; drag (the mouse, the right stick)
## toward one and let go to draw it. A quick tap of SWAP still steps to the next weapon. touch_controls.gd owns it; the
## weapons are the player's gunplay (group "gunplay", the one whose `player` holds the camera).

const SLOW := 0.25
const R_IN := 70.0
const R_OUT := 190.0

var gunplay: Node
var labels: Array = []
var pick := -1
var _aim := Vector2.ZERO
var _slowed := false

## the gunplay of the body the controls drive (nil when there is none, or fewer than two guns)
static func find_gunplay(tree: SceneTree) -> Node:
	for g in tree.get_nodes_in_group("gunplay"):
		var p: Variant = g.get("player")
		if is_instance_valid(g) and p is Node and (p as Node).is_in_group("operator_body") and g.get("guns") is Array and (g.get("guns") as Array).size() > 1:
			return g
	return null

func open_on(g: Node) -> void:
	gunplay = g
	labels.clear()
	for gun in g.get("guns"):
		labels.append("%s\n%s" % [String(gun.label) if String(gun.label) != "" else String(gun.frame), String(gun.frame)])
	pick = int(g.get("current"))
	_aim = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	var online: bool = load("res://scripts/front/pause_menu.gd").is_online(get_tree())
	if not online:
		Engine.time_scale = SLOW
		_slowed = true
	queue_redraw()

## a drag / stick push in screen pixels (accumulated; past R_IN the slice under it is picked)
func aim(delta: Vector2) -> void:
	_aim = (_aim + delta).limit_length(R_OUT)
	if _aim.length() > 28.0 and not labels.is_empty():
		var n := labels.size()
		var a := fposmod(atan2(_aim.x, -_aim.y), TAU)     # 0 at the top, clockwise
		pick = int(floor((a + PI / n) / (TAU / n))) % n
	queue_redraw()

## aim straight at a direction (a stick held over)
func aim_dir(dir: Vector2) -> void:
	if dir.length() > 0.5:
		_aim = Vector2.ZERO
		aim(dir.normalized() * 100.0)

func close_wheel(take := true) -> void:
	if _slowed:
		Engine.time_scale = 1.0
		_slowed = false
	if take and gunplay and is_instance_valid(gunplay) and pick >= 0 and pick != int(gunplay.get("current")) and gunplay.has_method("select_weapon"):
		gunplay.select_weapon(pick)
	visible = false
	gunplay = null

func _exit_tree() -> void:
	if _slowed:
		Engine.time_scale = 1.0

func _draw() -> void:
	if labels.is_empty():
		return
	var c := size * 0.5
	var n := labels.size()
	draw_circle(c, R_OUT + 16.0, Color(0.0, 0.02, 0.05, 0.55))
	var font := get_theme_default_font()
	for i in n:
		var a0 := -PI / 2.0 + (i - 0.5) * TAU / n
		var a1 := a0 + TAU / n
		var pts := PackedVector2Array()
		for k in 13:
			var a := lerpf(a0, a1, k / 12.0)
			pts.append(c + Vector2(cos(a), sin(a)) * R_OUT)
		for k in 13:
			var a := lerpf(a1, a0, k / 12.0)
			pts.append(c + Vector2(cos(a), sin(a)) * R_IN)
		var on := i == pick
		draw_colored_polygon(pts, Color(0.25, 0.7, 1.0, 0.55) if on else Color(0.12, 0.16, 0.22, 0.75))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.6, 0.85, 1.0, 0.8 if on else 0.3), 2.0)
		var mid := (a0 + a1) * 0.5
		var at := c + Vector2(cos(mid), sin(mid)) * (R_IN + R_OUT) * 0.5
		var lines: PackedStringArray = String(labels[i]).split("\n")
		for li in lines.size():
			var fs := 15 if li == 0 else 12
			var w := font.get_string_size(lines[li], HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_string(font, at + Vector2(-w * 0.5, -4 + li * 18), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(1, 1, 1, 1.0 if on else 0.75))
	draw_circle(c, R_IN - 6.0, Color(0.02, 0.04, 0.08, 0.85))
	if pick >= 0:
		var t := String(labels[pick]).split("\n")[0]
		var w2 := font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 13).x
		draw_string(font, c + Vector2(-minf(w2, 120.0) * 0.5, 5), t, HORIZONTAL_ALIGNMENT_LEFT, 120, 13, Color(0.7, 0.95, 1.0))
