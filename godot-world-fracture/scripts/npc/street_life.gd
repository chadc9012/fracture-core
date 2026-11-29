extends RefCounted
## The named people's lives with each other (owner, Nov 28: "more like Shangri-La Frontier, more life like"): who knows
## whom, and what they say when they're both out — a shift handover, a regular at the counter, an old rivalry, a crush
## nobody mentions. npc_street.gd brings two of them together (a friend off work walks over to one at work), turns them
## to each other and plays the exchange as speech bubbles you overhear walking past; and people greet you as you pass,
## as well as they know you (memory.gd bands). Pure data and picking, node-free (tests/npc/street_life_test.gd).

const Memory := preload("res://scripts/npc/memory.gd")

## [a, b, kind, exchanges]: each exchange a list of [speaker, line] — speaker "a" or "b". Kinds: friends, regular,
## colleagues, rivals, family, crush, wary.
const TIES := [
	["rosa", "samuel", "regular", [
		[["b", "Rosa, the usual, if you would."], ["a", "Already pouring it, Mr Adeyemi. Extra hot."], ["b", "You spoil me. My students never did."]],
		[["a", "Did you finish the crossword?"], ["b", "Seventeen across defeats me. 'Broken world', eight letters."], ["a", "…Fracture?"], ["b", "Hm. Too soon, I think."]],
	]],
	["marcus", "priya", "colleagues", [
		[["b", "Spark plugs, two boxes, signed for. You owe me a coffee."], ["a", "I owe you nothing. Leave them by the lift."]],
		[["a", "You're late."], ["b", "The Skyways lane was shut again. Drones."], ["a", "Hmph. Next time cut through the plaza."]],
	]],
	["theo", "jonah", "friends", [
		[["a", "Kid! You eaten today?"], ["b", "I'm fine, Theo, honestly."], ["a", "That wasn't a yes. Sit. Tacos."]],
		[["b", "Learned a new one. Want to hear it?"], ["a", "After the rush. Play it for the queue — they tip better hungry."]],
	]],
	["dana", "luis", "colleagues", [
		[["a", "Quiet day. One fender-bender, one lost dog."], ["b", "Quiet days make me nervous."], ["a", "Everything makes you nervous, Luis."]],
		[["b", "Any trouble?"], ["a", "The Operator was in again. Kept their head down."], ["b", "For now."]],
	]],
	["jade", "mei", "friends", [
		[["a", "Mei! Seats for Friday?"], ["b", "Front row. Don't tell my manager."], ["a", "My lips are sealed. And stitched. New collection."]],
		[["b", "Is that jacket from your shop?"], ["a", "Staff discount. Don't look at the price tag, it'll hurt."]],
	]],
	["nina", "jade", "rivals", [
		[["a", "I see Block Supply is still… open."], ["b", "Still cheaper than the Galleria, too."], ["a", "Quality costs, darling."]],
		[["b", "Lovely scarf, Nina. We had it last season."], ["a", "And I'm wearing it this one. That's the difference."]],
	]],
	["kofi", "tony", "wary", [
		[["a", "Russo. Recruiting?"], ["b", "Consulting. Import, export."], ["a", "Of what?"], ["b", "Opportunity."]],
	]],
	["elena", "samuel", "family", [
		[["b", "Elena, you look tired, child."], ["a", "Double shift, Uncle. The Fracture wards are full again."], ["b", "Then sit with me a minute. Just one."]],
	]],
	["rosa", "marcus", "crush", [
		[["b", "Coffee. Black."], ["a", "You always say that like I'll forget."], ["b", "…You never do."], ["a", "No. I never do."]],
	]],
	["gloria", "marcus", "colleagues", [
		[["a", "My crane's hydraulics are crying again, Wrench."], ["b", "Bring it in after six. And stop overloading it."]],
	]],
	["vale", "dana", "colleagues", [
		[["a", "Officer Kim. Anything on the Rift side?"], ["b", "Lights in the fog again, Captain. Nobody went in."], ["a", "Good. Keep it that way."]],
	]],
	# Neon City
	["lin", "ivy", "regular", [
		[["b", "Lin! Arcade's dead, I'm starving."], ["a", "Sit. Milk tea's already made — I saw you coming."]],
		[["a", "You're going to ruin your eyes on those machines."], ["b", "That's why I come here. Your broth fixes everything."]],
	]],
	["dex", "kai", "colleagues", [
		[["b", "Dex, the nav keeps rebooting at the tunnel."], ["a", "Because you're running pirated firmware, Kai."], ["b", "…Can you fix it?"], ["a", "For double."]],
	]],
	["vex", "hana", "friends", [
		[["b", "Vex, two on the list, they're with me."], ["a", "They're with you every night, Hana."], ["b", "I'm very popular."]],
	]],
	["silas", "vex", "colleagues", [
		[["a", "Table six is counting cards."], ["b", "Want them out?"], ["a", "Let them win one more. Then out."]],
	]],
	["rhea", "marco", "colleagues", [
		[["a", "Night shift's all yours, Diaz."], ["b", "Anything I should know?"], ["a", "The market's buzzing. Somebody's selling what they shouldn't."]],
	]],
	["benny", "lin", "regular", [
		[["a", "Lin, delivery! And one pork bun, I'm dying."], ["b", "You're always dying, Benny. Here."]],
	]],
	["moss", "juno", "wary", [
		[["a", "The machines are dreaming, girl. Can you hear them?"], ["b", "…Every night, actually."], ["a", "Then you know."]],
	]],
	["dex", "lin", "friends", [
		[["b", "Your fryer's fan is rattling again."], ["a", "I'll look at it after close. Payment in dumplings."], ["b", "Deal."]],
	]],
]

