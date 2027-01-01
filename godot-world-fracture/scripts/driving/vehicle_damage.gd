extends RefCounted
## Vehicle damage (owner, Jan 1 15:20: "I need vehicle damage, wreckage, whenever a car or vehicle crashes, hits something.
## Glass breaks, windows break, tires pop, tires get shot out, car explosion"). Every driven vehicle (street_car.gd puts
## its node in GROUP: yours, the traffic, the racers, the ride in the lands) and the parked cars carry one of these, made on
## the first hit (`of`). On the models as they are (one mesh for most fleet cars — the glass and the wheels are found
## from the car's shape: the window band of the body, the four wheel spots at its corners):
##   a crash        a dent pressed into the body where it struck (the mesh's own points, on that car's copy), glass
##                  shattering in a hard one, a tyre blown in a very hard one
##   a round        into a wheel: the tyre pops (the car drops on that corner, pulls to it, slower, sparks off the rim);
##                  into a window: the pane crazes, a second round knocks it out in a shower of glass; into the body:
##                  its health (gunplay.gd plays the metal's impact)
##   a blast        everything near at once (heavy_weapons / the rockets, another car going up)
##   its health     100 → smoke from under the bonnet below 50, fire below 25 (a whoomph as it catches), and after
##                  BURN seconds of fire the tank goes: fireball, a blast that hurts whoever is near and the cars
##                  beside it, the car thrown up and left a burnt-out wreck (fx/burnt.gd: charred, lamps dead, sitting
##                  on burst tyres, burning). The driver is put out first: every view in LISTENERS gets
##                  `vehicle_wrecked(node)` (the street, a land's ride).
## The cars built in Blender (tools/blender/car_builder.py) carry their real parts — Glass_* panes, Wheel_* nodes with a
## Tyre_* each — and then those are used: the pane hit is the one that crazes and goes (hidden, its shards falling), the
## tyre that pops is the one squashed flat.
const Burnt := preload("res://scripts/fx/burnt.gd")
const CombatFx := preload("res://scripts/vfx/combat_fx.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const CarDetail := preload("res://scripts/driving/car_detail.gd")

const GROUP := "damageable_vehicles"
const SMOKE_AT := 50.0
const FIRE_AT := 25.0
const BURN := 5.0
const BLAST_R := 6.0
const BLAST_DMG := 160.0
const WHEEL_R := 0.5
const LISTENERS := "vehicle_wreck_listeners"

var node: Node3D
var hp := 100.0
var flats := [false, false, false, false]      # front-left, front-right, rear-left, rear-right
var panes := {}                                 # a window cell -> "cracked" / "gone"
var dents := 0
var burning := false
var wrecked := false
var box: AABB                                   # the model, in the node's frame (nose at -z)
var events: Array = []                          # what happened to it (tests)
var _orig := {}                                 # the model's parts' transforms before a flat tilted them
var _meshes := {}                               # a dented mesh instance -> its mesh as built
var _smoke: Node3D
var _sparks: Array = []
var real_panes := {}                            # a Blender car's "Glass_*" -> [mesh instance, its box in the node frame]
var real_wheels: Array = []                     # a Blender car's wheels, FL FR RL RR: [wheel node, its tyre]

static func of(n: Node3D) -> RefCounted:
	if n.has_meta("vdmg"):
		return n.get_meta("vdmg")
	var d: RefCounted = load("res://scripts/driving/vehicle_damage.gd").new(n)
	n.set_meta("vdmg", d)
	return d

## the vehicle a point is on (a round's end, a crash's corner), or null
static func find_at(tree: SceneTree, p: Vector3, pad := 0.3) -> RefCounted:
	if tree == null:
		return null
	for n in tree.get_nodes_in_group(GROUP):
		var n3 := n as Node3D
		if n3 == null or not n3.is_visible_in_tree() or n3.global_position.distance_to(p) > 9.0:
			continue
		var d: RefCounted = of(n3)
		if d.box.grow(pad).has_point(n3.to_local(p)):
			return d
	return null

## a blast at `at`: every vehicle within `radius` takes it, the nearer the harder
static func blast_all(tree: SceneTree, at: Vector3, radius: float, skip: Node = null) -> void:
	if tree == null:
		return
	for n in tree.get_nodes_in_group(GROUP):
		var n3 := n as Node3D
		if n3 == null or n3 == skip or not n3.is_visible_in_tree():
			continue
		var d := n3.global_position.distance_to(at)
		if d < radius + 2.0:
			of(n3).blast(at, radius)

func _init(n: Node3D) -> void:
	node = n
	box = _model_box(n)
	if box.size.length() < 0.5:
		box = AABB(Vector3(-0.95, 0.0, -2.2), Vector3(1.9, 1.45, 4.4))
	_find_parts()

## the real glass and wheels, when the model has them (the Blender cars)
func _find_parts() -> void:
	var wheels: Array = []
	for m in node.find_children("Glass_*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh:
			real_panes[String(mi.name)] = [mi, _rel(mi) * mi.mesh.get_aabb()]
	for w in node.find_children("Wheel_*", "Node3D", true, false):
		var tyres := (w as Node).find_children("Tyre_*", "MeshInstance3D", true, false)
		if tyres:
			wheels.append([w, tyres[0], _rel(w as Node3D).origin])
	if wheels.size() == 4:
		# front pair first (the nose at -z), then left before right
		wheels.sort_custom(func(a, b): return a[2].z < b[2].z)
		var fr := wheels.slice(0, 2)
		var rr := wheels.slice(2, 4)
		fr.sort_custom(func(a, b): return a[2].x < b[2].x)
		rr.sort_custom(func(a, b): return a[2].x < b[2].x)
		real_wheels = fr + rr

## every window of this car: its real panes, or the eight cells of the window band
func all_panes() -> Array:
	if real_panes:
		return real_panes.keys()
	return ["front", "back", "left0", "left1", "left2", "right0", "right1", "right2"]

## the real pane a point is on or nearest (within 12 cm), or ""
func _real_pane(l: Vector3) -> String:
	var best := ""
	var bd := 0.12
	for k in real_panes:
		var b: AABB = real_panes[k][1]
		var d := 0.0 if b.grow(0.03).has_point(l) else _aabb_dist(b, l)
		if d < bd:
			bd = d
			best = k
	return best

static func _aabb_dist(b: AABB, p: Vector3) -> float:
	var q := p.clamp(b.position, b.end)
	return q.distance_to(p)

static func _model_box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while stack:
		var e: Array = stack.pop_back()
		for ch in (e[0] as Node).get_children():
			if not (ch is Node3D):
				continue
			var t: Transform3D = (e[1] as Transform3D) * (ch as Node3D).transform
			if ch is MeshInstance3D and (ch as MeshInstance3D).mesh and not (ch as Node).name.begins_with("VD"):
				var b: AABB = t * (ch as MeshInstance3D).mesh.get_aabb()
				out = b if first else out.merge(b)
				first = false
			if not (ch as Node).name.begins_with("VD") and ch.get_class() != "CPUParticles3D":
				stack.append([ch, t])
	return out

# ------------------------------------------------------------------------------------------------ where things are
## a wheel's spot, in the node's frame: 0 front-left, 1 front-right, 2 rear-left, 3 rear-right (the nose at -z)
func wheel(i: int) -> Vector3:
	if real_wheels.size() == 4:
		return real_wheels[i][2]
	var len := box.size.z
	var c := box.get_center()
	var z := c.z + (-1.0 if i < 2 else 1.0) * len * 0.33
	var x := c.x + (-1.0 if i % 2 == 0 else 1.0) * (box.size.x * 0.5 - 0.14)
	return Vector3(x, box.position.y + minf(0.38, box.size.y * 0.24), z)

## the windows: the band of the body above the doors and below the roof
func in_glass(l: Vector3) -> bool:
	if real_panes:
		return _real_pane(l) != ""
	var h := box.size.y
	return l.y > box.position.y + h * 0.56 and l.y < box.position.y + h * 0.93

## which window a point is on: its side (front, back, left, right) and a slot along it
func pane_of(l: Vector3) -> String:
	if real_panes:
		var rp := _real_pane(l)
		if rp != "":
			return rp
	var c := box.get_center()
	var rx := (l.x - c.x) / maxf(box.size.x * 0.5, 0.1)
	var rz := (l.z - c.z) / maxf(box.size.z * 0.5, 0.1)
	if absf(rz) > absf(rx) * 1.2:
		return "front" if rz < 0.0 else "back"
	return "%s%d" % ["left" if rx < 0.0 else "right", clampi(int((rz + 1.0) * 1.5), 0, 2)]

## the outward face a point sits on, and the point on it
func _face(l: Vector3) -> Array:
	var c := box.get_center()
	var p := pane_of(l)
	if real_panes.has(p):
		# out from the car's middle through the pane, on its thin side
		var b: AABB = real_panes[p][1]
		var bc := b.get_center()
		var out := bc - c
		var n3 := Vector3(signf(out.x), 0, 0) if b.size.x < b.size.z else Vector3(0, 0, signf(out.z))
		if p == "Glass_front" or p == "Glass_back":
			n3 = Vector3(0, 0.6, signf(out.z)).normalized()
		return [l + n3 * 0.02, n3]
	var nrm := Vector3(0, 0, -1) if p == "front" else (Vector3(0, 0, 1) if p == "back" else (Vector3(-1, 0, 0) if p.begins_with("left") else Vector3(1, 0, 0)))
	var on := l
	if absf(nrm.x) > 0.5:
		on.x = c.x + nrm.x * box.size.x * 0.5
	else:
		on.z = c.z + nrm.z * box.size.z * 0.5
	return [on + nrm * 0.02, nrm]

# ------------------------------------------------------------------------------------------------ what happens
## a round into it at `p` (world); returns what it hit: "tyre", "glass" or "body"
func shot(p: Vector3, dmg: float) -> String:
	if wrecked:
		return "body"
	var l := node.to_local(p)
	for i in 4:
		if not flats[i] and l.distance_to(wheel(i)) < WHEEL_R:
			pop(i)
			hurt(dmg * 0.1)
			return "tyre"
	if in_glass(l):
		glass(l, false)
		hurt(dmg * 0.15)
		return "glass"
	hurt(dmg * 0.35)
	return "body"

## a crash at `p` (world) at `speed` m/s
func crash(p: Vector3, speed: float) -> void:
	if wrecked or speed < 4.0:
		return
	var l := node.to_local(p)
	var k := clampf((speed - 4.0) / 22.0, 0.08, 1.0)
	dent(l, k)
	if speed > 11.0:
		for dz in [-0.6, 0.0, 0.6]:
			var g := Vector3(l.x, box.position.y + box.size.y * 0.75, l.z + dz)
			glass(g, true)
	if speed > 20.0:
		var best := 0
		for i in 4:
			if l.distance_to(wheel(i)) < l.distance_to(wheel(best)):
				best = i
		if not flats[best]:
			pop(best)
	hurt(maxf(0.0, (speed - 5.0) * 2.4))

## a blast at `at` (world) of `radius`
func blast(at: Vector3, radius: float) -> void:
	if wrecked:
		return
	var d := node.global_position.distance_to(at)
	var k := clampf(1.0 - d / maxf(radius + 2.0, 0.1), 0.0, 1.0)
	if k <= 0.0:
		return
	var l := node.to_local(at)
	dent(Vector3(clampf(l.x, box.position.x, box.end.x), box.position.y + box.size.y * 0.5, clampf(l.z, box.position.z, box.end.z)), k)
	if k > 0.3:
		for p in all_panes():
			if panes.get(p, "") != "gone":
				_pane_out(p)
	if k > 0.55:
		for i in 4:
			if not flats[i] and randf() < k:
				pop(i)
	hurt(140.0 * k)

## its health down; smoke, fire, then the tank
func hurt(d: float) -> void:
	if wrecked or d <= 0.0:
		return
	hp = maxf(0.0, hp - d)
	if hp < SMOKE_AT and _smoke == null:
		_smoke = _smoke_puffs()
	if hp < FIRE_AT and not burning:
		burning = true
		events.append("fire")
		var f := Burnt.fire(0.55)
		f.name = "VDFire"
		node.add_child(f)
		f.position = Vector3(box.get_center().x, box.position.y + box.size.y * 0.7, box.position.z + box.size.z * 0.2)
		Sound.sfx_at("fire_catch", node.global_position, _ears(), -2.0)
		var t := node.get_tree().create_timer(BURN if hp > 0.0 else 0.35) if node.is_inside_tree() else null
		if t:
			t.timeout.connect(explode)
	elif hp <= 0.0 and burning and node.is_inside_tree():
		node.get_tree().create_timer(0.35).timeout.connect(explode)

## the tank goes: fireball and blast, thrown up, a burnt-out wreck
func explode() -> void:
	if wrecked or not is_instance_valid(node) or not node.is_inside_tree():
		return
	wrecked = true
	hp = 0.0
	events.append("explode")
	node.get_tree().call_group(LISTENERS, "vehicle_wrecked", node)
	var at := node.global_position + Vector3(0, box.size.y * 0.5, 0)
	var parent := node.get_parent()
	CombatFx.blast(parent, node.position + Vector3(0, box.size.y * 0.5, 0), 4.5)
	CombatFx.flash(parent, node.position + Vector3(0, 1.5, 0), Color(1.0, 0.6, 0.25), 18.0, 22.0, 0.5)
	Sound.sfx_at("car_explode", at, _ears(), 2.0)
	Burnt.char_car(node)
	CarDetail.set_lamps(node, 0.0)
	for p in all_panes():
		if panes.get(p, "") != "gone":
			_pane_out(p, true)
	for i in 4:
		flats[i] = true
	_tilt()
	for s in _sparks:
		if is_instance_valid(s):
			(s as CPUParticles3D).emitting = false
	if node.get_node_or_null("VDFire"):
		node.get_node("VDFire").scale = Vector3.ONE * 1.6
	# thrown: up and down again, turned a little
	var y0 := node.position.y
	var tw := node.create_tween()
	tw.tween_property(node, "position:y", y0 + 1.4, 0.28).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "rotation:z", node.rotation.z + randf_range(-0.25, 0.25), 0.5)
	tw.tween_property(node, "position:y", y0, 0.3).set_ease(Tween.EASE_IN)
	# what it hurts: whoever is near (the fight's targets), the player on foot, the cars beside it
	for gp in node.get_tree().get_nodes_in_group("gunplay"):
		if "targets" in gp:
			for t in gp.targets:
				if t.alive() and not t.has_meta("cover_box"):
					var d := (t.box as AABB).get_center().distance_to(at)
					if d < BLAST_R and gp.has_method("grenade_hit"):
						gp.grenade_hit(t, BLAST_DMG * (1.0 - 0.7 * d / BLAST_R), at)
	for ed in node.get_tree().get_nodes_in_group("enemy_director"):
		var pl = ed.get("player")
		if pl and is_instance_valid(pl) and (pl as Node3D).is_inside_tree():
			var pd: float = (pl as Node3D).global_position.distance_to(at)
			if pd < BLAST_R:
				ed.blast_operator(70.0 * (1.0 - pd / BLAST_R), at)
	blast_all(node.get_tree(), at, BLAST_R, node)

# ------------------------------------------------------------------------------------------------ the pieces
## a dent: the body's points near `l` (node frame) pushed in toward the middle, deepest at the point (`k` 0..1)
func dent(l: Vector3, k: float) -> void:
	dents += 1
	events.append("dent")
	var inward := (box.get_center() - l)
	inward.y *= 0.3
	inward = inward.normalized()
	var radius := lerpf(0.45, 1.0, k)
	var depth := lerpf(0.05, 0.2, k)
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.name.begins_with("VD") or not (m.mesh is ArrayMesh or m.mesh is PrimitiveMesh):
			continue
		var to_m: Transform3D = _rel(m).affine_inverse()
		var pm := to_m * l
		var dm := (to_m.basis * inward).normalized()
		var sc := to_m.basis.get_scale().x
		var rm := radius * sc
		var aabb := m.mesh.get_aabb().grow(rm)
		if not aabb.has_point(pm):
			continue
		var out := ArrayMesh.new()
		var touched := false
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if v.size() > 260000:
				return
			for i in v.size():
				var dd := v[i].distance_to(pm)
				if dd < rm:
					var f := 1.0 - dd / rm
					v[i] += dm * depth * sc * f * f
					touched = true
			arr[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mat := m.get_surface_override_material(s) if m.get_surface_override_material(s) else m.mesh.surface_get_material(s)
			out.surface_set_material(s, mat)
		if touched:
			if not _meshes.has(m):
				_meshes[m] = m.mesh
			m.mesh = out

## good as new (a tow truck's work, the garage's): its shape, glass, tyres and health back, the fire out
static func repair(n: Node3D) -> void:
	if not n.has_meta("vdmg"):
		return
	var d: RefCounted = n.get_meta("vdmg")
	for m in d._meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).mesh = d._meshes[m]
	for c in d._orig:
		if is_instance_valid(c):
			(c as Node3D).transform = d._orig[c]
	for k in d.real_panes:
		if is_instance_valid(d.real_panes[k][0]):
			(d.real_panes[k][0] as Node3D).visible = true
	for ch in n.get_children():
		if String(ch.name).begins_with("VD"):
			ch.queue_free()
	n.remove_meta("vdmg")
	n.remove_meta("flats")
	n.remove_meta("pull")
	if d.wrecked:
		Burnt.unchar(n)

## the transform from the node to a mesh below it
func _rel(m: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = m
	while n and n != node:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

## a round or a knock into a window at `l`: crazed first, then out (`hard`: straight out)
func glass(l: Vector3, hard: bool) -> void:
	var p := pane_of(l)
	var was := String(panes.get(p, ""))
	if was == "gone":
		return
	if was == "cracked" or hard:
		_pane_out(p)
		return
	panes[p] = "cracked"
	events.append("crack")
	var fc := _face(l)
	var q := _quad(Vector2(0.55, 0.42), _crack_mat(), fc[0], fc[1])
	q.name = "VDCrack_" + p
	Sound.sfx_at("impact_glass", node.to_global(l), _ears(), -4.0)

func _pane_out(p: String, quiet := false) -> void:
	panes[p] = "gone"
	events.append("glass")
	var c := box.get_center()
	var y := box.position.y + box.size.y * 0.74
	var at := Vector3(c.x, y, box.position.z + 0.2) if p == "front" else (Vector3(c.x, y, box.end.z - 0.2) if p == "back" else Vector3(box.position.x + 0.2 if p.begins_with("left") else box.end.x - 0.2, y, c.z + (int(p.right(1)) - 1) * box.size.z * 0.3))
	var fc := _face(at)
	var old := node.get_node_or_null("VDCrack_" + p)
	if old:
		old.queue_free()
	if real_panes.has(p):
		var rm: MeshInstance3D = real_panes[p][0]
		rm.visible = false
		at = (real_panes[p][1] as AABB).get_center()
		fc = [at + (fc[1] as Vector3) * 0.03, fc[1]]
	else:
		var hole := _quad(Vector2(0.95 if p.length() > 5 else 1.25, 0.46), _hole_mat(), fc[0], fc[1])
		hole.name = "VDHole_" + p
	# the glass falls: bright shards down the side
	var sh := CPUParticles3D.new()
	sh.name = "VDShards"
	sh.one_shot = true
	sh.amount = 26
	sh.lifetime = 0.9
	sh.explosiveness = 0.9
	sh.direction = fc[1] + Vector3(0, 0.4, 0)
	sh.spread = 55.0
	sh.initial_velocity_min = 1.0
	sh.initial_velocity_max = 3.2
	sh.gravity = Vector3(0, -12, 0)
	sh.scale_amount_min = 0.5
	sh.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.035)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.8, 0.92, 1.0, 0.85)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = gm
	sh.mesh = qm
	sh.position = fc[0]
	node.add_child(sh)
	sh.emitting = true
	if node.is_inside_tree():
		node.get_tree().create_timer(1.6).timeout.connect(sh.queue_free)
	if not quiet:
		Sound.sfx_at("glass_break", node.to_global(at), _ears(), -2.0)

