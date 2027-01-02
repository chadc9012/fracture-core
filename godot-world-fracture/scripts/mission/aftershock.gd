extends "res://scripts/mission/campaign.gd"
## The main story, from Chapter 1 — The Aftershock (owner, Nov 22: the Chapter 1 screenplays — No Way Back, The Missing Signal, First Contact,
## The Gathering Storm, The First Siege, Beneath the Ashes — "Separate these missions from the original set but make sure
## they roll into each other"): Missions 2–7 as the chapters of data/dialogue/aftershock.json (tools/campaign/aftershock.py,
## every spoken line the owner's, voiced), on the campaign runner (campaign.gd) with a story line of its own — its own
## progress (user://aftershock.json), its own finished missions (profile `aftershock_done`) and choice (`a05_choice`: fdi /
## free / ascendancy), its own co-op rooms (story:aftershock:<chapter>). One mission rolls into the next; when Beneath the
## Ashes is done it goes on through Chapter 9 to Mission 70, and ends there (owner, Nov 24: "we shouldn't be moving
## backwards, no duplicate missions" — it no longer rolls on into the original set, which restarts at Mission 02).
## Mission 1 is Mission 01 (mission_01.gd). The crash-site door opens it (main.gd `_street_door("descent")`).

const AFTERSHOCK_DATA := "res://data/dialogue/aftershock.json"
const AFTERSHOCK_SAVE := "user://aftershock.json"

## (roll_on — declared in descent.gd — hands the story on to the next view: the Fracture Descent after Chapter 1)

## the space DLC's missions (Canon Bible, Jan 2 2027: kept in data/dialogue/story_dlc.json, not in the main story); on
## when the DLC opens, and for look-dev and the DLC missions' own tests (m146_play) — they then follow the main story in
## their old order
const DLC_DATA := "res://data/dialogue/story_dlc.json"
static var with_dlc := false

func _story() -> Dictionary:
	if not with_dlc:
		return data_of(AFTERSHOCK_DATA)
	var main: Dictionary = data_of(AFTERSHOCK_DATA)
	var dlc: Dictionary = data_of(DLC_DATA)
	var both := main.duplicate()
	both.missions = (main.missions as Array) + (dlc.get("missions", []) as Array)
	both.lines = (main.lines as Array) + (dlc.get("lines", []) as Array)
	return both

func _save_path() -> String:
	return AFTERSHOCK_SAVE

func coop_chain() -> String:
	return "aftershock"

func _done_key() -> String:
	return "aftershock_done"

## a story mission's first clear pays its weapon (gear/mission_weapons.gd): the bag also gets any earlier clear's it is missing
func _mission_done(mission: String, title: String) -> void:
	if mission == "146" and slice:
		slice.finish()
	super(mission, title)
	var done: Array = _profile().get(_done_key(), [])
	var gear := Gear.load_save()
	var got := MissionWeapons.backfill(gear, done, Gear.operator_power(gear, int(Gear.profile_load().get("level", 1))))
	# a finished chapter's armour set and outfit (story_rewards.gd, Dec 25)
	var p := Gear.profile_load()
	p[_done_key()] = done
	var chapter_lines := preload("res://scripts/mission/story_rewards.gd").backfill(p, gear)
	if got.is_empty() and chapter_lines.is_empty():
		return
	Gear.save(gear)
	if not chapter_lines.is_empty():
		Gear.profile_save(p)
	for it in got:
		controls.toast("WEAPON · %s (%s, %d power)" % [String(it.name), String(it.rarity), int(it.power)])
	for l in chapter_lines:
		controls.toast(String(l))
	Sound.sfx("confirm", -3.0)

func _choice_key(mission: String) -> String:
	return "a%s_choice" % mission

## the chapters of the main story (Nov 22: the owner's Chapter 1, then Chapters 2 onward from tools/campaign/story/):
## when a mission of a new chapter begins, its title card comes up over the world with the chapter just finished — go on,
## or back to the city
var _card: PanelContainer
var _card_for := ""

func _begin(id: String) -> void:
	var def := _quest_def(id)
	var done: Array = progress.done
	if not def.is_empty() and not done.is_empty() and _card_for != id:
		var prev := _quest_def(String(done.back()))
		var was: Array = _chapter_of(prev)
		var now: Array = _chapter_of(def)
		if not prev.is_empty() and int(was[0]) != int(now[0]):
			_card_for = id
			if int(was[0]) == 1 and not DescentRun.chapter_cleared():
				_descent_card(was)   # Chapter 1 ends on the road out of Nexus: the Fracture Descent, then Eldergrove
			else:
				_chapter_card(was, now, id)
			return
	if SiteRunner.has_site(def) and region and String(def.get("world", world_id)) == world_id:
		# the mission's own place is up before the chapter's waypoint, terminal and boss are put down (site_runner.gd)
		_sites().begin(def)
	super(id)
	_slice_sync()
	_site_sync()

