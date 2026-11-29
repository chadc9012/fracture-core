extends SceneTree
## Unique Scenarios rules (scripts/mission/scenarios.gd): conditions, chains, cooldowns, one clear each, titles, pay.
const S := preload("res://scripts/mission/scenarios.gd")
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1
func _init() -> void:
	var p := { "nex": 0, "xp": 0 }
	var base := { "world": "veridan", "hour": 23, "weather": "clear", "poi_dist": { "vf-elder-tree": 40.0 }, "alone": true, "hull": 1.0, "streak": 0, "still": 0.0 }
	ok(S.check(p, base, 1000, 0.1).get("id", "") == "elder-vigil", "night at the elder tree, alone, offers the Vigil")
	ok(S.check(p, base, 1000, 0.9).is_empty(), "the chance can say not this second")
	var noon := base.duplicate(); noon.hour = 13
	ok(S.check(p, noon, 1000, 0.1).is_empty(), "not by day")
	var far := base.duplicate(); far.poi_dist = { "vf-elder-tree": 300.0 }
	ok(S.check(p, far, 1000, 0.1).is_empty(), "not away from the tree")
	var wrapped := base.duplicate(); wrapped.hour = 2
	ok(S.check(p, wrapped, 1000, 0.1).get("id", "") == "elder-vigil", "the hours wrap midnight")
	var storm := base.duplicate(); storm.weather = "thunderstorm"; storm.poi_dist = {}; storm.hour = 13
	ok(S.check(p, storm, 1000, 0.1).is_empty(), "the EX duel waits for the vigil to be cleared")
	S.cool(p, "elder-vigil", 1000)
	ok(S.check(p, base, 1500, 0.1).is_empty(), "declined: it cools down")
	ok(S.check(p, base, 1000 + S.COOL_DECLINED + 1, 0.1).get("id", "") == "elder-vigil", "and comes back after the cooldown")
	var lines := S.clear(p, "elder-vigil", 2000)
	ok(S.is_done(p, "elder-vigil") and int(p.nex) == 900 and int(p.xp) == 700, "cleared: paid once in full")
	ok(S.clear(p, "elder-vigil", 2100).is_empty() and int(p.nex) == 900, "a second clear pays nothing")
	ok(S.check(p, base, 3000, 0.1).is_empty() or S.check(p, base, 3000, 0.1).id != "elder-vigil", "a cleared scenario never comes again")
	ok(S.check(p, storm, 3000, 0.1).get("id", "") == "thornbound", "the vigil cleared, a storm brings the EX duel")
	var hurt := storm.duplicate(); hurt.hull = 0.5
	ok(S.check(p, hurt, 3000, 0.1).is_empty(), "the duel wants you near full hull")
	S.clear(p, "thornbound", 3100)
	ok((p.get("titles", []) as Array).has("Thornbreaker"), "the EX clear gives its title")
	var streak := noon.duplicate(); streak.poi_dist = {}; streak.streak = 8
	ok(S.check(p, streak, 3200, 0.5).get("id", "") == "hunters-silence", "eight kills unhit offers Hunter's Silence")
	var dying := { "world": "neon-city", "hour": 12, "weather": "clear", "poi_dist": {}, "hull": 0.1, "streak": 3 }
	ok(S.check(p, dying, 3200, 0.5).get("id", "") == "second-wind", "nearly down and still fighting offers Second Wind anywhere")
	ok(S.tally(p) == Vector2i(2, S.SCENARIOS.size()), "tally counts the clears")
	var gorge := { "world": "crystal-badlands", "hour": 12, "weather": "clear", "poi_dist": {}, "spot_dist": { "gorge": 60.0 }, "hull": 1.0, "streak": 5 }
	ok(S.check(p, gorge, 3300, 0.5).get("id", "") == "convergence-echo", "five clean kills by the violet gorge offers Convergence Echo")
	gorge.spot_dist = { "gorge": 400.0 }
	ok(S.check(p, gorge, 3300, 0.5).is_empty(), "not away from the gorge")
	var dusk := { "world": "solara", "hour": 18, "weather": "clear", "poi_dist": {}, "spot_dist": { "spires": 90.0 }, "hull": 1.0, "still": 7.0 }
	ok(S.check(p, dusk, 3300, 0.1).get("id", "") == "pinnacle-watch", "sunset, standing still among the Solara pinnacles offers Pinnacle Watch")
	for s in S.SCENARIOS:
		ok(["unique", "ex"].has(String(s.rank)) and s.has("goal") and s.has("reward"), "%s is a whole row" % s.id)
	print("scenarios: %d failed" % fails)
	quit(1 if fails > 0 else 0)
