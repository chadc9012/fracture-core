extends SceneTree
## The shot planner (scripts/cinema/shots.gd): a scene is edited — wide to open and close, never the same framing twice,
## the speaker's close or the listener's reaction on a change of speaker, a moving shot always, none inside the actors.
##   godot --headless --path godot-world-fracture --script res://tests/mission/shots_test.gd
const Shots = preload("res://scripts/cinema/shots.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var pos := { "PLAYER": Vector3(0, 0, 0), "NOVA": Vector3(0, 0, 0), "ROURKE": Vector3(4, 0, -3), "": Vector3.ZERO }
	var who := ["NOVA", "PLAYER", "NOVA", "NOVA", "ROURKE", "PLAYER", "ROURKE", "ROURKE", "PLAYER", "NOVA"]
	var secs := [3.0, 2.5, 4.0, 6.5, 3.5, 3.0, 3.0, 3.0, 2.0, 4.0]
	var texts: Array = []
	for i in who.size():
		texts.append("x".repeat(100 if i == 7 else 40))
	var plan: Array = Shots.plan(who, secs, pos, Vector3(4, 0, -3), Vector3(0, 0, -1), texts)
	ok(plan.size() == who.size(), "a shot for every line (%d)" % plan.size())
	ok(plan[0].kind == Shots.WIDE and plan[plan.size() - 1].kind == Shots.WIDE, "it opens and closes on a wide")
	var repeats := 0
	var kinds := {}
	for i in plan.size():
		kinds[plan[i].kind] = true
		if i > 0 and plan[i].kind == plan[i - 1].kind:
			repeats += 1
	ok(repeats == 0, "never the same framing twice running (%s)" % ", ".join(plan.map(func(p): return String(p.kind))))
	ok(kinds.size() >= 4, "a varied edit: %d kinds" % kinds.size())
	# a long line moves (orbit), a heavy line goes low
	ok(plan[3].kind == Shots.ORBIT or plan[3].kind == Shots.WIDE, "the 6.5 s line gets a moving shot (%s)" % plan[3].kind)
	# every shot is a move and clear of its subject
	var live := true
	var clear := true
	for p in plan:
		live = live and (p.has("orbit") or (p.has("from1") and (p.from1 as Vector3).distance_to(p.from) > 0.2))
		if p.has("from"):
			clear = clear and (p.from as Vector3).distance_to(p.look) >= Shots.MIN_DIST - 0.01
	ok(live, "every shot moves (a push, a drift or an orbit)")
	ok(clear, "no camera closer than %.1f m to what it frames" % Shots.MIN_DIST)
	# the reaction cut looks at the listener, not the speaker
	var has_react := false
	for i in plan.size():
		if plan[i].kind == Shots.REACTION:
			has_react = true
			var lk: Vector3 = plan[i].look
			var spk: Vector3 = pos[String(who[i])]
			ok(lk.distance_to(spk) > 1.0 and (lk.distance_to(Vector3(4, 0, -3)) < 0.01 or lk.distance_to(Vector3.ZERO) < 0.01), "a reaction shot frames the other party, not the speaker (%s)" % who[i])
	ok(has_react, "the edit includes a reaction cut")
	# one speaker, no partner: still edited
	var solo: Array = Shots.plan(["NOVA", "NOVA", "NOVA", "NOVA"], [3.0, 3.0, 3.0, 3.0], { "": Vector3(5, 0, 5) }, null, Vector3(1, 0, 0))
	var solo_rep := 0
	for i in range(1, solo.size()):
		if solo[i].kind == solo[i - 1].kind:
			solo_rep += 1
	ok(solo.size() == 4 and solo_rep == 0, "a monologue is cut too (%s)" % ", ".join(solo.map(func(p): return String(p.kind))))
	ok(Shots.plan([], [], {}, null, Vector3.ZERO).is_empty(), "no lines, no shots")
	print("shots: %d failed" % failed)
	quit(1 if failed > 0 else 0)
