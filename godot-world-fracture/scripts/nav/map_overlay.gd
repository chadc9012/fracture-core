extends CanvasLayer
## The map over any view, GTA's pause map (owner, Dec 1: "make it work like destiny and GTA" — "Yes, everywhere"):
## region_map.gd for the land you are in, opened from M on a keyboard (touch_controls.gd), a tap on the GPS dial
## (gps.gd), ☰ MAP in the street and ◈ MAP on a land. Offline it stops the game while it is open, as GTA's does; online
## the world goes on (pause_menu.gd's rule). Inside a view there's no LAUNCH or 3D (region_map `in_game`): set the
## waypoint, look round, go back — the GPS dial's route and the nav marker take you there.
##   MapOverlay.open(get_tree(), "veridan")

signal closed

const PauseMenu := preload("res://scripts/front/pause_menu.gd")
const Waypoint := preload("res://scripts/nav/waypoint.gd")
var map: Control
var _froze := false
var closing := false

## the map for where a view is: its map id, its region's, its world, the street's style, else where you last stood
static func map_for(host: Node) -> String:
	if host == null:
		return "nexus"
	for key in ["map_id", "world", "region_id"]:
		var v: Variant = host.get(key)
		if v is String and String(v) != "" and _has(host, String(v)):
			return String(v)
	var r: Variant = host.get("region")
	if r is Object and is_instance_valid(r) and (r as Object).get("map_id") is String and String(r.map_id) != "":
		return String(r.map_id)
	var st: Variant = host.get("style")
	if st is String:
		var by_style := { "nexus": "nexus", "neon": "neon-city", "coast": "azure-isles" }
		if by_style.has(String(st)):
			return String(by_style[String(st)])
	var here := Waypoint.get_here()
	return String(here.get("map", "nexus")) if String(here.get("map", "")) != "" else "nexus"

static func _has(host: Node, id: String) -> bool:
	var d := host.get_tree().root.get_node_or_null("Data") if host.is_inside_tree() else null
	return d != null and not (d.map(id) as Dictionary).is_empty()

static func open(tree: SceneTree, map_id: String) -> Node:
	var existing := tree.root.get_node_or_null("MapOverlay")
	if existing:
		return existing
	var o = load("res://scripts/nav/map_overlay.gd").new()
	o.name = "MapOverlay"
	o.set_meta("map_id", map_id)
	tree.root.add_child(o)
	return o

func _ready() -> void:
	layer = 85
	process_mode = Node.PROCESS_MODE_ALWAYS
	map = load("res://scripts/region_map.gd").new()
	map.in_game = true
	map.process_mode = Node.PROCESS_MODE_ALWAYS
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(map)
	map.show_map(String(get_meta("map_id", "nexus")))
	map.closed.connect(close)
	if not PauseMenu.is_online(get_tree()) and not get_tree().paused:
		get_tree().paused = true
		_froze = true

func close() -> void:
	if closing:
		return
	closing = true
	if _froze and is_inside_tree():
		get_tree().paused = false
	_froze = false
	closed.emit()
	queue_free()
