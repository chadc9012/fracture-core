extends "res://scripts/mission/campaign.gd"
## A side mission (owner, Nov 22: "write the … side missions"): one mission of data/dialogue/side_missions.json —
## a character quest, a faction mission or a world event (tools/campaign/side_missions.py) — played on the campaign
## runner with everything the story has: its sets and cast (stage.gd), its voiced lines, its kinds. Each mission keeps
## its own progress (user://side_<id>.json) and, when done, joins the profile's `side_done`. Opened from the SIDE
## MISSIONS board (side_board.gd); set `SideMission.pending` to the mission's id before `new()`.

const SIDE_DATA := "res://data/dialogue/side_missions.json"
const Army := preload("res://scripts/military/army.gd")
const Underworld := preload("res://scripts/progress/underworld.gd")
static var pending := ""
var mission_id := ""

func _init() -> void:
	mission_id = pending
	# the recruiting desk starts fresh every time you come back to it (you may have walked away last time)
	if (mission_of(mission_id).get("army", {}) as Dictionary).has("enlist"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path()))
	super()

## only this mission's chapters
func _story() -> Dictionary:
	var all: Dictionary = data_of(SIDE_DATA)
	var one := { "bosses": all.get("bosses", {}), "missions": [], "lines": [] }
	for m in all.get("missions", []):
		if String(m.id) == mission_id:
			one.missions = [m]
	return one

func _save_path() -> String:
	return "user://side_%s.json" % mission_id

func coop_chain() -> String:
	return "side"

func _done_key() -> String:
	return "side_done"

func _choice_key(mission: String) -> String:
	return "s%s_choice" % mission

## the army line (tools/campaign/side/army.py): a clear gives its rank — the recruiting desk only if you chose to enlist;
## walking away leaves R01 off `side_done`, so the desk stays open to come back to
func _mission_done(mission: String, title: String) -> void:
	super(mission, title)
	# the underworld (Dec 29): a crew, turf, a seat or a syndicate of your own, the rank (progress/underworld.gd)
	var uw: Dictionary = mission_of(mission).get("underworld", {})
	if not uw.is_empty():
		var pu := _profile()
		for l in Underworld.apply(pu, mission, uw, String(pu.get(_choice_key(mission), ""))):
			controls.toast(String(l))
		_profile_save(pu)
	var a: Dictionary = mission_of(mission).get("army", {})
	if a.is_empty():
		return
	var p := _profile()
	if a.has("enlist") and String(p.get(_choice_key(mission), "")) != String(a.enlist):
		var done: Array = p.get(_done_key(), [])
		done.erase(mission)
		p[_done_key()] = done
		p.erase(_choice_key(mission))
		_profile_save(p)
		controls.toast("The recruiting desk stays open · SIDE MISSIONS → THE ARMY")
		return
	for l in Army.promote(p, int(a.get("rank", 0)), mission):
		controls.toast(String(l))
	_profile_save(p)

func _chapter_done() -> void:
	_set_waypoint(Vector3.ZERO, false)
	var m: Dictionary = mission_of(mission_id)
	_objective.text = "Side mission complete."
	if _done_panel:
		return
	_done_panel = PanelContainer.new()
	_done_panel.set_anchors_preset(Control.PRESET_CENTER)
	_done_panel.position = Vector2(-170, -60)
	var v := VBoxContainer.new()
	_done_panel.add_child(v)
	var t := Label.new()
	t.text = "%s\n%s" % [String(m.get("title", "")).to_upper(), "Side mission complete"]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var b := Button.new()
	b.text = "BACK"
	b.custom_minimum_size = Vector2(300, 48)
	b.pressed.connect(func(): _save(); closed.emit())
	v.add_child(b)
	add_child(_done_panel)

# --------------------------------------------------------------------------------------------- the board's rules
static func missions() -> Array:
	return data_of(SIDE_DATA).get("missions", [])

static func mission_of(id: String) -> Dictionary:
	for m in missions():
		if String(m.id) == id:
			return m
	return {}

## open when the main story has finished its `after` mission (a faction's own missions open three missions earlier,
## after Mission 5, for whoever stood with it), and not yet past its `until`
static func is_open(m: Dictionary, story_done: Array, choice: String) -> bool:
	# the underworld's chain: each mission opens when the one before it is done, story or no story
	var needs := String(m.get("needs", ""))
	if needs != "" and not is_done(needs):
		return false
	# the Grand Casino heists open to whoever emptied the Crown (underworld V09), wherever the story stands
	if String(m.get("category", "")) == "heist" and Underworld.heists_open(_profile()):
		return true
	var after := String(m.get("after", ""))
	if String(m.get("faction", "")) != "" and String(m.faction) == choice and story_done.has("05"):
		after = "05" if after == "05" or after == "08" else after
	elif String(m.get("faction", "")) != "" and after == "05":
		after = "08"
	if after != "" and not story_done.has(after):
		return false
	var until := String(m.get("until", ""))
	return until == "" or not story_done.has(until)

## the army line also wants its rank (army.gd `mission_open`)
static func army_open(m: Dictionary) -> bool:
	return Army.mission_open(m, _profile())

static func is_done(id: String) -> bool:
	var p := _profile()
	if (p.get("side_done", []) as Array).has(id):
		return true
	# a story mission that left the main story (Canon Bible, Jan 2 2027) counts as done if it was played in the main story
	return id.begins_with("A") and (p.get("aftershock_done", []) as Array).has(id.substr(1))
