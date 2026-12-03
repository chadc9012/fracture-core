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
	var sandstone := Kit.stone(Color(0.8, 0.63, 0.45), 3.0, 0.88, -2.2)
	var basalt := Kit.stone(Color(0.28, 0.25, 0.23), 2.0, 0.8, -2.2)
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
	# rubble where the roof came down, at the feet of the broken columns, and a little along the causeway's edges
	for k in 6:
		Kit.rubble(root, Vector3(rng.randf_range(-3.5, 3.5), 0.0, roof_end - 2.0 - k * 4.0), 2.2, 7, sandstone, rng)
	for c in [Vector3(-9.5, -2.2, -50.0), Vector3(9.5, -2.2, -59.0), Vector3(-9.5, -2.2, -59.0)]:
		Kit.rubble(root, c, 3.0, 9, sandstone, rng, 1.4)
	for k in 10:
		var side := -1.0 if k % 2 == 0 else 1.0
		Kit.rubble(root, Vector3(side * 3.6, 0.0, -3.0 - k * 6.0 - rng.randf() * 3.0), 0.7, 3, basalt, rng, 0.6)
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
	# stone fallen from the stacks into the cross aisles, a few pulled tablets lying dark on the floor
	for k in 5:
		var zc := -6.0 - k * 14.0 + 3.0 + 2.0
		for sd in [-1.0, 1.0]:
			Kit.rubble(root, Vector3(sd * (aisle * 0.5 + 4.0), 0.0, zc), 1.8, 6, basalt, rng, 0.9)
			for t in 3:
				var tb := Kit.slab(root, Vector3(0.9, 0.06, 0.5), Vector3(sd * (aisle * 0.5 - 0.4 - rng.randf() * 1.2), 0.03, zc + rng.randf_range(-2.0, 2.0)), basalt, 0.01, rng.randf() * TAU)
				tb.rotation.x = rng.randf_range(-0.1, 0.1)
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
			"ambient": Color(0.2, 0.28, 0.5), "ambient_e": 0.7, "fog": Color(0.2, 0.28, 0.42), "fog_d": 0.006, "haze": Color(0.85, 0.66, 0.44) },
	}

