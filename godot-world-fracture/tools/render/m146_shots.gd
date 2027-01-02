extends "res://tests/mission/m146_play_test.gd"
## Rendered pictures of Mission 146 in the game (not a test): the story opens at A146A, the Memory Vault is built, and
## the operator is stood at the shots' spots with the chase camera turned to each subject; each frame is saved to
## user://m146_shots/. Run with a window (Xvfb + llvmpipe is enough):
##   xvfb-run -s "-screen 0 1600x900x24" godot --path godot-world-fracture --rendering-driver opengl3 --fixed-fps 60 res://tools/render/m146_shots.tscn

const OUT := "user://m146_shots/"

func _ready() -> void:
	# without a GPU only the frames that are saved get drawn (run with --fixed-fps 60 so the undrawn frames still step the
	# game at 1/60 s; remove this if the vault ever gets GPU particles)
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for p in SAVES:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	await _open()
	sl = d.slice
	d.enemies.safe = true
	await _shots()
	for p in SAVES:
		if _kept[p] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_string(String(_kept[p]))
	get_tree().quit(0)

## stand at local (x, z) of the vault, look at local (lx, ly, lz), let it settle, save `name`
func _shot(name: String, x: float, z: float, lx: float, ly: float, lz: float, settle := 40) -> void:
	d.operator.position = sl.vault.P(x, 0, z)
	d.operator.velocity = Vector3.ZERO
	var look: Vector3 = sl.vault.P(lx, ly, lz)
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
	await _shot("01_outer_chamber_door", 0, -4, 0, 5, -30)
	await _shot("02_outer_channels", 6, -12, -14, 6, -16)
	# into the archive: the conduits and the crystals
	await _shot("03_archive_conduit", -10, -36, -22, 4, -42)
	sl.rules.conduit = 1
	sl.vault.set_pillar(sl.vault.conduit_nodes[1], "active")
	await _shot("04_archive_crystals", 0, -34, 0, 10, -70)
	await _shot("05_memory_platform", 8, -50, 0, 2, -58)
	await _shot("05b_waterfall", -14, -74, -24, 6, -90)
	await _shot("06_chamber_a", -30, -50, -42, 3, -50)
	await _shot("07_voss_terminal", 36, -72, 44, 1.5, -72)
	for i in 3:
		sl.vault.set_pillar(sl.vault.anchor_nodes[i], ["done", "active", "lost"][i])
	await _shot("08_anchors", 0, -62, -22, 2, -74)
	# the arena and the Memory Eater
	sl.vault.open_gate()
	for c in d.chapters:
		if String(c.id) == "A146G":
			d.progress.current = "A146G"
			d._begin("A146G")
			break
	await _frames(10)
	await _skip()
	await _shot("09_memory_eater_phase1", 0, -104, 0, 4, -128, 60)
	d.boss.position = sl.vault.P(0, 0, -118)
	await _shot("09b_memory_eater_close", 3, -106, 0, 4, -118, 20)
	sl.rules.phase = 1
	sl._clear_dupes()
	for k in sl.vault.markers.size():
		sl.vault.set_marker(k, true, bool(sl.rules.markers[k].original), k % 4 == 0)
	await _shot("10_false_history_markers", -14, -112, -17, 1, -130, 60)
	sl.rules.phase = 2
	sl.rules.originals_on = 6
	sl._make_relay_targets()
	sl.rules.distortions = [6.0, 13.0]
	await _shot("11_original_breach", 10, -108, 0, 3, -128, 30)
