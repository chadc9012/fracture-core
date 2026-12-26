extends "res://tests/mission/side_missions_play_test.gd"
## Plays only the three heists (H01-H03) through the side-mission runner: the full side test plays all of them and takes
## most of an hour on a software renderer.   godot --path godot-world-fracture res://tests/mission/heist_play.tscn
func _ready() -> void:
	var ids := ["H01", "H02", "H03"]
	var saves := ["user://profile.json"]
	for id in ids:
		saves.append("user://side_%s.json" % id)
	for p in saves:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	ok(SideMission.missions().any(func(m): return String(m.id) == "H01"), "the heists are in the side missions")
	for id in ids:
		var m := SideMission.mission_of(id)
		ok(String(m.get("category", "")) == "heist" and (m.chapters as Array).size() >= 4, "%s is a heist with %d stages" % [id, (m.chapters as Array).size()])
		await _play(id)
	var done: Array = Campaign._profile().get("side_done", [])
	ok(done.has("H01") and done.has("H02") and done.has("H03"), "all three heists played through to the end")
	for p in saves:
		if _kept[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var w := FileAccess.open(p, FileAccess.WRITE)
			w.store_string(String(_kept[p]))
	print("heist play test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)
