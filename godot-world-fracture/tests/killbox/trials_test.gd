extends SceneTree
## Trials' ranked rules (killbox/trials.gd, owner Jan 2 12:21: "work like ranked in call of duty"), headless:
##   godot --headless --path godot-world-fracture --script res://tests/killbox/trials_test.gd
## SR on a win and a loss (how you played, the streak, Bronze's smaller losses), the divisions and tiers, the division
## floor, the tier-up's protected match, the forfeit, ranked-win rewards, the season rollover and its reward, the
## rotation of modes, the level gate, the division emblems.
const Trials := preload("res://scripts/killbox/trials.gd")
const Collections := preload("res://scripts/progress/collections.gd")
const Progression := preload("res://scripts/progress/progression.gd")
var failed := 0

func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		failed += 1

func _initialize() -> void:
	var t0 := Trials.EPOCH_MONDAY + Trials.WEEK * Trials.SEASON_WEEKS * 2 + 3600
	ok(Trials.rank_name(0) == "Bronze I" and Trials.rank_name(899) == "Bronze III" and Trials.rank_name(900) == "Silver I" and Trials.rank_name(2100) == "Gold I"
		and Trials.rank_name(7499) == "Diamond III" and Trials.rank_name(10000) == "Iridescent" and Trials.rank_name(40000) == "Iridescent", "Bronze I … Crimson III, then Iridescent")
	var p := { "nex": 0, "xp": 0 }
	ok(not Trials.open(p), "below level %d it's shut" % Trials.LEVEL_GATE)
	p.xp = Progression.total_for_level(Trials.LEVEL_GATE)
	ok(Trials.open(p), "at level %d it opens" % Trials.LEVEL_GATE)
	var r := Trials.record(p, true, 10, 5, t0)
	ok(int(r.delta) == Trials.WIN_SR + 15 and int(r.sr) == Trials.WIN_SR + 15, "a win, 10 kills 5 deaths: +%d SR" % int(r.delta))
	var r2 := Trials.record(p, false, 2, 8, t0)
	ok(int(r2.delta) < 0 and int(r2.delta) >= -roundi(Trials.LOSS_SR * 0.5), "a loss in Bronze takes half (%d)" % int(r2.delta))
	# a streak
	p.trials.sr = 1000
	p.trials.streak = 0
	var gains: Array = []
	for i in 5:
		gains.append(int(Trials.record(p, true, 5, 5, t0).delta))
	ok(gains[0] == Trials.WIN_SR and gains[2] == Trials.WIN_SR + 10 and gains[4] == Trials.WIN_SR + 30, "a win streak adds more each win: %s" % str(gains))
	# losses: full in Gold, a good game loses less
	p.trials.sr = 2600
	var bad := int(Trials.record(p, false, 0, 10, t0).delta)
	p.trials.sr = 2600
	var good := int(Trials.record(p, false, 12, 4, t0).delta)
	ok(bad == -Trials.LOSS_SR and good > bad, "in Gold a loss takes %d, a loss playing well %d" % [bad, good])
	# the division floor
	p.trials.sr = 2110
	p.trials.protect = 0
	for i in 5:
		Trials.record(p, false, 0, 10, t0)
	ok(int(p.trials.sr) == 2100, "five losses at Gold I's start: held at the division floor (2100)")
	# the tier-up's protected match
	p.trials.sr = 2590
	p.trials.streak = 0
	var up := Trials.record(p, true, 5, 5, t0)
	ok(bool(up.tier_up) and Trials.rank_name(int(p.trials.sr)) == "Gold II", "a win into Gold II: RANK UP")
	p.trials.sr = 2605
	var prot := Trials.record(p, false, 0, 10, t0)
	ok(bool(prot.protected) and int(p.trials.sr) == 2600, "the next loss is protected: still Gold II at its start (%d)" % int(p.trials.sr))
	var after := Trials.record(p, false, 0, 10, t0)
	ok(int(p.trials.sr) < 2600 and not bool(after.protected), "the one after drops it back")
	# a division up pays
	p.trials.sr = 3590
	var nx := int(p.nex)
	var dv := Trials.record(p, true, 8, 2, t0)
	ok(bool(dv.division_up) and int(p.nex) > nx and Trials.rank_name(int(p.trials.sr)) == "Platinum I", "into Platinum: NEW DIVISION and Nex")
	# the forfeit
	p.trials.sr = 4000
	p.trials.protect = 1
	var ff := Trials.record(p, false, 5, 0, t0, true)
	ok(int(ff.delta) <= -(Trials.FORFEIT_SR + 10) and not bool(ff.protected), "a forfeit: a loss and %d more, no protection (%d)" % [Trials.FORFEIT_SR, int(ff.delta)])
	# ranked wins pay
	var p2 := { "nex": 0, "xp": p.xp }
	var paid := 0
	for i in 10:
		var rr := Trials.record(p2, true, 5, 5, t0)
		paid += (rr.lines as Array).filter(func(l): return String(l).contains("RANKED WINS")).size()
	ok(paid == 2 and int(p2.trials.paid_wins) == 10, "5 and 10 ranked wins each pay once")
	# the season
	var best := int(p.trials.best)
	var t1 := t0 + Trials.WEEK * Trials.SEASON_WEEKS
	var nex0 := int(p.nex)
	var st := Trials.state(p, t1)
	ok(int(st.sr) == 0 and int(st.wins) == 0 and int(p.nex) > nex0, "a new season: back to Bronze I, last season's reward paid (best %s)" % Trials.rank_name(best))
	var pend := Trials.take_pending(p, t1)
	ok(pend.size() == 1 and String(pend[0]).begins_with("SEASON"), "and it says so: %s" % (pend[0] if pend.size() else ""))
	ok(Trials.take_pending(p, t1).is_empty(), "once")
	ok(Collections.owns(p, "emblem", "trials-gold") and not Collections.owns(p, "emblem", "trials-diamond"), "the Gold emblem is kept for good; Diamond isn't reached")
	# the rotation
	var modes := {}
	var p3 := { "xp": p.xp }
	for i in 3:
		modes[Trials.next_mode(p3, t0)] = true
		Trials.record(p3, true, 1, 1, t0)
	ok(modes.size() == 3, "the modes rotate: %s" % str(modes.keys()))
	print("trials test: %d failed" % failed)
	quit(0 if failed == 0 else 1)
