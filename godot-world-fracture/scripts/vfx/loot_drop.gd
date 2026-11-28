extends RefCounted
## A drop you can see (owner, Nov 28 "Check drops and loot" → "Fix"): where the enemy fell a faceted shard in the drop's
## rarity colour pops up and spins with a light under it, epic and exotic drops raise a beam of light, and after a beat the
## shard flies into the operator and pops (the item is already in the bag; this is the moment you see it land).
##   LootDrop.spawn(world, at, Gear.rarity(it), operator)

const Sound := preload("res://scripts/audio/sound.gd")
const COLORS := { "common": Color(0.82, 0.84, 0.86), "uncommon": Color(0.45, 0.85, 0.5), "rare": Color(0.4, 0.65, 1.0), "epic": Color(0.75, 0.45, 1.0), "exotic": Color(1.0, 0.82, 0.3) }
const HOVER := 1.1        # seconds it spins where it fell before flying in
const FLY := 0.45

static func spawn(parent: Node3D, at: Vector3, rarity: String, target: Node3D = null) -> Node3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var col: Color = COLORS.get(rarity, COLORS.rare)
	var root := Node3D.new()
	root.name = "LootDrop"
	parent.add_child(root)
	root.global_position = at + Vector3(0, 0.3, 0)
	# the shard: a stretched octahedron (two square pyramids), unshaded core inside a glowing shell
	var shard := MeshInstance3D.new()
	var octa := _octa()
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = col.lightened(0.35)
	core.emission_enabled = true
	core.emission = col
	core.emission_energy_multiplier = 3.0
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	octa.surface_set_material(0, core)   # on the mesh, not material_override: freed mid-flight with its world (the raid's
	shard.mesh = octa                    # _exit_tree) an override material was looked up after release ("material is null")
	shard.scale = Vector3.ONE * 0.01
	root.add_child(shard)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.6
	light.omni_range = 3.5
	light.shadow_enabled = false
	root.add_child(light)
	var big := rarity == "epic" or rarity == "exotic"
	var beam: MeshInstance3D = null
	if big:
		beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.16
		cm.height = 6.0 if rarity == "exotic" else 4.0
		cm.radial_segments = 10
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.albedo_color = Color(col.r, col.g, col.b, 0.55)
		cm.material = bm
		beam.position = Vector3(0, cm.height * 0.5 - 0.3, 0)
		root.add_child(beam)
	# pop up, spin, bob
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(shard, "scale", Vector3(0.22, 0.34, 0.22) * (1.3 if big else 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(shard, "position:y", 0.9, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(shard, "rotation:y", TAU * 1.5, HOVER + FLY)
	tw.chain().tween_interval(HOVER - 0.35)
	# fly into the operator's chest and pop
	tw.chain().tween_callback(func() -> void:
		if beam:
			var tb := beam.create_tween()
			tb.tween_property(beam, "scale", Vector3(0.0, 1.0, 0.0), 0.25)
		var start := shard.global_position
		var fly := root.create_tween()
		fly.tween_method(func(t: float) -> void:
			if not is_instance_valid(shard):
				return
			var end := (target.global_position + Vector3(0, 1.2, 0)) if is_instance_valid(target) else start + Vector3(0, 1.5, 0)
			var p := start.lerp(end, t * t)
			p.y += sin(t * PI) * 0.8
			shard.global_position = p
			light.global_position = p
			shard.scale = Vector3(0.22, 0.34, 0.22) * (1.0 - 0.7 * t), 0.0, 1.0, FLY)
		fly.tween_callback(root.queue_free))
	Sound.sfx_at("pickup", at, target.global_position if is_instance_valid(target) else at, -8.0 if not big else -3.0)
	return root

## a unit octahedron, points up and down
static func _octa() -> ArrayMesh:
	var v := [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)]
	var faces := [[0, 2, 1], [0, 3, 2], [0, 4, 3], [0, 1, 4], [5, 1, 2], [5, 2, 3], [5, 3, 4], [5, 4, 1]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var n := (b - a).cross(c - a).normalized()
		for p in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(p)
	return st.commit()
