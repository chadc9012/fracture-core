extends RefCounted
## The operator's gear (the Dec 4 plan, phase 3): the bag and the worn slots, saved to user://inventory.json, over the web game's
## catalogues exported to data/gear.json (bun scripts/export-godot-gear.ts). Rules are the web game's (src/game/inventory.ts,
## weapon-meta.ts): an item is {id, name, slot, power, level, element, frame, cls, set?}; weapon slots primary / secondary /
## heavy / melee, armour slots helmet / chest / gauntlets / legs / classItem; a weapon's damage multiplier is
## 1 + (power − 100) / 500 capped at 1.7; operator power is the worn average plus the level. Transmog remembers which armour
## set's look a slot wears (the numbers never change). Drops come from the catalogue's loot and boss pools. Pure: the save is
## a Dictionary passed in and out, so tests/gear/gear_store_test.gd runs headless.

const Weapons := preload("res://scripts/combat/weapons.gd")

const PATH := "user://inventory.json"
const DATA := "res://data/gear.json"
## the Godot-only weapon lines (Dec 5, Destiny's frame families): named guns with a family, merged into the catalogue's
## weapons at load — kept apart so a re-export of gear.json from the web catalogue never drops them
const LINES := "res://data/weapon_lines.json"
const WEAPON_SLOTS := ["primary", "secondary", "heavy", "melee"]
const ARMOR_SLOTS := ["helmet", "chest", "gauntlets", "legs", "classItem"]
const SLOT_NAME := { "primary": "Primary", "secondary": "Special", "heavy": "Heavy", "melee": "Melee", "helmet": "Helmet", "chest": "Chest", "gauntlets": "Gauntlets", "legs": "Legs", "classItem": "Class Item" }
## Destiny's three guns (owner, Dec 3: "gun load out should be like destiny"): the PRIMARY slot fires everyday ammo
## (auto rifles, SMGs, hand cannons, pistols, marksman rifles, bows), the SPECIAL slot (saved as "secondary") the
## green-ammo guns (shotguns, snipers, fusion rifles, grenade launchers), the HEAVY slot the purple-ammo ones (machine
## guns, heavy cannons, rockets). An item's slot follows its frame: the catalogue and old saves are sorted on load.
const SLOT_FRAMES := {
	"primary": ["AUTO", "SMG", "SIDEARM", "PISTOL", "MARKSMAN", "BOW", "PULSE"],
	"secondary": ["SHOTGUN", "SNIPER", "FUSION", "GL", "COMBAT_SHOTGUN", "AUTO_SHOTGUN", "TRACE", "GLAIVE"],
	"heavy": ["LMG", "HEAVY", "ROCKET", "HEAVY_SNIPER", "RAILGUN", "MINIGUN", "HEAVY_SWORD"],
}
## the ammo each slot fires, and its colour on the HUD and the bricks (white / green / purple)
const AMMO := { "primary": "primary", "secondary": "special", "heavy": "heavy" }

## the gun slot a frame belongs in ("" for a frame no slot takes)
static func slot_for_frame(frame: String, arch := "") -> String:
	# a family that moves a gun to another ammo moves it to that ammo's slot (a linear fusion / drum launcher: heavy)
	var fam: Dictionary = (Weapons.ARCHETYPES.get(frame, {}) as Dictionary).get(arch, {})
	if fam.has("ammo"):
		for sl in AMMO:
			if AMMO[sl] == String(fam.ammo):
				return sl
	for slot in SLOT_FRAMES:
		if frame in (SLOT_FRAMES[slot] as Array):
			return slot
	return ""

## a gun item put in its frame's slot (melee and armour untouched); the starter's Scrap-Slugger is a slug shotgun
static func reslot(it: Dictionary) -> void:
	if str(it.get("id", "")) == "scrap-slugger" and str(it.get("frame", "")) == "SIDEARM":
		it.frame = "SHOTGUN"
		it.cls = "shotgun"
	if str(it.get("slot", "")) in ["primary", "secondary", "heavy"]:
		var want := slot_for_frame(str(it.get("frame", "")), str(it.get("arch", "")))
		if want != "":
			it.slot = want

const DAMAGE_CAP := 1.7
const LEVEL_POWER := 2.0

static var _data: Dictionary = {}
static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
				var lf := FileAccess.open(LINES, FileAccess.READ)
				if lf:
					var ld: Variant = JSON.parse_string(lf.get_as_text())
					if ld is Dictionary:
						var have := {}
						for it in _data.get("weapons", []):
							have[str(it.get("id", ""))] = true
						for it in ld.get("weapons", []):
							if it is Dictionary and not have.has(str(it.get("id", ""))):
								(_data["weapons"] as Array).append(it)
						var labels: Dictionary = _data.get("classLabel", {})
						for k in (ld.get("classLabel", {}) as Dictionary):
							if not labels.has(k):
								labels[k] = ld.classLabel[k]
						_data["classLabel"] = labels
				for k in ["starter", "weapons"]:
					for it in _data.get(k, []):
						if it is Dictionary:
							reslot(it)
	return _data

## a fresh save: the starting loadout worn
static func fresh() -> Dictionary:
	var items: Array = []
	var equipped := {}
	for g in data().get("starter", []):
		var it: Dictionary = (g as Dictionary).duplicate()
		items.append(it)
		equipped[it.slot] = it.id
	return { "items": items, "equipped": equipped, "transmog": {}, "outfit": "", "next_id": 1, "outfits": [], "furniture": [], "contraband": [],
		"vault": [], "postmaster": [], "materials": {}, "mods": [], "collected": {}, "engrams": [], "keepsakes": {} }

static func load_save() -> Dictionary:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.has("items"):
			return clean(d)
	return fresh()

static func save(d: Dictionary) -> void:
	settle(d)
	(load("res://scripts/progress/safe_save.gd") as GDScript).write(PATH, JSON.stringify(d))   # crash-safe (progress/safe_save.gd)

## drops unknown slots and dangling equips
static func clean(d: Dictionary) -> Dictionary:
	var out := { "items": [], "equipped": {}, "transmog": {}, "outfit": str(d.get("outfit", "")), "next_id": int(d.get("next_id", 1)), "outfits": [], "furniture": [], "contraband": [],
		"vault": [], "postmaster": [], "materials": {}, "gone": [], "mods": [], "collected": {}, "engrams": [], "keepsakes": {} }
	var keeps: Variant = d.get("keepsakes", {})
	if keeps is Dictionary:
		for k in keeps:
			var e: Variant = keeps[k]
			if e is Dictionary and int(e.get("count", 0)) > 0:
				out.keepsakes[str(k)] = { "name": str(e.get("name", k)), "count": mini(int(e.count), KEEPSAKE_CAP), "line": str(e.get("line", "")), "from": str(e.get("from", "")) }
	for m in d.get("mods", []):
		if m is String and MODS.has(m) and m not in out.mods:
			out.mods.append(m)
	var col: Variant = d.get("collected", {})
	if col is Dictionary:
		for k in col:
			if col[k] is Dictionary:
				out.collected[k] = col[k]
	for g in d.get("gone", []):
		if g is String:
			out.gone.append(g)
	out.gone = out.gone.slice(maxi(0, out.gone.size() - GONE_CAP))
	for k in ["vault", "postmaster", "engrams", "items"]:
		for it in d.get(k, []):
			if it is Dictionary:
				reslot(it)
	for k in ["vault", "postmaster", "engrams"]:
		for it in d.get(k, []):
			if it is Dictionary and it.has("id") and (it.get("slot", "") in WEAPON_SLOTS or it.get("slot", "") in ARMOR_SLOTS):
				out[k].append(it)
	var mats: Variant = d.get("materials", {})
	if mats is Dictionary:
		for m in MATERIALS:
			if int(mats.get(m, 0)) > 0:
				out.materials[m] = int(mats[m])
	for cid in d.get("contraband", []):
		if cid is String and CONTRABAND.has(cid) and cid not in out.contraband:
			out.contraband.append(cid)
	for o in d.get("outfits", []):
		if o is String and not outfit(o).is_empty() and o not in out.outfits:
			out.outfits.append(o)
	for fid in d.get("furniture", []):
		if fid is String and not furniture(fid).is_empty() and fid not in out.furniture:
			out.furniture.append(fid)
	if out.outfit != "" and out.outfit not in out.outfits:
		out.outfit = ""
	for it in d.get("items", []):
		if it is Dictionary and it.has("id") and (it.get("slot", "") in WEAPON_SLOTS or it.get("slot", "") in ARMOR_SLOTS):
			out.items.append(it)
	for slot in d.get("equipped", {}):
		var id: String = str(d.equipped[slot])
		var it := item(out, id)
		if not it.is_empty() and it.slot == slot:
			out.equipped[slot] = id
	# a gun that moved slot (the Destiny sort) goes on in its new slot when that is free; an empty gun slot takes the
	# strongest piece in the bag for it, so the three are always carried when the bag has them
	for slot in d.get("equipped", {}):
		var it2 := item(out, str(d.equipped[slot]))
		if not it2.is_empty() and str(it2.slot) in SLOT_FRAMES and not out.equipped.has(it2.slot):
			out.equipped[it2.slot] = it2.id
	# a save from before the heavy slot was carried gets the starter heavy (the Field LMG), as a new operator does:
	# SWAP held always has something to draw
	if not (d.get("equipped", {}) as Dictionary).is_empty() and in_slot(out, "heavy").is_empty():
		for g in data().get("starter", []):
			if g is Dictionary and str(g.get("slot", "")) == "heavy" and item(out, str(g.id)).is_empty():
				out.items.append((g as Dictionary).duplicate())
	if not (d.get("equipped", {}) as Dictionary).is_empty():
		for slot in SLOT_FRAMES:
			if not out.equipped.has(slot):
				var best := in_slot(out, slot)
				if not best.is_empty():
					out.equipped[slot] = best[0].id
	for slot in d.get("transmog", {}):
		if slot in ARMOR_SLOTS and look_set_ok(str(d.transmog[slot])):
			out.transmog[slot] = str(d.transmog[slot])
	# the helmet hidden on the body (character menu APPEARANCE: SHOW HELMET off), Destiny's helmet toggle
	if bool(d.get("helmet_off", false)):
		out.helmet_off = true
	# the foundry's parts and its builds on the clock (gear/foundry.gd, Jan 2)
	var parts: Variant = d.get("parts", {})
	out.parts = {}
	if parts is Dictionary:
		for k in parts:
			if int(parts[k]) > 0:
				out.parts[str(k)] = int(parts[k])
	# the Fault Mods (gear/rivens.gd)
	out.faults = []
	for f in d.get("faults", []):
		if f is Dictionary and f.has("id") and f.has("frame"):
			out.faults.append(f)
	out.foundry = []
	for job in d.get("foundry", []):
		if job is Dictionary and job.has("bp") and job.has("done"):
			out.foundry.append({ "bp": str(job.bp), "start": int(job.get("start", 0)), "done": int(job.done) })
	var lo: Variant = d.get("loadouts", [])
	out.loadouts = []
	if lo is Array:
		for l in (lo as Array).slice(0, LOADOUT_CAP):
			out.loadouts.append(l if l is Dictionary and (l as Dictionary).get("equipped") is Dictionary else {})
	_migrate_names(out)
	return out

