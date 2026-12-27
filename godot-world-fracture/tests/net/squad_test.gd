extends SceneTree
## squad_rules.gd, and squad_chat.gd against the local stand-in (tests/net/realtime_mock.py on 4501): a squad of two hears
## each other; a third player who is not on it hears nothing. Prints "squad: N failed".
const R := preload("res://scripts/net/squad_rules.gd")
const Online := preload("res://scripts/net/online.gd")
const Chat := preload("res://scripts/net/squad_chat.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		failed += 1
func _initialize() -> void:
	_run.call_deferred()
func _wait(cond: Callable, secs := 5.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < secs * 1000.0:
		await process_frame
	return cond.call()
func _net(id: String, nm: String) -> Node:
	var n: Node = Online.new()
	n._setup(self)
	n.id = id
	n.display = nm
	n.rt.me = id
	root.add_child(n)
	return n
func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var c := R.make_code(rng)
	ok(c.length() == 5 and R.clean_code(c.to_lower()) == c, "codes are 5 characters, case-free")
	ok(R.clean_code("ab0de") == "" and R.clean_code("abc") == "", "a bad code is refused")
	ok(R.clean_line("  hi\u0007 there  ") == "hi there" and R.clean_line("x".repeat(500)).length() == 140, "lines are cleaned and cut")
	ok(R.capacity("fireteam") == 3 and R.capacity("party") == 12 and R.is_full("fireteam", 3) and not R.is_full("fireteam", 2), "fireteam 3, squad 6, party 12")
	ok(R.leader("m", { "c": 1, "a": 1 }) == "a", "the lowest id leads")
	ok(not R.accept("x", { "y": 1 }, "hi", -99.0, 5.0) and R.accept("y", { "y": 1 }, "hi", -99.0, 5.0) and not R.accept("y", { "y": 1 }, "hi", 4.5, 5.0), "strangers and floods are dropped")
	Online.url_override = "ws://127.0.0.1:4501"
	var na := _net("alice", "Alice")
	var nb := _net("bob", "Bob")
	var nc := _net("carol", "Carol")
	var a: Node = Chat.new()
	var b: Node = Chat.new()
	var cc: Node = Chat.new()
	for x in [a, b, cc]:
		root.add_child(x)
	a.setup(na)
	b.setup(nb)
	cc.setup(nc)
	var code: String = a.create("squad")
	ok(code.length() == 5, "Alice starts a squad: " + code)
	b.join(code)
	var got_b := []
	var got_c := []
	var got_a := []
	b.line.connect(func(n: String, t: String): got_b.append([n, t]))
	cc.line.connect(func(n: String, t: String): got_c.append([n, t]))
	a.line.connect(func(n: String, t: String): got_a.append([n, t]))
	cc.join(R.make_code(rng))           # Carol is in some other squad
	ok(await _wait(func(): return a.members().has("bob") and b.members().has("alice")), "Alice and Bob see each other")
	ok(not a.members().has("carol"), "Carol is not on it")
	a.say("meet at the casino")
	ok(await _wait(func(): return got_b.size() == 1) and got_b[0] == ["Alice", "meet at the casino"], "Bob hears Alice")
	await create_timer(0.6).timeout
	ok(got_c.is_empty(), "Carol, in another squad, hears nothing")
	a.announce_shard(3)
	ok(await _wait(func(): return nb.squad_shard == 3), "the leader's shard reaches Bob")
	b.leave()
	ok(nb.squad_shard == 0 and not b.in_squad(), "leaving clears the squad")
	print("squad: %d failed" % failed)
	quit(failed)
