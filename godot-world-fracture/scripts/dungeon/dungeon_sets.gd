extends RefCounted
## The dungeon rooms, built from dungeon_kit.gd. Each set returns { root, spawn, boxes (walls / columns the mover slides
## round), floor (y), points (named spots the stage runner uses) }. Our own architecture throughout; the brief is the mood
## (monumental, light through broken ceilings, glyph light, dust), not anyone's level.

const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")

## Sunken Arcology Vaults · Burial Gates (the Entombed Causeway): a pre-Fracture hall half drowned in sand. A raised
## causeway runs 64 m down the middle between colonnades; the ceiling has fallen in over the far end, where the sun comes
## down in shafts and sand pours; three flood gates — round seals — stand in the side walls; the Burial Gate closes the end.
static func burial_gates(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var root := Node3D.new()
	root.name = "BurialGates"
	world.add_child(root)
	var sandstone := Kit.stone(Color(0.8, 0.63, 0.45), 3.0)
	var basalt := Kit.stone(Color(0.28, 0.25, 0.23), 2.0, 0.8)
	var paving := Kit.paving(Color(0.92, 0.8, 0.64), 4.0, 0.7)
	var sand := Kit.sand(Color(0.9, 0.74, 0.52))
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.2)
	var L := 64.0          # hall length (z from 0 down to -L)
	var W := 30.0          # wall to wall
	var H := 26.0          # wall height
	var boxes: Array[AABB] = []
	# the sand sea below the causeway, the causeway itself and its kerbs
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, L + 20.0)
	pm.subdivide_depth = 40
	pm.subdivide_width = 20
	sea.mesh = pm
	sea.material_override = sand
	sea.position = Vector3(0, -2.2, -L * 0.5)
	root.add_child(sea)
	var cw := 9.0
	for i in 10:
		# drifts in the sand sea either side of the causeway, never over it
		var side := -1.0 if i % 2 == 0 else 1.0
		Kit.drift(root, Vector3(side * rng.randf_range(cw * 0.5 + 3.5, W * 0.5 - 2.0), -2.2, -rng.randf_range(4.0, L)), rng.randf_range(6.0, 12.0), rng.randf_range(2.5, 4.0), rng.randf_range(0.8, 1.9), rng.randf_range(-0.3, 0.3), sand)
	# the causeway in 12 m lengths (a mesh takes only its nearest few lights: one long slab missed the bounce lights)
	for k in int((L + 6.0) / 12.0) + 1:
		Kit.slab(root, Vector3(cw, 2.4, 12.0), Vector3(0, -1.2, 4.0 - 6.0 - k * 12.0), paving, 0.03)
	# the kerbs, broken where a landing leads off to a flood gate
	# the gates sit midway between column pairs (columns every 9 m from z -5), so a landing is clear of the bases
	var gate_z := { -1.0: [-9.5, -36.5], 1.0: [-27.5] }
	for s in [-1.0, 1.0]:
		var cuts: Array = gate_z[s]
		var z0 := 4.0
		var spans := []
		for gz: float in cuts:
			spans.append([z0, gz + 2.3])
			z0 = gz - 2.3
		spans.append([z0, -L - 2.0])
		var kx: float = s * (cw * 0.5 - 0.35)
		for sp in spans:
			var za: float = sp[0]
			var zb: float = sp[1]
			var ln := za - zb
			Kit.slab(root, Vector3(0.7, 0.9, ln), Vector3(kx, 0.45, (za + zb) * 0.5), basalt, 0.08)
			var kl := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(ln, 0.06)
			kl.mesh = q
			kl.material_override = cyan
			kl.rotation = Vector3(0, PI * 0.5 * s, 0)
			kl.position = Vector3(s * (cw * 0.5 - 0.71), 0.6, (za + zb) * 0.5)
			root.add_child(kl)
			boxes.append(AABB(Vector3(kx - 0.35, 0, zb), Vector3(0.7, 0.9, ln)))
	# paving joints: darker cross bands every 4 m
	for k in int(L / 4.0):
		Kit.slab(root, Vector3(cw - 1.4, 0.04, 0.12), Vector3(0, 0.005, -2.0 - k * 4.0), basalt, 0.0, 0.0, false)
	# the side walls
	for s in [-1.0, 1.0]:
		Kit.carved_wall(root, L + 8.0, H, Vector3(s * W * 0.5, -2.2, -L * 0.5), -s * PI * 0.5, sandstone, basalt, amber, rng)
	# the end wall with the Burial Gate, and the wall behind the start
	Kit.carved_wall(root, W, H, Vector3(0, -2.2, -L - 3.0), 0.0, sandstone, basalt, amber, rng)
	Kit.carved_wall(root, W, H, Vector3(0, -2.2, 6.0), PI, sandstone, basalt, amber, rng)
	var gate := Kit.seal_gate(root, Vector3(0, 7.5, -L - 2.0), 0.0, 6.5, sandstone, basalt, cyan)
	gate.name = "BurialGate"
	Kit.slab(root, Vector3(18.0, 1.2, 4.0), Vector3(0, 0.6, -L - 1.0), basalt, 0.1)
	Kit.slab(root, Vector3(14.0, 1.0, 3.0), Vector3(0, 1.4, -L - 1.4), sandstone, 0.1)
	# colonnades: pairs every 9 m, the far ones broken where the roof fell
	var cols: Array[Vector3] = []
	for k in 7:
		var z := -5.0 - k * 9.0
		for s in [-1.0, 1.0]:
			var x: float = s * 9.5
			var broken := 0.0
			if k >= 5 and (k + int(s)) % 2 == 0:
				broken = rng.randf_range(7.0, 12.0)
			Kit.column(root, Vector3(x, -2.2, z), 1.25, H - 1.5, sandstone, basalt, cyan, broken)
			cols.append(Vector3(x, 0, z))
	# the roof over the near two thirds: deep coffered beams; the far third has fallen in
	var roof_end := -L * 0.62
	# the near roof is a lattice of deep beams with the sky between them: the sun comes through in blades that stripe
	# the causeway, the columns and the far wall (the hall's light; ambient alone left the stone flat)
	for k in int(-roof_end / 4.5) + 1:
		Kit.slab(root, Vector3(W + 2.0, 2.6, 2.2), Vector3(0, H - 3.0, -k * 4.5), basalt, 0.08)
	for x in [-W * 0.5 + 1.0, -4.8, 4.8, W * 0.5 - 1.0]:
		Kit.slab(root, Vector3(1.8, 2.2, -roof_end + 6.0), Vector3(x, H - 2.2, roof_end * 0.5 + 3.0), sandstone, 0.08)
	for k in range(1, int(-roof_end / 4.5), 2):
		var z := -k * 4.5 - 2.25
		Kit.light_shaft(root, Vector3(-3.0, H - 1.5, z), Vector3(3.5, 0.0, z + 1.2), 1.0, 1.4, Color(1.0, 0.85, 0.6), 0.035)
	for k in 6:
		# fallen roof slabs, tilted into the sand
		var sl := Kit.slab(root, Vector3(rng.randf_range(5.0, 9.0), 1.0, rng.randf_range(3.0, 6.0)), Vector3(rng.randf_range(-12.0, 12.0) if k % 2 == 0 else rng.randf_range(6.0, 13.0) * (1 if k % 3 == 0 else -1), -1.4, roof_end - rng.randf_range(2.0, 22.0)), sandstone, 0.12)
		sl.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * PI, rng.randf_range(-0.35, 0.35))
	# the broken edge of the roof: jagged beams sticking out
	for k in 5:
		var b := Kit.slab(root, Vector3(rng.randf_range(4.0, 8.0), 1.4, 1.4), Vector3(-W * 0.5 + 3.0 + k * 6.0, H - 3.0, roof_end - rng.randf_range(0.5, 3.5)), basalt, 0.08)
		b.rotation.x = rng.randf_range(-0.25, 0.1)
	# the sun: shafts through the open roof onto the causeway and the sand, sand pouring off the broken edge
	var sun_col := Color(1.0, 0.76, 0.45)
	Kit.light_shaft(root, Vector3(2.0, H + 4.0, -50.0), Vector3(-1.0, 0.0, -44.0), 7.0, 5.0, sun_col, 0.26)
	Kit.light_shaft(root, Vector3(-7.0, H + 4.0, -58.0), Vector3(-9.0, -2.0, -53.0), 4.5, 3.6, sun_col, 0.22)
	Kit.light_shaft(root, Vector3(8.0, H + 4.0, -45.0), Vector3(7.0, -2.0, -40.0), 3.0, 2.6, sun_col, 0.18)
	Kit.sandfall(root, Vector3(-11.0, H - 2.4, roof_end - 1.2), -2.2, 2.2, Color(0.95, 0.8, 0.58), sand)
	Kit.sandfall(root, Vector3(12.0, H - 2.4, roof_end - 2.0), -2.2, 1.4, Color(0.95, 0.8, 0.58), sand)
	Kit.dust(root, Vector3(0, 8.0, -46.0), Vector3(12.0, 9.0, 14.0), Color(1.0, 0.85, 0.6, 0.85), 420)
	Kit.dust(root, Vector3(0, 5.0, -18.0), Vector3(10.0, 5.0, 16.0), Color(0.75, 0.8, 0.85, 0.5), 180)
	# the flood gates: three round seals, two on the left wall and one on the right, each over a landing off the causeway
	var gates := []
	for g in [[-1.0, -9.5], [1.0, -27.5], [-1.0, -36.5]]:
		var s: float = g[0]
		var z: float = g[1]
		var fg := Kit.seal_gate(root, Vector3(s * (W * 0.5 - 0.2), 4.2, z), -s * PI * 0.5, 3.4, sandstone, basalt, amber)
		fg.name = "FloodGate%d" % gates.size()
		# a landing bridging the causeway to the gate
		Kit.slab(root, Vector3(W * 0.5 - cw * 0.5 - 0.4, 0.8, 4.6), Vector3(s * (W * 0.25 + cw * 0.25), -0.4, z), paving, 0.08)
		var console := Kit.slab(root, Vector3(1.2, 1.3, 0.8), Vector3(s * (W * 0.5 - 2.6), 0.65, z + 1.4), basalt, 0.08)
		console.name = "Console%d" % gates.size()
		var screen := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.8, 0.35)
		screen.mesh = sq
		screen.material_override = amber
		screen.position = Vector3(0, 0.45, 0.41)
		screen.rotation.x = -0.5
		console.add_child(screen)
		gates.append({ "gate": fg, "console": Vector3(s * (W * 0.5 - 2.6), 0.0, z + 0.3) })
		boxes.append(AABB(Vector3(s * (W * 0.5 - 2.6) - 0.6, 0, z + 1.0), Vector3(1.2, 1.3, 0.8)))
	# lights (owner, Nov 29: "fix lighting to look and feel like destiny" — cinematic contrast): a hot gold key from the
	# sun through the lattice, shadows filled cool blue from the sky and a cool counter-light (no shadow), warm bounce off
	# the sunlit floor (faked GI: low, wide, shadowless), cyan glyph light by the gates, the open roof washed sky-blue
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.76, 0.46)
	# the phone's renderer (mobile) drew the same sun about half as bright as the desktop ones: the gold stripes went dim
	var mobile := RenderingServer.get_current_rendering_method() == "mobile"
	sun.light_energy = 4.2 * (1.7 if mobile else 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 90.0
	sun.rotation = Vector3(deg_to_rad(-58.0), deg_to_rad(-62.0), 0)    # high and across the hall, through the lattice
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.42, 0.58, 1.0)
	fill.light_energy = 0.3
	fill.shadow_enabled = false
	fill.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(118.0), 0)   # from the other side, low: blue rims on the stone
	root.add_child(fill)
	for k in 5:
		var o := OmniLight3D.new()     # warm bounce off the sun-striped causeway
		o.light_color = Color(1.0, 0.62, 0.36)
		o.light_energy = 0.7
		o.omni_range = 15.0
		o.omni_attenuation = 1.4
		o.position = Vector3(2.0, 1.2, -4.0 - k * 9.0)
		root.add_child(o)
	for pz in [-44.0, -54.0]:
		var o := OmniLight3D.new()     # the sunlit floor under the fallen roof throws gold back up
		o.light_color = Color(1.0, 0.7, 0.4)
		o.light_energy = 1.6
		o.omni_range = 18.0
		o.position = Vector3(0, 1.5, pz)
		root.add_child(o)
	var sky_wash := SpotLight3D.new()  # the open sky over the ruin end: the shaded stone there goes blue
	sky_wash.light_color = Color(0.45, 0.62, 1.0)
	sky_wash.light_energy = 1.0
	sky_wash.spot_range = 40.0
	sky_wash.spot_angle = 55.0
	sky_wash.position = Vector3(0, H + 6.0, -50.0)
	sky_wash.rotation.x = -PI * 0.5
	root.add_child(sky_wash)
	for g in gates:
		var o := OmniLight3D.new()     # each flood gate's console glows cyan on its landing
		o.light_color = Color(0.3, 0.85, 1.0)
		o.light_energy = 1.2
		o.omni_range = 8.0
		o.position = (g.console as Vector3) + Vector3(0, 2.0, 0)
		root.add_child(o)
	var gate_light := OmniLight3D.new()   # the Burial Gate's ring
	gate_light.light_color = Color(0.35, 0.8, 1.0)
	gate_light.light_energy = 2.0
	gate_light.omni_range = 14.0
	gate_light.position = Vector3(0, 7.5, -L + 1.0)
	root.add_child(gate_light)
	for c in cols:
		boxes.append(AABB(c - Vector3(1.9, 0, 1.9), Vector3(3.8, H, 3.8)))
	boxes.append(AABB(Vector3(-W * 0.5, -3.0, -L - 3.0), Vector3(W, H, 1.0)))
	return {
		"root": root, "spawn": Vector3(0, 0.0, -2.0), "floor": 0.0, "boxes": boxes, "gates": gates,
		"bounds": Rect2(-W * 0.5 + 0.6, -L - 1.5, W - 1.2, L + 6.0), "end": Vector3(0, 0, -L + 1.0),
		# where the floor is at y 0 (the causeway and the gate landings); the sand sea elsewhere is 2.2 m down
		"floors": [Rect2(-cw * 0.5, -L - 2.0, cw, L + 6.0), Rect2(-W * 0.5 + 0.4, -11.8, W * 0.5 - cw * 0.5, 4.6),
			Rect2(cw * 0.5, -29.8, W * 0.5 - cw * 0.5 - 0.4, 4.6), Rect2(-W * 0.5 + 0.4, -38.8, W * 0.5 - cw * 0.5, 4.6)],
		"sea": -2.2,
		"env": { "sky_top": Color(0.1, 0.24, 0.58), "sky_horizon": Color(0.78, 0.66, 0.52), "ground": Color(0.2, 0.15, 0.11),
			"ambient": Color(0.22, 0.32, 0.56), "fog": Color(0.28, 0.36, 0.52), "fog_d": 0.0035, "haze": Color(0.85, 0.66, 0.44) },
	}

