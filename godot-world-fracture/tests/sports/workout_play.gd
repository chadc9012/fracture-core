extends Node
## The gym played (workout_view.gd in the Sports District): each workout opens on its station with its HUD, a set played to
## the end trains the operator and shows it, LEAVE brings the district back.
const Sports := preload("res://scripts/city/sports_district.gd")
const Skills := preload("res://scripts/sports/operator_skills.gd")
var ok := true
func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	Skills.reset(true)
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	for kind in ["treadmill", "bench", "bag"]:
		s.play_workout(kind, 2)
		await get_tree().process_frame
		var v: Node = s.workout
		check("%s opens at Iron Pulse with its athlete and HUD" % kind, v != null and v.body.is_inside_tree() and v.hud.is_inside_tree())
		s.play_volley(1)
		check("nothing else starts over a workout", s.volley == null)
		v.scripted = true
		var g = v.game
		var steps := 0
		while not g.done and steps < 60 * 70:
			steps += 1
			var inp := {}
			match kind:
				"treadmill": inp = { "press": g.speed < g.target }
				"bench": inp = { "press": absf(g.ring - 1.0) < 0.05 and steps % 2 == 0 }
				"bag": inp = { g.call: g.call_t < Workout_window() * 0.7 and steps % 3 == 0 }
			v.input = inp
			v._process(1.0 / 60.0)
		check("%s plays to the end (score %.2f)" % [kind, g.score], g.done and g.score > 0.5)
		check("%s shows what it trained (%s)" % [kind, v._result_text.text], v._result.visible and v.gained > 0.0)
		v.closed.emit()
		await get_tree().process_frame
		check("LEAVE brings the district back", s.workout == null and s._buttons.visible)
	check("the operator is trained (stamina %.1f, strength %.1f)" % [Skills.level("stamina"), Skills.level("strength")], Skills.level("stamina") > 0.0 and Skills.level("strength") > 0.0)
	Skills.reset(true)
	print("workout play: ", "all ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

func Workout_window() -> float:
	return preload("res://scripts/sports/workout_game.gd").WINDOW
