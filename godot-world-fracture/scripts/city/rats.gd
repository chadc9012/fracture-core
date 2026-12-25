extends Node3D
## Rats in the basements (owner, Dec 25: "rats in a basement … The animals just go about there business"): a rat
## (models/animals/rat.glb) that keeps to a wall — scurries along it in short dashes, stops, sniffs, turns back — and
## bolts the other way and into hiding when the player comes near, out again a while after they have gone.
##   Rats.add(view, from, to, n): n rats along the wall line from → to under view.world; view.operator read live

const RAT := "res://models/animals/rat.glb"

var host                  # the room's view (its operator is read each frame: it may not exist yet when the rat does)
var a := Vector3.ZERO
var b := Vector3.ZERO
var t := 0.5              # where along a → b
var dir := 1.0
var _pause := 0.0
var _hide := 0.0
var _sniff := 0.0
var body: Node3D

static func add(view, from: Vector3, to: Vector3, n := 2) -> Array:
	var out := []
	if not ResourceLoader.exists(RAT):
		return out
	var scene: PackedScene = load(RAT)
	for i in n:
		var r: Node3D = (load("res://scripts/city/rats.gd") as GDScript).new()
		r.host = view
		r.a = from
		r.b = to
		r.t = randf()
		r.dir = 1.0 if randf() < 0.5 else -1.0
		var m := scene.instantiate() as Node3D
		r.add_child(m)
		# fitted to 0.12 m tall, nose +z
		var bb := AABB()
		var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var aabb: AABB = (mi as MeshInstance3D).get_aabb()
			bb = aabb if first else bb.merge(aabb)
			first = false
		var k := 0.12 / maxf(bb.size.y, 0.001)
		m.scale = Vector3.ONE * k
		m.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * k, -bb.position.y * k, -(bb.position.z + bb.size.z * 0.5) * k)
		r.body = m
		(view.get("world") as Node3D).add_child(r)
		r.position = from.lerp(to, r.t)
		out.append(r)
	return out

func _process(dt: float) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var op: Node3D = host.get("operator") if host != null else null
	var near := false
	if op and is_instance_valid(op):
		var d := op.global_position - global_position
		near = Vector2(d.x, d.z).length() < 3.5
		if near and _hide <= 0.0:
			# bolt: away from the player along the wall, fast, then out of sight
			var along := (b - a).normalized()
			dir = -1.0 if d.dot(along) > 0.0 else 1.0
			_hide = randf_range(8.0, 14.0)
			_pause = 0.0
	if _hide > 0.0:
		_hide -= dt
		if visible:
			t += dir * 4.5 * dt / length
			if t <= 0.0 or t >= 1.0:
				visible = false   # into a gap at the wall's end
				t = clampf(t, 0.0, 1.0)
		elif _hide <= 0.0 and near:
			_hide = 3.0          # the player is still there: stay hidden
		elif _hide <= 0.0:
			visible = true
	else:
		# its own business: a dash, a stop to sniff, sometimes a turn back
		if _pause > 0.0:
			_pause -= dt
			_sniff += dt
			body.rotation.x = sin(_sniff * 14.0) * 0.06
		else:
			t += dir * randf_range(1.2, 2.4) * dt / length
			if randf() < dt * 0.9:
				_pause = randf_range(0.6, 2.5)
				if randf() < 0.4:
					dir = -dir
		if t <= 0.0 or t >= 1.0:
			t = clampf(t, 0.0, 1.0)
			dir = -dir
	position = a.lerp(b, t)
	var fwd := (b - a).normalized() * dir
	rotation.y = atan2(fwd.x, fwd.z)
