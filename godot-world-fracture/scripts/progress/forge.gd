extends RefCounted
## The forge (owner, Nov 29: Overgeared's legendary crafting, in the game's own version). Pure rules over the profile
## (`forge`: materials, known blueprints, smithing XP, the legendaries you made) and the gear save; forge_view.gd is the
## anvil you stand at.
##
##  MATERIALS come out of fights: every payment (Progression.grant) yields by its source — a quest some Scrap Alloy and a
##    Resonant Core, a boss Rift Shards, a raid Aether Thread, a unique or a scenario Void Filament — and a kill salvages
##    alloy now and then. Hidden classes / techniques (feats.gd) multiply the salvage.
##  BLUEPRINTS are what you can make: four you start with, more drop from bosses, raids, uniques and scenarios (any
##    non-exotic weapon in the catalogue, or a piece of an armour set).
##  A STRIKE spends the blueprint's materials (by rarity) and rolls the GRADE — Standard / Fine / Masterwork / Legendary —
##    on your smithing level (one level per 5 forges), the Forgemaster class and a Void Filament catalyst. Every forged item
##    carries its maker's name; a Legendary is named by its maker, rolls an exotic's perks, and the first Legendary of a
##    blueprint anywhere is told to the whole world (profile `forge.firsts` rides the cloud save to the web's
##    /api/world-story, which crowns the earliest).

const Gear := preload("res://scripts/gear/gear_store.gd")
const Feats := preload("res://scripts/progress/feats.gd")
const WorldStory := preload("res://scripts/progress/world_story.gd")

const MATERIALS := {
	"alloy": { "name": "Scrap Alloy", "color": Color(0.7, 0.68, 0.62), "text": "Salvage from any fight." },
	"core": { "name": "Resonant Core", "color": Color(0.35, 0.85, 1.0), "text": "Quests, elites, Killbox wins, army pay." },
	"shard": { "name": "Rift Shard", "color": Color(0.8, 0.45, 1.0), "text": "Bosses and raids." },
	"aether": { "name": "Aether Thread", "color": Color(1.0, 0.85, 0.4), "text": "Raids and uniques." },
	"filament": { "name": "Void Filament", "color": Color(1.0, 0.35, 0.5), "text": "Uniques and unique scenarios. Burn one at the anvil for three times the Legendary odds." },
}
## what a payment yields, by Progression.grant's source
const YIELD := {
	"quest": { "alloy": 3, "core": 1 },
	"mission": { "alloy": 3, "core": 1 },
	"boss": { "alloy": 4, "core": 2, "shard": 1 },
	"raid": { "alloy": 6, "core": 3, "shard": 2, "aether": 1 },
	"scenario": { "core": 1, "shard": 1, "filament": 1 },
	"unique": { "shard": 2, "aether": 2, "filament": 2 },
	"killbox": { "alloy": 1 },
	"killbox_win": { "alloy": 2, "core": 1 },
	"army": { "alloy": 2, "core": 1 },
	"race": { "alloy": 1 },
	"skyways": { "alloy": 1 },
}
## the chance a payment drops a new blueprint
const BLUEPRINT_DROP := { "boss": 0.3, "raid": 0.6, "unique": 1.0, "scenario": 0.5, "quest": 0.1, "mission": 0.1 }
const KILL_SALVAGE := 0.12      # a kill's chance of a Scrap Alloy
const COST := {
	"common": { "alloy": 4 },
	"uncommon": { "alloy": 6, "core": 1 },
	"rare": { "alloy": 8, "core": 2 },
	"epic": { "alloy": 10, "core": 3, "shard": 1 },
	"armor": { "alloy": 6, "core": 1 },
}
const GRADES := ["standard", "fine", "masterwork", "legendary"]
const GRADE := {
	"standard": { "name": "Standard", "power": -5, "rarity": "common", "color": Color(0.75, 0.75, 0.72) },
	"fine": { "name": "Fine", "power": 5, "rarity": "rare", "color": Color(0.35, 0.7, 1.0) },
	"masterwork": { "name": "Masterwork", "power": 15, "rarity": "epic", "color": Color(0.75, 0.45, 1.0) },
	"legendary": { "name": "Legendary", "power": 30, "rarity": "exotic", "color": Color(1.0, 0.78, 0.25) },
}
const FORGES_PER_LEVEL := 5

