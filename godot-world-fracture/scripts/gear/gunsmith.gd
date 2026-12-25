extends RefCounted
## The gunsmith (owner, Dec 25 17:11: "Add a gunsmith to some weapon shops stores so you can evolve your weapons with
## runes"). A bench in three weapon shops (SMITHS: Rusty Trigger and Apex Gear on the Nexus avenue, Iris Kade's
## Weaponsmith counter in Highwatch). Pure rules over the gear save; the screen is gear/gunsmith_view.gd.
##
##   EVOLVE   a weapon climbs STAGES (Stock → Tuned → Runed → Awakened → Mythic). Each stage costs Nex (from the
##            profile), modules and cores (the dismantle materials), adds power and opens one more rune socket. Rarity
##            caps how far a gun can go (MAX_STAGE): a common stops at Runed, an epic and up reach Mythic.
##   RUNES    the nine runes (the same nine as the web build's Godforge, src/game/godforge.ts): carried in the gear
##            save's `runes` {id: count}, bought at a smith's counter (three a day, the same for everyone that day,
##            each smith its own) or won (the first clear of a unique encounter, encounters.gd). Socketing uses one up;
##            taking one out gives it back. Some runes reject each other (CONFLICTS), so a build is a choice.
##   IN A FIGHT  gunplay.gd asks `hit(runes, hits, …)` on every bolt that lands and applies what it says (an extra
##            factor, a chain, a burst, a freeze, a spore cloud, a flash stun); Reap heals on a kill and Ward cuts the
##            damage taken while the gun is in hand (close_combat.gd incoming).

const Gear := preload("res://scripts/gear/gear_store.gd")

const RUNES := {
	"STORM": { "name": "Storm Rune", "text": "Every 4th hit chains lightning to 2 nearby enemies.", "color": Color(0.5, 0.8, 1.0), "price": 3500 },
	"EMBER": { "name": "Ember Rune", "text": "Every 5th hit detonates a thermal burst.", "color": Color(1.0, 0.5, 0.2), "price": 3500 },
	"FROST": { "name": "Frost Rune", "text": "+30% damage to slowed or frozen enemies; every 6th hit freezes.", "color": Color(0.7, 0.95, 1.0), "price": 3000 },
	"BLOOM": { "name": "Bloom Rune", "text": "Every 4th hit blooms corrosive spores on the enemy and those beside it.", "color": Color(0.55, 1.0, 0.4), "price": 3000 },
	"SUN": { "name": "Sun Rune", "text": "Every 6th hit flares and stuns enemies close by.", "color": Color(1.0, 0.9, 0.45), "price": 4000 },
	"DEVOUR": { "name": "Devour Rune", "text": "Every 8th hit releases what it stored: +150% damage.", "color": Color(0.75, 0.3, 1.0), "price": 4500 },
	"RIFT": { "name": "Rift Rune", "text": "+25% damage to elites and bosses.", "color": Color(0.9, 0.35, 0.6), "price": 5000 },
	"WARD": { "name": "Ward Rune", "text": "Take 15% less damage while it is in your hands.", "color": Color(0.85, 0.85, 0.95), "price": 4500 },
	"REAP": { "name": "Reap Rune", "text": "Every kill restores 6 health.", "color": Color(0.85, 0.15, 0.2), "price": 4000 },
}
const ORDER := ["STORM", "EMBER", "FROST", "BLOOM", "SUN", "DEVOUR", "RIFT", "WARD", "REAP"]
## pairs that cannot share a weapon
const CONFLICTS := [["EMBER", "FROST"], ["SUN", "BLOOM"], ["DEVOUR", "WARD"]]

## the evolution ladder: [name, Nex, modules, cores, power added at this stage]; sockets = the stage's index
const STAGES := [
	["Stock", 0, 0, 0, 0],
	["Tuned", 1500, 2, 0, 5],
	["Runed", 4000, 4, 1, 10],
	["Awakened", 9000, 6, 3, 15],
	["Mythic", 20000, 10, 6, 20],
]
const MAX_STAGE := { "common": 2, "uncommon": 2, "rare": 3, "epic": 4, "legendary": 4, "exotic": 4 }
const POWER_CEIL := 550
const WEAPON_SLOTS := ["primary", "secondary", "heavy"]