## a tyre out: the car drops on that corner, pulls to it, sparks off the rim when it moves (street_car.gd reads `flats`)
func pop(i: int) -> void:
	if flats[i]:
		return
	flats[i] = true
	events.append("tyre")
	if real_wheels.size() == 4:
		var ty: MeshInstance3D = real_wheels[i][1]
		if not _orig.has(ty):
			_orig[ty] = ty.transform
		ty.scale = Vector3(ty.scale.x, ty.scale.y * 0.84, ty.scale.z)      # down on its rim
	var w := wheel(i)
	Sound.sfx_at("tyre_pop", node.to_global(w), _ears(), 0.0)
	var puff := CPUParticles3D.new()
	puff.name = "VDTyrePuff"
	puff.one_shot = true
	puff.amount = 14
	puff.lifetime = 0.8
	puff.explosiveness = 1.0
	puff.spread = 180.0
	puff.initial_velocity_max = 2.2
	puff.gravity = Vector3(0, 0.6, 0)
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.35, 0.35)
	qm.material = CombatFx.mat("smoke", CombatFx.puff_tex())
	puff.mesh = qm
	puff.color = Color(0.25, 0.24, 0.24, 0.6)
	puff.position = w
	node.add_child(puff)
	puff.emitting = true
	var sp := CPUParticles3D.new()
	sp.name = "VDRimSparks%d" % i
	sp.amount = 20
	sp.lifetime = 0.35
	sp.direction = Vector3(0, 0.6, 1.0)
	sp.spread = 35.0
	sp.initial_velocity_min = 2.0
	sp.initial_velocity_max = 5.0
	sp.gravity = Vector3(0, -14, 0)
	var sm := QuadMesh.new()
	sm.size = Vector2(0.025, 0.12)
	sm.material = CombatFx.mat("streak", CombatFx.streak_tex())
	sp.mesh = sm
	sp.color = Color(1.0, 0.75, 0.35)
	sp.position = w - Vector3(0, minf(0.38, box.size.y * 0.24) - 0.05, 0)
	sp.emitting = false
	node.add_child(sp)
	_sparks.append(sp)
	node.set_meta("flats", flats.count(true))
	node.set_meta("pull", pull())
	_tilt()