## the original-names pass (owner, Dec 2: "change all the name that seem like destiny"): the gear's old names and
## elements → the new ones, for pieces already saved (clean() runs this on every load). Never run tools that rewrite
## string literals over this table: its keys are the old names on purpose.
const ITEM_RENAMED := {"Vanguard MK-IV": "Spearpoint MK-IV", "Void Saber": "Null Saber",
	"Vanguard Sabre": "Spearpoint Sabre", "Arc Edge": "Volt Edge", "Nightfall Sword": "Duskfall Sword",
	"Voidrend Greatsword": "Nullrend Greatsword", "Voidhewer": "Nullhewer", "Voidquake": "Nullquake",
	"Vanguard Halberd": "Spearpoint Halberd", "Arc Glaive": "Volt Glaive", "Voidreaver": "Nullreaver",
	"Void Sceptre": "Null Sceptre", "Voidstring": "Nullstring", "Arc Pistol": "Volt Pistol",
	"Nightwatch": "Night Sentry", "Last Word": "Final Verdict", "Vanguard Carbine": "Spearpoint Carbine",
	"Titan Auto": "Colossus Auto", "Thunder Lord": "Storm Sovereign", "Void Stalker": "Null Stalker",
	"Gravity Lance": "Gravity Pike", "Arc Fusion": "Volt Fusion", "Arc Disruptor": "Volt Disruptor",
	"Solar Eruption": "Sunfire Eruption", "Void Reaper": "Null Reaper", "Cinder Vanguard": "Cinder Bastion",
	"Ghost Recon": "Shade Recon", "Ghost Recon Helmet": "Shade Recon Helmet",
	"Ghost Recon Gauntlets": "Shade Recon Gauntlets", "Ghost Recon Plate Carrier": "Shade Recon Plate Carrier",
	"Ghost Recon Fatigues": "Shade Recon Fatigues", "Ghost Recon Rig": "Shade Recon Rig",
	"Vanguard Siege": "Bastion Siege", "Vanguard Siege Helmet": "Bastion Siege Helmet",
	"Vanguard Siege Gauntlets": "Bastion Siege Gauntlets",
	"Vanguard Siege Plate Carrier": "Bastion Siege Plate Carrier", "Vanguard Siege Fatigues": "Bastion Siege Fatigues",
	"Vanguard Siege Rig": "Bastion Siege Rig", "Nightfall Operator": "Duskfall Operator",
	"Nightfall Operator Helmet": "Duskfall Operator Helmet",
	"Nightfall Operator Gauntlets": "Duskfall Operator Gauntlets",
	"Nightfall Operator Plate Carrier": "Duskfall Operator Plate Carrier",
	"Nightfall Operator Fatigues": "Duskfall Operator Fatigues", "Nightfall Operator Rig": "Duskfall Operator Rig",
	"Void Serpent": "Null Serpent", "Void Serpent Mask": "Null Serpent Mask",
	"Void Serpent Wraps": "Null Serpent Wraps", "Void Serpent Garb": "Null Serpent Garb",
	"Void Serpent Leggings": "Null Serpent Leggings", "Void Serpent Sash": "Null Serpent Sash",
	"Solar Sentinel": "Sun Sentinel", "Solar Sentinel Visor Helm": "Sun Sentinel Visor Helm",
	"Solar Sentinel Gauntlets": "Sun Sentinel Gauntlets", "Solar Sentinel Core Plate": "Sun Sentinel Core Plate",
	"Solar Sentinel Greaves": "Sun Sentinel Greaves", "Solar Sentinel Emblem": "Sun Sentinel Emblem",
	"Prismatic Vanguard": "Prismatic Bastion", "Prismatic Vanguard Visor Helm": "Prismatic Bastion Visor Helm",
	"Prismatic Vanguard Gauntlets": "Prismatic Bastion Gauntlets",
	"Prismatic Vanguard Core Plate": "Prismatic Bastion Core Plate",
	"Prismatic Vanguard Greaves": "Prismatic Bastion Greaves", "Prismatic Vanguard Emblem": "Prismatic Bastion Emblem",
	"Titan Bulwark": "Colossus Bulwark", "Titan Bulwark Helm": "Colossus Bulwark Helm",
	"Titan Bulwark Gauntlets": "Colossus Bulwark Gauntlets", "Titan Bulwark Cuirass": "Colossus Bulwark Cuirass",
	"Titan Bulwark Greaves": "Colossus Bulwark Greaves", "Titan Bulwark Mantle": "Colossus Bulwark Mantle",
	"Hunter Vanguard": "Tracker Bastion", "Hunter Vanguard Helm": "Tracker Bastion Helm",
	"Hunter Vanguard Gauntlets": "Tracker Bastion Gauntlets", "Hunter Vanguard Cuirass": "Tracker Bastion Cuirass",
	"Hunter Vanguard Greaves": "Tracker Bastion Greaves", "Hunter Vanguard Mantle": "Tracker Bastion Mantle",
	"Warlock Arcanist": "Mystic Arcanist", "Warlock Arcanist Helm": "Mystic Arcanist Helm",
	"Warlock Arcanist Gauntlets": "Mystic Arcanist Gauntlets", "Warlock Arcanist Cuirass": "Mystic Arcanist Cuirass",
	"Warlock Arcanist Greaves": "Mystic Arcanist Greaves", "Warlock Arcanist Mantle": "Mystic Arcanist Mantle",
	"Voidwalker": "Nullwalker", "Voidwalker Crown": "Nullwalker Crown", "Voidwalker Grasps": "Nullwalker Grasps",
	"Voidwalker Carapace": "Nullwalker Carapace", "Voidwalker Striders": "Nullwalker Striders",
	"Voidwalker Sigil": "Nullwalker Sigil", "Void Step": "Null Step", "Vanguard Cape": "Spearhead Cape",
	"Voidwalker Cloak": "Nullwalker Cloak" }
const ELEMENT_RENAMED := { "KINETIC": "BALLISTIC", "VOID": "NULL", "ARC": "VOLT", "Kinetic": "Ballistic", "Void": "Null", "Arc": "Volt" }

static func _migrate_names(d: Dictionary) -> void:
	for k in ["items", "vault", "postmaster", "engrams"]:
		for it in d.get(k, []):
			if not (it is Dictionary):
				continue
			if ITEM_RENAMED.has(String(it.get("name", ""))):
				it.name = ITEM_RENAMED[String(it.name)]
			if ELEMENT_RENAMED.has(String(it.get("element", ""))):
				it.element = ELEMENT_RENAMED[String(it.element)]

static func item(d: Dictionary, id: String) -> Dictionary:
	for it in d.items:
		if it.id == id:
			return it
	return {}

static func worn(d: Dictionary, slot: String) -> Dictionary:
	return item(d, str(d.equipped.get(slot, ""))) if d.equipped.has(slot) else {}

static func in_slot(d: Dictionary, slot: String) -> Array:
	var out: Array = []
	for it in d.items:
		if it.slot == slot:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.power) > int(b.power))
	return out

static func equip(d: Dictionary, id: String) -> bool:
	var it := item(d, id)
	if it.is_empty():
		return false
	# one relic armour piece at a time (Destiny's exotic armour rule): putting one on takes the other off
	if exo_of(it) != "":
		for slot in ARMOR_SLOTS:
			if slot != String(it.slot) and exo_of(worn(d, slot)) != "":
				d.equipped.erase(slot)
	d.equipped[it.slot] = id
	return true

# --------------------------------------------------------------------------------------------- relic armour
## (owner, Jan 1: the Destiny gaps, "Start" — exotic armour). A relic armour piece (data/gear.json "exoticArmor", its
## id on the item as "exo") carries a perk that changes how you play; only one is worn at a time (equip). Its effects
## fold into gunplay.feats with the mods and stats (apply_mods): multipliers, save the ADD keys (summed) and the FLAG keys.
const EXO_ADD := ["dodge", "handling", "finisher_heal"]
const EXO_FLAG := ["dodge_refund"]

static func exo_of(it: Dictionary) -> String:
	return String(it.get("exo", "")) if not it.is_empty() else ""

static func exotic_armor(id: String) -> Dictionary:
	for e in data().get("exoticArmor", []):
		if String(e.id) == id:
			return e
	return {}

## the relic armour piece worn ({} for none)
static func worn_exotic(d: Dictionary) -> Dictionary:
	for slot in ARMOR_SLOTS:
		var e := exotic_armor(exo_of(worn(d, slot)))
		if not e.is_empty():
			return e
	return {}

## a fresh relic armour piece as an item (no id yet)
static func exotic_piece(e: Dictionary) -> Dictionary:
	return { "name": e.name, "slot": e.slot, "element": "BALLISTIC", "exo": e.id, "frame": "", "cls": "", "rarity": "exotic", "atier": 5 }

# --------------------------------------------------------------------------------------------- catalysts
## (owner, Jan 1 19:54 "no continue": Destiny's exotic catalysts). Every relic (exotic) weapon carries a catalyst: kills
## with it (counted on the item as `cat_kills`, gunplay.gd) up to its slot's goal; once full, the gun gains a second
## relic perk (one it doesn't already have) and is masterworked (+15 handling, +5% damage). A relic melee weapon's
## catalyst gives its strikes +20% (apply_mods).
const CATALYST_GOAL := { "primary": 150, "secondary": 100, "heavy": 60, "melee": 100 }

static func has_catalyst(it: Dictionary) -> bool:
	return not it.is_empty() and rarity_of(it) == "exotic" and String(it.get("slot", "")) in CATALYST_GOAL and exo_of(it) == ""

static func catalyst_goal(it: Dictionary) -> int:
	return int(CATALYST_GOAL.get(String(it.get("slot", "")), 100))

static func catalyzed(it: Dictionary) -> bool:
	return has_catalyst(it) and int(it.get("cat_kills", 0)) >= catalyst_goal(it)

