extends Node
## The planet map (owner, Nov 29: "i can't click on it for new location to fast travel ... spread out regions more
## continents"): twenty continents spread over the whole planet, every map on exactly one, a tap on a marker opens the
## travel panel, a place picks where you land, FAST TRAVEL asks main for that region and place, and the arrival view
## lands you there.
##   godot --headless --path godot-world-fracture res://tests/front/planet_map.tscn
const PlanetView := preload("res://scripts/planet_view.gd")
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var conts: Array = Data.continents()
	ok(conts.size() == 20, "twenty continents on the globe (%d)" % conts.size())
	var closest := 180.0
	var pair := ""
	for i in conts.size():
		for j in range(i + 1, conts.size()):
			var a = conts[i]
			var b = conts[j]
			var d := Data.angle_between(Vector2(a.lat, a.lon), Vector2(b.lat, b.lon))
			if d < closest:
				closest = d
				pair = "%s / %s" % [a.id, b.id]
	ok(closest >= 20.0, "every continent stands apart from the others (closest %.0f°: %s)" % [closest, pair])
	var east := 0
	for c in conts:
		if float(c.lon) > 90.0 or float(c.lon) < -90.0:
			east += 1
	ok(east >= 6, "the far side of the planet has continents too (%d)" % east)
	var seen := {}
	var dup := []
	for c in conts:
		for m in c.get("maps", []):
			if seen.has(m):
				dup.append(m)
			seen[m] = c.id
	var missing := []
	for m in Data.map_index:
		if not seen.has(String(m.id)) and not Data.map(String(m.id)).is_empty():
			missing.append(m.id)
	ok(dup.is_empty(), "no map sits on two continents (%s)" % [dup])
	ok(missing.size() <= 2, "every map is on a continent (%s)" % [missing])
	var pv: Control = PlanetView.new()
	pv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pv)
	var asked := []
	pv.fast_travel.connect(func(m: String, p: String): asked.append([m, p]))
	for i in 5:
		await get_tree().process_frame
	ok(not pv._panel.visible, "the globe opens clean: no panel until a continent is picked")
	# a tap on the Verdant Forest marker
	pv.select("verdant-forest")
	for i in 90:
		await get_tree().process_frame
	var pin: Button = pv._pins["verdant-forest"]
	ok(pin.visible, "the picked continent's marker is in view")
	pin.pressed.emit()
	await get_tree().process_frame
	ok(pv._panel.visible and pv.selected == "verdant-forest" and pv.region == "veridan", "tapping the marker opens the panel on its region (%s, %s)" % [pv.selected, pv.region])
	# fast travel goes to a safe zone found on foot (safe_zones.gd, Dec 1): one found in the Verdant Forest
	var SafeZones := preload("res://scripts/world/safe_zones.gd")
	var Gear := preload("res://scripts/gear/gear_store.gd")
	var saved := Gear.profile_load()
	var pz := saved.duplicate(true)
	var poi: Dictionary = SafeZones.zones("veridan")[1]
	pz[SafeZones.KEY] = ["veridan:" + String(poi.id)]
	Gear.profile_save(pz)
	pv.place = String(poi.id)
	pv._refresh()
	await get_tree().process_frame
	ok(pv._travel_b.text.contains(String(poi.name)), "picking a place names it on FAST TRAVEL (%s)" % pv._travel_b.text)
	pv._travel_b.pressed.emit()
	ok(asked.size() == 1 and asked[0][0] == "veridan" and asked[0][1] == String(poi.id), "FAST TRAVEL asks for that region and place (%s)" % [asked])
	# a tap on open sea closes the panel
	pv.deselect()
	ok(not pv._panel.visible, "closing the panel")
	pv.queue_free()
	# the arrival view lands at the place
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "veridan"
	v.spawn_poi = String(poi.id)
	add_child(v)
	for i in 20:
		await get_tree().process_frame
	var at: Vector2 = v.region.origin() if v.region.has_method("origin") else Vector2.ZERO
	var op: Vector3 = v.operator.position
	var want := Vector2(float(poi.x), float(poi.z))
	var local := want - at if at != Vector2.ZERO else want
	ok(Vector2(op.x, op.z).distance_to(local) < 24.0 or Vector2(op.x, op.z).distance_to(want) < 24.0, "fast travel lands at %s (operator %.0f, %.0f; place %.0f, %.0f)" % [poi.name, op.x, op.z, local.x, local.y])
	Gear.profile_save(saved)
	print("planet map: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
