extends SceneTree
## Aim assist, hit markers and damage direction (owner, Dec 3: "aim assist recoil control hitmarkers … better then call
## of duty"): aim_assist.gd's rules without a scene, then the HUD's hit-marker ranking and the damage-direction arcs.
const AA = preload("res://scripts/combat/aim_assist.gd")
const Controls = preload("res://scripts/player/touch_controls.gd")

var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _init() -> void:
	# --- settings
	_check("OFF gives nothing, STRONG more than STANDARD", AA.strength("off") == 0.0 and AA.strength("strong") > AA.strength("standard") and AA.strength("standard") == 1.0)
	# --- the bubble: a near body is bigger than a far one, and both are capped
	var near := AA.bubble(5.0, 0.35)
	var far := AA.bubble(60.0, 0.35)
	_check("a near target's bubble is bigger than a far one's", near > far * 3.0 and near <= AA.BUBBLE_MAX, "%.3f vs %.3f rad" % [near, far])
	# --- pick: the one deepest in its bubble, never one outside, never one too far
	var from := Vector3.ZERO
	var dir := Vector3(0, 0, -1)
	var cands := [
		{ "p": Vector3(0.6, 0, -20), "r": 0.35 },     # 1.7° off at 20 m
		{ "p": Vector3(0.15, 0, -10), "r": 0.35 },    # 0.9° off at 10 m: deeper in its (bigger) bubble
		{ "p": Vector3(8.0, 0, -10), "r": 0.35 },     # 38° off: outside
		{ "p": Vector3(0, 0, -200), "r": 0.35 },      # dead ahead but past the range
	]
	var p := AA.pick(from, dir, cands)
	_check("picks the target deepest inside its bubble", int(p.i) == 1, str(p))
	_check("nothing outside the bubbles is picked", int(AA.pick(from, dir, [cands[2], cands[3]]).i) == -1)
	# --- slowdown: strongest in the middle, none outside, more down the sights, OFF none
	var mid := AA.slowdown(0.0, 0.0, 1.0)
	var edge := AA.slowdown(0.95, 0.0, 1.0)
	_check("the look slows most over the middle of a target", mid < edge and edge < 1.0 and mid >= 0.3, "%.2f middle, %.2f edge" % [mid, edge])
	_check("no slowdown off target or with assist OFF", AA.slowdown(1.2, 0.0, 1.0) == 1.0 and AA.slowdown(0.0, 1.0, 0.0) == 1.0)
	_check("down the sights slows more than from the hip", AA.slowdown(0.2, 1.0, 1.0) < AA.slowdown(0.2, 0.0, 1.0))
	# --- follow: only while the thumb is working, a share of the target's motion, never a big jump
	var f := AA.follow(0.02, 0.0, true, 0.0, 1.0)
	_check("the view follows a share of a strafing target", f.x > 0.004 and f.x < 0.02, "%.4f of 0.02 rad" % f.x)
	_check("no follow while the player is idle (it never aims for you)", AA.follow(0.02, 0.0, false, 1.0, 1.0) == Vector2.ZERO)
	_check("a respawn / teleport is not chased", AA.follow(1.5, 0.0, true, 1.0, 1.35).length() <= AA.ROT_STEP_MAX + 1e-6)
	_check("the follow wraps across ±180°", AA.follow(TAU - 0.01, 0.0, true, 0.0, 1.0).x < 0.0)
	# --- the ADS snap closes most of an 8° error over a sights' rise (~0.2 s), and none with OFF
	var err := 0.14
	for i in 12:
		err -= err * AA.snap_k(1.0 / 60.0, 1.0)
	_check("raising the sights eases onto a near target", err < 0.14 * 0.15 and AA.snap_k(1.0 / 60.0, 0.0) == 0.0, "left %.4f rad" % err)
	# --- the direction maths matches the mover's yaw (forward = (-sin yaw, 0, -cos yaw))
	var yaw := 0.7
	_check("yaw_of matches the mover", absf(AA.yaw_of(Vector3(-sin(yaw), 0, -cos(yaw))) - yaw) < 1e-5)

	# --- the HUD: a kill's mark is not covered by the same shot's plain hit; a later hit replaces it
	var c := Controls.new()
	c.hit_marker("kill")
	c.hit_marker("hit")
	_check("the kill mark outranks the same instant's hit", c._hit_kind == "kill")
	c._hit_t = 0.02
	c.hit_marker("head")
	_check("a fresh hit replaces a mark that is fading", c._hit_kind == "head")
	c.hit_marker("nonsense")
	_check("an unknown mark is a plain hit", c._hit_kind == "hit" or c._hit_kind == "head")
	# --- damage direction: arcs stack up to four, the same side refreshes, they fade
	c.hurt_from(0.0, 20.0)
	c.hurt_from(0.1, 20.0)          # same side: refreshes, no new arc
	c.hurt_from(PI * 0.5, 20.0)
	c.hurt_from(PI, 20.0)
	c.hurt_from(-PI * 0.5, 20.0)
	c.hurt_from(2.4, 20.0)
	_check("damage arcs: one per side, at most four", c._hurt_dirs.size() == 4, str(c._hurt_dirs.size()))
	c.free()

	print("Aim assist test: ", ok)
	quit(0 if ok else 1)