## Sunken Arcology Vaults · Data Flood Chambers (the Synthesis Reservoir): a round reservoir 52 m across under a corbelled
## dome, flooded with glowing data. A ring walkway runs round the wall; three spokes lead in to three submerged nodes
## (pylons in rings, half under the flood) and on to the pressure vent in the middle, where the sun falls straight down
## through the oculus. The flood rises with the DATA FLOOD gauge; standing in it hurts.
static func synthesis_reservoir(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6620
	var root := Node3D.new()
	root.name = "SynthesisReservoir"
	world.add_child(root)
	var sandstone := Kit.stone(Color(0.74, 0.6, 0.45), 3.0)
	var basalt := Kit.stone(Color(0.2, 0.19, 0.2), 2.0, 0.75)
	var paving := Kit.paving(Color(0.86, 0.78, 0.66), 4.0, 0.35)
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.2)
	var R := 26.0          # wall radius
	var r_walk := 21.0     # inner edge of the ring walkway
	var H := 30.0
	var boxes: Array[AABB] = []
	# the reservoir bed and the flood over it
	Kit.slab(root, Vector3(2.0 * R, 1.0, 2.0 * R), Vector3(0, -2.6, 0), basalt, 0.05)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(2.0 * R, 2.0 * R)
	wm.subdivide_width = 48
	wm.subdivide_depth = 48
	water.mesh = wm
	water.material_override = Kit.data_water(Color(0.3, 0.85, 1.0))
	water.position.y = -0.9
	water.name = "Flood"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	# the ring walkway in 24 segments, a kerb on its inner edge with a glyph line
	var seg := 24
	for i in seg:
		var a := TAU * (i + 0.5) / seg
		var mid := (r_walk + R) * 0.5
		var arc := TAU * mid / seg + 0.2
		var piece := Kit.slab(root, Vector3(arc, 1.6, R - r_walk), Vector3(sin(a) * mid, -0.8, cos(a) * mid), paving, 0.03)
		piece.rotation.y = a
		# leave the kerb open where the spokes meet the ring
		var spoke := false
		for k in 3:
			if absf(angle_difference(a, TAU * k / 3.0)) < 0.2:
				spoke = true
		if not spoke:
			var kerb := Kit.slab(root, Vector3(arc, 0.8, 0.5), Vector3(sin(a) * (r_walk + 0.25), 0.4, cos(a) * (r_walk + 0.25)), basalt, 0.05)
			kerb.rotation.y = a
			boxes.append(AABB(Vector3(sin(a) * (r_walk + 0.25), 0, cos(a) * (r_walk + 0.25)) - Vector3(1.6, 0, 1.6), Vector3(3.2, 0.8, 3.2)))
	var ring_line := MeshInstance3D.new()
	var rl := TorusMesh.new()
	rl.inner_radius = r_walk + 0.48
	rl.outer_radius = r_walk + 0.56
	rl.rings = 96
	rl.ring_segments = 4
	ring_line.mesh = rl
	ring_line.material_override = cyan
	ring_line.position.y = 0.62
	root.add_child(ring_line)
	# the wall: carved faces round the circle, and the corbelled dome — rings of slabs stepping inward to the oculus
	for i in 12:
		var a := TAU * i / 12.0
		var w := 2.0 * R * tan(PI / 12.0) + 0.6
		Kit.carved_wall(root, w, H * 0.55, Vector3(sin(a) * R, -1.6, cos(a) * R), a + PI, sandstone, basalt, amber, rng)
		boxes.append(AABB(Vector3(sin(a) * (R + 0.5), 0, cos(a) * (R + 0.5)) - Vector3(3.5, 0, 3.5), Vector3(7.0, H, 7.0)))
	var tiers := 9
	for t in tiers:
		var rr := R - 1.0 - t * (R - 7.0) / tiers
		var y := H * 0.55 - 1.6 + t * 1.9
		var n := maxi(10, int(TAU * rr / 4.0))
		for i in n:
			var a := TAU * (i + 0.5 * (t % 2)) / n
			var sl := Kit.slab(root, Vector3(TAU * rr / n + 0.15, 1.9, 3.4), Vector3(sin(a) * rr, y, cos(a) * rr), sandstone if t % 3 != 2 else basalt, 0.07)
			sl.rotation.y = a
		if t % 3 == 1:
			var band := MeshInstance3D.new()
			var bt := TorusMesh.new()
			bt.inner_radius = rr - 1.78
			bt.outer_radius = rr - 1.7
			bt.rings = 96
			bt.ring_segments = 4
			band.mesh = bt
			band.material_override = amber
			band.position.y = y - 0.9
			root.add_child(band)
	# stone fallen from the dome onto the ring walkway, against the wall
	for i in 8:
		var a := TAU * (i + rng.randf() * 0.6) / 8.0
		Kit.rubble(root, Vector3(sin(a) * (R - 1.6), 0.0, cos(a) * (R - 1.6)), 1.3, 6, sandstone, rng, 0.9)
	# three spokes from the ring to the vent, each with a node platform half way
	var nodes := []
	for k in 3:
		var a := TAU * k / 3.0
		var dir := Vector3(sin(a), 0, cos(a))
		for j in 4:
			var d := 4.5 + j * 4.2
			var sp := Kit.slab(root, Vector3(3.2, 1.6, 4.4), dir * d + Vector3(0, -0.8, 0), paving, 0.03)
			sp.rotation.y = a
		var np: Vector3 = dir * 12.5
		var plat := Kit.slab(root, Vector3(6.4, 1.6, 6.4), np + Vector3(0, -0.85, 0), paving, 0.05)
		plat.rotation.y = a + PI * 0.25
		# the node: a pylon standing in the flood beside the platform, rings round it
		var pyl_at := np + Vector3(sin(a + PI * 0.5), 0, cos(a + PI * 0.5)) * 3.6
		Kit.slab(root, Vector3(3.2, 1.6, 3.2), pyl_at + Vector3(0, -0.4, 0), sandstone, 0.12)
		Kit.slab(root, Vector3(2.2, 9.0, 2.2), pyl_at + Vector3(0, 2.5, 0), basalt, 0.14)
		Kit.slab(root, Vector3(2.8, 0.7, 2.8), pyl_at + Vector3(0, 7.0, 0), sandstone, 0.1)
		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.95
		cm.height = 1.9
		cap.mesh = cm
		cap.material_override = amber
		cap.position = pyl_at + Vector3(0, 8.4, 0)
		cap.name = "NodeCore%d" % k
		root.add_child(cap)
		var rings := []
		for q in 3:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 1.9 + q * 0.6
			tm.outer_radius = 2.02 + q * 0.6
			tm.rings = 48
			tm.ring_segments = 4
			ring.mesh = tm
			ring.material_override = amber
			ring.position = pyl_at + Vector3(0, 1.0 + q * 2.0, 0)
			ring.name = "NodeRing%d_%d" % [k, q]
			root.add_child(ring)
			rings.append(ring)
		# the node's number in the sequence: that many short glyph bars on the platform's edge
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.3)
		light.light_energy = 2.0
		light.omni_range = 10.0
		light.position = pyl_at + Vector3(0, 4.0, 0)
		light.name = "NodeLight%d" % k
		root.add_child(light)
		boxes.append(AABB(pyl_at - Vector3(1.6, 0, 1.6), Vector3(3.2, 9.0, 3.2)))
		nodes.append({ "at": np, "pylon": pyl_at, "core": cap, "rings": rings, "light": light })
	# the pressure vent in the middle: a round dais with a glyph ring and a column of light going up into the sun
	var vent := Vector3.ZERO
	var dais := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 3.6
	dm.bottom_radius = 4.0
	dm.height = 1.6
	dm.radial_segments = 48
	dais.mesh = dm
	dais.material_override = paving
	dais.position = Vector3(0, -0.8, 0)
	root.add_child(dais)
	var vring := MeshInstance3D.new()
	var vt := TorusMesh.new()
	vt.inner_radius = 2.2
	vt.outer_radius = 2.35
	vt.rings = 64
	vt.ring_segments = 4
	vring.mesh = vt
	vring.material_override = cyan
	vring.position.y = 0.03
	vring.name = "VentRing"
	root.add_child(vring)
	var mobile := RenderingServer.get_current_rendering_method() == "mobile"
	var top := H * 0.55 - 1.6 + tiers * 1.9
	Kit.light_shaft(root, Vector3(0, top + 6.0, 0), Vector3(0, -0.5, 0), 5.0, 3.6, Color(1.0, 0.8, 0.5), 0.3)
	Kit.dust(root, Vector3(0, 10.0, 0), Vector3(16.0, 10.0, 16.0), Color(0.8, 0.9, 1.0, 0.6), 360)
	# light: the sun almost straight down through the oculus, a cool fill, the flood's cyan glow from below
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.5)
	sun.light_energy = 4.0 * (1.7 if mobile else 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 80.0
	sun.rotation = Vector3(deg_to_rad(-80.0), deg_to_rad(-30.0), 0)
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.42, 0.58, 1.0)
	fill.light_energy = 0.3
	fill.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(150.0), 0)
	root.add_child(fill)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		var o := OmniLight3D.new()         # the flood lights the walkway and the wall from below
		o.light_color = Color(0.3, 0.85, 1.0)
		o.light_energy = 2.6
		o.omni_range = 15.0
		o.position = Vector3(sin(a) * 15.0, 2.6, cos(a) * 15.0)
		root.add_child(o)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var o := OmniLight3D.new()         # warm lamps on the wall over the ring walkway
		o.light_color = Color(1.0, 0.66, 0.36)
		o.light_energy = 1.8
		o.omni_range = 9.0
		o.position = Vector3(sin(a) * (R - 1.6), 3.4, cos(a) * (R - 1.6))
		root.add_child(o)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(2.0 * R, H, 2.0 * R)
	probe.position = Vector3(0, H * 0.5 - 2.0, 0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	root.add_child(probe)
	var spawn := Vector3(0, 0, R - 2.5)
	var ground := func(x: float, z: float) -> float:
		var r := Vector2(x, z).length()
		if r >= r_walk - 0.2 and r <= R:
			return 0.0
		if r <= 4.0:
			return 0.0
		for nd in nodes:
			var at: Vector3 = nd.at
			if Vector2(x - at.x, z - at.z).length() <= 3.4:
				return 0.0
		for k in 3:
			var a := TAU * k / 3.0
			var dir := Vector2(sin(a), cos(a))
			var along := Vector2(x, z).dot(dir)
			var off := absf(Vector2(x, z).dot(Vector2(dir.y, -dir.x)))
			if along > 2.0 and along < r_walk + 0.5 and off < 1.6:
				return 0.0
		return -0.9
	return {
		"root": root, "spawn": spawn, "floor": 0.0, "sea": -0.9, "ground": ground, "boxes": boxes,
		"floors": [], "bounds": Rect2(-R + 0.5, -R + 0.5, 2.0 * R - 1.0, 2.0 * R - 1.0), "nodes": nodes, "vent": vent,
		"flood": water, "end": vent,
		"env": { "sky_top": Color(0.1, 0.24, 0.58), "sky_horizon": Color(0.7, 0.6, 0.5), "ground": Color(0.15, 0.12, 0.1),
			"ambient": Color(0.2, 0.3, 0.52), "ambient_e": 0.75, "fog": Color(0.22, 0.32, 0.48), "fog_d": 0.005, "haze": Color(0.85, 0.66, 0.44) },
	}

## the light rig shared by the later sets: a sun (or a cold sky light), a cool counter-fill, the given warm or coloured
## point lights; phones get the sun boosted (the mobile renderer drew it about half as bright)
static func _lights(root: Node3D, sun_col: Color, sun_e: float, sun_rot: Vector3, fill_col: Color, points: Array) -> void:
	var mobile := RenderingServer.get_current_rendering_method() == "mobile"
	var sun := DirectionalLight3D.new()
	sun.light_color = sun_col
	sun.light_energy = sun_e * (1.7 if mobile else 1.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 90.0
	sun.rotation = sun_rot
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = fill_col
	fill.light_energy = 0.32
	fill.rotation = Vector3(deg_to_rad(-22.0), sun_rot.y + PI * 0.8, 0)
	root.add_child(fill)
	for pt in points:   # [position, colour, energy, range]
		var o := OmniLight3D.new()
		o.position = pt[0]
		o.light_color = pt[1]
		o.light_energy = pt[2]
		o.omni_range = pt[3]
		root.add_child(o)

static func _probe(root: Node3D, size: Vector3, at: Vector3) -> void:
	var probe := ReflectionProbe.new()
	probe.size = size
	probe.position = at
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	root.add_child(probe)

## Sunken Arcology Vaults · Core Shaft Descent (the Vertical Transit Core): a square shaft 28 m across falling 40 m to the
## core's floor. A walkway runs along each wall, each 10 m lower than the last (north at 0, east −10, south −20, west −30);
## the corners are lifts that carry you down to the next walkway. Two anchor locks — great clamps holding the shaft's
## spine — stand on the east and west walkways; the last lift (north-west, down to the floor) will not run until both are
## broken. Light comes down the shaft from far above.
static func core_shaft(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	var root := Node3D.new()
	root.name = "CoreShaft"
	world.add_child(root)
	var sandstone := Kit.stone(Color(0.74, 0.6, 0.45), 3.0, 0.88, -40.0)
	var basalt := Kit.stone(Color(0.22, 0.2, 0.21), 2.0, 0.78, -40.0)
	var paving := Kit.paving(Color(0.84, 0.76, 0.64), 4.0, 0.45, -40.0)
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.2)
	var red := Kit.glyph(Color(1.0, 0.3, 0.2), 2.6)
	var HS := 14.0         # half the shaft
	var B := 5.0           # walkway width
	var boxes: Array[AABB] = []
	var levels := [0.0, -10.0, -20.0, -30.0]
	# the walls, 60 m tall, from the floor up
	for i in 4:
		var a := PI * 0.5 * i
		Kit.carved_wall(root, HS * 2.0 + 2.0, 60.0, Vector3(sin(a) * (HS + 0.8), -40.0, cos(a) * (HS + 0.8)), a + PI, sandstone, basalt, amber, rng)
	# the floor of the core
	Kit.slab(root, Vector3(HS * 2.0, 1.0, HS * 2.0), Vector3(0, -40.5, 0), paving, 0.03)
	# walkways: north (z −HS..−HS+B) at 0, east (x HS−B..HS) at −10, south at −20, west at −30; corners are lifts
	var walks := [
		{ "rect": Rect2(-HS + B, -HS, HS * 2.0 - 2.0 * B, B), "y": 0.0, "rail": [Vector3(-HS + B, 0, -HS + B), Vector3(HS - B, 0, -HS + B)] },
		{ "rect": Rect2(HS - B, -HS + B, B, HS * 2.0 - 2.0 * B), "y": -10.0, "rail": [Vector3(HS - B, -10, -HS + B), Vector3(HS - B, -10, HS - B)] },
		{ "rect": Rect2(-HS + B, HS - B, HS * 2.0 - 2.0 * B, B), "y": -20.0, "rail": [Vector3(-HS + B, -20, HS - B), Vector3(HS - B, -20, HS - B)] },
		{ "rect": Rect2(-HS, -HS + B, B, HS * 2.0 - 2.0 * B), "y": -30.0, "rail": [Vector3(-HS + B, -30, -HS + B), Vector3(-HS + B, -30, HS - B)] },
	]
	for w in walks:
		var r: Rect2 = w.rect
		var y: float = w.y
		# the walkway on corbels: a deck, a deep fascia under it and brackets into the wall
		Kit.slab(root, Vector3(r.size.x, 1.2, r.size.y), Vector3(r.get_center().x, y - 0.6, r.get_center().y), paving, 0.04)
		var fx: Vector3 = (w.rail[0] + w.rail[1]) * 0.5
		boxes.append(Kit.rail(root, w.rail[0], w.rail[1], 1.0, basalt, cyan))
		for k in 5:
			var t := (k + 0.5) / 5.0
			var at: Vector3 = (w.rail[0] as Vector3).lerp(w.rail[1], t)
			var out := (Vector3(at.x, 0, at.z) - Vector3(fx.x, 0, fx.z)).normalized()
			Kit.slab(root, Vector3(1.0, 3.0, 1.0), Vector3(at.x + sign(r.get_center().x) * 0.0, y - 2.6, at.z), basalt, 0.08)
	# lifts at the corners: NE (0 → −10), SE (−10 → −20), SW (−20 → −30), NW (−30 → −40, locked until the anchors break)
	var lifts := []
	var corners := [Vector2(HS - B * 0.5, -HS + B * 0.5), Vector2(HS - B * 0.5, HS - B * 0.5), Vector2(-HS + B * 0.5, HS - B * 0.5), Vector2(-HS + B * 0.5, -HS + B * 0.5)]
	for i in 4:
		var c: Vector2 = corners[i]
		var top: float = levels[i]
		var bot: float = top - 10.0
		var deck := Node3D.new()
		deck.position = Vector3(c.x, top, c.y)
		deck.name = "Lift%d" % i
		root.add_child(deck)
		Kit.slab(deck, Vector3(B - 0.3, 0.8, B - 0.3), Vector3(0, -0.4, 0), basalt, 0.08)
		var edge := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = B * 0.42
		tm.outer_radius = B * 0.46
		tm.rings = 48
		tm.ring_segments = 4
		edge.mesh = tm
		edge.material_override = cyan
		edge.position.y = 0.03
		edge.name = "Edge"
		deck.add_child(edge)
		# the lift's guide rails up the corner
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var gx: float = c.x + q.x * (B * 0.5 + 0.1)
			var gz: float = c.y + q.y * (B * 0.5 + 0.1)
			if absf(gx) > HS - 0.3 or absf(gz) > HS - 0.3:
				Kit.slab(root, Vector3(0.3, 12.0, 0.3), Vector3(gx, bot + 4.0, gz), basalt, 0.04)
		lifts.append({ "node": deck, "rect": Rect2(c.x - B * 0.5, c.y - B * 0.5, B, B), "top": top, "bot": bot, "y": top, "dir": -1.0, "wait": 2.0, "locked": i == 3 })
	# the anchor locks: a clamp of black stone round a burning core, on the east and west walkways
	var anchors := []
	for a in [Vector3(HS - B * 0.5, -10.0, 0.0), Vector3(-HS + B * 0.5, -30.0, 0.0)]:
		var n := Node3D.new()
		n.position = a + Vector3(signf(a.x) * 1.4, 0, 0)
		root.add_child(n)
		Kit.slab(n, Vector3(1.6, 4.0, 3.6), Vector3(0, 2.0, 0), basalt, 0.12)
		Kit.slab(n, Vector3(2.0, 0.8, 4.2), Vector3(0, 4.2, 0), sandstone, 0.1)
		var core := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 0.7
		cs.height = 1.4
		core.mesh = cs
		core.material_override = red
		core.position = Vector3(-signf(a.x) * 0.9, 2.2, 0)
		n.add_child(core)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.35, 0.2)
		o.light_energy = 2.2
		o.omni_range = 8.0
		o.position = core.position
		n.add_child(o)
		boxes.append(AABB(n.position - Vector3(0.8, 0, 1.8) + Vector3(0, 0, 0), Vector3(1.6, 4.4, 3.6)))
		anchors.append({ "at": a, "core": core, "light": o, "node": n })
	# the exit: a sealed door in the south wall at the floor
	var door := Kit.seal_gate(root, Vector3(0, -34.5, HS + 0.3), PI, 4.0, sandstone, basalt, amber)
	door.name = "CoreDoor"
	# rubble on the floor and the walkways, shafts of light down the middle
	Kit.rubble(root, Vector3(0, -40.0, 0), 9.0, 26, sandstone, rng, 1.4)
	for w in walks:
		Kit.rubble(root, Vector3((w.rect as Rect2).get_center().x, w.y, (w.rect as Rect2).get_center().y), 1.6, 5, basalt, rng, 0.7)
	Kit.light_shaft(root, Vector3(2.0, 22.0, -1.0), Vector3(-1.0, -40.0, 1.5), 5.0, 6.5, Color(1.0, 0.8, 0.5), 0.12)
	Kit.dust(root, Vector3(0, -12.0, 0), Vector3(10.0, 26.0, 10.0), Color(0.9, 0.85, 0.75, 0.6), 420)
	_lights(root, Color(1.0, 0.78, 0.5), 3.8, Vector3(deg_to_rad(-84.0), deg_to_rad(-25.0), 0), Color(0.42, 0.58, 1.0), [
		[Vector3(0, -6.0, -HS + 2.5), Color(1.0, 0.66, 0.36), 2.2, 12.0], [Vector3(HS - 2.5, -16.0, 0), Color(1.0, 0.66, 0.36), 2.2, 12.0],
		[Vector3(0, -26.0, HS - 2.5), Color(1.0, 0.66, 0.36), 2.2, 12.0], [Vector3(-HS + 2.5, -36.0, 0), Color(1.0, 0.66, 0.36), 2.2, 12.0],
		[Vector3(0, -37.0, 0), Color(0.35, 0.8, 1.0), 2.5, 18.0]])
	var ground := func(x: float, z: float) -> float:
		for l in lifts:
			if (l.rect as Rect2).has_point(Vector2(x, z)):
				return float(l.y)
		for w in walks:
			if (w.rect as Rect2).has_point(Vector2(x, z)):
				return float(w.y)
		return -40.0
	boxes.append(AABB(Vector3(-HS, -41.0, -HS - 1.0), Vector3(HS * 2.0, 70.0, 0.6)))
	return {
		"root": root, "spawn": Vector3(-HS + B + 2.0, 0.0, -HS + B * 0.5), "floor": 0.0, "sea": -40.0, "ground": ground, "boxes": boxes,
		"floors": [], "bounds": Rect2(-HS + 0.3, -HS + 0.3, HS * 2.0 - 0.6, HS * 2.0 - 0.6), "lifts": lifts, "walks": walks,
		"anchors": anchors, "end": Vector3(-HS + B * 0.5, -40.0, -HS + B * 0.5), "bottom": -40.0,
		"env": { "sky_top": Color(0.1, 0.24, 0.58), "sky_horizon": Color(0.7, 0.6, 0.5), "ground": Color(0.12, 0.1, 0.08),
			"ambient": Color(0.22, 0.3, 0.5), "ambient_e": 0.7, "fog": Color(0.24, 0.3, 0.42), "fog_d": 0.006, "haze": Color(0.85, 0.66, 0.44) },
	}

## --- the boss arenas' look (owner, Dec 3: the boss rooms get the courses' treatment) ---------------------------------
## Nothing here is walked on or in the boss's way: the floor stays flat at y 0, everything else stands in the band between
## the ring of columns and the wall, up the walls or overhead.

## the arena floor as worn pavers (one merged mesh, a hair under y 0 — the floor is the set's ground): rings of slabs
## round the centre, chipped, cracked and settled ones among them
static func _arena_floor(root: Node3D, r: float, mat: Material, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 7 + 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)      # flat: each face its own normal (smoothed, the pavers' tops shaded in shards)
	var ring_w := 1.7
	var rr := 0.0
	var ring_i := 0
	while rr < r:
		var r0 := rr
		var r1 := minf(rr + ring_w, r)
		var mid := (r0 + r1) * 0.5
		var n := maxi(4, int(TAU * mid / 1.9))
		var off := rng.randf() * TAU
		for k in n:
			var a0 := off + TAU * k / n
			var a1 := off + TAU * (k + 1) / n
			# a paver: an annular block, a hair short of its neighbours, sunk a little or cracked across
			var gap := 0.03 / maxf(mid, 0.5)
			var sink := rng.randf_range(0.0, 0.03)
			var top := -0.01 - sink
			var parts := [[a0 + gap, a1 - gap]]
			if rng.randf() < 0.18:
				var am := lerpf(a0, a1, rng.randf_range(0.35, 0.65))
				parts = [[a0 + gap, am - gap * 1.5], [am + gap * 1.5, a1 - gap]]
			for pa in parts:
				_annulus(st, maxf(r0 + 0.02, 0.0), r1 - 0.02, pa[0], pa[1], top, top - 0.3)
		rr = r1
		ring_i += 1
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = "ArenaFloor"
	root.add_child(mi)

## one annular paver (inner r0, outer r1, angles a0..a1), top and sides, as triangles into `st` (each wound to face
## out: Godot's front faces run clockwise seen from the front)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)

static func _annulus(st: SurfaceTool, r0: float, r1: float, a0: float, a1: float, top: float, bottom: float) -> void:
	var seg := maxi(1, int((a1 - a0) * r1 / 0.6))
	var dn := Vector3(0, bottom - top, 0)
	for i in seg:
		var b0 := lerpf(a0, a1, float(i) / seg)
		var b1 := lerpf(a0, a1, float(i + 1) / seg)
		var p00 := Vector3(sin(b0) * r0, top, cos(b0) * r0)
		var p01 := Vector3(sin(b0) * r1, top, cos(b0) * r1)
		var p10 := Vector3(sin(b1) * r0, top, cos(b1) * r0)
		var p11 := Vector3(sin(b1) * r1, top, cos(b1) * r1)
		var bm := (b0 + b1) * 0.5
		var radial := Vector3(sin(bm), 0, cos(bm))
		_quad(st, p00, p01, p11, p10, Vector3.UP)
		_quad(st, p01, p11, p11 + dn, p01 + dn, radial)
		if r0 > 0.05:
			_quad(st, p00, p10, p10 + dn, p00 + dn, -radial)
	var e0a := Vector3(sin(a0) * r0, top, cos(a0) * r0)
	var e0b := Vector3(sin(a0) * r1, top, cos(a0) * r1)
	var e1a := Vector3(sin(a1) * r0, top, cos(a1) * r0)
	var e1b := Vector3(sin(a1) * r1, top, cos(a1) * r1)
	_quad(st, e0a, e0b, e0b + dn, e0a + dn, -Vector3(cos(a0), 0, -sin(a0)))
	_quad(st, e1a, e1b, e1b + dn, e1a + dn, Vector3(cos(a1), 0, -sin(a1)))

## round the arena: stepped buttresses at the wall's joints, a great voussoir arch over a dark recess at each quarter, a
## broken crown of beams reaching in overhead with wreckage hanging on chains, slabs and drums fallen against the wall
static func _arena_dress(root: Node3D, R: float, H: float, theme: String, wall: Material, trim: Material, accent: Material, glow: Material, key_col: Color, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 13 + 5
	var deep := trim
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var out := Vector3(sin(a), 0, cos(a))
		var foot := out * (R - 0.2)
		var depth := 1.7
		var y0 := 0.0
		for step in 3:
			var hgt: float = [13.0, 9.0, 7.0][step]
			var b := Kit.slab(root, Vector3(2.4 - step * 0.35, hgt, depth), foot - out * depth * 0.5 + Vector3(0, y0 + hgt * 0.5, 0), wall if step != 1 else trim, 0.1)
			b.rotation.y = a
			y0 += hgt
			depth -= 0.45
	# the quarter arches (between the anchors' quarters, over the wall)
	for q in 4:
		var a := TAU * q / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		var t := Vector3(cos(a), 0, -sin(a))
		var base := out * (R - 0.35)
		var span := 7.0
		var spring := 8.0
		var rec := Kit.slab(root, Vector3(span - 0.6, spring + span * 0.5, 0.4), base + Vector3(0, (spring + span * 0.5) * 0.5, 0), deep, 0.04)
		rec.rotation.y = a
		for sgn in [-1.0, 1.0]:
			var pier := Kit.slab(root, Vector3(1.2, spring, 1.2), base + t * sgn * (span * 0.5 + 0.2) - out * 0.4 + Vector3(0, spring * 0.5, 0), wall, 0.08)
			pier.rotation.y = a
		var rr := span * 0.5 + 0.2
		for k in 11:
			var th := PI * (k + 0.5) / 11.0
			var p: Vector3 = base - out * 0.4 + t * cos(th) * rr + Vector3(0, spring + 0.5 + sin(th) * rr, 0)
			var v := Kit.slab(root, Vector3(1.3, 1.0, 1.2), p, trim if k == 5 else wall, 0.05)
			v.basis = Basis(t, Vector3.UP, out) * Basis(Vector3(0, 0, 1), th - PI * 0.5)
		# a glyph line round the recess
		var gl := Kit.slab(root, Vector3(span - 1.2, 0.08, 0.05), base - out * 0.25 + Vector3(0, spring - 0.2, 0), accent, 0.0, 0.0, false)
		gl.rotation.y = a
	# the broken crown: beams from the wall's top reaching in, snapped short; chains down from some, wreckage on them
	for i in 10:
		var a := TAU * (i + 0.25) / 10.0 + rng.randf_range(-0.1, 0.1)
		var out := Vector3(sin(a), 0, cos(a))
		var reach := rng.randf_range(5.0, 9.0)
		var mid := out * (R - reach * 0.5)
		var beam := Kit.slab(root, Vector3(1.6, 1.4, reach), mid + Vector3(0, H - 0.5, 0), trim, 0.1)
		beam.rotation = Vector3(rng.randf_range(-0.06, 0.02), a, rng.randf_range(-0.03, 0.03))
		if i % 3 == 0:
			var tip := out * (R - reach + 0.6) + Vector3(0, H - 1.2, 0)
			var links := int(rng.randf_range(9.0, 15.0) / (0.55 * 0.92))
			var ch := MeshInstance3D.new()
			ch.mesh = _chain_mesh(links)
			ch.material_override = trim
			ch.position = tip - Vector3(0, links * 0.55 * 0.92, 0)
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ch)
			var wreck := Kit.slab(root, Vector3(2.4, 0.7, 1.6), ch.position - Vector3(0, 0.35, 0), wall, 0.08)
			wreck.rotation = Vector3(0.12, rng.randf() * TAU, -0.08)
	# fallen against the wall, in the outer band: slabs leaning, a drum on its side, rubble heaps
	for i in 6:
		var a := TAU * (i + 0.7) / 6.0 + rng.randf_range(-0.12, 0.12)
		var out := Vector3(sin(a), 0, cos(a))
		var lean := Kit.slab(root, Vector3(3.0, 5.0, 0.6), out * (R - 1.7) + Vector3(0, 2.2, 0), wall, 0.08)
		lean.rotation = Vector3(-0.38, a, rng.randf_range(-0.1, 0.1))
		Kit.rubble(root, out * (R - 2.2), 1.6, 5, trim, rng, 0.7)

## a round boss arena: floor `r` metres across under carved walls, a ring of columns, four anchors (pillars) at the
## quarters; `theme` picks the stone, the floor and the light
static func _arena(world: Node3D, name: String, theme: String, seed_n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var root := Node3D.new()
	root.name = name
	world.add_child(root)
	var R := 22.0
	var H := 26.0
	var wall: Material
	var trim: Material
	var floor_m: Material
	var glow: Material
	var accent: Material
	var key_col := Color(1.0, 0.78, 0.5)
	var env := {}
	match theme:
		"ice":
			wall = Kit.ice(Color(0.6, 0.8, 0.95))
			trim = Kit.stone(Color(0.42, 0.48, 0.56), 2.0, 0.6)
			floor_m = Kit.ice(Color(0.4, 0.56, 0.72))
			glow = Kit.glyph(Color(0.5, 0.85, 1.0), 2.4)
			accent = Kit.glyph(Color(1.0, 0.55, 0.25), 2.6)
			key_col = Color(0.75, 0.85, 1.0)
			env = { "sky_top": Color(0.06, 0.12, 0.3), "sky_horizon": Color(0.5, 0.62, 0.78), "ground": Color(0.1, 0.12, 0.16),
				"ambient": Color(0.35, 0.48, 0.7), "ambient_e": 0.75, "fog": Color(0.55, 0.66, 0.8), "fog_d": 0.012, "haze": Color(0.7, 0.8, 1.0) }
		"temple":
			wall = Kit.stone(Color(0.42, 0.5, 0.44), 3.0, 0.9, -1.0)
			trim = Kit.stone(Color(0.2, 0.24, 0.22), 2.0, 0.8, -1.0)
			floor_m = Kit.paving(Color(0.5, 0.56, 0.5), 4.0, 0.35, -1.0)
			glow = Kit.glyph(Color(0.45, 1.0, 0.8), 2.4)
			accent = Kit.glyph(Color(0.85, 0.6, 1.0), 2.6)
			key_col = Color(0.85, 0.95, 0.8)
			env = { "sky_top": Color(0.08, 0.16, 0.2), "sky_horizon": Color(0.4, 0.5, 0.45), "ground": Color(0.06, 0.08, 0.07),
				"ambient": Color(0.25, 0.4, 0.42), "ambient_e": 0.7, "fog": Color(0.24, 0.36, 0.34), "fog_d": 0.016, "haze": Color(0.6, 0.85, 0.7) }
		_:
			wall = Kit.stone(Color(0.78, 0.62, 0.45), 3.0)
			trim = Kit.stone(Color(0.22, 0.2, 0.2), 2.0, 0.78)
			floor_m = Kit.paving(Color(0.88, 0.76, 0.6), 4.0, 0.5)
			glow = Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
			accent = Kit.glyph(Color(1.0, 0.62, 0.25), 2.4)
			env = { "sky_top": Color(0.1, 0.24, 0.58), "sky_horizon": Color(0.75, 0.62, 0.5), "ground": Color(0.15, 0.12, 0.1),
				"ambient": Color(0.24, 0.32, 0.52), "ambient_e": 0.65, "fog": Color(0.28, 0.34, 0.46), "fog_d": 0.006, "haze": Color(0.85, 0.66, 0.44) }
	var boxes: Array[AABB] = []
	# the floor: rings of slabs round a raised centre (stone arenas: laid as worn pavers over the bed, Dec 3)
	if theme == "ice":
		Kit.slab(root, Vector3(R * 2.2, 1.0, R * 2.2), Vector3(0, -0.5, 0), floor_m, 0.03)
	else:
		Kit.slab(root, Vector3(R * 2.2, 1.0, R * 2.2), Vector3(0, -0.82, 0), trim, 0.03)
		# (its own paving: joints so far apart the masonry's grid doesn't lie over the pavers' rings)
		_arena_floor(root, R + 0.6, Kit.paving(Color(0.5, 0.56, 0.5) if theme == "temple" else Color(0.88, 0.76, 0.6), 80.0, 0.45, -1.0 if theme == "temple" else 0.0), seed_n)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 6.0
	rt.outer_radius = 6.15
	rt.rings = 96
	rt.ring_segments = 4
	ring.mesh = rt
	ring.material_override = glow
	ring.position.y = 0.02
	root.add_child(ring)
	for i in 12:
		var a := TAU * i / 12.0
		var w := 2.0 * R * tan(PI / 12.0) + 0.8
		Kit.carved_wall(root, w, H, Vector3(sin(a) * R, 0.0, cos(a) * R), a + PI, wall, trim, accent, rng)
		boxes.append(AABB(Vector3(sin(a) * (R + 0.4), 0, cos(a) * (R + 0.4)) - Vector3(3.6, 0, 3.6), Vector3(7.2, H, 7.2)))
	# the ring of columns, some broken
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var at := Vector3(sin(a) * (R - 4.0), 0, cos(a) * (R - 4.0))
		Kit.column(root, at, 1.0, H - 4.0, wall, trim, glow, rng.randf_range(6.0, 11.0) if i % 3 == 1 else 0.0)
		boxes.append(AABB(at - Vector3(1.5, 0, 1.5), Vector3(3.0, H, 3.0)))
	# four anchors at the quarters: obelisks with a core
	var anchors := []
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var at := Vector3(sin(a) * 12.0, 0, cos(a) * 12.0)
		Kit.slab(root, Vector3(2.4, 0.8, 2.4), at + Vector3(0, 0.4, 0), trim, 0.08)
		Kit.slab(root, Vector3(1.4, 6.0, 1.4), at + Vector3(0, 3.8, 0), wall, 0.1)
		var core := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 0.55
		cs.height = 1.1
		core.mesh = cs
		core.material_override = glow
		core.position = at + Vector3(0, 7.4, 0)
		root.add_child(core)
		boxes.append(AABB(at - Vector3(1.2, 0, 1.2), Vector3(2.4, 7.0, 2.4)))
		anchors.append({ "at": at, "core": core })
	Kit.rubble(root, Vector3.ZERO, R - 6.0, 22, trim, rng, 1.0)
	_arena_dress(root, R, H, theme, wall, trim, accent, glow, key_col, seed_n)
	Kit.light_shaft(root, Vector3(0, H + 8.0, 0), Vector3(0, 0, 0), 6.0, 5.0, key_col, 0.18)
	Kit.dust(root, Vector3(0, 8.0, 0), Vector3(16.0, 8.0, 16.0), Color(key_col, 0.6), 300)
	var pts := []
	for i in 6:
		var a := TAU * i / 6.0
		pts.append([Vector3(sin(a) * (R - 3.0), 4.0, cos(a) * (R - 3.0)), Color(1.0, 0.62, 0.32) if theme != "ice" else Color(0.5, 0.8, 1.0), 2.0, 12.0])
	_lights(root, key_col, 2.4 if theme == "ice" else 3.6, Vector3(deg_to_rad(-74.0), deg_to_rad(-30.0), 0), Color(0.42, 0.58, 1.0), pts)
	_probe(root, Vector3(R * 2.0, H, R * 2.0), Vector3(0, H * 0.5, 0))
	return {
		"root": root, "spawn": Vector3(0, 0, R - 6.0), "floor": 0.0, "sea": 0.0, "boxes": boxes,
		"floors": [Rect2(-R, -R, R * 2.0, R * 2.0)], "bounds": Rect2(-R + 2.0, -R + 2.0, R * 2.0 - 4.0, R * 2.0 - 4.0),
		"anchors": anchors, "boss_at": Vector3(0, 0, -8.0), "end": Vector3.ZERO, "env": env, "R": R,
	}

## Sunken Arcology Vaults · the Buried Index: the Archive Guardian's hall
static func buried_index(world: Node3D) -> Dictionary:
	var d := _arena(world, "BuriedIndex", "sand", 8841)
	var sand := Kit.sand(Color(0.9, 0.74, 0.52))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8842
	for i in 8:
		var a := TAU * (i + 0.3) / 8.0
		Kit.drift(d.root, Vector3(sin(a) * 17.0, 0.0, cos(a) * 17.0), rng.randf_range(5.0, 9.0), 3.0, rng.randf_range(0.6, 1.4), a, sand)
	return d

## Glacial Crevasse Network · The Last Heatline: a crevasse 80 m long between walls of blue ice, a path of packed snow down
## its floor; four thermal vents along it (iron grates over a red glow) must be woken in order, the cold eating at you
## between them
static func heatline(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9113
	var root := Node3D.new()
	root.name = "Heatline"
	world.add_child(root)
	var ice := Kit.ice(Color(0.6, 0.8, 0.95))
	var iron := Kit.stone(Color(0.22, 0.22, 0.24), 1.5, 0.6)
	var snow := Kit.paving(Color(0.9, 0.94, 1.0), 3.0, 0.7)
	var ember := Kit.glyph(Color(1.0, 0.45, 0.15), 3.0)
	var L := 80.0
	var boxes: Array[AABB] = []
	Kit.slab(root, Vector3(14.0, 1.0, L + 10.0), Vector3(0, -0.5, -L * 0.5), snow, 0.03)
	# the crevasse walls: leaning slabs of ice in two staggered rows, taller further in
	for sd in [-1.0, 1.0]:
		var z := 4.0
		while z > -L - 4.0:
			var w := rng.randf_range(5.0, 9.0)
			var h := rng.randf_range(16.0, 30.0)
			var sl := Kit.slab(root, Vector3(rng.randf_range(3.0, 6.0), h, w), Vector3(sd * rng.randf_range(7.5, 9.0), h * 0.5 - 1.0, z - w * 0.5), ice, 0.4)
			sl.rotation.z = -sd * rng.randf_range(0.05, 0.22)
			sl.rotation.y = rng.randf_range(-0.12, 0.12)
			z -= w * 0.85
		boxes.append(AABB(Vector3(sd * 6.5 - (0.0 if sd > 0 else 1.0), 0, -L - 6.0), Vector3(1.0, 30.0, L + 12.0)))
	# ice bridges across overhead, snow drifts and fallen blocks
	for k in 4:
		var b := Kit.slab(root, Vector3(18.0, 2.0, 3.0), Vector3(0, rng.randf_range(16.0, 22.0), -10.0 - k * 18.0), ice, 0.5)
		b.rotation.z = rng.randf_range(-0.12, 0.12)
	for k in 10:
		Kit.drift(root, Vector3((-1.0 if k % 2 == 0 else 1.0) * rng.randf_range(4.0, 5.5), 0.0, -rng.randf_range(2.0, L)), rng.randf_range(4.0, 8.0), 2.5, rng.randf_range(0.5, 1.3), rng.randf_range(-0.3, 0.3), snow)
	Kit.rubble(root, Vector3(0, 0, -L * 0.5), 5.0, 20, ice, rng, 1.2)
	# the vents
	var vents := []
	for k in 4:
		var at := Vector3((-1.0 if k % 2 == 0 else 1.0) * 2.5, 0.0, -12.0 - k * 18.0)
		Kit.slab(root, Vector3(3.6, 0.5, 3.6), at + Vector3(0, 0.25, 0), iron, 0.08)
		for q in 4:
			Kit.slab(root, Vector3(0.18, 0.08, 3.0), at + Vector3(-1.2 + q * 0.8, 0.52, 0), iron, 0.0)
		var glow := MeshInstance3D.new()
		var gq := PlaneMesh.new()
		gq.size = Vector2(3.0, 3.0)
		glow.mesh = gq
		glow.material_override = Kit.glyph(Color(0.25, 0.3, 0.4), 0.8)
		glow.position = at + Vector3(0, 0.46, 0)
		root.add_child(glow)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.5, 0.2)
		o.light_energy = 0.0
		o.omni_range = 10.0
		o.position = at + Vector3(0, 1.5, 0)
		root.add_child(o)
		vents.append({ "at": at, "glow": glow, "light": o })
	var exit := Kit.seal_gate(root, Vector3(0, 6.0, -L - 2.0), 0.0, 4.5, iron, iron, ember)
	exit.name = "HeatGate"
	Kit.dust(root, Vector3(0, 6.0, -L * 0.5), Vector3(6.0, 6.0, L * 0.5), Color(0.95, 0.97, 1.0, 0.8), 500)   # snowfall
	_lights(root, Color(0.75, 0.85, 1.0), 2.6, Vector3(deg_to_rad(-70.0), deg_to_rad(15.0), 0), Color(0.5, 0.62, 0.9), [])
	return {
		"root": root, "spawn": Vector3(0, 0, 2.0), "floor": 0.0, "sea": 0.0, "boxes": boxes,
		"floors": [Rect2(-7.0, -L - 5.0, 14.0, L + 10.0)], "bounds": Rect2(-5.6, -L - 1.0, 11.2, L + 4.0), "vents": vents, "end": Vector3(0, 0, -L + 1.0),
		"env": { "sky_top": Color(0.06, 0.12, 0.3), "sky_horizon": Color(0.55, 0.66, 0.8), "ground": Color(0.1, 0.12, 0.16),
			"ambient": Color(0.38, 0.5, 0.72), "ambient_e": 0.75, "fog": Color(0.62, 0.72, 0.85), "fog_d": 0.014, "haze": Color(0.8, 0.88, 1.0) },
	}

## Glacial Crevasse Network · Absolute Zero: Rimeheart's frozen hall, cold vents at the quarters
static func absolute_zero(world: Node3D) -> Dictionary:
	return _arena(world, "AbsoluteZero", "ice", 9220)

## Sunken Temple of Echoes · What the Temple Remembers: a drowned nave; four switch pedestals on islands of stone
## in shallow glowing water; a memory plays the order they were pressed in, long ago
static func temple_memory(world: Node3D) -> Dictionary:
	var d := _arena(world, "TempleMemory", "temple", 9551)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(44.0, 44.0)
	wm.subdivide_width = 32
	wm.subdivide_depth = 32
	water.mesh = wm
	water.material_override = Kit.data_water(Color(0.3, 0.9, 0.7), 0.0)
	water.position.y = 0.08
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(water)
	var stone := Kit.stone(Color(0.42, 0.5, 0.44), 3.0, 0.9)
	var switches := []
	for i in 4:
		var a := TAU * i / 4.0
		var at := Vector3(sin(a) * 9.0, 0.0, cos(a) * 9.0)
		Kit.slab(d.root, Vector3(4.0, 0.6, 4.0), at + Vector3(0, 0.3, 0), stone, 0.08)
		var top := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 1.1
		tm.bottom_radius = 1.2
		tm.height = 0.25
		tm.radial_segments = 32
		top.mesh = tm
		top.material_override = Kit.stone(Color(0.3, 0.36, 0.33), 1.0, 0.7)
		top.position = at + Vector3(0, 0.72, 0)
		d.root.add_child(top)
		switches.append({ "at": at, "top": top })
	d.switches = switches
	return d

## Sunken Temple of Echoes · Drowned Procession: a flooded hall crossed on stepping stones — 7 rows of 4 — to the far
## stair; one stone a row is safe, the rest sink. An echo walks the safe path a beat ahead of you.
static func drowned_procession(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9662
	var root := Node3D.new()
	root.name = "DrownedProcession"
	world.add_child(root)
	var stone := Kit.stone(Color(0.42, 0.5, 0.44), 3.0, 0.9, -1.2)
	var dark := Kit.stone(Color(0.2, 0.24, 0.22), 2.0, 0.8, -1.2)
	var floor_m := Kit.paving(Color(0.5, 0.56, 0.5), 4.0, 0.4, -1.2)
	var glow := Kit.glyph(Color(0.45, 1.0, 0.8), 2.4)
	var accent := Kit.glyph(Color(0.85, 0.6, 1.0), 2.4)
	var L := 44.0
	var W := 22.0
	var boxes: Array[AABB] = []
	Kit.slab(root, Vector3(W, 1.0, L + 16.0), Vector3(0, -1.7, -L * 0.5), dark, 0.03)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(W, L + 16.0)
	wm.subdivide_width = 24
	wm.subdivide_depth = 48
	water.mesh = wm
	water.material_override = Kit.data_water(Color(0.3, 0.9, 0.7), 0.0)
	water.position = Vector3(0, -0.5, -L * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	for sd in [-1.0, 1.0]:
		Kit.carved_wall(root, L + 16.0, 22.0, Vector3(sd * W * 0.5, -1.2, -L * 0.5), -sd * PI * 0.5, stone, dark, accent, rng)
		boxes.append(AABB(Vector3(sd * W * 0.5 - (1.0 if sd > 0 else 0.0), -2.0, -L - 8.0), Vector3(1.0, 24.0, L + 16.0)))
	# the near and far landings
	Kit.slab(root, Vector3(W - 2.0, 1.4, 6.0), Vector3(0, -0.7, 3.0), floor_m, 0.06)
	Kit.slab(root, Vector3(W - 2.0, 1.4, 8.0), Vector3(0, -0.7, -L - 4.0), floor_m, 0.06)
	var exit := Kit.seal_gate(root, Vector3(0, 5.0, -L - 7.5), 0.0, 4.0, stone, dark, glow)
	exit.name = "ProcessionGate"
	# the stones: 7 rows of 4; the safe path wanders one column at a time
	var rows := []
	var col := rng.randi_range(0, 3)
	for r in 7:
		var z := -3.0 - r * 5.5
		var safe := col
		var stones := []
		for c in 4:
			var at := Vector3(-6.3 + c * 4.2, 0.0, z)
			var st := Kit.slab(root, Vector3(2.8, 1.6, 2.8), at + Vector3(0, -0.8, 0), stone, 0.12)
			stones.append({ "at": at, "node": st, "sunk": false, "t": -1.0 })
		rows.append({ "z": z, "safe": safe, "stones": stones })
		col = clampi(col + rng.randi_range(-1, 1), 0, 3)
	# an echo: a figure of light that walks the path
	var echo := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	echo.mesh = cm
	echo.material_override = Kit.glyph(Color(0.6, 1.0, 0.9), 2.2)
	echo.position = Vector3(0, 0.9, 1.0)
	echo.name = "Echo"
	root.add_child(echo)
	Kit.dust(root, Vector3(0, 4.0, -L * 0.5), Vector3(9.0, 4.0, L * 0.5), Color(0.7, 1.0, 0.85, 0.6), 300)
	_lights(root, Color(0.85, 0.95, 0.8), 2.8, Vector3(deg_to_rad(-68.0), deg_to_rad(20.0), 0), Color(0.4, 0.6, 0.9), [
		[Vector3(0, 3.0, -8.0), Color(0.4, 1.0, 0.8), 2.0, 14.0], [Vector3(0, 3.0, -24.0), Color(0.4, 1.0, 0.8), 2.0, 14.0], [Vector3(0, 3.0, -40.0), Color(0.4, 1.0, 0.8), 2.0, 14.0]])
	var ground := func(x: float, z: float) -> float:
		if z > -0.2 or z < -L - 0.2:
			return 0.0
		for row in rows:
			if absf(z - float(row.z)) < 1.45:
				for stn in row.stones:
					if absf(x - (stn.at as Vector3).x) < 1.45:
						return -1.2 if stn.sunk else 0.0
		return -1.2
	return {
		"root": root, "spawn": Vector3(0, 0, 3.0), "floor": 0.0, "sea": -1.2, "ground": ground, "boxes": boxes,
		"floors": [], "bounds": Rect2(-W * 0.5 + 1.2, -L - 7.0, W - 2.4, L + 13.0), "rows": rows, "echo": echo, "end": Vector3(0, 0, -L - 3.0),
		"env": { "sky_top": Color(0.08, 0.16, 0.2), "sky_horizon": Color(0.4, 0.5, 0.45), "ground": Color(0.06, 0.08, 0.07),
			"ambient": Color(0.25, 0.4, 0.42), "ambient_e": 0.7, "fog": Color(0.24, 0.36, 0.34), "fog_d": 0.016, "haze": Color(0.6, 0.85, 0.7) },
	}

## Sunken Temple of Echoes · Before and After: the Antiphon's sanctum
static func antiphon_sanctum(world: Node3D) -> Dictionary:
	var d := _arena(world, "AntiphonSanctum", "temple", 9773)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(44.0, 44.0)
	water.mesh = wm
	water.material_override = Kit.data_water(Color(0.3, 0.9, 0.7), 0.0)
	water.position.y = 0.05
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(water)
	return d

## --- the lands' looks (owner, Dec 1: "Should be more than three dungeons") ---------------------------------------------
## A dungeon in another land reuses a set's architecture and turns it to that land: `retheme` swaps the stone's colours
## (light stone → wall, dark → trim, paving → floor, what settles on the tops), the glyph light (cool → glyph, warm →
## accent), the water, the falling sand, the dust, every light, and adds the land's own dressing; `env` replaces the set's.
const THEMES := {
	"neon": {   # Neon City · the Blackout Stacks: a dead data centre under the neon, dark composite and wet black floors
		"wall": Color(0.2, 0.21, 0.26), "trim": Color(0.08, 0.08, 0.11), "floor": Color(0.16, 0.17, 0.21), "floor_rough": 0.18, "top": Color(0.2, 0.22, 0.3),
		"glyph": Color(0.95, 0.25, 0.85), "accent": Color(0.2, 0.9, 1.0), "water": Color(0.25, 0.6, 1.0), "grid": 1.2, "fall": Color(0.4, 0.7, 1.0),
		"sun": Color(0.55, 0.45, 1.0), "sun_e": 0.5, "warm": Color(0.95, 0.3, 0.85), "cool": Color(0.25, 0.85, 1.0), "dust": Color(0.8, 0.5, 1.0, 0.5), "shaft": 0.3,
		"env": { "sky_top": Color(0.03, 0.02, 0.08), "sky_horizon": Color(0.2, 0.08, 0.25), "ground": Color(0.02, 0.02, 0.04),
			"ambient": Color(0.3, 0.22, 0.5), "ambient_e": 0.75, "fog": Color(0.18, 0.1, 0.28), "fog_d": 0.012, "haze": Color(0.9, 0.3, 0.9) },
		"extras": "neon" },
	"root": {   # Verdant Forest · the Rootvault: a seed vault swallowed by the forest, mossed stone, roots through everything
		"wall": Color(0.46, 0.5, 0.38), "trim": Color(0.24, 0.2, 0.15), "floor": Color(0.42, 0.44, 0.34), "floor_rough": 0.8, "top": Color(0.28, 0.48, 0.16),
		"glyph": Color(0.5, 1.0, 0.45), "accent": Color(1.0, 0.82, 0.35), "water": Color(0.3, 0.6, 0.25), "grid": 0.0, "fall": Color(0.55, 0.75, 0.4),
		"sun": Color(1.0, 0.92, 0.65), "sun_e": 1.0, "warm": Color(1.0, 0.85, 0.45), "cool": Color(0.45, 1.0, 0.55), "dust": Color(0.75, 1.0, 0.5, 0.7), "shaft": 1.3,
		"ice": "bark",
		"env": { "sky_top": Color(0.12, 0.3, 0.45), "sky_horizon": Color(0.6, 0.72, 0.5), "ground": Color(0.08, 0.1, 0.05),
			"ambient": Color(0.36, 0.4, 0.42), "ambient_e": 0.6, "fog": Color(0.36, 0.42, 0.4), "fog_d": 0.01, "haze": Color(1.0, 0.92, 0.65) },
		"extras": "roots", "soil": true },
	"deep": {   # Thalassia · the Pressure Halls: a research complex on the sea floor, cast concrete and steel, sea at the doors
		"wall": Color(0.5, 0.56, 0.58), "trim": Color(0.16, 0.2, 0.24), "floor": Color(0.42, 0.48, 0.5), "floor_rough": 0.35, "top": Color(0.3, 0.45, 0.42),
		"glyph": Color(0.2, 0.95, 0.85), "accent": Color(1.0, 0.75, 0.3), "water": Color(0.1, 0.55, 0.65), "grid": 0.0, "fall": Color(0.45, 0.75, 0.85),
		"sun": Color(0.45, 0.85, 0.95), "sun_e": 0.7, "warm": Color(1.0, 0.75, 0.4), "cool": Color(0.2, 0.9, 0.9), "dust": Color(0.6, 0.95, 1.0, 0.6), "shaft": 0.35,
		"env": { "sky_top": Color(0.0, 0.12, 0.2), "sky_horizon": Color(0.05, 0.32, 0.4), "ground": Color(0.0, 0.05, 0.08),
			"ambient": Color(0.15, 0.4, 0.48), "ambient_e": 0.8, "fog": Color(0.05, 0.3, 0.38), "fog_d": 0.022, "haze": Color(0.3, 0.9, 1.0) },
		"extras": "pipes" },
	"cinder": { # the Ember lands · the Cinder Forge: a foundry sunk into a volcano, black basalt, magma in every low place
		"wall": Color(0.3, 0.26, 0.24), "trim": Color(0.1, 0.09, 0.09), "floor": Color(0.26, 0.23, 0.22), "floor_rough": 0.85, "top": Color(0.32, 0.3, 0.3),
		"glyph": Color(1.0, 0.5, 0.15), "accent": Color(1.0, 0.25, 0.1), "water": Color(1.0, 0.35, 0.08), "grid": 0.0, "fall": Color(1.0, 0.45, 0.12),
		"sun": Color(1.0, 0.55, 0.3), "sun_e": 0.8, "warm": Color(1.0, 0.45, 0.15), "cool": Color(1.0, 0.6, 0.3), "dust": Color(1.0, 0.5, 0.15, 0.8), "shaft": 0.6,
		"ice": "lava",
		"env": { "sky_top": Color(0.12, 0.03, 0.02), "sky_horizon": Color(0.5, 0.15, 0.05), "ground": Color(0.05, 0.02, 0.02),
			"ambient": Color(0.45, 0.22, 0.15), "ambient_e": 0.7, "fog": Color(0.3, 0.1, 0.05), "fog_d": 0.014, "haze": Color(1.0, 0.45, 0.15) },
		"extras": "embers", "soil": true },
	"storm": {  # Skyhaven · the Stormspire: a ruin hanging in a storm, pale wind-scoured stone, violet lightning
		"wall": Color(0.58, 0.6, 0.66), "trim": Color(0.24, 0.26, 0.34), "floor": Color(0.5, 0.52, 0.58), "floor_rough": 0.55, "top": Color(0.85, 0.88, 0.95),
		"glyph": Color(0.65, 0.5, 1.0), "accent": Color(0.4, 0.85, 1.0), "water": Color(0.75, 0.78, 0.9), "grid": 0.0, "fall": Color(0.85, 0.88, 1.0),
		"sun": Color(0.8, 0.82, 1.0), "sun_e": 0.9, "warm": Color(0.75, 0.6, 1.0), "cool": Color(0.45, 0.8, 1.0), "dust": Color(0.9, 0.92, 1.0, 0.7), "shaft": 1.0,
		"env": { "sky_top": Color(0.1, 0.1, 0.22), "sky_horizon": Color(0.45, 0.45, 0.6), "ground": Color(0.15, 0.15, 0.2),
			"ambient": Color(0.32, 0.34, 0.5), "ambient_e": 0.55, "fog": Color(0.3, 0.32, 0.46), "fog_d": 0.009, "haze": Color(0.8, 0.75, 1.0) },
		"extras": "storm" },
}

static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.55 + c.b * 0.15

## turns a built set to the land `theme`
static func retheme(d: Dictionary, theme: String) -> void:
	if not THEMES.has(theme):
		return
	var th: Dictionary = THEMES[theme]
	var swap := {}
	var nodes: Array = (d.root as Node).find_children("*", "", true, false)
	nodes.append(d.root)
	for n in nodes:
		if n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			if g.material_override:
				var mo := g.material_override
				if mo is BaseMaterial3D and (mo as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not th.get("soil", false):
					g.visible = false     # sand drifts and heaps: no sand in this land
					continue
				g.material_override = _swap_mat(mo, th, swap)
			if n is GPUParticles3D:
				var q = (n as GPUParticles3D).draw_pass_1
				if q and q.material is StandardMaterial3D:
					var m := (q.material as StandardMaterial3D).duplicate() as StandardMaterial3D
					m.albedo_color = th.dust
					q = q.duplicate()
					q.material = m
					(n as GPUParticles3D).draw_pass_1 = q
		elif n is Light3D:
			var l := n as Light3D
			if n is DirectionalLight3D and (n as DirectionalLight3D).shadow_enabled:
				l.light_color = th.sun
				l.light_energy *= float(th.sun_e)
			else:
				l.light_color = th.warm if l.light_color.r > l.light_color.b else th.cool
	var was: Dictionary = d.env
	d.env = th.env
	if was.has("fog_h"):
		# a traversal course keeps its drowned fall in any land
		d.env = (th.env as Dictionary).duplicate()
		d.env.fog_h = was.fog_h
		d.env.fog_hd = was.fog_hd
	match String(th.extras):
		"neon":
			_neon_dressing(d, th)
		"roots":
			_root_dressing(d, th)
		"pipes":
			_pipe_dressing(d, th)
		"embers":
			_ember_dressing(d, th)
		"storm":
			_storm_dressing(d, th)

static func _swap_mat(m: Material, th: Dictionary, swap: Dictionary) -> Material:
	if swap.has(m):
		return swap[m]
	var out := m
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var code := sm.shader.code if sm.shader else ""
		if code.find("uniform float course") >= 0:          # masonry
			var tint: Color = sm.get_shader_parameter("tint")
			var sand_amt: float = sm.get_shader_parameter("sand_amt")
			var is_floor := absf(sand_amt - 0.35) < 0.01
			var to: Color = th.floor if is_floor else (th.wall if _lum(tint) > 0.4 else th.trim)
			out = Kit.masonry(to, sm.get_shader_parameter("course"), sm.get_shader_parameter("block"), float(th.floor_rough) if is_floor else sm.get_shader_parameter("rough"),
				sm.get_shader_parameter("ground"), sand_amt, sm.get_shader_parameter("bump"), th.top)
		elif code.find("cracks(") >= 0:                    # ice: the land's own rock (bark, lava) or its stone
			var tint_i: Color = sm.get_shader_parameter("tint")
			if _lum(tint_i) < 0.55:
				# the darker ice is the arena floor: the land's floor stone
				out = Kit.masonry(th.floor, 1.0, 2.0, float(th.floor_rough), 0.0, 0.35, 0.7, th.top)
				swap[m] = out
				return out
			match String(th.get("ice", "")):
				"lava":
					out = Kit.lava_rock()
				"bark":
					out = Kit.masonry(th.wall, 1.8, 4.5, 0.9, 0.0, 0.8, 1.2, th.top)    # the canyon in mossed rock; the roots carry the bark
				_:
					out = Kit.masonry(th.wall, 1.4, 3.6, 0.85, 0.0, 0.55, 1.0, th.top)
		elif code.find("uniform float power") >= 0:          # glyph light
			var col: Color = sm.get_shader_parameter("col")
			var power: float = sm.get_shader_parameter("power")
			if _lum(col) < 0.3:
				out = m
			else:
				out = Kit.glyph(th.glyph if col.b > col.r else th.accent, power)
		elif code.find("grid_amt") >= 0:                    # water / data flood
			out = Kit.data_water(th.water, float(th.grid))
		elif code.find("uniform float strength") >= 0:      # a light shaft
			out = Kit.shaft_mat(th.sun, float(sm.get_shader_parameter("strength")) * float(th.shaft))
		elif code.find("TIME * 2.2") >= 0:                  # falling sand
			out = Kit.sandfall_mat(th.fall)
	elif m is BaseMaterial3D and (m as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:   # the sand surfaces
		var b := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		b.albedo_color = th.top if String(th.extras) != "embers" else Color(0.12, 0.1, 0.1)
		out = b
	swap[m] = out
	return out

## the set's footprint, for dressing along its edges
static func _edges(d: Dictionary) -> Rect2:
	return d.get("bounds", Rect2(-20, -20, 40, 40))

static func _neon_dressing(d: Dictionary, th: Dictionary) -> void:
	# tall neon tubes on the walls (bare light, no signs), cable bundles and status panels low down
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var r := _edges(d)
	var root: Node3D = d.root
	var base_y: float = float(d.get("floor", 0.0))
	for k in 16:
		var side := k % 4
		var t := rng.randf()
		var at := Vector3()
		match side:
			0: at = Vector3(r.position.x - 0.3, 0, lerpf(r.position.y, r.end.y, t))
			1: at = Vector3(r.end.x + 0.3, 0, lerpf(r.position.y, r.end.y, t))
			2: at = Vector3(lerpf(r.position.x, r.end.x, t), 0, r.position.y - 0.3)
			_: at = Vector3(lerpf(r.position.x, r.end.x, t), 0, r.end.y + 0.3)
		var tube := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.06
		cm.height = rng.randf_range(3.0, 7.0)
		cm.radial_segments = 8
		tube.mesh = cm
		tube.material_override = Kit.glyph(th.glyph if k % 3 != 0 else th.accent, 4.0)
		tube.position = at + Vector3(0, base_y + 2.0 + cm.height * 0.5, 0)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tube)
	Kit.dust(root, Vector3(r.get_center().x, base_y + 4.0, r.get_center().y), Vector3(r.size.x * 0.5, 4.0, r.size.y * 0.5), Color(0.6, 0.8, 1.0, 0.4), 160)

static func _root_dressing(d: Dictionary, th: Dictionary) -> void:
	# roots: great bark limbs arching over and running along the floor, glowing seed pods hanging off them
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var r := _edges(d)
	var root: Node3D = d.root
	var base_y: float = float(d.get("floor", 0.0))
	var bark := Kit.masonry(Color(0.32, 0.24, 0.17), 3.0, 9.0, 0.92, 0.0, 0.5, 2.2, th.top)
	var pod := Kit.glyph(th.glyph, 3.0)
	for k in 9:
		var a := Vector3(rng.randf_range(r.position.x, r.end.x), base_y + rng.randf_range(6.0, 14.0), rng.randf_range(r.position.y, r.end.y))
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.1), rng.randf_range(-1, 1)).normalized()
		var rad := rng.randf_range(0.6, 1.4)
		var p := a
		for seg in 6:
			var nxt := p + dir * rng.randf_range(2.5, 4.0)
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = rad * 0.85
			cm.bottom_radius = rad
			cm.height = p.distance_to(nxt)
			cm.radial_segments = 12
			cyl.mesh = cm
			cyl.material_override = bark
			root.add_child(cyl)
			cyl.position = (p + nxt) * 0.5
			var up := (nxt - p).normalized()
			var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
			cyl.basis = Basis(side, up, side.cross(up)).orthonormalized()
			if rng.randf() < 0.4:
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.25
				sm.height = 0.5
				s.mesh = sm
				s.material_override = pod
				s.position = nxt + Vector3(0, -rad - 0.4, 0)
				root.add_child(s)
			p = nxt
			rad *= 0.82
			dir = (dir + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.35, 0.15), rng.randf_range(-0.4, 0.4))).normalized()
	Kit.dust(root, Vector3(r.get_center().x, base_y + 3.0, r.get_center().y), Vector3(r.size.x * 0.5, 3.0, r.size.y * 0.5), Color(0.6, 1.0, 0.4, 0.8), 240)

static func _pipe_dressing(d: Dictionary, th: Dictionary) -> void:
	# pressure pipes along the walls with valve wheels, a slow rise of bubbles in the light
	var r := _edges(d)
	var root: Node3D = d.root
	var base_y: float = float(d.get("floor", 0.0))
	var steel := Kit.masonry(Color(0.32, 0.36, 0.38), 0.4, 12.0, 0.35, base_y, 0.2, 0.4, th.top)
	for side in 4:
		for lane in 2:
			var y := base_y + 1.2 + lane * 1.1
			var a: Vector3
			var b: Vector3
			match side:
				0: a = Vector3(r.position.x - 0.2, y, r.position.y); b = Vector3(r.position.x - 0.2, y, r.end.y)
				1: a = Vector3(r.end.x + 0.2, y, r.position.y); b = Vector3(r.end.x + 0.2, y, r.end.y)
				2: a = Vector3(r.position.x, y, r.position.y - 0.2); b = Vector3(r.end.x, y, r.position.y - 0.2)
				_: a = Vector3(r.position.x, y, r.end.y + 0.2); b = Vector3(r.end.x, y, r.end.y + 0.2)
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.22
			cm.height = a.distance_to(b)
			cm.radial_segments = 12
			cyl.mesh = cm
			cyl.material_override = steel
			root.add_child(cyl)
			cyl.position = (a + b) * 0.5
			cyl.rotation = Vector3(PI * 0.5, 0, 0) if side < 2 else Vector3(0, 0, PI * 0.5)
	var bubbles := Kit.dust(root, Vector3(r.get_center().x, base_y + 4.0, r.get_center().y), Vector3(r.size.x * 0.5, 4.0, r.size.y * 0.5), Color(0.7, 1.0, 1.0, 0.7), 260)
	if bubbles:
		(bubbles.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.25, 0)

static func _ember_dressing(d: Dictionary, th: Dictionary) -> void:
	# magma: a burning sea in the low ground where the set has one, embers rising, a red glow up the walls
	var r := _edges(d)
	var root: Node3D = d.root
	var base_y: float = float(d.get("floor", 0.0))
	var sea_y: float = float(d.get("sea", base_y))
	var lava := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size.x + 20.0, r.size.y + 20.0)
	lava.mesh = pm
	lava.material_override = Kit.data_water(Color(1.0, 0.38, 0.08), 0.0)
	lava.position = Vector3(r.get_center().x, minf(sea_y, base_y) - 0.6, r.get_center().y)
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lava)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.4, 0.12)
	glow.light_energy = 3.0
	glow.omni_range = maxf(r.size.x, r.size.y)
	glow.position = lava.position + Vector3(0, 1.5, 0)
	root.add_child(glow)
	var embers := Kit.dust(root, Vector3(r.get_center().x, base_y + 3.0, r.get_center().y), Vector3(r.size.x * 0.5, 3.0, r.size.y * 0.5), Color(1.0, 0.5, 0.12, 0.9), 320)
	if embers:
		(embers.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.4, 0)

