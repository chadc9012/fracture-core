extends Node
## Pulse Arena's Meshy people (scripts/city/sports_district.gd, Dec 1): the rigged home and away players are on the courts
## (most running loops, the clips playing), the bowl's front rows seat the three Meshy fans, and the runners move.
## Run: godot --headless --path . res://tests/city/sports_meshy_play.tscn

const Sports := preload("res://scripts/city/sports_district.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

func _ready() -> void:
	for p: String in [Sports.MESHY_HOME, Sports.MESHY_AWAY] + Sports.MESHY_FANS:
		check("%s is in" % p.get_file(), ResourceLoader.exists(p))
	var s: Control = Sports.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	check("players run loops on the arena and both street courts (%d runners)" % s._ballers.size(), s._ballers.size() >= 15)
	var playing := 0
	var home := 0
	var away := 0
	for n in s.world.get_children():
		if n is Node3D and String(n.scene_file_path) in [Sports.MESHY_HOME, Sports.MESHY_AWAY]:
			if n.scene_file_path == Sports.MESHY_HOME:
				home += 1
			else:
				away += 1
			var aps: Array = n.find_children("*", "AnimationPlayer", true, false)
			if not aps.is_empty() and (aps[0] as AnimationPlayer).is_playing():
				playing += 1
	check("both kits on court (%d home, %d away), every one animating (%d)" % [home, away, playing], home >= 10 and away >= 10 and playing == home + away)
	var meshy_fans := 0
	for b: Array in s._fan_blocks:
		var mm: MultiMesh = (b[0] as MultiMeshInstance3D).multimesh
		if mm.mesh and mm.mesh.resource_path.begins_with("res://models/characters/arena-fan") or (mm.mesh and not mm.use_colors):
			meshy_fans += mm.instance_count
	check("the front rows seat Meshy fans (%d)" % meshy_fans, meshy_fans >= 300)
	var b0: Array = s._ballers[0]
	var p0: Vector3 = (b0[0] as Node3D).position
	for i in 20:
		s._process(0.05)
	check("a runner moves round its loop (%.1f m)" % (b0[0] as Node3D).position.distance_to(p0), (b0[0] as Node3D).position.distance_to(p0) > 0.5)
	print("sports meshy: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
