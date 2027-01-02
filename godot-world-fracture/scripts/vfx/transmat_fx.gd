extends RefCounted
## The transmat a summoned ride comes in (or goes) by, in the worn effect's colour and shape (collections.gd TRANSMATS,
## owner Jan 2 "add everything"): column (the beam that narrows and rises), rings (halos stacking up), spiral (shards
## circling up), sparks (a flare that bursts out and falls). Half a second to a second, then gone.
const Collections := preload("res://scripts/progress/collections.gd")

## plays the worn transmat at `at` under `parent`; `p` is the profile (empty: loads it)
static func play(parent: Node3D, at: Vector3, p: Dictionary = {}) -> Node3D:
	if p.is_empty():
		p = load("res://scripts/gear/gear_store.gd").profile_load()
	var t: Dictionary = Collections.transmat(p)
	return play_style(parent, at, t.color, String(t.style))

static func _mat(col: Color, a := 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, a)
	return m

static func play_style(parent: Node3D, at: Vector3, col: Color, style: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Transmat"
	root.set_meta("style", style)
	parent.add_child(root)
	root.global_position = at
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 4.0
	light.omni_range = 8.0
	light.position = Vector3(0, 1.0, 0)
	root.add_child(light)
	var life := 0.55
	var tw := root.create_tween().set_parallel(true)
	match style:
		"rings":
			life = 0.8
			for i in 4:
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 1.05
				tm.outer_radius = 1.25
				tm.rings = 24
				tm.ring_segments = 6
				ring.mesh = tm
				var m := _mat(col, 0.85)
				ring.material_override = m
				ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ring.position = Vector3(0, 0.1, 0)
				root.add_child(ring)
				tw.tween_property(ring, "position:y", 0.4 + i * 0.9, life).set_delay(i * 0.06)
				tw.tween_property(ring, "scale", Vector3.ONE * (0.55 - i * 0.08), life).set_delay(i * 0.06)
				tw.tween_property(m, "albedo_color:a", 0.0, life).set_delay(i * 0.06)
		"spiral":
			life = 0.9
			for i in 14:
				var sh := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(0.14, 0.32, 0.06)
				sh.mesh = pm
				var m := _mat(col, 0.95)
				sh.material_override = m
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var a := TAU * i / 14.0
				sh.position = Vector3(cos(a) * 1.3, 0.1, sin(a) * 1.3)
				root.add_child(sh)
				var a2 := a + PI * 1.5
				tw.tween_property(sh, "position", Vector3(cos(a2) * 0.35, 3.2, sin(a2) * 0.35), life)
				tw.tween_property(sh, "rotation", Vector3(0, a2 * 2.0, 1.2), life)
				tw.tween_property(m, "albedo_color:a", 0.0, life)
		"sparks":
			life = 0.75
			for i in 22:
				var sp := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3.ONE * 0.08
				sp.mesh = bm
				var m := _mat(col, 1.0)
				sp.material_override = m
				sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sp.position = Vector3(0, 1.2, 0)
				root.add_child(sp)
				var a := TAU * i / 22.0
				var out := Vector3(cos(a) * randf_range(1.2, 2.4), randf_range(0.6, 2.2), sin(a) * randf_range(1.2, 2.4))
				tw.tween_property(sp, "position", Vector3(0, 1.2, 0) + out, life * 0.5).set_ease(Tween.EASE_OUT)
				tw.tween_property(sp, "position:y", 0.05, life * 0.5).set_delay(life * 0.5).set_ease(Tween.EASE_IN)
				tw.tween_property(m, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
			var flash := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.9
			sm.height = 1.8
			flash.mesh = sm
			var fm := _mat(col, 0.9)
			flash.material_override = fm
			flash.position = Vector3(0, 1.2, 0)
			root.add_child(flash)
			tw.tween_property(flash, "scale", Vector3.ONE * 2.2, 0.25)
			tw.tween_property(fm, "albedo_color:a", 0.0, 0.25)
		_:
			var beam := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.9
			cyl.bottom_radius = 1.3
			cyl.height = 4.0
			cyl.radial_segments = 16
			beam.mesh = cyl
			var m := _mat(col, 0.75)
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 3.0
			beam.material_override = m
			beam.position = Vector3(0, 2.0, 0)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(beam)
			tw.tween_property(beam, "scale", Vector3(0.2, 1.6, 0.2), life)
			tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.tween_property(light, "light_energy", 0.0, life)
	tw.chain().tween_callback(root.queue_free)
	return root
