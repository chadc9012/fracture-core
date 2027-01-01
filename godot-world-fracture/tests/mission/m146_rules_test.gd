extends SceneTree
## Mission 146's mechanics without a scene (scripts/mission/m146/memory_rules.gd): the conduits open one at a time and only
## while the operator stands in the ring; the chambers count once each; an anchor is held, then verified — the original
## restores it, a reconstruction corrupts it and a second loses it, and holding two at once resets the check; the
## Memory Eater holds at 66% through phase I, takes nothing in phase II until the six originals are lit (a reconstruction
## heals it), and in phase III only while the core is open after the relays and the verification platform; the
## distortions hurt on their edge; the results carry what happened.
##   godot --headless --path godot-world-fracture --script res://tests/mission/m146_rules_test.gd
const Rules := preload("res://scripts/mission/m146/memory_rules.gd")
const Codex := preload("res://scripts/mission/m146/codex.gd")
const Slice := preload("res://scripts/mission/m146/memory_slice.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var r := Rules.new()
	# the conduits
	for i in 100:
		r.conduits_step(0.5, false)
	ok(r.conduit == 0 and r.conduit_charge == 0.0, "a conduit does not charge while you stand outside its ring")
	var evs: Array = []
	for i in 200:
		var e: String = r.conduits_step(0.5, true)
		if e != "":
			evs.append(e)
	ok(evs == ["conduit", "conduit", "open"] and r.conduit == 3, "three conduits, one at a time, then the archive opens: %s" % str(evs))
	# the chambers
	ok(r.enter_chamber("B") and not r.enter_chamber("B") and not r.enter_chamber("Z"), "a chamber plays once, and only A/B/C")
	r.enter_chamber("A")
	ok(not r.chambers_done(), "two of three is not done")
	r.enter_chamber("C")
	ok(r.chambers_done(), "all three in any order")
	# the anchors
	ok(r.anchors_step(1.0, false) == "", "an anchor waits for you")
	var ev := ""
	for i in 7:
		ev = r.anchors_step(1.0, true)
	ok(ev == "" and r.anchor_state[0] == Rules.Anchor.HOLDING, "held for 7 s: not yet")
	ok(r.anchors_step(1.0, false, true) == "interrupted" and r.anchor_state[0] == Rules.Anchor.DORMANT and r.anchor_hold == 0.0, "another anchor at the same time resets the check")
	for i in 8:
		ev = r.anchors_step(1.0, true)
	ok(ev == "verify", "8 s held: its record is up for verification")
	var opts: Array = r.anchor_options(0)
	ok(String(opts[0][0]) == "false" and String(opts[1][0]) == "original", "the archive shows its reconstruction first on anchor I")
	ok(r.anchor_pick("false") == "corrupted" and r.anchor_state[0] == Rules.Anchor.DORMANT, "the reconstruction corrupts it: hold it again")
	for i in 8:
		r.anchors_step(1.0, true)
	ok(r.anchor_pick("original") == "restored" and r.anchor == 1, "the original restores it")
	for i in 8:
		r.anchors_step(1.0, true)
	ok(String(r.anchor_options(1)[0][0]) == "original", "anchor II shows the original first")
	r.anchor_pick("false")
	for i in 8:
		r.anchors_step(1.0, true)
	ok(r.anchor_pick("false") == "lost" and r.anchor_state[1] == Rules.Anchor.LOST, "a second reconstruction loses that anchor's memory")
	for i in 8:
		r.anchors_step(1.0, true)
	r.anchor_pick("original")
	ok(r.anchors_done() and r.anchors_restored() == 2, "all settled: two of three records intact")
	for rec in Rules.RECORDS:
		ok(String(rec.original) != String(rec["false"]) and int(rec.fact) >= 1 and int(rec.fact) <= 5, "%s rests on evidence line %d" % [rec.title, int(rec.fact)])
	# the Memory Eater
	ok(r.phase == 0 and is_equal_approx(r.boss_floor(), 0.66) and not r.boss_immune(), "phase I: it can be hurt down to 66%")
	var moved := false
	for i in 20:
		moved = r.shuffle_step(0.5) or moved
	ok(moved and r.real_slot >= 0 and r.real_slot <= 2, "the three bodies trade places")
	ok(r.boss_hull(0.66) == "phase2" and r.phase == 1, "at 66%: False History")
	ok(r.boss_immune() and r.boss_floor() == 1.0, "phase II: no damage while the originals are dark")
	var orig: Array = []
	var fake: Array = []
	for k in r.markers.size():
		(orig if bool(r.markers[k].original) else fake).append(k)
	ok(orig.size() == 6 and fake.size() == 6, "six originals, six reconstructions")
	var platforms := {}
	for k in orig:
		platforms[int(r.markers[k].platform)] = true
	ok(platforms.size() == 6, "one original on each of the six platforms")
	ev = ""
	for i in 4:
		var e1: String = r.marker_step(0.5, fake[0])
		if e1 != "":
			ev = e1
	ok(ev == "false" and r.heals == 1 and r.originals_on == 0, "a reconstruction feeds it (and does not count)")
	ok(r.marker_step(0.5, orig[0]) == "" and r.marker_step(0.5, -1) == "" and r.markers[orig[0]].hold == 0.0, "stepping off resets a marker")
	var got: Array = []
	for k in orig:
		for i in 4:
			var e2: String = r.marker_step(0.5, k)
			if e2 != "":
				got.append(e2)
	ok(got.size() == 6 and got.back() == "all" and r.originals_on == 6, "the six originals: %s" % str(got))
	ok(not r.boss_immune() and is_equal_approx(r.boss_floor(), 0.33), "then it can be hurt down to 33%")
	ok(r.boss_hull(0.33) == "phase3" and r.phase == 2, "at 33%: The Original Breach")
	ok(r.boss_immune(), "the core is sealed")
	var out: Dictionary = r.breach_step(5.0, true, 50.0)
	ok(not r.verified, "the platform does nothing while a relay stands")
	for k in 3:
		ok(not r.relay_hit(k, 100.0), "relay %d takes a hit" % k)
		ok(r.relay_hit(k, 200.0), "relay %d falls" % k)
	ok(r.relays_down() == 3, "three relays down")
	var seen := ""
	for i in 10:
		out = r.breach_step(0.5, true, 50.0)
		if String(out.event) != "":
			seen = String(out.event)
	ok(seen == "verified" and r.core_open and not r.boss_immune() and r.boss_floor() == 0.0 and r.boss_mult() == 1.5, "verification held: the core opens, ×1.5")
	var evs2: Array = []
	for i in 40:
		out = r.breach_step(0.5, false, 50.0)
		if String(out.event) != "":
			evs2.append(String(out.event))
	ok(evs2.has("shut") and evs2.has("open"), "the core opens and seals in windows: %s" % str(evs2))
	# the distortions
	var r2 := Rules.new()
	r2.phase = 2
	var hurt := 0.0
	for i in 200:
		hurt += float(r2.breach_step(0.05, false, 12.0).hit)
	ok(hurt > 0.0, "a distortion hurts on its edge (%.0f)" % hurt)
	var r3 := Rules.new()
	r3.phase = 2
	var hurt_air := 0.0
	for i in 200:
		hurt_air += float(r3.breach_step(0.05, false, 12.0, true).hit)
	ok(hurt_air == 0.0, "jumping its edge clears it")
	r.contain()
	var res: Dictionary = r.results()
	ok(int(res.m146_anchors_restored) == 2 and int(res.m146_anchors_lost) == 1 and int(res.m146_reconstructions_trusted) == 1 and String(res.m146_memory_eater) == "contained", "the results: %s" % str(res))
	# the codex and the line Mission 147 opens on
	var p := {}
	ok(Codex.unlock(p, "six-channels") and not Codex.unlock(p, "six-channels") and Codex.has(p, "six-channels"), "a codex entry unlocks once")
	ok(not Codex.unlock(p, "nope"), "only real entries")
	ok(Slice.later_line({}) == "" and Slice.later_line({ "m146_anchors_restored": 3 }).contains("all three") and Slice.later_line({ "m146_anchors_restored": 1 }).contains("1 of three"), "Mission 147 hears what survived")
	print("m146 rules: %d failed" % failed)
	quit(1 if failed else 0)
