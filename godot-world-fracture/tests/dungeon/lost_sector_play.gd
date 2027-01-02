extends Node
## Lost sectors (dungeon/lost_sectors.gd, owner Jan 2 "Start": Destiny's lost sectors), headless:
##   godot --headless --path godot-world-fracture res://tests/dungeon/lost_sector_play.tscn   (ONLY=<land> for one land)
## Every land's sector is a playable dungeon (a real keeper, a boss room with its mechanic); in a few lands, walked as
## arrival_view.gd does: the hatch stands on dry ground off a place, isn't marked until found, is found within FIND_R
## (the profile, a LOST SECTOR marker, the land map's node with LAUNCH), ENTER at the hatch opens it and closing it puts
## you beside the hatch. Then one played through: the squads' room, the keeper, the relic (today's first clear always,
## then a chance). The profile and the save are put back as they were.
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const LS := preload("res://scripts/dungeon/lost_sectors.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Boss := preload("res://scripts/combat/boss.gd")
var ok := true
var v: Node = null

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(("ok   " if cond else "FAIL ") + name + (("  " + detail) if detail != "" else ""))

func _frames(n: int) -> void:
	var t := 0.0
	var k := 0
	while k < n or t < float(n) / 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1

func _clear_hostiles() -> void:
	for e in v.enemies.enemies:
		if e.target.alive():
			e.target.take(99999.0)
			e.target.down = INF

func _stand(at: Vector3, seconds: float) -> void:
	var t := 0.0
	while true:
		v.operator.position = at
		v.operator.velocity = Vector3.ZERO
		v._safe = at
		_clear_hostiles()
		for k in 10:
			await get_tree().process_frame
			t += get_process_delta_time()
		if t >= seconds:
			break

func _ready() -> void:
	var saved := Gear.profile_load().duplicate(true)
	var saved_gear := Gear.load_save().duplicate(true)
	# the rules: every land has one, each a real dungeon
	var lands := 0
	for m in LS.LANDS:
		var d := LS.dungeon(LS.sector_id(m))
		var st: Array = d.get("stages", [])
		if st.size() == 2 and String(st[0].kind) == "groups" and String(st[1].kind) == "boss" and not Boss.row(String(st[1].boss)).is_empty() and View.KNOW.has(String(st[1].mech)):
			lands += 1
		else:
			_check("%s's sector is a dungeon with a real keeper" % m, false, str(st))
	_check("all %d lands have a lost sector: the squads' room and a keeper" % LS.LANDS.size(), lands == LS.LANDS.size() and LS.LANDS.size() >= 20)
	_check("the dungeon view plays them", View.dungeon("ls-solara").get("name", "") == "The Sunken Causeway")
	var names := {}
	for m in LS.LANDS:
		names[String(LS.LANDS[m][0])] = true
	_check("each has its own name", names.size() == LS.LANDS.size())
	# in the lands
	var p := Gear.profile_load()
	p.erase("dungeons_found")
	Gear.profile_save(p)
	var only := OS.get_environment("ONLY")
	for m in (["solara", "neon-city", "frostspire", "wastelands"] if only == "" else [only]):
		var sid := LS.sector_id(m)
		var a := Arrival.new()
		a.region_id = m
		add_child(a)
		await _frames(3)
		var s: Dictionary = a.sector
		_check("%s: its lost sector stands in the land" % m, not s.is_empty() and String(s.get("id", "")) == sid)
		if s.is_empty():
			a.queue_free()
			continue
		var at: Vector3 = s.at
		_check("%s: on dry ground" % m, at.y > a.region.water_level() + 0.3, "at %s" % str(at))
		if not a.gate.is_empty():
			_check("%s: well away from the dungeon's gateway" % m, Vector2(at.x, at.z).distance_to(Vector2(a.gate.at.x, a.gate.at.z)) > 30.0)
		_check("%s: not marked before it's found" % m, not (s.seal as Node).is_in_group(NavMarkers.GROUP) and not Entrances.is_found(sid)
			and RegionMap.activities(m, Data.map(m)).filter(func(x): return String(x.act) == "lost").is_empty())
		var near := at + ((s.node as Node3D).transform.basis * Vector3(0, 0, 1)).normalized() * 15.0
		for k in 20:
			a.operator.position = Vector3(near.x, a.region.ground(near.x, near.z), near.z)
			a.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
		_check("%s: within %d m it's found and marked LOST SECTOR" % [m, int(LS.FIND_R)], Entrances.is_found(sid) and (s.seal as Node).is_in_group(NavMarkers.GROUP))
		var acts := RegionMap.activities(m, Data.map(m)).filter(func(x): return String(x.act) == "lost")
		_check("%s: the land's map shows it with LAUNCH" % m, acts.size() == 1 and String(acts[0].arg) == sid and String(acts[0].action) == "dungeon")
		for k in 10:
			a.operator.position = at
			a.operator.velocity = Vector3.ZERO
			await get_tree().process_frame
		_check("%s: at the hatch it offers ENTER" % m, a._sector_prompt)
		a.enter_sector()
		await _frames(3)
		_check("%s: ENTER opens the sector, the land asleep under it" % m, a.dungeon_view != null and String(a.dungeon_view.dungeon_id) == sid and not a.visible)
		if a.dungeon_view:
			a.dungeon_view.closed.emit()
		await _frames(3)
		var out: Vector3 = a.operator.position
		_check("%s: closing it puts you beside the hatch" % m, a.dungeon_view == null and a.visible and Vector2(out.x - at.x, out.z - at.z).length() < 8.0)
		a.queue_free()
		await _frames(2)
	# one played through
	v = View.new()
	v.dungeon_id = "ls-neon-city"
	v.autopilot = true
	add_child(v)
	await _frames(20)
	_check("The Dead Channel opens on its squads' room", v.stage == 0 and String(v._st().kind) == "groups" and v.groups.size() > 0)
	for g in v.groups:
		await _stand((g.at as Vector3) + Vector3(0, 0, 10.0), 0.4)
	await _stand(v.set_d.relay, View.RELAY_T + 0.8)
	_check("the squads cleared", v.cleared)
	await _frames(int(5.5 * 60))
	_check("the keeper waits: The Signal Thief", v.stage == 1 and v.boss != null, "stage %d" % v.stage)
	if v.boss:
		var e0 := (Gear.load_save().get("engrams", []) as Array).size()
		v.boss.rules.hit(v.boss.rules.hull_max * 3.0)
		await _frames(60)
		var engs: Array = Gear.load_save().get("engrams", [])
		var relic := engs.filter(func(x): return String(x.get("source", "")) == "Lost Sector")
		_check("the keeper falls, the sector is cleared", v.cleared)
		_check("today's first clear pays a relic (%d engrams new)" % (engs.size() - e0), v.relics == 1 and relic.size() == 1 and String(relic[0].rarity) == "exotic")
	# the relic's rule: the second clear the same day only by chance
	var pr := { "level": 10 }
	var gr := Gear.load_save().duplicate(true)
	var first := LS.relic_drop(gr, pr, "ls-solara", 0.99, 1, 100)
	var again := LS.relic_drop(gr, pr, "ls-solara", 0.99, 2, 100)
	var lucky := LS.relic_drop(gr, pr, "ls-solara", 0.1, 3, 100)
	var next_day := LS.relic_drop(gr, pr, "ls-solara", 0.99, 4, 101)
	_check("a relic: the day's first clear always, then %d%% of the time, and again the next day" % int(LS.RELIC_CHANCE * 100.0), not first.is_empty() and again.is_empty() and not lucky.is_empty() and not next_day.is_empty())
	Gear.profile_save(saved)
	Gear.save(saved_gear)
	print("Lost sector play: ", ok)
	get_tree().quit(0 if ok else 1)
