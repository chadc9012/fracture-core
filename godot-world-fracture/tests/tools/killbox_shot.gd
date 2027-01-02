extends SceneTree
## Look-dev for the Killbox arenas without the rest of the game: one arena, the operator running and firing, a frame
## saved. Usage: godot --path . --script res://tests/tools/killbox_shot.gd -- out.png <arena-id> [mode] [x,y,z] [yaw]
##        ... -- out.png <arena-id> tile     the picker tile: no HUD, no operator, an establishing view from above the
##                                           south edge (textures/ui/modes/pvp-<arena-id>.jpg is made from it)
const ArenaView := preload("res://scripts/killbox/arena_view.gd")
var _n := 0
var _view: Control
var _out := ""
var _tile := false

func _process(_d: float) -> bool:
	_n += 1
	if _n == 1:
		var a := OS.get_cmdline_user_args()
		_out = a[0]
		_view = ArenaView.new()
		_view.arena_id = a[1]
		_tile = a.size() > 2 and a[2] == "tile"
		if a.size() > 2 and a[2] != "-" and not _tile:
			_view.mode_id = a[2]
		root.add_child(_view)
		_view.controls.scripted = true
		if a.size() > 3:
			var p := a[3].split(",")
			_view.operator.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		if a.size() > 4:
			_view.operator.heading = deg_to_rad(float(a[4]))
			_view.operator.cam_yaw = deg_to_rad(float(a[4])) + PI
	# VOXSHOT=1: the voxel cover under fire (killbox/voxel_cover.gd): a rocket through the first wall, a burst into the
	# first rock, then a camera 7 m off the wall's face (the HUD stays out: the world's own viewport is saved)
	if OS.get_environment("VOXSHOT") != "" and _n == 12 and _view.vox:
		var wall: Dictionary = {}
		var rock: Dictionary = {}
		for p in _view.vox.pieces:
			if p.kind in ["wall", "barrier", "planter"] and wall.is_empty():
				wall = p
			if p.kind == "rock" and rock.is_empty():
				rock = p
		var wb: AABB = wall.box
		var thin_x := wb.size.x < wb.size.z
		var across := Vector3(1, 0, 0) if thin_x else Vector3(0, 0, 1)
		var face := wb.get_center() - across * (wb.size.x if thin_x else wb.size.z) * 0.5 + Vector3(0, -wb.size.y * 0.15, 0)
		_view.vox.blast(face + (Vector3(0, 0, 1) if thin_x else Vector3(1, 0, 0)) * 1.4, 6.0)
		for i in 24:
			_view.vox.chip(face + (Vector3(0, 0, 1) if thin_x else Vector3(1, 0, 0)) * (-1.6 + (i % 6) * 0.12) + Vector3(0, 0.5 + (i / 6) * 0.12, 0), -across)
		if not rock.is_empty():
			var rb: AABB = rock.box
			for i in 30:
				_view.vox.chip(rb.get_center() + Vector3(0, rb.size.y * 0.15, -rb.size.z * 0.45) + Vector3((i % 5) * 0.1 - 0.2, (i / 5) * 0.05, 0), Vector3(0, 0, -1))
		_view.operator.visible = false
		var cam := Camera3D.new()
		cam.fov = 60.0
		_view.world.add_child(cam)
		cam.position = face - across * 7.0 + Vector3(0, 1.2, 0) + (Vector3(0, 0, 1) if thin_x else Vector3(1, 0, 0)) * 2.0
		cam.look_at(face + Vector3(0, 0.3, 0))
		cam.current = true
		_tile = true
	if _tile and OS.get_environment("VOXSHOT") == "" and (_n == int(OS.get_environment("WF_SHOT_FRAMES")) - 10 or (_n == 40 and OS.get_environment("WF_SHOT_FRAMES") == "")):
		var b: Rect2 = _view.arena.bounds()
		var top := 0.0
		for r in _view.arena.def.roofs:
			top = maxf(top, float(r.top))
		_view.operator.visible = false
		var cam := Camera3D.new()
		cam.fov = 58.0
		cam.far = 2500.0
		_view.world.add_child(cam)
		var c := Vector3(b.get_center().x, top - 1.0, b.get_center().y)
		# a map on the ground has works or a colonnade round it: look in from above them, from just inside the wall
		var ground: bool = _view.arena.def.look in ["foundry", "sanctum"]
		cam.position = c + (Vector3(b.size.x * 0.3, 21.0, b.size.y * 0.5 + 2.0) if ground else Vector3(b.size.x * 0.28, 15.0, b.size.y * 0.5 + 16.0))
		cam.look_at(c + Vector3(-b.size.x * 0.05, 5.0 if ground else 9.0, -b.size.y * 0.3))
		cam.current = true
	if _n == int(OS.get_environment("WF_SHOT_FRAMES")) or (_n == 50 and OS.get_environment("WF_SHOT_FRAMES") == ""):
		var img: Image = _view.world.get_viewport().get_texture().get_image() if _tile else root.get_viewport().get_texture().get_image()
		img.save_png(_out)
		quit()
	return false