static func _storm_dressing(d: Dictionary, th: Dictionary) -> void:
	# the storm: a cloud sea far below, wind-driven rain streaks, lightning flaring the sky every few seconds
	var r := _edges(d)
	var root: Node3D = d.root
	var base_y: float = float(d.get("floor", 0.0))
	var clouds := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400.0, 400.0)
	clouds.mesh = pm
	clouds.material_override = Kit.data_water(Color(0.6, 0.6, 0.75), 0.0)
	clouds.position = Vector3(r.get_center().x, base_y - 30.0, r.get_center().y)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(clouds)
	var rain := Kit.dust(root, Vector3(r.get_center().x, base_y + 8.0, r.get_center().y), Vector3(r.size.x * 0.6, 8.0, r.size.y * 0.6), Color(0.8, 0.85, 1.0, 0.5), 500)
	if rain:
		var pmat := rain.process_material as ParticleProcessMaterial
		pmat.gravity = Vector3(1.5, -9.0, 0.5)
		pmat.initial_velocity_min = 4.0
		pmat.initial_velocity_max = 7.0
		rain.lifetime = 2.0
		rain.preprocess = 2.0
	var bolt := OmniLight3D.new()
	bolt.light_color = Color(0.75, 0.65, 1.0)
	bolt.omni_range = 120.0
	bolt.position = Vector3(r.get_center().x, base_y + 40.0, r.get_center().y)
	root.add_child(bolt)
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	var an := Animation.new()
	an.length = 7.0
	an.loop_mode = Animation.LOOP_LINEAR
	var t := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(t, NodePath(String(ap.get_path_to(bolt)) + ":light_energy"))
	for kv in [[0.0, 0.0], [4.9, 0.0], [5.0, 9.0], [5.12, 0.5], [5.25, 7.0], [5.5, 0.0], [7.0, 0.0]]:
		an.track_insert_key(t, kv[0], kv[1])
	var lib := AnimationLibrary.new()
	lib.add_animation("flash", an)
	ap.add_animation_library("", lib)
	ap.autoplay = "flash"
	ap.play("flash")