# ------------------------------------------------------------------------------------------------- the profile part
static func state(p: Dictionary) -> Dictionary:
	if not (p.get("forge") is Dictionary):
		p["forge"] = {}
	var f: Dictionary = p.forge
	if not (f.get("mats") is Dictionary):
		f["mats"] = {}
	if not (f.get("blueprints") is Array):
		f["blueprints"] = starters()
	if not (f.get("firsts") is Dictionary):
		f["firsts"] = {}
	if not f.has("strikes"):
		f["strikes"] = 0
	return f

static func mats(p: Dictionary, id: String) -> int:
	return int((state(p).mats as Dictionary).get(id, 0))

static func give(p: Dictionary, id: String, n: int) -> void:
	var m: Dictionary = state(p).mats
	m[id] = int(m.get(id, 0)) + n

static func level(p: Dictionary) -> int:
	return 1 + int(state(p).strikes) / FORGES_PER_LEVEL

## the four blueprints everyone starts with: the starter melee, the first rare auto rifle and sidearm in the catalogue,
## and a helmet (resolved from the catalogue so a renamed weapon never leaves a dead blueprint)
static func starters() -> Array:
	var out: Array = []
	var ws: Array = Gear.data().get("weapons", [])
	for want in [["melee", "common"], ["primary", "rare"], ["secondary", ""]]:
		for w in ws:
			if String(w.slot) == want[0] and (want[1] == "" or String(w.rarity) == want[1]) and String(w.rarity) != "exotic":
				out.append("bp:" + String(w.id))
				break
	var sets: Array = Gear.data().get("armorSets", [])
	if not sets.is_empty():
		out.append("bp:armor:%s:helmet" % String(sets[0].id))
	return out

## a blueprint id → what it makes: {id, name, slot, rarity, cost, weapon | set}
static func blueprint(bp: String) -> Dictionary:
	if bp.begins_with("bp:armor:"):
		var parts := bp.split(":")
		if parts.size() < 4:
			return {}
		var s := Gear.armor_set(parts[2])
		if s.is_empty() or not (s.pieces as Dictionary).has(parts[3]):
			return {}
		return { "id": bp, "name": String(s.pieces[parts[3]]), "slot": parts[3], "rarity": "armor", "cost": COST.armor, "set": s }
	var wid := bp.trim_prefix("bp:")
	for w in Gear.data().get("weapons", []):
		if String(w.id) == wid:
			if String(w.rarity) == "exotic":
				return {}
			return { "id": bp, "name": String(w.name), "slot": String(w.slot), "rarity": String(w.rarity), "cost": COST.get(String(w.rarity), COST.rare), "weapon": w }
	return {}

static func known(p: Dictionary) -> Array:
	var out: Array = []
	for bp in state(p).blueprints:
		var b := blueprint(String(bp))
		if not b.is_empty():
			out.append(b)
	return out

static func can_afford(p: Dictionary, b: Dictionary) -> bool:
	for m in b.cost:
		if mats(p, String(m)) < int(b.cost[m]):
			return false
	return true

# ------------------------------------------------------------------------------------------------- earning
## a payment's materials and maybe a blueprint (Progression.grant calls this); returns the toast lines
static func reward(p: Dictionary, source: String, roll: float, pick: int) -> Array:
	var lines: Array = []
	var y: Dictionary = YIELD.get(source, {})
	if y.is_empty():
		return lines
	var mult := float(Feats.mods(p).salvage) * (WorldStory.raid_mult(p) if source == "raid" else 1.0)
	var got: Array = []
	for m in y:
		var n := int(ceil(float(y[m]) * mult))
		give(p, String(m), n)
		got.append("%d %s" % [n, String(MATERIALS[m].name)])
	lines.append("SALVAGE · " + ", ".join(got))
	if roll < float(BLUEPRINT_DROP.get(source, 0.0)):
		var bp := new_blueprint(p, pick)
		if bp != "":
			lines.append("BLUEPRINT · %s — take it to the forge" % String(blueprint(bp).name))
	return lines

## a blueprint you do not know yet, picked by `pick` from what is left ("" when you know them all)
static func new_blueprint(p: Dictionary, pick: int) -> String:
	var have: Array = state(p).blueprints
	var pool: Array = []
	for w in Gear.data().get("weapons", []):
		var id := "bp:" + String(w.id)
		if String(w.rarity) != "exotic" and not have.has(id):
			pool.append(id)
	for s in Gear.data().get("armorSets", []):
		for slot in s.pieces:
			var id2 := "bp:armor:%s:%s" % [String(s.id), String(slot)]
			if not have.has(id2):
				pool.append(id2)
	if pool.is_empty():
		return ""
	var bp: String = pool[absi(pick) % pool.size()]
	have.append(bp)
	return bp

