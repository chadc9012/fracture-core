extends Node
## The game trailer's footage (owner, Jan 1: "Trailer for game"): one clip per run, a numbered PNG for each frame, cut
## together by tools/make_trailer.py. Opens the game the way its own menus do (the tour tool's SPOT), waits for it to
## settle, then films SECS seconds at 30 fps — run it with --fixed-fps 30 so the game's clock steps 1/30 s a frame
## however slowly the renderer draws. Not a test.
##   OUT=<dir> SPOT=<spot> [SECS=4] [WAIT=60] [HUD=0] [CAM=game|dolly|crane|orbit] [FROM=x,y,z] [TO=x,y,z]
##     [LOOK=x,y,z] [DEG=40] [ACT=none|drive|fight|rain] xvfb-run godot --fixed-fps 30 --resolution 1280x720 \
##     --rendering-driver opengl3 --path godot-world-fracture res://tests/tools/_trailer_shot.tscn
## SPOT as _tour_shot.gd (title, menu, go:<action>[:<arg>], street:<style>:<day|night>, door:<id>[:<style>]).
## CAM: game = the game's own camera; dolly = a camera from FROM to TO (metres in the game camera's frame at the start:
## x right, y up, z back), looking at LOOK in the same frame; crane = dolly looking at the operator; orbit = DEG degrees
## around LOOK at FROM's distance and height. ACT: drive = into the nearest car and away at full throttle; rain = the
## weather held at a thunderstorm; fight = the street's troopers called on you.
const Weather := preload("res://scripts/world/weather.gd")

var _main: Node
var _cam: Camera3D
var _anchor := Transform3D.IDENTITY

func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d

func _vec(k: String, d: String) -> Vector3:
	var p := _env(k, d).split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))

func _ready() -> void:
	var act := _env("ACT", "none")
	if act == "rain":
		Weather.forced = "thunderstorm"
	elif _env("WEATHER", "") != "":
		Weather.forced = _env("WEATHER", "")
	var spot := _env("SPOT", "title")
	_main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await _settle(30, 5.0)
	var parts := spot.split(":")
	var kind := parts[0]
	if kind != "title":
		if _main.has_method("_close_title"):
			_main._close_title()
		if _main.get("creator"):
			_main._close_creator()
		await _settle(5, 1.0)
	match kind:
		"menu":
			_main._open_director()
		"go":
			_main._director_launch(parts[1], parts[2] if parts.size() > 2 else "")
		"street":
			_main._open_street(parts.size() < 3 or parts[2] != "day", parts[1] if parts.size() > 1 else "nexus", true)
		"door":
			var style := parts[2] if parts.size() > 2 else "nexus"
			_main._open_street(true, style, true)
			await _settle(40, 20.0)
			if _main.street:
				_main.street._enter_door(parts[1])
	await _settle(int(_env("FRAMES", "300")), float(_env("WAIT", "10")))
	var st: Node = _main.get("street")
	if act == "drive" and st:
		_drive(st)
		await _settle(20, 0.0)
	if act == "fight" and st and st.get("enemies"):
		_fight(st)
		await _settle(10, 0.0)
	if _env("HUD", "1") == "0":
		_hide_hud(get_tree().root)
	_camera()
	var secs := float(_env("SECS", "4"))
	var n := int(secs * 30.0)
	var out := _env("OUT", "clip")
	DirAccess.make_dir_recursive_absolute(out)
	for i in n:
		_step_cam(float(i) / maxf(1.0, n - 1.0), st)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [out, i])
		await get_tree().process_frame
	print("TRAILER wrote ", n, " frames of ", spot)
	Weather.forced = ""
	get_tree().quit(0)