## --- traversal courses (owner, Dec 1: "climbing mantle jumping to get around … falls and hidden paths that lead to extra
## loot or dead-end, no direct route to the dungeon bosses") -----------------------------------------------------------
## A great broken hall over a fall, crossed on ruins: slabs, broken column tops, ledges to mantle, stairs of ledges to
## climb, gaps to jump, low walls to vault, narrow beams. Every step is sized from the operator's own movement
## (operator_player.gd): a running jump clears ~2.3 m, a sprinting one ~3 m, a mantle tops 2.35 m, a vault 1.3 m — the
## course keeps inside JUMP_RUN / JUMP_SPRINT / UP_MAX with room to spare. Checkpoints every few steps; a fall below the
## course puts you back on the last one. Side paths branch off unseen — over an edge, round a pillar — and end in a
## hidden cache (loot) or a dead end. The course's far gate is the only way on to the boss.
const JUMP_RUN := 1.45       # edge-to-edge gap taken at a run
const JUMP_SPRINT := 1.9     # … at a sprint (a sprinting jump clears ~3 m: kept well short)
const UP_MIN := 1.2
const UP_MAX := 2.0          # a mantle tops 2.35 m from the ground
const DROP_MAX := 3.4
const PIT := -30.0

## build a course for `seed_n`; a seed whose course comes out short (boxed in) or without its two caches and a dead end
## is thrown away and the next one tried, so every dungeon gets a full course.
## the course's stone by land: sand (the default), ice, temple
const COURSE_LOOK := {
	"sand": { "stone": Color(0.78, 0.62, 0.45), "dark": Color(0.24, 0.21, 0.2), "pave": Color(0.86, 0.76, 0.62), "sun": Color(1.0, 0.78, 0.5),
		"env": { "sky_top": Color(0.1, 0.24, 0.58), "sky_horizon": Color(0.75, 0.62, 0.5), "ground": Color(0.08, 0.07, 0.06),
			"ambient": Color(0.24, 0.32, 0.52), "ambient_e": 0.38, "fog": Color(0.16, 0.18, 0.26), "fog_d": 0.016, "haze": Color(0.85, 0.66, 0.44), "fog_h": -5.0, "fog_hd": 0.22 } },
	"ice": { "stone": Color(0.66, 0.74, 0.84), "dark": Color(0.18, 0.22, 0.3), "pave": Color(0.8, 0.86, 0.92), "sun": Color(0.78, 0.88, 1.0),
		"env": { "sky_top": Color(0.08, 0.16, 0.36), "sky_horizon": Color(0.6, 0.72, 0.86), "ground": Color(0.06, 0.08, 0.1),
			"ambient": Color(0.3, 0.4, 0.6), "ambient_e": 0.42, "fog": Color(0.2, 0.26, 0.36), "fog_d": 0.018, "haze": Color(0.7, 0.8, 0.95), "fog_h": -5.0, "fog_hd": 0.22 } },
	"temple": { "stone": Color(0.56, 0.6, 0.5), "dark": Color(0.18, 0.21, 0.18), "pave": Color(0.66, 0.68, 0.58), "sun": Color(0.9, 0.86, 0.62),
		"env": { "sky_top": Color(0.08, 0.16, 0.2), "sky_horizon": Color(0.5, 0.6, 0.5), "ground": Color(0.05, 0.07, 0.06),
			"ambient": Color(0.22, 0.34, 0.36), "ambient_e": 0.38, "fog": Color(0.13, 0.19, 0.18), "fog_d": 0.02, "haze": Color(0.6, 0.7, 0.55), "fog_h": -5.0, "fog_hd": 0.22 } },
}