static func ties_of(id: String) -> Array:
	var out: Array = []
	for t in TIES:
		if String(t[0]) == id or String(t[1]) == id:
			out.append(t)
	return out

static func tie(a: String, b: String) -> Array:
	for t in TIES:
		if (String(t[0]) == a and String(t[1]) == b) or (String(t[0]) == b and String(t[1]) == a):
			return t
	return []

## the pairs who could talk now, from the people present (ids); a tie needs both present
static func pairs(present: Array) -> Array:
	var out: Array = []
	for t in TIES:
		if present.has(String(t[0])) and present.has(String(t[1])):
			out.append(t)
	return out

## one exchange of a tie, as [[id, line], …] (speakers resolved), picked by `n` (a counter, so it moves on)
static func exchange(t: Array, n: int) -> Array:
	var ex: Array = t[3]
	var pick: Array = ex[posmod(n, ex.size())]
	var out: Array = []
	for l in pick:
		out.append([String(t[0]) if String(l[0]) == "a" else String(t[1]), String(l[1])])
	return out

## a line in passing for the player, as well as this person knows you (empty: they let you pass)
static func pass_line(s: Dictionary, id: String, personality: String, player: String, hour: float) -> String:
	var p := Memory.person(s, id)
	if not bool(p.get("met", false)):
		return ""
	var a := int(p.affinity)
	var band := Memory.band(a)
	var tod := "Morning" if hour >= 5.0 and hour < 12.0 else ("Afternoon" if hour < 18.0 and hour >= 12.0 else "Evening")
	match band:
		"wary":
			return "…" if personality in ["shy", "nervous"] else "Keep walking."
		"acquaintance":
			return { "chatty": "Oh — hi again!", "cheerful": "Hey there!", "gruff": "Mm.", "cynical": "You again.", "proud": "Operator.", "shy": "…hi.", "nervous": "Oh! Hi.", "warm": "%s!" % tod }.get(personality, "Hi.")
		"friend":
			return { "gruff": "%s." % player, "cynical": "Still alive, %s?" % player, "proud": "Good to see you, %s." % player }.get(personality, "Hey, %s!" % player)
	return { "gruff": "%s. Good." % player, "cynical": "There's my favourite trouble.", "shy": "%s! Hi!" % player, "nervous": "%s! Oh good, a friendly face." % player }.get(personality, "%s! There you are!" % player)

## a line about the other person when you ask (the tie as they see it)
static func about(id: String, other: String, other_name: String) -> String:
	var t := tie(id, other)
	if t.is_empty():
		return ""
	var first := short(other_name)
	match String(t[2]):
		"friends":
			return "%s? Good people. We look out for each other." % first
		"regular":
			return "%s comes by most days. Part of the furniture." % first
		"colleagues":
			return "%s and I work the same beat, more or less." % first
		"rivals":
			return "%s? Don't get me started." % first
		"family":
			return "%s is family. Don't tell them I said they look tired." % first
		"crush":
			return "%s? …What about them? Why are you smiling?" % first
		"wary":
			return "I keep an eye on %s. You should too." % first
	return ""

## how people say a name in passing: "Officer Dana Kim" → "Officer Kim", "Marcus “Wrench” Okafor" → "Marcus"
static func short(name: String) -> String:
	var w := name.split(" ", false)
	if w.size() >= 2 and w[0] in ["Officer", "Captain", "Dr.", "Director", "Commander", "General", "Prefect", "Chief", "Fixer", "Big", "Old"]:
		return w[0] + " " + w[w.size() - 1]
	return w[0] if w.size() > 0 else name

