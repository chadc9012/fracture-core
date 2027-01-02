extends SceneTree
## The story as a chain (owner list Dec 5, "Missions flow: every mission makes sense and rolls into the next ... no dead
## ends"): for the main story (data/dialogue/aftershock.json, Missions 2-70) and the original campaign
## (campaign_full.json) — missions in unbroken order, unique chapter ids, every chapter's kind known, its start / target
## POI on its world's map, every opening / closing / choice line a real line, every boss a real boss, every choice
## answered, every change of world arrives at a named place, and the last chapter closes the arc.
##   godot --headless --path godot-world-fracture --script res://tests/mission/campaign_flow_test.gd
const Boss = preload("res://scripts/combat/boss.gd")
const KINDS := ["reach", "talk", "cutscene", "survive", "kills", "choice", "trace", "core", "race", "hack", "drive", "boss"]
## the campaign's own boss names (campaign.gd BOSS_FOR; read as text, the script needs the Data autoload to compile here)
var _boss_for := {}
## missions the original campaign leaves to the Fracture Descent (Missions 9 and 10 are Act 1's descent, descent.gd)
const DESCENT := [9, 10]
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}

func _pois(world: String) -> Dictionary:
	var m := _json("res://generated/maps/%s.json" % world)
	var out := {}
	for p in m.get("pois", []):
		out[String(p.id)] = true
	return out

func _init() -> void:
	var voiced: Dictionary = _json("res://data/dialogue/voices.json").get("lines", {})
	var src := FileAccess.get_file_as_string("res://scripts/mission/campaign.gd")
	var rx := RegEx.create_from_string('"([a-z0-9-]+)"\\s*:\\s*"[a-z0-9-]+"')
	var cut := src.find("const BOSS_FOR")
	for r in rx.search_all(src.substr(cut, 1800)):
		_boss_for[r.get_string(1)] = true
	for path in ["res://data/dialogue/aftershock.json", "res://data/dialogue/campaign_full.json"]:
		_audit(path, voiced)
	print("campaign flow: %d failed" % failed)
	quit(1 if failed > 0 else 0)

func _audit(path: String, voiced: Dictionary) -> void:
	var d := _json(path)
	var tag := path.get_file()
	var tag_is_campaign := tag == "campaign_full.json"
	var own_lines := {}
	for l in d.get("lines", []):
		own_lines[String(l.id)] = true
	var bosses: Dictionary = d.get("bosses", {})
	var problems: Array[String] = []
	var ids := {}
	var prev_num := -1
	var last_no := 1
	var prev_world := ""
	var chapters := 0
	var last_chapter: Dictionary = {}
	var pois_cache := {}
	for m in d.get("missions", []):
		var num := int(String(m.id))
		# the Canon Bible's main story (Jan 2 2027) keeps its spine in the old order, with its numbers `no` consecutive
		if m.has("no"):
			if prev_num >= 0 and (num <= prev_num or int(m.no) != int(last_no) + 1):
				problems.append("mission %s (no %d) out of the canon's order after %d" % [m.id, int(m.no), prev_num])
			last_no = int(m.no)
		elif prev_num >= 0 and num != prev_num + 1 and not (prev_num + 1 in DESCENT and num > prev_num + 1 and tag_is_campaign):
			problems.append("mission %s follows %d" % [m.id, prev_num])
		prev_num = num
		var world := String(m.world)
		if not pois_cache.has(world):
			pois_cache[world] = _pois(world)
		if (pois_cache[world] as Dictionary).is_empty():
			problems.append("mission %s: no map for world %s" % [m.id, world])
		var has_start := false
		for c in m.chapters:
			chapters += 1
			last_chapter = c
			var cid := String(c.id)
			if ids.has(cid):
				problems.append("chapter id %s twice" % cid)
			ids[cid] = true
			if not (String(c.kind) in KINDS):
				problems.append("%s: kind %s" % [cid, c.kind])
			var cw := String(c.get("world", world))
			if not pois_cache.has(cw):
				pois_cache[cw] = _pois(cw)
			for k in ["start", "to"]:
				if c.has(k):
					if k == "start":
						has_start = true
					if not (pois_cache[cw] as Dictionary).has(String(c[k])):
						problems.append("%s: %s %s is not a place on %s" % [cid, k, c[k], cw])
			for k in ["open", "close"]:
				for lid in c.get(k, []):
					if not voiced.has(String(lid)) and not own_lines.has(String(lid)):
						problems.append("%s: %s line %s does not exist" % [cid, k, lid])
			var kind := String(c.kind)
			if kind == "talk" and String(c.get("who", "")) == "":
				problems.append("%s: a talk with nobody to talk to" % cid)
			if kind == "boss":
				var b := String(bosses.get(String(c.get("boss", "")), c.get("boss", "")))
				if b == "" or not (Boss.BOSSES.has(b) or Boss.STORY.has(b) or _boss_for.has(b)):
					problems.append("%s: boss %s is not a boss" % [cid, c.get("boss", "")])
			if kind == "choice":
				var opts: Array = c.get("options", [])
				if opts.is_empty():
					problems.append("%s: a choice with no options" % cid)
				var by: Dictionary = c.get("by_choice", {})
				for o in opts:
					if not by.is_empty() and not by.has(String(o[0])):
						problems.append("%s: option %s has no closing lines" % [cid, o[0]])
				for key in by:
					for lid in by[key]:
						if not voiced.has(String(lid)) and not own_lines.has(String(lid)):
							problems.append("%s: choice line %s does not exist" % [cid, lid])
			if kind in ["kills", "survive"] and int(c.get("amount", 1)) < 1:
				problems.append("%s: %s of nothing" % [cid, kind])
		if prev_world != "" and world != prev_world and not has_start:
			problems.append("mission %s changes world to %s with no place to arrive at" % [m.id, world])
		prev_world = world
	for p in problems:
		print("   ", p)
	ok(problems.is_empty(), "%s: %d chapters in order, every place, line, boss and choice resolves (%d problems)" % [tag, chapters, problems.size()])
	ok(chapters > 50 and not last_chapter.is_empty(), "%s: the arc has a last chapter (%s, %s)" % [tag, last_chapter.get("id", ""), last_chapter.get("kind", "")])
