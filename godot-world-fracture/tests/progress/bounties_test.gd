extends SceneTree
## Bounties (scripts/progress/bounties.gd): the day's board, picking up to six, counting on the game's own counters
## (progression.gd `event` / `grant`), turning in for pay, and the day turning over.
##   godot --headless --path godot-world-fracture -s tests/progress/bounties_test.gd
const Bounties := preload("res://scripts/progress/bounties.gd")
const Progression := preload("res://scripts/progress/progression.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var day := 20000 * 86400 + 3600
	var b := Bounties.board(day)
	ok(b.size() == Bounties.BOARD and b == Bounties.board(day + 600), "the board: %d bounties, the same all day" % b.size())
	ok(b != Bounties.board(day + 86400), "and a new board tomorrow")
	var p := { "nex": 0, "xp": 0 }
	var ids: Array = b.map(func(r): return String(r.id))
	for i in Bounties.HOLD:
		ok(Bounties.pick_up(p, ids[i], day), "pick up %s" % ids[i]) if i < 2 else Bounties.pick_up(p, ids[i], day)
	ok(not Bounties.pick_up(p, ids[Bounties.HOLD], day), "a seventh doesn't fit (hold %d)" % Bounties.HOLD)
	ok(not Bounties.pick_up(p, ids[0], day), "the same one twice doesn't either")
	ok(not Bounties.pick_up(p, "not-a-bounty", day), "nor one that isn't on the board")
	# count on the game's counters
	var first := Bounties.row(ids[0])
	var done_rows: Array = []
	for i in int(first.target):
		done_rows.append_array(Progression.event(p, String(first.kind), 1, day).filter(func(g): return bool(g.get("bounty", false))))
	ok(done_rows.size() == 1 and String(done_rows[0].id) == String(first.id), "%s finishes on its own counter (%s)" % [String(first.label), String(first.kind)])
	ok(Progression.toast_line(done_rows[0]).begins_with("BOUNTY COMPLETE"), "toasted as a bounty: " + Progression.toast_line(done_rows[0]))
	var h := Bounties.held(p, day)
	ok(h.filter(func(r): return bool(r.done)).size() >= 1, "held shows it done")
	var nex0 := int(p.nex)
	var res := Bounties.turn_in(p, String(first.id), day)
	ok(bool(res.ok) and int(p.nex) == nex0 + int(first.nex), "turned in: +%d Nex" % int(first.nex))
	ok(not Bounties.turn_in(p, ids[1], day).ok, "an unfinished one can't be turned in")
	ok(Bounties.held(p, day).size() == Bounties.HOLD - 1, "it leaves the held list")
	# a grant's source counts too (a strike / a public event)
	var src := Bounties.row(ids[1])
	var p2 := { "nex": 0, "xp": 0 }
	Bounties.pick_up(p2, String(src.id), day)
	for i in int(src.target):
		Progression.grant(p2, String(src.kind), 10, 10, "", day)
	ok((p2.bounties.done as Array).has(String(src.id)), "a payment's source moves bounties of that kind (%s)" % String(src.kind))
	# tomorrow
	ok(Bounties.held(p, day + 86400).is_empty(), "a new day clears what's held")
	print("bounties: %d failed" % fails)
	quit(1 if fails else 0)
