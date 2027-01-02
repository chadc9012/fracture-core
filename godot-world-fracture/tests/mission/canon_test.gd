extends Node
## The Canon Bible in the game (owner, Jan 2 2027: "can you fix story and get it back on track" — docs/story/CANON_BIBLE.md,
## tools/campaign/canon.py): the main story plays only its spine, numbered 2..70 after Mission 01 (69 and 70 are the finale),
## in ten chapters in order; the missions that left it are on the SIDE MISSIONS board, each
## opening after a main mission; an old save standing in a moved mission goes on to the next main one.
##   godot --headless --path godot-world-fracture res://tests/mission/canon.tscn
const Aftershock := preload("res://scripts/mission/aftershock.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func _ready() -> void:
	var main := _json("res://data/dialogue/aftershock.json")
	var ms: Array = main.missions
	ok(ms.size() == 69, "the main story plays 69 written missions after Mission 01 (%d)" % ms.size())
	var nos := []
	var chs := []
	for m in ms:
		nos.append(int(m.no))
		if chs.is_empty() or chs[-1] != int(m.chapter[0]):
			chs.append(int(m.chapter[0]))
	var want := []
	for i in range(2, 71):
		want.append(i)
	ok(nos == want, "numbered 2 to 70 with no gaps")
	ok(chs == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "ten chapters, in order (%s)" % str(chs))
	ok(String(ms[-1].id) == "200" and String(ms[-1].chapter[1]) == "The Convergence", "The Last Boundary (Mission 70) closes the story")
	var ids := {}
	for m in ms:
		ids[String(m.id)] = true
	ok(not ids.has("20") and not ids.has("146") and not ids.has("53"), "side, DLC and merged missions are off the main story")
	var side := _json("res://data/dialogue/side_missions.json")
	var moved := 0
	var opens_ok := true
	for m in side.missions:
		if String(m.get("story_id", "")) != "":
			moved += 1
			opens_ok = opens_ok and ids.has(String(m.after))
	ok(moved == 46, "46 story missions are on the side board (%d)" % moved)
	ok(opens_ok, "each opens after a main mission")
	var after_ok := true
	for m in side.missions:
		var a := String(m.get("after", ""))
		if a.is_valid_int() and a != "01" and not ids.has(a):
			after_ok = false
	ok(after_ok, "no side mission waits on a mission that left the main story")
	var dlc := _json("res://data/dialogue/story_dlc.json")
	ok((dlc.missions as Array).size() == 81, "81 missions kept for the space DLC, with their lines")
	# an old save in a moved mission
	var quests := []
	for m in ms:
		for c in m.chapters:
			quests.append({ "id": String(c.id), "mission": String(m.id) })
	ok(Aftershock.resume_after("A20C", quests) == String(ms[18].chapters[0].id), "a save in Mission 20 goes on to Mission 21 (%s)" % Aftershock.resume_after("A20C", quests))
	ok(Aftershock.resume_after("A198B", quests) == "A199A", "a save in a late moved mission goes on to the finale, Mission 69 (%s)" % Aftershock.resume_after("A198B", quests))
	print("canon: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