static func traverse(world: Node3D, seed_n := 1, look := "sand") -> Dictionary:
	var d := {}
	for k in 40:
		d = _traverse_try(world, seed_n * 97 + k, look)
		var kinds: Array = d.caches.map(func(c): return c.kind)
		if d.steps >= 20 and d.gate_ok and kinds.count("loot") >= 2 and kinds.count("dead_end") >= 1:
			return d
		(d.root as Node).free()
	return _traverse_try(world, seed_n * 97, look)

static func _traverse_try(world: Node3D, seed_n: int, look := "sand") -> Dictionary:
	var lk: Dictionary = COURSE_LOOK.get(look, COURSE_LOOK.sand)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var root := Node3D.new()
	root.name = "Traverse"
	world.add_child(root)
	var stone := Kit.stone(lk.stone, 3.0, 0.88, PIT)
	var dark := Kit.stone(lk.dark, 2.0, 0.8, PIT)
	var paving := Kit.paving(lk.pave, 4.0, 0.55)
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.4)
	var HALF := 40.0
	var boxes: Array[AABB] = []
	var plats: Array = []      # every platform: { c: top centre, h: half size (x, z), kind, path: "main" | branch id }
	var main: Array = []       # the main path in order (indexes into plats)
	var landings: Array = []   # Rect2 + y: checkpoints (and where enemies can stand)
	var caches: Array = []
	var lights := []
	# does a new top-box (with HEADROOM above it and a slab under it) clear everything placed so far?
	# (a broken column's drum runs PILLAR_DRUM down into the dark: nothing may sit in its way)
	var free := func(c: Vector3, h: Vector2, skip := -1, thick := 1.6) -> bool:
		var nb := AABB(Vector3(c.x - h.x - 0.9, c.y - thick - 0.6, c.z - h.y - 0.9), Vector3(h.x * 2.0 + 1.8, thick + 0.6 + 3.2, h.y * 2.0 + 1.8))
		if absf(c.x) + h.x > HALF - 3.0 or absf(c.z) + h.y > HALF - 3.0:
			return false
		for qi in plats.size():
			if qi == skip:
				continue
			var q: Dictionary = plats[qi]
			var qc: Vector3 = q.c
			var qh: Vector2 = q.h
			var qt: float = q.get("thick", 1.6)
			var qb := AABB(Vector3(qc.x - qh.x, qc.y - qt - 0.6, qc.z - qh.y), Vector3(qh.x * 2.0, qt + 0.6 + 3.2, qh.y * 2.0))
			if nb.intersects(qb):
				return false
		return true
	var add := func(c: Vector3, h: Vector2, kind: String, path: String, mat: Material) -> int:
		var thick := 1.6
		if kind == "pillar":
			# a broken column top: the drum goes down into the dark
			thick = 14.0
		# (built as broken architecture once the whole course stands: _dress_course)
		boxes.append(AABB(Vector3(c.x - h.x, c.y - thick, c.z - h.y), Vector3(h.x * 2.0, thick, h.y * 2.0)))
		plats.append({ "c": c, "h": h, "kind": kind, "path": path, "thick": thick, "box": boxes.size() - 1 })
		return plats.size() - 1
	# the start: a wide landing at the hall's south end
	var start := Vector3(0, 0, HALF - 9.0)
	add.call(start, Vector2(4.0, 4.0), "landing", "main", paving)
	main.append(0)
	landings.append({ "rect": Rect2(start.x - 4.0, start.z - 4.0, 8.0, 8.0), "y": 0.0 })
	var dirs := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	var di := 0
	var cur := 0
	var steps := 0
	var kinds := ["gap", "gap", "up", "climb", "drop", "pillars", "vault", "beam", "gap", "up"]
	var branches := 0
	var last_branch := 0
	var since_cp := 0
	var guard := 0
	while steps < 24 and guard < 400:
		guard += 1
		var c0: Vector3 = plats[cur].c
		var h0: Vector2 = plats[cur].h
		# turn now and then (never straight back), and away from the walls
		if rng.randf() < 0.3:
			di = (di + (1 if rng.randf() < 0.5 else 3)) % 4
		var d: Vector3 = dirs[di]
		var kind: String = kinds[rng.randi() % kinds.size()]
		# keep the course between the fall and the roof
		if c0.y > 9.0 and kind in ["up", "climb"]:
			kind = "drop"
		elif c0.y < -7.0 and kind == "drop":
			kind = "up"
		if since_cp >= 5:
			kind = "checkpoint"
		var placed: Array = []      # [centre, half, kind]
		var along := func(c: Vector3, h: Vector2) -> float: return absf(h.x) if absf(d.x) > 0.5 else absf(h.y)
		var lateral := Vector3(-d.z, 0, d.x)
		match kind:
			"gap":
				var hn := Vector2(rng.randf_range(1.8, 2.4), rng.randf_range(1.8, 2.4))
				var g := rng.randf_range(0.9, JUMP_SPRINT if rng.randf() < 0.4 else JUMP_RUN)
				var c: Vector3 = c0 + d * (along.call(c0, h0) + g + along.call(c0, hn)) + lateral * rng.randf_range(-0.6, 0.6)
				c.y = c0.y + rng.randf_range(-0.25, 0.25)
				placed.append([c, hn, "slab"])
			"up":
				var hn := Vector2(rng.randf_range(1.8, 2.3), rng.randf_range(1.8, 2.3))
				var c: Vector3 = c0 + d * (along.call(c0, h0) + along.call(c0, hn) + 0.05)
				c.y = c0.y + rng.randf_range(UP_MIN, UP_MAX)
				placed.append([c, hn, "slab"])
			"climb":
				var c := c0
				var h := h0
				for k in 3:
					var hn := Vector2(1.7, 1.7)
					c = c + d * (along.call(c, h) + along.call(c, hn) + 0.05)
					c.y += rng.randf_range(UP_MIN, UP_MAX)
					placed.append([c, hn, "ledge"])
					h = hn
			"drop":
				var hn := Vector2(rng.randf_range(2.0, 2.6), rng.randf_range(2.0, 2.6))
				var c: Vector3 = c0 + d * (along.call(c0, h0) + rng.randf_range(0.4, 1.2) + along.call(c0, hn))
				c.y = c0.y - rng.randf_range(1.5, DROP_MAX)
				placed.append([c, hn, "slab"])
			"pillars":
				var c := c0
				var h := h0
				for k in 3:
					var hn := Vector2(1.2, 1.2)      # a broken column top: room to land a run and stop on it
					c = c + d * (along.call(c, h) + rng.randf_range(0.8, 1.1) + along.call(c, hn))
					c.y = c0.y + rng.randf_range(-0.1, 0.15)    # one top to the next within a step's height
					placed.append([c, hn, "pillar"])
					h = hn
				var hl := Vector2(2.2, 2.2)
				c = c + d * (along.call(c, h) + rng.randf_range(0.8, 1.1) + along.call(c, hl))
				placed.append([c, hl, "slab"])
			"vault":
				var hn := Vector2(2.2, 2.2) + Vector2(absf(d.x), absf(d.z)) * 1.6
				var c: Vector3 = c0 + d * (along.call(c0, h0) + 0.05 + along.call(c0, hn))
				c.y = c0.y
				placed.append([c, hn, "vault"])
			"beam":
				var hn := Vector2(0.55, 0.55) + Vector2(absf(d.x), absf(d.z)) * 2.6
				var c: Vector3 = c0 + d * (along.call(c0, h0) + 0.05 + along.call(c0, hn))
				c.y = c0.y
				placed.append([c, hn, "beam"])
				var he := Vector2(2.0, 2.0)
				placed.append([c + d * (along.call(c, hn) + 0.05 + 2.0), he, "slab"])
			"checkpoint":
				var hn := Vector2(3.2, 3.2)
				var c: Vector3 = c0 + d * (along.call(c0, h0) + rng.randf_range(1.0, JUMP_RUN) + along.call(c0, hn))
				c.y = c0.y
				placed.append([c, hn, "landing"])
		var ok := true
		for pc in placed:
			if not free.call(pc[0], pc[1], cur, 14.0 if pc[2] == "pillar" else 1.6):
				ok = false
				break
		if not ok:
			di = (di + 1) % 4
			continue
		var seg_start := cur
		for pc in placed:
			var mat: Material = paving if pc[2] == "landing" else (dark if pc[2] in ["pillar", "beam"] else stone)
			cur = add.call(pc[0], pc[1], pc[2], "main", mat)
			main.append(cur)
			plats[cur].seg = kind
			plats[cur].from = seg_start
		if kind == "vault":
			# the low wall across the middle of the long slab
			var vc: Vector3 = plats[cur].c
			var vh: Vector2 = plats[cur].h
			var wsize := Vector3(0.6, 1.0, vh.y * 2.0) if absf(d.x) > 0.5 else Vector3(vh.x * 2.0, 1.0, 0.6)
			plats[cur].wall = wsize
			boxes.append(AABB(vc - Vector3(wsize.x * 0.5, 0, wsize.z * 0.5), wsize))
		if kind == "checkpoint":
			var lc: Vector3 = plats[cur].c
			landings.append({ "rect": Rect2(lc.x - 3.2, lc.z - 3.2, 6.4, 6.4), "y": lc.y })
			since_cp = 0
		else:
			since_cp += 1
		steps += 1
		# a hidden side path off this step: over the edge and down, away from the main line
		if branches < 3 and steps >= 3 and steps - last_branch >= 3 and plats[cur].kind in ["slab", "landing", "ledge"]:
			if _branch(rng, cur, plats, dirs, di, free, add, caches, root, dark, amber, branches):
				branches += 1
				last_branch = steps
	# the far gate: a wide landing and a sealed door standing on it
	var cl: Vector3 = plats[cur].c
	var hl: Vector2 = plats[cur].h
	var dd: Vector3 = dirs[di]
	var gate_c := cl + dd * ((hl.x if absf(dd.x) > 0.5 else hl.y) + 1.2 + 4.0)
	gate_c.y = cl.y
	var gate_ok: bool = free.call(gate_c, Vector2(4.0, 4.0), cur)
	if not gate_ok:
		for k in 4:
			dd = dirs[k]
			gate_c = cl + dd * ((hl.x if absf(dd.x) > 0.5 else hl.y) + 1.2 + 4.0)
			gate_c.y = cl.y
			if free.call(gate_c, Vector2(4.0, 4.0), cur):
				gate_ok = true
				break
	var gi: int = add.call(gate_c, Vector2(4.0, 4.0), "landing", "main", paving)
	plats[gi].seg = "gap"
	plats[gi].from = cur
	main.append(gi)
	landings.append({ "rect": Rect2(gate_c.x - 4.0, gate_c.z - 4.0, 8.0, 8.0), "y": gate_c.y })
	var gate := Kit.seal_gate(root, gate_c + dd * 3.6 + Vector3(0, 4.2, 0), atan2(-dd.x, -dd.z), 3.4, stone, dark, cyan)
	gate.name = "CourseGate"
	# the look (Dec 1, after the Destiny comparison): every top a piece of something that broke — bridge spans with
	# their broken undersides, fluted column drums, fallen columns for beams, ashlar ledges, landings on chains — the hall
	# walls broken by giant arches and buttresses, the fall swallowed by fog, the light on the route
	var vrng := RandomNumberGenerator.new()
	vrng.seed = seed_n * 31 + 5
	var mats := { "stone": stone, "dark": dark, "pave": paving, "cyan": cyan, "amber": amber,
		"deep": Kit.stone(lk.dark.darkened(0.45), 2.0, 0.9, PIT) }
	_wear_tops(plats, boxes, main, vrng)
	_dress_course(root, plats, main, caches, mats, vrng)
	# lanterns on posts along the main path (every other step); the checkpoints lit cool and brighter; branches stay dark
	for k in range(0, main.size(), 2):
		var q: Dictionary = plats[main[k]]
		var pc: Vector3 = q.c
		var corner := pc + Vector3(q.h.x - 0.35, 0, q.h.y - 0.35)
		Kit.slab(root, Vector3(0.18, 0.95, 0.18), corner + Vector3(0, 0.475, 0), dark, 0.03)
		Kit.slab(root, Vector3(0.34, 0.1, 0.34), corner + Vector3(0, 0.98, 0), dark, 0.02)
		var flame := Kit.slab(root, Vector3(0.2, 0.26, 0.2), corner + Vector3(0, 1.16, 0), amber, 0.04, 0.0, false)
		flame.rotation.y = PI * 0.25
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.64, 0.34)
		o.light_energy = 1.5
		o.omni_range = 7.0
		o.position = corner + Vector3(0, 1.4, 0)
		root.add_child(o)
	for l in landings:
		var o := OmniLight3D.new()
		o.light_color = Color(0.4, 0.85, 1.0)
		o.light_energy = 1.8
		o.omni_range = 9.0
		o.position = Vector3((l.rect as Rect2).get_center().x, float(l.y) + 3.0, (l.rect as Rect2).get_center().y)
		root.add_child(o)
	# the hall: carved walls, broken by giant arches, stepped buttresses and the stubs of the bridge that fell; the bottom
	# of the fall far below in fog and dark; a broken roof with the sun through it
	for i in 4:
		var a := PI * 0.5 * i
		Kit.carved_wall(root, HALF * 2.0 + 2.0, 60.0, Vector3(sin(a) * (HALF + 0.8), PIT, cos(a) * (HALF + 0.8)), a + PI, stone, dark, amber, rng)
		_hall_wall(root, a, HALF, mats, vrng)
	# the old bridge's stubs, broken off the walls nearest the start and the gate, at their height
	_bridge_stub(root, start, HALF, plats, mats, vrng)
	_bridge_stub(root, gate_c, HALF, plats, mats, vrng)
	Kit.slab(root, Vector3(HALF * 2.0, 1.0, HALF * 2.0), Vector3(0, PIT - 0.5, 0), mats.deep, 0.05)
	Kit.rubble(root, Vector3(0, PIT, 0), HALF - 4.0, 40, dark, rng, 2.5)
	for k in 10:
		var b := Kit.slab(root, Vector3(HALF * 2.0 + 4.0, 2.4, 2.4), Vector3(0, 28.0, -HALF + 4.0 + k * 8.0), dark, 0.08)
		b.rotation.x = rng.randf_range(-0.05, 0.05)
		if rng.randf() < 0.35:
			b.queue_free()        # beams fallen away: the sun comes through in the gaps
	# no painted shafts here (fog lights additive cones up white): the real sun comes through the roof gaps
	var sun_rot := Vector3(deg_to_rad(-62.0), deg_to_rad(-35.0), 0)
	Kit.dust(root, Vector3(0, 4.0, 0), Vector3(HALF * 0.8, 14.0, HALF * 0.8), Color(1.0, 0.88, 0.7, 0.7), 500)
	_lights(root, lk.sun, 3.4, sun_rot, Color(0.42, 0.58, 1.0), [])
	var lowest := 0.0
	for q in plats:
		lowest = minf(lowest, (q.c as Vector3).y)
	# the ground is the bottom of the fall everywhere: every top on the course is a box (the operator stands on box tops),
	# so a landing overhead never lifts anyone up onto it
	var ground := func(_x: float, _z: float) -> float:
		return PIT
	# feet at a height: the highest box top under them that they could be standing on (a step above at most)
	var ground_below := func(x: float, z: float, y: float) -> float:
		var best := PIT
		for b: AABB in boxes:
			if x >= b.position.x and x <= b.end.x and z >= b.position.z and z <= b.end.z and b.end.y <= y + 0.4 and b.end.y > best:
				best = b.end.y
		return best
	return {
		"root": root, "spawn": start + Vector3(0, 0, 2.0), "floor": PIT, "sea": PIT, "ground": ground, "ground_below": ground_below, "boxes": boxes, "floors": [],
		"bounds": Rect2(-HALF + 0.6, -HALF + 0.6, HALF * 2.0 - 1.2, HALF * 2.0 - 1.2), "plats": plats, "main": main, "landings": landings,
		"caches": caches, "end": gate_c, "kill_y": maxf(lowest - 6.0, PIT + 1.5), "steps": steps, "gate_ok": gate_ok,
		"env": lk.env,
	}

