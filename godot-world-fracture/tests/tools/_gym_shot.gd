extends Node
## Look-dev for the gym's workouts (workout_view.gd): each station framed with a workout running. Not a test.
var sd
var n := 0
var kinds := ["treadmill", "bag"]
func _ready():
	sd = load("res://scripts/city/sports_district.gd").new()
	add_child(sd)
func _process(_d):
	n += 1
	var k := (n - 10) / 45
	if n >= 10 and (n - 10) % 45 == 0 and k < kinds.size():
		if sd.workout:
			sd.end_workout()
		sd.play_workout(kinds[k], 3)
		sd.workout.scripted = true
		sd.workout.input = { "press": true, "jab": k == 2 }
	if n >= 10 and (n - 10) % 45 == 44 and k < kinds.size():
		get_viewport().get_texture().get_image().save_png("/tmp/gym_%d.png" % k)
	if n > 10 + kinds.size() * 45:
		get_tree().quit()