## a kill's salvage: Scrap Alloy now and then (more with the class / technique)
static func salvage_kill(p: Dictionary, roll: float) -> int:
	if roll >= KILL_SALVAGE:
		return 0
	var n := int(ceil(float(Feats.mods(p).salvage)))
	give(p, "alloy", n)
	return n

# ------------------------------------------------------------------------------------------------- the strike
## the grade odds at this anvil: {legendary, masterwork, fine} (standard is the rest)
static func odds(p: Dictionary, catalyst: bool) -> Dictionary:
	var lv := level(p)
	var leg := (0.01 + 0.002 * (lv - 1)) * float(Feats.mods(p).legend) * WorldStory.legend_mult(p) * (3.0 if catalyst else 1.0)
	leg = minf(leg, 0.5)
	var mw := minf(0.1 + 0.01 * (lv - 1), 0.35)
	return { "legendary": leg, "masterwork": mw, "fine": 0.35 }

static func grade_for(o: Dictionary, roll: float) -> String:
	if roll < float(o.legendary):
		return "legendary"
	if roll < float(o.legendary) + float(o.masterwork):
		return "masterwork"
	if roll < float(o.legendary) + float(o.masterwork) + float(o.fine):
		return "fine"
	return "standard"

## strikes the blueprint: spends the materials (and a Void Filament when `catalyst`), rolls the grade and puts the item in
## the gear save. Returns {item, grade, first} or {error}. `maker` is the operator's name; `legend_name` names a Legendary
## ("" = "<maker>'s <name>"). The caller saves the profile and the gear.
static func strike(p: Dictionary, gear: Dictionary, bp: String, op_power: float, maker: String, roll: float, catalyst := false, legend_name := "", now_ms := -1) -> Dictionary:
	var b := blueprint(bp)
	if b.is_empty() or not (state(p).blueprints as Array).has(bp):
		return { "error": "You don't know that blueprint." }
	if not can_afford(p, b):
		return { "error": "Not enough materials." }
	if catalyst and mats(p, "filament") < 1:
		return { "error": "No Void Filament to burn." }
	for m in b.cost:
		give(p, String(m), -int(b.cost[m]))
	if catalyst:
		give(p, "filament", -1)
	var g := grade_for(odds(p, catalyst), roll)
	var who := maker.strip_edges().left(16)
	if who == "":
		who = "Operator"
	var name := String(b.name)
	if g == "legendary":
		name = legend_name.strip_edges().left(28) if legend_name.strip_edges() != "" else "%s's %s" % [who, String(b.name)]
	var it := { "name": name, "slot": String(b.slot), "grade": g, "maker": who, "base": String(b.name), "source": "Forged", "level": 1 }
	if b.has("set"):
		it.set = String(b.set.id)
		it.element = String(b.set.element)
		it.frame = ""
		it.cls = ""
	else:
		var w: Dictionary = b.weapon
		it.element = String(w.element)
		it.frame = String(w.frame)
		it.cls = String(w.cls)
		it.rarity = String(GRADE[g].rarity)
	it.power = int(clampf(op_power + float(GRADE[g].power) + float(Feats.mods(p).forge_power), 80.0, 520.0))
	it.id = "forge-%d" % int(gear.next_id)
	gear.next_id = int(gear.next_id) + 1
	(gear.items as Array).append(it)
	state(p).strikes = int(state(p).strikes) + 1
	Feats.note_forge(p, g == "legendary")
	var first := false
	if g == "legendary":
		var firsts: Dictionary = state(p).firsts
		if not firsts.has(bp):
			firsts[bp] = { "at": now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0), "callsign": who.to_upper(), "name": name }
			first = true
	return { "item": it, "grade": g, "first": first }

## the banner a Legendary gets: the world's first of its blueprint if nobody on record made one earlier
static func banner(it: Dictionary, world_first: Dictionary) -> String:
	if world_first.is_empty() or String(world_first.get("callsign", "")) == String(it.maker).to_upper():
		return "WORLD FIRST · %s forged a Legendary: %s" % [String(it.maker), String(it.name)]
	return "LEGENDARY FORGED · %s — the first of these came from %s" % [String(it.name), String(world_first.get("callsign", "?"))]
