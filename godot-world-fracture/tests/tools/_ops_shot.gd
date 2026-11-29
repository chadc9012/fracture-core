extends Node
## Look-dev for the mission layer (ops_layer.gd): the contract card over fd-02, then the Warden warded with its plates.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path godot-world-fracture res://tests/tools/_ops_shot.tscn
##   OUT=<dir> (default /tmp)
const Descent := preload("res://scripts/mission/descent.gd")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/" + name)

func _ready() -> void:
	for f in ["user://quests.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var d: Control = Descent.new()
	d.online = false
	add_child(d)
	for i in 20:
		await get_tree().process_frame
	for i in 600:
		if not d._scene_on():
			break
		d.cutscene._end()
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	await _shot("ops_card.png")
	d.ops.choose("netrun")
	d._summon_warden()
	d.operator.position = d.ops._gnd(d.boss.position + Vector3(0, 0, 18))
	d.operator.cam_yaw = 0.0
	d.ops.spawn_champion("overload")
	for i in 60:
		await get_tree().process_frame
	await _shot("ops_ward.png")
	var lines: Array = d.ops.finish(150)
	for i in 10:
		await get_tree().process_frame
	await _shot("ops_report.png")
	get_tree().quit()