## the relic perk a gun's catalyst adds: the first of the relic perks its signature isn't, by its id
static func catalyst_perk(it: Dictionary) -> String:
	if String(it.get("slot", "")) == "melee":
		return ""
	var sig := Weapons.item_perks(String(it.get("id", it.get("name", ""))), Weapons.frame_for(it), "exotic", String(it.get("name", "")))
	var pool: Array = Weapons.EXOTIC_PERKS.filter(func(x: String) -> bool: return not sig.has(x))
	if pool.is_empty():
		return ""
	return String(pool[absi(String(it.get("id", it.get("name", ""))).hash()) % pool.size()])

## adds kills to a relic weapon's catalyst; true when this completes it
static func add_catalyst_kills(d: Dictionary, id: String, n: int) -> bool:
	var at := find_any(d, id)
	if at.is_empty() or not has_catalyst(at.item):
		return false
	var was := catalyzed(at.item)
	at.item.cat_kills = mini(catalyst_goal(at.item), int(at.item.get("cat_kills", 0)) + n)
	return catalyzed(at.item) and not was

# --------------------------------------------------------------------------------------------- set bonuses in play
## (owner, Jan 1: "Yes" — the armour sets' 2- and 4-piece bonuses had shown on the card and done nothing). The worn
## pieces of each set counted; a set's "two" bonus is live at 2, its "four" too at 4 (the four is "more", on top).
## Their effects, summed over every live bonus, fold into gunplay.feats (apply_sets):
##   weaponDamage → weapon_damage ×(1+v) (the guns' damage, gunplay.gd)   resist → taken ×(1−v)
##   moveSpeed → speed ×(1+v)      slideBoost → slide ×(1+v) (the slide's carry, operator_player.gd)
##   abilityRecharge → grenade_rate ×(1+v) and dodge_cool ×(1−v)       regen → hull_regen +v hull a second (enemies.gd)
static func set_counts(d: Dictionary) -> Dictionary:
	var count := {}
	for slot in ARMOR_SLOTS:
		var it := worn(d, slot)
		if not it.is_empty() and String(it.get("set", "")) != "":
			count[it.set] = int(count.get(it.set, 0)) + 1
	return count

## the live bonuses' effects, summed: {effect: total}
static func set_effects(d: Dictionary) -> Dictionary:
	var out := {}
	var count := set_counts(d)
	for id in count:
		var st := armor_set(String(id))
		for k in ["two", "four"]:
			if int(count[id]) < (2 if k == "two" else 4):
				continue
			var fx: Dictionary = st.get(k, {}).get("effects", {})
			for e in fx:
				out[e] = float(out.get(e, 0.0)) + float(fx[e])
	return out

## the triggered perks of the sets worn at four pieces (Armor 3.0's 4-piece perks, owner Jan 1 15:26 "Add everything we
## are missing"): ids from data/gear.json "setPerks", each set's "four" naming one as its "trigger"; gunplay.gd fires them
static func set_perks(d: Dictionary) -> Array:
	var out: Array = []
	var count := set_counts(d)
	for id in count:
		if int(count[id]) >= 4:
			var t := String(armor_set(String(id)).get("four", {}).get("trigger", ""))
			if t != "" and t not in out:
				out.append(t)
	return out

static func set_perk(id: String) -> Dictionary:
	for e in data().get("setPerks", []):
		if String(e.id) == id:
			return e
	return {}

static func apply_sets(feats: Dictionary, d: Dictionary) -> void:
	var perks := set_perks(d)
	if not perks.is_empty():
		feats["set_perks"] = perks
	var fx := set_effects(d)
	var v := func(k: String) -> float: return float(fx.get(k, 0.0))
	if v.call("weaponDamage") != 0.0:
		feats["weapon_damage"] = float(feats.get("weapon_damage", 1.0)) * (1.0 + v.call("weaponDamage"))
	if v.call("resist") != 0.0:
		feats["taken"] = float(feats.get("taken", 1.0)) * maxf(0.3, 1.0 - v.call("resist"))
	if v.call("moveSpeed") != 0.0:
		feats["speed"] = float(feats.get("speed", 1.0)) * (1.0 + v.call("moveSpeed"))
	if v.call("slideBoost") != 0.0:
		feats["slide"] = float(feats.get("slide", 1.0)) * (1.0 + v.call("slideBoost"))
	if v.call("abilityRecharge") != 0.0:
		feats["grenade_rate"] = float(feats.get("grenade_rate", 1.0)) * (1.0 + v.call("abilityRecharge"))
		feats["dodge_cool"] = float(feats.get("dodge_cool", 1.0)) * maxf(0.3, 1.0 - v.call("abilityRecharge"))
	if v.call("regen") != 0.0:
		feats["hull_regen"] = float(feats.get("hull_regen", 0.0)) + v.call("regen")

## folds the worn relic piece's perk into a feats dictionary (in place)
static func apply_exotic(feats: Dictionary, d: Dictionary) -> void:
	var fx: Dictionary = worn_exotic(d).get("effects", {})
	for k in fx:
		if k in EXO_FLAG:
			feats[k] = bool(fx[k])
		elif k in EXO_ADD:
			feats[k] = float(feats.get(k, 0.0)) + float(fx[k])
		else:
			feats[k] = float(feats.get(k, 1.0)) * float(fx[k])

static func unequip(d: Dictionary, slot: String) -> void:
	d.equipped.erase(slot)

## the look an armour slot wears: a set id, or "" for the piece's own
## a look the transmog can hold: a set in gear.json, or a Meshy armour body's set (character/armour_parts.gd BODY_SETS)
static func look_set_ok(set_id: String) -> bool:
	return set_id != "" and (not armor_set(set_id).is_empty() or ResourceLoader.exists("res://models/operators/bodies/real-armour-%s-male.glb" % set_id))

static func set_transmog(d: Dictionary, slot: String, set_id: String) -> void:
	if not look_set_ok(set_id):
		d.transmog.erase(slot)
	else:
		d.transmog[slot] = set_id

static func armor_set(id: String) -> Dictionary:
	for s in data().get("armorSets", []):
		if s.id == id:
			return s
	return {}

## a weapon's damage multiplier from its power (inventory.ts weaponDamageMultiplier)
static func damage_mult(power: float) -> float:
	return minf(DAMAGE_CAP, 1.0 + maxf(0.0, power - 100.0) / 500.0)

## operator power: the worn average (90 with nothing on) plus 2 a level (weapon-meta.ts operatorPower)
static func operator_power(d: Dictionary, level := 1) -> float:
	var ps: Array = []
	for slot in d.equipped:
		var it := worn(d, slot)
		if not it.is_empty():
			ps.append(float(it.power))
	var avg := 90.0
	if not ps.is_empty():
		avg = 0.0
		for p in ps:
			avg += p
		avg /= ps.size()
	# the season artifact's power bonus (progress/artifact.gd, cached when its perks are applied)
	return avg + LEVEL_POWER * (maxi(1, level) - 1) + float(load("res://scripts/progress/artifact.gd").cached_power)

## hull bonus from the worn armour: +1 hull for every 5 power the average piece has over 75
static func hull_bonus(d: Dictionary) -> float:
	var ps: Array = []
	for slot in ARMOR_SLOTS:
		var it := worn(d, slot)
		if not it.is_empty():
			ps.append(float(it.power))
	if ps.is_empty():
		return 0.0
	var avg := 0.0
	for p in ps:
		avg += p
	avg /= ps.size()
	return maxf(0.0, (avg - 75.0) / 5.0) + float(armour_mods(d).get("hull_add", 0.0)) + stat_hull(d)

## the model a weapon item shows (data/weapon_models.json): its own by name, the exotic model for an exotic rifle, else
## one of its frame's models picked by its name (the same item always looks the same); "" = the frame's default
const WEAPON_MODELS := "res://data/weapon_models.json"
const WEAPON_DIR := "res://models/weapons/"
static var _wm: Dictionary = {}
# --------------------------------------------------------------------------------------------- ornaments
## (owner, Jan 1 22:02 "start": Destiny's ornaments). A weapon ornament is a new look for one kind of gun: its own model
## (any of the kind's family — a scout can wear a pulse rifle's body) and finish, some with a glow. Bought once with Nex
## (profile.ornaments), worn by any gun of those kinds (the item's "orn"); gunplay.gd tints the gun with the ornament's
## finish in place of your gun colour set. Armour's looks are the transmog (set_transmog) and the colour sets.
static func ornaments_for(it: Dictionary) -> Array:
	var key := "melee" if str(it.get("slot", "")) == "melee" else Weapons.frame_for(it)
	return (data().get("ornaments", []) as Array).filter(func(o: Dictionary) -> bool: return key in (o.frames as Array))

static func ornament(id: String) -> Dictionary:
	for o in data().get("ornaments", []):
		if String(o.id) == id:
			return o
	return {}

## the ornament an item wears ({} for none, or one that doesn't fit it)
static func ornament_of(it: Dictionary) -> Dictionary:
	var o := ornament(String(it.get("orn", "")))
	return o if not o.is_empty() and ornaments_for(it).any(func(x: Dictionary) -> bool: return x.id == o.id) else {}

static func ornament_owned(profile: Dictionary, id: String) -> bool:
	return id in (profile.get("ornaments", []) as Array)

## buys an ornament with Nex: "" or why not
static func buy_ornament(profile: Dictionary, id: String) -> String:
	var o := ornament(id)
	if o.is_empty():
		return "No such ornament."
	if ornament_owned(profile, id):
		return ""
	if int(profile.get("nex", 0)) < int(o.cost):
		return "%s costs %d Nex." % [o.name, int(o.cost)]
	profile.nex = int(profile.nex) - int(o.cost)
	if not (profile.get("ornaments") is Array):
		profile.ornaments = []
	(profile.ornaments as Array).append(id)
	return ""

## puts an ornament on a gun ("" takes it off); the caller has checked it's owned
static func set_ornament(d: Dictionary, item_id: String, orn_id: String) -> String:
	var at := find_any(d, item_id)
	if at.is_empty():
		return "It's gone."
	if orn_id == "":
		(at.item as Dictionary).erase("orn")
		return ""
	if not ornaments_for(at.item).any(func(x: Dictionary) -> bool: return x.id == orn_id):
		return "That ornament doesn't fit this gun."
	at.item.orn = orn_id
	return ""

