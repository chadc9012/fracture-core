extends Node
## The tuning menu from the owner's Oversteer reel (Jan 2): the WHEELS tab swoops the camera low onto the front wheel
## and lays this car's own wheel out in a carousel in every rim finish the shop sells; picking a rim slides it to the
## middle; another tab clears the row and frames the whole car again.
##   godot --headless --path godot-world-fracture res://tests/garage/tuning_swoop_test.tscn
const GarageView := preload("res://scripts/garage/garage_view.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var g = GarageView.new()
	g.size = Vector2(1280, 720)
	add_child(g)
	for i in 3:
		await get_tree().process_frame
	ok(g._car != null, "a car is on the turntable")
	var whole: float = g._dist
	ok(g._wheel_node() != null, "the car names its wheels")
	# the WHEELS tab
	g.group = "WHEELS"
	g._set_focus("WHEELS")
	g._refresh()
	for i in 90:
		g._process(1.0 / 60.0)
	ok(g._dist < 3.6 and g._dist < whole - 2.0, "the camera swooped in close (%.1f m, from %.1f)" % [g._dist, whole])
	ok(g._target.distance_to(g._front_wheel()) < 0.3, "looking at the front wheel")
	ok(g._pitch < 12.0, "low, at the wheel's height (pitch %.0f°)" % g._pitch)
	ok(g._carousel != null and g._rims.size() >= 5, "the rim carousel is out (%d rims)" % g._rims.size())
	var spun: float = (g._rims[0].node as Node3D).rotation.z
	g._process(0.2)
	ok(absf((g._rims[0].node as Node3D).rotation.z - spun) > 0.05, "the rims turn")
	# pick a rim: it slides to the middle, big
	var last: Dictionary = g._rims[g._rims.size() - 1]
	g.order.add(g.state, String(last.id))
	for i in 90:
		g._process(1.0 / 60.0)
	ok(g.carousel_pick() == g._rims.size() - 1, "the picked rim is the carousel's pick")
	var mid: Node3D = last.node
	ok(absf(mid.position.x) < 0.05 and mid.scale.x > 0.95, "it slid to the middle, full size")
	ok((g._rims[0].node as Node3D).scale.x < 0.7, "the others sit smaller")
	# another tab
	g.group = "PAINT"
	g._set_focus("PAINT")
	g._refresh()
	for i in 120:
		g._process(1.0 / 60.0)
	ok(g._carousel == null and g._rims.is_empty(), "off the WHEELS tab the carousel goes")
	ok(absf(g._dist - whole) < 0.6, "and the camera frames the whole car again (%.1f m)" % g._dist)
	print("tuning swoop: %s" % ("true" if fails == 0 else "false (%d)" % fails))
	get_tree().quit(1 if fails else 0)
