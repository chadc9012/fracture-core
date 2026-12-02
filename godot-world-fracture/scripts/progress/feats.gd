extends RefCounted
## Hidden classes and hidden techniques (owner, Nov 29: "implement key features from Shangri-La Frontier, Overgeared and
## The Exiled Heavy Knight" → picked hidden classes and hidden techniques, in the game's own versions).
##
## Nothing here is offered or hinted: a class or a technique unlocks the moment the operator happens to meet its hidden
## condition — what the player knows about the game is the key (the Heavy Knight's game knowledge, Overgeared's hidden
## class). The menu shows "???" for what is still locked, with one rumour line each.
##
##  HIDDEN CLASSES — one worn at a time on top of the frame (profile `feats.cls`), switched at the LEGEND page.
##    BULWARK is the "defective" class: slow, and it cannot dodge at all — what the Academy writes off. Built right (heavy
##    armour, the parry, Iron Counter) it is the strongest thing in the game: half again the hull, a doubled guard, a long
##    parry window, a parry that hits back and damage that grows with the hull it carries.
##  HIDDEN TECHNIQUES — passives kept for good once found (profile `feats.techs`).
##
## Counters that must outlive a session (blocked damage, grenade kills, finishers, headshots, forges) live in the profile's
## `feats.counts`; streaks and "during this fight" checks live in `live` (a static, per run of the game) and reset as the
## rules say. Views and combat call the `note_*` functions; `pending()` hands the unlock lines to toast. `mods(p)` is
## every number the classes and techniques change, read where combat sets itself up. Pure but for `flush` / `profile()`.

const Gear := preload("res://scripts/gear/gear_store.gd")

const CLASSES := {
	"bulwark": {
		"name": "Bulwark", "tag": "the defective class",
		"rumour": "The Academy fails one cadet in a thousand for refusing to step aside. Some of them never learned how.",
		"how": "Block 1,500 damage in all, then clear a boss without dodging once.",
		"text": "No dodge. 15% slower. Half again the hull, twice the guard, a parry window half again as long; a parry strikes back for 40, and every 100 hull you carry adds 6% damage.",
		"mods": { "hull": 1.5, "guard": 2.0, "speed": 0.85, "dodge": -99, "parry_window": 1.5, "parry_strike": 40.0, "hull_damage": 0.06 },
	},
	"riftwalker": {
		"name": "Riftwalker", "tag": "hidden class",
		"rumour": "Dock workers swear a cadet once dropped a whole squad between two blinks.",
		"how": "25 kills within 2 seconds of a dodge.",
		"text": "One more dodge charge, dodges back 30% sooner, 12% faster on foot; a kill within 2 s of a dodge refunds a charge.",
		"mods": { "dodge": 1, "dodge_cool": 0.7, "speed": 1.12, "dodge_refund": true },
	},
	"deadeye": {
		"name": "Deadeye", "tag": "hidden class",
		"rumour": "There's a range master at Fort Kessler who only ever counts the heads.",
		"how": "100 headshots in all, and 6 kills in a row by headshot.",
		"text": "Headshots +30%, aim steadier (less spread when aiming).",
		"mods": { "head": 1.3, "ads_spread": 0.7 },
	},
	"siegebreaker": {
		"name": "Siegebreaker", "tag": "hidden class",
		"rumour": "Raiders leave the camps alone where somebody keeps leaving craters.",
		"how": "30 kills with grenades.",
		"text": "Grenades recharge 30% faster, blasts reach 30% wider, grenade damage +25%.",
		"mods": { "grenade_rate": 1.3, "blast": 1.3, "grenade_damage": 1.25 },
	},
	"forgemaster": {
		"name": "Forgemaster", "tag": "legendary class",
		"rumour": "Every smith in Nexus talks about the one who struck gold from scrap. None of them has met them.",
		"how": "Forge a Legendary, or forge 25 times.",
		"text": "Legendary odds ×3 at the forge, forged gear +10 power, salvage yields half again the materials.",
		"mods": { "legend": 3.0, "forge_power": 10.0, "salvage": 1.5 },
	},
}

