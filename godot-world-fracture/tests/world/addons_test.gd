extends SceneTree
## the computer-only add-ons: loaded on a computer, kept out of the web and phone builds
const Addons := preload("res://scripts/world/addons.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	if not c:
		failed += 1
	print(("ok   " if c else "FAIL ") + what)

func _init() -> void:
	for a in ["terrain", "effects", "voxels"]:
		ok(Addons.has(a), "%s add-on loaded on this computer" % a)
	ok(Addons.make("NotAClass") == null, "make() of an unknown class is null, not a crash")
	var t = Addons.make("Terrain3D")
	ok(t is Node3D, "Terrain3D builds as a node")
	if t is Node:
		t.free()
	var v = Addons.make("VoxelTerrain")
	ok(v is Node3D, "VoxelTerrain builds as a node")
	if v is Node:
		v.free()
	var e = Addons.make("EffekseerEmitter3D")
	ok(e is Node3D, "EffekseerEmitter3D builds as a node")
	if e is Node:
		e.free()
	# web and phones: no library listed, and the export presets leave the folders out
	for f in ["res://addons/terrain_3d/terrain.gdextension", "res://addons/effekseer/effekseer.gdextension", "res://addons/zylann.voxel/voxel.gdextension"]:
		var txt := FileAccess.get_file_as_string(f)
		var libs := txt.substr(txt.find("[libraries]"))
		for plat in ["web", "android", "ios"]:
			var listed := false
			for l in libs.split("\n"):
				if l.strip_edges().begins_with(plat) and not l.strip_edges().begins_with("#"):
					listed = true
			ok(not listed, "%s lists no %s library" % [f.get_file(), plat])
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for sec in cfg.get_sections():
		if not sec.ends_with(".options") and cfg.has_section_key(sec, "platform"):
			var plat: String = cfg.get_value(sec, "platform")
			var ex: String = cfg.get_value(sec, "exclude_filter", "")
			var out := ex.contains("addons/terrain_3d/*") and ex.contains("addons/effekseer/*") and ex.contains("addons/zylann.voxel/*")
			if plat in ["Web", "Android", "iOS"]:
				ok(out, "%s export leaves the add-ons out" % plat)
			else:
				ok(not out, "%s export keeps the add-ons" % plat)
	print("addons: %d failed" % failed)
	quit(1 if failed else 0)
