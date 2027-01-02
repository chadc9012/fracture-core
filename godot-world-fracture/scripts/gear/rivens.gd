extends RefCounted
## Riven mods (owner, Jan 2 11:24 "Warframe": Warframe's rivens, our names — "Fault Mods"). A Fault Mod is for one
## weapon type (a frame: AUTO, SHOTGUN, SIDEARM ...) and drops VEILED from a lost-sector keeper or a dungeon boss.
##   UNVEIL    it shows its challenge (kills, or headshots, with a weapon of its type); done, its rolls show
##   ROLLS     two or three good rolls, and a third of the time a bad one: damage, magazine, reload, handling
##   REROLL    new rolls for Fracture Shards (the foundry's part), dearer every time (REROLL_COST a roll, up to REROLL_CAP)
##   ATTACH    one to a weapon of its type (it.fault = its id), once your Mastery Rank is MR_GATE; the weapon's numbers
##             in play take its rolls (gunplay.gd)
## Kept in the gear save's `faults` [{id, frame, veiled, goal, kind, done, rolls, rerolls}].
const Mastery := preload("res://scripts/gear/mastery.gd")

const MR_GATE := 1
const DROP_BOSS := 0.15          # a dungeon boss's chance
const DROP_KEEPER := 0.25        # a lost-sector keeper's
const REROLL_COST := 2           # Fracture Shards, times the rerolls done + 1
const REROLL_CAP := 10
const STATS := {
	"damage": { "name": "Damage", "good": [0.06, 0.22], "bad": [-0.12, -0.04], "pct": true },
	"mag": { "name": "Magazine", "good": [0.1, 0.45], "bad": [-0.25, -0.08], "pct": true },
	"reload": { "name": "Reload speed", "good": [0.06, 0.25], "bad": [-0.2, -0.06], "pct": true },
	"handling": { "name": "Handling", "good": [6.0, 24.0], "bad": [-15.0, -5.0], "pct": false },
}
const CHALLENGES := [["kills", 40], ["kills", 60], ["heads", 20], ["heads", 30]]
## the types a Fault Mod rolls for (the frames carried in the catalogue, and melee)
const FRAMES := ["AUTO", "PULSE", "SMG", "SNIPER", "SHOTGUN", "FUSION", "SIDEARM", "AUTO_SHOTGUN", "COMBAT_SHOTGUN", "TRACE", "LMG", "HEAVY", "MELEE"]

static func faults(d: Dictionary) -> Array:
	if not (d.get("faults") is Array):
		d.faults = []
	return d.faults

static func frame_of(it: Dictionary) -> String:
	return "MELEE" if String(it.get("slot", "")) == "melee" else String(it.get("frame", "AUTO"))

static func find(d: Dictionary, id: String) -> Dictionary:
	for f in faults(d):
		if String(f.id) == id:
			return f
	return {}

static func _rolls(r: RandomNumberGenerator) -> Array:
	var keys: Array = STATS.keys()
	var out: Array = []
	var n := 2 if r.randf() < 0.5 else 3
	var pool := keys.duplicate()
	for i in n:
		var k: String = pool[r.randi() % pool.size()]
		pool.erase(k)
		var g: Array = STATS[k].good
		out.append({ "stat": k, "v": snappedf(r.randf_range(float(g[0]), float(g[1])), 0.01) })
	if r.randf() < 1.0 / 3.0 and not pool.is_empty():
		var k: String = pool[r.randi() % pool.size()]
		var b: Array = STATS[k].bad
		out.append({ "stat": k, "v": snappedf(r.randf_range(float(b[0]), float(b[1])), 0.01) })
	return out

## a new veiled Fault Mod into the save
static func grant(d: Dictionary, rng_seed: int, frame := "") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	var fr := frame if frame != "" else String(FRAMES[r.randi() % FRAMES.size()])
	var ch: Array = CHALLENGES[r.randi() % CHALLENGES.size()]
	var f := { "id": "fault-%d" % int(d.get("next_id", 1)), "frame": fr, "veiled": true, "kind": ch[0], "goal": int(ch[1]), "done": 0,
		"rolls": [], "rerolls": 0, "seed": rng_seed }
	d.next_id = int(d.get("next_id", 1)) + 1
	faults(d).append(f)
	return f