# --------------------------------------------------------------------------------------------- Mission 146, played for real
## Mission 146 — The Origin's Memory — is played in its own place on its own mechanics (m146/memory_slice.gd, owner Jan 1):
## its chapters carry `slice`, and the slice plays them in the Memory Vault; any other mission tears the vault down
const MemorySlice := preload("res://scripts/mission/m146/memory_slice.gd")
var slice: Node

func _slice_sync() -> void:
	if quest.is_empty():
		return
	var mission := String(quest.get("mission", ""))
	if MemorySlice.wants(quest):
		if slice == null:
			slice = MemorySlice.new(self)
			add_child(slice)
		if quest.has("slice"):
			slice.opened()
			slice.begin(quest)
		else:
			slice.ensure_vault()
			slice.scene_chapter(String(quest.id))
	elif slice != null:
		# the mission just ended (its last chapter done): its results are written before the vault comes down
		if (progress.done as Array).has("A146J") and not slice.done:
			slice.finish()
		slice.teardown()
		slice.queue_free()
		slice = null
	if mission == "147" and String(quest.id).ends_with("A") and controls:
		var line := MemorySlice.later_line(_profile())
		if line != "":
			controls.toast(line)

## the opening of a Mission 146 chapter plays in the vault: it is built (and the operator put in it) first; so does a
## chapter of a mission with its own place (site_runner.gd)
func _opening(id: String) -> void:
	if not _in_begin and SiteRunner.has_site(_quest_def(id)):
		_sites().begin(_quest_def(id))
	if not _in_begin and MemorySlice.wants(_quest_def(id)):
		if slice == null:
			slice = MemorySlice.new(self)
			add_child(slice)
		slice.ensure_vault()
	super(id)

func _process(dt: float) -> void:
	super(dt)
	if slice:
		# the vault's look for everyone in it; its mechanics on the fireteam's leader only
		slice.step(dt, authority())
	if sites:
		sites.step(dt)

func _refresh() -> void:
	if slice and not quest.is_empty() and String(quest.kind) == "slice":
		slice.refresh()
		return
	super()

func _respawn_point() -> Vector3:
	if slice and slice.vault:
		return slice.respawn_point()
	if sites and sites.active() and not quest.is_empty():
		return sites.respawn_point(String(quest.id))
	return super()

# --------------------------------------------------------------------------------------------- the missions' own places
## (owner, Jan 2 06:01: "we have a big ol planet why reuse existing places if main storyline is asking for then give
## it"): a mission in site_runner.gd's REGISTRY plays in its own place, built where it lands in its region
const SiteRunner := preload("res://scripts/mission/sites/site_runner.gd")
var sites: Node

func _sites() -> Node:
	if sites == null:
		sites = SiteRunner.new(self)
		add_child(sites)
	return sites

func _site_sync() -> void:
	if quest.is_empty() or not SiteRunner.has_site(quest):
		if sites and sites.active():
			sites.teardown()
		return
	_sites().begin(quest)
	if not sites.active():
		return
	var id := String(quest.id)
	match String(quest.kind):
		"trace":
			_relays.clear()
			for p in sites.relays(id):
				_relays.append(p)
			_set_waypoint(_relays[mini(int(progress.relay), 2)], true)
		"reach":
			_set_waypoint(sites.point(id), true)
		"hack", "core", "survive":
			if waypoint_on() or String(quest.kind) != "survive":
				_set_waypoint(sites.point(id), true)
			if _terminal:
				_terminal.position = waypoint
		"boss":
			if boss and is_instance_valid(boss) and not (boss.rules and boss.rules.dead):
				boss.position = sites.site.arena_center
			_set_waypoint(sites.site.arena_center, false)

func waypoint_on() -> bool:
	return waypoint_node != null and waypoint_node.visible

## a chapter's scene in a mission with its own place is shot in the place itself, not on a shared set (stage.gd lays its
## sets on the region's ground, under the place)
func _scene(def: Dictionary, ids: Array, deg0: float) -> Array:
	if sites and sites.active() and SiteRunner.has_site(def):
		return _beats(ids, operator.position, deg0)
	return super(def, ids, deg0)

## a spot on the ground: on the mission's own place when it falls inside it
func _on_ground(p: Vector3) -> Vector3:
	if sites and sites.active():
		var q: Vector3 = sites.on_floor(p)
		if q != Vector3.INF:
			return q
	return super(p)

## the chapter's site (a terminal, a survive stand): the place's own point for the chapter
func _site(dist: float) -> Vector3:
	if sites and sites.active() and not quest.is_empty() and SiteRunner.has_site(quest):
		return sites.point(String(quest.id))
	return super(dist)

const DescentRun := preload("res://scripts/mission/descent.gd")