static func model_for(it: Dictionary) -> String:
	if _wm.is_empty():
		var f := FileAccess.open(WEAPON_MODELS, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_wm = d if d is Dictionary else { "frames": {} }
	var orn := ornament_of(it)
	if not orn.is_empty() and ResourceLoader.exists(WEAPON_DIR + String(orn.model)):
		return String(orn.model)
	var name := str(it.get("name", ""))
	var pick := ""
	if (_wm.get("names", {}) as Dictionary).has(name):
		pick = str(_wm.names[name])
	elif rarity_of(it) == "exotic" and str(it.get("slot", "")) != "melee" and Weapons.frame_for(it) in (_wm.get("exotic", {}).get("frames", []) as Array):
		pick = str(_wm.exotic.file)
	else:
		# by the frame the gun fires as (a scout is a MARKSMAN, a hand cannon a SIDEARM and a plain sidearm a PISTOL,
		# whatever coarse frame the catalogue gave it), so each type shows its own model (Jan 1)
		var key := "melee" if str(it.get("slot", "")) == "melee" else Weapons.frame_for(it)
		# a melee class with models of its own (the energy blade, Dec 5) shows one of those
		if key == "melee" and (_wm.get("frames", {}) as Dictionary).has("melee:" + str(it.get("cls", ""))):
			key = "melee:" + str(it.get("cls", ""))
		var list: Array = (_wm.get("frames", {}) as Dictionary).get(key, [])
		var have: Array = list.filter(func(m: Variant) -> bool: return ResourceLoader.exists(WEAPON_DIR + str(m)))
		if not have.is_empty():
			pick = str(have[absi(hash(name)) % have.size()])
	return pick if pick != "" and ResourceLoader.exists(WEAPON_DIR + pick) else ""

## the worn weapons the gun list carries: [{slot, name, frame, power, mult, cls}] in slot order
static func loadout(d: Dictionary) -> Array:
	var out: Array = []
	for slot in ["primary", "secondary", "heavy"]:
		var it := worn(d, slot)
		if not it.is_empty():
			out.append({ "slot": slot, "id": it.id, "name": it.name, "frame": str(it.get("frame", "AUTO")), "power": float(it.power), "mult": damage_mult(float(it.power)), "cls": str(it.get("cls", "")),
				"element": str(it.get("element", "BALLISTIC")), "rarity": str(it.get("rarity", "")), "mod": str(it.get("mod", "")), "model": model_for(it), "orn": String(ornament_of(it).get("id", "")), "arch": str(it.get("arch", "")),
				"runes": (it.get("runes", []) as Array).duplicate() if it.get("runes") is Array else [], "evo": int(it.get("evo", 0)) })
	return out

## a drop from the catalogue: enemies roll the loot pool, elites and bosses the boss pool too; `roll` is one uniform 0..1.
## Chance 18% / 40% / 100%; the power band sits around the operator's own. Returns the item added, or {} for no drop.
## NOVA's shell perks (gear/nova_shells.gd apply): Cipherglass lifts the drop chance, Salvage Lattice the dismantle pay
static var drop_bonus := 1.0
static var dismantle_bonus := 1.0

static func roll_drop(d: Dictionary, source: String, roll: float, op_power: float, rng_seed: int) -> Dictionary:
	var chance := minf(1.0, (1.0 if source == "boss" else (0.4 if source == "elite" else 0.18)) * drop_bonus)
	if roll >= chance:
		return {}
	var pool: Array = []
	for w in data().get("weapons", []):
		if w.via == "loot" or (source != "enemy" and w.via == "boss"):
			pool.append(w)
	# a third of drops are armour pieces from the sets
	var sets: Array = data().get("armorSets", [])
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var it: Dictionary
	var exos: Array = data().get("exoticArmor", [])
	var armour_roll := r.randf()
	if armour_roll < 0.33 and not sets.is_empty():
		var s: Dictionary = sets[r.randi() % sets.size()]
		var slot: String = ARMOR_SLOTS[r.randi() % ARMOR_SLOTS.size()]
		it = { "name": s.pieces[slot], "slot": slot, "element": s.element, "set": s.id, "frame": "", "cls": "" }
		# a boss's armour drop is a relic piece one time in four, an elite's one in twelve
		if not exos.is_empty() and r.randf() < (0.25 if source == "boss" else (0.08 if source == "elite" else 0.0)):
			it = exotic_piece(exos[r.randi() % exos.size()])
		else:
			it.atier = drop_tier(source, r.randf())      # Armor 3.0's gear tier, by where it dropped
	elif not pool.is_empty():
		var w: Dictionary = pool[r.randi() % pool.size()]
		it = { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": w.rarity }
	else:
		return {}
	it.id = "drop-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = int(clampf(op_power + r.randf_range(-15.0, 25.0) + (20.0 if source == "boss" else 0.0), 80.0, 500.0))
	it.level = 1
	it.source = "Drop"
	it.sealed = true          # an engram until decrypted (Destiny's; the ENGRAMS section of the character menu)
	if not d.has("engrams"):
		d.engrams = []
	d.engrams.append(it)
	var m := roll_mod(d, source, r.randf(), r.randf())
	if m != "":
		it.brought_mod = m       # the view's toast can say so
	return it

# --------------------------------------------------------------------------------------------- Destiny's inventory
## (owner, Dec 1: "do a inventory system like destiny"). Each slot carries what's worn plus BAG_CAP more in `items`;
## anything past that — a drop, a buy, a reward — goes to the POSTMASTER (`postmaster`, the oldest lost past
## POSTMASTER_CAP) as soon as the save is written (`settle`, called by `save`, so every way gear arrives is covered). The
## VAULT (`vault`, VAULT_CAP) holds what you stow. A locked piece can't be dismantled; dismantling pays Nex into the
## profile and materials (`materials`: Upgrade Modules, Enhancement Cores) by rarity; INFUSION feeds a higher-power piece
## of the same slot into the one you keep (it takes that power; the fuel is gone) for modules and Nex.
const BAG_CAP := 9
const VAULT_CAP := 500
const POSTMASTER_CAP := 21
const MATERIALS := { "modules": "Tuning Kit", "cores": "Alloy Core" }
## the ids dismantled or infused away (the cloud merge must not bring them back from an older copy)
const GONE_CAP := 600
## what a piece breaks down into, by rarity: Nex, modules, cores
const DISMANTLE := {
	"common": [40, 0, 0], "uncommon": [80, 0, 0], "rare": [150, 1, 0], "epic": [300, 1, 0], "legendary": [300, 1, 1],
	"exotic": [600, 1, 2],
}
## infusing into a piece of this rarity costs [modules, cores, Nex]
const INFUSE_COST := { "exotic": [1, 1, 1500], "legendary": [1, 0, 1000], "epic": [1, 0, 1000] }

## a rarity as the player reads it (the original-names pass, Dec 2: "exotic" shows as RELIC)
const RARITY_LABEL := { "exotic": "Relic", "epic": "Epic", "legendary": "Legendary", "rare": "Rare", "uncommon": "Uncommon", "common": "Common" }
static func rarity_label(r: String) -> String:
	return String(RARITY_LABEL.get(r.to_lower(), r.capitalize()))

static func rarity_of(it: Dictionary) -> String:
	var r := String(it.get("rarity", "")).to_lower()
	if r == "" and String(it.get("set", "")) != "":
		r = "legendary"          # set armour has no rarity of its own: it's a legendary set piece
	return r if DISMANTLE.has(r) else "common"

## where a piece is: {item, where: "bag" / "vault" / "postmaster" / "engrams"} ({} when it isn't anywhere)
static func find_any(d: Dictionary, id: String) -> Dictionary:
	for k in ["items", "vault", "postmaster", "engrams"]:
		for it in d.get(k, []):
			if String(it.id) == id:
				return { "item": it, "where": "bag" if k == "items" else k }
	return {}

static func is_worn(d: Dictionary, id: String) -> bool:
	return id in (d.get("equipped", {}) as Dictionary).values()

## the unequipped pieces a slot's bag holds, and whether one more fits
static func bag_count(d: Dictionary, slot: String) -> int:
	var n := 0
	for it in d.items:
		if it.slot == slot and not is_worn(d, String(it.id)):
			n += 1
	return n

static func bag_has_room(d: Dictionary, slot: String) -> bool:
	return bag_count(d, slot) < BAG_CAP

## past BAG_CAP in a slot, the newest pieces go to the Postmaster; past its cap the oldest there are lost
static func settle(d: Dictionary) -> void:
	if not d.has("postmaster"):
		d.postmaster = []
	if not d.has("vault"):
		d.vault = []
	for slot in WEAPON_SLOTS + ARMOR_SLOTS:
		while bag_count(d, slot) > BAG_CAP:
			for i in range(d.items.size() - 1, -1, -1):
				var it: Dictionary = d.items[i]
				if it.slot == slot and not is_worn(d, String(it.id)):
					d.items.remove_at(i)
					d.postmaster.append(it)
					break
	if not d.has("engrams"):
		d.engrams = []
	while d.engrams.size() > ENGRAM_CAP:
		d.postmaster.append(d.engrams.pop_back())     # Destiny's: past ten, new engrams wait at the Postmaster
	while d.postmaster.size() > POSTMASTER_CAP:
		d.postmaster.remove_at(0)
	collect(d)

static func _take(d: Dictionary, id: String) -> Dictionary:
	for k in ["items", "vault", "postmaster", "engrams"]:
		var list: Array = d.get(k, [])
		for i in list.size():
			if String(list[i].id) == id:
				var it: Dictionary = list[i]
				list.remove_at(i)
				return it
	return {}

## to the vault (from the bag or the Postmaster); "" or why not
static func to_vault(d: Dictionary, id: String) -> String:
	var at := find_any(d, id)
	if at.is_empty() or at.where == "vault":
		return "It isn't in your bag."
	if is_sealed(at.item):
		return "Decrypt it first."
	if is_worn(d, id):
		return "Take it off first."
	if d.get("vault", []).size() >= VAULT_CAP:
		return "The vault is full."
	d.vault.append(_take(d, id))
	return ""

## to the bag (from the vault or the Postmaster); "" or why not
static func to_bag(d: Dictionary, id: String) -> String:
	var at := find_any(d, id)
	if at.is_empty() or at.where == "bag":
		return ""
	if is_sealed(at.item):
		return "" if not decrypt(d, id).is_empty() else "It's gone."
	if not bag_has_room(d, String(at.item.slot)):
		return "No room — %s is full (%d)." % [String(SLOT_NAME[at.item.slot]), BAG_CAP]
	d.items.append(_take(d, id))
	return ""

static func _mark_gone(d: Dictionary, id: String) -> void:
	if not d.has("gone") or not (d.gone is Array):
		d.gone = []
	d.gone.append(id)
	if d.gone.size() > GONE_CAP:
		d.gone = d.gone.slice(d.gone.size() - GONE_CAP)

static func set_locked(d: Dictionary, id: String, on: bool) -> void:
	var at := find_any(d, id)
	if not at.is_empty():
		if on:
			at.item.locked = true
		else:
			(at.item as Dictionary).erase("locked")

static func material(d: Dictionary, m: String) -> int:
	return int((d.get("materials", {}) as Dictionary).get(m, 0))

static func add_material(d: Dictionary, m: String, n: int) -> void:
	if not d.has("materials") or not (d.materials is Dictionary):
		d.materials = {}
	d.materials[m] = maxi(0, material(d, m) + n)

## breaks a piece down: Nex into the profile, materials into the save. {ok, why, nex, modules, cores}
static func dismantle(d: Dictionary, profile: Dictionary, id: String) -> Dictionary:
	var at := find_any(d, id)
	if at.is_empty():
		return { "ok": false, "why": "It's gone." }
	if is_worn(d, id):
		return { "ok": false, "why": "You're wearing it." }
	if bool(at.item.get("locked", false)):
		return { "ok": false, "why": "It's locked." }
	if is_sealed(at.item):
		return { "ok": false, "why": "Decrypt it first." }
	var pay: Array = DISMANTLE[rarity_of(at.item)]
	_take(d, id)
	_mark_gone(d, id)
	profile.nex = int(profile.get("nex", 0)) + int(round(int(pay[0]) * dismantle_bonus))
	add_material(d, "modules", int(pay[1]))
	add_material(d, "cores", int(pay[2]))
	return { "ok": true, "why": "", "nex": int(pay[0]), "modules": int(pay[1]), "cores": int(pay[2]) }

## what infusing into `it` costs: [modules, cores, Nex] (rarer pieces cost more; commons cost a little Nex)
static func infuse_cost(it: Dictionary) -> Array:
	return INFUSE_COST.get(rarity_of(it), [0, 0, 250])

## the pieces that could feed `target`: same slot, more power, not worn, anywhere you keep things
static func infuse_fuel(d: Dictionary, target_id: String) -> Array:
	var t := find_any(d, target_id)
	if t.is_empty():
		return []
	var out: Array = []
	for k in ["items", "vault", "postmaster"]:
		for it in d.get(k, []):
			if it.slot == t.item.slot and String(it.id) != target_id and int(it.power) > int(t.item.power) and not is_worn(d, String(it.id)) and not is_sealed(it):
				out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.power) > int(b.power))
	return out

