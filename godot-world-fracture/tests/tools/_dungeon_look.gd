extends Node3D
## look-dev: a dungeon set from a fixed camera, saved as OUT (png). SET=burial_gates, THEME=neon (a land), CAM=x,y,z, AT=x,y,z
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")

func _ready() -> void:
	var set := OS.get_environment("SET") if OS.has_environment("SET") else "burial_gates"
	var d: Dictionary = Sets.build(set, self)
	if OS.has_environment("THEME"):
		Sets.retheme(d, OS.get_environment("THEME"))
	Sets.environment(self, d.env)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 300.0
	add_child(cam)
	var cp := _v(OS.get_environment("CAM"), Vector3(-2.5, 1.7, 4.0))
	var at := _v(OS.get_environment("AT"), Vector3(1.0, 5.0, -50.0))
	cam.look_at_from_position(cp, at)
	cam.current = true
	_shot()

func _v(s: String, d: Vector3) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else d

func _shot() -> void:
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/dungeon.png"
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
