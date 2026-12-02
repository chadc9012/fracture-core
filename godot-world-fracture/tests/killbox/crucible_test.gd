extends SceneTree
## The Killbox as its own Crucible-style mode (scripts/killbox/crucible.gd): the playlists pick arenas that play their
## modes, the rotator turns weekly, the Banner runs Friday to Monday, Valor only climbs and pays a new rank, Glory falls
## on a loss but never below its rank's start, the week's challenges pay once and reset on Monday, private matches record
## nothing, Apex can reset. Run: godot --headless --path . --script res://tests/killbox/crucible_test.gd

const C := preload("res://scripts/killbox/crucible.gd")
const Arena := preload("res://scripts/killbox/arena.gd")

var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _init() -> void:
	var arenas: Array = Arena.data().get("arenas", [])
	var mon := C.EPOCH_MONDAY + C.WEEK * 2900          # a Monday 00:00 UTC
	var wed := mon + 2 * 86400 + 3600
	var fri := mon + 4 * 86400 + 3600
	check("there are arenas to queue into (%d)" % arenas.size(), arenas.size() >= 10)
	for pl in C.PLAYLISTS:
		if pl.id == "private":
			continue
		for r in [0.0, 0.37, 0.99]:
			var m := C.pick_match(String(pl.id), arenas, wed, r)
			var a := Arena.new(String(m[0])) if m.size() == 2 else null
			check("%s at %.2f queues %s" % [pl.id, r, str(m)], m.size() == 2 and String(m[1]) in C.modes_of(String(pl.id), wed) and String(m[1]) in a.def.modes)
	check("online always queues Clash", C.pick_match("competitive", arenas, wed, 0.5, true)[1] == "clash")
	check("the rotator turns each week", C.rotator_mode(mon) != C.rotator_mode(mon + C.WEEK) and C.rotator_mode(mon) == C.rotator_mode(mon + C.WEEK * 4))
	check("the Banner runs Friday to Monday", C.banner_live(fri) and C.banner_live(mon) and not C.banner_live(wed) and C.banner_in(wed) == 2)
	# Valor: climbs on a loss too, a streak adds, a new rank pays
	var p := {}
	var r1 := C.record(p, "quickplay", false, 5, wed)
	check("a loss still earns Grit (+%d)" % r1.valor, r1.valor == C.VALOR_LOSS and int(p.killbox.valor) == C.VALOR_LOSS)
	var gains := []
	for i in 3:
		gains.append(C.record(p, "quickplay", true, 10, wed).valor)
	check("a win streak earns more each match %s" % str(gains), gains[0] < gains[1] and gains[1] < gains[2])
	var up := {}
	for i in 12:
		var r := C.record(p, "quickplay", true, 3, wed)
		if r.rank_up != "":
			up = r
			break
	check("reaching Scrapper pays Nex and an elite drop (%s)" % str(up.get("lines", [])), up.get("rank_up", "") == "Scrapper" and int(up.nex) >= C.RANK_NEX and int(up.drops) == 1)
	check("rank names read right (%s)" % C.rank_name(int(p.killbox.valor)), C.rank_name(int(p.killbox.valor)).begins_with("Scrapper"))
	var b := C.record(p, "banner", true, 3, fri)
	check("the Banner pays Grit x1.5 and a purse (+%d, %d Nex)" % [b.valor, int(b.nex)], b.valor >= int(round(C.VALOR_WIN * C.BANNER_VALOR)) and int(b.nex) >= 150)
	# Glory: falls, but not below the rank's floor
	var g := {}
	for i in 6:
		C.record(g, "competitive", true, 4, wed)
	var before := int(g.killbox.glory)
	C.record(g, "competitive", false, 0, wed)
	check("a Competitive loss costs Renown (%d → %d)" % [before, int(g.killbox.glory)], int(g.killbox.glory) == before - C.GLORY_LOSS)
	for i in 30:
		C.record(g, "competitive", false, 0, wed)
	var floor_pts := 3 * C.GLORY_TIER     # past Copper III into Bronze, Bronze's start holds
	check("Renown never falls below the rank it reached (%d, %s)" % [int(g.killbox.glory), C.rank_name(int(g.killbox.glory), true)], int(g.killbox.glory) == floor_pts and C.rank_name(int(g.killbox.glory), true) == "Bronze I")
	# challenges
	var ch := C.challenges(g, wed)
	var comp: Dictionary = ch.filter(func(c): return c.id == "competitive")[0]
	check("the Competitive challenge paid once (%s)" % str(comp), comp.done and int(comp.have) == 2)
	check("Monday resets the week's challenges", C.challenges(g, wed + C.WEEK).all(func(c): return not c.done and int(c.have) == 0))
	# private: nothing
	var q := {}
	var pr := C.record(q, "private", true, 20, wed)
	check("a private match records nothing", pr.lines.is_empty() and int(C.state(q).wins) == 0)
	# reset
	var l := { "killbox": { "valor": C.VALOR_RANKS.size() * 3 * C.VALOR_TIER } }
	check("Apex can reset Grit", C.can_reset(l) and C.reset_valor(l) and int(l.killbox.valor) == 0 and int(l.killbox.resets) == 1)
	print("crucible: %d failed" % fails)
	quit(0 if fails == 0 else 1)
