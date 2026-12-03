extends Node
## What Destiny's and The Exiled Heavy Knight's dungeons had that ours didn't (owner, Dec 2): an encounter chest at every
## stage clear, the recommended power and MASTER, the boss knowledge (learned once you've lived through a mechanic, told
## on every later run), the named guardian leading the gate guard, the triumphs (FLAWLESS / SWIFT / SECRETS, each paying
## once). The profile and the gear save are put back as they were at the end.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _open(id: String, kind: String, master := false) -> Control:
	var d: Dictionary = View.dungeon(id)
	var v := View.new()
	v.dungeon_id = id
	v.master = master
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
	p.erase("dungeon_codex")
	p.erase("dungeon_triumphs")
	Gear.profile_save(p)
	# power: later dungeons ask more, MASTER more again
	_check("the later dungeons ask more power, MASTER more again", View.rec_power("stormspire") > View.rec_power("arcology_vaults") and View.rec_power("arcology_vaults", true) == View.rec_power("arcology_vaults") + 30)
	var v := await _open("arcology_vaults", "gates")
	var lv: int = v.enemies.level
	v.queue_free()
	v = await _open("arcology_vaults", "gates", true)
	_check("MASTER: the foes come %d levels up" % View.MASTER_LEVELS, v.enemies.level == lv + View.MASTER_LEVELS)
	# the encounter chest
	var before := int(Gear.load_save().get("next_id", 1))
	v._clear()
	_check("a stage clear opens an encounter chest (a drop made)", int(Gear.load_save().get("next_id", 1)) == before + 1)
	v.queue_free()
	# the boss knowledge: unknown, lived through, then told on the next run
	v = await _open("arcology_vaults", "boss")
	_check("a boss never faced: nothing known", not v._known)
	v._on_operator_down()
	_check("downed by it: its mechanic is learned", (Gear.profile_load().get("dungeon_codex", {}) as Dictionary).has("archive"))
	v.queue_free()
	v = await _open("pressure-halls", "boss")      # a different dungeon, the same mechanic
	await _frames(30)
	_check("the next run (any dungeon with that mechanic) knows it and keeps it on the boss line", v._known and String(v._objective.text).contains("anchors"), String(v._objective.text))
	v.queue_free()
	# the guardian
	v = await _open("cinder-forge", "traverse")
	var gsq: Dictionary = v.squads[v.squads.size() - 1]
	v._wake_squad(gsq)
	var g = v.guardian
	_check("the gate guard is led by its named guardian, %dx the hull" % int(View.GUARDIAN_HULL), g != null and String(g.get_meta("guardian", "")) == "Slagwright" and is_equal_approx(g.target.hp, g.target.max_hp) and g.target.max_hp > 0.0)
	v._refresh()
	_check("its bar on the objective", String(v._objective.text).contains("SLAGWRIGHT"))
	v.queue_free()
	# the triumphs
	v = await _open("temple-echoes", "boss")
	v._from_start = true
	v.downs = 0
	v.run_t = 100.0
	v.secrets_total = 2
	v.secrets_found = 2
	var nex0 := int(Gear.profile_load().get("nex", 0))
	var lines: String = v._award_triumphs()
	var tr: Dictionary = View.triumphs("temple-echoes")
	_check("FLAWLESS, SWIFT and SECRETS earned and kept", tr.get("flawless", false) and tr.get("swift", false) and tr.get("secrets", false), lines)
	_check("each paid once", int(Gear.profile_load().get("nex", 0)) - nex0 >= 3 * View.TRIUMPH_NEX)
	var nex1 := int(Gear.profile_load().get("nex", 0))
	v.downs = 1
	var lines2: String = v._award_triumphs()
	_check("a second run pays nothing new, a down misses FLAWLESS this time (kept from before)", int(Gear.profile_load().get("nex", 0)) == nex1 and lines2.contains("✗ FLAWLESS") and View.triumphs("temple-echoes").get("flawless", false))
	v.queue_free()
	await _frames(2)
	Gear.profile_save(saved_p)
	Gear.save(saved_g)
	print("Dungeon gaps play: ", ok)
	get_tree().quit(0 if ok else 1)
