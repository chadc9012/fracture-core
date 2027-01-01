extends Node
## Destiny's launch screen on the land map (front/launch_card.gd; owner Dec 30 picked "Destiny launch screen"): LAUNCH on
## a mission's node opens the full card — the land's map as art, the title, the land, recommended Power against yours,
## the rewards (and today's modifiers for the story) — BACK leaves it without going; LAUNCH plays the travel, then the
## mission goes out on the map's `launch`. A landing's FAST TRAVEL still goes at once.
##   godot --headless --path godot-world-fracture res://tests/front/launch_card.tscn
const RegionMap := preload("res://scripts/region_map.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)

func _ready() -> void:
	var saved := Gear.profile_load()
	var p := saved.duplicate(true)
	p.side_done = []
	p.aftershock_done = []
	p.m1_drop = true
	Gear.profile_save(p)
	var fm: Control = RegionMap.new()
	add_child(fm)
	fm.size = get_viewport().get_visible_rect().size
	fm.show_map("neon-city")
	await _frames(2)
	var launched := []
	fm.launch.connect(func(a, g): launched.append([a, g]))
	var side: Array = fm._acts.filter(func(a): return a.act == "side" and a.arg == "V01")
	ok(side.size() == 1, "Neon City's map has the underworld's first job")
	if side.is_empty():
		get_tree().quit(1)
		return
	ok(int(side[0].power) > 0 and String(side[0].rewards).find("underworld") >= 0, "with a recommended Power and its rewards (%d · %s)" % [int(side[0].power), side[0].rewards])
	fm.show_panel(side[0])
	await _frames(1)
	var go: Button = null
	for b in fm.panel.find_children("*", "Button", true, false):
		if (b as Button).text == "LAUNCH":
			go = b
	ok(go != null, "the node's panel has LAUNCH")
	go.pressed.emit()
	await _frames(2)
	var card: Control = fm.launch_card
	ok(is_instance_valid(card), "LAUNCH opens the full launch card")
	ok(launched.is_empty(), "nothing launched yet")
	var t := _texts(card)
	ok(t.has("SMALL HOURS"), "its title (%s)" % [t.slice(0, 3)])
	ok(t.any(func(x): return String(x).begins_with("RECOMMENDED")), "recommended Power against yours")
	ok(t.any(func(x): return String(x).begins_with("REWARDS")), "the rewards")
	ok(t.has("NEON CITY") or t.any(func(x): return String(x).begins_with("NEON CITY")), "the land")
	ok(card.find_child("Art", true, false) != null and card.find_children("*", "TextureRect", true, false).size() >= 1, "the land's map as its art")
	# BACK: nothing goes
	(card.find_child("Back", true, false) as Button).pressed.emit()
	await _frames(3)
	ok(not is_instance_valid(card) and launched.is_empty(), "BACK closes it, nothing launched")
	# LAUNCH: the travel, then the mission
	fm.open_launch(side[0])
	await _frames(2)
	card = fm.launch_card
	(card.find_child("Launch", true, false) as Button).pressed.emit()
	await _frames(3)
	ok(card.travelling and card.find_child("Travel", true, false) != null, "LAUNCH: the travel plays")
	ok(_texts(card).has("TRAVELLING TO"), "TRAVELLING TO the land")
	ok(launched.is_empty(), "the mission waits for the travel")
	await get_tree().create_timer(2.3).timeout
	ok(launched.size() == 1 and launched[0] == ["side_one", "V01"], "then it goes (%s)" % [launched])
	ok(not is_instance_valid(card), "and the card is gone")
	# the story's node: modifiers too
	var st: Array = RegionMap.activities("thalassia", Data.map("thalassia")).filter(func(a): return a.act == "story")
	fm.show_map("thalassia")
	await _frames(2)
	var jobs: Array = load("res://scripts/mission/world_jobs.gd").jobs("thalassia", p, "22")
	var sj: Dictionary = {}
	for j in jobs:
		if j.kind == "story":
			sj = { "act": "story", "name": String(j.title), "x": (j.map as Vector2).x, "z": (j.map as Vector2).y, "action": "story", "arg": "22", "power": int(j.power), "desc": "The story goes on.", "rewards": "XP" }
	ok(not sj.is_empty() and int(sj.power) == 210, "Mission 22's recommended Power is the story's (%s)" % str(sj.get("power", "-")))
	if not sj.is_empty():
		fm.open_launch(sj)
		await _frames(2)
		ok(_texts(fm.launch_card).has("MODIFIERS"), "a story mission's card shows today's modifiers")
		fm.launch_card.queue_free()
	# a landing still goes at once
	launched.clear()
	var land: Dictionary = fm._acts.filter(func(a): return a.act == "landing")[0]
	fm.show_panel(land)
	await _frames(1)
	for b in fm.panel.find_children("*", "Button", true, false):
		if (b as Button).text in ["FAST TRAVEL", "TRAVEL IN FROM THE BORDER"]:
			(b as Button).pressed.emit()
	ok(launched.size() == 1 and launched[0][0] == "travel", "a landing's FAST TRAVEL still goes at once (%s)" % [launched])
	Gear.profile_save(saved)
	print("launch card: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
