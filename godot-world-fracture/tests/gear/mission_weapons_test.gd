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
	for r in MW.ORDER:
		var mid := String(r[0])
		var wid := String(r[1])
		if seen.has(wid) or not chapter_of.has(mid) or not rarity_of.has(wid):
			bad += 1
		seen[wid] = true
		var ch: int = chapter_of.get(mid, 0)
		per_chapter[ch] = int(per_chapter.get(ch, 0)) + 1
		if ch == prev_chapter and slot_of.get(wid, "") == prev_slot:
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
	ok(per_chapter.size() == 9 and per_chapter.values().all(func(n): return n >= 2 and n <= 3), "every one of the 9 chapters pays two or three")
	ok(MW.bonus("06") == 10 and MW.bonus("70") > MW.bonus("12") and MW.bonus("70") <= 50, "the last weapon is the strongest, within a boss drop's band")
	ok(MW.weapon_of("06") == "cat-phase-katana" and MW.mission_of("cat-solara-blade") == "70" and MW.weapon_of("07") == "", "lookups both ways")
	var d := Gear.fresh()
	var it := MW.grant(d, "06", 120.0)
	ok(not it.is_empty() and it.name == "Phase Katana" and it.slot == "melee" and int(it.power) == 130, "a first clear pays the weapon at operator power + 10")
	ok(MW.grant(d, "06", 120.0).is_empty() and MW.grant(d, "07", 120.0).is_empty(), "paid once, and a mission with none pays none")
	var n: int = d.items.size()
	var got := MW.backfill(d, ["06", "10", "12", "99"], 120.0)
	ok(got.size() == 2 and d.items.size() == n + 2 and MW.backfill(d, ["06", "10", "12"], 120.0).is_empty(), "the backfill pays only the earlier clears still missing")
	print("mission weapons test: %d failed" % failed)
	quit(failed)
