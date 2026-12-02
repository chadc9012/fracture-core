extends Node
## Look-dev for the safe zones (scripts/world/safe_zones.gd, safe_zone_markers.gd): the operator DIST metres from a
## region's first safe zone, facing it; FOUND=1 paints it found (green). Not a test; it never saves the profile.
##   OUT=sz.png REGION=veridan DIST=70 [FOUND=1] xvfb-run godot --rendering-driver opengl3 --resolution 960x540 \
##     --path godot-world-fracture res://tests/tools/_safezone_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const SafeZones := preload("res://scripts/world/safe_zones.gd")

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "veridan"
	v.border = true
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var z: Dictionary = SafeZones.zones(v.map_id)[int(OS.get_environment("ZONE")) if OS.get_environment("ZONE") != "" else 0]
	var o: Vector2 = v.region.origin()
	var c := Vector2(float(z.x) - o.x, float(z.z) - o.y)
	var from := Vector2(v.operator.position.x, v.operator.position.z)
	var d := (c - from).normalized()
	var p := c - d * float(OS.get_environment("DIST") if OS.get_environment("DIST") != "" else "70")
	v.operator.position = Vector3(p.x, v.region.ground(p.x, p.y), p.y)
	v.operator.cam_yaw = atan2(-d.x, -d.y)
	v.operator.heading = v.operator.cam_yaw + PI
	if OS.get_environment("FOUND") == "1":
		v.safe_marks.paint(String(z.id), true)
	for i in 80:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("wrote ", OS.get_environment("OUT"), " ", z.name)
	get_tree().quit(0)
