extends SceneTree
## The mission layer's rules (scripts/mission/ops.gd): every combat chapter of every story line gets a job — a fixer's
## contract, a mission type, champions, a modifier — the same job on every load, and a report that ranks and pays it.
##   godot --headless --path godot-world-fracture -s tests/mission/ops_test.gd
const Ops := preload("res://scripts/mission/ops.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}

func _init() -> void:
	# every combat chapter of every story line plans a job, story beats plan none
	var jobs := 0
	var beats := 0
	var bad: Array = []
	var types := {}
	for path in ["res://data/dialogue/aftershock.json", "res://data/dialogue/side_missions.json", "res://data/dialogue/unique_encounters.json"]:
		for m in _load(path).get("missions", []):
			for c in m.chapters:
				var w := String(c.get("world", m.get("world", "nexus")))
				var j := Ops.plan(c, String(m.id), w)
				if String(c.kind) in ["talk", "choice", "cutscene", "drive", "race"]:
					beats += 1
					if not j.is_empty():
						bad.append(String(c.id))
					continue
				if j.is_empty() or (j.brief as Array).size() < 4 or String(j.fixer) == "" or (j.bonuses as Array).size() != 2 or j.bonuses[0] == j.bonuses[1]:
					bad.append(String(c.id))
					continue
				jobs += 1
				types[String(j.type)] = true
				if j != Ops.plan(c, String(m.id), w):
					bad.append(String(c.id) + " (not stable)")
	ok(bad.is_empty() and jobs > 200, "%d combat chapters plan a job, %d story beats none%s" % [jobs, beats, "" if bad.is_empty() else ": " + str(bad.slice(0, 8))])
	ok(types.size() >= 8, "the jobs span the mission types: %s" % str(types.keys()))
	# the Descent's own quests and the Unique Scenarios ride the same planner
	var fd := Ops.plan({ "id": "fd-07", "kind": "core", "label": "Breach the Stitched Neon Core" }, "fd-07", "neon-city")
	ok(String(fd.type) == "defense" and String(fd.handle) == "ROOK", "fd-07 is a Defense job off Rook's board in Neon City")
	ok(String(fd.brief[1]).contains("breach the Stitched Neon Core"), "the brief names the chapter's own job: %s" % String(fd.brief[1]))
	var boss := Ops.plan({ "id": "A04C", "kind": "boss" }, "04", "nexus")
	ok(String(boss.type) == "assassination" and boss.approaches == ["netrun", "loud"], "a boss is an assassination with no stealth option")
	ok(Ops.plan({ "id": "x", "kind": "survive" }, "m", "nowhere").fixer == "The Broker", "a world with no fixer of its own gets the Broker")

	# champions and their counters
	ok(Ops.counters("barrier", { "ads": 1.0 }) and not Ops.counters("barrier", { "ads": 0.0 }), "a Barrier prime falls to a shot aimed down sights only")
	ok(Ops.counters("overload", { "kind": "MELEE" }) and not Ops.counters("overload", { "kind": "VOLT" }), "an Overload prime to a melee blow")
	ok(Ops.counters("unstoppable", { "kind": "GRENADE" }) and Ops.counters("unstoppable", { "frame": "SNIPER" }) and not Ops.counters("unstoppable", { "frame": "AUTO" }), "an Unstoppable to a grenade or a heavy frame")

	# modifiers
	ok(is_equal_approx(Ops.modifier_extra("VOLT", { "element": "VOLT" }), 0.5) and Ops.modifier_extra("VOLT", { "element": "NULL" }) == 0.0, "Volt Burn: arc hits land ×1.5, others unchanged")
	ok(Ops.modifier_extra("brawler", { "kind": "MELEE" }) == 1.0, "Brawler doubles melee")

	# rotations, A-A-B-C
	ok([1, 2, 3, 4, 5, 8].map(func(n): return Ops.rotation(n)) == ["A", "A", "B", "C", "A", "C"], "rotations run A-A-B-C")
	ok(Ops.plates_for("netrun") == Ops.PLATES - 1, "netrunning a boss takes a plate off the ward")

	# the report
	var job := { "type": "exterminate", "bonuses": ["no_deaths", "precision"] }
	var clean := { "deaths": 0, "heads": 7, "time": 120.0, "taken": 10.0, "approach": "ghost", "ghosted": true }
	var sc := Ops.score(job, clean, 100.0)
	ok(sc.rank == "S" and sc.met == ["no_deaths", "precision"], "a clean ghost run with both bonuses ranks S (%d)" % int(sc.points))
	var pay := Ops.payout(job, clean, 200, sc)
	ok(pay.fee == 50 + 60 + 70 and pay.chest == "boss", "and pays the ghost's +25%% and both bonuses, chest from the boss pool (%d)" % int(pay.fee))
	var messy := { "deaths": 3, "heads": 0, "time": 400.0, "taken": 400.0, "approach": "loud" }
	var sc2 := Ops.score(job, messy, 100.0)
	ok(sc2.rank == "C" and sc2.met.is_empty(), "three deaths and no bonuses rank C (%d)" % int(sc2.points))
	ok(Ops.payout(job, messy, 200, sc2).fee == 80, "LOUD still pays its +40%")
	var ghost_seen := clean.duplicate()
	ghost_seen.ghosted = false
	ok(Ops.payout(job, ghost_seen, 200, Ops.score(job, ghost_seen, 100.0)).fee == 130, "a GHOST run that was seen loses the stealth pay")

	# Destiny's read: ranks, elemental shields, engrams, the banner's Power, the boss mechanic
	ok(Ops.tier("elite", false) == "major" and Ops.tier("scout", false) == "minor" and Ops.tier("scout", true) == "champion", "minors, majors and primes by type")
	ok(Ops.shield_mult("VOLT", "VOLT") == Ops.SHIELD_MATCH and Ops.shield_mult("VOLT", "BALLISTIC") == Ops.SHIELD_OFF, "an Volt shield pops ×3 to Volt, takes less from the rest")
	ok(Ops.engram("minor", 0.5) == "" and Ops.engram("champion", 0.9) == "legendary" and Ops.engram("boss", 0.1) == "exotic", "ciphers by rank: minors rarely, primes always, a boss maybe Relic")
	ok(Ops.recommended_power("fd-07") == 135 and Ops.recommended_power("42") == 310, "the recommended Power climbs with the story")
	var mechs := {}
	for m in ["01", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12", "fd-07", "U03"]:
		mechs[Ops.boss_mechanic(m)] = true
	ok(mechs.has("plates") and mechs.has("motes") and mechs.has("crystals"), "bosses break their ward three ways: plates, banked motes, shot-out crystals (%s)" % str(mechs.keys()))
	print("ops: %d failed" % fails)
	quit(1 if fails else 0)
