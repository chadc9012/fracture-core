extends RefCounted
## The story's weapon rewards (Nov 28: "a balanced mission-by-mission assignment for the 22 weapon rewards that cannot currently
## be earned"). The catalogue's 22 mission and quest weapons that no mission paid are handed out one by one over the nine
## chapters of the main story (data/dialogue/aftershock.json; re-spread Jan 2 2027 over the Canon Bible's ten chapters, first Dec 6 over the owner's seven
## chapters), each on the FIRST clear of its mission only:
##  - the four epics come first (Chapters 1-2), the eighteen exotics after, and the power they land at climbs with the story
##    (operator power + 10..16 for the epics, +20 rising to +49 for the exotics, so the last one is never worse than a boss drop)
##  - three a chapter, four in the last (3/3/3/3/3/3/4), in the region's own flavour where it lands (the Tidebreaker beneath
##    Thalassia, Sunder of Pyrrath on the Obsidian Reach, the Staff of the Deepmind in the Hall of Witnesses...)
##  - melee and primary alternate, so a chapter never hands over two of the same slot back to back: 13 melee, 9 primary
## Idempotent: the item id `quest-<catalogue id>` is the key, so a save that already holds one is never paid again, and
## `backfill` pays any earlier clear's weapon a save is missing. Pure (a Dictionary in and out), so tests/gear can run it headless.

const Gear := preload("res://scripts/gear/gear_store.gd")

## [mission, catalogue weapon id], in story order: two or three for each of the Canon Bible's ten chapters (Jan 2 2027,
## tools/campaign/canon.py), the same weapons in the same order as before, re-spread so the last chapters pay too
const ORDER := [
	["06", "cat-phase-katana"], ["08", "cat-skyline-longbow"], ["10", "cat-sunforged-blade"],
	["12", "cat-resonance-staff"], ["16", "cat-fracture-edge"],
	["19", "cat-echo-lance"], ["25", "cat-core-crusher"],
	["28", "cat-staff-of-the-deepmind"], ["40", "cat-dawnbreaker-katana"],
	["43", "cat-starfall-edge"], ["52", "cat-aether-rifle"],
	["55", "cat-tidebreaker-maul"], ["63", "cat-tidebreaker"],
	["75", "cat-bow-of-the-fractured-sun"], ["88", "cat-solara-spear"],
	["103", "cat-sunder-of-pyrrath"], ["112", "cat-fracture-core-shard"],
	["116", "cat-solara-blade"], ["124", "cat-whisper-of-solara"],
	["129", "cat-sunpillar"], ["130", "cat-worldsplitter"], ["137", "cat-reality-shift-carbine"],
]

## the twelve campaign exotics, paid by the Fracture Descent's chapters and the story bosses' first kills: [key, weapon, power bonus]
const EXTRA := [
	["fracture-commander", "cat-light-of-solara", 20], ["siege-beast", "cat-thunder-lord", 22],
	["fd-02", "cat-lightbringer", 24], ["fd-03", "cat-eclipse-smg", 26], ["fd-04", "cat-doombringer", 28],
	["fd-05", "cat-soulpiercer", 30], ["fd-06", "cat-dominator", 32], ["fd-07", "cat-worldbreaker", 34],
	["archive-warden", "cat-silent-horizon", 38], ["ascendant-construct", "cat-ashfang", 40], ["vael-turog", "cat-gravity-lance", 42], ["severant-final", "cat-world-ender", 48],
]

## pays a Descent chapter's or a story boss's exotic (first time only: the item id is the key); returns the item or {}
static func grant_extra(d: Dictionary, key: String, op_power: float) -> Dictionary:
	for r in EXTRA:
		if String(r[0]) == key:
			return _pay(d, String(r[1]), op_power + float(r[2]), "Story · %s" % key)
	return {}

## a Unique's own weapon (Vyrak's Fang): power +60 over the operator's, once
static func grant_unique(d: Dictionary, weapon_id: String, op_power: float) -> Dictionary:
	return _pay(d, weapon_id, op_power + 60.0, "A Unique, slain")

## the catalogue id a mission pays, or "" for none
static func weapon_of(mission: String) -> String:
	for r in ORDER:
		if String(r[0]) == mission:
			return String(r[1])
	return ""

## the mission that pays a catalogue weapon, or ""
static func mission_of(weapon_id: String) -> String:
	for r in ORDER:
		if String(r[1]) == weapon_id:
			return String(r[0])
	return ""

static func _index(mission: String) -> int:
	for i in ORDER.size():
		if String(ORDER[i][0]) == mission:
			return i
	return -1

static func _def(weapon_id: String) -> Dictionary:
	for w in Gear.data().get("weapons", []):
		if String(w.id) == weapon_id:
			return w
	return {}

## how far above the operator's own power the weapon lands: the epics +10..16, the exotics +20 rising to +49
static func bonus(mission: String) -> int:
	var i := _index(mission)
	if i < 0:
		return 0
	return 10 + 2 * i if i < 4 else 20 + int(round(1.7 * float(i - 4)))

static func has(d: Dictionary, weapon_id: String) -> bool:
	for it in d.get("items", []):
		if String(it.get("id", "")) == "quest-" + weapon_id:
			return true
	return false

## pays a mission's weapon into the bag unless it is already there; returns the item, or {} (no weapon / already held)
static func grant(d: Dictionary, mission: String, op_power: float) -> Dictionary:
	var wid := weapon_of(mission)
	if wid == "":
		return {}
	return _pay(d, wid, op_power + float(bonus(mission)), "Story · Mission %s" % mission)

static func _pay(d: Dictionary, wid: String, power: float, source: String) -> Dictionary:
	if has(d, wid):
		return {}
	var w := _def(wid)
	if w.is_empty():
		return {}
	var it := { "id": "quest-" + wid, "name": w.name, "slot": w.slot, "element": w.element, "frame": str(w.get("frame", "")), "cls": str(w.get("cls", "")),
		"rarity": w.rarity, "power": int(clampf(power, 80.0, 500.0)), "level": 1, "source": source }
	d.items.append(it)
	return it

## every cleared mission's weapon the bag is missing (saves that cleared missions before this existed); returns the items added
static func backfill(d: Dictionary, done: Array, op_power: float) -> Array:
	var out: Array = []
	for r in ORDER:
		if done.has(String(r[0])):
			var it := grant(d, String(r[0]), op_power)
			if not it.is_empty():
				out.append(it)
	return out
