extends RefCounted
## What the game sells for real money (owner, Dec 2: "add price system for premium pass and another as conversion from real
## money to Nex in game"). Two kinds of Google Play in-app product:
##   pass   the premium season pass (season.gd): one-time per season, acknowledged, never consumed — owning it unlocks
##          the premium track (Season.grant_pass)
##   nex    Nex packs: consumed on purchase so they can be bought again; the bigger packs carry bonus Nex
## `usd` is the LIST price the game shows when the store can't be reached; the price a player actually pays is the one set
## for the product in the Google Play Console, and iap.gd shows the store's own localized price once it has it. The ids
## here must match the Console's product ids exactly.
## `grant` is the only thing that adds a bought item to the profile: once per order (`purchases` remembers order ids), so a
## purchase replayed by the store (restores, retries) never pays twice.

const PRODUCTS := {
	"season_pass_s1": { "kind": "pass", "season": "s1", "name": "Premium Season Pass", "text": "Every premium reward, two titles, two Relic ciphers.", "usd": 9.99 },
	"season_plus_s1": { "kind": "plus", "season": "s1", "name": "Premium+ Season Pass", "text": "The premium pass, 20 ranks skipped at once, and the title TRAILBLAZER.", "usd": 19.99 },
	"season_upgrade_s1": { "kind": "upgrade", "season": "s1", "name": "Upgrade to Premium+", "text": "For pass owners: 20 ranks skipped at once and the title TRAILBLAZER.", "usd": 9.99 },
	"nex_500": { "kind": "nex", "name": "500 Nex", "nex": 500, "bonus": 0, "usd": 0.99 },
	"nex_2800": { "kind": "nex", "name": "2,800 Nex", "nex": 2500, "bonus": 300, "usd": 4.99 },
	"nex_6000": { "kind": "nex", "name": "6,000 Nex", "nex": 5000, "bonus": 1000, "usd": 9.99 },
	"nex_13000": { "kind": "nex", "name": "13,000 Nex", "nex": 10000, "bonus": 3000, "usd": 19.99 },
	"nex_35000": { "kind": "nex", "name": "35,000 Nex", "nex": 25000, "bonus": 10000, "usd": 49.99 },
}
const NEX_PACKS := ["nex_500", "nex_2800", "nex_6000", "nex_13000", "nex_35000"]
const PURCHASES_CAP := 200

static func pass_for(season_id: String, kind := "pass") -> String:
	for id in PRODUCTS:
		if String(PRODUCTS[id].kind) == kind and String(PRODUCTS[id].season) == season_id:
			return id
	return ""

## which season products a profile can still buy, in shelf order: the pass and Premium+ before either is owned, the
## upgrade once only the pass is
static func season_offers(p: Dictionary) -> Array:
	var Season := preload("res://scripts/progress/season.gd")
	var sid := String(Season.SEASON.id)
	if Season.has_plus(p):
		return []
	if Season.owned(p):
		return [pass_for(sid, "upgrade")].filter(func(x: String) -> bool: return x != "")
	return [pass_for(sid, "pass"), pass_for(sid, "plus")].filter(func(x: String) -> bool: return x != "")

## why a season product can't be bought now ("" when it can)
static func season_block(p: Dictionary, id: String) -> String:
	var kind := String(PRODUCTS.get(id, {}).get("kind", ""))
	var Season := preload("res://scripts/progress/season.gd")
	match kind:
		"pass":
			return "You already own the premium pass." if Season.owned(p) else ""
		"plus":
			if Season.has_plus(p):
				return "You already own Premium+."
			return "You own the pass — the upgrade to Premium+ is the one for you." if Season.owned(p) else ""
		"upgrade":
			if Season.has_plus(p):
				return "You already own Premium+."
			return "" if Season.owned(p) else "The upgrade is for pass owners — Premium+ is the whole thing."
	return ""

static func is_consumable(id: String) -> bool:
	return String(PRODUCTS.get(id, {}).get("kind", "")) == "nex"

## the list price, "$9.99"
static func list_price(id: String) -> String:
	return "$%.2f" % float(PRODUCTS.get(id, {}).get("usd", 0.0))

## Nex a pack gives (with its bonus)
static func nex_of(id: String) -> int:
	var p: Dictionary = PRODUCTS.get(id, {})
	return int(p.get("nex", 0)) + int(p.get("bonus", 0))

## Nex per list dollar, for the store's "best value" tag
static func nex_per_dollar(id: String) -> float:
	return float(nex_of(id)) / maxf(0.01, float(PRODUCTS.get(id, {}).get("usd", 1.0)))

static func best_value() -> String:
	var best := ""
	for id in NEX_PACKS:
		if best == "" or nex_per_dollar(id) > nex_per_dollar(best):
			best = id
	return best

static func owned_order(p: Dictionary, order_id: String) -> bool:
	for o in p.get("purchases", []):
		if o is Dictionary and String(o.get("order", "")) == order_id:
			return true
	return false

## a confirmed purchase into the profile: Nex for a pack, the premium pass for a pass. "" when it was paid (or had been
## already: a replayed order pays nothing); else why not. `order_id` is the store's order id (the token when it has none).
static func grant(p: Dictionary, product_id: String, order_id: String, now_unix: int = -1) -> String:
	var prod: Dictionary = PRODUCTS.get(product_id, {})
	if prod.is_empty():
		return "Unknown product %s." % product_id
	if order_id == "":
		return "No order id."
	if owned_order(p, order_id):
		return ""
	match String(prod.kind):
		"nex":
			p.nex = int(p.get("nex", 0)) + nex_of(product_id)
		"pass", "plus", "upgrade":
			var Season := preload("res://scripts/progress/season.gd")
			if String(prod.season) != String(Season.SEASON.id):
				return "That pass is for another season."
			if String(prod.kind) == "pass":
				Season.grant_pass(p)
			else:
				Season.grant_plus(p)       # an upgrade granted without the pass (a restore out of order) still gives the pass
	var list: Array = p.get("purchases", []) if p.get("purchases") is Array else []
	list.append({ "order": order_id, "product": product_id, "at": now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system()) })
	while list.size() > PURCHASES_CAP:
		list.pop_front()
	p["purchases"] = list
	return ""
