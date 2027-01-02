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
var _scene: Node                  # a boss arena or a land, when the spot is one (it has operator / controls / gunplay)
var _cam: Camera3D
var _anchor := Transform3D.IDENTITY

func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d

func _vec(k: String, d: String) -> Vector3:
	var p := _env(k, d).split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))

func _ready() -> void:
	var act := _env("ACT", "none")
	if act == "fight":
		load("res://scripts/city/street_slice.gd").force_armed = true
	if act == "rain":
		Weather.forced = "thunderstorm"
	elif _env("WEATHER", "") != "":
		Weather.forced = _env("WEATHER", "")
	var spot := _env("SPOT", "title")
	var parts := spot.split(":")
	var kind := parts[0]
	# a land or a boss is opened on its own, as the look-dev tools do (not inside the main scene)
	if kind in ["land", "boss", "fly", "arena"]:
		_main = Node.new()
		add_child(_main)
	else:
		_main = load("res://scenes/main.tscn").instantiate()
		get_tree().root.add_child.call_deferred(_main)
		await _settle(30, 5.0)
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
		"boss":
			# straight into a Rift Gate boss (combat/boss_arena.gd with the boss picked)
			var ba: Control = load("res://scripts/combat/boss_arena.gd").new()
			ba.boss_id = parts[1] if parts.size() > 1 else "rift-hound"
			_main.add_child(ba)
			_scene = ba
		"fly":
			# in the air over Nexus City (flying/skyways_view.gd): off the runway and climbing before the filming starts
			var sv: Control = load("res://scripts/flying/skyways_view.gd").new()
			sv.craft_id = parts[1] if parts.size() > 1 else "vanguard-jet"
			_main.add_child(sv)
			await _settle(10, 1.0)
			sv.controls.scripted = true
			sv.controls.move = Vector2(0.0, 1.0)
			sv.controls._brake_held = true
			var tt := 0.0
			while not sv.state.airborne and tt < 40.0:
				sv._process(0.05)
				tt += 0.05
			for i in int(_env("HOLD", "160")):
				sv._process(0.05)
			sv.controls._brake_held = false
			for i in int(_env("CLIMB", "160")):
				sv._process(0.05)
			sv.controls.move = Vector2(float(_env("BANK", "0.15")), 1.0)
			_scene = sv
		"arena":
			# a Killbox match with bots (killbox/arena_view.gd): arena and mode straight in, no picker
			var av: Control = load("res://scripts/killbox/arena_view.gd").new()
			av.arena_id = parts[1] if parts.size() > 1 else "neon-yard"
			if parts.size() > 2:
				av.mode_id = parts[2]
			_main.add_child(av)
			await _settle(10, 1.0)
			_scene = av
		"land":
			# a land on foot at one of its town streets (as tests/tools/_city_shot.gd), else where it sets you down
			var v: Control = load("res://scripts/airport/arrival_view.gd").new()
			v.dest = "NXC"
			v.region_id = parts[1] if parts.size() > 1 else "old-harrow"
			_main.add_child(v)
			await _settle(10, 1.0)
			if parts.size() > 3 and parts[2] == "poi":
				_place_at_poi(v, parts[3])
			else:
				_place_on_street(v, int(parts[2]) if parts.size() > 2 else 0)
			_scene = v
	await _settle(int(_env("FRAMES", "300")), float(_env("WAIT", "10")))
	var st: Node = _main.get("street") if _main.get("street") else null
	if _scene:
		st = _scene
	if act == "drive" and st:
		_drive(st)
		await _settle(20, 0.0)
	if act == "fight" and st and st.get("enemies") and _scene == null:
		_fight(st)
		await _settle(10, 0.0)
	if act in ["squad", "boss"] and st:
		_squad(st, act == "boss")
		await _settle(20, 0.0)
	if _env("HUD", "1") == "0":
		_hide_hud(get_tree().root)
	_camera()
	if _env("DEBUG", "") != "":
		for svc in get_tree().root.find_children("*", "SubViewportContainer", true, false):
			print("SVC ", svc.get_path(), " visible ", (svc as Control).is_visible_in_tree())
		var gc := _game_cam()
		print("CAM ", gc.get_path() if gc else "none")
	var secs := float(_env("SECS", "4"))
	var n := int(secs * 30.0)
	var out := _env("OUT", "clip")
	DirAccess.make_dir_recursive_absolute(out)
	for i in n:
		_hold_line(st)
		_fight_beat(st, i)
		_ability_beat(i)
		_team_beat(st, i)
		_step_cam(float(i) / maxf(1.0, n - 1.0), st)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [out, i])
		await get_tree().process_frame
	print("TRAILER wrote ", n, " frames of ", spot)
	Weather.forced = ""
	get_tree().quit(0)