# --- the course's look ---------------------------------------------------------------------------------------------
## every platform dressed as what it was before the fall. Nothing here touches the walkable tops (the boxes): the pieces
## sit on the same footprints, anything jagged hangs below the top edge.
static func _dress_course(root: Node3D, plats: Array, main: Array, caches: Array, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in plats.size():
		var q: Dictionary = plats[i]
		var c: Vector3 = q.c
		var h: Vector2 = q.h
		var room := _room_below(plats, i)
		match String(q.kind):
			"pillar":
				_column_top(root, c, h, float(q.thick), mats, rng)
			"beam":
				_fallen_column(root, c, h, mats, rng)
			"landing":
				_broken_span(root, c, h, mats.pave, mats, rng, room, true, q)
				_landing_chains(root, plats, i, mats)
			"ledge":
				_broken_span(root, c, h, mats.stone, mats, rng, minf(room, 2.6), false, q)
			_:
				_broken_span(root, c, h, mats.stone, mats, rng, room, false, q)
		if q.has("wall"):
			_parapet(root, c, q.wall, mats, rng)
	# the hidden paths: a faint warm glow down where a cache waits, a glyph chevron on the edge you'd jump from; the dead
	# end gets nothing (it looks like any other way down)
	for cc in caches:
		if cc.kind != "loot" or (cc.chain as Array).is_empty():
			continue
		var fq: Dictionary = plats[cc.from]
		var first: Dictionary = plats[cc.chain[0]]
		var fc: Vector3 = fq.c
		var dirv := Vector3(first.c.x - fc.x, 0, first.c.z - fc.z)
		var ax := Vector3(signf(dirv.x), 0, 0) if absf(dirv.x) > absf(dirv.z) else Vector3(0, 0, signf(dirv.z))
		var edge: float = fq.h.x if absf(ax.x) > 0.5 else fq.h.y
		var mark := Kit.slab(root, Vector3(0.7, 0.07, 0.06) if absf(ax.z) > 0.5 else Vector3(0.06, 0.07, 0.7), fc + ax * (edge + 0.02) + Vector3(0, -0.32, 0), mats.amber, 0.01, 0.0, false)
		mark.name = "CacheHint"
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.66, 0.32)
		o.light_energy = 0.55
		o.omni_range = 5.0
		o.position = (first.c as Vector3) + Vector3(0, 0.8, 0)
		root.add_child(o)

## the free fall under platform i before the next top below it (capped at 5 m): how deep its broken underside may hang
static func _room_below(plats: Array, i: int) -> float:
	var q: Dictionary = plats[i]
	var c: Vector3 = q.c
	var h: Vector2 = q.h
	var room := 5.0
	for j in plats.size():
		if j == i:
			continue
		var o: Dictionary = plats[j]
		var oc: Vector3 = o.c
		var oh: Vector2 = o.h
		if absf(oc.x - c.x) > h.x + oh.x + 0.6 or absf(oc.z - c.z) > h.y + oh.y + 0.6:
			continue
		if oc.y < c.y:
			room = minf(room, c.y - oc.y - 0.6)
		elif oc.y - float(o.get("thick", 1.6)) < c.y:
			room = minf(room, 1.6)     # a column drum beside it
	return maxf(room, 1.6)

## a span of the old bridge: a paved deck over a stone body, the break hanging under it in shrinking, skewed courses down
## to `room`, chunks snapped off its sides (below the top edge), and on a landing a carved rim with a glyph inlay
static func _broken_span(root: Node3D, c: Vector3, h: Vector2, deck: Material, mats: Dictionary, rng: RandomNumberGenerator, room: float, landing: bool, q: Dictionary = {}) -> void:
	var notch := _notch_rect(q)
	_deck(root, c, h, notch, deck, rng)
	for r in _rect_minus(Rect2(c.x - h.x + 0.07, c.z - h.y + 0.07, h.x * 2.0 - 0.14, h.y * 2.0 - 0.14), notch):
		Kit.slab(root, Vector3(r.size.x, 1.3, r.size.y), Vector3(r.get_center().x, c.y - 0.95, r.get_center().y), mats.stone, 0.1)
	for rb: AABB in q.get("rubble", []):
		_rubble_pile(root, rb, mats, rng)
	# the break: each course narrower and skewed, down into the dark
	var y := c.y - 1.6
	var f := 0.92
	var k := 0
	while y > c.y - room and k < 4:
		f -= rng.randf_range(0.12, 0.22)
		var ch := rng.randf_range(0.8, 1.3)
		var off := Vector3(rng.randf_range(-1.0, 1.0) * h.x * (1.0 - f) * 0.8, 0, rng.randf_range(-1.0, 1.0) * h.y * (1.0 - f) * 0.8)
		var b := Kit.slab(root, Vector3(h.x * 2.0 * f, ch, h.y * 2.0 * f), Vector3(c.x, y - ch * 0.5, c.z) + off, mats.dark if k % 2 == 0 else mats.stone, 0.12)
		b.rotation = Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.16, 0.16), rng.randf_range(-0.07, 0.07))
		y -= ch * 0.8
		k += 1
		if f < 0.35:
			break
	# snapped-off chunks on the sides, their tops a hand below the walking edge
	for side in 4:
		if rng.randf() > 0.65:
			continue
		var n := Vector3([1, -1, 0, 0][side], 0, [0, 0, 1, -1][side])
		var e: float = h.x if side < 2 else h.y
		var along: float = h.y if side < 2 else h.x
		for m in rng.randi_range(1, 2):
			var sz := Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.6, 1.3), rng.randf_range(0.8, 1.6))
			var lat := rng.randf_range(-along + 0.8, along - 0.8)
			var pos := c + n * (e + 0.05) + Vector3(n.z, 0, n.x) * lat + Vector3(0, -0.25 - sz.y * 0.5 - rng.randf_range(0.0, 0.5), 0)
			var b := Kit.slab(root, sz if side < 2 else Vector3(sz.z, sz.y, sz.x), pos, mats.stone, 0.08)
			b.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.2))
	if landing:
		# a raised carved rim inset round the deck, a glyph line in its edge (flush with the walking top)
		for side in 4:
			var n := Vector3([1, -1, 0, 0][side], 0, [0, 0, 1, -1][side])
			var e: float = h.x if side < 2 else h.y
			var along: float = h.y if side < 2 else h.x
			var sz := Vector3(0.24, 0.05, along * 2.0 - 0.8) if side < 2 else Vector3(along * 2.0 - 0.8, 0.05, 0.24)
			Kit.slab(root, sz, c + n * (e - 0.5) + Vector3(0, -0.02, 0), mats.cyan, 0.01, 0.0, false)

