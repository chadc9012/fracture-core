extends Node
## Look-dev for the mission layer (ops_layer.gd / ops_hud.gd): the mission banner and the contract card over fd-02, a
## fight read the Destiny way (bars by rank, an elemental shield, damage numbers), the Warden warded with its boss bar
## and plates, the report.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path godot-world-fracture res://tests/tools/_ops_shot.tscn
##   OUT=<dir> (default /tmp)
const Descent := preload("res://scripts/mission/descent.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	get_viewport().get_texture().get_image().save_png((out if out != "" else "/tmp") + "/" + name)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	for f in ["user://quests.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var d: Control = Descent.new()
	d.online = false
	add_child(d)
	await _frames(20)
	for i in 600:
		if not d._scene_on():
			break
		d.cutscene._end()
		await get_tree().process_frame
	await _frames(12)
	await _shot("ops_banner.png")
	d.ops.choose("loud")
	# a fight in front of the camera: a shielded major, two hurt minors, numbers in the air
	var fwd: Vector3 = -d.region.camera().global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0, fwd.x)
	var mj: RefCounted = d.enemies.spawn("elite", d._on_ground(d.operator.position + fwd * 11.0))
	var m1: RefCounted = d.enemies.spawn("scout", d._on_ground(d.operator.position + fwd * 9.0 + side * 3.0))
	var m2: RefCounted = d.enemies.spawn("scout", d._on_ground(d.operator.position + fwd * 10.0 - side * 3.5))
	for e in [mj, m1, m2]:
		e.state = Enemies.State.PATROL
	await _frames(3)
	for k in 5:
		for e in [m1, m2, mj]:
			e.target.take(6.0 + k)
			d.gunplay.hit.emit(e.target, 6.0 + k, k == 3)
		await _frames(4)
	await _shot("ops_fight.png")
	d.ops.mechanic = "plates"
	d._summon_warden()
	d.operator.position = d.ops._gnd(d.boss.position + Vector3(0, 0, 18))
	d.operator.cam_yaw = 0.0
	await _frames(40)
	d.boss.rules.hit(900.0)
	await _frames(20)
	await _shot("ops_ward.png")
	d.ops.finish(150)
	await _frames(10)
	await _shot("ops_report.png")
	get_tree().quit()