## which way the flats pull the car (left negative): more on one side than the other
func pull() -> float:
	var l := (1 if flats[0] else 0) + (1 if flats[2] else 0)
	var r := (1 if flats[1] else 0) + (1 if flats[3] else 0)
	return clampf(float(r - l) * 0.22, -0.5, 0.5)

## the rims sparking while it moves on its flats (street_car.gd calls this with its speed)
func rolling(speed: float) -> void:
	for s in _sparks:
		if is_instance_valid(s):
			(s as CPUParticles3D).emitting = absf(speed) > 3.0 and not wrecked

## the model down on its flat corners: the node's parts turned and lowered (the node itself is the drive's)
func _tilt() -> void:
	var fl := 1.0 if flats[0] else 0.0
	var fr := 1.0 if flats[1] else 0.0
	var rl := 1.0 if flats[2] else 0.0
	var rr := 1.0 if flats[3] else 0.0
	var drop := 0.13
	var roll := ((fl + rl) - (fr + rr)) * drop * 0.5 / maxf(box.size.x, 0.5)
	var pitch := ((rl + rr) - (fl + fr)) * drop * 0.5 / maxf(box.size.z, 0.5)
	var down := (fl + fr + rl + rr) * drop * 0.25
	for ch in node.get_children():
		if not (ch is Node3D) or String(ch.name).begins_with("VD") or ch is CPUParticles3D or ch is Light3D:
			continue
		var c3 := ch as Node3D
		if not _orig.has(c3):
			_orig[c3] = c3.transform
		c3.transform = Transform3D(Basis.from_euler(Vector3(pitch, 0, -roll)), Vector3(0, -down, 0)) * (_orig[c3] as Transform3D)

