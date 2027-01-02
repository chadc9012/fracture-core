extends RefCounted
## Trophies, PlayStation-style (owner, Dec 25: "trophies and rewards for game like Playstation"): bronze, silver and gold
## for the story's ten chapters, the unique encounters, the arsenal and the armour, the city and its activities, the
## operator's body — and one PLATINUM for earning every other trophy. A trophy pays when it pops (Nex, and the rarer ones a
## title), and some are hidden until earned (story spoilers, the Uniques nobody is told exist).
##
## They are kept in the profile (`trophies`: id -> unix time earned) and checked from what the profile and the inventory
## already record, so nothing has to be wired at each place a thing happens: `sweep` runs whenever the profile is saved
## (gear_store.gd `profile_save`) and on the trophy screen. A few counts the saves don't keep (matches won, workouts done)
## are noted with `note(stat)` (profile `stats`). Newly earned trophies wait in `pending` for the pop-up (trophy_popup.gd).

const Gear := preload("res://scripts/gear/gear_store.gd")
const Skills := preload("res://scripts/sports/operator_skills.gd")

const GRADE_NEX := { "bronze": 500, "silver": 1500, "gold": 5000, "platinum": 25000 }
const GRADE_COLOR := { "bronze": Color(0.8, 0.5, 0.28), "silver": Color(0.78, 0.8, 0.84), "gold": Color(1.0, 0.82, 0.3), "platinum": Color(0.7, 0.85, 1.0) }

## the story's chapters (the Canon Bible, tools/campaign/canon.py, Jan 2 2027): the mission that closes each
## (Chapter 10's finale, The Last Boundary, is still to be written: The Authorization Origin closes it until then)
const CHAPTERS := [
	[1, "The Awakening", "10"], [2, "The War Beyond the Seal", "16"], [3, "Echoes of the Fallen", "25"],
	[4, "The Origin of the Signal", "40"], [5, "The World That Answers", "52"], [6, "The World Responds", "70"],
	[7, "The Unwritten Beginning", "88"], [8, "The First Keeper", "112"], [9, "The Dominion of the Unnamed", "124"],
	[10, "The Convergence", "200"],
]
const STORY_LAST := "200"