## feeds `fuel_id` into `target_id`: the target takes the fuel's power, the fuel is gone. {ok, why, power}
static func infuse(d: Dictionary, profile: Dictionary, target_id: String, fuel_id: String) -> Dictionary:
	var t := find_any(d, target_id)
	var f := find_any(d, fuel_id)
	if t.is_empty() or f.is_empty() or target_id == fuel_id:
		return { "ok": false, "why": "Pick something to reforge." }
	if f.item.slot != t.item.slot:
		return { "ok": false, "why": "Only a piece of the same slot." }
	if int(f.item.power) <= int(t.item.power):
		return { "ok": false, "why": "It has to have more power." }
	if is_worn(d, fuel_id):
		return { "ok": false, "why": "Take the other one off first." }
	if bool(f.item.get("locked", false)):
		return { "ok": false, "why": "The other one is locked." }
	var cost := infuse_cost(t.item)
	if material(d, "modules") < int(cost[0]) or material(d, "cores") < int(cost[1]) or int(profile.get("nex", 0)) < int(cost[2]):
		return { "ok": false, "why": "Costs %s." % cost_text(cost) }
	add_material(d, "modules", -int(cost[0]))
	add_material(d, "cores", -int(cost[1]))
	profile.nex = int(profile.get("nex", 0)) - int(cost[2])
	t.item.power = int(f.item.power)
	_take(d, fuel_id)
	_mark_gone(d, fuel_id)
	return { "ok": true, "why": "", "power": int(t.item.power) }

static func cost_text(cost: Array) -> String:
	var parts: Array = []
	if int(cost[0]) > 0:
		parts.append("%d Tuning Kit%s" % [int(cost[0]), "" if int(cost[0]) == 1 else "s"])
	if int(cost[1]) > 0:
		parts.append("%d Alloy Core%s" % [int(cost[1]), "" if int(cost[1]) == 1 else "s"])
	parts.append("%d Nex" % int(cost[2]))
	return " + ".join(parts)

# --------------------------------------------------------------------------------------------- mods and collections
## (owner, Dec 1: "next" → "Mods & Collections"). Every weapon and armour piece has one MOD socket; a mod, once unlocked
## (`mods`: drops roll one now and then, Apex Gear sells two a day), can go in any piece of its kind as often as you like,
## Destiny's way. Weapon mods change the gun (Weapons.Gun: mag, reload, handling, damage); armour mods add to the class's
## feats (gunplay.feats, feats.gd keys — the views and combat already read them) through `apply_mods`, `hull_add` through
## hull_bonus. COLLECTIONS (`collected`) remembers every piece you've owned and gets it back for Nex at its first power.
## mods (Jan 1: renamed off Destiny's own names — CLAUDE.md, our names only; the ids stay, so saves keep their mods)
const MODS := {
	"backup_mag": { "name": "Deep Magazine", "kind": "weapon", "text": "+30% magazine", "mag": 1.3 },
	"loader": { "name": "Quickfeed", "kind": "weapon", "text": "reloads 18% faster", "reload": 0.82 },
	"freehand": { "name": "Steady Grip", "kind": "weapon", "text": "+25 handling: draws and aims faster", "handling": 25.0 },
	"spec": { "name": "Heavy Hitter", "kind": "weapon", "text": "+7.7% damage", "damage": 1.077 },
	"optics": { "name": "Headhunter Optics", "kind": "helmet", "text": "headshots +10%", "head": 1.1 },
	"ashes": { "name": "Overcharge Capacitor", "kind": "helmet", "text": "the super charges 20% faster", "super": 1.2 },
	"induction": { "name": "Knuckle Coil", "kind": "gauntlets", "text": "melee +15%", "melee": 1.15 },
	"kickstart": { "name": "Primer Cell", "kind": "gauntlets", "text": "grenades recharge 20% faster", "grenade_rate": 1.2 },
	"dampener": { "name": "Shock Padding", "kind": "chest", "text": "10% less damage taken", "taken": 0.9 },
	"unbreakable": { "name": "Hardened Guard", "kind": "chest", "text": "the guard holds 25% more", "guard": 1.25 },
	"recuperation": { "name": "Field Mender", "kind": "legs", "text": "the shield starts recharging 25% sooner", "shield_delay": 0.75 },
	"dexterity": { "name": "Nimble Hands", "kind": "legs", "text": "+15 handling on every weapon", "handling": 15.0 },
	"resilience": { "name": "Plated Lining", "kind": "classItem", "text": "+15 hull", "hull_add": 15.0 },
	"rush": { "name": "Rush", "kind": "classItem", "text": "the dodge recharges 20% faster", "dodge_cool": 0.8 },
}
## the feats keys an armour mod multiplies (the rest — hull_add, handling — add)
const MOD_MULT := ["head", "super", "melee", "grenade_rate", "taken", "guard", "shield_delay", "dodge_cool"]
const MOD_DROP := { "enemy": 0.02, "elite": 0.1, "boss": 0.4 }
const MOD_PRICE := 2500

## the mods that fit a piece: weapon mods in any weapon, armour mods in their own slot
static func mods_for(it: Dictionary) -> Array:
	var kind := "weapon" if String(it.get("slot", "")) in WEAPON_SLOTS else String(it.get("slot", ""))
	var out: Array = []
	for id in MODS:
		if String(MODS[id].kind) == kind:
			out.append(id)
	return out

static func owns_mod(d: Dictionary, id: String) -> bool:
	return id in d.get("mods", [])

## a mod unlocked for good; true when it was new
static func unlock_mod(d: Dictionary, id: String) -> bool:
	if not MODS.has(id) or owns_mod(d, id):
		return false
	if not d.has("mods"):
		d.mods = []
	d.mods.append(id)
	return true

## puts an owned mod in a piece ("" takes it out); "" or why not
static func socket(d: Dictionary, item_id: String, mod_id: String) -> String:
	var at := find_any(d, item_id)
	if at.is_empty():
		return "It's gone."
	if mod_id == "":
		(at.item as Dictionary).erase("mod")
		return ""
	if not owns_mod(d, mod_id):
		return "You haven't unlocked %s." % String(MODS.get(mod_id, {}).get("name", mod_id))
	if mod_id not in mods_for(at.item):
		return "%s doesn't fit there." % String(MODS[mod_id].name)
	at.item.mod = mod_id
	return ""

## what the worn armour's mods add up to: {key: factor or sum}
static func armour_mods(d: Dictionary) -> Dictionary:
	var out := {}
	for slot in ARMOR_SLOTS:
		var m := String(worn(d, slot).get("mod", ""))
		if not MODS.has(m):
			continue
		for k in MODS[m]:
			if k in ["name", "kind", "text"]:
				continue
			if k in MOD_MULT:
				out[k] = float(out.get(k, 1.0)) * float(MODS[m][k])
			else:
				out[k] = float(out.get(k, 0.0)) + float(MODS[m][k])
	return out

## folds the worn armour's mods into a feats dictionary (gunplay.feats, in place)
static func apply_mods(feats: Dictionary, d: Dictionary) -> void:
	var am := armour_mods(d)
	for k in am:
		if k in MOD_MULT:
			feats[k] = float(feats.get(k, 1.0)) * float(am[k])
		elif k == "handling":
			feats[k] = float(feats.get(k, 0.0)) + float(am[k])
	preload("res://scripts/combat/subclass.gd").apply_feats(feats, build())     # aspects and fragments
	apply_exotic(feats, d)
	apply_sets(feats, d)
	if catalyzed(worn(d, "melee")):
		feats["melee"] = float(feats.get("melee", 1.0)) * 1.2      # a relic blade's catalyst
	apply_stats(feats, d)

# --------------------------------------------------------------------------------------------- engrams
## (owner, Dec 1: "make more like destiny" → Engrams & Postmaster). A drop (roll_drop) arrives SEALED, as an engram of its
## rarity, in `engrams` (ENGRAM_CAP; past that the Postmaster holds them): you don't see what it is, or its power, until it's
## decrypted in the character menu's INVENTORY (a reveal), which puts it in the bag (the Postmaster when that slot is full).
## Sealed pieces can't be worn, vaulted, dismantled or fed into infusion, and Collections only learns them once revealed.
const ENGRAM_CAP := 10
const ENGRAM_NAME := { "common": "Common Cipher", "uncommon": "Uncommon Cipher", "rare": "Rare Cipher", "epic": "Legendary Cipher",
	"legendary": "Legendary Cipher", "exotic": "Relic Cipher" }

static func is_sealed(it: Dictionary) -> bool:
	return bool(it.get("sealed", false))

## the engram's name by rarity ("Legendary Cipher")
static func engram_name(it: Dictionary) -> String:
	return String(ENGRAM_NAME.get(rarity_of(it), "Cipher"))

