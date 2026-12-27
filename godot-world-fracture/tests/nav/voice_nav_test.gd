extends SceneTree
const V := preload("res://scripts/nav/voice_nav.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	# north 400 m (towards -z), then east 300 m: a right turn at (0, -400)
	var route := PackedVector2Array([Vector2(0, 0), Vector2(0, -400), Vector2(300, -400)])
	var r := V.resample(route)
	_c("resampled to 10 m steps", r.size() >= 70 and r[1].distance_to(r[0]) <= 10.5)
	var t := V.find_turns(r)
	_c("one turn, to the right", t.size() == 1 and t[0].dir == "right" and not t[0].sharp)
	var left := V.find_turns(V.resample(PackedVector2Array([Vector2(0, 0), Vector2(0, -200), Vector2(-200, -200)])))
	_c("and a left one", left.size() == 1 and left[0].dir == "left")
	_c("a straight road has none", V.find_turns(V.resample(PackedVector2Array([Vector2(0, 0), Vector2(0, -500)]))).is_empty())
	var v := V.new()
	var say: Array = []
	var p := Vector2(0, 0)
	say.append(v.step(route, p, 0.1))
	_c("the route is announced first", say[0].begins_with("Route started. 700 metres") or say[0].begins_with("Route started. 0.7") or say[0].begins_with("Route started"))
	_c("then nothing while the turn is far", v.step(route, Vector2(0, -50), 0.1) == "")
	var l1 := v.step(route, Vector2(0, -160), 0.1)
	_c("250 m out: 'In 240 metres, turn right.'", l1.begins_with("In ") and l1.ends_with("turn right."))
	_c("not repeated", v.step(route, Vector2(0, -165), 0.1) == "")
	var l2 := v.step(route, Vector2(0, -325), 0.1)
	_c("80 m out is said", l2.begins_with("In ") and l2.contains("metres"))
	var l3 := v.step(route, Vector2(0, -380), 0.1)
	_c("25 m out: Turn right now (got: %s)" % l3, l3 == "Turn right now.")
	_c("quiet along the last leg", v.step(route, Vector2(150, -400), 0.1) == "")
	_c("arrival", v.step(route, Vector2(292, -400), 0.1) == "You have arrived.")
	_c("said once", v.step(route, Vector2(295, -400), 0.1) == "")
	# off the route
	var w := V.new()
	w.step(route, Vector2(0, 0), 0.1)
	var s := ""
	for k in 5:
		s += w.step(route, Vector2(200, -100), 1.0)
	_c("three seconds off the line: 'Recalculating.' once", s == "Recalculating.")
	print("voice_nav: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
