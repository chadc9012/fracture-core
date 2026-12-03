extends SceneTree
## Look check (owner Nov 28: more weapons): the operator on the Nexus street holding each Meshy weapon model added that
## day, from a fixed camera at his right shoulder. Needs a display (xvfb) and gl_compatibility.
##   SHOT=<dir> godot --rendering-method gl_compatibility --script res://tests/tools/_held_models_shot.gd

const MODELS := [["SHOTGUN", "shotgun-combat.glb"], ["SMG", "smg-plasma.glb"], ["SNIPER", "relic-rifle.glb"], ["AUTO", "bullpup.glb"], ["SNIPER", "sniper-am.glb"], ["SIDEARM", "revolver.glb"], ["LMG", "lmg.glb"], ["FUSION", "fusion-rifle.glb"], ["melee", "katana.glb"]]

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	load("res://scripts/city/street_slice.gd").force_armed = true
	_run.call_deferred()

func _run() -> void:
	var out := OS.get_environment("SHOT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	if main.has_method("_close_title"):
		main._close_title()
	if main.creator:
		main._close_creator()
	main._open_street(true, "nexus", true)
	await frames(30)
	var st = main.street
	st.controls.scripted = true
	var gp = st.gunplay
	var only := OS.get_environment("ONLY")
	for pair in MODELS:
		if only != "" and not String(pair[1]).begins_with(only):
			continue
		gp.set_loadout([{ "frame": pair[0], "name": "Test", "mult": 1.0, "model": pair[1] }])
		await frames(20)
		var op: Node3D = st.operator
		var b := op.global_transform.basis
		var eye := op.global_position + b.x * 1.1 + Vector3.UP * 1.5 - b.z * 1.4
		st.look_from(eye, op.global_position + Vector3.UP * 1.2 - b.z * 0.3)
		await frames(15)
		var m: Node3D = gp._models.get(pair[1])
		print(pair[1], " mounted ", m != null, " visible ", m != null and m.is_visible_in_tree())
		if out != "":
			root.get_viewport().get_texture().get_image().save_png(out + "/" + pair[1].get_basename() + ".png")
	quit(0)
