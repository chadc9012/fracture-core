extends Node
## look-dev: a land's dungeon way in, seen on foot from in front of it. LAND=<map id> OUT=<png> [BACK=<metres>]
const Arrival := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	var v := Arrival.new()
	v.region_id = OS.get_environment("LAND") if OS.get_environment("LAND") != "" else "solara"
	add_child(v)
	await get_tree().process_frame
	var g: Dictionary = v.gate
	var n: Node3D = g.node
	var back := float(OS.get_environment("BACK")) if OS.get_environment("BACK") != "" else 16.0
	var stand: Vector3 = n.transform * Vector3(2.5, 0, back)
	for k in 120:
		v.operator.position = Vector3(stand.x, v.region.ground(stand.x, stand.z), stand.z)
		v.operator.velocity = Vector3.ZERO
		var dv: Vector3 = (g.at as Vector3) - v.operator.position
		v.operator.cam_yaw = atan2(-dv.x, -dv.z)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("saved ", OS.get_environment("OUT"))
	get_tree().quit()