## the benches: who stands at each, their line, and the seed that gives each its own three runes a day
const SMITHS := {
	"rusty": { "name": "DEZ VARGA", "title": "BACK-ROOM GUNSMITH", "line": "Bring me steel and I'll teach it a trick. No receipts.", "seed": 31 },
	"apex": { "name": "CALIBRATOR RUIZ", "title": "APEX GUNSMITH", "line": "Bring me what's rattling. I'll find why — then I'll make it sing.", "seed": 47 },
	"highwatch": { "name": "IRIS KADE", "title": "WEAPONSMITH · RUNE BENCH", "line": "A rune is a promise the gun keeps. Choose the promise.", "seed": 59 },
}
const DAILY := 3

# ------------------------------------------------------------------------------------------------ the weapon's state
static func is_weapon(it: Dictionary) -> bool:
	return String(it.get("slot", "")) in WEAPON_SLOTS

static func stage(it: Dictionary) -> int:
	return clampi(int(it.get("evo", 0)), 0, STAGES.size() - 1)

static func stage_name(it: Dictionary) -> String:
	return String(STAGES[stage(it)][0])

static func max_stage(it: Dictionary) -> int:
	return int(MAX_STAGE.get(Gear.rarity_of(it), 2))

static func sockets(it: Dictionary) -> int:
	return stage(it)

static func runes_of(it: Dictionary) -> Array:
	return (it.get("runes", []) as Array) if it.get("runes") is Array else []

## what the next stage costs: {stage, name, nex, modules, cores, power} or {} at the top
static func next_cost(it: Dictionary) -> Dictionary:
	var s := stage(it) + 1
	if s > max_stage(it):
		return {}
	var row: Array = STAGES[s]
	return { "stage": s, "name": row[0], "nex": row[1], "modules": row[2], "cores": row[3], "power": row[4] }

# ------------------------------------------------------------------------------------------------ the bench
## evolves weapon `id` one stage: pays, adds power, opens a socket. Returns the line to show
static func evolve(d: Dictionary, profile: Dictionary, id: String) -> String:
	var at := Gear.find_any(d, id)
	if at.is_empty() or not is_weapon(at.item):
		return "Bring a weapon to the bench."
	var it: Dictionary = at.item
	var c := next_cost(it)
	if c.is_empty():
		return "%s is as far as a %s goes." % [it.name, Gear.rarity_of(it)] if stage(it) < STAGES.size() - 1 else "%s is Mythic. Nothing left to give it." % it.name
	if int(profile.get("nex", 0)) < int(c.nex):
		return "Needs %d Nex (you have %d)" % [int(c.nex), int(profile.get("nex", 0))]
	if Gear.material(d, "modules") < int(c.modules):
		return "Needs %d modules (you have %d) — dismantle rare and up" % [int(c.modules), Gear.material(d, "modules")]
	if Gear.material(d, "cores") < int(c.cores):
		return "Needs %d cores (you have %d) — dismantle legendary and exotic" % [int(c.cores), Gear.material(d, "cores")]
	profile.nex = int(profile.get("nex", 0)) - int(c.nex)
	Gear.add_material(d, "modules", -int(c.modules))
	Gear.add_material(d, "cores", -int(c.cores))
	it.evo = int(c.stage)
	it.power = mini(int(it.get("power", 0)) + int(c.power), POWER_CEIL)
	if not (it.get("runes") is Array):
		it.runes = []
	return "%s evolved: %s · +%d power · %d rune socket%s" % [it.name, String(c.name).to_upper(), int(c.power), int(c.stage), "" if int(c.stage) == 1 else "s"]

static func runes_owned(d: Dictionary) -> int:
	var n := 0
	for k in (d.get("runes", {}) as Dictionary):
		n += int(d.runes[k])
	return n

static func have(d: Dictionary, rune: String) -> int:
	return int((d.get("runes", {}) as Dictionary).get(rune, 0))

static func give_rune(d: Dictionary, rune: String, n := 1) -> void:
	if not RUNES.has(rune):
		return
	if not (d.get("runes") is Dictionary):
		d.runes = {}
	d.runes[rune] = maxi(0, have(d, rune) + n)