## what a drop says in a toast or a results line: the engram while sealed, else the piece and its power
static func drop_text(it: Dictionary) -> String:
	if is_sealed(it):
		return engram_name(it)
	return "%s (%d power)" % [String(it.get("name", "")), int(it.get("power", 0))]

## all the sealed pieces, the engram slot's first then the Postmaster's
static func sealed(d: Dictionary) -> Array:
	var out: Array = []
	for k in ["engrams", "postmaster"]:
		for it in d.get(k, []):
			if is_sealed(it):
				out.append(it)
	return out

## an engram of a set rarity (the season pass's rewards): "exotic" an exotic weapon, "legendary" a boss-tier weapon or a set
## armour piece; sealed into `engrams` like a drop. Returns the piece ({} when the catalogue has none)
static func engram_of(d: Dictionary, rarity: String, op_power: float, rng_seed: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var it: Dictionary
	var sets: Array = data().get("armorSets", [])
	var exos: Array = data().get("exoticArmor", [])
	if rarity != "exotic" and r.randf() < 0.4 and not sets.is_empty():
		var s: Dictionary = sets[r.randi() % sets.size()]
		var slot: String = ARMOR_SLOTS[r.randi() % ARMOR_SLOTS.size()]
		it = { "name": s.pieces[slot], "slot": slot, "element": s.element, "set": s.id, "frame": "", "cls": "",
			"atier": int(TIER_OF_RARITY.get(rarity, 3)) }
	elif rarity == "exotic" and not exos.is_empty() and r.randf() < 0.5:
		it = exotic_piece(exos[r.randi() % exos.size()])      # half the relic engrams are relic armour
	else:
		var want := "exotic" if rarity == "exotic" else "epic"
		var pool: Array = data().get("weapons", []).filter(func(w: Dictionary) -> bool: return String(w.rarity) == want)
		if pool.is_empty():
			return {}
		var w: Dictionary = pool[r.randi() % pool.size()]
		it = { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": w.rarity }
	it.id = "drop-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = int(clampf(op_power + r.randf_range(0.0, 20.0), 80.0, 500.0))
	it.level = 1
	it.source = "Season"
	it.sealed = true
	if not d.has("engrams"):
		d.engrams = []
	d.engrams.append(it)
	return it

## a whole armour set handed over (a unique encounter's first clear, encounters.gd): its five pieces, unsealed, exotic,
## at `power`, into the bag (the Postmaster when a slot's full, on save). Returns the pieces ([] when there's no such set)
static func grant_set(d: Dictionary, set_id: String, power: float, source: String) -> Array:
	var st := armor_set(set_id)
	if st.is_empty():
		return []
	var out: Array = []
	for slot in ARMOR_SLOTS:
		var it := { "name": st.pieces[slot], "slot": slot, "element": st.element, "set": st.id, "frame": "", "cls": "",
			"rarity": "exotic", "power": int(clampf(power, 80.0, 500.0)), "level": 1, "source": source, "atier": 5 }
		it.id = "drop-%d" % int(d.next_id)
		d.next_id = int(d.next_id) + 1
		(d.items as Array).append(it)
		out.append(it)
	return out

## decrypts an engram: the piece goes to the bag (the Postmaster when its slot's full); returns it, or {}
static func decrypt(d: Dictionary, id: String) -> Dictionary:
	var at := find_any(d, id)
	if at.is_empty() or not is_sealed(at.item):
		return {}
	var it := _take(d, id)
	it.erase("sealed")
	d.items.append(it)
	settle(d)
	return it

# --------------------------------------------------------------------------------------------- loadouts
## (owner, Dec 1: "start" → Loadouts). Destiny's loadout slots: `loadouts` holds LOADOUT_CAP slots ({} when empty), each
## {name, equipped {slot: id}, mods {id: mod}, sub (subclass.gd's choice for the class), grenade, cls}. Putting one on
## brings each piece back from the vault or the Postmaster when the bag has room, re-slots its mods (when still owned and
## fitting) and hands the subclass back to the caller (character_menu.gd saves it); pieces dismantled since are skipped.
const LOADOUT_CAP := 6

static func loadout_slots(d: Dictionary) -> Array:
	var lo: Array = d.get("loadouts", [])
	while lo.size() < LOADOUT_CAP:
		lo.append({})
	d.loadouts = lo
	return lo

## saves what's worn now (and the given subclass build / grenade) into slot `i`
static func save_loadout(d: Dictionary, i: int, name: String, sub: Dictionary, grenade: String, cls: String) -> void:
	var lo := loadout_slots(d)
	if i < 0 or i >= LOADOUT_CAP:
		return
	var eq: Dictionary = (d.get("equipped", {}) as Dictionary).duplicate()
	var mods := {}
	for slot in eq:
		var m := String(find_any(d, String(eq[slot])).get("item", {}).get("mod", ""))
		if m != "":
			mods[String(eq[slot])] = m
	lo[i] = { "name": name, "equipped": eq, "mods": mods, "sub": sub.duplicate(true), "grenade": grenade, "cls": cls }

static func clear_loadout(d: Dictionary, i: int) -> void:
	var lo := loadout_slots(d)
	if i >= 0 and i < LOADOUT_CAP:
		lo[i] = {}

## puts slot `i` on: {ok, missing (pieces gone or with no bag room), sub, grenade, cls}
static func apply_loadout(d: Dictionary, i: int) -> Dictionary:
	var lo := loadout_slots(d)
	if i < 0 or i >= LOADOUT_CAP or (lo[i] as Dictionary).is_empty():
		return { "ok": false, "missing": 0 }
	var l: Dictionary = lo[i]
	var missing := 0
	for slot in l.equipped:
		var id := String(l.equipped[slot])
		var at := find_any(d, id)
		if at.is_empty() or is_sealed(at.item):
			missing += 1
			continue
		if at.where != "bag" and to_bag(d, id) != "":
			missing += 1
			continue
		equip(d, id)
	for id in l.get("mods", {}):
		var m := String(l.mods[id])
		if owns_mod(d, m):
			socket(d, String(id), m)
	return { "ok": true, "missing": missing, "sub": l.get("sub", {}), "grenade": String(l.get("grenade", "")), "cls": String(l.get("cls", "")) }

# --------------------------------------------------------------------------------------------- armour stats
## (owner, Dec 1: "make more like destiny" → Armour stats). Every armour piece rolls Destiny's six stats; the worn pieces add
## up (capped at STAT_CAP), every 10 points is a TIER (0..10), and each tier does something real through the feats
## (`apply_stats`, called from apply_mods so every place that reads gunplay.feats gets it): Stride (mobility) runs faster
## and dodges sooner, Bulwark (resilience) takes less damage and adds hull, Reboot (recovery) starts the shield back sooner,
## Ordnance (discipline) recharges grenades, Surge (intellect) charges the super, Impact (strength) hits harder in melee. A piece keeps `stats` when it has them; otherwise
## they're rolled from its id, so every piece ever saved has the same roll for good. The class item gives +2 to each.
const STATS := ["mobility", "resilience", "recovery", "discipline", "intellect", "strength"]
## their names are ours (owner Jan 1 14:56: Destiny's own six renamed by what each does); the ids stay, so saves keep rolls
const STAT_NAME := { "mobility": "Stride", "resilience": "Bulwark", "recovery": "Reboot", "discipline": "Ordnance", "intellect": "Surge", "strength": "Impact" }
const STAT_TEXT := {
	"mobility": "run 1.2% faster and dodge 3% sooner every 10",
	"resilience": "take 1.2% less damage and +1.5 hull every 10",
	"recovery": "the shield starts back 4% sooner every 10",
	"discipline": "grenades recharge 5% faster every 10",
	"intellect": "the super charges 4% faster every 10",
	"strength": "melee hits 3% harder every 10",
}
## Armor 3.0 (owner Jan 1 15:26, "Add everything we are missing"): every point counts (no tiers of ten) up to 200 a stat
const STAT_CAP := 200
## a piece's stat total by its gear tier [low, high] (Destiny's five tiers)
const TIER_TOTAL := { 1: [48, 53], 2: [53, 58], 3: [59, 64], 4: [65, 72], 5: [73, 75] }
## the tier a piece has when it carries none (pieces from before tiers): by rarity
const TIER_OF_RARITY := { "common": 1, "uncommon": 2, "rare": 3, "epic": 4, "legendary": 4, "exotic": 5 }
## a rarity's old stat band, kept for anything that still asks
const STAT_TOTAL := { "common": [48, 53], "uncommon": [53, 58], "rare": [59, 64], "epic": [65, 72], "legendary": [65, 72], "exotic": [73, 75] }
## the archetypes (Armor 3.0's): which stat a piece rolls highest, which second; our own names
const ARCHETYPES := {
	"brawler":   { "name": "Brawler",   "primary": "strength",   "secondary": "resilience" },
	"grenadier": { "name": "Grenadier", "primary": "discipline", "secondary": "intellect" },
	"sentinel":  { "name": "Sentinel",  "primary": "resilience", "secondary": "recovery" },
	"paragon":   { "name": "Paragon",   "primary": "intellect",  "secondary": "strength" },
	"runner":    { "name": "Runner",    "primary": "mobility",   "secondary": "discipline" },
	"medic":     { "name": "Medic",     "primary": "recovery",   "secondary": "intellect" },
	"skirmisher":{ "name": "Skirmisher","primary": "mobility",   "secondary": "strength" },
	"anchor":    { "name": "Anchor",    "primary": "resilience", "secondary": "discipline" },
	"tactician": { "name": "Tactician", "primary": "recovery",   "secondary": "discipline" },
}
## a Tier 5 piece can be tuned: +TUNE to one stat, -TUNE from another
const TUNE := 5

static func tier_of(it: Dictionary) -> int:
	var t: Variant = it.get("atier", null)
	if t != null:
		return clampi(int(t), 1, 5)
	return int(TIER_OF_RARITY.get(rarity_of(it), 3))

static func archetype_of(it: Dictionary) -> String:
	var a := String(it.get("arch", ""))
	if ARCHETYPES.has(a):
		return a
	var keys := ARCHETYPES.keys()
	return String(keys[absi(hash("arch:" + String(it.get("id", it.get("name", ""))))) % keys.size()])

## a drop's tier by where it came from: plain foes 1-2, elites 2-3, bosses 3-4 (Tier 5 one time in seven)
static func drop_tier(source: String, roll: float) -> int:
	match source:
		"boss":
			return 5 if roll < 0.15 else (4 if roll < 0.65 else 3)
		"elite":
			return 3 if roll < 0.4 else 2
	return 2 if roll < 0.3 else 1

## rolls a piece's six stats from a seed (Armor 3.0): the tier sets the total, the archetype puts the most in its
## primary (to 30) and the next in its secondary (to 25), a third stat takes most of the rest (to 20), the others a point
## or two
static func roll_stats(seed_text: String, tier: int, slot: String, arch := "") -> Dictionary:
	var out := {}
	for k in STATS:
		out[k] = 0
	var r := RandomNumberGenerator.new()
	r.seed = hash("stats3:" + seed_text)
	var band: Array = TIER_TOTAL.get(clampi(tier, 1, 5), TIER_TOTAL[3])
	var total := r.randi_range(int(band[0]), int(band[1]))
	var a: Dictionary = ARCHETYPES.get(arch, ARCHETYPES.brawler)
	var p := mini(30, int(round(total * 0.41)))
	var s2 := mini(25, int(round(total * 0.34)))
	out[a.primary] = p
	out[a.secondary] = s2
	var rest := total - p - s2
	var others: Array = STATS.filter(func(k: String) -> bool: return k != a.primary and k != a.secondary)
	var third: String = others[r.randi() % others.size()]
	var t3 := mini(20, rest)
	out[third] = t3
	rest -= t3
	var i := 0
	while rest > 0:
		var k: String = others[i % others.size()]
		if int(out[k]) < 30:
			out[k] = int(out[k]) + 1
			rest -= 1
		i += 1
	return out

## a piece's stats ({} for weapons)
static func piece_stats(it: Dictionary) -> Dictionary:
	var slot := String(it.get("slot", ""))
	if slot not in ARMOR_SLOTS:
		return {}
	var st: Variant = it.get("stats")
	var out: Dictionary
	if st is Dictionary and (st as Dictionary).size() == STATS.size():
		out = (st as Dictionary).duplicate()
	else:
		out = roll_stats(String(it.get("id", it.get("name", ""))), tier_of(it), slot, archetype_of(it))
	# a Tier 5 piece's tuning: +5 to one stat, -5 from another
	var tu: Variant = it.get("tune")
	if tier_of(it) >= 5 and tu is Dictionary and out.has(String(tu.get("up", ""))) and out.has(String(tu.get("down", ""))) and tu.up != tu.down:
		out[tu.up] = int(out[tu.up]) + TUNE
		var give := mini(TUNE, int(out[tu.down]))      # never a free point: what comes off is what goes on
		out[tu.down] = int(out[tu.down]) - give
		out[tu.up] = int(out[tu.up]) - TUNE + give
	return out

## tunes a Tier 5 piece: +5 to `up`, -5 from `down` ("" for either clears it); "" or why not
static func tune(d: Dictionary, id: String, up: String, down: String) -> String:
	var at := find_any(d, id)
	if at.is_empty():
		return "It's gone."
	if tier_of(at.item) < 5:
		return "Only Tier 5 armour can be tuned."
	if up == "" or down == "":
		(at.item as Dictionary).erase("tune")
		return ""
	if up == down or up not in STATS or down not in STATS:
		return "Pick two different stats."
	at.item.tune = { "up": up, "down": down }
	return ""

static func piece_total(it: Dictionary) -> int:
	var t := 0
	var st := piece_stats(it)
	for k in st:
		t += int(st[k])
	return t

## the subclass build of whoever is playing (subclass.gd: its fragments add to or take from the stats; its aspects and
## fragments' feats come in through apply_mods)
static func build() -> Dictionary:
	return preload("res://scripts/combat/subclass.gd").current()

## what the worn armour adds up to, plus the fragments' bonuses and costs, each stat 0..STAT_CAP
static func stat_totals(d: Dictionary, bonus: Variant = null) -> Dictionary:
	var out := {}
	for k in STATS:
		out[k] = 0
	for slot in ARMOR_SLOTS:
		var st := piece_stats(worn(d, slot))
		for k in st:
			out[k] = int(out[k]) + int(st[k])
	var b: Dictionary = bonus if bonus is Dictionary else preload("res://scripts/combat/subclass.gd").stat_bonus(build())
	for k in b:
		if out.has(k):
			out[k] = int(out[k]) + int(b[k])
	for k in out:
		out[k] = clampi(int(out[k]), 0, STAT_CAP)
	return out

## a stat's tens (for the bars' notches); the effects themselves count every point (apply_stats)
static func stat_tier(v: int) -> int:
	return clampi(v / 10, 0, STAT_CAP / 10)

static func stat_tiers(d: Dictionary) -> Dictionary:
	var t := stat_totals(d)
	var out := {}
	for k in t:
		out[k] = stat_tier(int(t[k]))
	return out

## folds the tiers into a feats dictionary (in place)
static func apply_stats(feats: Dictionary, d: Dictionary) -> void:
	# every point counts (Armor 3.0): a stat's effect is its points / 10, no rounding down to tiers
	var t := {}
	var tot := stat_totals(d)
	for k in tot:
		t[k] = float(tot[k]) / 10.0
	feats["speed"] = float(feats.get("speed", 1.0)) * (1.0 + 0.012 * t.mobility)
	feats["dodge_cool"] = float(feats.get("dodge_cool", 1.0)) * (1.0 - 0.03 * t.mobility)
	feats["taken"] = float(feats.get("taken", 1.0)) * (1.0 - 0.012 * t.resilience)
	feats["shield_delay"] = float(feats.get("shield_delay", 1.0)) * (1.0 - 0.04 * t.recovery)
	feats["grenade_rate"] = float(feats.get("grenade_rate", 1.0)) * (1.0 + 0.05 * t.discipline)
	feats["super"] = float(feats.get("super", 1.0)) * (1.0 + 0.04 * t.intellect)
	feats["melee"] = float(feats.get("melee", 1.0)) * (1.0 + 0.03 * t.strength)

static func stat_hull(d: Dictionary) -> float:
	return 1.5 * float(stat_totals(d).resilience) / 10.0

## sometimes a drop brings a mod with it (one not yet unlocked); returns its id or ""
static func roll_mod(d: Dictionary, source: String, roll: float, pick: float) -> String:
	if roll >= float(MOD_DROP.get(source, 0.0)):
		return ""
	var left: Array = MODS.keys().filter(func(id: String) -> bool: return not owns_mod(d, id))
	if left.is_empty():
		return ""
	var id: String = left[int(pick * left.size()) % left.size()]
	unlock_mod(d, id)
	return id

## the collections key for a piece (a weapon by name, an armour piece by its set and slot)
static func collect_key(it: Dictionary) -> String:
	if String(it.get("set", "")) != "":
		return "a:%s:%s" % [it.set, it.slot]
	return "w:%s|%s" % [it.get("name", ""), it.get("slot", "")]

## remembers every piece held (bag, vault, Postmaster) — at the first power it was seen at
static func collect(d: Dictionary) -> void:
	if not d.has("collected") or not (d.collected is Dictionary):
		d.collected = {}
	for k in ["items", "vault", "postmaster"]:
		for it in d.get(k, []):
			if is_sealed(it):
				continue     # an engram isn't known until it's decrypted
			var key := collect_key(it)
			if not d.collected.has(key):
				d.collected[key] = { "name": it.get("name", ""), "slot": it.get("slot", ""), "element": it.get("element", "BALLISTIC"),
					"rarity": it.get("rarity", ""), "set": it.get("set", ""), "frame": it.get("frame", ""), "cls": it.get("cls", ""), "power": int(it.get("power", 100)),
					"exo": it.get("exo", ""), "atier": it.get("atier", null), "arch": it.get("arch", "") }

## what pulling a piece from Collections costs
static func collect_price(entry: Dictionary) -> int:
	var r := rarity_of(entry)
	return int(round(float(RARITY_PRICE.get("epic" if r == "legendary" else r, 600)) * 0.5))

## a fresh copy of a collected piece, into the bag (or the Postmaster when the slot's full); "" or why not
static func pull_collection(d: Dictionary, profile: Dictionary, key: String) -> String:
	var e: Dictionary = (d.get("collected", {}) as Dictionary).get(key, {})
	if e.is_empty():
		return "You've never owned that."
	var price := collect_price(e)
	if int(profile.get("nex", 0)) < price:
		return "Needs %d Nex (you have %d)." % [price, int(profile.get("nex", 0))]
	profile.nex = int(profile.nex) - price
	var it := { "name": e.name, "slot": e.slot, "element": e.element, "frame": e.frame, "cls": e.cls, "power": int(e.power), "level": 1,
		"source": "Collections", "id": "col-%d" % int(d.next_id) }
	if String(e.get("set", "")) != "":
		it.set = e.set
	if String(e.get("rarity", "")) != "":
		it.rarity = e.rarity
	if String(e.get("exo", "")) != "":
		it.exo = e.exo
	if e.get("atier", null) != null:
		it.atier = int(e.atier)      # Collections hands back the tier it was found at
	d.next_id = int(d.next_id) + 1
	d.items.append(it)
	settle(d)
	return ""

# --------------------------------------------------------------------------------------------- shops (the mall)
const PROFILE := "user://profile.json"
## Haven Home's catalogue: furnishings for Apartment 12-04, by the room slot each fills
const FURNITURE := [
	{ "id": "sofa-loft", "name": "Loft Sofa", "slot": "sofa", "price": 650, "blurb": "Low grey three-seater." },
	{ "id": "sofa-velvet", "name": "Velvet Chesterfield", "slot": "sofa", "price": 1400, "blurb": "Deep green, brass studs." },
	{ "id": "table-glass", "name": "Glass Coffee Table", "slot": "table", "price": 380, "blurb": "Smoked glass on steel." },
	{ "id": "table-oak", "name": "Oak Slab Table", "slot": "table", "price": 720, "blurb": "Live edge, waxed." },
	{ "id": "lamp-arc", "name": "Arc Floor Lamp", "slot": "lamp", "price": 240, "blurb": "Brushed steel, warm white." },
	{ "id": "lamp-neon", "name": "Neon Tube Lamp", "slot": "lamp", "price": 310, "blurb": "Nexus pink, dimmable." },
	{ "id": "rug-wool", "name": "Wool Rug", "slot": "rug", "price": 290, "blurb": "Oatmeal, hand-loomed." },
	{ "id": "rug-circuit", "name": "Circuit Rug", "slot": "rug", "price": 420, "blurb": "Black with cyan traces." },
	{ "id": "art-skyline", "name": "Nexus Skyline Print", "slot": "art", "price": 180, "blurb": "The towers at night." },
	{ "id": "art-fracture", "name": "First Light", "slot": "art", "price": 560, "blurb": "The Fracture in oils." },
	{ "id": "plant-fern", "name": "Tree Fern", "slot": "plant", "price": 140, "blurb": "Veridan Forest stock." },
	{ "id": "bed-platform", "name": "Platform Bed", "slot": "bed", "price": 980, "blurb": "Walnut, linen." },
]

static func outfit(id: String) -> Dictionary:
	for o in data().get("outfits", []):
		if o.id == id:
			return o
	return {}

static func furniture(id: String) -> Dictionary:
	for f in FURNITURE:
		if f.id == id:
			return f
	return {}

static func profile_load() -> Dictionary:
	var p := { "xp": 0, "nex": 0, "level": 1 }
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			p.merge(d, true)
	return p

static func profile_save(p: Dictionary) -> void:
	# the trophies (trophies.gd): every save checks what's newly earned and pays it into this profile before it's written
	load("res://scripts/progress/trophies.gd").sweep(p)
	(load("res://scripts/progress/safe_save.gd") as GDScript).write(PROFILE, JSON.stringify(p))   # crash-safe (progress/safe_save.gd)

## buys an outfit with the profile's Nex and wears it; returns a line for the shop. Already owned: just wears it.
static func buy_outfit(d: Dictionary, profile: Dictionary, id: String) -> String:
	var o := outfit(id)
	if o.is_empty():
		return "No such outfit"
	if id in d.outfits:
		d.outfit = id
		return "Wearing " + String(o.name)
	if o.price == null:
		return "%s isn't for sale: %s" % [o.name, o.source]
	var price := int(o.price)
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	d.outfits.append(id)
	d.outfit = id
	return "Bought %s · -%d Nex" % [o.name, price]

static func wear_outfit(d: Dictionary, id: String) -> bool:
	if id == "":
		d.outfit = ""
		return true
	if id not in d.outfits:
		return false
	d.outfit = id
	return true

static func buy_furniture(d: Dictionary, profile: Dictionary, id: String) -> String:
	var f := furniture(id)
	if f.is_empty():
		return "No such piece"
	if id in d.furniture:
		return "%s is already in the apartment" % f.name
	var price := int(f.price)
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	d.furniture.append(id)
	return "Bought %s · -%d Nex · delivered to Apartment 12-04" % [f.name, price]

# --------------------------------------------------------------------------------------------- keepsakes
## things bought in the walk-in shops that you keep (shop_interiors.gd KEEP): a pearl necklace, a sea chart, a trail lantern.
## No stats — a shelf of where you've been. `keepsakes`: id -> { name, count, line, from }
const KEEPSAKE_CAP := 99

static func add_keepsake(d: Dictionary, id: String, name: String, line: String, from: String) -> int:
	if not d.has("keepsakes") or not (d.keepsakes is Dictionary):
		d.keepsakes = {}
	var e: Dictionary = d.keepsakes.get(id, { "name": name, "count": 0, "line": line, "from": from })
	e.count = mini(int(e.count) + 1, KEEPSAKE_CAP)
	d.keepsakes[id] = e
	return int(e.count)

static func keepsake_count(d: Dictionary) -> int:
	var n := 0
	for k in d.get("keepsakes", {}):
		n += int(d.keepsakes[k].get("count", 0))
	return n

# --------------------------------------------------------------------------------------------- the Nexus court shops
## Apex Gear (the Nexus avenue's gear shop) and Rusty Trigger (the black market in the alley off tile 1): weapons from the
## catalogue and armour pieces from the sets, a stock that turns over each day. Apex sells shop and loot weapons up to
## rare plus armour; Rusty Trigger a few boss-pool epics at a mark-up and a better power roll. An item bought is a new
## item in the bag at the operator's power plus the shop's bonus, like a drop.
const RARITY_PRICE := { "common": 600, "uncommon": 1400, "rare": 3000, "epic": 6500, "exotic": 14000 }
const ARMOR_PRICE := 1800
const SHOPS := {
	"apex": { "name": "Apex Gear", "weapons": 8, "armor": 4, "rarities": ["common", "uncommon", "rare"], "via": ["shop", "loot"], "markup": 1.0, "bonus": 5, "mods": 2 },
	"rusty": { "name": "Rusty Trigger", "weapons": 6, "armor": 0, "rarities": ["epic"], "via": ["boss"], "markup": 1.5, "bonus": 15,
		"hot": 3, "exotic": true },
}
## Rusty Trigger's deeper shelves (owner, Nov 29: "black market … too little to do"): "hot" loot — rare guns that fell off
## a convoy, cheap but no shop bonus — and one exotic a week at a heavy mark-up, beside the boss-pool epics
const HOT_MARKUP := 0.7
const EXOTIC_MARKUP := 2.2
## contraband: kept for good in the gear save (`contraband`), each bought once. What they do lives where they are used:
## the scanner in street_career.gd Heat (`scanner`), the skates in racing/skate_race.gd
const CONTRABAND := {
	"scanner": { "name": "Police Scanner", "line": "Hear the units coming: you shake the heat half again as fast", "price": 9000 },
	"skates": { "name": "Street Skates", "line": "Inline skates with a grind plate: the skate races on the avenue", "price": 2500 },
	"skates-pro": { "name": "Overdrive Skates", "line": "Pro frames, hot bearings: faster skating and longer grinds", "price": 7500, "needs": "skates" },
}

static func has_contraband(d: Dictionary, id: String) -> bool:
	return id in d.get("contraband", [])

static func _daily_order(ids: Array, day: int, salt: String) -> Array:
	var keyed: Array = []
	for i in ids.size():
		keyed.append([hash("%s|%d|%s" % [salt, day, str(ids[i])]), i])
	keyed.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for kv in keyed:
		out.append(ids[kv[1]])
	return out

## today's offers: [{offer, name, slot, rarity, element, price, kind, …}]
static func shop_stock(shop: String, day: int) -> Array:
	var spec: Dictionary = SHOPS.get(shop, {})
	if spec.is_empty():
		return []
	var pool: Array = []
	for w in data().get("weapons", []):
		if String(w.rarity) in spec.rarities and String(w.via) in spec.via:
			pool.append(w)
	var out: Array = []
	for w in _daily_order(pool, day, shop).slice(0, int(spec.weapons)):
		out.append({ "offer": "w:" + String(w.id), "kind": "weapon", "name": w.name, "slot": w.slot, "rarity": w.rarity, "element": w.element, "frame": w.frame, "cls": w.cls,
			"price": int(round(float(RARITY_PRICE.get(String(w.rarity), 3000)) * float(spec.markup))) })
	if int(spec.get("hot", 0)) > 0:
		var hot: Array = []
		for w in data().get("weapons", []):
			if String(w.rarity) == "rare" and String(w.via) == "loot":
				hot.append(w)
		for w in _daily_order(hot, day, shop + "-hot").slice(0, int(spec.hot)):
			out.append({ "offer": "h:" + String(w.id), "kind": "weapon", "hot": true, "name": w.name, "slot": w.slot, "rarity": w.rarity, "element": w.element, "frame": w.frame, "cls": w.cls,
				"price": int(round(float(RARITY_PRICE.rare) * HOT_MARKUP)) })
	if bool(spec.get("exotic", false)):
		var ex: Array = []
		for w in data().get("weapons", []):
			if String(w.rarity) == "exotic" and String(w.via) == "boss":
				ex.append(w)
		for w in _daily_order(ex, int(day / 7), shop + "-exotic").slice(0, 1):
			out.append({ "offer": "x:" + String(w.id), "kind": "weapon", "exotic": true, "name": w.name, "slot": w.slot, "rarity": w.rarity, "element": w.element, "frame": w.frame, "cls": w.cls,
				"price": int(round(float(RARITY_PRICE.exotic) * EXOTIC_MARKUP)) })
		for cid in CONTRABAND:
			var c: Dictionary = CONTRABAND[cid]
			out.append({ "offer": "c:" + cid, "kind": "contraband", "id": cid, "name": c.name, "line": c.line, "price": int(c.price), "needs": String(c.get("needs", "")) })
	if int(spec.get("mods", 0)) > 0:
		for id in _daily_order(MODS.keys(), day, shop + "-mods").slice(0, int(spec.mods)):
			out.append({ "offer": "m:" + String(id), "kind": "mod", "id": id, "name": "%s mod" % MODS[id].name, "line": String(MODS[id].text), "price": MOD_PRICE })
	if int(spec.armor) > 0:
		var pieces: Array = []
		for st in data().get("armorSets", []):
			for slot in ARMOR_SLOTS:
				pieces.append([st, slot])
		for pc in _daily_order(pieces, day, shop + "-armor").slice(0, int(spec.armor)):
			var st: Dictionary = pc[0]
			out.append({ "offer": "a:%s:%s" % [st.id, pc[1]], "kind": "armor", "name": st.pieces[pc[1]], "slot": pc[1], "rarity": "rare", "element": st.element, "set": st.id,
				"price": int(round(ARMOR_PRICE * float(spec.markup))) })
	return out

## buys one offer with the profile's Nex: the item lands in the bag at the operator's power + the shop's bonus
static func buy_offer(d: Dictionary, profile: Dictionary, shop: String, offer: Dictionary, op_power: float) -> String:
	var spec: Dictionary = SHOPS.get(shop, {})
	if spec.is_empty() or offer.is_empty():
		return "Not for sale"
	var price := int(offer.price)
	if String(offer.get("kind", "")) == "contraband":
		var cid := String(offer.id)
		if not d.has("contraband"):
			d.contraband = []
		if cid in d.contraband:
			return "You already have the %s" % offer.name
		if String(offer.get("needs", "")) != "" and String(offer.needs) not in d.contraband:
			return "Needs the %s first" % String(CONTRABAND[String(offer.needs)].name)
		if int(profile.nex) < price:
			return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
		profile.nex = int(profile.nex) - price
		d.contraband.append(cid)
		return "Bought the %s · -%d Nex" % [offer.name, price]
	if String(offer.get("kind", "")) == "mod":
		if owns_mod(d, String(offer.id)):
			return "You already have %s" % offer.name
		if int(profile.nex) < price:
			return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
		profile.nex = int(profile.nex) - price
		unlock_mod(d, String(offer.id))
		return "Unlocked %s · -%d Nex · slot it from a piece's card" % [offer.name, price]
	if int(profile.nex) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.nex)]
	profile.nex = int(profile.nex) - price
	var it := { "name": offer.name, "slot": offer.slot, "element": offer.element, "frame": str(offer.get("frame", "")), "cls": str(offer.get("cls", "")) }
	if offer.has("set"):
		it.set = offer.set
	if offer.kind == "weapon":
		it.rarity = offer.rarity
	it.id = "shop-%d" % int(d.next_id)
	d.next_id = int(d.next_id) + 1
	it.power = int(clampf(op_power + (0.0 if bool(offer.get("hot", false)) else float(spec.bonus)), 80.0, 500.0))
	it.level = 1
	it.source = String(spec.name)
	d.items.append(it)
	return "Bought %s · %d power · -%d Nex" % [offer.name, int(it.power), price]

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)
