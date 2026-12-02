extends Node
## The street reacting (scripts/npc/reactions.gd), for a look: four walkers up the walk from the operator, then gunfire,
## a crash across the road, and a bump, each captured a moment later with the speech bubbles up.
##   xvfb-run godot --path . --resolution 1280x720 res://tests/tools/react_shot.tscn -- /tmp/react
## (writes <prefix>-life.png, -gunfire.png, -crash.png, -bump.png, or the kinds after the prefix: "-- /tmp/r life";
## restores the profile and the people's memory)
const Main := preload("res://scripts/main.gd")
const Memory := preload("res://scripts/npc/memory.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var m: Control
var out := "/tmp/react"
var _saved := {}

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	for p in [Gear.PROFILE, Memory.PATH]:
		var f := FileAccess.open(p, FileAccess.READ)
		_saved[p] = f.get_as_text() if f else null
	m = Main.new()
	add_child(m)
	await _frames(3)
	m._title_action("continue")
	await _frames(8)
	var st: Control = m.street
	st.controls.scripted = true
	st.controls.move = Vector2.ZERO
	var kinds := ["life", "gunfire", "crash", "bump"]
	if args.size() > 1:
		kinds = Array(args[1].split(","))
	for kind in kinds:
		var op: Node3D = st.operator
		op.position = Vector3(10.5, 0.18, -20.0)
		var ws: Array = st.civilians.walkers
		for k in mini(4, ws.size()):
			var w = ws[k]
			w.mover.position = Vector3(9.2 + 1.4 * float(k % 3), 0.18, -23.5 - 1.6 * float(k))
			w.mover.heading = 0.0 if k % 2 == 0 else PI
			w.pause = 3.0
			w.scare = 0.0
			w.say_cool = 0.0
			w.say_in = -1.0
			w.stare_t = 0.0
		st.look_from(Vector3(13.8, 2.4, -16.0), Vector3(9.5, 1.3, -27.0))
		await _frames(6)
		for k in mini(4, ws.size()):
			ws[k].pause = 0.0 if kind == "gunfire" else ws[k].pause
		match kind:
			"life":
				# street life: a call, a text, two talking, a look in the window, one waiting at the crossing
				var spots := [Vector3(12.4, 0.18, -24.0), Vector3(10.2, 0.18, -26.5), Vector3(11.2, 0.18, -29.0), Vector3(11.4, 0.18, -30.6), Vector3(13.6, 0.18, -33.0)]
				for k in mini(5, ws.size()):
					ws[k].pause = 0.0
					ws[k].side = 1.0
					ws[k].jogger = false
					ws[k].mover.position = spots[k]
				ws[2].dir = -1.0
				ws[3].dir = 1.0
				st.civilians.begin_act(ws[0], "phone")
				st.civilians.begin_act(ws[1], "text")
				st.civilians.begin_act(ws[2], "chat")
				st.civilians.begin_act(ws[4], "browse")
				if ws.size() > 5:
					ws[5].pause = 0.0
					ws[5].side = 1.0
					ws[5].dir = -1.0
					ws[5].mover.position = Vector3(9.2, 0.18, -19.0)
					st.civilians.begin_act(ws[5], "cross")
			"bump":
				ws[0].say_cool = 0.0
				st.civilians.bump(ws[0], ws[0].mover.position - op.position, 2.5)
			"crash":
				st.street_event("crash", Vector3(-4.0, 0.5, -34.0))
			_:
				st.street_event("gunfire", op.position)
		await _frames(26)
		print("react shot ", kind, ": ", st.civilians.said.slice(-4))
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [out, kind])
		await get_tree().create_timer(3.5).timeout
	for p in _saved:
		if _saved[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			FileAccess.open(p, FileAccess.WRITE).store_string(_saved[p])
	get_tree().quit()
