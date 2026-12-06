extends Node
## One-claim unique encounters (owner, Dec 6), scripts/mission/unique_claims.gd + encounters.gd:
##  - the board from the wire keeps only claimable, well-formed rows
##  - the first kill wins: the claimer gets the encounter's rewards and a title nobody else can hold
##  - the next player or party is too late: no rewards, and the encounter is gone (no lead, no replay)
##  - story-locked and returning uniques (Vaelith, the anomalies) stay replayable
##   godot --headless --path godot-world-fracture res://tests/mission/unique_claims.tscn
const Claims := preload("res://scripts/mission/unique_claims.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var b := Claims.parse_board(JSON.stringify({ "claims": [
		{ "uniqueId": "dark-knight", "callsign": "nyx-7!", "party": ["NYX-7", "rook"], "at": 1700000000000 },
		{ "uniqueId": "vaelith", "callsign": "X", "at": 1 },            # story-locked: never on the board
		{ "uniqueId": "red-ronin", "callsign": "Y", "at": 0 },         # bad time
		{ "uniqueId": "dark-knight", "callsign": "LATE", "at": 1800000000000 } ] }))
	ok(b.size() == 1 and String(b["dark-knight"].callsign) == "NYX-7" and (b["dark-knight"].party as Array) == ["NYX-7", "ROOK"], "the board keeps one clean row per claimable unique (%s)" % [b])
	ok(not Claims.claimable("vaelith") and not Claims.claimable("system-core") and Claims.claimable("vyrak") and Claims.claimable("iron-behemoth"), "Vaelith and the returning anomalies stay replayable; every other unique is one claim, Vyrak too")
	var e := Encounters.by_id("dark-knight")
	var p := { "unique_claims": b, "aftershock_done": ["%s" % e.get("after", "")], "enc": [] }
	ok(not Encounters.is_open(p, e), "a claimed encounter is closed for everyone else")
	ok(Claims.empty_lair_text(p, "dark-knight", "The Dark Knight").contains("NYX-7 and 1 ally"), "its lair says who claimed it (%s)" % Claims.empty_lair_text(p, "dark-knight", "The Dark Knight"))
	ok(Claims.is_mine(p, "dark-knight", "rook") and not Claims.is_mine(p, "dark-knight", "someone"), "the whole party shares the claim")
	# the race: the first kill the server accepts wins
	Claims.fake_server = true
	var me := { "enc": [], "level": 10, "nex": 0, "xp": 0 }
	var first: Dictionary = await Claims.claim(self, me, "iron-behemoth", "Operator One")
	ok(String(first.state) == "won", "the first kill claims it")
	var lines := Encounters.claim_rewards(me, "iron-behemoth")
	var title := Claims.title_for(String(Encounters.by_id("iron-behemoth").get("boss_name", Encounters.by_id("iron-behemoth").name)))
	ok((me.titles as Array).has(title) and lines.any(func(l): return String(l).begins_with("TITLE")), "the claimer earns the title %s and the encounter's rewards" % title)
	ok(Encounters.is_done(me, "iron-behemoth") and int((me.get("relics", {}) as Dictionary).values().reduce(func(a, x): return a + int(x), 0)) >= 1, "and its relic")
	var rival := { "enc": [], "unique_claims": me.unique_claims.duplicate(true) }
	var second: Dictionary = await Claims.claim(self, rival, "iron-behemoth", "Late Party")
	ok(String(second.state) == "lost" and not (rival.get("titles", []) as Array).has(title), "a second party is too late: no title, no rewards")
	ok(not Encounters.is_open(rival, Encounters.by_id("iron-behemoth")), "and the encounter is gone for them (no replay)")
	var story: Dictionary = await Claims.claim(self, me, "vaelith", "Operator One")
	ok(String(story.state) == "not_claimable", "Vaelith (the main story's) is never claimed")
	Claims.fake_server = false
	print("unique claims: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
