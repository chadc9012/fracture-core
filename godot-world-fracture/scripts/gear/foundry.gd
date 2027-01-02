extends RefCounted
## The foundry (owner, Jan 2 11:24 "Warframe": Warframe's foundry, our names). Blueprints and parts, built on a
## real-time clock.
##   PARTS       the gear save's `parts` {id: count}: Alloy Plate and Circuit Braid from the foes you kill (a share of
##               kills, gunplay.gd), a Neural Core from a boss or a keeper, Fracture Shards from a cleared dungeon or
##               lost sector (dungeon_view.gd)
##   BLUEPRINTS  the profile's `blueprints` (owned ids): the basic ones everyone has, the rest bought with Nex
##   BUILD       a blueprint with its parts and Nex starts a build (the gear save's `foundry`, at most QUEUE at once);
##               it is ready at its time, real time, the game open or not; CLAIM takes it; RUSH finishes it at once for
##               Nex (RUSH_NEX a minute left)
## What comes out: the six foundry weapons (data/gear.json via "foundry"), a Reforge Core (mastery.gd), the ammo
## synths and the boosts (collections.gd consumables).
const Gear := preload("res://scripts/gear/gear_store.gd")

const PARTS := {
	"alloy_plate": { "name": "Alloy Plate", "from": "foes you kill" },
	"circuit_braid": { "name": "Circuit Braid", "from": "foes you kill (fewer)" },
	"neural_core": { "name": "Neural Core", "from": "bosses and lost-sector keepers" },
	"fracture_shard": { "name": "Fracture Shard", "from": "cleared dungeons and lost sectors" },
}
## a kill's share of parts (rolled per kill in gunplay.gd)
const KILL_DROPS := { "alloy_plate": 0.25, "circuit_braid": 0.1 }

## makes: "weapon:<catalogue id>", "part:reforge_core", "consumable:<collections id>", "gear:<profile flag>" (built
## once: the Skywing, combat/skywing.gd)
const BLUEPRINTS := {
	"bp-reforge-core": { "name": "Reforge Core", "makes": "part:reforge_core", "mins": 60, "nex": 1000, "price": 0,
		"needs": { "neural_core": 1, "alloy_plate": 20, "circuit_braid": 8, "fracture_shard": 2 } },
	"bp-special-synth": { "name": "Special Ammo Synth", "makes": "consumable:special-synth", "mins": 2, "nex": 0, "price": 0,
		"needs": { "alloy_plate": 4, "circuit_braid": 1 } },
	"bp-heavy-synth": { "name": "Heavy Ammo Synth", "makes": "consumable:heavy-synth", "mins": 5, "nex": 0, "price": 0,
		"needs": { "alloy_plate": 8, "circuit_braid": 3 } },
	"bp-field-ration": { "name": "Field Ration", "makes": "consumable:field-ration", "mins": 10, "nex": 100, "price": 800,
		"needs": { "alloy_plate": 6, "circuit_braid": 4 } },
	"bp-forgeline": { "name": "Forgeline Carbine", "makes": "weapon:fnd-forgeline", "mins": 120, "nex": 2000, "price": 2500,
		"needs": { "alloy_plate": 40, "circuit_braid": 15, "neural_core": 1 } },
	"bp-anvil": { "name": "Anvil Breacher", "makes": "weapon:fnd-anvil", "mins": 120, "nex": 2000, "price": 2500,
		"needs": { "alloy_plate": 45, "circuit_braid": 12, "neural_core": 1 } },
	"bp-longwire": { "name": "Longwire", "makes": "weapon:fnd-longwire", "mins": 180, "nex": 3000, "price": 3500,
		"needs": { "alloy_plate": 35, "circuit_braid": 20, "neural_core": 1, "fracture_shard": 2 } },
	"bp-rivet": { "name": "Rivet Sidearm", "makes": "weapon:fnd-rivet", "mins": 90, "nex": 1500, "price": 2000,
		"needs": { "alloy_plate": 30, "circuit_braid": 10 } },
	"bp-crucible": { "name": "Crucible LMG", "makes": "weapon:fnd-crucible", "mins": 240, "nex": 4000, "price": 4500,
		"needs": { "alloy_plate": 60, "circuit_braid": 20, "neural_core": 2, "fracture_shard": 3 } },
	"bp-skywing": { "name": "Skywing (flight suit)", "makes": "gear:skywing", "mins": 240, "nex": 5000, "price": 4000, "once": true,
		"needs": { "alloy_plate": 80, "circuit_braid": 30, "neural_core": 3, "fracture_shard": 4 } },
	"bp-smeltblade": { "name": "Smeltblade", "makes": "weapon:fnd-smeltblade", "mins": 120, "nex": 2000, "price": 2500,
		"needs": { "alloy_plate": 40, "circuit_braid": 8, "fracture_shard": 2 } },
}
const QUEUE := 3
const RUSH_NEX := 40

static func now() -> int:
	return int(Time.get_unix_time_from_system())

static func part(d: Dictionary, id: String) -> int:
	return int((d.get("parts", {}) as Dictionary).get(id, 0))

static func add_part(d: Dictionary, id: String, n: int) -> void:
	if not (d.get("parts") is Dictionary):
		d.parts = {}
	d.parts[id] = part(d, id) + n

static func owns(p: Dictionary, bp: String) -> bool:
	return BLUEPRINTS.has(bp) and (int(BLUEPRINTS[bp].price) == 0 or bp in (p.get("blueprints", []) as Array))

