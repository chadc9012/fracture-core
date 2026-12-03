extends Node
## look-dev: an in-game frame of a course fight — the Arcology's course from the start, the first squad on its landing
## across the gap. OUT=<png> [CRIMSON=1: as a crimson rift]
const View := preload("res://scripts/dungeon/dungeon_view.gd")

func _ready() -> void:
	var d: Dictionary = View.dungeon("arcology_vaults")
	var v = View.new()
	v.dungeon_id = "arcology_vaults"
	for i in d.stages.size():
		if String(d.stages[i].kind) == "traverse":
			v.stage = i
	v.autopilot = true
	v.force_crimson = 1 if OS.get_environment("CRIMSON") != "" else 0
	add_child(v)
	await get_tree().process_frame
	var l: Dictionary = v.set_d.landings[1]
	var c := Vector3((l.rect as Rect2).get_center().x, float(l.y), (l.rect as Rect2).get_center().y)
	for k in 90:
		var dv: Vector3 = c - v.operator.position
		v.operator.cam_yaw = atan2(-dv.x, -dv.z)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("saved ", OS.get_environment("OUT"))
	get_tree().quit()
