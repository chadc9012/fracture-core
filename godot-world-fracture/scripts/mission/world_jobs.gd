extends RefCounted
## Missions out in the world (owner, Dec 29: "Make sure main storyline connects to the world"; Dec 29 20:01 "Yes" to
## mission givers standing in the world and story markers on the map). Until now every main-story and side mission was
## only started from the Director's lists; here each land says which of them begin on it, and where:
##   story   the next main-story mission (aftershock.gd next_mission), when its first chapter starts in this land —
##           a gold STORY beacon at its starting place, and whoever speaks to you first standing by it
##   side    every side mission open to you now (side_mission.gd is_open, its `needs` and the story it waits on) and not
##           yet done, whose land this is — its giver (the mission's `giver`) at its starting place
## Each job: { kind, id, title, giver, poi, map: Vector2 (map coordinates), land }. Jobs at the same place stand round it
## a few metres apart. The land map draws them (region_map.gd activities, "story" / "side"); arrival_view.gd stands the
## givers there and starts a job when you walk up and take it.
## (Mission 1 and the Fracture Descent keep their own ways in: the apartment, and the descent's lands' STORY nodes.)
const STORY_DATA := "res://data/dialogue/aftershock.json"
const SIDE_DATA := "res://data/dialogue/side_missions.json"
const TALK_R := 3.2           # metres from the giver: TALK
## what a side job pays, by its kind (the launch card's REWARDS; `%s` the giver)
const SIDE_REWARDS := {
	"underworld": "Nex  ·  underworld standing  ·  turf and crew",
	"heist": "A big Nex payout  ·  the crew's cut",
	"faction": "XP  ·  Nex  ·  faction standing",
	"army": "XP  ·  Nex  ·  rank",
}

static var _cache := {}

static func _data(path: String) -> Dictionary:
	if not _cache.has(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_cache[path] = d if d is Dictionary else {}
	return _cache[path]

static func _pois(land: String) -> Dictionary:
	var key := "pois:" + land
	if not _cache.has(key):
		var by := {}
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://generated/maps/%s.json" % land)) if FileAccess.file_exists("res://generated/maps/%s.json" % land) else null
		if d is Dictionary:
			for p in (d as Dictionary).get("pois", []):
				by[String(p.get("id", ""))] = Vector2(float(p.x), float(p.z))
		_cache[key] = by
	return _cache[key]

## who speaks to you first in a mission: the first talk chapter's `who`, else the first named speaker of its lines
static func first_giver(m: Dictionary, lines_by_id: Dictionary = {}) -> String:
	if String(m.get("giver", "")) != "":
		return String(m.giver)
	for c in m.get("chapters", []):
		if String(c.get("kind", "")) == "talk" and String(c.get("who", "")) != "":
			return String(c.who)
	for c in m.get("chapters", []).slice(0, 2):
		for lid in (c.get("open", []) as Array):
			var sp := String(lines_by_id.get(String(lid), ""))
			if sp != "" and not sp in ["PLAYER", "NOVA", "NARRATOR", "RADIO"]:
				return sp
	return ""

static func _lines(path: String) -> Dictionary:
	var key := "lines:" + path
	if not _cache.has(key):
		var by := {}
		for l in _data(path).get("lines", []):
			by[String(l.get("id", ""))] = String(l.get("speaker", ""))
		_cache[key] = by
	return _cache[key]

## the jobs that begin in `land` for the player as they stand (`profile`: the saved profile; `next_story`: the next
## main-story mission id, "" for none — the defaults read them from the saves)
static func jobs(land: String, profile: Variant = null, next_story: Variant = null) -> Array:
	var SideMission: GDScript = load("res://scripts/mission/side_mission.gd")
	var p: Dictionary = profile if profile is Dictionary else SideMission._profile()
	var out: Array = []
	var pois := _pois(land)
	# the main story's next mission
	var nxt := ""
	if next_story is String:
		nxt = next_story
	elif bool(p.get("m1_drop", false)):
		var in_descent: bool = (p.get("aftershock_done", []) as Array).has("10") and not (load("res://scripts/mission/descent.gd") as GDScript).chapter_cleared()
		if not in_descent:
			nxt = (load("res://scripts/mission/aftershock.gd") as GDScript).next_mission()
	if nxt != "":
		for m in _data(STORY_DATA).get("missions", []):
			if String(m.id) == nxt and String(m.get("world", "")) == land:
				var st := String((m.chapters as Array)[0].get("start", ""))
				if pois.has(st):
					out.append({ "kind": "story", "id": nxt, "title": "MISSION %s · %s" % [str(int(m.no)) if m.has("no") else nxt.trim_prefix("0"), String(m.title).to_upper()],
						"giver": first_giver(m, _lines(STORY_DATA)), "poi": st, "map": pois[st], "land": land, "place": String(m.get("region", "")),
						"power": int((load("res://scripts/mission/ops.gd") as GDScript).recommended_power(nxt)) })
				break
	# the side missions open now
	var story_done: Array = p.get("aftershock_done", [])
	var choice := String(p.get("a05_choice", ""))
	for m in _data(SIDE_DATA).get("missions", []):
		if String(m.get("world", "")) != land or SideMission.is_done(String(m.id)):
			continue
		if not SideMission.is_open(m, story_done, choice):
			continue
		var st2 := String((m.chapters as Array)[0].get("start", ""))
		if not pois.has(st2):
			continue
		var cat := String(m.get("category", ""))
		var gv := first_giver(m, _lines(SIDE_DATA)).capitalize()
		var after := String(m.get("after", ""))
		out.append({ "kind": "side", "id": String(m.id), "title": String(m.title).to_upper(), "giver": first_giver(m, _lines(SIDE_DATA)),
			"poi": st2, "map": pois[st2], "land": land, "category": cat, "place": String(m.get("region", "")),
			"power": int((load("res://scripts/mission/ops.gd") as GDScript).recommended_power(after if after != "" else "02")),
			"rewards": String(SIDE_REWARDS.get(cat, "XP  ·  Nex  ·  %s's standing")).replace("%s", gv if gv != "" else "the giver") })
	# several at one place: round it, a few metres apart, the story's first
	var at_poi := {}
	for j in out:
		var n: int = at_poi.get(j.poi, 0)
		at_poi[j.poi] = n + 1
		if n > 0:
			var a := float(n) * 2.1
			j.map = (j.map as Vector2) + Vector2(cos(a), sin(a)) * 4.5
	return out
