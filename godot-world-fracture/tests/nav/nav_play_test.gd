extends Node
## Destiny's navigation (owner, Dec 1: "Work on GPS Navigation system for map like destiny"), headless on a Verdant
## Forest patrol: the map's director layer (region_map.gd activities: landing zones, patrol, the land's strike, the story,
## the live event), the nav markers on the screen (nav_markers.gd: the waypoint ahead on the screen, pinned to the edge
## when it is behind you, a public event marked by name), the GPS dial's road route to the waypoint, the map opened over
## the view (no LAUNCH there) setting a waypoint, and reaching the waypoint clearing it.
##   godot --headless --path godot-world-fracture res://tests/nav/nav_play.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const Waypoint := preload("res://scripts/nav/waypoint.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
var v: Control
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _nav() -> Control:
	for c in v.get_children():
		if c.get_script() == NavMarkers:
			return c
	return null

func _gps() -> Control:
	for c in v.get_children():
		if c.get_script() == preload("res://scripts/nav/gps.gd"):
			return c
	return null

const SafeZones := preload("res://scripts/world/safe_zones.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

func _ready() -> void:
	# a found safe zone in the Verdant Forest (safe_zones.gd): its map's landing zones are then FAST TRAVEL to them
	var saved := Gear.profile_load()
	var pz := saved.duplicate(true)
	pz[SafeZones.KEY] = SafeZones.zones("veridan").slice(0, 2).map(func(z): return "veridan:" + String(z.id))     # two: the legend steps between them
	Gear.profile_save(pz)
	Waypoint.clear_waypoint()
	Waypoint.clear_event()
	# 1 · the map's director layer
	var acts := RegionMap.activities("veridan", Data.map("veridan"))
	var kinds := acts.map(func(a): return String(a.act))
	ok(kinds.has("landing") and kinds.has("patrol") and kinds.has("strike") and kinds.has("story"), "the Verdant Forest's map: landing zones, patrol, a strike, the story (%s)" % str(kinds))
	ok(acts.any(func(a): return a.act == "strike" and a.arg == "spire-hive" and int(a.power) > 0), "THE SPIRE HIVE on it, with its recommended power")
	ok(acts.any(func(a): return a.act == "landing" and String(a.arg).begins_with("veridan|") and String(a.arg).length() > 8), "a landing zone travels to its place")
	var again := RegionMap.activities("veridan", Data.map("veridan"))
	ok(str(again.map(func(a): return [a.x, a.z])) == str(acts.map(func(a): return [a.x, a.z])), "each activity sits in the same place every time")
	ok(not RegionMap.activities("nexus", Data.map("nexus")).any(func(a): return a.act == "strike"), "no strike on a land that has none")
	# 2 · on the land: the nav markers and the GPS route
	v = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "veridan"
	v.patrol_mode = true
	add_child(v)
	await _frames(10)
	v.patrol.t = 999.0        # no event yet
	var nav := _nav()
	ok(nav != null, "the view carries the nav markers")
	ok(nav != null and nav.get_index() < v.controls.get_index(), "under the HUD's buttons")
	await _frames(3)
	var o: Vector2 = v.region.map_point(v.operator.position.x, v.operator.position.z)
	var f3: Vector3 = -v.region.camera().global_transform.basis.z
	var fwd := Vector2(f3.x, f3.z).normalized()       # where the camera looks
	var ahead := o + fwd * 60.0
	Waypoint.set_waypoint("veridan", ahead.x, ahead.y, "Ridge")
	v.beacon._check_t = 0.0
	await _frames(4)
	var wp: Array = nav.shown.filter(func(e): return e.kind == "waypoint")
	ok(wp.size() == 1 and String(wp[0].label) == "Ridge", "the waypoint is marked by name (%s)" % str(nav.shown))
	ok(wp.size() == 1 and not bool(wp[0].pinned) and absf(float(wp[0].dist) - 60.0) < 15.0, "ahead: on the screen over the spot, with its distance (%s)" % (str(wp[0]) if wp.size() else "none"))
	var behind := o - fwd * 60.0
	Waypoint.set_waypoint("veridan", behind.x, behind.y, "Behind")
	v.beacon._check_t = 0.0
	await _frames(4)
	wp = nav.shown.filter(func(e): return e.kind == "waypoint")
	ok(wp.size() == 1 and bool(wp[0].pinned), "behind you: pinned to the screen's edge")
	if wp.size() == 1:
		var r: Rect2 = nav._safe()
		var at: Vector2 = wp[0].at
		ok(absf(at.y - r.end.y) < 2.0 or absf(at.x - r.position.x) < 2.0 or absf(at.x - r.end.x) < 2.0, "… at the bottom edge, pointing back (%s in %s)" % [at, r])
	var g := _gps()
	g._route_t = 0.0
	await _frames(3)
	ok(g != null and g.route_local.size() >= 2, "the GPS dial draws the route to it (%d points)" % (g.route_local.size() if g else 0))
	# 3 · a public event: marked on the screen by name, on the map while it lasts
	v.patrol.announce("breach")
	await _frames(3)
	var ev: Array = nav.shown.filter(func(e): return e.kind == "event")
	ok(ev.size() == 1 and String(ev[0].label) == "FRACTURE BREACH", "the public event is marked by name (%s)" % str(ev))
	ok(String(Waypoint.get_event().get("map", "")) == "veridan", "and goes on the map")
	# 4 · the map over the view
	v.open_map()
	await _frames(3)
	var mp: Control = v.nav_map
	ok(mp != null and mp.in_game and not v.controls.visible, "◈ MAP opens the land's map over the view")
	ok(mp._acts.any(func(a): return a.act == "event" and String(a.name) == "FRACTURE BREACH"), "the live event is on it")
	var e: Dictionary = mp._acts.filter(func(a): return a.act == "event")[0] if mp._acts.any(func(a): return a.act == "event") else {}
	mp.show_panel(e)
	await _frames(1)
	var texts: Array = mp.panel.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(texts.has("◆ SET WAYPOINT") and not texts.any(func(t): return String(t).begins_with("LAUNCH")), "its card: SET WAYPOINT, no LAUNCH from inside a land (%s)" % str(texts))
	var strike: Dictionary = mp._acts.filter(func(a): return a.act == "strike")[0]
	mp.show_panel(strike)
	await _frames(1)
	texts = mp.panel.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(not texts.has("LAUNCH"), "nor a strike's LAUNCH over the view (%s)" % str(texts))
	for b in mp.panel.find_children("*", "Button", true, false):
		if (b as Button).text == "◆ SET WAYPOINT":
			(b as Button).pressed.emit()
	await _frames(1)
	ok(Vector2(float(Waypoint.get_waypoint().get("x", 0)), float(Waypoint.get_waypoint().get("z", 0))).distance_to(Vector2(strike.x, strike.z)) < 1.0, "SET WAYPOINT on the strike's node")
	mp.closed.emit()
	await _frames(2)
	ok(v.nav_map == null and v.controls.visible, "← back to the land, the HUD again")
	# 5 · reaching the waypoint clears it
	var here: Vector2 = v.region.map_point(v.operator.position.x, v.operator.position.z)
	Waypoint.set_waypoint("veridan", here.x + 3.0, here.y, "Close by")
	v.beacon._check_t = 0.0
	await _frames(4)
	ok(Waypoint.get_waypoint().is_empty(), "reached: the waypoint clears")
	ok(not nav.shown.any(func(x): return x.kind == "waypoint"), "and its marker goes")
	# the map from the Director: the launch card's LAUNCH
	var fm: Control = RegionMap.new()
	add_child(fm)
	fm.size = get_viewport().get_visible_rect().size     # (a Control under a plain Node: give it the screen)
	fm.show_map("veridan")
	await _frames(2)
	var launched := []
	fm.launch.connect(func(a, g2): launched.append([a, g2]))
	var land: Dictionary = fm._acts.filter(func(a): return a.act == "landing")[0]
	var lp2: Vector2 = fm.w2s(float(land.x), float(land.z))
	fm._pick(lp2)          # a tap on the node opens Destiny's LAUNCH panel
	await _frames(1)
	ok(fm.panel != null and fm.panel.get_meta("act", {}) == land, "a tap on a node opens its LAUNCH panel")
	for b in fm.panel.find_children("*", "Button", true, false):
		if (b as Button).text == "FAST TRAVEL":
			(b as Button).pressed.emit()
	ok(launched.size() == 1 and launched[0][0] == "travel", "from the Director's map: TRAVEL HERE lands you at the zone (%s)" % str(launched))
	var st2: Dictionary = fm._acts.filter(func(a): return a.act == "strike")[0]
	fm.show_panel(st2)
	await _frames(1)
	var t2: Array = fm.panel.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(t2.has("LAUNCH") and t2.has("◆ SET WAYPOINT") and t2.has("ZOOM HERE"), "a strike's panel: LAUNCH, the waypoint, ZOOM HERE (%s)" % str(t2))
	var labels: Array = fm.panel.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	ok(labels.any(func(t): return String(t).begins_with("RECOMMENDED")) and labels.any(func(t): return String(t).begins_with("MODIFIERS")), "with its power and today's modifiers")
	fm._pick(Vector2(4, 4))
	ok(fm.panel == null, "a tap on the map closes it")
	# 6 · Destiny's reticle and GTA's waypoint and legend (owner, Dec 1: "make it work like destiny and GTA")
	Waypoint.clear_waypoint()
	var sk: Dictionary = fm._acts.filter(func(a): return a.act == "strike")[0]
	var skp := Vector2(float(sk.x), float(sk.z))
	fm.fly_to(skp + Vector2(6, 4) / fm._ppm(), 3.0)       # near it: the reticle snaps the rest of the way
	for i in 40:
		await get_tree().process_frame
	ok(fm.hovered.get("item") == sk, "the reticle takes the strike's node (%s)" % fm.hovered.get("name", "nothing"))
	fm._press(true, fm._area.size * 0.5)
	fm._press(false, fm._area.size * 0.5)
	await _frames(1)
	ok(fm.panel != null and fm.panel.get_meta("act") == sk, "a tap on the reticle opens it")
	fm.close_panel()
	fm.toggle_waypoint_at(fm._area.size * 0.5)
	ok(String(Waypoint.get_waypoint().get("name", "")) == String(sk.name), "the waypoint drops on what the reticle is on, by name")
	ok(fm._flash.begins_with("◆ WAYPOINT SET"), "and says so (%s)" % fm._flash)
	var sp: Vector2 = fm.w2s(skp.x, skp.y)
	fm._press(true, sp)
	fm._press_t -= 600          # held
	await _frames(2)
	fm._press(false, sp)
	ok(Waypoint.get_waypoint().is_empty(), "held on it again: cleared (GTA)")
	var spot: Vector2 = fm._area.size * Vector2(0.3, 0.7)
	fm._last_tap = 0
	fm._press(true, spot)
	fm._press(false, spot)
	fm._press(true, spot)
	fm._press(false, spot)
	await _frames(1)
	var wpd := Waypoint.get_waypoint()
	ok(not wpd.is_empty() and fm.w2s(float(wpd.x), float(wpd.z)).distance_to(spot) < 40.0, "a double-tap drops it anywhere")
	var ev2 := InputEventKey.new()
	ev2.keycode = KEY_SPACE
	ev2.pressed = true
	var wp_before := Waypoint.get_waypoint()
	fm._unhandled_input(ev2)
	ok(str(Waypoint.get_waypoint()) != str(wp_before), "Space drops it at the reticle")
	# the legend: Destiny's key (owner, Dec 1: "dont like it make like destiny")
	var lines: Array = fm._list.get_children().filter(func(c): return c is Button)
	var key_kinds: Array = lines.map(func(c): return String(c.get_meta("kind")))
	ok(fm._legend.visible and key_kinds.has("VANGUARD STRIKE") and key_kinds.has("SAFE ZONE") and key_kinds.has("PLACES"), "LEGEND: Destiny's key, a line per kind of node (%s)" % str(key_kinds))
	ok(fm._legend.position.y < 40.0 and fm._legend.size.x < fm._area.size.x * 0.6, "small, in the corner: the map left open")
	ok(fm._prompts != null and fm._prompts.visible, "Destiny's prompt bar along the bottom")
	var land_line: Button = lines.filter(func(c): return String(c.get_meta("kind")) == "SAFE ZONE")[0]
	land_line.pressed.emit()
	for i in 40:
		await get_tree().process_frame
	ok(not fm.hovered.is_empty() and String(fm.hovered.item.get("act", "")) == "landing", "a tap on a line: the map jumps to one, the reticle on it (%s)" % fm.hovered.get("name", "nothing"))
	var first_name := String(fm.hovered.get("name", ""))
	fm._list.get_children().filter(func(c): return c is Button and String(c.get_meta("kind")) == "SAFE ZONE")[0].pressed.emit()
	for i in 40:
		await get_tree().process_frame
	ok(String(fm.hovered.get("name", "")) != first_name, "again: the next one (%s)" % fm.hovered.get("name", "nothing"))
	var places: Button = fm._list.get_children().filter(func(c): return c is Button and String(c.get_meta("kind")) == "PLACES")[0]
	places.pressed.emit()
	await _frames(1)
	ok(not fm.places_on and fm._hidden_cat(String(fm.m.pois[0].cat)), "PLACES hides the place dots")
	fm._list.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion() and String(c.get_meta("kind")) == "PLACES")[0].pressed.emit()
	await _frames(1)
	ok(fm.places_on, "and shows them again")
	# the map over a view: M, offline it stops the game
	var mo = load("res://scripts/nav/map_overlay.gd").open(get_tree(), "veridan")
	await _frames(2)
	ok(get_tree().paused and mo.map.in_game, "M: the map over the view, the game stopped like GTA's pause map")
	mo.map.closed.emit()
	await _frames(2)
	ok(not get_tree().paused and get_tree().root.get_node_or_null("MapOverlay") == null, "closed: the game goes on")
	Waypoint.clear_waypoint()
	fm.queue_free()
	v.queue_free()
	Waypoint.clear_event()
	await _frames(2)
	print("nav play: %d failed" % fails)
	Gear.profile_save(saved)
	get_tree().quit(1 if fails else 0)
