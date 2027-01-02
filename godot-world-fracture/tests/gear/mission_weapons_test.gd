extends SceneTree
## The story's weapon rewards, headless (Nov 28): the 22 mission and quest weapons that nothing paid are handed out over the
## main story's nine chapters (scripts/gear/mission_weapons.gd). Checks: every one is paid exactly once, by a real story mission,
## from the catalogue; the epics come first and the power climbs; a chapter never pays two of one slot in a row; granting is
## idempotent; the backfill pays the earlier clears a save is missing.
##   godot --headless --path godot-world-fracture --script res://tests/gear/mission_weapons_test.gd
## Prints "mission weapons test: N failed".

const Gear := preload("res://scripts/gear/gear_store.gd")
const MW := preload("res://scripts/gear/mission_weapons.gd")
const STORY := "res://data/dialogue/aftershock.json"
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORY))
	var chapter_of := {}
	for m in story.missions:
		chapter_of[String(m.id)] = int(m.chapter[0])
	ok(MW.ORDER.size() == 22, "22 weapons are assigned")
	var seen := {}
	var per_chapter := {}
	var rarity_of := {}
	var slot_of := {}
	for w in Gear.data().weapons:
		rarity_of[String(w.id)] = String(w.rarity)
		slot_of[String(w.id)] = String(w.slot)
	var prev_slot := ""
	var prev_chapter := 0
	var last_bonus := -1
	var epics_done := false
	var bad := 0
	# the slots a chapter pays (with 9 primaries for 10 chapters, a chapter may pay two melee weapons; Canon Bible, Jan 2 2027)
	var slots_in := {}
	for r in MW.ORDER:
		var c0: int = chapter_of.get(String(r[0]), 0)
		if not slots_in.has(c0):
			slots_in[c0] = {}
		slots_in[c0][String(slot_of.get(String(r[1]), ""))] = true
	for r in MW.ORDER:
		var mid := String(r[0])
		var wid := String(r[1])
		if seen.has(wid) or not chapter_of.has(mid) or not rarity_of.has(wid):
			bad += 1
		seen[wid] = true
		var ch: int = chapter_of.get(mid, 0)
		per_chapter[ch] = int(per_chapter.get(ch, 0)) + 1
		if ch == prev_chapter and slot_of.get(wid, "") == prev_slot and (slots_in[ch] as Dictionary).size() > 1:
			bad += 1
		prev_chapter = ch
		prev_slot = String(slot_of.get(wid, ""))
		if rarity_of.get(wid, "") == "epic":
			if epics_done:
				bad += 1
		else:
			epics_done = true
		var b := MW.bonus(mid)
		if b <= last_bonus:
			bad += 1
		last_bonus = b
	ok(bad == 0, "each weapon once, by a real story mission, epics first, slots alternate, power climbs")
	var chapters := {}
	for m in story.missions:
		chapters[int(m.chapter[0])] = true
	ok(per_chapter.size() == chapters.size() and per_chapter.values().all(func(n): return n >= 2 and n <= 4), "every one of the %d chapters pays two to four" % chapters.size())
	ok(MW.bonus("06") == 10 and MW.bonus("137") > MW.bonus("12") and MW.bonus("137") <= 50, "the last weapon is the strongest, within a boss drop's band")
	ok(MW.weapon_of("06") == "cat-phase-katana" and MW.mission_of("cat-reality-shift-carbine") == "137" and MW.weapon_of("07") == "", "lookups both ways")
	var d := Gear.fresh()
	var it := MW.grant(d, "06", 120.0)
	ok(not it.is_empty() and it.name == "Phase Katana" and it.slot == "melee" and int(it.power) == 130, "a first clear pays the weapon at operator power + 10")
	ok(MW.grant(d, "06", 120.0).is_empty() and MW.grant(d, "07", 120.0).is_empty(), "paid once, and a mission with none pays none")
	var n: int = d.items.size()
	var got := MW.backfill(d, ["06", "10", "12", "99"], 120.0)
	ok(got.size() == 2 and d.items.size() == n + 2 and MW.backfill(d, ["06", "10", "12"], 120.0).is_empty(), "the backfill pays only the earlier clears still missing")
	# the twelve campaign exotics: each once, from the Descent chapters and the story bosses, none twice over the 22 above
	var all_ids := {}
	for r in MW.ORDER:
		all_ids[String(r[1])] = true
	var xbad := 0
	for r in MW.EXTRA:
		if all_ids.has(String(r[1])) or not rarity_of.has(String(r[1])) or rarity_of[String(r[1])] != "exotic":
			xbad += 1
		all_ids[String(r[1])] = true
	ok(MW.EXTRA.size() == 12 and xbad == 0, "12 more exotics, none shared with the 22")
	var xi := MW.grant_extra(d, "fd-02", 120.0)
	ok(not xi.is_empty() and xi.name == "Lightbringer" and int(xi.power) == 144 and MW.grant_extra(d, "fd-02", 120.0).is_empty() and MW.grant_extra(d, "fd-99", 120.0).is_empty(), "a Descent chapter pays its exotic once")
	var quests := 0
	for w in Gear.data().weapons:
		if (String(w.via) == "quest" or String(w.via) == "mission") and not all_ids.has(String(w.id)):
			quests += 1
	ok(quests == 0, "every mission and quest weapon in the catalogue now has a source")
	var fang := MW.grant_unique(d, "cat-vyrak-s-fang", 120.0)
	ok(not fang.is_empty() and fang.name == "Vyrak's Fang" and int(fang.power) == 180 and MW.grant_unique(d, "cat-vyrak-s-fang", 120.0).is_empty(), "the Unique's weapon is paid once")
	var Weapons := preload("res://scripts/combat/weapons.gd")
	ok(Weapons.item_perks("drop-1", "AUTO", "exotic", "Skitter")[0] == "tempest" and Weapons.item_perks("drop-9", "AUTO", "exotic", "Hush")[0] == "devour", "named exotics carry their own signature perk")
	print("mission weapons test: %d failed" % failed)
	quit(failed)
