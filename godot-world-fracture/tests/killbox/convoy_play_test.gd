extends Node
## Convoy on Celestial Span played without a window (owner "next" Nov 28, the Killbox doc's large maps): the bridge
## builds (deck, plazas, terraces, catwalks, stairs), the War Rig stands at your end, the bots escort and contest it
## and it rolls down the route, the Span Collapse wreckage holds it, the half swaps who pushes, and the match finishes
## and pays.
##   godot --headless --path godot-world-fracture res://tests/killbox/convoy_play.tscn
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
	print("convoy play test: " + str(fails == 0))
	get_tree().quit(0 if fails == 0 else 1)

func _run() -> void:
	var v := ArenaView.new()
	v.arena_id = "celestial-span"
	v.mode_id = "convoy"
	add_child(v)
	await _frames(4)
	var m = v.match_state
	ok(m != null and m.kind == "convoy" and m.route.size() >= 2 and m.route_length() > 150.0, "Convoy starts on Celestial Span with a %d m route" % (int(m.route_length()) if m else 0))
	if m == null:
		return
	# the bridge stands: the deck, both plazas, the catwalks 5 m under the deck, the stairs between them
	ok(v.arena.surface_at(0, 0) == 20.0 and v.arena.surface_at(24, 30) == 15.0 and v.arena.surface_at(-24, -30) == 15.0 and v.arena.surface_at(-10, 95) == 20.0, "deck at 20 m, catwalks at 15 m, plazas at the ends")
	ok(v.arena.surface_at(18, 50) < 20.0 and v.arena.surface_at(18, 50) > 15.0, "a stair runs from the deck down to the catwalk")
	ok(v._truck != null and v._truck.get_child_count() > 1 and v._truck.position.z > 80.0, "the War Rig stands at your end of the bridge (z %.0f)" % (v._truck.position.z if v._truck else 0.0))
	v.controls.scripted = true
	# the first half: the bots work the truck
	var rolled := 0.0
	var states := {}
	for i in 2400:
		v._process(0.05)
		states[m.truck_state] = true
		if m.half == 1:
			rolled = maxf(rolled, m.progress)
		if m.half == 2 or m.over:
			break
	print("     half 1: pushed %.0f m, states %s, clock %s" % [rolled, str(states.keys()), m.clock_text()])
	ok(rolled > 5.0, "your bots escort it down the bridge (%.0f m)" % rolled)
	ok(states.has("contested") or states.has("stopped"), "the rivals get in its way (states %s)" % str(states.keys()))
	ok(absf(v._truck.position.z - m.truck_at().y) < 0.01, "the truck model follows the rules' position")
	# the Span Collapse: put the truck just short of the wreckage and raise it — it holds
	if m.half == 1:
		m.progress = 80.0
		v._set_event(true)
		v._process(0.05)
		ok(m.truck_state == "blocked", "the Span Collapse wreckage holds the truck (state %s)" % m.truck_state)
		v._set_event(false)
		m.half_clock = m.half_time() - 0.01
	for i in 200:
		v._process(0.05)
		if m.half == 2:
			break
	ok(m.half == 2 and m.attackers == 0, "half time: the rivals push now")
	ok(v._truck.position.z < -80.0 or m.round_over > 0.0, "their truck starts from the Neon end")
	ok(v._hud_line().contains("STOP IT") and v._board_text().contains("you defend"), "HUD and board turn round: " + v._hud_line())
	# play it out: the half's clock runs down
	m.half_clock = m.half_time() - 0.01
	for i in 400:
		v._process(0.05)
		await _frames(1)
		if v._paid:
			break
	ok(m.over and m.winner in ["us", "them", "draw"], "the match ends: %s (%d m to %d m)" % [m.winner, m.us, m.them])
	ok(v._paid and v._done_panel != null, "it pays out and shows the result")
