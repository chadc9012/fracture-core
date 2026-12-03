extends RefCounted
## Living shopkeepers (owner, Nov 28: "make shops and NPCs more like Shangri-La Frontier, more life like"). The named
## people who keep a counter (people.gd) sell from it themselves while they're on shift — walk up, TALK, BROWSE:
##   · their own wares, a few of each a day (sold out is sold out until tomorrow's restock)
##   · prices by how well they know you (memory.gd bands: wary +20 %, friend −10 %, close friend −20 %)
##   · one haggle a day: it works or it doesn't, and the day's answer stands (no asking again until tomorrow);
##     the odds go with how they feel about you and who they are; a failed haggle costs a little goodwill
##   · they remember what you bought last ("the usual?") and the first sale of the day warms them to you
##   · close friends get the item they keep under the counter (`regulars`)
##   · what you buy does something: food leaves you well fed (more health in the missions), coffee and stims quicken
##     your run, a plate patch hardens you — for a while of real time (profile `buffs`), applied by descent.gd
##   · Jade at Block Supply sells outfits off the gear catalogue (gear.json), at her price for you
## Node-free; the day's stock and haggles live in the people's save (memory.gd state `shops`), so tests run headless.

const Memory := preload("res://scripts/npc/memory.gd")
const People := preload("res://scripts/npc/people.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

## effects: what a ware does, and for how many minutes of real time
const EFFECTS := {
	"fed": { "label": "Well fed", "max_hp": 20.0, "blurb": "+20 health in the missions" },
	"feast": { "label": "Feasted", "max_hp": 35.0, "blurb": "+35 health in the missions" },
	"buzz": { "label": "Caffeinated", "run": 1.12, "blurb": "runs 12 % faster in the missions" },
	"rush": { "label": "Overclocked", "run": 1.2, "blurb": "runs 20 % faster in the missions" },
	"plated": { "label": "Plated", "max_hp": 30.0, "blurb": "+30 health in the missions" },
	"pampered": { "label": "Pampered", "max_hp": 25.0, "run": 1.08, "blurb": "+25 health and 8 % faster in the missions" },   # the casino spa
}

## the counters: keeper id → their stall and wares. A ware: id, name, price (Nex), stock (a day), effect, minutes,
## line (what they say handing it over); `regulars` only for close friends. "outfits" sells from the gear catalogue.
const SHOPS := {
	"rosa": { "stall": "Rosa's coffee counter", "wares": [
		{ "id": "flat-white", "name": "Flat white", "price": 14, "stock": 8, "effect": "buzz", "minutes": 20, "line": "Careful, it's hot. Heart in the foam, no charge for that." },
		{ "id": "double-shot", "name": "Double espresso", "price": 18, "stock": 6, "effect": "buzz", "minutes": 30, "line": "Two shots. Don't run into any walls." },
		{ "id": "burrito", "name": "Breakfast burrito", "price": 26, "stock": 5, "effect": "fed", "minutes": 30, "line": "Eggs, peppers, the good salsa. Eat it warm." },
		{ "id": "cinnamon-roll", "name": "Cinnamon roll", "price": 12, "stock": 6, "effect": "fed", "minutes": 15, "line": "Last of this morning's batch. Lucky you." },
		{ "id": "cortado", "name": "Rosa's off-menu cortado", "price": 20, "stock": 2, "effect": "rush", "minutes": 40, "regulars": true, "line": "Don't tell anyone I make these. Seriously." },
	] },
	"theo": { "stall": "Theo's food stall", "wares": [
		{ "id": "tacos", "name": "Street tacos (three)", "price": 24, "stock": 10, "effect": "fed", "minutes": 30, "line": "Lime's on the side. Napkins — take more napkins." },
		{ "id": "skewers", "name": "Grilled skewers", "price": 20, "stock": 8, "effect": "fed", "minutes": 25, "line": "Off the coals this minute. Mind your fingers." },
		{ "id": "lemonade", "name": "Fresh lemonade", "price": 8, "stock": 12, "effect": "buzz", "minutes": 10, "line": "Squeezed it myself. Arms like a weightlifter now." },
		{ "id": "stew", "name": "Theo's mystery stew", "price": 30, "stock": 3, "effect": "feast", "minutes": 60, "regulars": true, "line": "Family recipe. No, I won't tell you what's in it." },
	] },
	"marcus": { "stall": "the garage counter", "wares": [
		{ "id": "patch-kit", "name": "Plate patch kit", "price": 60, "stock": 3, "effect": "plated", "minutes": 30, "line": "Ceramic weave. Slap it over the chest plate, it'll hold." },
		{ "id": "shop-coffee", "name": "Garage coffee", "price": 5, "stock": 6, "effect": "buzz", "minutes": 15, "line": "It's been on the hot plate since six. Builds character." },
		{ "id": "rig-plate", "name": "Wrench's rig plating", "price": 110, "stock": 1, "effect": "plated", "minutes": 90, "regulars": true, "line": "Cut it off a Defense truck. You didn't get it from me." },
	] },
	"jade": { "stall": "Block Supply", "outfits": ["casual", "gym", "athletic", "streetwear", "explorer", "racer"], "wares": [] },
	"lin": { "stall": "Lin's noodle stall", "wares": [
		{ "id": "dan-dan", "name": "Dan dan noodles", "price": 22, "stock": 10, "effect": "fed", "minutes": 30, "line": "Chilli oil's the house one. Slurping is polite here." },
		{ "id": "pork-buns", "name": "Pork buns (two)", "price": 16, "stock": 8, "effect": "fed", "minutes": 20, "line": "Steamer's still going. Blow on them first." },
		{ "id": "milk-tea", "name": "Iced milk tea", "price": 10, "stock": 10, "effect": "buzz", "minutes": 15, "line": "Extra pearls. You look like you need them." },
		{ "id": "midnight-broth", "name": "Lin's midnight broth", "price": 34, "stock": 2, "effect": "feast", "minutes": 75, "regulars": true, "line": "Simmered since yesterday. For the ones who come back." },
	] },
	# more counters across the map (Nov 29 "next"): Neon's garage, the Sports District, the arcade, and the airports' people
	"tasha": { "stall": "the Neon garage counter", "wares": [
		{ "id": "nitro-soda", "name": "Nitro soda", "price": 9, "stock": 10, "effect": "buzz", "minutes": 15, "line": "Blue raspberry. Your tongue'll match the neon." },
		{ "id": "patch-roll", "name": "Plate patch roll", "price": 58, "stock": 3, "effect": "plated", "minutes": 30, "line": "Same stuff I wrap the bumpers in. It'll stop a round or two." },
		{ "id": "pit-lunch", "name": "Tasha's pit-crew lunch", "price": 28, "stock": 2, "effect": "feast", "minutes": 60, "regulars": true, "line": "I made two. Don't tell Benny there was a second one." },
	] },
	"mei": { "stall": "the Sports District kiosk", "wares": [
		{ "id": "sports-drink", "name": "Sports drink", "price": 7, "stock": 14, "effect": "buzz", "minutes": 15, "line": "Electrolytes! The scoreboard says you need them." },
		{ "id": "protein-bar", "name": "Protein bar", "price": 11, "stock": 10, "effect": "fed", "minutes": 20, "line": "Chocolate peanut. It's the good one." },
		{ "id": "team-shake", "name": "The team's recovery shake", "price": 24, "stock": 2, "effect": "rush", "minutes": 40, "regulars": true, "line": "The players get these. You didn't get it from me!" },
	] },
	"ivy": { "stall": "the arcade's snack counter", "wares": [
		{ "id": "energy-can", "name": "Energy drink", "price": 8, "stock": 12, "effect": "buzz", "minutes": 20, "line": "Cherry Overload. Nobody's ever finished two." },
		{ "id": "nachos", "name": "Arcade nachos", "price": 14, "stock": 8, "effect": "fed", "minutes": 20, "line": "Extra cheese. Wipe your fingers before you touch my machines." },
	] },
	"zahra": { "stall": "Zahra's stall in the Solara terminal", "wares": [
		{ "id": "dates", "name": "Medjool dates", "price": 15, "stock": 10, "effect": "fed", "minutes": 25, "line": "From my cousin's grove. Sweeter than anything in the city." },
		{ "id": "mint-tea", "name": "Mint tea", "price": 8, "stock": 12, "effect": "buzz", "minutes": 15, "line": "Hot tea in the desert cools you down. Trust me." },
		{ "id": "spiced-lamb", "name": "Spiced lamb wrap", "price": 26, "stock": 5, "effect": "feast", "minutes": 45, "line": "My mother's spice mix. Don't ask, she won't tell me either." },
		{ "id": "saffron-cake", "name": "Saffron cake", "price": 32, "stock": 1, "effect": "feast", "minutes": 75, "regulars": true, "line": "One a day, for friends. Today, that's you." },
	] },
	"kiri": { "stall": "Kiri's cargo crates", "wares": [
		{ "id": "rations", "name": "Field rations", "price": 18, "stock": 8, "effect": "fed", "minutes": 40, "line": "Military surplus. Tastes like cardboard, keeps you going." },
		{ "id": "ceramic-plate", "name": "Ceramic trauma plate", "price": 95, "stock": 2, "effect": "plated", "minutes": 60, "line": "Fell off a supply drop. Probably." },
	] },
	"leilani": { "stall": "the resort desk", "wares": [
		{ "id": "coconut", "name": "Fresh coconut", "price": 10, "stock": 10, "effect": "buzz", "minutes": 15, "line": "Straw's paper. We look after the reef here." },
		{ "id": "poke", "name": "Poke bowl", "price": 27, "stock": 6, "effect": "fed", "minutes": 35, "line": "Caught this morning, by Sol, out past the point." },
		{ "id": "sunset-plate", "name": "The sunset platter", "price": 38, "stock": 1, "effect": "feast", "minutes": 90, "regulars": true, "line": "For guests who come back. Watch the sun go down while you eat it." },
	] },
	"brann": { "stall": "Brann's expedition kit", "wares": [
		{ "id": "trail-mix", "name": "Trail mix", "price": 9, "stock": 10, "effect": "fed", "minutes": 20, "line": "Nuts, raisins, and a lot of chocolate. Don't tell the hikers." },
		{ "id": "thermos", "name": "Thermos of black coffee", "price": 12, "stock": 6, "effect": "buzz", "minutes": 30, "line": "It's strong. It has to be, up there." },
		{ "id": "climbing-plate", "name": "Climber's chest plate", "price": 80, "stock": 2, "effect": "plated", "minutes": 45, "line": "Made for rockfall. Works on bullets, I'm told." },
	] },
	"dex": { "stall": "Dex's repair stall", "wares": [
		{ "id": "stim", "name": "Overclock stim", "price": 45, "stock": 4, "effect": "rush", "minutes": 20, "line": "Legal-ish. Don't take two." },
		{ "id": "plate-gel", "name": "Plate gel", "price": 55, "stock": 3, "effect": "plated", "minutes": 30, "line": "Fills the cracks in your armour. Smells like burnt sugar." },
		{ "id": "ghost-chip", "name": "Dex's ghost chip", "price": 90, "stock": 1, "effect": "rush", "minutes": 60, "regulars": true, "line": "I wrote the firmware. Nobody else has one. Keep it that way." },
	] },
}

static func keeps_shop(id: String) -> bool:
	return SHOPS.has(id)

static func stall(id: String) -> String:
	return String(SHOPS.get(id, {}).get("stall", ""))

## open while the keeper is at work at their place (not walking a route, not off shift)
static func open_at(id: String, hour: float) -> bool:
	if not keeps_shop(id):
		return false
	var w := People.where(People.by_id(id), hour)
	return String(w.get("activity", "")) == "work"

## the price multiplier for how they feel about you
static func price_mult(affinity: int) -> float:
	match Memory.band(affinity):
		"wary":
			return 1.2
		"friend":
			return 0.9
		"close":
			return 0.8
	return 1.0

## the wares on offer to you today (regulars-only items only for close friends): each with its price for you and
## what's left
static func wares(s: Dictionary, id: String, today: String) -> Array:
	var shop: Dictionary = SHOPS.get(id, {})
	var a := Memory.affinity(s, id)
	var deal := haggled(s, id, today) == "yes"
	var out: Array = []
	for w in shop.get("wares", []):
		if bool(w.get("regulars", false)) and Memory.band(a) != "close":
			continue
		var o: Dictionary = (w as Dictionary).duplicate()
		o.kind = "ware"
		o.cost = cost(int(w.price), a, deal)
		o.left = left(s, id, String(w.id), today)
		out.append(o)
	for oid in shop.get("outfits", []):
		var g := Gear.outfit(String(oid))
		if g.is_empty() or g.price == null:
			continue
		out.append({ "id": String(oid), "name": "%s outfit" % String(g.name), "kind": "outfit", "price": int(g.price),
			"cost": cost(int(g.price), a, deal), "left": 1, "line": "Good pick. That one's going to look sharp on you." })
	return out

static func cost(price: int, affinity: int, deal := false) -> int:
	return maxi(1, int(round(float(price) * price_mult(affinity) * (0.85 if deal else 1.0))))

## the day's book for a keeper: {date, sold: {ware: n}, haggle: "" | "yes" | "no"} — a new day restocks
static func book(s: Dictionary, id: String, today: String) -> Dictionary:
	if not s.has("shops") or not (s.shops is Dictionary):
		s.shops = {}
	var b: Dictionary = s.shops.get(id, {})
	if String(b.get("date", "")) != today:
		b = { "date": today, "sold": {}, "haggle": "" }
		s.shops[id] = b
	return b

static func left(s: Dictionary, id: String, ware: String, today: String) -> int:
	for w in SHOPS.get(id, {}).get("wares", []):
		if String(w.id) == ware:
			return maxi(0, int(w.stock) - int(book(s, id, today).sold.get(ware, 0)))
	return 0

static func haggled(s: Dictionary, id: String, today: String) -> String:
	return String(book(s, id, today).get("haggle", ""))

## what they say to a haggle, by personality (voiced: data/dialogue/street_life.json)
const HAGGLE_YES := { "warm": "Oh, go on then — fifteen off, just for today.", "cheerful": "Ha! You're good at this. Fifteen off!", "chatty": "You remind me of my cousin. Fine, fine — fifteen off today.",
		"gruff": "…Fifteen off. Don't make it a habit.", "proud": "I don't usually. Today, fifteen off.", "cynical": "Somebody taught you well. Fifteen off.", "shy": "Um — okay. Fifteen off?", "nervous": "Sure, sure, fifteen off, just — sure." }
const HAGGLE_NO := { "warm": "Sorry, love, I can't go lower. Margins.", "cheerful": "Nice try! Prices are prices.", "chatty": "If I gave everyone a discount I'd be eating my own stock.",
		"gruff": "No.", "proud": "My prices are fair. They stay.", "cynical": "Everyone's a negotiator. No.", "shy": "I — can't, sorry.", "nervous": "The boss would — no, I can't, sorry." }

## the odds a haggle works: how they feel about you, then who they are
static func haggle_odds(s: Dictionary, id: String) -> float:
	var a := float(Memory.affinity(s, id))
	var mood := { "warm": 0.12, "cheerful": 0.12, "chatty": 0.1, "shy": 0.05, "nervous": 0.08, "proud": -0.1, "gruff": -0.12, "cynical": -0.15 }
	return clampf(0.3 + a / 200.0 + float(mood.get(String(People.by_id(id).get("personality", "")), 0.0)), 0.05, 0.9)

## haggle once a day: the day's roll is fixed by the date (asking again changes nothing). Returns {ok, line}.
static func haggle(s: Dictionary, id: String, today: String) -> Dictionary:
	var b := book(s, id, today)
	var p := People.by_id(id)
	if String(b.haggle) == "yes":
		return { "ok": true, "line": "We already shook on it. Fifteen off, today only." }
	if String(b.haggle) == "no":
		return { "ok": false, "line": "Asked and answered. Prices are on the board." }
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today + ":" + id)
	var ok := rng.randf() < haggle_odds(s, id)
	b.haggle = "yes" if ok else "no"
	if not ok:
		Memory.nudge(s, id, -2.0, "haggled hard")
	var pers := String(p.get("personality", "warm"))
	return { "ok": ok, "line": String((HAGGLE_YES if ok else HAGGLE_NO).get(pers, "Fifteen off." if ok else "No.")) }