static func conflict(rune: String, on: Array) -> String:
	for pair in CONFLICTS:
		if rune == pair[0] and on.has(pair[1]):
			return String(pair[1])
		if rune == pair[1] and on.has(pair[0]):
			return String(pair[0])
	return ""

## binds one carried rune into weapon `id`. Returns the line to show
static func socket(d: Dictionary, id: String, rune: String) -> String:
	var at := Gear.find_any(d, id)
	if at.is_empty() or not is_weapon(at.item) or not RUNES.has(rune):
		return "Nothing to bind."
	var it: Dictionary = at.item
	var on := runes_of(it)
	if on.has(rune):
		return "%s already carries the %s." % [it.name, RUNES[rune].name]
	if have(d, rune) <= 0:
		return "You carry no %s." % RUNES[rune].name
	if on.size() >= sockets(it):
		return "No free socket. Evolve %s for another." % it.name if stage(it) < max_stage(it) else "Every socket on %s is full." % it.name
	var clash := conflict(rune, on)
	if clash != "":
		return "The %s rejects the %s." % [RUNES[rune].name, RUNES[clash].name]
	on.append(rune)
	it.runes = on
	give_rune(d, rune, -1)
	return "%s bound to %s" % [RUNES[rune].name, it.name]

static func unsocket(d: Dictionary, id: String, rune: String) -> String:
	var at := Gear.find_any(d, id)
	if at.is_empty():
		return "It's gone."
	var on := runes_of(at.item)
	if not on.has(rune):
		return "Not socketed."
	on.erase(rune)
	at.item.runes = on
	give_rune(d, rune, 1)
	return "%s released from %s" % [RUNES[rune].name, at.item.name]

## a smith's three runes today (the same for everyone that day, each smith its own)
static func daily_runes(smith: String, day: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = day * 1009 + int(SMITHS.get(smith, {}).get("seed", 7))
	var pool: Array = ORDER.duplicate()
	var out: Array = []
	for i in DAILY:
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out

static func buy_rune(d: Dictionary, profile: Dictionary, smith: String, rune: String, day: int) -> String:
	if not daily_runes(smith, day).has(rune):
		return "Not on the bench today."
	var price := int(RUNES[rune].price)
	if int(profile.get("nex", 0)) < price:
		return "Needs %d Nex (you have %d)" % [price, int(profile.get("nex", 0))]
	profile.nex = int(profile.get("nex", 0)) - price
	give_rune(d, rune)
	return "Bought a %s · -%d Nex" % [RUNES[rune].name, price]

## every weapon the bench can work on (the bag and the vault; worn first)
static func bench_weapons(d: Dictionary) -> Array:
	var out: Array = []
	for k in ["items", "vault"]:
		for it in d.get(k, []):
			if is_weapon(it) and not Gear.is_sealed(it):
				out.append(it)
	out.sort_custom(func(a, b): return int(Gear.is_worn(d, String(a.id))) > int(Gear.is_worn(d, String(b.id))) or (Gear.is_worn(d, String(a.id)) == Gear.is_worn(d, String(b.id)) and int(a.power) > int(b.power)))
	return out

# ------------------------------------------------------------------------------------------------ in a fight
## a bolt landed with a runed gun: `hits` counts this gun's landed hits (this one included), `chilled` the target is
## slowed or frozen, `tough` an elite or boss. Returns {mult, chain, burst, freeze, bloom, stun} (counts / flags)
static func hit(runes: Array, hits: int, chilled: bool, tough: bool) -> Dictionary:
	var out := { "mult": 1.0, "chain": 0, "burst": false, "freeze": false, "bloom": false, "stun": false }
	if runes.is_empty():
		return out
	if runes.has("STORM") and hits % 4 == 0:
		out.chain = 2
	if runes.has("EMBER") and hits % 5 == 0:
		out.burst = true
	if runes.has("FROST"):
		if chilled:
			out.mult *= 1.3
		if hits % 6 == 0:
			out.freeze = true
	if runes.has("BLOOM") and hits % 4 == 0:
		out.bloom = true
	if runes.has("SUN") and hits % 6 == 0:
		out.stun = true
	if runes.has("DEVOUR") and hits % 8 == 0:
		out.mult *= 2.5
	if runes.has("RIFT") and tough:
		out.mult *= 1.25
	return out

const REAP_HEAL := 6.0
const WARD_TAKEN := 0.85