## the environment for a set: dusk-dim ambient, dusty fog, filmic tonemap with glow so the glyphs and shafts bloom
## Sunken Arcology Vaults · Archive Corridors (the Memory Stacks): the city's records, kept as colossal stone stacks
## faced with rows of lit data tablets. A 6 m aisle runs 72 m between them with cross aisles every 14 m; narrow slots in
## the coffered ceiling let the sun in in thin gold blades; the hall is otherwise cool and dark, lit by the tablets. Stone
## shutters hang over the aisle (they drop behind you at an ambush); the memory relay — a ring round a floating core —
## stands on a dais at the far end.
static func memory_stacks(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5512
	var root := Node3D.new()
	root.name = "MemoryStacks"
	world.add_child(root)
	var sandstone := Kit.stone(Color(0.7, 0.57, 0.43), 3.0)
	var basalt := Kit.stone(Color(0.2, 0.19, 0.2), 2.0, 0.75)
	var paving := Kit.paving(Color(0.86, 0.8, 0.74), 4.0, 0.26)   # polished: it mirrors the tablets
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.4)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.0)
	var L := 72.0
	var W := 30.0
	var H := 22.0
	var aisle := 6.0
	var boxes: Array[AABB] = []
	# the floor in 12 m tiles: a mesh takes only its few nearest lights (8 on the phone), one long slab got none of the aisle's
	for k in int((L + 8.0) / 12.0) + 1:
		Kit.slab(root, Vector3(W, 1.0, 12.0), Vector3(0, -0.5, 4.0 - 6.0 - k * 12.0), paving, 0.02)
	# inlaid glyph lines down the aisle
	for x in [-aisle * 0.5 + 0.4, aisle * 0.5 - 0.4]:
		var gl := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.06, L + 4.0)
		gl.mesh = q
		gl.material_override = cyan
		gl.rotation.x = -PI * 0.5
		gl.position = Vector3(x, 0.01, -L * 0.5)
		root.add_child(gl)
	# the outer walls and the ends
	for sd in [-1.0, 1.0]:
		Kit.carved_wall(root, L + 8.0, H, Vector3(sd * W * 0.5, 0.0, -L * 0.5), -sd * PI * 0.5, sandstone, basalt, amber, rng)
		boxes.append(AABB(Vector3(sd * W * 0.5 - (1.0 if sd > 0 else 0.0), 0, -L - 4.0), Vector3(1.0, H, L + 8.0)))
	Kit.carved_wall(root, W, H, Vector3(0, 0, -L - 4.0), 0.0, sandstone, basalt, amber, rng)
	Kit.carved_wall(root, W, H, Vector3(0, 0, 4.0), PI, sandstone, basalt, amber, rng)
	boxes.append(AABB(Vector3(-W * 0.5, 0, -L - 4.0), Vector3(W, H, 0.8)))
	boxes.append(AABB(Vector3(-W * 0.5, 0, 3.4), Vector3(W, H, 0.8)))
	# the stacks: rows either side of the aisle, cross aisles every 14 m; each faces the aisle with tablet rows
	var tablets := PackedVector3Array()
	var tablet_rot := PackedFloat32Array()
	var stack_len := 10.0
	var stack_h := 15.0
	for k in 5:
		var zc := -6.0 - k * 14.0 - stack_len * 0.5 + 3.0
		for sd in [-1.0, 1.0]:
			for row in 2:
				var x: float = sd * (aisle * 0.5 + 1.6 + row * 5.2)
				Kit.slab(root, Vector3(3.0, stack_h, stack_len), Vector3(x, stack_h * 0.5, zc), basalt, 0.06)
				Kit.slab(root, Vector3(3.4, 0.8, stack_len + 0.4), Vector3(x, 0.4, zc), sandstone, 0.06)
				Kit.slab(root, Vector3(3.4, 1.0, stack_len + 0.4), Vector3(x, stack_h + 0.5, zc), sandstone, 0.08)
				boxes.append(AABB(Vector3(x - 1.7, 0, zc - stack_len * 0.5 - 0.2), Vector3(3.4, stack_h + 1.0, stack_len + 0.4)))
				# tablets on both long faces: rows of thin lit slabs (a MultiMesh below)
				for face in [-1.0, 1.0]:
					var fx: float = x + face * 1.52
					for ty in range(2, int(stack_h) - 1, 1):
						for tz in 6:
							if rng.randf() < 0.55:
								continue    # gaps where tablets were pulled, or never lit
							tablets.append(Vector3(fx, ty + 0.3, zc - stack_len * 0.5 + 0.9 + tz * 1.64))
							tablet_rot.append(face)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tq := QuadMesh.new()
	tq.size = Vector2(0.9, 0.18)
	mm.mesh = tq
	mm.instance_count = tablets.size()
	for i in tablets.size():
		var b := Basis(Vector3.UP, PI * 0.5 * tablet_rot[i])
		mm.set_instance_transform(i, Transform3D(b, tablets[i]))
		var c := Color(0.35, 0.85, 1.0) if rng.randf() < 0.85 else Color(1.0, 0.7, 0.35)
		mm.set_instance_color(i, c * rng.randf_range(0.25, 0.8))
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.vertex_color_use_as_albedo = true
	tm.albedo_color = Color(1.3, 1.3, 1.3)
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = tm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	# the ceiling: coffered beams with narrow sun slots between them
	for k in int(L / 6.0) + 2:
		Kit.slab(root, Vector3(W + 2.0, 1.8, 3.6), Vector3(0, H - 1.0, 2.0 - k * 6.0), sandstone, 0.08)
	for k in int(L / 12.0):
		var z := -3.0 - k * 12.0
		Kit.light_shaft(root, Vector3(-4.0, H, z), Vector3(2.0, 0.0, z + 1.5), 0.5, 0.9, Color(1.0, 0.78, 0.48), 0.05)
	# shutters over the aisle at each group's line: up in the ceiling until an ambush drops them
	var shutters := []
	for k in 4:
		var z := -16.0 - k * 14.0
		var sh := Kit.slab(root, Vector3(aisle + 0.6, 7.0, 0.9), Vector3(0, H - 4.5, z + 6.0), sandstone, 0.1)
		sh.name = "Shutter%d" % k
		var sl := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(aisle, 0.07)
		sl.mesh = sq
		sl.material_override = amber
		sl.position = Vector3(0, -2.6, 0.46)
		sh.add_child(sl)
		shutters.append({ "node": sh, "z": z + 6.0 })
	# the memory relay on its dais at the end
	var relay_at := Vector3(0, 0, -L + 2.0)
	Kit.slab(root, Vector3(9.0, 0.6, 7.0), relay_at + Vector3(0, 0.3, 0), basalt, 0.08)
	Kit.slab(root, Vector3(7.0, 0.5, 5.0), relay_at + Vector3(0, 0.85, 0), sandstone, 0.08)
	var relay := Kit.seal_gate(root, relay_at + Vector3(0, 5.2, -1.2), 0.0, 3.6, sandstone, basalt, amber)
	relay.name = "Relay"
	var core := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.9
	cs.height = 1.8
	core.mesh = cs
	core.material_override = Kit.glyph(Color(1.0, 0.62, 0.25), 3.5)
	core.position = relay_at + Vector3(0, 5.2, 0.2)
	core.name = "RelayCore"
	root.add_child(core)
	boxes.append(AABB(relay_at + Vector3(-4.5, 0, -3.5), Vector3(9.0, 0.6, 1.0)))
	# light: a gold sun high through the slots, a cool fill, the tablets' cyan in the aisles, gold at the relay
	var mobile := RenderingServer.get_current_rendering_method() == "mobile"
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.76, 0.46)
	sun.light_energy = 3.6 * (1.7 if mobile else 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 80.0
	sun.rotation = Vector3(deg_to_rad(-64.0), deg_to_rad(-48.0), 0)
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.4, 0.56, 1.0)
	fill.light_energy = 0.3
	fill.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(130.0), 0)
	root.add_child(fill)
	for k in 6:
		for sd in [-1.0, 1.0]:
			var o := OmniLight3D.new()
			o.light_color = Color(0.3, 0.8, 1.0)
			o.light_energy = 3.6
			o.omni_range = 11.0
			o.position = Vector3(sd * (aisle * 0.5 - 0.6), 2.6, -4.0 - k * 12.0)
			root.add_child(o)
	var ro := OmniLight3D.new()
	ro.light_color = Color(1.0, 0.65, 0.35)
	ro.light_energy = 2.6
	ro.omni_range = 16.0
	ro.position = relay_at + Vector3(0, 5.0, 2.0)
	root.add_child(ro)
	Kit.dust(root, Vector3(0, 8.0, -L * 0.5), Vector3(8.0, 7.0, L * 0.5), Color(0.75, 0.85, 1.0, 0.6), 300)
	# one box-projected reflection probe over the aisle: the polished floor mirrors the tablet walls and the sun blades
	var probe := ReflectionProbe.new()
	probe.size = Vector3(W, H, L + 8.0)
	probe.position = Vector3(0, H * 0.5, -L * 0.5)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	probe.max_distance = 120.0
	root.add_child(probe)
	# where the defenders hold: four lines down the aisle
	var groups := []
	for k in 4:
		groups.append(Vector3(0, 0, -16.0 - k * 14.0))
	return {
		"root": root, "spawn": Vector3(0, 0, 0.0), "floor": 0.0, "sea": 0.0, "boxes": boxes,
		"floors": [Rect2(-W * 0.5, -L - 4.0, W, L + 8.0)], "bounds": Rect2(-W * 0.5 + 1.0, -L - 3.0, W - 2.0, L + 6.0),
		"groups": groups, "shutters": shutters, "relay": relay_at + Vector3(0, 0, 2.6), "end": relay_at,
		"env": { "sky_top": Color(0.08, 0.18, 0.45), "sky_horizon": Color(0.6, 0.52, 0.45), "ground": Color(0.15, 0.12, 0.1),
			"ambient": Color(0.2, 0.28, 0.5), "ambient_e": 0.6, "fog": Color(0.2, 0.28, 0.42), "fog_d": 0.006, "haze": Color(0.85, 0.66, 0.44) },
	}

