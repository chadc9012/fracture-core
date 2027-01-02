extends Node3D
## The Memory Eater's own body (the owner's Mission 146 script: "A towering figure emerges from a cloud of black
## crystalline fragments … Its body is formed from fragmented memories, distorted records and fractured crystal"):
## a tall figure built of black crystal shards — a shard torso, jagged shoulders, long shard limbs, a head of shards
## that never settles into one face — with a slow cloud of loose fragments round it. It dresses the boss's body in
## place of the borrowed hull (`dress`), so the fight, its hit box and its flickering core are the boss's own; the core
## shows through the chest.

const BLACK := Color(0.035, 0.032, 0.05)
const EDGE := Color(0.42, 0.12, 0.6)

var _head: Array[MeshInstance3D] = []
var _cloud: Node3D
var _cloud_shards: Array[MeshInstance3D] = []
var _t := 0.0
var _h := 6.0

## replace the boss view's hull with this body (its core stays, lifted to the chest)
static func dress(bv: Node3D) -> Node3D:
	if bv == null or bv.get("body") == null:
		return null
	var body: Node3D = bv.body
	for c in body.get_children():
		if c is Node3D:
			(c as Node3D).visible = false
	var size: float = float(bv.get("size")) if bv.get("size") != null else 6.0
	var me := (load("res://scripts/mission/m146/memory_eater_body.gd") as GDScript).new() as Node3D
	body.add_child(me)
	me.call("build", size)
	var core: Variant = bv.get("_core")
	if core is MeshInstance3D:
		(core as MeshInstance3D).position = Vector3(0, size * 0.62, size * 0.05)
	return me

func _mat(emit := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = BLACK
	m.metallic = 0.7
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = EDGE
	m.emission_energy_multiplier = emit
	m.rim_enabled = true
	m.rim = 0.8
	m.rim_tint = 0.2
	return m

func _shard(parent: Node3D, pos: Vector3, scale: Vector3, rot: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1, 1, 1)
	mi.mesh = pm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale
	parent.add_child(mi)
	return mi

func build(size: float) -> void:
	_h = size
	var rng := RandomNumberGenerator.new()
	rng.seed = 1466
	var m := _mat(0.55)
	var hot := _mat(1.4)
	var s := size / 6.0          # built at 6 m, scaled to the boss's size
	# legs: two long shards each, a knee shard
	for side in [-1.0, 1.0]:
		_shard(self, Vector3(side * 0.55, 1.1, 0) * s, Vector3(0.6, 2.2, 0.6) * s, Vector3(PI, 0.3 * side, 0.05 * side), m)
		_shard(self, Vector3(side * 0.6, 2.3, 0.05) * s, Vector3(0.5, 0.6, 0.5) * s, Vector3(0, 0.6, 0.2 * side), hot)
		_shard(self, Vector3(side * 0.5, 0.35, 0.1) * s, Vector3(0.8, 0.7, 1.2) * s, Vector3(0, 0.2 * side, 0), m)
	# torso: a cluster of shards, open at the chest where the core burns
	for k in 9:
		var a := k * TAU / 9.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.5:
			continue     # the opening over the core (the chest faces +z)
		var r := 0.55 * s
		_shard(self, Vector3(cos(a) * r, 3.6 * s + rng.randf_range(-0.3, 0.3) * s, sin(a) * r),
			Vector3(0.55, rng.randf_range(1.6, 2.4), 0.5) * s, Vector3(rng.randf_range(-0.25, 0.25), -a, rng.randf_range(-0.2, 0.2)), m)
	# jagged shoulders
	for side in [-1.0, 1.0]:
		for k in 4:
			_shard(self, Vector3(side * (1.0 + k * 0.18), 4.55 + k * 0.12, rng.randf_range(-0.2, 0.2)) * s,
				Vector3(0.35, rng.randf_range(0.9, 1.6), 0.35) * s, Vector3(0, 0, -side * (0.5 + k * 0.25)), hot if k == 3 else m)
		# arms: long shards hanging, a shard hand of splayed blades
		_shard(self, Vector3(side * 1.35, 3.5, 0.1) * s, Vector3(0.45, 1.8, 0.45) * s, Vector3(PI, 0, side * 0.12), m)
		_shard(self, Vector3(side * 1.5, 2.2, 0.25) * s, Vector3(0.4, 1.5, 0.4) * s, Vector3(PI, 0, side * 0.05), m)
		for f in 3:
			_shard(self, Vector3(side * (1.45 + f * 0.1), 1.2, 0.35) * s, Vector3(0.14, 0.9, 0.14) * s, Vector3(PI, 0, side * (f - 1) * 0.25), hot)
	# the head: shards that keep rearranging ("its face never one shape")
	for k in 7:
		var hm := _shard(self, Vector3(rng.randf_range(-0.3, 0.3), 5.4 + rng.randf_range(-0.2, 0.3), rng.randf_range(-0.2, 0.2)) * s,
			Vector3(0.3, rng.randf_range(0.6, 1.1), 0.3) * s, Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU), m if k % 3 else hot)
		_head.append(hm)
	# the cloud of loose fragments it came out of
	_cloud = Node3D.new()
	add_child(_cloud)
	for k in 22:
		var a := rng.randf() * TAU
		var rad := rng.randf_range(1.8, 3.2) * s
		var sh := _shard(_cloud, Vector3(cos(a) * rad, rng.randf_range(0.6, 5.5) * s, sin(a) * rad),
			Vector3.ONE * rng.randf_range(0.15, 0.45) * s, Vector3(rng.randf() * TAU, rng.randf() * TAU, 0), m if k % 4 else hot)
		_cloud_shards.append(sh)

func _process(dt: float) -> void:
	_t += dt
	if _cloud:
		_cloud.rotation.y += dt * 0.35
	for i in _cloud_shards.size():
		var sh := _cloud_shards[i]
		sh.rotation.x += dt * (0.6 + 0.1 * (i % 5))
		sh.position.y += sin(_t * 0.9 + i) * dt * 0.12 * _h / 6.0
	# the head re-forms every moment
	for i in _head.size():
		var hm := _head[i]
		hm.rotation.y += dt * (1.2 + 0.4 * i)
		hm.rotation.z = sin(_t * (1.5 + i * 0.3)) * 0.8
