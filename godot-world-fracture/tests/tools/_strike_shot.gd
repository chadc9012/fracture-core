extends Node
## Look-dev for a Vanguard strike (strike.gd): the opening, then at the boss (warded, its bar). OUT=<dir>, STRIKE=<id>
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
func _shot(name: String, n := 20) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/" + name)

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	var sid := OS.get_environment("STRIKE") if OS.get_environment("STRIKE") != "" else "spire-hive"
	v.strike_id = sid
	v.region_id = String(load("res://scripts/mission/strike.gd").STRIKES[sid].land)
	add_child(v)
	await _shot("strike_open.png", 30)
	var s: Node = v.strike
	s.step_i = 2
	s.started = false
	s._mark()
	v.operator.position = s.points[2] + Vector3(0, 0, 22)
	v.operator.cam_yaw = 0.0
	await _shot("strike_boss.png", 40)
	get_tree().quit()
