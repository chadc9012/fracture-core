extends SceneTree
## The rules of the forge, the hidden classes / techniques and the World Story (owner, Nov 29: Shangri-La Frontier,
## Overgeared, The Exiled Heavy Knight), headless:
##   godot --headless --path godot-world-fracture --script res://tests/progress/legend_rules_test.gd
## The real profile (user://profile.json) is backed up first and put back after.
const Gear := preload("res://scripts/gear/gear_store.gd")
const Forge := preload("res://scripts/progress/forge.gd")
const Feats := preload("res://scripts/progress/feats.gd")
const WorldStory := preload("res://scripts/progress/world_story.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Scenarios := preload("res://scripts/mission/scenarios.gd")

var failed := 0
var _keep: Variant = null

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_keep = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	_forge()
	_feats()
	_story()
	_grant()
	Feats.reset_live()
	if _keep == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		var f := FileAccess.open(Gear.PROFILE, FileAccess.WRITE)
		f.store_string(_keep)
	print("legend rules test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

# ------------------------------------------------------------------------------------------------ the forge
func _forge() -> void:
	var p := {}
	var known := Forge.known(p)
	ok(known.size() == 4, "four starter blueprints, all real (%s)" % str(known.map(func(b): return b.name)))
	var slots := {}
	for b in known:
		slots[String(b.slot)] = true
	ok(slots.has("melee") and slots.has("primary") and slots.has("helmet"), "a melee, a primary and a helmet among them")
	ok(Forge.blueprint("bp:nope").is_empty(), "an unknown blueprint is nothing")
	var exotic := ""
	for w in Gear.data().weapons:
		if String(w.rarity) == "exotic":
			exotic = String(w.id)
			break
	ok(Forge.blueprint("bp:" + exotic).is_empty(), "exotics can't be forged (they stay quest / boss / unique rewards)")
	# materials from payments
	var lines := Forge.reward(p, "boss", 0.99, 0)
	ok(Forge.mats(p, "alloy") == 4 and Forge.mats(p, "core") == 2 and Forge.mats(p, "shard") == 1, "a boss pays 4 alloy, 2 cores, a shard (%s)" % str(lines))
	var n0: int = (Forge.state(p).blueprints as Array).size()
	lines = Forge.reward(p, "unique", 0.0, 7)
	ok((Forge.state(p).blueprints as Array).size() == n0 + 1 and String(lines[-1]).begins_with("BLUEPRINT"), "a unique always drops a new blueprint (%s)" % String(lines[-1]))
	ok(Forge.mats(p, "filament") == 2, "and two Null Filaments")
	ok(Forge.reward(p, "shop", 0.0, 1).is_empty(), "shopping pays no materials")
	ok(Forge.salvage_kill(p, 0.5) == 0 and Forge.salvage_kill(p, 0.01) == 1, "a kill salvages alloy 12% of the time")
	# a strike
	var gear := Gear.fresh()
	var bp := String(known[1].id)
	var b := Forge.blueprint(bp)
	var res := Forge.strike(p, gear, bp, 150.0, "Kestrel", 0.99, false, "", 1000)
	ok(res.has("error") and String(res.error).contains("materials"), "no strike without the materials (%s needs %s)" % [String(b.name), str(b.cost)])
	for m in Forge.MATERIALS:
		Forge.give(p, m, 50)
	var items0: int = (gear.items as Array).size()
	var alloy0 := Forge.mats(p, "alloy")
	res = Forge.strike(p, gear, bp, 150.0, "Kestrel", 0.99, false, "", 1000)
	var it: Dictionary = res.get("item", {})
	ok(res.get("grade") == "standard" and int(it.power) == 145 and String(it.maker) == "Kestrel" and String(it.source) == "Forged", "a poor roll: a Standard, 5 under, the maker's name on it (%s, %d)" % [String(it.get("name")), int(it.get("power", 0))])
	ok((gear.items as Array).size() == items0 + 1 and Gear.equip(gear, String(it.id)), "it goes in the bag and can be worn")
	ok(Forge.mats(p, "alloy") == alloy0 - int(b.cost.get("alloy", 0)), "the materials are spent")
	res = Forge.strike(p, gear, bp, 150.0, "Kestrel", 0.0, false, "Dawnsplitter", 2000)
	it = res.get("item", {})
	ok(res.get("grade") == "legendary" and String(it.name) == "Dawnsplitter" and String(it.rarity) == "exotic" and int(it.power) == 180, "a Legendary: named by its maker, an exotic's perks, 30 over (%s, %d)" % [String(it.get("name")), int(it.get("power", 0))])
	ok(bool(res.first) and (Forge.state(p).firsts as Dictionary).has(bp), "the first Legendary of a blueprint is stamped for the world")
	res = Forge.strike(p, gear, bp, 150.0, "Kestrel", 0.0, false, "", 3000)
	ok(not bool(res.first) and String(res.item.name) == "Kestrel's " + String(b.name), "the second is not a first, and goes by its maker's name")
	var o := Forge.odds(p, false)
	var oc := Forge.odds(p, true)
	ok(absf(float(oc.legendary) - 3.0 * float(o.legendary)) < 1e-6, "a Null Filament triples the Legendary odds (%.3f → %.3f)" % [float(o.legendary), float(oc.legendary)])
	var f0 := Forge.mats(p, "filament")
	Forge.strike(p, gear, bp, 150.0, "Kestrel", 0.99, true)
	ok(Forge.mats(p, "filament") == f0 - 1, "and the filament is burned")
	ok(Forge.banner(it, {}).begins_with("WORLD FIRST"), "the maker's banner: WORLD FIRST")
	ok(Forge.banner(it, { "callsign": "SOMEONE" }).contains("SOMEONE"), "if somebody beat them to it, the banner names them")
	# the armour blueprint
	var abp := String(known[3].id)
	res = Forge.strike(p, gear, abp, 150.0, "Kestrel", 0.5)
	ok(String(res.item.get("set", "")) != "" and String(res.item.slot) == "helmet", "an armour blueprint forges a set piece (%s)" % String(res.item.name))
	# smithing level
	ok(Forge.level(p) == 2 and Forge.odds(p, false).legendary > 0.01, "five strikes is smithing level 2, and the odds climb")

# ------------------------------------------------------------------------------------------------ classes / techniques
func _feats() -> void:
	Feats.reset_live()
	var p := { "nex": 0, "xp": 0 }
	Feats._p = p
	ok(Feats.mods(p).hull == 1.0 and Feats.worn(p) == "", "nothing worn, nothing changed")
	# Iron Counter: ten parries in a row; a hit between resets the run
	for i in 9:
		Feats.note_parry()
	Feats.note_hit_taken()
	Feats.note_parry()
	ok(not Feats.has_tech(p, "iron-counter"), "nine parries and a hit don't do it")
	for i in 9:
		Feats.note_parry()
	ok(Feats.has_tech(p, "iron-counter") and float(Feats.mods(p).counter) == 2.5, "ten in a row unlock Iron Counter: a ×2.5 counter")
	var news := Feats.pending()
	ok(news.size() == 1 and String(news[0]).begins_with("HIDDEN TECHNIQUE · IRON COUNTER"), "and it is announced once (%s)" % str(news))
	# Bulwark: blocked 1,500, then a boss with no dodge
	Feats.note_boss_start("rift-hound")
	Feats.note_block(1600.0)
	Feats.note_dodge(1.0)
	Feats.note_hit_taken()
	Feats.note_boss_down("rift-hound")
	ok(not Feats.has_class(p, "bulwark"), "a boss cleared with a dodge doesn't open the Bulwark")
	Feats.note_boss_start("rift-hound")
	Feats.note_hit_taken()
	Feats.note_boss_down("rift-hound")
	ok(Feats.has_class(p, "bulwark") and Feats.worn(p) == "bulwark", "blocked 1,500 and no dodge through a boss: BULWARK, worn at once")
	ok(not Feats.has_tech(p, "clean-slate"), "it took a hit: no Clean Slate")
	var m := Feats.mods(p)
	ok(float(m.hull) == 1.5 and float(m.guard) == 2.0 and int(m.dodge) < 0 and float(m.speed) < 1.0, "the defective class: ×1.5 hull, ×2 guard, no dodge, slower")
	ok(absf(Feats.out_mult(m, 0.8, 300.0) - 1.18) < 1e-4, "and 6% damage for every 100 hull it carries (300 hull → ×1.18)")
	Feats.note_boss_start("harbinger")
	Feats.note_boss_down("harbinger")
	ok(Feats.has_tech(p, "clean-slate") and float(Feats.mods(p).shield_delay) < 1.0, "a boss that never touched you: Clean Slate")
	# Blade Dancer: three melee kills in four seconds
	Feats.note_kill("MELEE", false, 10.0)
	Feats.note_kill("MELEE", false, 12.0)
	Feats.note_kill("MELEE", false, 14.5)
	ok(not Feats.has_tech(p, "blade-dancer"), "three melee kills over 4.5 s: no")
	Feats.note_kill("FINISHER", false, 15.0)
	ok(Feats.has_tech(p, "blade-dancer"), "three inside 4 s (a finisher counts): Phantom Dancer")
	# Crown Shot / Deadeye: a headshot run; a body-shot kill breaks it
	for i in 7:
		Feats.note_kill("GUN", true, 20.0 + i)
	Feats.note_kill("GUN", false, 30.0)
	Feats.note_kill("GUN", true, 31.0)
	ok(not Feats.has_tech(p, "crown-shot"), "seven headshots then a body shot: the run is broken")
	for i in 8:
		Feats.note_kill("GUN", true, 40.0 + i)
	ok(Feats.has_tech(p, "crown-shot"), "eight in a row: Crown Shot")
	for i in 90:
		Feats.note_kill("GUN", true, 60.0 + i * 5.0)
	ok(Feats.has_class(p, "deadeye") and Feats.worn(p) == "bulwark", "a hundred headshots with a run of six: Deadeye — and the Bulwark stays worn")
	ok(Feats.wear(p, "deadeye") and float(Feats.mods(p).head) > 1.3 and not Feats.wear(p, "riftwalker"), "switch to an unlocked class, never to a locked one")
	# Riftwalker: kills soon after a dodge
	ok(not Feats.has_class(p, "riftwalker"), "kills nowhere near a dodge don't count toward the Riftwalker")
	for i in 25:
		Feats.note_dodge(500.0 + i * 10.0)
		Feats.note_kill("GUN", false, 501.5 + i * 10.0)
	ok(Feats.has_class(p, "riftwalker"), "25 kills within 2 s of a dodge: Riftwalker")
	# Last Stand: 10 s under 10% hull
	Feats.note_tick(6.0, 0.05, true)
	Feats.note_tick(0.1, 0.5, true)
	Feats.note_tick(6.0, 0.05, true)
	ok(not Feats.has_tech(p, "last-stand"), "the clock restarts when you heal over 10%")
	Feats.note_tick(4.5, 0.05, true)
	ok(Feats.has_tech(p, "last-stand") and absf(Feats.out_mult(Feats.mods(p), 0.1, 100.0) - 1.3) < 1e-4, "ten seconds at the edge: Last Stand (+30% under 20% hull)")
	# Siegebreaker
	for i in 30:
		Feats.note_kill("GRENADE", false, 900.0 + i * 10.0)
	ok(Feats.has_class(p, "siegebreaker"), "30 grenade kills: Siegebreaker")
	# Forgemaster: a Legendary
	var q := {}
	Feats.note_forge(q, true)
	ok(Feats.has_class(q, "forgemaster") and float(Feats.mods(q).legend) == 3.0, "a Legendary from your own anvil: the Forgemaster (×3 Legendary odds)")
	for i in 10:
		Feats.note_forge(q, false)
	ok(Feats.has_tech(q, "scrapheart"), "ten strikes: Scrapheart")
	# every class / technique has its words
	for id in Feats.CLASSES:
		ok(String(Feats.CLASSES[id].rumour) != "" and String(Feats.CLASSES[id].text) != "", "class %s: a rumour and its effect" % id)
	Feats.reset_live()

# ------------------------------------------------------------------------------------------------ World Story
func _story() -> void:
	var p := {}
	ok(WorldStory.stage(p) == 0 and WorldStory.contribute(p, "shop").is_empty(), "stage 0; shopping gives nothing")
	for i in 199:
		WorldStory.contribute(p, "boss")
	ok(WorldStory.given(p) == 995 and WorldStory.stage(p) == 0, "199 bosses: 995 points, still the first page")
	var lines := WorldStory.contribute(p, "boss")
	ok(WorldStory.stage(p) == 1 and lines.size() == 1 and String(lines[0]).contains("The Tides Answer"), "the 200th turns the page, told once (%s)" % str(lines))
	ok(WorldStory.contribute(p, "boss").is_empty(), "and not again")
	var anns := WorldStory.take(p, WorldStory.parse('{"points": 25000, "firsts": {"bp:x": {"callsign": "ACE", "at": 5}}}'), 100)
	ok(WorldStory.stage(p) == 3 and anns.size() == 2, "the world's total read from the web (25,000) turns pages II and III for everyone (%d told)" % anns.size())
	ok(WorldStory.legend_mult(p) == 1.25 and WorldStory.raid_mult(p) == 1.5, "II: Legendary odds +25%; III: raids pay half again the materials")
	ok(String(WorldStory.first_of(p, "bp:x").get("callsign", "")) == "ACE", "the forge's world-firsts come with it")
	ok(WorldStory.parse("nonsense").is_empty() and WorldStory.parse('{"x":1}').is_empty(), "a bad body is nothing")
	WorldStory.take(p, { "points": 70000 }, 200)
	ok(WorldStory.stage(p) == 4 and (p.get("titles", []) as Array).has(WorldStory.TITLE), "IV: everyone who gave carries the title")
	# scenarios gated on the World Story
	var gated: Array = Scenarios.SCENARIOS.filter(func(s): return (s.when as Dictionary).has("story"))
	ok(gated.size() >= 2, "unique scenarios that wait for the World Story (%d)" % gated.size())
	var s: Dictionary = gated[0]
	var ctx := _ctx_for(s)
	ctx.story = 0
	ok(not Scenarios.conditions_met({}, s, ctx), "%s: shut before its page" % String(s.name))
	ctx.story = int(s.when.story)
	ok(Scenarios.conditions_met({}, s, ctx), "%s: open once the world reaches it" % String(s.name))

func _ctx_for(s: Dictionary) -> Dictionary:
	var w: Dictionary = s.when
	var ctx := { "world": String((w.get("worlds", [""]) as Array)[0]), "hour": int((w.get("hours", [12, 13]) as Array)[0]), "alone": true, "hull": 0.6, "streak": 99, "still": 99.0, "poi_dist": {}, "spot_dist": {} }
	if w.has("weather"):
		ctx.weather = String(w.weather[0])
	if w.has("near"):
		ctx.poi_dist[String(w.near[0])] = 1.0
	if w.has("near_spot"):
		ctx.spot_dist[String(w.near_spot[0])] = 1.0
	if w.has("hull_below"):
		ctx.hull = float(w.hull_below) * 0.5
	return ctx

# ------------------------------------------------------------------------------------------------ the payment hub
func _grant() -> void:
	var p := { "nex": 0, "xp": 0 }
	var r := Progression.grant(p, "boss", 600, 400, "Rift Hound")
	var text := "\n".join(r.lines)
	ok(text.contains("SALVAGE") and Forge.mats(p, "shard") == 1, "a boss payment salvages materials (%s)" % text.replace("\n", " | "))
	ok(WorldStory.given(p) == 5, "and gives the World Story its share")
	ok(not String(r.lines[-1]).begins_with("SALVAGE") or not bool(r.leveled), "the level line still comes last")
