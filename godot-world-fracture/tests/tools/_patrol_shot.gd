extends Node
## Look-dev for a patrol zone (patrol.gd): the land's banner, then a FRACTURE BREACH running. OUT=<dir>
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
func _shot(name: String, n := 20) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/" + name)

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("LAND") if OS.get_environment("LAND") != "" else "veridan"
	v.patrol_mode = true
	add_child(v)
	await _shot("patrol_land.png", 40)
	var p: Node = v.patrol
	p.announce("breach")
	v.operator.position = p.at + Vector3(0, 0, 10)
	v.operator.cam_yaw = 0.0
	p.t = 0.0
	await _shot("patrol_event.png", 60)
	get_tree().quit()
