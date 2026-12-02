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
	ok(systems.size() == Director.SYSTEMS.size(), "five systems along the top of the world view (%d)" % systems.size())
	# Destiny's world view: the planet with the lands as nodes; a tap on one turns it to you and opens its card
	var wv: Control = d._body.get_child(0)
	ok(wv.lands.size() >= 15 and wv.lands.any(func(l): return l.id == "veridan"), "the lands on the world (%d)" % wv.lands.size())
	await _frames(4)
	var front: Array = wv.shown.filter(func(e): return e.front)
	ok(front.size() >= 3 and front.size() < wv.lands.size(), "the lands facing you are drawn, the far side hidden (%d of %d)" % [front.size(), wv.lands.size()])
	wv.select("frostspire")
	await get_tree().create_timer(0.9).timeout     # the turn takes 0.6 s
	await _frames(2)
	var fs: Array = wv.shown.filter(func(e): return e.id == "frostspire")
	var mid: Vector2 = wv._globe.get_meta("c")
	ok(fs.size() == 1 and fs[0].front and (fs[0].at as Vector2).distance_to(mid) < 12.0, "a tap turns Frostspire to the front (%s vs %s)" % [str(fs[0].at) if fs.size() else "none", mid])
	var cb: Array = wv._card.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(wv._card.visible and cb.has("◈  OPEN MAP") and cb.has("LAUNCH PATROL") and cb.has("ALL ACTIVITIES"), "its card: OPEN MAP, LAUNCH PATROL, ALL ACTIVITIES (%s)" % str(cb))
	var heard: Array = []
	var conns: Array = d.launch.get_connections()
	for c in conns:
		d.launch.disconnect(c.callable)       # (main.gd would leave the Director for the map)
	d.launch.connect(func(a, g): heard.append([a, g]), CONNECT_ONE_SHOT)
	for b in wv._card.find_children("*", "Button", true, false):
		if (b as Button).text == "◈  OPEN MAP":
			(b as Button).pressed.emit()
	for c in conns:
		d.launch.connect(c.callable)
	wv.close_card()
	ok(heard.size() == 1 and heard[0] == ["map", "frostspire"], "OPEN MAP opens the land's map (%s)" % str(heard))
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
	# PURSUITS: pick a bounty up off the board, finish it on its counter, turn it in
	var Bounties = load("res://scripts/progress/bounties.gd")
	var Gear = load("res://scripts/gear/gear_store.gd")
	var Progression = load("res://scripts/progress/progression.gd")
	var pf: Dictionary = Gear.profile_load()
	pf.erase("bounties")
	Gear.profile_save(pf)
	d._show("PURSUITS")
	await _frames(2)
	var b0: Dictionary = Bounties.board()[0]
	d._pick_up(String(b0.id))
	await _frames(2)
	pf = Gear.profile_load()
	ok(Bounties.held(pf).size() == 1, "PURSUITS: %s picked up off today's board" % String(b0.label))
	for i in int(b0.target):
		Progression.event(pf, String(b0.kind), 1)
	Gear.profile_save(pf)
	var nex0 := int(pf.get("nex", 0))
	var items0: int = int(Gear.load_save().next_id)     # a new piece takes the next id (bag or, when full, Postmaster)
	d._turn_in(String(b0.id))
	await _frames(2)
	pf = Gear.profile_load()
	ok(int(pf.get("nex", 0)) >= nex0 + int(b0.nex) and Bounties.held(pf).is_empty(), "finished and turned in: +%d Nex" % int(b0.nex))
	ok(int(Gear.load_save().next_id) > items0, "with its Legendary engram opened")
	ok(" | ".join(_texts(d._launch_panel)).contains("BOUNTY COMPLETE"), "BOUNTY COMPLETE shown")
	d._close_modal()
	# every tab lists its cards
	for tb in ["PLAYLISTS", "STORY", "PURSUITS", "CHARACTER", "SYSTEM"]:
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
