extends Node
## Living shopkeepers and the people's lives (owner, Nov 28, "more like Shangri-La Frontier"): the rules first
## (merchants.gd — prices by how well they know you, the day's stock, the one haggle a day, the usual, the regulars'
## item, outfits from Jade, buffs that last and apply to the mission operator; street_life.gd — every tie is between
## real people), then on the Nexus avenue at 10:00 through main.gd: Samuel walks over to Rosa's counter and they talk in
## speech bubbles you overhear, Rosa greets you in passing once you're friends, and TALK → BROWSE sells you a coffee
## that leaves you caffeinated. Saves are restored afterwards.
##   godot --headless --path godot-world-fracture res://tests/npc/street_life_play.tscn
const Main := preload("res://scripts/main.gd")
const Memory := preload("res://scripts/npc/memory.gd")
const People := preload("res://scripts/npc/people.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const Life := preload("res://scripts/npc/street_life.gd")
const MissionPlayer := preload("res://scripts/mission/player.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
var fails := 0
var _saved := {}

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	for p in [Gear.PROFILE, Memory.PATH, Gear.PATH, CharacterStore.PATH]:
		var f := FileAccess.open(p, FileAccess.READ)
		_saved[p] = f.get_as_text() if f else null
	_rules()
	await _street()
	for p in _saved:
		if _saved[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var w := FileAccess.open(p, FileAccess.WRITE)
			w.store_string(_saved[p])
	print("street life play test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)

func _rules() -> void:
	var day := "2026-11-28"
	var s := Memory.blank()
	# who keeps a counter, and every one is a real person whose shift is "work" somewhere
	for id in Merchants.SHOPS:
		var p := People.by_id(id)
		ok(not p.is_empty(), "%s keeps a counter and is one of the people" % id)
		var works := false
		for b in p.get("schedule", []):
			works = works or String(b[3]) == "work"
		ok(works, "%s has a shift at work to sell in" % id)
	ok(Merchants.open_at("rosa", 10.0) and not Merchants.open_at("rosa", 22.0), "Rosa's counter is open on her shift, shut after")
	# counters across the map: Neon, the Sports District, the arcade and the airports (Nov 29)
	ok(Merchants.SHOPS.size() >= 13, "%d people keep a counter" % Merchants.SHOPS.size())
	ok(Merchants.open_at("zahra", 12.0) and People.city_of("zahra") == "SOL", "Zahra sells in the Solara terminal at noon")
	ok(Merchants.open_at("brann", 9.0) and Merchants.open_at("leilani", 20.0) and Merchants.open_at("tasha", 15.0), "Brann, Leilani and Tasha keep theirs open on shift")
	var zp := { "nex": 100 }
	var zr := Merchants.buy(Memory.blank(), "zahra", "mint-tea", "2026-11-29", zp, 1000)
	ok(bool(zr.ok) and int(zp.nex) == 92 and int(zp.buffs.buzz) > 1000, "mint tea from Zahra: 8 Nex, and it perks you up (%s)" % String(zr.line))
	# prices go with how well they know you
	ok(Merchants.cost(100, -10) == 120 and Merchants.cost(100, 10) == 100 and Merchants.cost(100, 40) == 90 and Merchants.cost(100, 70) == 80, "wary +20 %, acquaintance list price, friend −10 %, close friend −20 %")
	var names: Array = Merchants.wares(s, "rosa", day).map(func(w): return String(w.id))
	ok(names.has("flat-white") and not names.has("cortado"), "the regulars' cortado stays under the counter for strangers")
	Memory.person(s, "rosa").affinity = 65
	names = Merchants.wares(s, "rosa", day).map(func(w): return String(w.id))
	ok(names.has("cortado"), "…and comes out for a close friend")
	Memory.person(s, "rosa").affinity = 10
	# buying: Nex, the stock, the usual, the first sale of the day warms them
	var prof := { "nex": 100 }
	var r := Merchants.buy(s, "rosa", "flat-white", day, prof, 1000)
	ok(bool(r.ok) and int(prof.nex) == 86 and Merchants.left(s, "rosa", "flat-white", day) == 7, "a flat white: −14 Nex, seven left today (%s)" % str(r))
	ok(Memory.affinity(s, "rosa") > 10, "the first sale of the day warms Rosa to you (%d)" % Memory.affinity(s, "rosa"))
	ok(Merchants.pitch(s, "rosa", day).begins_with("The usual? Flat white"), "she remembers: \"%s\"" % Merchants.pitch(s, "rosa", day))
	ok(int(prof.buffs.buzz) == 1000 + 20 * 60, "the coffee leaves you caffeinated for 20 minutes")
	var a := Merchants.active(prof, 1100)
	ok(is_equal_approx(float(a.run), 1.12) and float(a.max_hp) == 0.0 and (a.labels as Array).size() == 1, "caffeinated: runs 12 %% faster (%s)" % str(a.labels))
	ok(Merchants.active(prof, 1000 + 21 * 60).labels.is_empty(), "and it wears off")
	for i in 7:
		Merchants.buy(s, "rosa", "flat-white", day, { "nex": 999 }, 1000)
	r = Merchants.buy(s, "rosa", "flat-white", day, { "nex": 999 }, 1000)
	ok(not bool(r.ok) and String(r.line).contains("Sold out"), "eight a day: the ninth is sold out")
	ok(Merchants.left(s, "rosa", "flat-white", "2026-11-29") == 8, "tomorrow she's restocked")
	r = Merchants.buy(s, "theo", "stew", day, { "nex": 999 }, 1000)
	ok(not bool(r.ok), "Theo won't sell his stew to someone he hardly knows")
	r = Merchants.buy(s, "theo", "tacos", day, { "nex": 5 }, 1000)
	ok(not bool(r.ok) and String(r.line).contains("short"), "short of Nex: no sale (%s)" % String(r.line))
	# the haggle: once a day, the day's answer stands
	var h1 := Merchants.haggle(s, "lin", day)
	var h2 := Merchants.haggle(s, "lin", day)
	ok(Merchants.haggled(s, "lin", day) in ["yes", "no"] and bool(h1.ok) == bool(h2.ok), "one haggle a day; asking again gets the same answer")
	var s2 := Memory.blank()
	ok(bool(Merchants.haggle(s2, "lin", day).ok) == bool(h1.ok), "the day's answer is the day's (a fresh save can't re-roll it)")
	ok(Merchants.haggle_odds(Memory.blank(), "lin") > Merchants.haggle_odds(Memory.blank(), "marcus"), "warm Lin gives a deal more easily than gruff Marcus")
	var s3 := Memory.blank()
	s3.shops["lin"] = { "date": day, "sold": {}, "haggle": "yes" }
	var dd: Dictionary = Merchants.wares(s3, "lin", day).filter(func(w): return String(w.id) == "dan-dan")[0]
	ok(int(dd.cost) == Merchants.cost(22, 0, true) and int(dd.cost) < 22, "a deal takes 15 %% off the day's prices (%d)" % int(dd.cost))
	# Jade's outfits off the gear catalogue
	var gear := Gear.fresh()
	var jp := { "nex": 5000 }
	r = Merchants.buy(Memory.blank(), "jade", "casual", day, jp, 1000, gear)
	ok(bool(r.ok) and "casual" in gear.outfits and gear.outfit == "casual" and int(jp.nex) == 5000 - 500, "Jade sells you the Casual outfit and you wear it (%s)" % String(r.line))
	# buffs on the mission operator: the strongest health bonus and the fastest run in force
	var bp := {}
	Merchants.give(bp, "fed", 30, 1000)
	Merchants.give(bp, "plated", 30, 1000)
	Merchants.give(bp, "buzz", 10, 1000)
	var op = MissionPlayer.new()
	var got := Merchants.apply_to(op, bp, 1060)
	ok(op.max_hp == 130.0 and op.hp == 130.0 and is_equal_approx(op.run_mult, 1.12), "in a mission: plated (+30 health, the bigger of the two) and caffeinated (%s)" % str(got.labels))
	op.free()
	# street_life: every tie is between real people, every exchange has lines by both or one of them
	for t in Life.TIES:
		ok(not People.by_id(String(t[0])).is_empty() and not People.by_id(String(t[1])).is_empty() and (t[3] as Array).size() > 0, "%s & %s (%s)" % [t[0], t[1], t[2]])
	var ex := Life.exchange(Life.tie("rosa", "samuel"), 0)
	ok(String(ex[0][0]) == "samuel" and String(ex[1][0]) == "rosa", "an exchange resolves who says what")
	ok(Life.short("Officer Dana Kim") == "Officer Kim" and Life.short("Rosa Delgado") == "Rosa", "names said the way people say them")
	var gs := Memory.blank()
	ok(Life.pass_line(gs, "rosa", "warm", "Ash", 9.0) == "", "strangers let you pass")
	Memory.person(gs, "rosa").met = true
	Memory.person(gs, "rosa").affinity = 40
	ok(Life.pass_line(gs, "rosa", "warm", "Ash", 9.0) == "Hey, Ash!", "a friend calls your name")
	# every line they say to each other and over their counters is voiced, in the speaker's own voice
	# (tools/dump_street_life.gd → data/dialogue/street_life.json → tools/make_voices.py)
	var Lines = load("res://scripts/cinema/lines.gd")
	var sl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/street_life.json"))
	var unvoiced: Array = []
	for l in sl.lines:
		var lid := String(Lines.find(String(l.speaker), String(l.text)))
		if lid == "" or not ResourceLoader.exists(String(Lines.path(lid))):
			unvoiced.append(l.id)
	ok(sl.lines.size() > 100 and unvoiced.is_empty(), "all %d street and counter lines are voiced%s" % [sl.lines.size(), "" if unvoiced.is_empty() else ": not " + str(unvoiced.slice(0, 5))])
	ok(Lines.find("SAMUEL ADEYEMI", "Rosa, the usual, if you would.") != "", "Samuel's line to Rosa is found by his name and words")

func _street() -> void:
	CharacterStore.save_look(CharacterStore.default_look())
	Gear.profile_save({ "xp": 0, "nex": 500, "level": 3 })
	Memory.save_state(Memory.blank())
	var m: Control = Main.new()
	add_child(m)
	await _frames(3)
	m._title_action("continue")
	await _frames(6)
	var st: Control = m.street
	ok(st != null and st.npcs != null, "the Nexus street has its named people")
	if st == null or st.npcs == null:
		return
	# the avenue's real street furniture (Poly Haven, ph_props.gd; owner Dec 3)
	var ph_n := 0
	for x in st.find_children("*", "Node3D", true, false):
		if x.has_meta("file") and String(x.get_meta("file")) in ["fire_hydrant", "metal_trash_can", "exterior_aircon_unit", "water_manhole_cover", "security_camera_01"]:
			ph_n += 1
	ok(ph_n >= 15, "the avenue has its Poly Haven hydrants, cans, air-con units, cameras and manholes (%d)" % ph_n)
	var n: Node3D = st.npcs
	n.hour_override = 10.0
	for id in n.npcs.keys():
		n.npcs[id].mover.queue_free()
	n.npcs.clear()
	n._schedule()
	await _frames(2)
	ok(n.npcs.has("rosa") and n.npcs.has("samuel"), "10:00 — Rosa at the café, Samuel sitting out by the apartments")
	var rosa: Node3D = n.npcs["rosa"].mover
	var samuel: Node3D = n.npcs["samuel"].mover
	for i in 30:
		n._step_one(n.npcs["rosa"], 0.1)
		n._step_one(n.npcs["samuel"], 0.1)
	st.operator.position = rosa.position + Vector3(2.0, 0, 3.0)
	# their lives: Samuel walks over to Rosa's counter and they talk
	for k in n._tie_last.keys():
		n._tie_last.erase(k)
	n._chat_cool = 0.0
	var started := false
	var walked := false
	var said: Array = []
	for i in 1600:
		n.step(0.05)
		if not n.chats.is_empty():
			started = true
			var c: Dictionary = n.chats[0]
			if String(c.stage) == "talk" and samuel.position.distance_to(rosa.position) < 3.0:
				walked = true
		for id in ["rosa", "samuel"]:
			if n.npcs.has(id) and n.npcs[id].bubble.visible and not said.has(n.npcs[id].bubble.text):
				said.append(n.npcs[id].bubble.text)
		if started and n.chats.is_empty():
			break
		if i % 10 == 0:
			await get_tree().process_frame
	ok(started, "Rosa and Samuel strike up a conversation")
	ok(walked, "Samuel walks over to her counter to talk (%.1f m apart)" % samuel.position.distance_to(rosa.position))
	ok(said.size() >= 2, "you overhear it in speech bubbles: %s" % str(said))
	ok(n.chats.is_empty() and n.npcs["samuel"].chat.is_empty(), "and when it's done they go back to their day")
	# they talk about you: Rosa knows you as a customer; Samuel walks over and the talk turns to the Operator, and as
	# you walk up she says so
	Memory.person(n.state, "rosa").met = true
	(Memory.person(n.state, "rosa").log as Array).append("bought flat white")
	ok(Life.gossip_topic(n.state, "rosa") == "customer", "Rosa remembers you as a customer")
	ok(Life.gossip_topic(Memory.blank(), "rosa") == "", "someone who's never met you has nothing to say about you")
	n.gossip_always = true
	for k in n._tie_last.keys():
		n._tie_last.erase(k)
	n._chat_cool = 0.0
	n.npcs["samuel"].chat = {}
	n.npcs["rosa"].chat = {}
	n.chats.clear()
	st.operator.position = rosa.position + Vector3(2.0, 0, 3.0)
	var heard: Array = []
	var gossiped := false
	for i in 1600:
		n.step(0.05)
		if not n.chats.is_empty() and String(n.chats[0].get("about_you", "")) == "rosa":
			gossiped = true
		for id in ["rosa", "samuel"]:
			if n.npcs[id].bubble.visible and not heard.has(n.npcs[id].bubble.text):
				heard.append(n.npcs[id].bubble.text)
		if gossiped and n.chats.is_empty():
			n.step(0.05)
			break
		if i % 10 == 0:
			await get_tree().process_frame
	ok(gossiped and heard.any(func(t): return String(t).contains("Operator")), "the talk turns to you: %s" % str(heard))
	ok(String(n.npcs["rosa"].bubble.text) == Life.SPEAK_OF, "and as you stand there: \"%s\"" % n.npcs["rosa"].bubble.text)
	n.gossip_always = false
	# Rosa greets you in passing once you're friends
	var me := String(CharacterStore.load_look().get("name", "Operator"))
	Memory.person(n.state, "samuel").met = true
	Memory.person(n.state, "rosa").met = true
	Memory.person(n.state, "rosa").affinity = 40
	n.npcs["rosa"].greet_cool = 0.0
	n.npcs["rosa"].bubble_t = 0.0
	n._me = ""
	st.operator.position = rosa.position + Vector3(1.5, 0, 1.0)
	n.step(0.05)
	ok(n.npcs["rosa"].bubble.visible and String(n.npcs["rosa"].bubble.text).contains("Hey"), "a friend says hello as you pass: \"%s\"" % n.npcs["rosa"].bubble.text)
	Memory.save_state(n.state)
	# TALK → BROWSE → buy a flat white
	n.talk("rosa")
	await _frames(2)
	var labels: Array = n._panel.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	var browse := labels.filter(func(t): return String(t).begins_with("Browse"))
	ok(browse.size() == 1, "on shift, Rosa's conversation offers her counter (%s)" % str(browse))
	ok(labels.filter(func(t): return String(t).begins_with("About Samuel")).size() == 1, "and you can ask her about Samuel")
	n._browse("rosa")
	await _frames(2)
	var wares: Array = n._panel.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	ok(wares.filter(func(t): return String(t).begins_with("Flat white")).size() == 1 and wares.has("Any chance of a deal?"), "the counter lists her wares and a haggle (%d buttons)" % wares.size())
	ok(String((n._panel.find_child("Head", true, false) as Label).text).contains("500 Nex"), "with your Nex on show")
	n._buy("rosa", "flat-white")
	await _frames(2)
	var prof := Gear.profile_load()
	ok(int(prof.nex) == 500 - Merchants.cost(14, Memory.affinity(n.state, "rosa") - 2) or int(prof.nex) < 500, "she takes the Nex (%d left)" % int(prof.nex))
	ok(prof.has("buffs") and int(prof.buffs.get("buzz", 0)) > int(Time.get_unix_time_from_system()), "and you walk away caffeinated")
	ok(String((n._panel.find_child("Say", true, false) as Label).text).contains("Heart in the foam"), "she hands it over in her own words")
	n._close()
	# the rain on them: umbrellas up, the ones without step in under the awnings, someone says what they think of it
	if n.npcs["samuel"].umbrella:
		n.npcs["samuel"].umbrella.queue_free()
		n.npcs["samuel"].umbrella = null   # Samuel left his at home today
	n.rain_amount = func() -> float: return 1.0
	n.step(0.05)
	ok(n.npcs["samuel"].sheltering, "Samuel, sitting out with no umbrella, gets up to shelter")
	var umbs: Array = n.npcs.values().filter(func(x): return x.umbrella != null)
	ok(not umbs.is_empty() and umbs.all(func(x): return x.umbrella.visible), "in the rain the umbrellas open (%d of %d people carry one)" % [umbs.size(), n.npcs.size()])
	var shelter: Array = n.npcs.values().filter(func(x): return x.sheltering)
	var should: Array = n.npcs.values().filter(func(x): return x.umbrella == null and x.activity in ["sit", "shop", "wait", "play"] and not x.leaving)
	ok(shelter.size() == should.size(), "everyone off duty without an umbrella heads for the awnings (%d)" % shelter.size())
	for x in shelter:
		ok(absf(x.goal.x) > 10.0 or not x.path.is_empty(), "%s walks in toward the shopfronts" % x.p.name)
	var rosa_n = n.npcs["rosa"]
	rosa_n.rain_cool = 0.0
	rosa_n.bubble_t = 0.0
	rosa_n.chat = {}
	st.operator.position = rosa_n.mover.position + Vector3(2, 0, 2)
	n.step(0.05)
	ok(Life.RAIN_LINES.warm.has(String(rosa_n.bubble.text)), "Rosa says what she thinks of it: \"%s\"" % rosa_n.bubble.text)
	n.rain_amount = func() -> float: return 0.0
	n.step(0.05)
	ok(umbs.all(func(x): return not x.umbrella.visible) and n.npcs.values().all(func(x): return not x.sheltering), "when it stops the umbrellas close and they go back to their day")
	# packing up: Rosa says goodbye as her shift ends, if you're near
	rosa_n.bubble_t = 0.0
	n.hour_override = 15.5   # between her café shift and the mall: she goes
	n._schedule()
	ok(rosa_n.leaving and String(rosa_n.bubble.text) == Life.close_line("warm"), "at the end of her shift Rosa packs up: \"%s\"" % rosa_n.bubble.text)
	# off shift, no counter
	n.hour_override = 21.0
	n._schedule()
	ok(not Merchants.open_at("rosa", 21.0), "at nine at night Rosa's counter is shut")
