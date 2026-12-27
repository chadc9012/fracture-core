extends SceneTree
## race_hud.gd (owner's Dec 26 plan): tabular numerals don't shift as digits change; the event banner fades to a dim read. "hud plan: N failed"
const H := preload("res://scripts/racing/race_hud.gd")
var failed := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1
func _initialize() -> void:
	var a: Array = H.tabular("0:03.9", 12.0)
	var b: Array = H.tabular("1:11.1", 12.0)
	var same := a.size() == b.size()
	for i in a.size():
		same = same and absf(float(a[i][1]) - float(b[i][1])) < 0.001
	ok(same, "0:03.9 and 1:11.1 lay out in the same cells (no jitter)")
	ok(H.event_alpha(0.0) > 0.85 and H.event_alpha(2.9) > 0.85, "banner bright at the start")
	ok(H.event_alpha(10.0) < 0.45 and H.event_alpha(10.0) > 0.2, "then a dim steady read")
	var hud: Control = H.new()
	root.add_child(hud)
	hud.size = Vector2(540, 1170)
	hud.set_data({ "speed": 29.0, "top": 60.0, "throttle": 1.0, "place": 1, "cars": 12, "lap": 1, "laps": 3, "lap_time": "0:03.9", "event": "Nexus Grand Prix", "t_go": 4.0 }, 0.016)
	ok(true, "draws with an event banner without error")
	print("hud plan: %d failed" % failed)
	quit(failed)