## what they say when you open the counter: the usual, or what's good today
static func pitch(s: Dictionary, id: String, today: String) -> String:
	var last := String(Memory.person(s, id).get("last_bought", ""))
	var a := Memory.affinity(s, id)
	if last != "" and a >= 0:
		for w in wares(s, id, today):
			if String(w.id) == last:
				return ("The usual? %s." % String(w.name)) if int(w.left) > 0 else ("Out of %s today, sorry — try something else?" % String(w.name).to_lower())
	if Memory.band(a) == "wary":
		return "Cash first. What do you want?"
	if Memory.band(a) == "close":
		return "For you? I've got something under the counter today."
	return "Take a look — it's all fresh today."

## buys a ware (or an outfit) at today's price for you. Changes the profile's Nex (and the gear save for outfits) and
## the people's save; `now` is unix seconds for the buff clock. Returns {ok, line}.
static func buy(s: Dictionary, id: String, ware: String, today: String, profile: Dictionary, now: int, gear := {}) -> Dictionary:
	var pick := {}
	for w in wares(s, id, today):
		if String(w.id) == ware:
			pick = w
	if pick.is_empty():
		return { "ok": false, "line": "That's not something I sell." }
	if int(pick.left) <= 0:
		return { "ok": false, "line": "Sold out — come back tomorrow, I restock first thing." }
	if String(pick.kind) == "outfit" and not gear.is_empty() and ware in (gear.get("outfits", []) as Array):
		return { "ok": false, "line": "You already own that one. Looks good on you, too." }
	var price := int(pick.cost)
	if int(profile.get("nex", 0)) < price:
		return { "ok": false, "line": "That's %d Nex. You're %d short." % [price, price - int(profile.get("nex", 0))] }
	profile.nex = int(profile.nex) - price
	var b := book(s, id, today)
	if String(pick.kind) == "outfit":
		if not gear.is_empty():
			(gear.outfits as Array).append(ware)
			gear.outfit = ware
	else:
		b.sold[ware] = int(b.sold.get(ware, 0)) + 1
		give(profile, String(pick.effect), int(pick.minutes), now)
	var p := Memory.person(s, id)
	var first_today := String(p.get("bought_on", "")) != today
	p.last_bought = ware
	p.bought_on = today
	if first_today:
		Memory.nudge(s, id, 2.0, "bought " + String(pick.name).to_lower())
	var fx := String(EFFECTS.get(String(pick.get("effect", "")), {}).get("label", ""))
	return { "ok": true, "line": String(pick.line), "paid": price, "effect": fx }