## [id, name, description, grade, hidden, rule, arg, title]
##   rule: chapter (arg: chapter number) · story_all · enc (arg: encounter id) · enc_count (arg: n) · title_claim · level (arg)
##         · sets (arg: complete armour sets) · set_one (arg: set id) · exotics (arg) · weapons (arg) · nex (arg) · stat (arg:
##         [stat, n]) · skill (arg: [skill, level]) · skills_max
static func list() -> Array:
	var out: Array = []
	for c in CHAPTERS:
		var n: int = c[0]
		var grade := "gold" if n == 10 else ("silver" if n in [5, 9] else "bronze")
		out.append(["chapter-%d" % n, "Chapter %d: %s" % [n, c[1]], "Finish Chapter %d of the Fracture Descent." % n, grade, n > 1, "chapter", n, ""])
	out.append_array([
		["the-last-unnamed", "The Last Unnamed", "Finish the Fracture Descent: every chapter, every main mission.", "gold", true, "story_all", 0, "The Last Witness"],
		# the unique encounters
		["first-encounter", "Something Out There", "Defeat your first unique encounter.", "bronze", false, "enc_count", 1, ""],
		["six-encounters", "Hunter of Legends", "Defeat six unique encounters.", "silver", false, "enc_count", 6, ""],
		["all-encounters", "Nothing Left Unseen", "Defeat every unique encounter in the world.", "gold", false, "enc_count", 22, "Legend Hunter"],
		["dark-knight", "Last Oath Broken", "Defeat the Dark Knight in the Wastelands.", "silver", false, "enc", "dark-knight", ""],
		["drowned-monarch", "The Court Adjourns", "Defeat the Drowned Monarch beneath Thalassia.", "silver", false, "enc", "drowned-monarch", ""],
		["hollow-saint", "False Saints", "Find the real Hollow Saint and defeat it.", "silver", false, "enc", "hollow-saint", ""],
		["rime-alpha", "Top of the Food Chain", "Hunt down the Rime Alpha in Frostspire.", "bronze", false, "enc", "rime-alpha", ""],
		["red-ronin", "Steel Against Steel", "Win the duel with the Red Ronin.", "bronze", false, "enc", "red-ronin", ""],
		["vaelith", "The Dragon Remembers", "Face Vaelith, the dragon who remembers.", "silver", false, "enc", "vaelith", ""],
		["abyssal-leviathan", "Into the Deep", "Defeat the Abyssal Leviathan.", "silver", false, "enc", "abyssal-leviathan", ""],
		["iron-behemoth", "Scrap Metal", "Bring down the Iron Behemoth.", "bronze", false, "enc", "iron-behemoth", ""],
		["unbroken-glass", "Hold the Song", "Detune the pylons and defeat the Unbroken Glass in Solara.", "bronze", false, "enc", "unbroken-glass", ""],
		["system-core", "Hard Reset", "Defeat the System Core beneath Thalassia.", "bronze", false, "enc", "system-core", ""],
		["hollow-colossus", "Let Sleeping Giants", "Wake and defeat the Hollow Colossus in the Crater.", "silver", false, "enc", "hollow-colossus", ""],
		["exiled-architect", "Break the Blueprint", "Solve the Exiled Architect's trial your own way.", "silver", false, "enc", "exiled-architect", ""],
		["verdant-sovereign", "Crown of the Grove", "Defeat the Verdant Sovereign at the Elder Tree.", "bronze", false, "enc", "verdant-sovereign", ""],
		["black-market-phantom", "Off the Map", "Run down the Black Market Phantom.", "bronze", false, "enc", "black-market-phantom", ""],
		["clockwork-saint", "Borrowed Time", "Defeat the Clockwork Saint in the Frostspire temple.", "silver", false, "enc", "clockwork-saint", ""],
		["eternal-huntress", "Prey No More", "Survive the Mistwood and defeat the Eternal Huntress.", "silver", false, "enc", "eternal-huntress", ""],
		["gale-regent", "Calm After the Storm", "Bring the Gale Regent down from the clouds above Skyhaven.", "silver", false, "enc", "gale-regent", ""],
		["lightweaver", "Loose Threads", "Defeat the Lightweaver on Skywatch Hill.", "silver", false, "enc", "lightweaver", ""],
		["vault-warden", "Promise Kept", "Release the Vault Warden beneath the Shattered Reefs.", "silver", false, "enc", "vault-warden", ""],
		["last-dispatcher", "End of Shift", "Retire the Last Dispatcher at the Nexus Drive Hub.", "silver", false, "enc", "last-dispatcher", ""],
		["the-hush", "Heard", "Answer the Hush beneath the Frostveil relay and defeat it.", "silver", false, "enc", "the-hush", ""],
		["king-beneath", "Long Live the King", "Defeat the King Beneath the City.", "bronze", false, "enc", "king-beneath", ""],
		["vyrak", "Sky Sovereign", "Slay the Sky Sovereign. Nobody was told it exists.", "gold", true, "enc", "vyrak", ""],
		["world-claim", "The Whole World Knows", "Be the one operator in the world to claim a unique encounter.", "gold", true, "title_claim", 0, ""],
		# the operator
		["level-10", "Operator", "Reach operator level 10.", "bronze", false, "level", 10, ""],
		["level-30", "Veteran", "Reach operator level 30.", "silver", false, "level", 30, ""],
		["level-50", "Paragon", "Reach operator level 50.", "gold", false, "level", 50, "Paragon"],
		["nex-100k", "Deep Pockets", "Hold 100,000 Nex at once.", "bronze", false, "nex", 100000, ""],
		# the arsenal and the armour
		["first-set", "Matching Set", "Own every piece of one armour set.", "bronze", false, "sets", 1, ""],
		["five-sets", "Wardrobe of War", "Own every piece of five armour sets.", "silver", false, "sets", 5, ""],
		["encounter-relic", "Worn by No One Else", "Own a unique encounter's armour set.", "silver", false, "set_family", "encounter", ""],
		["exotic-3", "Exotic Taste", "Own three exotic pieces.", "bronze", false, "exotics", 3, ""],
		["arsenal-25", "Arsenal", "Own 25 different weapons.", "silver", false, "weapons", 25, ""],
		# the city and its activities
		["tennis-win", "Game, Set, Match", "Win a tennis match at the Sunset Tennis Club.", "bronze", false, "stat", ["tennis_won", 1], ""],
		["volley-win", "Sand in Your Shoes", "Win a beach volleyball match at Sunset Beach.", "bronze", false, "stat", ["volley_won", 1], ""],
		["boat-race-win", "Wake Maker", "Win the Sunset Sprint, the buoy race off Sunset Beach.", "bronze", false, "stat", ["boat_race_won", 1], ""],
		["skate-goals", "Concrete Wave", "Tick every goal in one session at the Concrete Tide skatepark.", "bronze", false, "stat", ["skate_all_goals", 1], ""],
		["hoops-win", "Nothing but Net", "Win a game of basketball in the arena.", "bronze", false, "stat", ["hoops_won", 1], ""],
		["gym-10", "Regular", "Finish ten workouts at Iron Pulse.", "bronze", false, "stat", ["workouts", 10], ""],
		["stamina-max", "Iron Lungs", "Train your stamina to 100.", "silver", false, "skill", ["stamina", 100], ""],
		["strength-max", "Iron Pulse", "Train your strength to 100.", "silver", false, "skill", ["strength", 100], ""],
	])
	out.append(["platinum", "World Fracture", "Earn every other trophy.", "platinum", false, "platinum", 0, "Platinum Operator"])
	return out

static var pending: Array = []     # [{id, name, grade, nex, title}] — earned, not yet shown

static func by_id(id: String) -> Array:
	for t in list():
		if String(t[0]) == id:
			return t
	return []