## a kill with a weapon of `frame` (head: a headshot) toward the veiled ones of that type; the ids unveiled by it
static func note_kill(d: Dictionary, frame: String, head: bool) -> Array:
	var out: Array = []
	for f in faults(d):
		if not bool(f.veiled) or String(f.frame) != frame:
			continue
		if String(f.kind) == "kills" or (String(f.kind) == "heads" and head):
			f.done = mini(int(f.goal), int(f.done) + 1)
			if int(f.done) >= int(f.goal):
				unveil(f)
				out.append(String(f.id))
	return out

static func unveil(f: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(f.get("seed", 1)) * 31 + 7
	f.veiled = false
	f.rolls = _rolls(r)

## new rolls for Fracture Shards: "" or why not
static func reroll(d: Dictionary, id: String, rng_seed: int) -> String:
	var f := find(d, id)
	if f.is_empty():
		return "No such Fault Mod."
	if bool(f.veiled):
		return "Unveil it first."
	var cost := reroll_cost(f)
	var have := int((d.get("parts", {}) as Dictionary).get("fracture_shard", 0))
	if have < cost:
		return "A reroll costs %d Fracture Shards (you have %d)." % [cost, have]
	d.parts.fracture_shard = have - cost
	var r := RandomNumberGenerator.new()
	r.seed = rng_seed
	f.rolls = _rolls(r)
	f.rerolls = int(f.rerolls) + 1
	return ""

static func reroll_cost(f: Dictionary) -> int:
	return mini(REROLL_CAP, REROLL_COST * (int(f.get("rerolls", 0)) + 1))

## attaches one to a weapon item (taking any other off it, and it off any other): "" or why not
static func attach(d: Dictionary, profile: Dictionary, fault_id: String, item: Dictionary) -> String:
	var f := find(d, fault_id)
	if f.is_empty():
		return "No such Fault Mod."
	if bool(f.veiled):
		return "Unveil it first."
	if Mastery.mastery_rank(profile) < MR_GATE:
		return "Fault Mods open at Mastery Rank %d." % MR_GATE
	if String(f.frame) != frame_of(item):
		return "It's for a %s." % _frame_name(String(f.frame))
	for k in ["items", "vault", "postmaster"]:
		for it in d.get(k, []):
			if String(it.get("fault", "")) == fault_id:
				it.erase("fault")
	item.fault = fault_id
	return ""

static func detach(item: Dictionary) -> void:
	item.erase("fault")

static func _frame_name(fr: String) -> String:
	return "melee weapon" if fr == "MELEE" else fr.replace("_", " ").to_lower()

## the weapon's Fault Mod's rolls as factors: {damage, mag, reload, handling}
static func bonus(d: Dictionary, item: Dictionary) -> Dictionary:
	var out := { "damage": 1.0, "mag": 1.0, "reload": 1.0, "handling": 0.0 }
	var f := find(d, String(item.get("fault", "")))
	if f.is_empty() or bool(f.veiled) or String(f.frame) != frame_of(item):
		return out
	for rl in f.rolls:
		var v := float(rl.v)
		match String(rl.stat):
			"damage": out.damage *= 1.0 + v
			"mag": out.mag *= 1.0 + v
			"reload": out.reload *= 1.0 + v
			"handling": out.handling += v
	return out

static func text(f: Dictionary) -> String:
	if bool(f.veiled):
		return "VEILED %s FAULT MOD — %d / %d %s with a %s" % [String(f.frame).replace("_", " "), int(f.done), int(f.goal),
			"kills" if String(f.kind) == "kills" else "headshot kills", _frame_name(String(f.frame))]
	var bits: Array = []
	for rl in f.rolls:
		var st: Dictionary = STATS[rl.stat]
		var v := float(rl.v)
		bits.append(("%+d%% %s" % [roundi(v * 100.0), st.name]) if bool(st.pct) else ("%+d %s" % [roundi(v), st.name]))
	return "%s FAULT MOD — %s" % [String(f.frame).replace("_", " "), ",  ".join(bits)]
