extends Control
## Destiny's nav markers (owner, Dec 1: "Work on GPS Navigation system for map like destiny"): every objective, event and
## the map's waypoint as a diamond on the screen over where it stands, its name above and how far under it. When it is
## off the screen — or behind you — it is pinned to the screen's edge with a chevron pointing the way, so you can always
## turn toward it. Up close it fades (you are there); the waypoint goes when you reach it (waypoint_beacon.gd).
##
## What is marked: any Node3D in the group GROUP. The mission layer's pillars (ops_layer.gd `_pillar`: objectives,
## capture zones, the uplink, a public event's beacon, a strike's positions) join it on their own; the waypoint beam
## (waypoint_beacon.gd) joins as kind "waypoint". Metas on the node:
##   nav_label  the name ("PUBLIC EVENT", "B", "UPLINK" …)   nav_color  its colour   nav_kind  "waypoint" | "event" | "objective"
##   nav_y      metres above the node's origin to mark (default 2)
## A host puts one on its HUD: NavMarkers.attach(host, region). One Control drawing all of them (no node per marker).

const GROUP := "nav_marker"
const MAX_SHOWN := 6           # the waypoint and events always; the nearest objectives to fill the rest
const NEAR := 10.0             # closer than this a marker fades out
const KIND_ORDER := { "waypoint": 0, "event": 1, "dungeon": 1, "objective": 2 }

var region: Node               # region_3d.gd (its camera); null → the viewport's camera
var _font: Font
## what was drawn last frame (for tests): [{label, kind, dist, at: Vector2, pinned}]
var shown: Array = []

## `below`: the HUD layer the markers go under (the view's touch_controls: its buttons stay on top)
static func attach(host: Control, reg: Node, below: Node = null) -> Control:
	var n = load("res://scripts/nav/nav_markers.gd").new()
	n.region = reg
	host.add_child(n)
	if below and below.get_parent() == host:
		host.move_child(n, below.get_index())
	return n

## marks a node for the nav markers (the mission layer's pillars, the waypoint beam, a host's own targets)
static func mark(n: Node, label: String, color: Color, kind := "objective", y := 2.0) -> void:
	n.add_to_group(GROUP)
	n.set_meta("nav_label", label)
	n.set_meta("nav_color", color)
	n.set_meta("nav_kind", kind)
	n.set_meta("nav_y", y)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _cam() -> Camera3D:
	if region and is_instance_valid(region) and region.has_method("camera") and region.camera():
		return region.camera()
	return get_viewport().get_camera_3d()

func _process(_dt: float) -> void:
	queue_redraw()

## the screen box markers live in: clear of the HUD's top rows and the fight buttons at the bottom
func _safe() -> Rect2:
	var s := size
	var narrow := s.x < 760.0
	var top := 360.0 if narrow else 130.0     # upright: under the quest column and the mission lines
	var bottom := 470.0 if narrow else 150.0
	return Rect2(Vector2(28, top), Vector2(s.x - 56, maxf(80.0, s.y - top - bottom)))

func _draw() -> void:
	shown.clear()
	var cam := _cam()
	if cam == null or not is_visible_in_tree():
		return
	var list: Array = []
	for n in get_tree().get_nodes_in_group(GROUP):
		var n3 := n as Node3D
		if n3 == null or not n3.is_inside_tree() or not n3.is_visible_in_tree():
			continue
		var p := n3.global_position + Vector3(0, float(n3.get_meta("nav_y", 2.0)), 0)
		list.append({ "node": n3, "p": p, "d": cam.global_position.distance_to(p), "kind": String(n3.get_meta("nav_kind", "objective")) })
	list.sort_custom(func(a, b):
		var ka: int = KIND_ORDER.get(a.kind, 3)
		var kb: int = KIND_ORDER.get(b.kind, 3)
		return ka < kb if ka != kb else float(a.d) < float(b.d))
	var safe := _safe()
	var centre := safe.get_center()
	for e in list.slice(0, MAX_SHOWN):
		var n3: Node3D = e.node
		var p: Vector3 = e.p
		var col: Color = n3.get_meta("nav_color", Color(1.0, 0.85, 0.35))
		var label := String(n3.get_meta("nav_label", ""))
		var dist := float(e.d)
		var behind := cam.is_position_behind(p)
		var sp := cam.unproject_position(p)
		var pinned := behind or not safe.has_point(sp)
		if pinned:
			var dir := sp - centre
			if behind:
				# behind you: by its bearing in the camera's frame (right is right, behind is down), so it sits on the
				# bottom edge, leaning to the side to turn to (a mirrored projection would put it at the top)
				var lp := cam.global_transform.affine_inverse() * p
				dir = Vector2(lp.x, maxf(lp.z, absf(lp.x) * 0.25))
			if dir.length() < 0.001:
				dir = Vector2(0, 1)
			sp = centre + _to_edge(dir, safe)
		var a := 1.0
		if not pinned and dist < NEAR:
			a = clampf((dist - 3.0) / (NEAR - 3.0), 0.15, 1.0)
		_marker(sp, col, label, dist, String(e.kind), pinned, (sp - centre).normalized(), a)
		shown.append({ "label": label, "kind": String(e.kind), "dist": dist, "at": sp, "pinned": pinned })

