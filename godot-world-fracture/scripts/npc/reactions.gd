extends RefCounted
## People react out loud (owner, Dec 1: "I want NPCs to use profanity and them to react to the world as things happen —
## car crashes, gun fire, someone bumping into them"). Pure: what someone shouts when something happens near them.
##
## Kinds of thing that happen (street_slice.gd reports them, civilians.gd and npc_street.gd play them):
##   gunfire     shots on the street               walkers run, named people take cover, an officer shouts it down
##   explosion   a blast (heavy_weapons.gd)        everyone near jumps and runs, the far ones stop and stare
##   crash       a car hits something at speed     people turn and look, then say so
##   near_miss   a car comes at you on the walk    the one it nearly hit jumps clear and yells after it
##   bump        the operator walks into them      a stagger and a look; the second time in a while, an angry one
##   road_rage   you stand in a lane (or park your car across it) and the traffic waits: a horn, then the driver
##   film        after the shooting, a walker holds their phone up at you
##   call_cops   …or calls it in (civilians.gd called_police: notoriety)
##   aimed_at    you point a gun at someone: hands up, begging, then they run
##   chatter     two people stopped on the walk talking (civilians.gd street life), a line you overhear
##
## Language (settings "language"): STRONG (the default: people swear like people) or CLEAN (the same reactions,
## nothing stronger than "idiot"). Named people (people.gd) speak in their personality's tone — hard (gruff, cynical,
## proud), soft (shy, nervous, warm), bright (chatty, cheerful) — and the police in their own; each has their own two
## lines per kind out of the tone's four, so the same person always sounds like themselves. Everyone else on the walk
## (civilians.gd) draws from the street's pool in one of four street voices.
## Every line is voiced: tools/dump_reactions.gd → data/dialogue/reactions.json → tools/make_voices.py (RX_ ids).

const Settings := preload("res://scripts/front/settings_store.gd")

const KINDS := ["gunfire", "explosion", "crash", "near_miss", "bump", "bump_again", "road_rage", "film", "call_cops", "chatter", "aimed_at"]
## the named people's kinds (a crash and a blast share "shock"; a second bump uses the bump lines, angrier in the tone)
const NAMED_KINDS := ["gunfire", "shock", "bump"]

## the street (civilians.gd), [strong, clean] per kind
const STREET := {
	"gunfire": [
		["Holy shit, get down!", "Fuck! Somebody's shooting!", "Run! Run, goddammit!", "Jesus Christ, are you crazy?!", "Shit, shit, shit!", "Get the hell out of here!"],
		["Get down! Get down!", "Somebody's shooting!", "Run! Go, go!", "Oh my God!", "Are you crazy?!", "Everybody move!"]],
	"explosion": [
		["What the fuck was that?!", "Holy shit, it blew up!", "Jesus fucking Christ!", "Get back, it's gonna blow again!"],
		["What was that?!", "It just blew up!", "Get back! Get back!", "Somebody call for help!"]],
	"crash": [
		["Oh shit, did you see that?", "Damn! That thing's totaled!", "Learn to fucking drive!", "Holy shit, is he okay?", "Somebody call it in, damn!", "That's gonna cost you, genius."],
		["Whoa! Did you see that?", "That car is wrecked!", "Learn to drive!", "Is everyone okay?", "Somebody call it in!", "That's gonna cost you."]],
	"near_miss": [
		["Watch where you're going, asshole!", "Slow the fuck down!", "Jesus! You almost hit me!", "Get off the sidewalk, idiot!", "Are you blind? Fuck!"],
		["Watch where you're going!", "Slow down!", "Hey! You almost hit me!", "Get off the sidewalk!", "Are you blind?"]],
	"bump": [
		["Hey, watch it.", "Damn, excuse you.", "Walk much?", "Eyes up, man.", "Shit, careful."],
		["Hey, watch it.", "Excuse you.", "Walk much?", "Eyes up.", "Careful!"]],
	"bump_again": [
		["Touch me again and see what happens.", "What the fuck is your problem?", "Back off, asshole.", "Are you serious? Back the hell off."],
		["Do that again, I dare you.", "What is your problem?", "Back off!", "Seriously? Back off."]],
	"road_rage": [
		["Get out of the road, asshole!", "Move! For fuck's sake!", "You deaf? Move your ass!", "Are you fucking kidding me? Move!", "Some of us got places to be, dumbass!"],
		["Get out of the road!", "Move it, come on!", "You deaf? Move!", "Are you kidding me? Move!", "Some of us have places to be!"]],
	"film": [
		["I'm putting this shit online!", "Yo, you seeing this? I'm recording!", "Smile, asshole, you're on camera.", "Oh, this is going viral."],
		["I'm putting this online!", "Are you seeing this? I'm recording!", "Smile, you're on camera.", "Oh, this is going viral."]],
	"call_cops": [
		["Yeah, 911? Some maniac's shooting on Central Avenue!", "Police? There's a fucking lunatic with a gun out here!", "Get here now, he's still out here shooting!", "Hi, yes! Shots fired, send somebody, damn it!"],
		["Yeah, 911? Someone's shooting on Central Avenue!", "Police? There's a lunatic with a gun out here!", "Get here now, he's still out here!", "Hi, yes! Shots fired, send somebody!"]],
	"aimed_at": [
		["Whoa, whoa! Don't shoot, man!", "Put that shit down!", "Please, I got kids!", "Fuck! Okay, okay, take it!", "Easy! Easy, goddammit!"],
		["Whoa, whoa! Don't shoot!", "Put that down!", "Please, I have kids!", "Okay, okay, take it!", "Easy! Easy!"]],
	"chatter": [
		["So then she tells me, no fucking way.", "You going to the game Friday?", "Rent went up again. It's bullshit.", "I swear this city never sleeps.", "Did you hear about the thing at the Rift Gate?", "Text me later, alright?", "My boss is a real piece of shit, man.", "That new noodle place? Damn good."],
		["So then she tells me, no way.", "You going to the game Friday?", "Rent went up again. It's ridiculous.", "I swear this city never sleeps.", "Did you hear about the thing at the Rift Gate?", "Text me later, alright?", "My boss is the worst, honestly.", "That new noodle place? So good."]],
}

