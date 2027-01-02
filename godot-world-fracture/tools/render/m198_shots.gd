extends "res://tests/mission/m198_site_test.gd"
## Rendered pictures of Mission 198's place in the game (not a test): the story opens at A198A, the External Authority
## Station is built, and the operator is stood at the shots' spots with the chase camera turned to each subject; each
## frame is saved to user://m198_shots/. Run with a window (Xvfb + llvmpipe is enough):
##   xvfb-run -s "-screen 0 1600x900x24" godot --path godot-world-fracture --rendering-driver opengl3 --fixed-fps 60 res://tools/render/m198_shots.tscn

const OUT := "user://m198_shots/"

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for p in SAVES:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	await _open()
	st = d.sites.site
	d.enemies.safe = true
	await _shots()
	for p in SAVES:
		if _kept[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(String(_kept[p]))
	get_tree().quit(0)

func _shot(name: String, x: float, z: float, lx: float, ly: float, lz: float, settle := 40) -> void:
	d.operator.position = st.P(x, 0, z)
	d.operator.velocity = Vector3.ZERO
	var look: Vector3 = st.P(lx, ly, lz)
	for i in settle:
		if d.cutscene and d.cutscene.playing:
			d.cutscene._end()
		_aim(look)
		d.controls.move = Vector2.ZERO
		RenderingServer.render_loop_enabled = i >= settle - 5
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	RenderingServer.render_loop_enabled = false
	print("shot ", name)

func _shots() -> void:
	await _skip()
	# the first platform: the ship, the bridge, the tower and its rings
	await _shot("01_docking_platform", 6, 110, 0, 30, 0, 60)
	await _shot("02_tower_and_rings", 0, 66, 0, 55, 0)
	await _shot("03_deck_rim", 30, 40, 55, 6, 30)
	var a3: float = st._ang(3)
	await _shot("04_authorization_terminal", cos(a3) * 92.0, sin(a3) * 92.0, cos(a3) * 113.0, 2.0, sin(a3) * 113.0)
	await _shot("05_fractured_field", cos(a3) * 110.0, sin(a3) * 110.0, cos(a3) * 400.0, -60.0, sin(a3) * 400.0)
	await _shot("06_seventh_beyond", cos(a3) * 60.0, sin(a3) * 60.0, cos(a3) * 520.0, 60.0, sin(a3) * 520.0)
	st.open_door()
	await _shot("07_tower_door_open", 4, 44, 0, 6, 28)
	await _shot("08_authority_chamber", 0, 24, 0, 5, 0)
	st.light_seventh()
	await _shot("09_seventh_lit", 6, 10, 0, 6, 0)