## a broken column standing up out of the fall: fluted drum, a glyph band, a square cap you land on, a chip off one corner
static func _column_top(root: Node3D, c: Vector3, h: Vector2, thick: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := minf(h.x, h.y) * 0.86
	var sh := MeshInstance3D.new()
	sh.mesh = Kit.fluted(r, thick - 0.75)
	sh.material_override = mats.stone
	sh.position = Vector3(c.x, c.y - thick, c.z)
	sh.rotation.y = rng.randf_range(0.0, TAU)
	root.add_child(sh)
	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 1.05
	cm.bottom_radius = r * 1.05
	cm.height = 0.5
	cm.radial_segments = 32
	collar.mesh = cm
	collar.material_override = mats.dark
	collar.position = Vector3(c.x, c.y - rng.randf_range(2.2, 3.4), c.z)
	root.add_child(collar)
	var line := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = r * 1.065
	lm.bottom_radius = r * 1.065
	lm.height = 0.07
	lm.radial_segments = 32
	lm.cap_top = false
	lm.cap_bottom = false
	line.mesh = lm
	line.material_override = mats.cyan
	line.position = collar.position
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line)
	# the capital: a flared course and the square abacus on top (the walking top)
	Kit.slab(root, Vector3(r * 2.1, 0.4, r * 2.1), c + Vector3(0, -0.6, 0), mats.dark, 0.08)
	Kit.slab(root, Vector3(h.x * 2.0, 0.42, h.y * 2.0), c + Vector3(0, -0.21, 0), mats.stone, 0.08)
	var cx := signf(rng.randf() - 0.5)
	var cz := signf(rng.randf() - 0.5)
	var chip := Kit.slab(root, Vector3(0.5, 0.35, 0.5), c + Vector3(cx * (h.x - 0.1), -0.5, cz * (h.y - 0.1)), mats.stone, 0.06)
	chip.rotation = Vector3(0.35, 0.6, 0.25)

## a column that fell across the gap: three drums end to end along the beam, the top of the drums the walking line,
## snapped ends
static func _fallen_column(root: Node3D, c: Vector3, h: Vector2, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var on_x := h.x > h.y
	var r := (h.y if on_x else h.x) * 1.05
	var length := (h.x if on_x else h.y) * 2.0
	var drum := length / 3.0
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = Kit.fluted(r, drum - 0.05)
		mi.material_override = mats.dark if k == 1 else mats.stone
		var s0 := -length * 0.5 + k * drum + 0.025
		if on_x:
			mi.rotation = Vector3(0, 0, -PI * 0.5)
			mi.position = Vector3(c.x + s0, c.y - r, c.z)
		else:
			mi.rotation = Vector3(PI * 0.5, 0, 0)
			mi.position = Vector3(c.x, c.y - r, c.z + s0)
		mi.rotate_object_local(Vector3.UP, rng.randf_range(0.0, TAU))
		root.add_child(mi)
	for e in [-1.0, 1.0]:
		var at := c + (Vector3(e * length * 0.5, -r * 1.1, 0) if on_x else Vector3(0, -r * 1.1, e * length * 0.5))
		var b := Kit.slab(root, Vector3(r * 1.5, r * 1.2, r * 1.5), at, mats.stone, 0.06)
		b.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.0, 1.0), rng.randf_range(-0.4, 0.4))

