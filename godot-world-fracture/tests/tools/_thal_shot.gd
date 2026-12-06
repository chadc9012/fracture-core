extends Node
## Look-dev for Thalassia's dome city (retro-future pass, owner's list Dec 5): the land on foot, then a camera placed
## relative to the dome's centre. Not a test.
##   OUT=a.png CAM=x,y,z TO=x,y,z (metres from the dome centre on its deck) xvfb-run godot --path . res://tests/tools/_thal_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "thalassia"
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var reg: Node = v.region
	var dome := Vector2.ZERO
	var dome_r := 0.0
	for r in reg.m.get("rings", []):
		if r[3] == "dome" and float(r[2]) > dome_r:
			dome = Vector2(float(r[0]), float(r[1])) - reg.origin()
			dome_r = float(r[2])
	var deck: float = reg.ground(dome.x, dome.y)
	print("dome ", dome, " r ", dome_r, " deck ", deck)
	var c := OS.get_environment("CAM").split_floats(",")
	var t := OS.get_environment("TO").split_floats(",")
	var base := Vector3(dome.x, deck, dome.y)
	v.operator.position = base + Vector3(t[0], 0, t[2])
	for i in int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 60:
		await get_tree().process_frame
	v.look_from(base + Vector3(c[0], c[1], c[2]), base + Vector3(t[0], t[1], t[2]))
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
