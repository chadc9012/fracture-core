extends SceneTree
## The cloud save's stamps (cloud_save.gd remember_stamps / local_namespace): a file downloaded from the cloud keeps the
## cloud's own `updated` stamp, so a copy another device pushed later is not overwritten by a stale download; a file
## changed after the sync is stamped by its modified time again. Uses the real user:// files and restores them.
const C = preload("res://scripts/cloud/cloud_save.gd")
const M = preload("res://scripts/cloud/cloud_merge.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _read(p: String) -> String:
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""

func _write(p: String, t: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(t)

func _init() -> void:
	var path: String = C.FILES["mission01"]
	var keep := _read(path)
	var had_stamps := _read(C.STAMPS)
	# device A downloads the cloud's 10:00 copy now (its file is stamped by the clock: much later than 10:00)
	var cloud := { "mission01": { "updated": "2026-11-03T10:00:00Z", "data": { "beat": 7 } } }
	var local := {}
	C.apply_namespace(cloud, local)
	C.remember_stamps(cloud)
	var ns: Dictionary = C.local_namespace()
	ok(ns.has("mission01") and ns.mission01.updated == "2026-11-03T10:00:00Z", "a downloaded file keeps the cloud's stamp (" + str(ns.get("mission01", {}).get("updated")) + ")")
	# the other device pushed a newer edit (10:03) meanwhile: the merge must take it, not A's stale copy
	var their := { "mission01": { "updated": "2026-11-03T10:03:00Z", "data": { "beat": 9 } } }
	var m: Dictionary = M.merge(ns, their)
	ok(int(m.mission01.data.beat) == 9, "the newer edit from the other device wins the merge")
	# an edit made here after the sync is stamped by its modified time again, and wins
	_write(path, JSON.stringify({ "beat": 12 }))
	var ns2: Dictionary = C.local_namespace()
	ok(ns2.mission01.updated != "2026-11-03T10:00:00Z" and int(ns2.mission01.data.beat) == 12, "a file edited since the sync is stamped by its own time")
	var m2: Dictionary = M.merge(ns2, their)
	ok(int(m2.mission01.data.beat) == 12, "a local edit made after the sync beats the cloud's older copy")
	# restore
	if keep == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		_write(path, keep)
	if had_stamps == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(C.STAMPS))
	else:
		_write(C.STAMPS, had_stamps)
	print("cloud stamps test: %d failed" % failed)
	quit(1 if failed else 0)
