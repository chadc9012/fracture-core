extends Node
## Shard Harvest played without a window (owner "next" Nov 28, the Killbox doc's build order): a real match on Kaiju
## Complex with both bot teams fighting and the operator in it — eliminations drop shards where fighters fall, a crystal
## stands for each, bots run for them, taking scores and denying doesn't, the HUD and board read it, the operator scores
## by walking onto a rival's shard, and a match plays to its finish and pays out.
##   godot --headless --path godot-world-fracture res://tests/killbox/harvest_play.tscn
const ArenaView := preload("res://scripts/killbox/arena_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0
var _backup := {}

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	for path in [Gear.PATH, Gear.PROFILE]:
		_backup[path] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else null
	await _run()
	for path in _backup:
		if _backup[path] == null:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			FileAccess.open(path, FileAccess.WRITE).store_string(_backup[path])
	print("harvest play test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)

func _run() -> void:
	var v := ArenaView.new()
	v.arena_id = "kaiju-complex"
	v.mode_id = "harvest"
	add_child(v)
	await _frames(4)
	var m = v.match_state
	ok(m != null and m.kind == "harvest" and m.target() == 60, "Shard Harvest starts on Kaiju Complex, first to 60")
	if m == null:
		return
	v.controls.scripted = true
	# the bots fight it out: four minutes of match time (bot fights vary run to run)
	var drops_seen := 0
	var crystals_seen := 0
	var goals := 0
	var last_id := 0
	for i in 4800:
		v._process(0.05)
		if m._shard_id > last_id:
			drops_seen += m._shard_id - last_id
			last_id = m._shard_id
		crystals_seen = maxi(crystals_seen, v._shard_nodes.size())
		if i % 20 == 0:
			for e in v.enemies.enemies:
				if e.goal != null and not m.shards.is_empty():
					goals += 1
					break
		if m.over:
			break
	print("     after %.0f s: us %d them %d, %d shards dropped, %d on the field, kills %d" % [m.clock, m.us, m.them, drops_seen, m.shards.size(), m.player_kills])
	ok(drops_seen >= 3, "eliminations drop shards (%d)" % drops_seen)
	ok(crystals_seen > 0, "a crystal stands on the field for each shard (up to %d at once)" % crystals_seen)
	ok(goals > 0, "bots run for shards when one lies near")
	ok(m.us + m.them > 0, "shards taken score (us %d, them %d)" % [m.us, m.them])
	ok(m.us + m.them < drops_seen, "fewer points than shards: denials and fades score nothing")
	ok(v._shard_nodes.size() == m.shards.size(), "crystals match the shards on the field (%d)" % m.shards.size())
	ok(v._hud_line().contains("to take") and v._board_text().contains("shards: "), "the HUD and the board read it: " + v._hud_line())
	# the operator walks onto a rival's shard: a point, a toast
	var us0: int = m.us
	var at: Vector3 = v.operator.position
	m.drop_shard(at.x + 0.5, at.z, 0)
	v._process(0.05)
	ok(m.us == us0 + 1 and m.player_taken >= 1, "the operator takes a rival's shard: +1 (%d → %d)" % [us0, m.us])
	# the operator falls: their shard drops where they stood
	var n_before: int = m.shards.size()
	v._on_operator_down()
	ok(m.shards.size() == n_before + 1 and int(m.shards[m.shards.size() - 1].team) == 1, "the operator's fall drops a shard of ours")
	# play it out: the score reaches 60 and the match pays
	m.us = 59
	m.drop_shard(v.operator.position.x, v.operator.position.z, 0)
	v._respawn_t = 0.0
	v.enemies.down = 0.0
	v.enemies.hull = v.enemies.hull_max
	for i in 40:
		v._process(0.05)
		await _frames(1)
		if v._paid:
			break
	ok(m.over and m.winner == "us", "first to 60 wins (%d – %d)" % [m.us, m.them])
	ok(v._paid and v._done_panel != null, "the match pays out and shows its result")