const TECHNIQUES := {
	"iron-counter": {
		"name": "Iron Counter", "rumour": "Old guards say the tenth blow you turn aside is the one that turns.",
		"how": "Parry 10 blows in a row without taking a hit.",
		"text": "A counter after a parry hits ×2.5 instead of ×2 and gives back 25 guard.",
	},
	"last-stand": {
		"name": "Last Stand", "rumour": "Medics in the Warrens won't treat anyone who walked out under a tenth of their hull. Bad luck, they say.",
		"how": "Stay in a fight for 10 seconds under 10% hull and live.",
		"text": "Under 20% hull everything you deal hits 30% harder.",
	},
	"blade-dancer": {
		"name": "Phantom Dancer", "rumour": "Three in four seconds, steel only. Nobody admits to having seen it done.",
		"how": "Three melee kills inside 4 seconds.",
		"text": "Melee damage +25%.",
	},
	"crown-shot": {
		"name": "Crown Shot", "rumour": "Eight crowns in a row and the rifle starts aiming for you, the snipers say.",
		"how": "8 kills in a row by headshot.",
		"text": "Headshots +15%.",
	},
	"clean-slate": {
		"name": "Clean Slate", "rumour": "A boss that never touched you leaves something behind. Not on the floor.",
		"how": "Clear a boss without taking a single hit.",
		"text": "Your shield starts recharging 40% sooner.",
	},
	"gravedigger": {
		"name": "Gravedigger", "rumour": "Finish enough of them by hand and the hand learns to take something back.",
		"how": "25 finishers.",
		"text": "A finisher mends 20 hull.",
	},
	"unbroken-wall": {
		"name": "Unbroken Wall", "rumour": "The wall in the Old Quarter took ten thousand rounds. Some say it learned.",
		"how": "Block 3,000 damage in all.",
		"text": "Guard +40%.",
	},
	"scrapheart": {
		"name": "Scrapheart", "rumour": "Smiths say the tenth thing you make is the first thing you understand.",
		"how": "Forge 10 times.",
		"text": "Salvage from fights yields twice the materials.",
	},
}

## the runtime streaks: reset per run, and by the rules below (a hit taken ends a parry streak, a body shot a crown streak…)
static var live := {
	"parry_run": 0, "head_run": 0, "melee_kills": [], "low_hull_t": 0.0, "dodge_at": -99.0,
	"boss": "", "boss_dodges": 0, "boss_hits": 0, "dirty": 0, "salvage": 0,
}
## the profile the counters are kept in while a view runs (loaded on first use, written by `flush`)
static var _p: Dictionary = {}
static var _news: Array = []

# ------------------------------------------------------------------------------------------------- the profile part
static func state(p: Dictionary) -> Dictionary:
	if not (p.get("feats") is Dictionary):
		p["feats"] = {}
	var f: Dictionary = p.feats
	for k in ["counts"]:
		if not (f.get(k) is Dictionary):
			f[k] = {}
	for k in ["classes", "techs"]:
		if not (f.get(k) is Array):
			f[k] = []
	if not f.has("cls"):
		f["cls"] = ""
	return f

static func has_class(p: Dictionary, id: String) -> bool:
	return (state(p).classes as Array).has(id)

static func has_tech(p: Dictionary, id: String) -> bool:
	return (state(p).techs as Array).has(id)

static func worn(p: Dictionary) -> String:
	var c := String(state(p).cls)
	return c if has_class(p, c) else ""

## wear an unlocked class ("" takes it off); false if it is not unlocked
static func wear(p: Dictionary, id: String) -> bool:
	if id != "" and not has_class(p, id):
		return false
	state(p).cls = id
	return true

static func count(p: Dictionary, k: String) -> float:
	return float((state(p).counts as Dictionary).get(k, 0))

static func add(p: Dictionary, k: String, n: float = 1.0) -> void:
	var c: Dictionary = state(p).counts
	c[k] = float(c.get(k, 0)) + n

## unlocks a class or technique once; the line to toast lands in `pending()`
static func unlock(p: Dictionary, kind: String, id: String) -> bool:
	var list: Array = state(p).classes if kind == "class" else state(p).techs
	if list.has(id):
		return false
	list.append(id)
	if kind == "class":
		var c: Dictionary = CLASSES[id]
		_news.append("HIDDEN CLASS UNLOCKED · %s — %s" % [String(c.name).to_upper(), String(c.tag)])
		if String(state(p).cls) == "":
			state(p).cls = id
	else:
		_news.append("HIDDEN TECHNIQUE · %s — %s" % [String(TECHNIQUES[id].name).to_upper(), String(TECHNIQUES[id].text)])
	return true

## the unlock lines since the last call (toast them)
static func pending() -> Array:
	var out := _news.duplicate()
	_news.clear()
	return out

