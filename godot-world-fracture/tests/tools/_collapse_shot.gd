extends Node
## Look-check of a building coming down on Fracture Isle (destructible.gd): a Port Veyra tower before, as the rockets
## land, mid-fall and as rubble. env SHOTS_DIR.
const IslandView := preload("res://scripts/royale/island_view.gd")
func _ready() -> void:
	var v := IslandView.new()
	add_child(v)
	v.show_region()
	var dir := OS.get_environment("SHOTS_DIR")
	var pv: Dictionary = v.gen.spot("port-veyra")
	var best: Node3D = null
	for b in v.buildings:
		if b.global_position.distance_to(Vector3(pv.p.x, b.global_position.y, pv.p.y)) < 90.0 and (best == null or int(b.floors) > int(best.floors)):
			best = b
	var c: Vector3 = best.global_position
	v.camera().position = c + Vector3(-45, 22, 55)
	v.camera().look_at(c + Vector3(0, float(best.floors) * 1.6, 0))
	for i in 6:
		await RenderingServer.frame_post_draw
	v._vp.get_texture().get_image().save_png(dir + "/c0-before.png")
	# a few rockets: holes
	for k in 4:
		v.blast(best.to_global(Vector3(randf_range(-6, 6), 1.7 + k * 3.4, float(best.d) * 0.5)), 4.0, 400.0)
	for i in 20:
		await get_tree().process_frame
	v._vp.get_texture().get_image().save_png(dir + "/c1-holes.png")
	for k in 10:
		for off in [Vector3(0, 1.7, float(best.d) * 0.5), Vector3(0, 1.7, -float(best.d) * 0.5), Vector3(float(best.w) * 0.5, 1.7, 0), Vector3(-float(best.w) * 0.5, 1.7, 0)]:
			v.blast(best.to_global(off + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))), 4.0, 400.0)
		if not best.standing():
			break
	for i in 12:
		await get_tree().process_frame
	v._vp.get_texture().get_image().save_png(dir + "/c2-falling.png")
	for i in 150:
		await get_tree().process_frame
	v._vp.get_texture().get_image().save_png(dir + "/c3-rubble.png")
	print("collapse from ", best.collapsed_from, " floors ", best.floors)
	get_tree().quit()