## on one of the land's named places (its map's pois: a village, a crater, falls, a shelf), for CAM=around
func _place_at_poi(v: Control, poi: String) -> void:
	var reg: Node = v.get("region")
	var op: Node3D = v.get("operator")
	if reg == null or op == null:
		return
	for pp in (reg.m.get("pois", []) as Array):
		if String(pp.get("id", "")) == poi:
			var q: Vector2 = reg._loc(float(pp.x), float(pp.z))
			op.position = Vector3(q.x, reg.ground(q.x, q.y) + 0.1, q.y)
			return

func _place_on_street(v: Control, pick: int) -> void:
	var reg: Node = v.get("region")
	var op: Node3D = v.get("operator")
	if reg == null or op == null:
		return
	var pts: Array = []
	for road in (reg.m.get("roads", []) as Array):
		if not String(road.get("cls", "")) in ["street", "main"]:
			continue
		var p: Array = road.pts
		for k in range(1, p.size() - 1, 3):
			var a: Vector2 = reg._loc(float(p[k][0]), float(p[k][1]))
			var b: Vector2 = reg._loc(float(p[k + 1][0]), float(p[k + 1][1]))
			if reg.cover_at(a.x, a.y) in ["urban", "paved", "town"]:
				pts.append({ "p": a, "d": (b - a).normalized() })
	if pts.is_empty():
		# a wild land: its dirt roads and trails (region_3d `_build_tracks`) instead of the airport it sets you down at
		for road in (reg.m.get("roads", []) as Array):
			var p2: Array = road.pts
			for k in range(1, p2.size() - 1, 2):
				var a2: Vector2 = reg._loc(float(p2[k][0]), float(p2[k][1]))
				var b2: Vector2 = reg._loc(float(p2[k + 1][0]), float(p2[k + 1][1]))
				pts.append({ "p": a2, "d": (b2 - a2).normalized() })
	if pts.is_empty():
		return
	var sp: Dictionary = pts[(pick * maxi(1, int(pts.size() / 7.0))) % pts.size()]
	op.position = Vector3(sp.p.x, reg.ground(sp.p.x, sp.p.y) + 0.1, sp.p.y)
	op.heading = atan2(sp.d.x, sp.d.y)
	op.cam_yaw = op.heading + PI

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
	# only the viewports drawn on screen (a SubViewport in a visible SubViewportContainer), not the ones inside a world
	# (mirrors, minimaps)
	for vp in get_tree().root.find_children("*", "SubViewport", true, false):
		var svc: Node = vp.get_parent()
		if not (svc is SubViewportContainer) or not (svc as Control).is_visible_in_tree():
			continue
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
	# down the middle of the avenue, between the two lanes of traffic, the long way: held on that line while filming
	var car: RefCounted = st.driving_car
	if car:
		var half := float(st.LENGTH) * 0.5
		_drive_dir = -1.0 if car.node.position.z > 0.0 else 1.0
		car.node.position = Vector3(0.0, car.node.position.y, clampf(car.node.position.z, -half * 0.8, half * 0.8))
		car.node.rotation = Vector3(0.0, 0.0 if _drive_dir < 0.0 else PI, 0.0)
		car.speed = 18.0

var _drive_dir := 0.0
func _hold_line(st: Node) -> void:
	var car: RefCounted = st.get("driving_car") if st else null
	if car == null or _drive_dir == 0.0:
		return
	car.node.rotation.y = 0.0 if _drive_dir < 0.0 else PI
	car.node.position.x = lerpf(car.node.position.x, 0.0, 0.2)

