extends RefCounted
## A spatial grid for neighbour checks (owner, Jan 1: "Everybody checks everybody — use a spatial grid, only ask the
## neighbors"). Agents are dropped into square buckets of CELL metres each step (one pass); a question about who is
## near a point reads only the buckets that overlap the circle instead of every agent in the fight.

var cell := 8.0
var _buckets: Dictionary = {}      # Vector2i -> Array of agents
var _pos_of: Callable               # agent -> Vector3

func _init(size := 8.0, pos_of: Callable = Callable()) -> void:
	cell = size
	_pos_of = pos_of

func rebuild(agents: Array) -> void:
	_buckets.clear()
	for a in agents:
		var k := key(_pos_of.call(a))
		if not _buckets.has(k):
			_buckets[k] = []
		(_buckets[k] as Array).append(a)

func key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / cell), floori(p.z / cell))

## every agent in the buckets overlapping the circle (the caller checks the exact distance)
func near(p: Vector3, r: float) -> Array:
	var out: Array = []
	var k0 := key(p - Vector3(r, 0, r))
	var k1 := key(p + Vector3(r, 0, r))
	for z in range(k0.y, k1.y + 1):
		for x in range(k0.x, k1.x + 1):
			var b: Variant = _buckets.get(Vector2i(x, z))
			if b != null:
				out.append_array(b as Array)
	return out

func bucket_count() -> int:
	return _buckets.size()
