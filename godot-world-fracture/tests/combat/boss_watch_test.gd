extends SceneTree
## The boss's eyes (boss_view.gd `_watch`): which side of the line to the boss a dodge went, a jump, cover between them, the
## range. Fed to the rules' habits (player_habits.gd).
##   godot --headless --path godot-world-fracture --script res://tests/combat/boss_watch_test.gd
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const Enemies = preload("res://scripts/combat/enemies.gd")
const BossView = preload("res://scripts/combat/boss_view.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _init() -> void:
	var p := Player.new()
	root.add_child(p)
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var g := Gunplay.new()
	root.add_child(g)
	g.setup(p, [])
	var en := Enemies.new()
	root.add_child(en)
	en.setup(p, g)
	var b := BossView.new()
	root.add_child(b)
	b.setup("rift-hound", Vector3(0, 0, -20), p, g, en, func(_x: float, _z: float) -> float: return 0.0)
	# the boss at -z faces +z toward the operator at the origin: its right is -x
	for i in 4:
		p.dodge(Vector3(-1, 0, 0), 4.0, 0.4, 0.3)
		b.step(0.02)
		for k in 30:
			p.dodging()
			p.dodge_t = 0.0
			b.step(0.02)
	ok(b.rules.habits.favoured_side() == 1, "four dodges toward its right are seen as its right (%d)" % b.rules.habits.favoured_side())
	# range accumulates
	ok(b.rules.habits.mean_range() > 3.0 and b.rules.habits.mean_range() <= 20.5, "the range is watched, closing as the boss walks in (%.1f m)" % b.rules.habits.mean_range())
	# a wall between them is cover
	var b2 := BossView.new()
	root.add_child(b2)
	b2.setup("rift-hound", Vector3(0, 0, -20), p, g, en, func(_x: float, _z: float) -> float: return 0.0)
	b2.obstacles = [AABB(Vector3(-3, 0, -11), Vector3(6, 4, 1))]
	for k in 50:
		b2.step(0.02)
	ok(b2.rules.habits.cover_share() > 0.8, "a wall in the line is cover (%.2f)" % b2.rules.habits.cover_share())
	print("boss watch test: %d failed" % failed)
	quit(failed)