func _smoke_puffs() -> Node3D:
	var s := CPUParticles3D.new()
	s.name = "VDSmoke"
	s.amount = 18
	s.lifetime = 2.4
	s.direction = Vector3.UP
	s.spread = 18.0
	s.initial_velocity_min = 0.8
	s.initial_velocity_max = 1.6
	s.gravity = Vector3(0, 0.5, 0)
	s.scale_amount_min = 1.0
	s.scale_amount_max = 2.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.7)
	qm.material = CombatFx.mat("smoke", CombatFx.puff_tex())
	s.mesh = qm
	s.color = Color(0.3, 0.3, 0.32, 0.5)
	s.position = Vector3(box.get_center().x, box.position.y + box.size.y * 0.75, box.position.z + box.size.z * 0.2)
	node.add_child(s)
	s.emitting = true
	return s

func _quad(size: Vector2, mat: Material, at: Vector3, nrm: Vector3) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(q)
	q.transform = Transform3D(Basis.looking_at(-nrm, Vector3.UP), at)
	return q

static var _crack: StandardMaterial3D
static var _hole: StandardMaterial3D

## crazed glass: a spider web round the strike, drawn once
static func _crack_mat() -> StandardMaterial3D:
	if _crack:
		return _crack
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var c := Vector2(n * 0.5, n * 0.5)
	var spokes := 11
	var ends: Array = []
	for k in spokes:
		var a := TAU * k / spokes + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(n * 0.38, n * 0.5)
		ends.append(c + Vector2(cos(a), sin(a)) * r)
		_line(img, c, ends[k], Color(1, 1, 1, 0.9))
	for ring in [0.25, 0.5, 0.78]:
		for k in spokes:
			var a2: Vector2 = c.lerp(ends[k], ring)
			var b2: Vector2 = c.lerp(ends[(k + 1) % spokes], ring + rng.randf_range(-0.06, 0.06))
			_line(img, a2, b2, Color(1, 1, 1, 0.7))
	for y in range(n / 2 - 4, n / 2 + 5):
		for x in range(n / 2 - 4, n / 2 + 5):
			img.set_pixel(x, y, Color(1, 1, 1, 0.95))
	_crack = StandardMaterial3D.new()
	_crack.albedo_texture = ImageTexture.create_from_image(img)
	_crack.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_crack.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crack.albedo_color = Color(0.92, 0.96, 1.0, 0.9)
	_crack.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _crack

static func _line(img: Image, a: Vector2, b: Vector2, col: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var x := clampi(int(p.x), 0, img.get_width() - 1)
		var y := clampi(int(p.y), 0, img.get_height() - 1)
		img.set_pixel(x, y, col)

## a window knocked out: the dark inside, the jagged edge of what's left
static func _hole_mat() -> StandardMaterial3D:
	if _hole:
		return _hole
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in n:
		for x in n:
			var e := minf(minf(x, n - 1 - x), minf(y, n - 1 - y)) / (n * 0.5)
			var jag := rng.randf_range(0.0, 0.18)
			img.set_pixel(x, y, Color(0.9, 0.95, 1.0, 0.55) if e < 0.08 + jag else Color(0.02, 0.02, 0.025, 0.88))
	_hole = StandardMaterial3D.new()
	_hole.albedo_texture = ImageTexture.create_from_image(img)
	_hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hole.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _hole

func _ears() -> Vector3:
	var cam := node.get_viewport().get_camera_3d() if node.is_inside_tree() else null
	return cam.global_position if cam else node.global_position