## the named people, by tone: [strong, clean] per kind, four lines each (a person says two of them)
const NAMED := {
	"hard": {
		"gunfire": [["Fuckin' idiot, put that away!", "Shit! Not on my street!", "Goddamn it, again with the guns?", "You wanna get somebody killed? Fuck!"],
			["Put that away, idiot!", "Not on my street!", "Again with the guns?", "You want to get somebody killed?"]],
		"shock": [["Shit! Who taught you to drive?", "Damn, that's a mess.", "Hell of a way to wake up the street.", "Somebody's paying for that, and it ain't me."],
			["Who taught you to drive?", "Well, that's a mess.", "Some way to wake up the street.", "Somebody's paying for that."]],
		"bump": [["Watch it, damn it.", "You blind? Move.", "Hey. Personal space, asshole.", "Bump me again. Go on."],
			["Watch it.", "You blind? Move.", "Hey. Personal space.", "Bump me again. Go on."]],
	},
	"soft": {
		"gunfire": [["Oh God, oh shit—", "Please, please stop shooting!", "Shit, I'm hiding, I'm hiding!", "Oh fuck, not again..."],
			["Oh no, oh no—", "Please, stop shooting!", "I'm hiding, I'm hiding!", "Not again..."]],
		"shock": [["Oh my God, oh shit, is anyone hurt?", "Shit, my heart...", "Oh fuck, that was so close.", "Somebody help them!"],
			["Oh my God, is anyone hurt?", "My heart...", "That was so close.", "Somebody help them!"]],
		"bump": [["Oh! Sorry— wait, you bumped me.", "Ow. Shit. Careful.", "Hey... careful, okay?", "Damn, you scared me."],
			["Oh! Sorry— wait, you bumped me.", "Ow. Careful.", "Hey... careful, okay?", "You scared me."]],
	},
	"bright": {
		"gunfire": [["Whoa, holy shit! Everybody down!", "Are you kidding me?! Fuck!", "Nope! Nope! I'm out!", "Damn it, I just got here!"],
			["Whoa! Everybody down!", "Are you kidding me?!", "Nope! I'm out!", "I just got here!"]],
		"shock": [["Holy shit! Did you see that?!", "Damn! That's going online.", "Whoa! That's fucked up!", "Ha! Shit, okay, that was wild."],
			["Whoa! Did you see that?!", "That's going online.", "Whoa, that's messed up!", "Okay, that was wild."]],
		"bump": [["Whoa, easy there, tiger!", "Damn, in a hurry?", "Hey! Buy me a drink first.", "Ha, shit, watch where you're walking!"],
			["Whoa, easy there!", "In a hurry?", "Hey! Buy me a drink first.", "Ha, watch where you're walking!"]],
	},
	"law": {
		"gunfire": [["Drop the damn weapon!", "Shots fired! Everybody down!", "Put it down, now! Don't make me—", "Holster that shit, now!"],
			["Drop the weapon!", "Shots fired! Everybody down!", "Put it down, now! Don't make me—", "Holster that, now!"]],
		"shock": [["Damn it. Everybody stay back!", "Clear the area, now!", "Jesus. Stay back, folks!", "Who's driving that damn thing?!"],
			["Everybody stay back!", "Clear the area, now!", "Stay back, folks!", "Who's driving that thing?!"]],
		"bump": [["Watch yourself.", "Bump an officer again, see what happens.", "Step back. Now.", "You want a night in a cell? Keep it up, smartass."],
			["Watch yourself.", "Bump an officer again, see what happens.", "Step back. Now.", "You want a night in a cell? Keep it up."]],
	},
}

