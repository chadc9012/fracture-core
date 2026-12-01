extends Node3D
## Hover traffic on ring lanes (Thalassia's skyline): the build's own authored hover car (models/fleet/hover-car.glb, nose +z),
## `n` of them on a circle round `centre`, alternate cars going opposite ways, bobbing a little. One light node of work a frame.

var _cars: Array = []   # [node, phase, radius, speed, y, bob]
var _t := 0.0

func setup(scene: PackedScene, n: int, radius: float, y: float, speed: float, length_m: float, rng: RandomNumberGenerator, lamp := false) -> void:
	for i in n:
		var car := scene.instantiate() as Node3D
		var bb := _bounds(car)
		var longest := maxf(maxf(bb.size.x, bb.size.z), 0.01)
		car.scale = Vector3.ONE * (length_m * rng.randf_range(0.9, 1.15) / longest)
		add_child(car)
		if lamp:
			var l := OmniLight3D.new()
			l.light_color = Color(0.7, 0.95, 1.0)
			l.light_energy = 2.2
			l.omni_range = 16.0
			l.position = Vector3(0, 0.3, 0.6 * longest)
			car.add_child(l)
		_cars.append([car, TAU * float(i) / float(n) + rng.randf() * 0.3, radius + (i % 3 - 1) * 4.0, speed * (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(0.9, 1.1), y + (i % 4) * 2.4, rng.randf() * TAU])
	set_process(true)

static func _bounds(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out

func _process(dt: float) -> void:
	_t += dt
	for c in _cars:
		var a: float = c[1] + _t * c[3]
		var node: Node3D = c[0]
		var dir := Vector3(-sin(a), 0.0, cos(a)) * signf(c[3])
		var pos := Vector3(cos(a) * c[2], c[4] + sin(_t * 1.3 + c[5]) * 0.35, sin(a) * c[2])
		node.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP).scaled(node.scale), pos)
