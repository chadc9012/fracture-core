extends SceneTree
## Effekseer over the element bursts (vfx/efk_fx.gd): solar, arc and void bursts carry their effect on a computer, frost
## stays built-in, each effect frees itself, EFK=0 and a parent outside the tree give none.
const EfkFx := preload("res://scripts/vfx/efk_fx.gd")
const AbilityFx := preload("res://scripts/vfx/ability_fx.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	if not c:
		failed += 1
	print(("ok   " if c else "FAIL ") + what)

func _init() -> void:
	ok(EfkFx.available(), "Effekseer on this computer")
	for el in EfkFx.PICK:
		for i in 2:
			ok(EfkFx.effect(String(EfkFx.PICK[el][i])) != null, "%s's %s effect is in the build" % [el, "big" if i == 0 else "small"])
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame
	var big: Node3D = EfkFx.burst(stage, Vector3(0, 0, 0), 6.0, "solar", true)
	var small: Node3D = EfkFx.burst(stage, Vector3(5, 0, 0), 3.0, "void", false)
	ok(big != null and big.get_class() == "EffekseerEmitter3D" and bool(big.call("is_playing")), "a solar super plays its Effekseer eruption")
	ok(small != null and small.scale.x < big.scale.x, "a void grenade's is smaller (%.2f vs %.2f)" % [small.scale.x if small else 0.0, big.scale.x if big else 0.0])
	ok(Color(small.get("color")).b > Color(small.get("color")).g, "... tinted void violet")
	var arc: Node3D = EfkFx.burst(stage, Vector3(-5, 0, 0), 6.0, "arc", true)
	ok(arc != null and bool(arc.call("is_playing")), "an arc super brings its lightning bolt down")
	ok(EfkFx.burst(stage, Vector3.ZERO, 3.0, "arc", false) != null, "an arc grenade its crackling sphere")
	ok(EfkFx.burst(stage, Vector3.ZERO, 6.0, "frost", true) == null, "frost keeps the built-in burst alone")
	ok(EfkFx.burst(Node3D.new(), Vector3.ZERO, 6.0, "solar", true) == null, "no effect on a parent outside the tree")
	# through the abilities' own burst call
	var before := stage.get_child_count()
	AbilityFx.burst(stage, Vector3(0, 0, 8), 3.0, AbilityFx.ELEMENTS.solar.col)
	var found := false
	for c in stage.get_children():
		if c.get_class() == "EffekseerEmitter3D" and c != big and c != small:
			found = true
	ok(found and stage.get_child_count() > before, "AbilityFx.burst lays the Effekseer effect in with the built-in one")
	# they go when done (Effekseer steps its effects as the frame is drawn: with no renderer (--headless) they hold, so this
	# check runs only with a screen — xvfb-run ... --fixed-fps 30: 152 frames)
	if DisplayServer.get_name() == "headless":
		print("skip the effect frees itself (no renderer)")
		OS.set_environment("EFK", "0")
		ok(EfkFx.burst(stage, Vector3.ZERO, 6.0, "solar", true) == null, "EFK=0: none")
		print("efk_fx: %d failed" % failed)
		quit(1 if failed else 0)
		return
	var t := 0
	while is_instance_valid(big) and t < 900:
		await process_frame
		t += 1
	ok(not is_instance_valid(big), "the effect frees itself when it is done (%d frames)" % t)
	OS.set_environment("EFK", "0")
	ok(EfkFx.burst(stage, Vector3.ZERO, 6.0, "solar", true) == null, "EFK=0: none")
	print("efk_fx: %d failed" % failed)
	quit(1 if failed else 0)
