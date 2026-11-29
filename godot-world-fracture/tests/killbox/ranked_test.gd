extends SceneTree
## Killbox Ranked (scripts/killbox/ranked.gd): leagues and divisions, what a match pays, entry costs, demotion
## protection, and the season reset.
const Ranked := preload("res://scripts/killbox/ranked.gd")
const Season := preload("res://scripts/progress/season_pass.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var day0 := Season.EPOCH_DAY * 86400 + 3600
	ok(String(Ranked.rank(0).name) == "BRONZE IV", "everyone starts in Bronze IV")
	ok(String(Ranked.rank(260).name) == "BRONZE III" and int(Ranked.rank(260).into) == 10, "250 RP a division")
	ok(String(Ranked.rank(2999).name) == "GOLD I" and String(Ranked.rank(3000).name) == "PLATINUM IV", "four divisions a league")
	ok(String(Ranked.rank(7000).name) == "RUBY" and int(Ranked.rank(7000).of) == 0, "Ruby has no divisions")
	var d: Dictionary = Ranked.delta(0, true, false, 3)
	ok(int(d.total) == Ranked.WIN_RP + 3 * Ranked.KILL_RP, "a Bronze win pays the win and the kills, no entry (%d)" % int(d.total))
	ok(int(Ranked.delta(0, true, false, 20).total) == Ranked.WIN_RP + Ranked.KILL_CAP * Ranked.KILL_RP, "kills count to a cap")
	ok(int(Ranked.delta(4100, false, false, 0).total) == -40, "a Diamond loss with no kills costs the entry")
	var p := {}
	var r: Dictionary = Ranked.play(p, true, false, 2, day0)
	ok(int(r.after) == 76 and int(p.ranked.played) == 1 and int(p.ranked.wins) == 1, "a match goes into the profile")
	p.ranked.rp = 240
	r = Ranked.play(p, true, false, 0, day0)
	ok(bool(r.up) and not bool(r.league_up), "crossing a division is a RANK UP")
	p.ranked.rp = 990
	r = Ranked.play(p, true, false, 0, day0)
	ok(bool(r.league_up) and String(Ranked.rank(int(r.after)).name) == "SILVER IV", "crossing into Silver is a LEAGUE UP")
	p.ranked.rp = 2005
	r = Ranked.play(p, false, false, 0, day0)
	ok(int(r.after) == 2000 and bool(r.protected), "a loss can't drop you out of a league you've reached")
	p.ranked.rp = 4600
	var next_season := day0 + Season.SEASON_DAYS * 86400
	var st: Dictionary = Ranked.state(p, next_season)
	ok(int(st.rp) == 3000 and int(st.played) == 0, "a new season takes you down to a league's floor (%d)" % int(st.rp))
	var q := { "ranked": JSON.parse_string(JSON.stringify({ "season": int(Season.current(day0).id), "rp": 1250, "peak": 1250, "played": 3, "wins": 2 })) }
	ok(int(Ranked.state(q, day0).rp) == 1250, "a saved record reads back")
	print("RANKED %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
