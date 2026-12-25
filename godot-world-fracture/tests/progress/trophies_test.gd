extends SceneTree
## Trophies (trophies.gd) and the unique encounters' armour (encounters.gd ENCOUNTER_SET): the list is PlayStation-shaped
## (one platinum, golds, silvers, bronzes), trophies pop from what the profile records and pay once, the platinum needs
## every other, and a first encounter clear hands over its whole armour set.

const Trophies := preload("res://scripts/progress/trophies.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	var l := Trophies.list()
	var grades := {}
	var ids := {}
	for t in l:
		grades[String(t[3])] = int(grades.get(String(t[3]), 0)) + 1
		ok(not ids.has(String(t[0])), "trophy ids are unique (%s)" % t[0])
		ids[String(t[0])] = true
	ok(int(grades.get("platinum", 0)) == 1 and int(grades.gold) >= 5 and int(grades.silver) >= 8 and int(grades.bronze) >= 12, "one platinum, golds, silvers, bronzes %s" % str(grades))
	ok(ids.has("chapter-1") and ids.has("chapter-10"), "every story chapter has one")
	# every encounter has an armour set, and the set exists
	for e in Encounters.all():
		var sid := String(Encounters.ENCOUNTER_SET.get(String(e.id), ""))
		ok(sid != "" and not Gear.armor_set(sid).is_empty(), "the %s has its armour set (%s)" % [e.id, sid])
	# a fresh profile earns nothing
	var p := { "xp": 0, "nex": 0, "level": 1 }
	var inv := Gear.fresh()
	ok(Trophies.sweep(p, inv).is_empty(), "nothing on a fresh profile")
	# story and level
	p.aftershock_done = ["1", "2", "10"]
	p.level = 12
	var got := Trophies.sweep(p, inv)
	ok(got.has("chapter-1") and got.has("level-10") and not got.has("chapter-2"), "Chapter 1 and level 10 pop (%s)" % str(got))
	var nex: int = p.nex
	ok(nex == Trophies.GRADE_NEX.bronze * 2, "they pay their Nex once (%d)" % nex)
	ok(Trophies.sweep(p, inv).is_empty() and int(p.nex) == nex, "and never twice")
	ok(Trophies.pending.size() == 2, "they wait for the pop-up")
	# an encounter's first clear: its armour set, all five pieces, and the trophies
	Gear.save(Gear.fresh())
	p.enc = []
	var lines := Encounters.clear(p, "dark-knight")
	var inv2 := Gear.load_save()
	var pieces := (inv2.items as Array).filter(func(it): return String(it.get("set", "")) == "null-sovereign")
	ok(pieces.size() == 5 and String(pieces[0].rarity) == "exotic", "the Dark Knight's first clear hands over the Null Sovereign set (%d pieces)" % pieces.size())
	ok(lines.any(func(s): return String(s).begins_with("ARMOUR")), "and says so (%s)" % str(lines))
	Encounters.clear(p, "dark-knight")
	inv2 = Gear.load_save()
	ok((inv2.items as Array).filter(func(it): return String(it.get("set", "")) == "null-sovereign").size() == 5, "a second clear doesn't repeat the set")
	got = Trophies.sweep(p, inv2)
	ok(got.has("dark-knight") and got.has("first-encounter") and got.has("first-set") and got.has("exotic-3"), "the encounter, set and exotic trophies pop (%s)" % str(got))
	# notes
	Gear.profile_save(p)
	Trophies.note("tennis_won")
	var p2 := Gear.profile_load()
	ok((p2.trophies as Dictionary).has("tennis-win"), "a tennis win, noted, pops its trophy through the save")
	# the platinum needs every other
	ok(not (p2.trophies as Dictionary).has("platinum"), "no platinum yet")
	var all := {}
	for t in l:
		if String(t[0]) != "platinum":
			all[String(t[0])] = 1
	p2.trophies = all
	ok(Trophies.sweep(p2, inv2).has("platinum") and (p2.titles as Array).has("Platinum Operator"), "every other trophy earns the platinum and its title")
	var scr: Control = preload("res://scripts/progress/trophy_popup.gd").screen(p2)
	ok(scr.get_child_count() == l.size() + 2, "the trophy screen lists them all")
	scr.free()
	print("trophies_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