## after Mission 10 the story leaves Nexus through the fractured forest (the Fracture Descent, fd-02 to fd-07) before
## Chapter 2 opens in Eldergrove — the card hands over to it
func _descent_card(was: Array) -> void:
	if _card:
		_card.queue_free()
	_card = PanelContainer.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.position = Vector2(-200, -110)
	var v := VBoxContainer.new()
	_card.add_child(v)
	var t := Label.new()
	t.text = "CHAPTER %d COMPLETE — %s\n\nNEXT\nTHE FRACTURE DESCENT\nthe road out of Nexus" % [int(was[0]), String(was[1]).to_upper()]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var b := Button.new()
	b.text = "CONTINUE THE STORY"
	b.custom_minimum_size = Vector2(360, 48)
	b.pressed.connect(func(): _save(); roll_on.emit())
	v.add_child(b)
	var g := Button.new()
	g.text = "BACK TO THE CITY"
	g.custom_minimum_size = Vector2(360, 40)
	g.pressed.connect(func(): _save(); closed.emit())
	v.add_child(g)
	add_child(_card)

func _card_up() -> bool:
	return _card != null

func _chapter_of(def: Dictionary) -> Array:
	for m in _story().get("missions", []):
		if String(m.id) == String(def.get("mission", "")):
			return m.get("chapter", [1, "The Aftershock"])
	return [1, "The Aftershock"]

func _chapter_card(was: Array, now: Array, next_id: String) -> void:
	if _card:
		_card.queue_free()
	_card = PanelContainer.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.position = Vector2(-200, -110)
	var v := VBoxContainer.new()
	_card.add_child(v)
	var t := Label.new()
	t.text = "CHAPTER %d COMPLETE — %s\n\nCHAPTER %d\n%s" % [int(was[0]), String(was[1]).to_upper(), int(now[0]), String(now[1]).to_upper()]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var b := Button.new()
	b.text = "CONTINUE THE STORY"
	b.custom_minimum_size = Vector2(360, 48)
	b.pressed.connect(func():
		_card.queue_free()
		_card = null
		_begin(next_id))
	v.add_child(b)
	var g := Button.new()
	g.text = "BACK TO THE CITY"
	g.custom_minimum_size = Vector2(360, 40)
	g.pressed.connect(func(): _save(); closed.emit())
	v.add_child(g)
	add_child(_card)

## the whole main story done: the last card (the story ends here — no rolling back into the original set, owner Nov 24)
func _chapter_done() -> void:
	_set_waypoint(Vector3.ZERO, false)
	_objective.text = "The main story is complete."
	if _done_panel:
		return
	_done_panel = PanelContainer.new()
	_done_panel.set_anchors_preset(Control.PRESET_CENTER)
	_done_panel.position = Vector2(-190, -80)
	var v := VBoxContainer.new()
	_done_panel.add_child(v)
	var last: Array = _chapter_of(_quest_def(String(chapters[-1].id))) if not chapters.is_empty() else [1, "The Aftershock"]
	var t := Label.new()
	t.text = "CHAPTER %d — %s\nThe main story is complete.\nThe world is still unwritten." % [int(last[0]), String(last[1]).to_upper()]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var g := Button.new()
	g.text = "BACK TO THE CITY"
	g.custom_minimum_size = Vector2(340, 40)
	g.pressed.connect(func(): _save(); closed.emit())
	v.add_child(g)
	add_child(_done_panel)

## has the player finished the main story? (the crash-site door then opens the original story)
static func finished() -> bool:
	var f := FileAccess.open(AFTERSHOCK_SAVE, FileAccess.READ)
	if not f:
		return false
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d is Dictionary and String(d.get("current", "")) == ACT_END

## an old save standing in a mission the Canon Bible (Jan 2 2027) moved off the main story goes on to the next main
## mission after it, not back to the start
func _load() -> void:
	var was := ""
	var f := FileAccess.open(_save_path(), FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			was = String(d.get("current", ""))
	super()
	if was == "" or was == ACT_END or progress.current == was:
		return
	progress.current = resume_after(was, _quests())

## the first chapter of the first main mission whose old number comes after the save's ("A20C" -> Mission 21's first)
static func resume_after(was: String, quests: Array) -> String:
	var old := int(was.substr(1, was.length() - 2))
	for q in quests:
		if int(String(q.mission)) > old:
			return String(q.id)
	return ACT_END

## the next main-story mission to play ("" when the story is done)
static func next_mission() -> String:
	var f := FileAccess.open(AFTERSHOCK_SAVE, FileAccess.READ)
	if not f:
		return "02"
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		var cur := String(d.get("current", ""))
		if cur == ACT_END:
			return ""
		var mid := cur.substr(1, cur.length() - 2)   # "A07J" -> "07", "A100A" -> "100"
		# a save in a mission that left the main story (Canon Bible): the next main mission after it
		var ms: Array = data_of(AFTERSHOCK_DATA).get("missions", [])
		for m in ms:
			if String(m.id) == mid:
				return mid
		for m in ms:
			if int(String(m.id)) > int(mid):
				return String(m.id)
		return ""
	return "02"