## the troopers come for you: a squad straight down the camera's line, 14–24 m out; the filming fires on them, throws
## a grenade at 1 s and lands the super at 2.3 s (`_fight_beat`)
func _fight(st: Node) -> void:
	var en: Node = st.enemies
	var op: Vector3 = st.operator.position
	var cam := _game_cam()
	var fwd := -cam.global_transform.basis.z if cam else Vector3.FORWARD
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	for i in 5:
		var at := op + fwd * (14.0 + i * 2.5) + right * (float(i % 3) - 1.0) * 2.5
		if en.has_method("spawn"):
			en.spawn("soldier", at, [at, op], 2)

## ACT=squad / boss: a fire team — you and two allies (a Nexus Heavy in a Goliath frame, a Nexus Executor in a Nyx frame,
## enemies.gd bots on your team) — against a Raider squad 14–22 m ahead (squad), or round the boss (boss). While filming
## you fire in bursts and each operator uses an ability in their element (`_team_beat`): the Heavy a Solar blast, the
## Executor a Void blast (a bolt flies, the burst lands and hurts what's in it), you your grenade then your super.
var _allies: Array = []
var _foes: Array = []
func _squad(st: Node, boss: bool) -> void:
	var en: Node = st.get("enemies")
	if en == null:
		return
	var op: Vector3 = (st.operator as Node3D).global_position
	var cam := _game_cam()
	var fwd := -cam.global_transform.basis.z if cam else Vector3.FORWARD
	if boss and st.get("boss"):
		fwd = ((st.boss as Node3D).global_position - op)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	for k in 2:
		var at := op + right * (2.4 if k == 0 else -2.4) - fwd * 0.6
		var a: Variant = en.spawn("elite" if k == 0 else "executor", at, [], int(en.operator_team))
		if a:
			a.set_meta("squad", true)
			a.state = 2      # enemies.gd State.ENGAGE
			_allies.append(a)
	if boss:
		return
	var types := ["raider", "raider", "brute", "raider", "captain", "raider", "raider"]
	for i in types.size():
		var at2 := op + fwd * (9.0 + (i % 3) * 2.5) + right * (float(i % 4) - 1.5) * 2.6
		var f: Variant = en.spawn(String(types[i]), at2, [at2, op], 0)
		if f:
			_foes.append(f)

func _foe_centre(st: Node) -> Vector3:
	if st.get("boss") and _env("ACT", "") == "boss":
		return (st.boss as Node3D).global_position
	var c := Vector3.ZERO
	var n := 0
	for f in _foes:
		if f.target.alive():
			c += (f.mover as Node3D).global_position
			n += 1
	return c / n if n > 0 else (st.operator as Node3D).global_position + Vector3(0, 0, -16)

func _ally_cast(st: Node, k: int, col: Color) -> void:
	var fx := load("res://scripts/vfx/ability_fx.gd")
	var at := _foe_centre(st) + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
	var from: Vector3 = (st.operator as Node3D).global_position + Vector3(0, 1.4, 0)
	if k < _allies.size() and is_instance_valid(_allies[k].mover):
		from = (_allies[k].mover as Node3D).global_position + Vector3(0, 1.4, 0)
	var parent := (st.operator as Node3D).get_parent() as Node3D
	fx.bolt(parent, from, at + Vector3(0, 1.0, 0), col)
	fx.blast(parent, at + Vector3(0, 0.95, 0), 4.5, col, Color(1, 1, 1), null, Callable())
	var en: Node = st.get("enemies")
	if en:
		for f in _foes:
			if f.target.alive() and (f.mover as Node3D).global_position.distance_to(at) < 4.5:
				en._damage_foe(f, 160.0)