## the cumulative conditions, checked whenever a counter moves
static func check(p: Dictionary) -> void:
	if count(p, "blocked") >= 3000.0:
		unlock(p, "tech", "unbroken-wall")
	if count(p, "finishers") >= 25.0:
		unlock(p, "tech", "gravedigger")
	if count(p, "forges") >= 10.0:
		unlock(p, "tech", "scrapheart")
	if count(p, "forges") >= 25.0 or count(p, "legendaries") >= 1.0:
		unlock(p, "class", "forgemaster")
	if count(p, "grenade_kills") >= 30.0:
		unlock(p, "class", "siegebreaker")
	if count(p, "dodge_kills") >= 25.0:
		unlock(p, "class", "riftwalker")
	if count(p, "headshots") >= 100.0 and count(p, "head_run_best") >= 6.0:
		unlock(p, "class", "deadeye")

# ------------------------------------------------------------------------------------------------- the mods
## every number the worn class and the known techniques change (1.0 / 0 when nothing applies)
static func mods(p: Dictionary) -> Dictionary:
	var m := { "hull": 1.0, "guard": 1.0, "speed": 1.0, "dodge": 0, "dodge_cool": 1.0, "parry_window": 1.0, "parry_strike": 0.0,
		"hull_damage": 0.0, "dodge_refund": false, "head": 1.0, "ads_spread": 1.0, "grenade_rate": 1.0, "blast": 1.0, "grenade_damage": 1.0,
		"legend": 1.0, "forge_power": 0.0, "salvage": 1.0, "counter": 2.0, "counter_guard": 0.0, "last_stand": false, "melee": 1.0,
		"shield_delay": 1.0, "finisher_heal": 0.0 }
	var c := worn(p)
	if c != "":
		for k in CLASSES[c].mods:
			m[k] = CLASSES[c].mods[k]
	if has_tech(p, "iron-counter"):
		m.counter = 2.5
		m.counter_guard = 25.0
	if has_tech(p, "last-stand"):
		m.last_stand = true
	if has_tech(p, "blade-dancer"):
		m.melee = float(m.melee) * 1.25
	if has_tech(p, "crown-shot"):
		m.head = float(m.head) * 1.15
	if has_tech(p, "clean-slate"):
		m.shield_delay = 0.6
	if has_tech(p, "gravedigger"):
		m.finisher_heal = 20.0
	if has_tech(p, "unbroken-wall"):
		m.guard = float(m.guard) * 1.4
	if has_tech(p, "scrapheart"):
		m.salvage = float(m.salvage) * 2.0
	return m

## the worn class's hull multiplier (views: enemies.hull_max = (base + armour + level) × this)
static func hull_mult(p: Dictionary) -> float:
	return float(mods(p).hull)

## what the operator deals is multiplied by: Last Stand under 20% hull, Bulwark's weight (6% per 100 hull carried)
static func out_mult(m: Dictionary, hull_frac: float, hull_max: float) -> float:
	var x := 1.0
	if bool(m.last_stand) and hull_frac < 0.2:
		x *= 1.3
	if float(m.hull_damage) > 0.0:
		x *= 1.0 + float(m.hull_damage) * hull_max / 100.0
	return x

# ------------------------------------------------------------------------------------------------- the live notes
## the profile the live notes write into (one load per run; `flush` saves it)
static func profile() -> Dictionary:
	if _p.is_empty():
		_p = Gear.profile_load()
	return _p

## drop the cached profile (another view saved a newer one: the next note reloads it)
static func forget() -> void:
	flush()
	_p = {}

static func flush() -> void:
	if not _p.is_empty() and int(live.dirty) > 0:
		var fresh := Gear.profile_load()
		# keep what others wrote since (Nex, XP, …): only the feats are ours
		fresh["feats"] = _p.get("feats", {})
		# kill salvage is added, never copied over (payments put materials in the file meanwhile)
		if int(live.salvage) > 0:
			if not (fresh.get("forge") is Dictionary):
				fresh["forge"] = {}
			if not (fresh.forge.get("mats") is Dictionary):
				fresh.forge["mats"] = {}
			fresh.forge.mats["alloy"] = int(fresh.forge.mats.get("alloy", 0)) + int(live.salvage)
			live.salvage = 0
		Gear.profile_save(fresh)
		_p = fresh
		live.dirty = 0

static func _touch(p: Dictionary, now := false) -> void:
	live.dirty = int(live.dirty) + 1
	if now or int(live.dirty) >= 12:
		flush()

