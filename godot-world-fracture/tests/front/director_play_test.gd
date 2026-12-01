extends Node
## The Director (front/director.gd): the globe's ◆ DIRECTOR opens it over the world; DESTINATIONS shows the five systems,
## a system its destinations (only lands with an exported map), a destination its activities and the LAUNCH screen
## (recommended Power, today's modifiers, rewards); LAUNCH runs the activity in main.gd (a patrol stands you in the land);
## PLAYLISTS, STORY, CHARACTER and SYSTEM each list their cards; Back / ✕ close.
##   godot --headless --path godot-world-fracture res://tests/front/director_play.tscn
const Director := preload("res://scripts/front/director.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _texts(n: Node) -> Array:
	var out: Array = []
	for b in n.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	for l in n.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out

func _ready() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	if main.title:
		main._close_title()
	await _frames(2)
	var btn: Button = null
	for b in main.get_children():
		if b is Button and (b as Button).text == "◆ DIRECTOR":
			btn = b
	ok(btn != null, "the globe has ◆ DIRECTOR where the ☰ MENU was")
	btn.pressed.emit()
	await _frames(3)
	var d: Control = main.director
	ok(d != null and d.is_inside_tree(), "it opens the Director")
	ok(d.tab == "DESTINATIONS", "on DESTINATIONS")
	var systems: Array = d._body.find_children("*", "Button", true, false)
	ok(systems.size() == Director.SYSTEMS.size(), "five systems on the star chart (%d)" % systems.size())
	# open the Wilds: its destinations as cards
	d.system = "wilds"
	d._show("DESTINATIONS")
	await _frames(2)
	var cards: Array = d._body.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "" and b.custom_minimum_size.y >= 120)
	ok(cards.size() >= 2, "the Wilds opens on its destinations (%d cards)" % cards.size())
	# a destination's activities, then the LAUNCH screen
	d._destination_panel("veridan", Director.SYSTEMS[1], 120)
	await _frames(2)
	ok(d._launch_panel != null, "the Verdant Forest lists its activities")
	var t := " | ".join(_texts(d._launch_panel))
	ok(t.contains("SELECT AN ACTIVITY") and t.contains("BACK"), "with SELECT AN ACTIVITY and BACK")
	d._launch_screen({ "name": "PATROL · VERDANT FOREST", "kind": "PATROL", "desc": "Free roam.", "power": 120, "action": "patrol", "arg": "veridan" }, Color(0.5, 0.95, 0.55))
	await _frames(2)
	t = " | ".join(_texts(d._launch_panel))
	ok(t.contains("LAUNCH") and t.contains("RECOMMENDED POWER") and t.contains("MODIFIERS") and t.contains("REWARDS"), "the LAUNCH screen: Power, modifiers, rewards, LAUNCH")
	ok(Director.today_modifiers() == Director.today_modifiers() and Director.today_modifiers().size() == 2, "today's modifiers: two, the same all day (%s)" % str(Director.today_modifiers()))
	# every tab lists its cards
	for tb in ["PLAYLISTS", "STORY", "CHARACTER", "SYSTEM"]:
		d._show(tb)
		await _frames(2)
		var n: int = d._body.find_children("*", "Button", true, false).filter(func(b): return b.custom_minimum_size.y >= 120).size()
		ok(n >= 3, "%s lists %d cards" % [tb, n])
	# LAUNCH a patrol: the director goes and the land opens on foot
	d.go_launch("patrol", "veridan")
	await _frames(20)
	ok(main.director == null, "LAUNCH closes the Director")
	ok(main._travel != null and String(main._travel.region_id) == "veridan", "and the Verdant Forest patrol is up on foot")
	if main._travel:
		main._travel.closed.emit()
	await _frames(5)
	# ✕ closes
	main._open_director()
	await _frames(2)
	main.director.close()
	await _frames(2)
	ok(main.director == null, "✕ closes it")
	print("director play: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
