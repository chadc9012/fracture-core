extends SceneTree
## Mission music (scripts/audio/score.gd): every chapter's cue resolves to a track (the owner's or the placeholder), every
## mission's cues are its own files, and boss cues have their phases.
##   godot --headless --path godot-world-fracture --script tests/audio/score_test.gd
const Score := preload("res://scripts/audio/score.gd")
var fails := 0
func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1
func _init() -> void:
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/aftershock.json"))
	var missing: Array = []
	var cues := 0
	for m in story.missions:
		for c in m.chapters:
			if c.has("music"):
				cues += 1
				if Score.path_for(String(m.id), String(c.music)) == "":
					missing.append("%s:%s" % [m.id, c.music])
	ok(cues >= 40 and missing.is_empty(), "every chapter's music cue has a track (%d chapters scored)%s" % [cues, "" if missing.is_empty() else ": missing " + str(missing)])
	ok(Score.path_for("06", "siege_beast", 3).ends_with("m06/siege_beast_p3.ogg"), "a boss cue climbs to its third phase (%s)" % Score.path_for("06", "siege_beast", 3))
	ok(Score.path_for("07", "memorial") != Score.path_for("06", "cole_theme") and Score.path_for("07", "memorial").contains("/m07/"), "each mission has its own music")
	ok(Score.path_for("09", "harbinger_theme") == Score.path_for("06", "harbinger_theme") and Score.path_for("06", "harbinger_theme").contains("/themes/"), "a recurring theme is one shared track, in any mission")
	ok(Score.path_for("06", "no_such_cue") == "", "an unknown cue plays nothing")
	print("score: %d failed" % fails)
	quit(0 if fails == 0 else 1)
