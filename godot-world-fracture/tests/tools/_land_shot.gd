extends Node
## Look-dev for a land on foot (realism pass, Dec 6): ArrivalView on REGION, the operator at the land's stand point, a
## camera EYE metres up looking along YAW degrees (0 = -z) PITCH degrees up. NOHDRI=1 for the painted sky alone; FOCUS=mouth|gate frames the cave mouth or the dungeon gateway. Not a test.
##   OUT=a.png REGION=solara YAW=30 PITCH=8 xvfb-run godot --path . res://tests/tools/_land_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION")
	add_child(v)
	for i in 30:
		await get_tree().process_frame
	var op: Node3D = v.operator
	var yaw := deg_to_rad(float(OS.get_environment("YAW")))
	var pitch := deg_to_rad(float(OS.get_environment("PITCH")))
	var eye := op.position + Vector3(0, float(OS.get_environment("EYE")) if OS.get_environment("EYE") != "" else 6.0, 0)
	var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	v.look_from(eye, eye + dir * 50.0)
	# FOCUS=mouth / gate: frame the land's cave mouth or dungeon gateway from 16 m out in front of it, a little up
	var focus := OS.get_environment("FOCUS")
	var site: Dictionary = v.mouth if focus == "mouth" else v.gate if focus == "gate" else {}
	if not site.is_empty():
		var n: Node3D = site.node
		var fwd := (n.transform.basis * Vector3(0, 0, 1)).normalized()
		var at: Vector3 = n.position + Vector3(0, 3.0, 0)
		v.look_from(at + fwd * 16.0 + Vector3(0, 3.5, 0) + n.transform.basis.x * 4.0, at)
	# WORKS=n: frame the land's n-th working yard (working_machines.gd) from 30 m off, up a little
	if OS.get_environment("WORKS") != "" and v.region.works.size() > 0:
		var wk: Node3D = v.region.works[int(OS.get_environment("WORKS")) % v.region.works.size()]
		var tgt := wk.global_position + Vector3(0, 4, 0)
		v.look_from(tgt + wk.global_transform.basis * Vector3(10, 6, 26), tgt)
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
