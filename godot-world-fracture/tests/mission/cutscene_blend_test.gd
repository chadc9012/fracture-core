extends SceneTree
## The cutscene hand-off (cutscene.gd, Dec 5): the camera eases from the gameplay view into the first shot and back out to
## gameplay at the end instead of cutting.
##   godot --headless --path godot-world-fracture --script res://tests/mission/cutscene_blend_test.gd
const Cutscene = preload("res://scripts/mission/cutscene.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)     # the nodes' _ready runs on the first frame

func _run() -> void:
	ok(is_equal_approx(Cutscene.ease_k(0.0, 1.0), 0.0) and is_equal_approx(Cutscene.ease_k(1.0, 1.0), 1.0) and Cutscene.ease_k(0.5, 1.0) == 0.5 and Cutscene.ease_k(5.0, 1.0) == 1.0, "the ease runs 0 to 1 and clamps")
	var cam := Camera3D.new()
	root.add_child(cam)
	var game := Transform3D(Basis.IDENTITY, Vector3(0, 2, 10))
	cam.global_transform = game
	var cs := Cutscene.new()
	root.add_child(cs)
	var shot := Vector3(40, 3, -20)
	cs.play([{ "speaker": "NOVA", "text": "Hold.", "seconds": 1.0, "look": Vector3.ZERO, "from": shot }], cam)
	# the first frames: still near the game's view, not on the shot
	cam.global_transform = game
	cs._process(1.0 / 60.0)
	var first: float = cam.global_position.distance_to(game.origin)
	ok(first < 3.0, "the first frame is still near the gameplay view (%.2f m from it)" % first)
	var mid := 0.0
	for i in 20:
		cs._process(1.0 / 60.0)
	mid = cam.global_position.distance_to(shot)
	for i in 30:
		cs._process(1.0 / 60.0)
	ok(cam.global_position.distance_to(shot) < 0.2 and mid > 0.5, "the camera eases onto the shot (%.1f m off after 20 frames, on it after 50)" % mid)
	# run to the end of the beat
	var guard := 0
	while cs.playing and guard < 400:
		cs._process(1.0 / 60.0)
		guard += 1
	ok(not cs.playing, "the cutscene ends")
	# the game takes the camera back each frame; the blend eases the view out from the last shot
	var d0 := 0.0
	var d_mid := 0.0
	for i in 60:
		cam.global_transform = game      # the game places its own camera first
		cs._process(1.0 / 60.0)
		if i == 0:
			d0 = cam.global_position.distance_to(game.origin)
		if i == 20:
			d_mid = cam.global_position.distance_to(game.origin)
	ok(d0 > 30.0 and d_mid < d0 and d_mid > 1.0, "after the end the view glides back (%.1f m, then %.1f m from gameplay)" % [d0, d_mid])
	for i in 20:
		cam.global_transform = game
		cs._process(1.0 / 60.0)
	ok(cam.global_position.distance_to(game.origin) < 0.01, "and lands exactly on the gameplay view")
	cam.global_transform = game
	cs._process(1.0 / 60.0)
	ok(cam.global_position.distance_to(game.origin) < 0.01, "once landed the cutscene leaves the camera alone")
	# a cut between angles dips toward black for a moment and clears (a beat flagged `cut`)
	var cs2 := Cutscene.new()
	root.add_child(cs2)
	await process_frame
	cs2.play([
		{ "speaker": "NOVA", "text": "One.", "seconds": 0.5, "look": Vector3.ZERO, "from": Vector3(8, 3, 8) },
		{ "speaker": "NOVA", "text": "Two.", "seconds": 0.5, "look": Vector3.ZERO, "from": Vector3(-8, 2, 6), "cut": true },
	], cam)
	var dipped := 0.0
	var seen_cut := false
	for i in 120:
		cs2._process(1.0 / 60.0)
		if cs2._i == 1:
			seen_cut = true
			dipped = maxf(dipped, cs2._dip.modulate.a)
	ok(seen_cut and dipped > 0.3, "the cut dips toward black (%.2f at most)" % dipped)
	for i in 30:
		cs2._process(1.0 / 60.0)
	ok(cs2._dip.modulate.a == 0.0, "and the dip clears")
	print("cutscene blend: %d failed" % failed)
	quit(1 if failed > 0 else 0)
