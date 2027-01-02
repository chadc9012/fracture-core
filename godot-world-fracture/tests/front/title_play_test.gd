extends Node
## The main menu (title.gd, owner Dec 1: "work on main menu"), headless: a first launch offers NEW OPERATOR, SETTINGS and
## ACCOUNT and no stand; with an operator the menu reads CONTINUE / STORY / DIRECTOR / GAME MODES / WORLD MAP / OPERATOR
## and the small row, each with its caption, the operator stands with their card, up / down walks the whole list and every
## item says its action; STORY names the next mission (Mission 01, the Fracture Descent between 10 and 11, the next one
## after) and main.gd's "story" lands in the main story over the street.
##   godot --headless --path godot-world-fracture res://tests/front/title_play.tscn
## Run it with its own XDG_DATA_HOME: it writes an operator and a profile.
const Main := preload("res://scripts/main.gd")
const Title := preload("res://scripts/front/title.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await _run()
	print("title play test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)

func _texts(t: Control) -> Array:
	return t.items.map(func(b): return String(b.text))

func _run() -> void:
	for f in ["user://character.json", "user://look.json", "user://profile.json", "user://quests.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# the first launch
	var t := Title.new()
	add_child(t)
	await _frames(2)
	if CharacterStore.exists():
		ok(false, "a clean user:// has no operator (run with its own XDG_DATA_HOME)")
	ok(_texts(t) == ["NEW OPERATOR", "SETTINGS", "ACCOUNT"], "first launch: NEW OPERATOR, SETTINGS, ACCOUNT (%s)" % str(_texts(t)))
	ok(t._frame == null and t._card == null, "no stand and no card before there is an operator")
	t.queue_free()
	await _frames(1)
	# an operator: the full menu
	var look := CharacterStore.default_look()
	look.name = "Kestrel"
	CharacterStore.save_look(look)
	var p := Gear.profile_load()
	p.m1_drop = false
	Gear.profile_save(p)
	t = Title.new()
	add_child(t)
	await _frames(3)
	ok(_texts(t) == ["CONTINUE", "STORY", "ATLAS", "GAME MODES", "WORLD MAP", "OPERATOR", "SETTINGS", "ACCOUNT", "NEW OPERATOR"], "the menu in order (%s)" % str(_texts(t)))
	var actions: Array = t.items.map(func(b): return String(b.get_meta("action", "")) if b.has_meta("action") else "")
	var heard: Array = []
	t.pressed.connect(func(a: String): heard.append(a))
	for b in t.items:
		(b as Button).pressed.emit()
	ok(heard == ["continue", "story", "director", "modes", "globe", "operator", "settings", "cloud", "new"], "every item says its action (%s)" % str(heard))
	var caps: Array = t.items.slice(0, 6).map(func(b): return String(b.get_meta("caption", "")))
	ok(caps.all(func(c): return c != "") and String(caps[0]).begins_with("Kestrel"), "each big item has its caption (%s)" % str(caps[0]))
	ok(String(caps[1]) == "Mission 01 · The Fracture", "STORY before the opening: Mission 01 (%s)" % String(caps[1]))
	ok(t._frame != null and t._model != null and t._card != null, "the operator stands, with their card")
	ok(t.items[0].has_focus(), "CONTINUE has the focus")
	var first: Button = t.items[0]
	var last: Button = t.items[t.items.size() - 1]
	ok(first.get_node(first.focus_neighbor_top) == last and last.get_node(last.focus_neighbor_bottom) == first, "up / down walk the whole list and wrap")
	t.queue_free()
	await _frames(1)
	# where the story picks up
	p = Gear.profile_load()
	p.m1_drop = true
	p.aftershock_done = ["02", "03", "04", "05", "06", "07", "08", "09", "10"]
	var qf := FileAccess.open("user://quests.json", FileAccess.WRITE)
	qf.store_string(JSON.stringify({ "current": "fd-02", "done": [] }))
	qf = null
	ok(Title.story_line(p).begins_with("The Fracture Descent"), "after Mission 10: the Fracture Descent (%s)" % Title.story_line(p))
	qf = FileAccess.open("user://quests.json", FileAccess.WRITE)
	qf.store_string(JSON.stringify({ "current": "done", "done": [] }))
	qf = null
	ok(Title.story_line(p).begins_with("Mission 11 · "), "then Mission 11 (%s)" % Title.story_line(p))
	p.aftershock_done = p.aftershock_done + ["11", "12", "13"]
	ok(Title.story_line(p) == "Mission 14 · Beneath the Burning Sky", "the next one by number and name (%s)" % Title.story_line(p))
	Gear.profile_save(p)
	# STORY from the real front door: the main story over the street
	var m := Main.new()
	add_child(m)
	await _frames(3)
	ok(m.title != null, "the title opens at startup")
	m._title_action("story")
	await _frames(6)
	ok(m.title == null and m.street != null, "STORY: the title closes and the street is there")
	ok(m._from_street != null and String(m._from_street.get_script().resource_path).ends_with("aftershock.gd"), "and the main story runs over it (%s)" % (m._from_street.get_script().resource_path if m._from_street else "nothing"))