## seconds on the steady clock the live notes compare (kills against the last dodge)
static func now_s() -> float:
	return Time.get_ticks_msec() / 1000.0

## a kill by the operator: kind GUN / GRENADE / MELEE / FINISHER, head for a headshot; `salvage_roll` (0..1) may salvage
## Scrap Alloy for the forge (forge.gd KILL_SALVAGE, more with the Forgemaster / Scrapheart)
static func note_kill(kind: String, head: bool, now_s: float, salvage_roll := 1.0) -> void:
	var p := profile()
	if salvage_roll < 0.12:
		live.salvage = int(live.salvage) + int(ceil(float(mods(p).salvage)))
	var before: int = (state(p).classes as Array).size() + (state(p).techs as Array).size()
	if head:
		live.head_run = int(live.head_run) + 1
		add(p, "headshots")
		if float(live.head_run) > count(p, "head_run_best"):
			(state(p).counts as Dictionary)["head_run_best"] = float(live.head_run)
		if int(live.head_run) >= 8:
			unlock(p, "tech", "crown-shot")
	elif kind == "GUN":
		live.head_run = 0
	if kind == "GRENADE":
		add(p, "grenade_kills")
	if kind == "FINISHER":
		add(p, "finishers")
	if kind in ["MELEE", "FINISHER"]:
		var mk: Array = live.melee_kills
		mk.append(now_s)
		while not mk.is_empty() and now_s - float(mk[0]) > 4.0:
			mk.pop_front()
		if mk.size() >= 3:
			unlock(p, "tech", "blade-dancer")
	if now_s - float(live.dodge_at) <= 2.0:
		add(p, "dodge_kills")
	check(p)
	var after: int = (state(p).classes as Array).size() + (state(p).techs as Array).size()
	_touch(p, after > before)

## a parry; `hit_taken` breaks the run (enemies call note_hit_taken)
static func note_parry() -> void:
	live.parry_run = int(live.parry_run) + 1
	if int(live.parry_run) >= 10:
		var p := profile()
		if unlock(p, "tech", "iron-counter"):
			_touch(p, true)

static func note_block(amount: float) -> void:
	var p := profile()
	var before: int = (state(p).techs as Array).size()
	add(p, "blocked", amount)
	check(p)
	_touch(p, (state(p).techs as Array).size() > before)

## a dodge at `now_s` (seconds on any steady clock — the same one note_kill gets)
static func note_dodge(now_s: float) -> void:
	live.dodge_at = now_s
	if String(live.boss) != "":
		live.boss_dodges = int(live.boss_dodges) + 1

static func note_hit_taken() -> void:
	live.parry_run = 0
	if String(live.boss) != "":
		live.boss_hits = int(live.boss_hits) + 1

## every frame in a fight: the low-hull clock (Last Stand)
static func note_tick(dt: float, hull_frac: float, alive: bool) -> void:
	if alive and hull_frac > 0.0 and hull_frac < 0.1:
		live.low_hull_t = float(live.low_hull_t) + dt
		if float(live.low_hull_t) >= 10.0:
			var p := profile()
			if unlock(p, "tech", "last-stand"):
				_touch(p, true)
	else:
		live.low_hull_t = 0.0

## a boss fight starts / ends (boss_view): Clean Slate and Bulwark's no-dodge clear
static func note_boss_start(id: String) -> void:
	live.boss = id
	live.boss_dodges = 0
	live.boss_hits = 0

static func note_boss_down(id: String) -> void:
	if String(live.boss) != id:
		return
	var p := profile()
	var got := false
	if int(live.boss_hits) == 0:
		got = unlock(p, "tech", "clean-slate") or got
	if int(live.boss_dodges) == 0 and count(p, "blocked") >= 1500.0:
		got = unlock(p, "class", "bulwark") or got
	live.boss = ""
	_touch(p, true)

## a forge strike (forge.gd): Scrapheart, Forgemaster
static func note_forge(p: Dictionary, legendary: bool) -> void:
	add(p, "forges")
	if legendary:
		add(p, "legendaries")
	check(p)

## back to a clean slate (the tests)
static func reset_live() -> void:
	live = { "parry_run": 0, "head_run": 0, "melee_kills": [], "low_hull_t": 0.0, "dodge_at": -99.0, "boss": "", "boss_dodges": 0, "boss_hits": 0, "dirty": 0, "salvage": 0 }
	_p = {}
	_news.clear()
