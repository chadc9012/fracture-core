extends RefCounted
## CRASH-SAFE SAVES (owner's review Dec 25: "no autosave"). A save used to truncate the file and then write it, so a crash or a
## killed app in between left an empty or half file, and the loaders read that as a blank profile. Now:
##   write(path, text)  writes `<path>.tmp`, checks it parses as JSON, keeps the last good file as `<path>.bak1` (older ones
##                      shift to .bak2, .bak3; at most one rotation per ROTATE_S so rapid saves don't wash the backups out),
##                      then swaps the temp in. The live file is never half-written.
##   recover(path)      if the live file is missing or isn't valid JSON, restores the newest backup that is. Call once at boot
##                      (every reader, whichever code opened the file, then sees a good file). Returns true if it restored.
const KEEP := 3
const ROTATE_S := 300
static var _rotated := {}   # path -> the time of its last rotation this run (a fresh run falls back to the backup's file time)

static func write(path: String, text: String, now := -1) -> bool:
	if JSON.parse_string(text) == null:
		return false          # never replace a good save with something that isn't JSON
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path) and _valid(path):
		var t := now if now >= 0 else int(Time.get_unix_time_from_system())
		var b1 := path + ".bak1"
		var last: int = int(_rotated.get(path, FileAccess.get_modified_time(b1) if FileAccess.file_exists(b1) else -1_000_000_000))
		if t - last >= ROTATE_S:
			_rotated[path] = t
			for i in range(KEEP, 1, -1):
				var src := "%s.bak%d" % [path, i - 1]
				if FileAccess.file_exists(src):
					_move(src, "%s.bak%d" % [path, i])
			_copy(path, b1)
	return _move(tmp, path)

static func recover(path: String) -> bool:
	if FileAccess.file_exists(path) and _valid(path):
		return false
	for i in range(1, KEEP + 1):
		var b := "%s.bak%d" % [path, i]
		if FileAccess.file_exists(b) and _valid(b):
			return _copy(b, path)
	return false

static func _valid(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	return f != null and JSON.parse_string(f.get_as_text()) != null

static func _copy(a: String, b: String) -> bool:
	var f := FileAccess.open(a, FileAccess.READ)
	if f == null:
		return false
	var w := FileAccess.open(b, FileAccess.WRITE)
	if w == null:
		return false
	w.store_string(f.get_as_text())
	return true

static func _move(a: String, b: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b)) == OK