## the environment for a set, lit like a cinematic shooter: a saturated sky in the openings that also fills the shadows
## blue, layered haze (cool fog in the depth, a warm glow toward the sun, a low bank over the floor), filmic tonemapping
## with strong bloom so glyphs and sunlit edges flare, and a touch more contrast and saturation than neutral
static func environment(world: Node3D, e: Dictionary) -> WorldEnvironment:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = e.get("sky_top", Color(0.1, 0.24, 0.58))
	sky_mat.sky_horizon_color = e.get("sky_horizon", Color(0.7, 0.62, 0.55))
	sky_mat.ground_bottom_color = e.get("ground", Color(0.2, 0.15, 0.11))
	sky_mat.ground_horizon_color = e.get("sky_horizon", Color(0.7, 0.62, 0.55))
	sky_mat.sun_angle_max = 8.0
	sky_mat.energy_multiplier = 1.4
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = e.ambient
	env.ambient_light_energy = float(e.get("ambient_e", 0.32))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.85
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = e.fog
	env.fog_light_energy = 0.32
	env.fog_density = e.fog_d
	env.fog_sun_scatter = 0.55        # the haze lights up gold looking toward the sun
	env.fog_aerial_perspective = 0.35
	env.fog_height = 1.0              # a denser bank over the floor and the sand
	env.fog_height_density = 0.025
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_strength = 1.05
	env.glow_bloom = 0.07
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for lv in 7:
		env.set_glow_level(lv, lv >= 2 and lv <= 5)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.2
	env.ssao_enabled = true        # Forward+ only; the phone's renderer ignores it
	env.ssao_intensity = 1.8
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	return we

## a set by name
static func build(set: String, world: Node3D) -> Dictionary:
	match set:
		"burial_gates":
			return burial_gates(world)
		"memory_stacks":
			return memory_stacks(world)
	push_error("no dungeon set " + set)
	return {}
