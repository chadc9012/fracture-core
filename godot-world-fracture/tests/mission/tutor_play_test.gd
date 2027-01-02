extends Node
## The tutorial in the main story (front/tutor.gd on mission/campaign.gd): a fresh player's first walking chapter of
## Mission 2 (No Way Back · Restore the Transport, A02B) shows MOVE and does not close until the player has moved; moving
## ticks it off and the next lesson shows; with every lesson done the chapter closes.
const Aftershock := preload("res://scripts/mission/aftershock.gd")
const Tutor := preload("res://scripts/front/tutor.gd")
const SAVES := ["user://aftershock.json", "user://campaign.json", "user://profile.json", "user://quests.json"]
var d: Node
var fails := 0
var _kept := {}

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		if d.cutscene and d.cutscene.playing:
			d.cutscene._end()
		await get_tree().process_frame

func _ready() -> void:
	for p in SAVES:
		var f := FileAccess.open(p, FileAccess.READ)
		_kept[p] = f.get_as_text() if f else null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	d = Aftershock.new()
	add_child(d)
	await _wait(1.0)
	d._begin("A02B")
	await _wait(1.5)
	ok(d.tutor != null and d.tutor.stage == "A02B", "Restore the Transport is a tutorial stage (%s)" % (d.tutor.stage if d.tutor else "no tutor"))
	ok(d.tutor.showing() == "move", "a fresh player is shown MOVE first (%s)" % d.tutor.showing())
	d._complete()
	await _wait(0.3)
	ok(String(d.progress.current) == "A02B" and not (d.progress.done as Array).has("A02B") and d._tutor_wait, "the chapter waits for the lesson")
	d.controls.move = Vector2(0, 1)
	await _wait(0.3)
	d.controls.move = Vector2.ZERO
	ok(d.tutor.done.has("move"), "moving ticks MOVE off")
	await _wait(1.5)
	ok(d.tutor.showing() == "look", "then LOOK (%s)" % d.tutor.showing())
	d.tutor.done = Tutor.Rules.LESSONS.keys()
	await _wait(1.0)
	ok((d.progress.done as Array).has("A02B"), "with its lessons done the chapter closes")
	var p := (load("res://scripts/gear/gear_store.gd") as GDScript).call("profile_load") as Dictionary
	ok((p.get("coached", []) as Array).has("move"), "the street coach won't teach MOVE again")
	for f in SAVES:
		if _kept[f] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_string(String(_kept[f]))
	print("tutor play: %s" % ("0 failed" if fails == 0 else "%d failed" % fails))
	get_tree().quit(0 if fails == 0 else 1)