## from the safe box's centre along dir to its edge
static func _to_edge(dir: Vector2, r: Rect2) -> Vector2:
	var h := r.size * 0.5
	var kx := h.x / absf(dir.x) if absf(dir.x) > 0.001 else INF
	var ky := h.y / absf(dir.y) if absf(dir.y) > 0.001 else INF
	return dir * minf(kx, ky)

func _marker(sp: Vector2, col: Color, label: String, dist: float, kind: String, pinned: bool, out: Vector2, a: float) -> void:
	var c := Color(col.r, col.g, col.b, a)
	var ink := Color(0, 0, 0, 0.75 * a)
	var big := 11.0 if kind == "waypoint" else (10.0 if kind == "event" else 8.0)
	var dia := PackedVector2Array([sp + Vector2(0, -big), sp + Vector2(big * 0.8, 0), sp + Vector2(0, big), sp + Vector2(-big * 0.8, 0)])
	var ring := dia.duplicate()
	ring.append(dia[0])
	draw_polyline(ring, ink, 4.0, true)
	if kind == "dungeon":
		# a found dungeon's way in (dungeon_entrances.gd): a dark gateway — two piers and a lintel over a glowing seal
		var g := big * 1.25
		var gate := PackedVector2Array([sp + Vector2(-g, g), sp + Vector2(-g, -g * 0.7), sp + Vector2(g, -g * 0.7), sp + Vector2(g, g)])
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-g - 2, g + 2), sp + Vector2(-g - 2, -g * 0.7 - 2), sp + Vector2(g + 2, -g * 0.7 - 2), sp + Vector2(g + 2, g + 2)]), ink)
		draw_colored_polygon(gate, Color(0.08, 0.06, 0.12, 0.9 * a))
		draw_rect(Rect2(sp + Vector2(-g - 1.0, -g - 1.0), Vector2(g * 2.0 + 2.0, 3.5)), c)              # the lintel
		draw_rect(Rect2(sp + Vector2(-g, -g * 0.7), Vector2(2.5, g * 1.7)), c)                          # the piers
		draw_rect(Rect2(sp + Vector2(g - 2.5, -g * 0.7), Vector2(2.5, g * 1.7)), c)
		draw_arc(sp + Vector2(0, g * 0.15), g * 0.45, 0.0, TAU, 20, Color(1, 1, 1, 0.9 * a), 1.5, true)   # the seal
		draw_circle(sp + Vector2(0, g * 0.15), g * 0.18, c)
	elif kind == "objective":
		draw_polyline(ring, c, 2.0, true)          # objectives: a hollow diamond, events and the waypoint filled
		draw_circle(sp, 2.0, c)
	else:
		draw_colored_polygon(dia, c)
		draw_polyline(ring, Color(1, 1, 1, 0.9 * a), 1.5, true)
	if pinned:
		# a chevron outside the diamond, pointing the way
		var f := out
		var s := Vector2(-f.y, f.x)
		var tip := sp + f * (big + 10.0)
		draw_polyline(PackedVector2Array([tip - f * 6.0 + s * 6.0, tip, tip - f * 6.0 - s * 6.0]), ink, 4.0, true)
		draw_polyline(PackedVector2Array([tip - f * 6.0 + s * 6.0, tip, tip - f * 6.0 - s * 6.0]), c, 2.0, true)
	var dtxt := ("%.1f km" % (dist / 1000.0)) if dist >= 1000.0 else ("%d m" % int(dist))
	var lines: Array = []
	if label != "":
		lines.append([label.to_upper(), 13 if label.length() == 1 else 12, c])     # a capture zone's letter a little bigger
	# where the words go: above / below the diamond, pulled inside when it sits on the edge
	var lw := 0.0
	for l in lines:
		lw = maxf(lw, _font.get_string_size(String(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l[1])).x)
	var dw := _font.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var x := clampf(sp.x, 8.0 + maxf(lw, dw) * 0.5, size.x - 8.0 - maxf(lw, dw) * 0.5)
	var y_top := sp.y - big - 6.0
	var y_bot := sp.y + big + 15.0
	if pinned and out.y < -0.6:
		y_top = sp.y + big + 30.0       # pinned at the top: the name under, the distance under that
		y_bot = y_top + 15.0
	for l in lines:
		_text(String(l[0]), Vector2(x, y_top), int(l[1]), l[2], a)
	_text(dtxt, Vector2(x, y_bot), 12, Color(1, 1, 1, 0.92 * a), a)

func _text(t: String, centre_base: Vector2, sz: int, c: Color, a: float) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var at := Vector2(centre_base.x - w * 0.5, centre_base.y)
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.8 * a))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
