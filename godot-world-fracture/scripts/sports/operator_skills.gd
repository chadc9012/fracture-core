extends RefCounted
## The operator's body, trained (owner, Dec 5 list "Activities … gym", the row's "(3) gym workouts that train the operator"):
## GTA V's character skills for the two the gym builds — STAMINA and STRENGTH, 0–100 each, saved to
## user://operator_skills.json — and what they change in play:
##   stamina   the sprint's top speed, up to +6% at 100 (operator_player.gd)
##   strength  melee damage, up to +25% at 100 (abilities.gd melee_mult)
## A session's gain shrinks as the skill climbs (the first sessions count most) and each workout's day is capped, so the
## gym is a habit, not a grind to 100 in an afternoon.

const PATH := "user://operator_skills.json"
const SKILLS := ["stamina", "strength"]
const DAY_CAP := 12.0          # the most one skill can gain in a calendar day

static var _cache: Dictionary = {}

static func load_all() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var d := { "stamina": 0.0, "strength": 0.0, "day": "", "today": { "stamina": 0.0, "strength": 0.0 }, "sessions": 0 }
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			for k in j:
				d[k] = j[k]
	_cache = d
	return _cache

static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_cache))

static func level(skill: String) -> float:
	return clampf(float(load_all().get(skill, 0.0)), 0.0, 100.0)

## a workout's score (0..1, how well it went) becomes a gain: up to 6 points at a skill of 0, ~1.5 near 100, capped per day
static func train(skill: String, score: float, today := "") -> float:
	var d := load_all()
	if today == "":
		today = Time.get_date_string_from_system()
	if String(d.get("day", "")) != today:
		d.day = today
		d.today = { "stamina": 0.0, "strength": 0.0 }
	var lv := level(skill)
	var raw := clampf(score, 0.0, 1.0) * 6.0 * (1.0 - lv / 130.0)
	var room := maxf(DAY_CAP - float(d.today.get(skill, 0.0)), 0.0)
	var gain := minf(raw, room)
	gain = minf(gain, 100.0 - lv)
	d[skill] = lv + gain
	d.today[skill] = float(d.today.get(skill, 0.0)) + gain
	d.sessions = int(d.get("sessions", 0)) + 1
	save()
	return gain

static func sprint_mult() -> float:
	return 1.0 + 0.06 * level("stamina") / 100.0

static func melee_mult() -> float:
	return 1.0 + 0.25 * level("strength") / 100.0

## for tests: forget the cache (and optionally the file)
static func reset(wipe := false) -> void:
	_cache = {}
	if wipe and FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
