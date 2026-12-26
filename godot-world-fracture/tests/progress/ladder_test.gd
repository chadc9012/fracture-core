extends SceneTree
const Ladder := preload("res://scripts/progress/ladder.gd")
const Bounties := preload("res://scripts/progress/bounties.gd")
var ok := true
func _check(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	var now := 1_800_000_000
	var zones := [{"name": "THE CORE", "power": 100}, {"name": "THE WILDS", "power": 120}, {"name": "THE FRONTIER", "power": 160}]
	_check("next zone is the lowest one above your power", Ladder.next_zone(110.0, zones).name == "THE WILDS")
	_check("none left when you out-power them all", Ladder.next_zone(500.0, zones).is_empty())
	var p := {}
	var t := Ladder.tracks(p, 90.0, zones, 127, now)
	_check("three tracks: story, gear, standing", t.size() == 3 and t[0].id == "story" and t[1].id == "gear" and t[2].id == "standing")
	_check("gear says what the next land asks", String(t[1].line).contains("THE CORE asks 100"))
	var q := {"m1_drop": true, "aftershock_done": ["2", "3", "4"]}
	_check("story counts missions played", String(Ladder.tracks(q, 90.0, zones, 127, now)[0].line) == "4 of 127 missions")
	# the next step, in order
	var s := Ladder.next_step({}, {}, "Mission 02 · No Way Back", now)
	_check("a fresh profile is told to pick up a bounty", s.kind == "pickup")
	var pf := {}
	var board := Bounties.board(now)
	_check("the bounty board has rows", board.size() > 0)
	var pick: Dictionary = board[0]
	for r in board:
		if int(Bounties.row(String(r.id)).target) >= 4:
			pick = r
	Bounties.pick_up(pf, String(pick.id), now)
	s = Ladder.next_step(pf, {}, "Mission 02 · No Way Back", now)
	_check("with a bounty held and nothing else, the story is next", s.kind == "story" and String(s.label).contains("Mission 02"))
	var b: Dictionary = Bounties.state(pf, now)
	var row: Dictionary = Bounties.row(String(pick.id))
	b.progress[String(pick.id)] = int(row.target) * 3 / 4
	s = Ladder.next_step(pf, {}, "x", now)
	_check("a bounty past half is the next thing to finish", s.kind == "finish")
	b.done.append(String(pick.id))
	s = Ladder.next_step(pf, {}, "x", now)
	_check("a finished bounty is turned in first", s.kind == "claim" and String(s.label).begins_with("TURN IN"))
	pf.vendors = {"vanguard": {"rep": 0, "packages": 2, "bought": {}}}
	s = Ladder.next_step(pf, {}, "x", now)
	_check("a waiting vendor package beats everything", s.kind == "claim" and String(s.label).contains("2 vendor packages"))
	print("ladder: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