## the low wall across a vault slab: a broken parapet of three blocks and a coping, exactly the wall's box
static func _parapet(root: Node3D, c: Vector3, size: Vector3, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var across_x := size.x > size.z
	var w := size.x if across_x else size.z
	for k in 3:
		var off := -w * 0.5 + w / 6.0 + k * w / 3.0
		var bs := Vector3(w / 3.0 - 0.06, 0.84, size.z) if across_x else Vector3(size.x, 0.84, w / 3.0 - 0.06)
		var b := Kit.slab(root, bs, c + (Vector3(off, 0.42, 0) if across_x else Vector3(0, 0.42, off)), mats.dark, 0.05)
		b.rotation.y = rng.randf_range(-0.03, 0.03)
	Kit.slab(root, Vector3(size.x + 0.1, 0.16, size.z + 0.1), c + Vector3(0, 0.92, 0), mats.stone, 0.04)

## a checkpoint landing hangs from the roof on four chains (where nothing above is in the way)
static func _landing_chains(root: Node3D, plats: Array, i: int, mats: Dictionary) -> void:
	var q: Dictionary = plats[i]
	var c: Vector3 = q.c
	var h: Vector2 = q.h
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(c.x + sx * (h.x - 0.45), c.y, c.z + sz * (h.y - 0.45))
			var clear := true
			for j in plats.size():
				var o: Dictionary = plats[j]
				if j != i and (o.c as Vector3).y > c.y and absf(p.x - o.c.x) < o.h.x + 0.3 and absf(p.z - o.c.z) < o.h.y + 0.3:
					clear = false
			if not clear:
				continue
			Kit.slab(root, Vector3(0.36, 0.2, 0.36), p + Vector3(0, 0.1, 0), mats.dark, 0.04)
			var links := int((27.0 - c.y - 0.25) / (0.55 * 0.92))
			if links < 2:
				continue
			var ch := MeshInstance3D.new()
			ch.mesh = _chain_mesh(links)
			ch.material_override = mats.dark
			ch.position = p + Vector3(0, 0.25, 0)
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.name = "Chain"
			root.add_child(ch)

static var _chains := {}
## a hanging chain `links` long as one mesh: alternate links turned a quarter, each a flat open frame
static func _chain_mesh(links: int) -> ArrayMesh:
	if _chains.has(links):
		return _chains[links]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var step := 0.55 * 0.92
	for k in links:
		var y := k * step
		var turn := Basis(Vector3.UP, PI * 0.5 * (k % 2))
		# two uprights and two ends make the open link
		for part in [[Vector3(0.05, 0.55, 0.05), Vector3(-0.08, 0.275, 0)], [Vector3(0.05, 0.55, 0.05), Vector3(0.08, 0.275, 0)],
				[Vector3(0.21, 0.05, 0.05), Vector3(0, 0.025, 0)], [Vector3(0.21, 0.05, 0.05), Vector3(0, 0.525, 0)]]:
			bar.size = part[0]
			st.append_from(bar, 0, Transform3D(turn, turn * (part[1] as Vector3) + Vector3(0, y, 0)))
	st.generate_normals()
	var m := st.commit()
	_chains[links] = m
	return m

## one hall wall's architecture (`a`: the wall's angle round the hall): two giant arches with voussoirs over dark recesses,
## stepped buttresses between and at the ends; all of it within 2 m of the wall, clear of the course
static func _hall_wall(root: Node3D, a: float, half: float, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var out := Vector3(sin(a), 0, cos(a))          # toward the wall
	var t := Vector3(cos(a), 0, -sin(a))           # along it
	var face := half + 0.2
	for off in [-18.0, 18.0]:
		var base: Vector3 = out * face + t * off
		var span := 13.0
		var spring := 10.0 + rng.randf_range(-2.0, 2.0)
		# the recess: a dark panel set into the wall up to the arch's crown
		var rec := Kit.slab(root, Vector3(span - 1.0, spring - PIT + span * 0.5, 0.5), base - out * 0.15 + Vector3(0, (PIT + spring + span * 0.5) * 0.5, 0), mats.deep, 0.04)
		rec.rotation.y = a
		# piers
		for sgn in [-1.0, 1.0]:
			var pier := Kit.slab(root, Vector3(1.8, spring - PIT, 1.6), base + t * sgn * (span * 0.5 + 0.4) - out * 0.6 + Vector3(0, (spring + PIT) * 0.5, 0), mats.stone, 0.1)
			pier.rotation.y = a
			var cap := Kit.slab(root, Vector3(2.3, 0.6, 2.0), base + t * sgn * (span * 0.5 + 0.4) - out * 0.7 + Vector3(0, spring + 0.3, 0), mats.dark, 0.08)
			cap.rotation.y = a
		# the arch: 13 voussoirs round a half circle, a glyph keystone
		var rr := span * 0.5 + 0.4
		for k in 13:
			var th := PI * (k + 0.5) / 13.0
			var p: Vector3 = base - out * 0.6 + t * cos(th) * rr + Vector3(0, spring + 0.6 + sin(th) * rr, 0)
			var v := Kit.slab(root, Vector3(1.5, 1.15, 1.6), p, mats.dark if k == 6 else mats.stone, 0.06)
			v.basis = Basis(t, Vector3.UP, out) * Basis(Vector3(0, 0, 1), th - PI * 0.5)
	# buttresses: one at the middle, one near each corner, stepped back as they rise
	for off in [0.0, -half + 3.5, half - 3.5]:
		var foot: Vector3 = out * face + t * off
		var depth := 2.0
		var y0 := PIT
		for step in 3:
			var hgt: float = [34.0, 14.0, 10.0][step]
			var b := Kit.slab(root, Vector3(2.6 - step * 0.4, hgt, depth), foot - out * depth * 0.5 + Vector3(0, y0 + hgt * 0.5, 0), mats.stone if step != 1 else mats.dark, 0.1)
			b.rotation.y = a
			y0 += hgt
			depth -= 0.55
		# a broken top
		var top := Kit.slab(root, Vector3(1.6, 1.2, 0.9), foot - out * 0.45 + Vector3(0, y0 + 0.4, 0), mats.stone, 0.08)
		top.rotation = Vector3(0.2, a + 0.3, 0.15)

## the stub of the old bridge where it broke off the wall nearest `near`, at `near`'s height: a deck and its break
static func _bridge_stub(root: Node3D, near: Vector3, half: float, plats: Array, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var out := Vector3(signf(near.x), 0, 0) if absf(near.x) > absf(near.z) else Vector3(0, 0, signf(near.z))
	var t := Vector3(out.z, 0, out.x)
	var lat := near.dot(t)
	var reach := 2.0
	var c := out * (half - reach * 0.5) + t * lat + Vector3(0, near.y, 0)
	var size := Vector3(absf(t.x) * 6.0 + absf(out.x) * reach, 0, absf(t.z) * 6.0 + absf(out.z) * reach)
	var h := Vector2(size.x * 0.5, size.z * 0.5)
	for q in plats:
		if absf((q.c as Vector3).x - c.x) < q.h.x + h.x + 0.4 and absf((q.c as Vector3).z - c.z) < q.h.y + h.y + 0.4 and absf((q.c as Vector3).y - c.y) < 3.0:
			return     # the course runs close here: no stub
	_broken_span(root, c, h, mats.pave, mats, rng, 4.0, false)

## --- worn tops (Dec 1, owner: "Start" on broken-up walkable tops) ---------------------------------------------------
## Real damage to the walking surface, the collision following it: a corner broken clean away (the top's box split in two
## round the gap), rubble heaped in a corner (boxes low enough to step onto, STEP 0.35). Kept to the corners — the middle
## lines a run takes across a top stay whole — and off the start, the gate, vault slabs and the cache ends.
const NOTCH_MIN := 0.6
const NOTCH_MAX := 0.95
const RUBBLE_H := 0.28
static func _wear_tops(plats: Array, boxes: Array[AABB], main: Array, rng: RandomNumberGenerator) -> void:
	var keep := { main[0]: true, main[main.size() - 1]: true }
	for i in plats.size():
		var q: Dictionary = plats[i]
		var kind := String(q.kind)
		if not kind in ["slab", "landing", "ledge"] or keep.has(i):
			continue
		var c: Vector3 = q.c
		var h: Vector2 = q.h
		if minf(h.x, h.y) < 1.8:
			continue
		var corners := [Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]    # (+x, +z) holds the lantern post
		for k in 3:
			var j := rng.randi_range(k, 2)
			var tmp = corners[k]
			corners[k] = corners[j]
			corners[j] = tmp
		var used := 0
		if kind == "slab" and not q.has("wall") and String(q.path) == "main" and minf(h.x, h.y) >= 2.0 and rng.randf() < 0.5:
			var cn: Vector2 = corners[0]
			var n := rng.randf_range(NOTCH_MIN, NOTCH_MAX)
			var bi: int = q.box
			var b: AABB = boxes[bi]
			# the long piece: full width in x, short of the gap in z; the short piece: the gap's row in z, short of it in x
			var z_lo := b.position.z + (n if cn.y < 0.0 else 0.0)
			var a1 := AABB(Vector3(b.position.x, b.position.y, z_lo), Vector3(b.size.x, b.size.y, b.size.z - n))
			var z2 := b.end.z - n if cn.y > 0.0 else b.position.z
			var x2 := b.position.x + (n if cn.x < 0.0 else 0.0)
			var a2 := AABB(Vector3(x2, b.position.y, z2), Vector3(b.size.x - n, b.size.y, n))
			boxes[bi] = a1
			boxes.append(a2)
			q.notch = Vector3(cn.x, n, cn.y)
			used = 1
		var rub: Array = []
		var piles := rng.randi_range(0, 2 if kind == "landing" else 1)
		for k in piles:
			var cn: Vector2 = corners[used + k]
			var at := Vector2(c.x + cn.x * (h.x - 0.6), c.z + cn.y * (h.y - 0.6))
			for m in rng.randi_range(1, 3):
				var sz := Vector3(rng.randf_range(0.3, 0.62), rng.randf_range(0.1, RUBBLE_H), rng.randf_range(0.3, 0.62))
				var p := at + Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
				# inside the top and inside its corner (never nearer the middle than h - 1.0)
				p.x = clampf(p.x, c.x - h.x + sz.x * 0.5 + 0.05, c.x + h.x - sz.x * 0.5 - 0.05)
				p.y = clampf(p.y, c.z - h.y + sz.z * 0.5 + 0.05, c.z + h.y - sz.z * 0.5 - 0.05)
				if absf(p.x - c.x) - sz.x * 0.5 < h.x - 1.05 or absf(p.y - c.z) - sz.z * 0.5 < h.y - 1.05:
					continue
				var a := AABB(Vector3(p.x - sz.x * 0.5, c.y, p.y - sz.z * 0.5), sz)
				boxes.append(a)
				rub.append(a)
		q.rubble = rub

## the broken-away corner of a top as a rect in (x, z); empty when it has none
static func _notch_rect(q: Dictionary) -> Rect2:
	if not q.has("notch"):
		return Rect2()
	var nv: Vector3 = q.notch
	var c: Vector3 = q.c
	var h: Vector2 = q.h
	var n := nv.y
	var x0 := c.x + h.x - n if nv.x > 0.0 else c.x - h.x
	var z0 := c.z + h.y - n if nv.z > 0.0 else c.z - h.y
	return Rect2(x0, z0, n, n)

## `r` with `cut` taken out of it, as up to four rects
static func _rect_minus(r: Rect2, cut: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if cut.size == Vector2.ZERO or not r.intersects(cut):
		out.append(r)
		return out
	var i := r.intersection(cut)
	if i.position.y > r.position.y + 0.05:
		out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y - 0.05:
		out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
	if i.position.x > r.position.x + 0.05:
		out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
	if i.end.x < r.end.x - 0.05:
		out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out

## the walking surface: pavers laid in a grid as one mesh, each a hair below the top (never above it: the box is the
## floor), some cracked in two and settled, the outer ones chipped at the edge; none where the corner broke away
static func _deck(root: Node3D, c: Vector3, h: Vector2, notch: Rect2, mat: Material, rng: RandomNumberGenerator) -> void:
	var nx := maxi(2, roundi(h.x * 2.0 / 1.25))
	var nz := maxi(2, roundi(h.y * 2.0 / 1.25))
	var tw := h.x * 2.0 / nx
	var td := h.y * 2.0 / nz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in nx:
		for iz in nz:
			var r := Rect2(c.x - h.x + ix * tw + 0.025, c.z - h.y + iz * td + 0.025, tw - 0.05, td - 0.05)
			# chipped: an outer paver a little short of the edge
			if (ix == 0 or ix == nx - 1 or iz == 0 or iz == nz - 1) and rng.randf() < 0.3:
				var chip := rng.randf_range(0.06, 0.22)
				if ix == 0: r = r.grow_individual(-chip, 0, 0, 0)
				elif ix == nx - 1: r = r.grow_individual(0, 0, -chip, 0)
				elif iz == 0: r = r.grow_individual(0, -chip, 0, 0)
				else: r = r.grow_individual(0, 0, 0, -chip)
			var pieces: Array[Rect2] = []
			for pr in _rect_minus(r, notch):
				# cracked: split across, the halves settled a little apart
				if rng.randf() < 0.22 and pr.size.x > 0.5 and pr.size.y > 0.5:
					if rng.randf() < 0.5:
						var cut := pr.size.x * rng.randf_range(0.35, 0.65)
						pieces.append(Rect2(pr.position, Vector2(cut - 0.025, pr.size.y)))
						pieces.append(Rect2(pr.position + Vector2(cut + 0.025, 0), Vector2(pr.size.x - cut - 0.025, pr.size.y)))
					else:
						var cut := pr.size.y * rng.randf_range(0.35, 0.65)
						pieces.append(Rect2(pr.position, Vector2(pr.size.x, cut - 0.025)))
						pieces.append(Rect2(pr.position + Vector2(0, cut + 0.025), Vector2(pr.size.x, pr.size.y - cut - 0.025)))
				else:
					pieces.append(pr)
			for pc in pieces:
				if pc.size.x < 0.08 or pc.size.y < 0.08:
					continue
				var sink := rng.randf_range(0.0, 0.035)
				var tile := Kit.bevel_box(Vector3(pc.size.x, 0.32, pc.size.y), 0.035)
				var basis := Basis.from_euler(Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.012, 0.012)))
				st.append_from(tile, 0, Transform3D(basis, Vector3(pc.get_center().x, c.y - 0.16 - sink - 0.012, pc.get_center().y)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = "Deck"
	root.add_child(mi)

## a heap of fallen stone over the rubble box: two or three chunks turned every way, the box's height their top, pebbles
static func _rubble_pile(root: Node3D, rb: AABB, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr := rb.get_center()
	for k in rng.randi_range(2, 3):
		var sz := Vector3(rb.size.x * rng.randf_range(0.55, 0.95), rb.size.y * rng.randf_range(0.7, 1.0), rb.size.z * rng.randf_range(0.55, 0.95))
		var at := Vector3(ctr.x + rng.randf_range(-0.12, 0.12) * rb.size.x, rb.position.y + sz.y * 0.5, ctr.z + rng.randf_range(-0.12, 0.12) * rb.size.z)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.0, TAU), rng.randf_range(-0.25, 0.25)))
		st.append_from(Kit.bevel_box(sz, 0.05), 0, Transform3D(b, at))
	for k in 5:
		var ps := rng.randf_range(0.06, 0.13)
		var pa := Vector3(ctr.x + rng.randf_range(-0.6, 0.6) * rb.size.x, rb.position.y + ps * 0.4, ctr.z + rng.randf_range(-0.6, 0.6) * rb.size.z)
		st.append_from(Kit.bevel_box(Vector3(ps, ps * 0.8, ps * 1.1), 0.02), 0, Transform3D(Basis.from_euler(Vector3(0.3, rng.randf() * TAU, 0.2)), pa))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mats.stone
	mi.name = "Rubble"
	root.add_child(mi)

## a hidden side path: 2-4 steps off `from`, sideways and down (out of the main line's sight), ending in a cache (the
## first two) or a dead end. Its steps are kept short enough to climb back up the way you came.
static func _branch(rng: RandomNumberGenerator, fi: int, plats: Array, dirs: Array, di: int, free: Callable, add: Callable, caches: Array, root: Node3D, mat: Material, glow: Material, n: int) -> bool:
	var from: Dictionary = plats[fi]
	for side in [1, 3]:
		var d: Vector3 = dirs[(di + side) % 4]
		var c: Vector3 = from.c
		var h: Vector2 = from.h
		var chain: Array = []
		var ok := true
		for k in rng.randi_range(2, 4):
			var hn := Vector2(2.3, 2.3)
			var along_h: float = h.x if absf(d.x) > 0.5 else h.y
			var nc := c + d * (along_h + rng.randf_range(0.8, JUMP_RUN) + 2.3)
			nc.y = c.y - (rng.randf_range(1.2, 1.9) if k == 0 else rng.randf_range(-0.3, 0.6))
			if not free.call(nc, hn, fi if k == 0 else -1):
				ok = false
				break
			chain.append([nc, hn])
			c = nc
			h = hn
		if not ok or chain.is_empty():
			continue
		var idx: Array = []
		for pc in chain:
			idx.append(add.call(pc[0], pc[1], "slab", "branch%d" % n, mat))
		var end: Vector3 = chain[chain.size() - 1][0]
		if n < 2:
			# the cache: a stone chest with a faint glyph seam
			var chest := Node3D.new()
			chest.position = end
			root.add_child(chest)
			Kit.slab(chest, Vector3(1.4, 0.7, 0.9), Vector3(0, 0.35, 0), mat, 0.06)
			Kit.slab(chest, Vector3(1.5, 0.22, 1.0), Vector3(0, 0.81, 0), mat, 0.05)
			var seam := MeshInstance3D.new()
			var sq := BoxMesh.new()
			sq.size = Vector3(1.52, 0.05, 1.02)
			seam.mesh = sq
			seam.material_override = glow
			seam.position.y = 0.7
			seam.name = "Seam"
			chest.add_child(seam)
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.7, 0.35)
			o.light_energy = 0.8
			o.omni_range = 4.0
			o.position = Vector3(0, 1.2, 0)
			chest.add_child(o)
			caches.append({ "at": end, "node": chest, "taken": false, "t": 0.0, "kind": "loot", "from": fi, "chain": idx })
		else:
			caches.append({ "at": end, "node": null, "taken": true, "t": 0.0, "kind": "dead_end", "from": fi, "chain": idx })
		return true
	return false

## --- the passage between encounters (owner, Dec 3 "next" — walking a dungeon end to end, Destiny-style, instead of a
## cut between stages): a descending hall in the dungeon's stone — a landing, a long stair down, a mid landing with the
## encounter's chest in an alcove, a second stair, the last landing and the sealed door on to the next encounter; arches
## overhead, torches, a glyph line along the floor's edge. Walked on the ground (stepped heights, each step ≤ 0.32).
const PASSAGE_STEP := 0.32
const PASSAGE_RUN := 0.8
static func passage(world: Node3D, seed_n := 1, look := "sand") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 53 + 11
	var lk: Dictionary = COURSE_LOOK.get(look, COURSE_LOOK.sand)
	var root := Node3D.new()
	root.name = "Passage"
	world.add_child(root)
	var low := -14.0
	var stone := Kit.stone(lk.stone, 2.4, 0.88, low)
	var dark := Kit.stone(lk.dark, 2.0, 0.8, low)
	var pave := Kit.paving(lk.pave, 3.0, 0.5)
	var amber := Kit.glyph(Color(1.0, 0.62, 0.25), 2.4)
	var cyan := Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
	# the run of it, front to back: [z from, z to, y at the start, steps (0 = a landing)]
	var a_end := -10.0
	var s1 := 14
	var b_start := a_end - s1 * PASSAGE_RUN
	var b_end := b_start - 10.0
	var s2 := 8
	var c_start := b_end - s2 * PASSAGE_RUN
	var c_end := c_start - 11.0
	var yb := -s1 * PASSAGE_STEP
	var yc := yb - s2 * PASSAGE_STEP
	var ground := func(_x: float, z: float) -> float:
		if z > a_end:
			return 0.0
		if z > b_start:
			return -PASSAGE_STEP * (floor((a_end - z) / PASSAGE_RUN) + 1.0)
		if z > b_end:
			return yb
		if z > c_start:
			return yb - PASSAGE_STEP * (floor((b_end - z) / PASSAGE_RUN) + 1.0)
		return yc
	var W := 6.0
	# floors and steps
	Kit.slab(root, Vector3(W, 1.0, -a_end + 2.0), Vector3(0, -0.5, (a_end + 2.0) * 0.5), pave, 0.05)
	for k in s1:
		var y := -PASSAGE_STEP * (k + 1)
		Kit.slab(root, Vector3(W, 1.0, PASSAGE_RUN + 0.02), Vector3(0, y - 0.5, a_end - PASSAGE_RUN * (k + 0.5)), stone if k % 2 == 0 else dark, 0.03)
	Kit.slab(root, Vector3(W, 1.0, b_start - b_end), Vector3(0, yb - 0.5, (b_start + b_end) * 0.5), pave, 0.05)
	for k in s2:
		var y := yb - PASSAGE_STEP * (k + 1)
		Kit.slab(root, Vector3(W, 1.0, PASSAGE_RUN + 0.02), Vector3(0, y - 0.5, b_end - PASSAGE_RUN * (k + 0.5)), stone if k % 2 == 0 else dark, 0.03)
	Kit.slab(root, Vector3(W, 1.0, c_start - c_end), Vector3(0, yc - 0.5, (c_start + c_end) * 0.5), pave, 0.05)
	# the walls (carved, facing in) and the end wall behind the door
	var L := -c_end + 2.0
	for sx in [-1.0, 1.0]:
		Kit.carved_wall(root, L, 22.0, Vector3(sx * (W * 0.5 + 0.6), low, -L * 0.5 + 2.0), -sx * PI * 0.5, stone, dark, amber, rng)
	Kit.slab(root, Vector3(W + 2.0, 16.0, 1.0), Vector3(0, yc + 6.0, c_end - 0.6), dark, 0.1)
	Kit.slab(root, Vector3(W + 2.0, 16.0, 1.0), Vector3(0, 6.0, 2.6), dark, 0.1)
	# arches every 6 m: piers and a lintel over the floor below them, a torch on every other pier
	var z := -3.0
	var k2 := 0
	while z > c_end + 2.0:
		var fy: float = ground.call(0.0, z)
		for sx in [-1.0, 1.0]:
			Kit.slab(root, Vector3(0.7, 6.6, 1.0), Vector3(sx * (W * 0.5 - 0.15), fy + 3.3, z), stone, 0.06)
			if k2 % 2 == 0:
				var o := OmniLight3D.new()
				o.light_color = Color(1.0, 0.62, 0.32)
				o.light_energy = 1.5
				o.omni_range = 7.5
				o.position = Vector3(sx * (W * 0.5 - 0.7), fy + 2.6, z + 0.6)
				root.add_child(o)
				var fl := Kit.slab(root, Vector3(0.18, 0.28, 0.18), Vector3(sx * (W * 0.5 - 0.55), fy + 2.35, z + 0.6), amber, 0.03, PI * 0.25, false)
				fl.name = "Torch"
		Kit.slab(root, Vector3(W + 0.4, 0.9, 1.1), Vector3(0, fy + 7.0, z), dark, 0.08)
		z -= 6.0
		k2 += 1
	# the glyph line along the floor's edge, down the whole way
	for sx in [-1.0, 1.0]:
		var zz := 0.0
		while zz > c_end:
			var fy2: float = ground.call(0.0, zz)
			Kit.slab(root, Vector3(0.06, 0.04, 0.78), Vector3(sx * (W * 0.5 - 0.25), fy2 + 0.02, zz - 0.4), cyan, 0.0, 0.0, false)
			zz -= PASSAGE_RUN
	# the chest in its alcove on the mid landing
	var chest_at := Vector3(-W * 0.5 + 1.1, yb, (b_start + b_end) * 0.5)
	var chest := Node3D.new()
	chest.name = "EncounterChest"
	chest.position = chest_at
	root.add_child(chest)
	Kit.slab(chest, Vector3(1.4, 0.7, 0.9), Vector3(0, 0.35, 0), dark, 0.06)
	Kit.slab(chest, Vector3(1.5, 0.22, 1.0), Vector3(0, 0.81, 0), stone, 0.05)
	var seam := Kit.slab(chest, Vector3(1.52, 0.05, 1.02), Vector3(0, 0.7, 0), amber, 0.0, 0.0, false)
	seam.name = "Seam"
	var co := OmniLight3D.new()
	co.light_color = Color(1.0, 0.7, 0.35)
	co.light_energy = 1.2
	co.omni_range = 4.5
	co.position = Vector3(0.6, 1.4, 0)
	chest.add_child(co)
	# the door on: the seal in the end wall, lit
	var end := Vector3(0, yc, c_end + 1.6)
	var gate := Kit.seal_gate(root, Vector3(0, yc + 3.0, c_end - 0.05), 0.0, 2.6, stone, dark, cyan)
	gate.name = "WayOn"
	var go := OmniLight3D.new()
	go.light_color = Color(0.4, 0.85, 1.0)
	go.light_energy = 2.2
	go.omni_range = 9.0
	go.position = Vector3(0, yc + 2.4, c_end + 2.0)
	root.add_child(go)
	Kit.dust(root, Vector3(0, -3.0, -L * 0.5), Vector3(W * 0.5, 4.0, L * 0.5), Color(1.0, 0.86, 0.68, 0.6), 160)
	_lights(root, lk.sun, 0.6, Vector3(deg_to_rad(-70.0), deg_to_rad(-20.0), 0), Color(0.42, 0.58, 1.0), [])
	var boxes: Array[AABB] = []
	for sx in [-1.0, 1.0]:
		boxes.append(AABB(Vector3(sx * (W * 0.5) + (0.0 if sx > 0.0 else -1.0), -30.0, c_end - 2.0), Vector3(1.0, 60.0, L + 4.0)))
	boxes.append(AABB(Vector3(-W * 0.5 - 1.0, -30.0, c_end - 1.1), Vector3(W + 2.0, 60.0, 1.0)))
	boxes.append(AABB(Vector3(-W * 0.5 - 1.0, -30.0, 2.1), Vector3(W + 2.0, 60.0, 1.0)))
	boxes.append(AABB(chest_at - Vector3(0.7, 0, 0.45), Vector3(1.4, 0.9, 0.9)))
	var env: Dictionary = (lk.env as Dictionary).duplicate()
	env.erase("fog_h")
	env.erase("fog_hd")
	env.ambient_e = 0.42
	env.fog_d = 0.03
	return {
		"root": root, "spawn": Vector3(0, 0, -1.0), "floor": 0.0, "sea": yc - 6.0, "ground": ground, "boxes": boxes, "floors": [],
		"bounds": Rect2(-W * 0.5 + 0.4, c_end + 0.2, W - 0.8, -c_end + 1.6), "chest": chest, "chest_at": chest_at, "end": end, "env": env,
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
	env.ambient_light_energy = float(e.get("ambient_e", 0.55))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = e.fog
	env.fog_light_energy = 0.32
	env.fog_density = e.fog_d
	env.fog_sun_scatter = 0.55        # the haze lights up gold looking toward the sun
	env.fog_aerial_perspective = 0.35
	env.fog_height = float(e.get("fog_h", 1.0))              # a denser bank over the floor and the sand
	env.fog_height_density = float(e.get("fog_hd", 0.025))   # (a traversal course: the fall drowned in it)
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
		"synthesis_reservoir":
			return synthesis_reservoir(world)
		"core_shaft":
			return core_shaft(world)
		"buried_index":
			return buried_index(world)
		"heatline":
			return heatline(world)
		"absolute_zero":
			return absolute_zero(world)
		"temple_memory":
			return temple_memory(world)
		"drowned_procession":
			return drowned_procession(world)
		"antiphon_sanctum":
			return antiphon_sanctum(world)
		"traverse":
			return traverse(world, 1)
		"passage":
			return passage(world, 1)
	push_error("no dungeon set " + set)
	return {}