## the four street voices (tools/make_voices.py CAST); civilians.gd gives each walker one by body
const STREET_VOICES := { "male": ["CIVILIAN M1", "CIVILIAN M2"], "female": ["CIVILIAN F1", "CIVILIAN F2"] }

## how far each kind carries (m): who hears it and reacts
const REACH := { "gunfire": 24.0, "explosion": 40.0, "crash": 26.0, "near_miss": 0.0, "bump": 0.0, "bump_again": 0.0, "road_rage": 0.0, "film": 0.0, "call_cops": 0.0, "chatter": 0.0, "aimed_at": 0.0 }

## STRONG (swearing) unless the player picked CLEAN in the settings
static func strong() -> bool:
	return String(Settings.get_value("language")) != "clean"

static func tone_of(personality: String, police := false) -> String:
	if police:
		return "law"
	if personality in ["gruff", "cynical", "proud"]:
		return "hard"
	if personality in ["shy", "nervous", "warm"]:
		return "soft"
	return "bright"

## a named person's kind for a thing that happened
static func named_kind(kind: String) -> String:
	if kind in ["crash", "explosion", "near_miss"]:
		return "shock"
	if kind == "bump_again":
		return "bump"
	return kind

## the street's pool for a kind, in the language in force
static func street_pool(kind: String, rough := true) -> Array:
	var two: Array = STREET.get(kind, STREET.bump)
	return two[0] if rough else two[1]

## a line off the street: `n` picks it (a walker's rolling count, so nobody repeats themselves twice running)
static func street_line(kind: String, n: int, rough := true) -> String:
	var pool := street_pool(kind, rough)
	return String(pool[posmod(n, pool.size())])

## a named person's own lines for a kind (two of the tone's four, fixed by their id)
static func own_lines(id: String, tone: String, kind: String, rough := true) -> Array:
	var k := named_kind(kind)
	var two: Array = NAMED.get(tone, NAMED.bright).get(k, NAMED.bright.bump)
	var pool: Array = two[0] if rough else two[1]
	var h := 0
	for c in id.to_utf8_buffer():
		h += c
	var a := posmod(h, pool.size())
	var b := posmod(a + 1 + posmod(h / 7, pool.size() - 1), pool.size())
	return [pool[a], pool[b]]

static func named_line(id: String, tone: String, kind: String, n: int, rough := true) -> String:
	var own := own_lines(id, tone, kind, rough)
	return String(own[posmod(n, own.size())])

## the street voice of a walker (body "male" / "female", a seed fixed when they're spawned)
static func street_voice(body: String, seed: int) -> String:
	var v: Array = STREET_VOICES.get(body, STREET_VOICES.male)
	return String(v[posmod(seed, v.size())])

## whether a word counts as swearing (the tests check CLEAN has none and STRONG has plenty)
const SWEARS := ["fuck", "shit", "damn", "goddam", "hell", "ass", "jesus", "christ"]
static func swears(text: String) -> bool:
	var t := text.to_lower()
	for w in SWEARS:
		if t.find(w) >= 0:
			return true
	return false