static func earned(p: Dictionary) -> Dictionary:
	if not (p.get("trophies") is Dictionary):
		p["trophies"] = {}
	return p.trophies

## the story's main missions finished (profile `aftershock_done`) and the encounters cleared (encounters.gd)
static func _done(p: Dictionary, mission: String) -> bool:
	return (p.get("aftershock_done", []) as Array).has(mission)

static func _enc_done(p: Dictionary) -> Array:
	var out: Array = []
	for k in p.get("enc", []):
		var s := String(k)
		if s.begins_with("enc-done:"):
			out.append(s.get_slice(":", 2))
	return out

## complete armour sets owned (in the bag, worn, the vault or the Postmaster); `family` narrows to one armour family's ids
static func _complete_sets(inv: Dictionary, only: Array = []) -> int:
	var have := {}
	for where in ["items", "vault", "postmaster"]:
		for it in inv.get(where, []):
			var s := String((it as Dictionary).get("set", ""))
			if s != "" and (only.is_empty() or only.has(s)):
				if not have.has(s):
					have[s] = {}
				have[s][String(it.slot)] = true
	var n := 0
	for s in have:
		if (have[s] as Dictionary).size() >= 5:
			n += 1
	return n

static func _count_items(inv: Dictionary, f: Callable) -> int:
	var seen := {}
	for where in ["items", "vault", "postmaster"]:
		for it in inv.get(where, []):
			if f.call(it):
				seen[String(it.get("name", it.get("id", "")))] = true
	return seen.size()

## whether a trophy's rule is met now
static func met(t: Array, p: Dictionary, inv: Dictionary) -> bool:
	var arg = t[6]
	match String(t[5]):
		"chapter":
			for c in CHAPTERS:
				if int(c[0]) == int(arg):
					return _done(p, String(c[2]))
			return false
		"story_all":
			return _done(p, STORY_LAST)
		"enc":
			return _enc_done(p).has(String(arg))
		"enc_count":
			return _enc_done(p).size() >= int(arg)
		"title_claim":
			for title in p.get("titles", []):
				if String(title).begins_with("Claimer of"):
					return true
			return false
		"level":
			return int(p.get("level", 1)) >= int(arg)
		"nex":
			return int(p.get("nex", 0)) >= int(arg)
		"sets":
			return _complete_sets(inv) >= int(arg)
		"set_family":
			var ids: Array = preload("res://scripts/mission/encounters.gd").ENCOUNTER_SET.values()
			return _complete_sets(inv, ids) >= 1
		"exotics":
			return _count_items(inv, func(it): return String((it as Dictionary).get("rarity", "")) == "exotic") >= int(arg)
		"weapons":
			return _count_items(inv, func(it): return String((it as Dictionary).get("frame", "")) != "") >= int(arg)
		"stat":
			return int((p.get("stats", {}) as Dictionary).get(String(arg[0]), 0)) >= int(arg[1])
		"skill":
			return Skills.level(String(arg[0])) >= float(arg[1]) - 0.001
		"platinum":
			var all := list()
			var got := earned(p)
			for o in all:
				if String(o[0]) != "platinum" and not got.has(String(o[0])):
					return false
			return true
	return false

## checks every trophy not yet earned; earns and pays the ones now met (platinum last). Returns the newly earned ids.
static func sweep(p: Dictionary, inv: Dictionary = {}) -> Array:
	if inv.is_empty():
		inv = Gear.load_save()
	var got := earned(p)
	var fresh: Array = []
	for pass_n in 2:          # the second pass lets the platinum see what the first one earned
		for t in list():
			var id := String(t[0])
			if got.has(id) or (pass_n == 0 and id == "platinum"):
				continue
			if met(t, p, inv):
				got[id] = int(Time.get_unix_time_from_system())
				var nex: int = GRADE_NEX[String(t[3])]
				p["nex"] = int(p.get("nex", 0)) + nex
				var title := String(t[7])
				if title != "":
					var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
					if not titles.has(title):
						titles.append(title)
					p["titles"] = titles
				fresh.append(id)
				pending.append({ "id": id, "name": String(t[1]), "grade": String(t[3]), "nex": nex, "title": title })
	return fresh

## a count the saves don't otherwise keep (matches won, workouts done): bumped in the profile, which is saved (and so swept)
static func note(stat: String, n := 1) -> void:
	var p := Gear.profile_load()
	if not (p.get("stats") is Dictionary):
		p["stats"] = {}
	p.stats[stat] = int(p.stats.get(stat, 0)) + n
	Gear.profile_save(p)

## for the trophy screen: earned / all, and per grade
static func progress(p: Dictionary) -> Dictionary:
	var got := earned(p)
	var out := { "earned": 0, "all": 0, "bronze": 0, "silver": 0, "gold": 0, "platinum": 0 }
	for t in list():
		out.all += 1
		if got.has(String(t[0])):
			out.earned += 1
			out[String(t[3])] += 1
	return out
