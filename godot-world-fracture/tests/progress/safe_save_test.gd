extends SceneTree
const S := preload("res://scripts/progress/safe_save.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _read(p: String) -> String:
	var f := FileAccess.open(p, FileAccess.READ)
	return f.get_as_text() if f else ""
func _init() -> void:
	var p := "user://safe_test.json"
	S._rotated.clear()
	for s in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p + s))
	_c("first write lands, no temp left", S.write(p, '{"xp":1}', 1000) and _read(p) == '{"xp":1}' and not FileAccess.file_exists(p + ".tmp"))
	_c("a non-JSON write is refused and the file is kept", not S.write(p, "{broken", 1001) and _read(p) == '{"xp":1}')
	S.write(p, '{"xp":2}', 1002)
	_c("the first write left no backup to copy, the second keeps the first", _read(p + ".bak1") == '{"xp":1}')
	S.write(p, '{"xp":3}', 1003)
	_c("a rapid third save does not rotate (backup stays xp 1)", _read(p) == '{"xp":3}' and _read(p + ".bak1") == '{"xp":1}')
	S.write(p, '{"xp":4}', 1003 + 400)
	_c("after the interval it rotates (bak1 = 3, bak2 = 1)", _read(p + ".bak1") == '{"xp":3}' and _read(p + ".bak2") == '{"xp":1}')
	# a crash mid-write: the live file is cut off
	var w := FileAccess.open(p, FileAccess.WRITE)
	w.store_string('{"xp":5,"ne')
	w.close()
	_c("recover restores the newest good backup", S.recover(p) and _read(p) == '{"xp":3}')
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_c("recover also covers a missing file", S.recover(p) and _read(p) == '{"xp":3}')
	_c("a good file is left alone", not S.recover(p))
	for s in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p + s))
	print("safe_save: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
