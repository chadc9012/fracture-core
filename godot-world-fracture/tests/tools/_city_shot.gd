extends Node
## Look-dev for the cities (owner, Dec 4–5: "compare my game cities to other big games and fix the difference my
## buildings and streets"; Neon City as South Beach, Nexus as GTA V's California, a day-night cycle): a land on foot on
## one of its city streets, looking down the street. Not a test.
##   OUT=city.png REGION=nexus [PICK=0] [CITY_HOUR=15] [AIR=<m>] [FRAMES=8] xvfb-run godot --rendering-driver opengl3 \
##     --resolution 1170x540 --path godot-world-fracture res://tests/tools/_city_shot.tscn
## PICK chooses among the street points (spread over the city); AIR lifts a camera that high behind the operator.
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "nexus"
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var reg: Node = v.region
	# street points: along the map's city streets, with the way along the street
	var pts: Array = []
	for road in (reg.m.get("roads", []) as Array):
		if not String(road.get("cls", "")) in ["street", "main", "avenue", "boulevard"]:
			continue
		var p: Array = road.pts
		for k in range(1, p.size() - 1, 3):
			var a: Vector2 = reg._loc(float(p[k][0]), float(p[k][1]))
			var b: Vector2 = reg._loc(float(p[k + 1][0]), float(p[k + 1][1]))
			if absf(a.x) > reg.span() * 0.48 or absf(a.y) > reg.span() * 0.48:
				continue
			if reg.cover_at(a.x, a.y) in ["urban", "paved", "town"]:
				pts.append({ "p": a, "d": (b - a).normalized() })
	print("street points: ", pts.size(), " phase ", reg.city_phase())
	if pts.is_empty():
		get_tree().quit(1)
		return
	var pick := int(OS.get_environment("PICK")) if OS.get_environment("PICK") != "" else 0
	var s: Dictionary = pts[(pick * maxi(1, pts.size() / 7)) % pts.size()]
	var op: Node3D = v.operator
	op.position = Vector3(s.p.x, reg.ground(s.p.x, s.p.y) + 0.1, s.p.y)
	op.heading = atan2(s.d.x, s.d.y)
	op.cam_yaw = op.heading + PI
	print("at ", op.position)
	var n := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 8
	for i in n:
		await get_tree().process_frame
	if OS.get_environment("AIR") != "":
		var h := float(OS.get_environment("AIR"))
		var cam: Camera3D = reg.camera()
		op.set_process(false)
		op.set_physics_process(false)
		var back: Vector2 = s.p - (s.d as Vector2) * h * 1.5
		for i in 4:
			cam.global_position = Vector3(back.x, reg.ground(back.x, back.y) + h, back.y)
			cam.look_at(Vector3(s.p.x, reg.ground(s.p.x, s.p.y), s.p.y) + Vector3(s.d.x, 0, s.d.y) * h)
			await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("wrote ", OS.get_environment("OUT"))
	get_tree().quit(0)
