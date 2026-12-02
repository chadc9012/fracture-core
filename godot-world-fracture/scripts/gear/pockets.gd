extends RefCounted
## What the operator carries, GTA's inventory (owner, Dec 1: "Start", after the character menu's report that GTA's
## interaction menu was missing): snacks and armour plates bought TO GO at a shopkeeper's counter (merchants.gd wares)
## ride in the profile's `pockets` instead of being eaten on the spot, and come out of the quick menu
## (front/quick_menu.gd) when you want them — food and drink put hull back now and give the ware's buff for its minutes,
## a plate patch fills the shield and plates you. Node-free over the profile dictionary (Gear.profile_load / save).

const Merchants := preload("res://scripts/npc/merchants.gd")

const MAX_EACH := 10          # GTA's carry limit per snack
## what using one does now, by the ware's effect: hull back, shield back (a fraction of the shield's max; 1 = full)
const USE := {
	"fed": { "hull": 35.0, "kind": "snack" },
	"feast": { "hull": 70.0, "kind": "snack" },
	"buzz": { "hull": 10.0, "kind": "drink" },
	"rush": { "hull": 15.0, "kind": "drink" },
	"plated": { "shield": 1.0, "kind": "armour" },
}

static func pockets(profile: Dictionary) -> Dictionary:
	if not profile.has("pockets") or not (profile.pockets is Dictionary):
		profile.pockets = {}
	return profile.pockets

## everything carried, as rows {id, name, effect, minutes, count, kind} (snacks, then drinks, then armour; by name)
static func list(profile: Dictionary) -> Array:
	var out: Array = []
	var p := pockets(profile)
	for id in p:
		var e: Dictionary = p[id]
		if int(e.get("count", 0)) <= 0:
			continue
		var row := e.duplicate()
		row.id = id
		row.kind = String(USE.get(String(e.get("effect", "")), {}).get("kind", "snack"))
		out.append(row)
	var order := { "snack": 0, "drink": 1, "armour": 2 }
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.kind != b.kind:
			return int(order.get(a.kind, 3)) < int(order.get(b.kind, 3))
		return String(a.name) < String(b.name))
	return out

static func count(profile: Dictionary, id: String) -> int:
	return int((pockets(profile).get(id, {}) as Dictionary).get("count", 0))

## buys `ware` from `keeper` to carry: the counter's price, stock and goodwill exactly as eating it there would be
## (Merchants.buy), but the buff waits in your pocket. {ok, line, paid} — not ok when the pockets are full of it.
static func to_go(state: Dictionary, keeper: String, ware: String, today: String, profile: Dictionary, now: int) -> Dictionary:
	var pick := {}
	for w in Merchants.wares(state, keeper, today):
		if String(w.id) == ware:
			pick = w
	if pick.is_empty() or String(pick.get("kind", "ware")) != "ware" or not USE.has(String(pick.get("effect", ""))):
		return { "ok": false, "line": "That one doesn't travel." }
	if count(profile, ware) >= MAX_EACH:
		return { "ok": false, "line": "You can't carry any more of those." }
	var before: Variant = (profile.get("buffs", {}) as Dictionary).duplicate() if profile.get("buffs") is Dictionary else null
	var r := Merchants.buy(state, keeper, ware, today, profile, now)
	if not bool(r.get("ok", false)):
		return r
	# Merchants.buy gave the buff on the spot: put the buffs back as they were, the ware goes in the pocket
	if before == null:
		profile.erase("buffs")
	else:
		profile.buffs = before
	var p := pockets(profile)
	var e: Dictionary = p.get(ware, { "name": String(pick.name), "effect": String(pick.effect), "minutes": int(pick.minutes), "count": 0 })
	e.count = int(e.count) + 1
	p[ware] = e
	r.line = "To go — in your pocket. " + String(r.line)
	r.effect = ""
	return r

## takes one out and uses it: the buff for its minutes (Merchants.give) and what it does now. {ok, name, hull, shield,
## label} — hull is the health to give back, shield the fraction of the shield to refill.
static func use(profile: Dictionary, id: String, now: int) -> Dictionary:
	var p := pockets(profile)
	if not p.has(id) or int(p[id].get("count", 0)) <= 0:
		return { "ok": false }
	var e: Dictionary = p[id]
	e.count = int(e.count) - 1
	if int(e.count) <= 0:
		p.erase(id)
	Merchants.give(profile, String(e.effect), int(e.minutes), now)
	var u: Dictionary = USE.get(String(e.effect), {})
	return { "ok": true, "name": String(e.name), "hull": float(u.get("hull", 0.0)), "shield": float(u.get("shield", 0.0)),
		"label": String(Merchants.EFFECTS.get(String(e.effect), {}).get("label", "")), "kind": String(u.get("kind", "snack")) }