## a buff: the strongest of its kind wins, the clock runs from now (a second coffee tops it up, never stacks)
static func give(profile: Dictionary, effect: String, minutes: int, now: int) -> void:
	if not EFFECTS.has(effect):
		return
	if not profile.has("buffs") or not (profile.buffs is Dictionary):
		profile.buffs = {}
	var until := now + minutes * 60
	profile.buffs[effect] = maxi(int(profile.buffs.get(effect, 0)), until)

## what's in force now: {max_hp: bonus, run: multiplier, labels: [..]} — the biggest health bonus and the fastest run
static func active(profile: Dictionary, now: int) -> Dictionary:
	var out := { "max_hp": 0.0, "run": 1.0, "labels": [] }
	var b: Dictionary = profile.get("buffs", {}) if profile.get("buffs", {}) is Dictionary else {}
	for k in b:
		if int(b[k]) <= now or not EFFECTS.has(k):
			continue
		var e: Dictionary = EFFECTS[k]
		out.max_hp = maxf(float(out.max_hp), float(e.get("max_hp", 0.0)))
		out.run = maxf(float(out.run), float(e.get("run", 1.0)))
		(out.labels as Array).append("%s · %d min" % [String(e.label), int(ceil((int(b[k]) - now) / 60.0))])
	return out

## sets a mission's operator up with what's in force (player.gd max_hp / run_mult)
static func apply_to(op: Object, profile: Dictionary, now: int) -> Dictionary:
	var a := active(profile, now)
	if op and "max_hp" in op:
		op.max_hp = 100.0 + float(a.max_hp)
		op.hp = op.max_hp
		op.run_mult = float(a.run)
	return a
