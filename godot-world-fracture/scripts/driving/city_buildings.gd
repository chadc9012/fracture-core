extends Node3D
const MeshMerge = preload("res://scripts/mesh_merge.gd")
const Flora := preload("res://scripts/region_flora.gd")
## the drive block's two rows (Nov 29: the realistic modern city's buildings, "Add more of these buildings across
## game"); plain boxes only if the models are missing
const KINDS := ["city-brick-corner", "city-limestone-mid", "city-glass-shops", "city-hq-glass", "city-artdeco", "city-res-tower", "city-brick-corner"]
func _ready() -> void:
	if _models():
		return
	var mats: Array[StandardMaterial3D] = []
	for c in [Color("#46545c"), Color("#303c4b")]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = 0.22
		mats.append(m)
	for side in [-1, 1]:
		for i in range(7):
			var building := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(14.0, 9.0 + (i % 4) * 7.0, 12.0)
			building.mesh = box
			building.position = Vector3(side * 59.0, box.size.y * 0.5, -100.0 + i * 31.0)
			building.material_override = mats[i % 2]
			add_child(building)
	MeshMerge.merge_children(self)

func _models() -> bool:
	for side in [-1, 1]:
		for i in range(7):
			var base := "res://models/buildings/%s" % KINDS[(i + (3 if side > 0 else 0)) % KINDS.size()]
			var full := Flora.glb_mesh(base + ".glb", 1.0)
			if full == null:
				return false
			var lod := Flora.glb_mesh(base + "-lod.glb", 1.0, full)
			var a := full.get_aabb()
			var s := 14.0 / maxf(maxf(a.size.x, a.size.z), 0.01)   # a 14 m lot
			var holder := Node3D.new()
			holder.position = Vector3(side * 59.0, 0.0, -100.0 + i * 31.0)
			holder.rotation.y = -PI * 0.5 * side   # fronts to the road
			holder.scale = Vector3.ONE * s
			var near := MeshInstance3D.new()
			near.mesh = full
			holder.add_child(near)
			if lod:
				near.visibility_range_end = 90.0
				var far := MeshInstance3D.new()
				far.mesh = lod
				far.visibility_range_begin = 90.0
				far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(far)
			add_child(holder)
	return true
