class_name Addons
extends RefCounted
## The computer-only GDExtension add-ons (owner, Jan 1: "computers only" — web and phones keep the built-in tools):
##   terrain  — Terrain3D 1.1.0      (addons/terrain_3d)     class Terrain3D
##   effects  — Effekseer 1.80.7     (addons/effekseer)      classes EffekseerEmitter3D / EffekseerEffect
##   voxels   — Voxel Tools 1.7      (addons/zylann.voxel)   classes VoxelTerrain / VoxelLodTerrain / VoxelMesher*
## Their .gdextension files list only macOS, Windows x86_64 and Linux x86_64 libraries, and the Web and Android export
## presets exclude the three folders, so those builds never carry them. Game code never names an add-on class directly
## (a web build would fail to compile the script): it asks `has()` and builds nodes with `make()`.

const CLASSES := {
	"terrain": "Terrain3D",
	"effects": "EffekseerEmitter3D",
	"voxels": "VoxelTerrain",
}

## the add-on is loaded on this build (a computer, its library found)
static func has(addon: String) -> bool:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return false
	return CLASSES.has(addon) and ClassDB.class_exists(CLASSES[addon])

## a new object of an add-on class, or null where the add-on isn't loaded (web, phones, a missing library)
static func make(cls: String) -> Object:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return null
	if not ClassDB.class_exists(cls) or not ClassDB.can_instantiate(cls):
		return null
	return ClassDB.instantiate(cls)

## what is loaded, for the settings screen and the perf HUD
static func loaded() -> PackedStringArray:
	var out := PackedStringArray()
	for k in CLASSES:
		if has(k):
			out.append(k)
	return out