## at least `frames` frames and `secs` real seconds. No GPU here: while waiting nothing is drawn (the render loop off —
## needs --fixed-fps, so each frame is still 1/30 s of game time; remove if the game gets GPU particles), and the last
## few frames are drawn so the screen is live when the filming starts.
func _settle(frames: int, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	var k := 0
	RenderingServer.render_loop_enabled = false
	while k < frames or Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame
		k += 1
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame

## every 2D layer and panel off, but not the containers the 3D is drawn through (or the chain of controls down to them)
func _hide_hud(n: Node) -> void:
	var keep := {}
	for svc in n.find_children("*", "SubViewportContainer", true, false):
		var a: Node = svc
		while a:
			keep[a] = true
			a = a.get_parent()
	_hide_under(n, keep)

func _hide_under(n: Node, keep: Dictionary) -> void:
	for c in n.get_children():
		if c is SubViewport:
			_hide_under(c, keep)       # the 3D world's own 2D layers (HUD canvases inside it)
		elif c is CanvasLayer:
			(c as CanvasLayer).visible = false
		elif c is Label3D:
			(c as Label3D).visible = false     # the world's floating signs and markers off for a clean frame
		elif c is Control and not keep.has(c):
			(c as Control).visible = false
		else:
			_hide_under(c, keep)

## the camera the game is filming with: the root's, or the current one inside a SubViewport (the street draws there)
func _game_cam() -> Camera3D:
	var best: Camera3D = null
	for vp in get_tree().root.find_children("*", "SubViewport", true, false):
		var c := (vp as SubViewport).get_camera_3d()
		if c and (vp as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			best = c
	return best if best else get_viewport().get_camera_3d()

## into the nearest unlocked car, and away: the street's controls scripted to full throttle
func _drive(st: Node) -> void:
	var best: Node3D = null
	var op: Vector3 = st.operator.position
	for pc in st.parked:
		if is_instance_valid(pc) and pc.visible and not bool(pc.get_meta("locked", false)):
			if best == null or op.distance_to(pc.position) < op.distance_to(best.position):
				best = pc
	if best == null:
		return
	st.enter_car(best)
	st.controls.scripted = true
	st.controls.move = Vector2(0.0, 1.0)

## the troopers come for you: a squad called down the street
func _fight(st: Node) -> void:
	var en: Node = st.enemies
	var op: Vector3 = st.operator.position
	for i in 4:
		var at := op + Vector3(randf_range(-6.0, 6.0), 0, -18.0 - i * 3.0)
		if en.has_method("spawn"):
			en.spawn("soldier", at, [at, op], 2)

func _camera() -> void:
	var mode := _env("CAM", "game")
	var game := _game_cam()
	if mode == "game" or game == null:
		return
	_anchor = game.global_transform
	# keep the anchor level: x right, y up, z back along the game camera's heading
	var back := _anchor.basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	_anchor.basis = Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back)
	_cam = Camera3D.new()
	_cam.fov = game.fov
	_cam.far = game.far
	_cam.near = game.near
	_cam.environment = game.environment
	_cam.attributes = game.attributes
	game.get_parent().add_child(_cam)
	_cam.current = true

func _step_cam(t: float, st: Node) -> void:
	if _cam == null:
		return
	var e := t * t * (3.0 - 2.0 * t)          # ease in and out
	var mode := _env("CAM", "game")
	var look := _anchor * _vec("LOOK", "0,0,-30")
	var at: Vector3
	match mode:
		"orbit":
			var from := _vec("FROM", "0,6,14")
			var ang := deg_to_rad(float(_env("DEG", "40"))) * (e - 0.5)
			var r := Vector2(from.x, from.z).length()
			var local := Vector3(sin(ang) * r, from.y, cos(ang) * r)
			at = _anchor * Vector3.ZERO + _anchor.basis * local + (look - _anchor * Vector3.ZERO) * Vector3(1, 0, 1)
		_:
			at = _anchor * _vec("FROM", "0,0,0").lerp(_vec("TO", "0,0,-10"), e)
	if mode == "crane" and st and st.get("operator"):
		look = (st.operator as Node3D).global_position + Vector3(0, 1.4, 0)
	_cam.current = true
	_cam.global_position = at
	if at.distance_to(look) > 0.1:
		_cam.look_at(look, Vector3.UP)
