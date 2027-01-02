extends Node
## The far-tree angle impostors (tools/bake_impostor.gd): each kind has its atlas + silhouette, the billboard mesh is built
## cut to the leaf shape, and the shader compiles.   godot --headless --script ... needs the Data autoload, so run as a scene:
##   godot --headless --path . res://tests/world/tree_impostor.tscn
const Flora := preload("res://scripts/region_flora.gd")
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)
func _init() -> void:
	for kind in ["conifer", "broadleaf", "birch"]:
		var m := Flora.impostor(kind, 13.0)
		check(m != null, kind + " impostor mesh")
		if m == null:
			continue
		var tris := (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(tris >= 10 and tris <= 40, "%s billboard %d triangles (a cut-out, not a quad)" % [kind, tris])
		var sm := m.surface_get_material(0) as ShaderMaterial
		check(sm != null and sm.get_shader_parameter("atlas") != null, kind + " has its atlas")
		check(Flora.tree_lods(kind, 13.0).size() == 3, kind + " tree_lods has three levels")
	print("Tree impostor test: ", fails == 0, " (", fails, " fails)")
func _ready() -> void:
	get_tree().quit(1 if fails else 0)