## buys a blueprint: "" or why not
static func buy(p: Dictionary, bp: String) -> String:
	if not BLUEPRINTS.has(bp):
		return "No such blueprint."
	if owns(p, bp):
		return ""
	var c := int(BLUEPRINTS[bp].price)
	if int(p.get("nex", 0)) < c:
		return "The %s blueprint costs %d Nex." % [BLUEPRINTS[bp].name, c]
	p.nex = int(p.get("nex", 0)) - c
	if not (p.get("blueprints") is Array):
		p.blueprints = []
	(p.blueprints as Array).append(bp)
	return ""

## what's still missing for a build: {part: short by} (Nex as "nex")
static func missing(d: Dictionary, p: Dictionary, bp: String) -> Dictionary:
	var b: Dictionary = BLUEPRINTS[bp]
	var out := {}
	for k in b.needs:
		var short := int(b.needs[k]) - part(d, k)
		if short > 0:
			out[k] = short
	if int(p.get("nex", 0)) < int(b.nex):
		out.nex = int(b.nex) - int(p.get("nex", 0))
	return out

static func queue(d: Dictionary) -> Array:
	if not (d.get("foundry") is Array):
		d.foundry = []
	return d.foundry

## starts a build: "" or why not
static func build(d: Dictionary, p: Dictionary, bp: String, t := -1) -> String:
	if not BLUEPRINTS.has(bp):
		return "No such blueprint."
	if not owns(p, bp):
		return "You don't have the %s blueprint." % BLUEPRINTS[bp].name
	if queue(d).size() >= QUEUE:
		return "The foundry builds %d at a time." % QUEUE
	if bool(BLUEPRINTS[bp].get("once", false)):
		var flag := String(BLUEPRINTS[bp].makes).get_slice(":", 1)
		if bool(p.get(flag, false)) or queue(d).any(func(j): return String(j.bp) == bp):
			return "You have the %s already." % BLUEPRINTS[bp].name
	var miss := missing(d, p, bp)
	if not miss.is_empty():
		var bits: Array = []
		for k in miss:
			bits.append("%d %s" % [int(miss[k]), "Nex" if k == "nex" else String(PARTS[k].name)])
		return "Needs " + ", ".join(bits) + " more."
	var b: Dictionary = BLUEPRINTS[bp]
	for k in b.needs:
		d.parts[k] = part(d, k) - int(b.needs[k])
	p.nex = int(p.get("nex", 0)) - int(b.nex)
	var start := now() if t < 0 else t
	queue(d).append({ "bp": bp, "start": start, "done": start + int(b.mins) * 60 })
	return ""

static func left(job: Dictionary, t := -1) -> int:
	return maxi(0, int(job.done) - (now() if t < 0 else t))

static func rush_cost(job: Dictionary, t := -1) -> int:
	return ceili(left(job, t) / 60.0) * RUSH_NEX

## finishes a build at once for Nex: "" or why not
static func rush(d: Dictionary, p: Dictionary, i: int, t := -1) -> String:
	var q := queue(d)
	if i < 0 or i >= q.size():
		return "No such build."
	var c := rush_cost(q[i], t)
	if c <= 0:
		return ""
	if int(p.get("nex", 0)) < c:
		return "Rushing it costs %d Nex." % c
	p.nex = int(p.get("nex", 0)) - c
	q[i].done = (now() if t < 0 else t)
	return ""

## takes a finished build: the thing made ({} when it isn't ready). A weapon goes in as a sealed engram
static func claim(d: Dictionary, p: Dictionary, i: int, t := -1) -> Dictionary:
	var q := queue(d)
	if i < 0 or i >= q.size() or left(q[i], t) > 0:
		return {}
	var job: Dictionary = q[i]
	q.remove_at(i)
	var makes := String(BLUEPRINTS[job.bp].makes)
	var kind := makes.get_slice(":", 0)
	var what := makes.get_slice(":", 1)
	match kind:
		"part":
			add_part(d, what, 1)
			return { "kind": "part", "id": what, "name": String(BLUEPRINTS[job.bp].name) }
		"gear":
			p[what] = true
			return { "kind": "gear", "id": what, "name": String(BLUEPRINTS[job.bp].name) }
		"consumable":
			if not (p.get("consumables") is Dictionary):
				p.consumables = {}
			p.consumables[what] = int((p.consumables as Dictionary).get(what, 0)) + 1
			return { "kind": "consumable", "id": what, "name": String(BLUEPRINTS[job.bp].name) }
		"weapon":
			var w := {}
			for c in Gear.data().get("weapons", []):
				if String(c.id) == what:
					w = c
			if w.is_empty():
				return {}
			var it := { "name": w.name, "slot": w.slot, "element": w.element, "frame": w.frame, "cls": w.cls, "rarity": w.rarity }
			it.id = "drop-%d" % int(d.get("next_id", 1))
			d.next_id = int(d.get("next_id", 1)) + 1
			it.power = int(clampf(Gear.operator_power(d, int(p.get("level", 1))) + 5.0, 80.0, 500.0)) if d.has("equipped") else 120
			it.level = 1
			it.source = "Foundry"
			it.sealed = true
			if not d.has("engrams"):
				d.engrams = []
			d.engrams.append(it)
			return { "kind": "weapon", "id": what, "name": String(w.name), "item": it }
	return {}

## a kill's parts (gunplay.gd): rolls from KILL_DROPS, a boss's or elite's adds a Neural Core; {part: n}
static func kill_parts(rolls: Array, boss := false) -> Dictionary:
	var out := {}
	var i := 0
	for k in KILL_DROPS:
		if i < rolls.size() and float(rolls[i]) < float(KILL_DROPS[k]):
			out[k] = 1
		i += 1
	if boss:
		out.neural_core = 1
	return out

static func time_text(secs: int) -> String:
	if secs <= 0:
		return "READY"
	if secs >= 3600:
		return "%dh %02dm" % [secs / 3600, (secs % 3600) / 60]
	return "%dm %02ds" % [secs / 60, secs % 60]
