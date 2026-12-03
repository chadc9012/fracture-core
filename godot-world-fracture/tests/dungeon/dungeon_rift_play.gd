extends Node
## Solo Leveling's dungeon ideas in ours (owner, Dec 3: "add features from solo leveling anime as well"; our own names):
## rift RANKS E to S, the CRIMSON RIFT (sealed in: no LEAVE until the boss falls, the world red, foes up), BINDING a
## fallen guardian or boss as a shade (and the shades walking beside you next run, never on a course), the RIFT BREAK (a
## found dungeon left uncleared three days spills its squad round its way in; a clear quiets it). Profile and gear are put
## back as they were.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _open(id: String, kind: String, crim := 0) -> Control:
	var d: Dictionary = View.dungeon(id)
	var v := View.new()
	v.dungeon_id = id
	v.force_crimson = crim
	for i in d.stages.size():
		if String(d.stages[i].kind) == kind:
			v.stage = i
			break
	v.autopilot = true
	add_child(v)
	await _frames(3)
	return v

func _ready() -> void:
	var saved_p := Gear.profile_load().duplicate(true)
	var saved_g := Gear.load_save().duplicate(true)
	var p := Gear.profile_load()
	p.erase("shades")
	Gear.profile_save(p)
	_check("ranks run E (the first) to S (the last)", View.rank("arcology_vaults") == "E" and View.rank("stormspire") == "S" and View.rank("cinder-forge") == "A")
	# crimson
	var v := await _open("glacial-crevasse", "gates", 0)
	var lv: int = v.enemies.level
	v.queue_free()
	v = await _open("glacial-crevasse", "traverse", 1)
	var red := false
	for n in v.world.get_children():
		if n is WorldEnvironment:
			red = (n as WorldEnvironment).environment.fog_light_color.r > 0.4 and (n as WorldEnvironment).environment.fog_light_color.g < 0.2
	_check("a crimson rift: sealed (no LEAVE), its world red, foes %d levels up" % View.CRIMSON_LEVELS, v.crimson and not v._leave.visible and red and v.enemies.level == lv + View.CRIMSON_LEVELS)
	v.queue_free()
	# binding
	v = await _open("arcology_vaults", "boss", 0)
	v.bind_chance = 0.0
	v._offer_bind("The Hollow", "brute")
	for k in View.BIND_TRIES:
		v.try_bind()
	_check("three failed tries: the shade slips away", v._bind.is_empty() and View.shades_kept().is_empty())
	v.bind_chance = 1.0
	v._offer_bind("Archive Warden", "elite")
	_check("a binding that takes: the shade is yours", v.try_bind() and String(View.shades_kept()[0].name) == "Archive Warden")
	v._offer_bind("Sandbound Warden", "brute")
	v.try_bind()
	v.queue_free()
	v = await _open("temple-echoes", "gates", 0)
	var s: Array = v.shades
	_check("next run your shades rise beside you: your team, following you", s.size() == View.SHADES_MAX and s.all(func(e): return e.team == 1 and e.has_meta("squad")), str(s.map(func(e): return e.get_meta("shade"))))
	v.queue_free()
	v = await _open("temple-echoes", "traverse", 0)
	_check("but not on a course (they'd walk off its tops)", v.shades.is_empty())
	v.queue_free()
	# the rift break
	p = Gear.profile_load()
	var f: Dictionary = p.get("dungeons_found", {})
	var now := Time.get_unix_time_from_system()
	f["arcology_vaults"] = { "map": "solara", "x": 0.0, "z": 0.0, "t": now - 3600.0 }
	p["dungeons_found"] = f
	Gear.profile_save(p)
	_check("found an hour ago: no break yet", not Entrances.break_due("arcology_vaults"))
	_check("left three days: it breaks", Entrances.break_due("arcology_vaults", now + Entrances.BREAK_S))
	p = Gear.profile_load()
	p.dungeons_found["arcology_vaults"]["t"] = now - Entrances.BREAK_S - 60.0
	Gear.profile_save(p)
	var a := Arrival.new()
	a.region_id = "solara"
	add_child(a)
	await _frames(3)
	_check("out in Solara its squad has spilled round the way in", a.breakers.size() == Entrances.BREAK_SQUAD.size() and a.gate.get("breaking", false))
	a.queue_free()
	Entrances.cleared("arcology_vaults")
	_check("a full clear quiets it", not Entrances.break_due("arcology_vaults"))
	await _frames(2)
	Gear.profile_save(saved_p)
	Gear.save(saved_g)
	print("Dungeon rift play: ", ok)
	get_tree().quit(0 if ok else 1)