## what they say when it rains on them, by personality (voiced per person: data/dialogue/street_life.json SW_)
const RAIN_LINES := {
	"warm": ["Oh, here it comes. Get under cover, love!", "Rain again. Good for the plants, I suppose."],
	"cheerful": ["Ha! Free shower!", "Puddle-jumping weather!"],
	"chatty": ["Did anyone see this on the forecast? Because I didn't.", "Typical. Left my umbrella at home, didn't I."],
	"gruff": ["Great. Just great.", "Rain. Of course."],
	"proud": ["This coat was not cheap.", "Honestly, this city."],
	"cynical": ["The one day I wash the car.", "Even the sky's given up on us."],
	"shy": ["Oh no, my hair…", "…I'll just wait it out."],
	"nervous": ["Is that thunder? That's thunder.", "I hate when it gets dark like this."],
}
## what they say packing up at the end of the day, by personality (SC_)
const CLOSE_LINES := {
	"warm": "That's me done for today. Get home safe!",
	"cheerful": "Shift's over! See you tomorrow!",
	"chatty": "Right, that's me — same time tomorrow, don't you forget.",
	"gruff": "Done. Night.",
	"proud": "That will do for today.",
	"cynical": "Another day survived. Barely.",
	"shy": "Um — bye, see you…",
	"nervous": "Home before dark, home before dark…",
}

static func rain_line(personality: String, n: int) -> String:
	var ls: Array = RAIN_LINES.get(personality, RAIN_LINES.warm)
	return String(ls[posmod(n, ls.size())])

static func close_line(personality: String) -> String:
	return String(CLOSE_LINES.get(personality, CLOSE_LINES.warm))

# --------------------------------------------------------------------------------------------- they talk about you
## when two who know each other meet and one of them knows you, now and then the talk turns to you — what you've done
## out here, as they saw it (memory.gd: what you bought, a hard haggle, an errand, trouble on the street). "a" is the
## one who knows you. Voiced per person (SG_); "Speak of the devil" if you walk up while they're at it.
const GOSSIP := {
	"trouble": [
		[["a", "Did you hear about the shooting by the plaza? The Operator again."], ["b", "That one's going to get somebody hurt."]],
		[["a", "The Operator had the police on the avenue yesterday."], ["b", "Can't say I'm surprised."]],
	],
	"customer": [
		[["a", "The Operator's been buying from me. Regular as clockwork."], ["b", "Good customer?"], ["a", "Pays on time. That's all I ask."]],
		[["a", "You know the Operator? Bought half my stock this week."], ["b", "Must be hungry work, whatever they do."]],
	],
	"haggler": [
		[["a", "The Operator tried to haggle me down. Me!"], ["b", "Did it work?"], ["a", "…Don't ask."]],
	],
	"helped": [
		[["a", "The Operator ran a delivery for me. Didn't even ask what was in it."], ["b", "Huh. Decent of them."]],
		[["a", "I owe the Operator one, you know. Helped me out."], ["b", "Then you'd better pay it back."]],
	],
	"friend": [
		[["a", "The Operator stopped by again. I like them."], ["b", "You like everyone."], ["a", "Not everyone."]],
		[["a", "If you see the Operator, tell them to come by."], ["b", "You two are getting close, huh?"]],
	],
	"new": [
		[["a", "Have you met the new Operator? Quiet type."], ["b", "Quiet's fine. Quiet doesn't break things."]],
	],
}
const SPEAK_OF := "Oh — speak of the devil."

## what one person would say about you, from what they remember (empty: they've nothing to say)
static func gossip_topic(s: Dictionary, id: String, notoriety := 0.0) -> String:
	var p := Memory.person(s, id)
	if not bool(p.get("met", false)):
		return ""
	var log := " ".join(PackedStringArray((p.get("log", []) as Array).map(func(x): return String(x))))
	if notoriety > 30.0 or log.contains("scared") or log.contains("fine") or log.contains("arrest"):
		return "trouble"
	if log.contains("haggled hard"):
		return "haggler"
	if log.contains("errand:") or log.contains("delivered:"):
		return "helped"
	if log.contains("bought"):
		return "customer"
	if Memory.band(int(p.affinity)) in ["friend", "close"]:
		return "friend"
	return "new"

## a gossip exchange as [[id, line], …] with `knower` speaking the "a" lines
static func gossip(topic: String, knower: String, other: String, n: int) -> Array:
	var ex: Array = GOSSIP.get(topic, [])
	if ex.is_empty():
		return []
	var out: Array = []
	for l in ex[posmod(n, ex.size())]:
		out.append([knower if String(l[0]) == "a" else other, String(l[1])])
	return out