func _team_beat(st: Node, i: int) -> void:
	var act := _env("ACT", "")
	if st == null or not act in ["squad", "boss", "pvp"]:
		return
	st.controls.scripted = true
	st.controls.fire = i % 36 < 24
	if act == "pvp":
		# a Killbox firefight: you fire in bursts at the other team, throw your grenade, then your super
		var gp0: Variant = st.get("gunplay")
		var ab0: Variant = gp0.close.abilities if gp0 and gp0.get("close") and gp0.close.get("abilities") else null
		if ab0 and i == 40:
			ab0.cast(0)
		if ab0 and i == 85:
			ab0.energy = 999.0
			ab0.cast(2)
		return
	if i == 18:
		_ally_cast(st, 0, Color(1.0, 0.56, 0.16))      # the Heavy (Goliath): Solar
	if i == 50:
		_ally_cast(st, 1, Color(0.72, 0.42, 1.0))      # the Executor (Nyx): Void
	var gp: Variant = st.get("gunplay")
	var ab: Variant = gp.close.abilities if gp and gp.get("close") and gp.close.get("abilities") else null
	if i == 78:
		if ab:
			ab.cast(0)
		else:
			_ally_cast(st, 2, Color(0.42, 0.88, 1.0))
	if i == 104:
		if ab:
			ab.energy = 999.0
			ab.cast(2)
		_ally_cast(st, 2, Color(0.42, 0.88, 1.0))     # and your Arc on them

## ACT=abilities: the four elements going off one after another down the road ahead of the camera (vfx/ability_fx.gd
## `blast`, as a super lands): solar at 0.2 s, void 1.2, arc 2.2, frost 3.2, left, right, left, right of the lane
const ELEMENT_COLS := [Color(1.0, 0.56, 0.16), Color(0.72, 0.42, 1.0), Color(0.42, 0.88, 1.0), Color(0.45, 0.58, 1.0)]
func _ability_beat(i: int) -> void:
	if _env("ACT", "") != "abilities" or _cam == null:
		return
	for k in 4:
		if i == 6 + k * 30:
			var fwd := -_anchor.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			var right := fwd.cross(Vector3.UP)
			var at: Vector3 = _anchor.origin + fwd * (9.5 + k * 1.2) + right * (1.8 if k % 2 == 1 else -1.8)
			at.y = 0.95
			var parent: Node3D = _cam.get_parent() as Node3D
			load("res://scripts/vfx/ability_fx.gd").blast(parent, at, 5.5, ELEMENT_COLS[k], Color(1, 1, 1), null, Callable())

func _fight_beat(st: Node, i: int) -> void:
	if st == null or _env("ACT", "") != "fight" or st.get("controls") == null:
		return
	st.controls.scripted = true
	st.controls.fire = i % 40 < 28             # bursts
	var gp: Variant = st.get("gunplay")
	var ab: Variant = gp.close.abilities if gp and gp.get("close") and gp.close.get("abilities") else null
	if ab == null:
		return
	if i == 30:
		ab.cast(0)
	if i == 69:
		ab.energy = 999.0
		ab.cast(2)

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
	var car: RefCounted = st.get("driving_car") if st else null
	if (mode == "boss" and st and st.get("boss")) or (mode == "around" and st and st.get("operator")):
		# round the boss, or round where you stand (a land's named place): FROM's distance and height, DEG of arc
		var bp: Vector3 = (st.boss as Node3D).global_position if mode == "boss" else (st.operator as Node3D).global_position
		var from := _vec("FROM", "0,5,13")
		var ang := atan2(_anchor.origin.x - bp.x, _anchor.origin.z - bp.z) + deg_to_rad(float(_env("DEG", "50"))) * (e - 0.5)
		var r := Vector2(from.x, from.z).length()
		_cam.current = true
		_cam.global_position = bp + Vector3(sin(ang) * r, from.y, cos(ang) * r)
		_cam.look_at(bp + Vector3(0, 2.0, 0), Vector3.UP)
		return
	if mode == "follow" and car:
		# beside the car you drive, in its frame (x right, y up, z back), sliding FROM → TO
		var ct: Transform3D = (car.node as Node3D).global_transform
		_cam.current = true
		_cam.global_position = ct * _vec("FROM", "-3,1,2").lerp(_vec("TO", "-3,1,-2"), e)
		_cam.look_at(ct * _vec("LOOK", "0,0.8,-6"), Vector3.UP)
		return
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
