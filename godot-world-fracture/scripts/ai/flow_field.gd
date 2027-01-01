extends RefCounted
## One shared flow field for every enemy (owner, Jan 1: "Enemies use one shared flow field"). A grid over the fight's
## bounds with the walls stamped in (any obstacle box that stands across a body's height: from below 1.6 m to above
## 0.5 m off the ground), filled outward from the target's cell (Dijkstra, 8 neighbours, no corner cutting). Each bot
## then reads the direction downhill from its own cell — one search for the whole squad instead of one per bot, and
## they go round a building instead of walking into it. Rebuilt only when the target crosses into a new cell, at most
## REBUILD_EVERY s apart; the walls are stamped again only when the obstacle list changes.

const UNREACHED := 1e9
const MAX_CELLS := 40000           # a big map gets coarser cells, never a bigger search
const REBUILD_EVERY := 0.25
## a fill runs in slices of at most BUDGET cells a frame into a second buffer (a whole 64 x 64 fill is ~18 ms of
## GDScript — a hitch of its own); the bots keep reading the last finished field until the new one swaps in
const BUDGET := 1200

var origin := Vector2.ZERO         # world x, z of cell (0, 0)'s corner
var cell := 1.0
var w := 0
var h := 0
var blocked := PackedByteArray()
var cost := PackedFloat64Array()     # 64-bit: a 32-bit store rounded equal-cost paths "cheaper" and the fill never ended
var target_cell := Vector2i(-99999, -99999)
var builds := 0                    # for tests: how many fills finished
var _work := PackedFloat64Array()
var _heap: Array = []
var _building := false
var _since := 999.0
var _obstacle_count := -1

func setup(bounds: Rect2, obstacles: Array, ground_at: Callable = Callable()) -> void:
	cell = maxf(1.0, sqrt(bounds.size.x * bounds.size.y / float(MAX_CELLS)))
	origin = bounds.position
	w = maxi(1, ceili(bounds.size.x / cell))
	h = maxi(1, ceili(bounds.size.y / cell))
	blocked.resize(w * h)
	cost.resize(w * h)
	cost.fill(UNREACHED)
	stamp(obstacles, ground_at)

## the walls: a cell is blocked when its centre lies in a box that stands across a body's height
func stamp(obstacles: Array, ground_at: Callable = Callable()) -> void:
	blocked.fill(0)
	_obstacle_count = obstacles.size()
	# new walls (or a moved window): the old costs would point the wrong way — cleared, and a fill in flight dropped
	if cost.size() == w * h:
		cost.fill(UNREACHED)
	_building = false
	for b in obstacles:
		var ab := b as AABB
		var x0 := clampi(floori((ab.position.x - origin.x) / cell), 0, w - 1)
		var x1 := clampi(floori((ab.end.x - origin.x) / cell), 0, w - 1)
		var z0 := clampi(floori((ab.position.z - origin.y) / cell), 0, h - 1)
		var z1 := clampi(floori((ab.end.z - origin.y) / cell), 0, h - 1)
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var c := center(Vector2i(x, z))
				if c.x < ab.position.x or c.x > ab.end.x or c.y < ab.position.z or c.y > ab.end.z:
					continue
				var g := float(ground_at.call(c.x, c.y)) if ground_at.is_valid() else 0.0
				if ab.position.y < g + 1.6 and ab.end.y > g + 0.5:
					blocked[z * w + x] = 1
	target_cell = Vector2i(-99999, -99999)

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((p.x - origin.x) / cell), 0, w - 1), clampi(floori((p.z - origin.y) / cell), 0, h - 1))

func center(c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * cell

func is_blocked(c: Vector2i) -> bool:
	return blocked[c.y * w + c.x] == 1

## keep the field aimed at `target`: refilled when it crosses into another cell (and the walls again if they changed)
func update(target: Vector3, dt: float, obstacles: Array = [], ground_at: Callable = Callable()) -> void:
	_since += dt
	if not obstacles.is_empty() and obstacles.size() != _obstacle_count:
		stamp(obstacles, ground_at)
	if _building:
		_advance(BUDGET)
		return
	var tc := cell_of(target)
	if tc == target_cell or _since < REBUILD_EVERY:
		return
	_begin(tc)
	_advance(BUDGET)

func building() -> bool:
	return _building

## a whole fill at once (tests, and a first field before any bot needs it)
func _fill(tc: Vector2i) -> void:
	_begin(tc)
	_advance(w * h * 8)

func _begin(tc: Vector2i) -> void:
	_since = 0.0
	target_cell = tc
	_work.resize(w * h)
	_work.fill(UNREACHED)
	# a target standing in a blocked cell (against a wall) starts from itself anyway
	var start := tc.y * w + tc.x
	_work[start] = 0.0
	_heap = [[0.0, start]]
	_building = true

## up to `budget` cells of the Dijkstra (binary heap of [cost, index]); swaps the finished field in
func _advance(budget: int) -> void:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	var n := 0
	while not _heap.is_empty() and n < budget:
		n += 1
		var top: Array = _pop(_heap)
		var c0: float = top[0]
		var i: int = top[1]
		if c0 > _work[i]:
			continue
		var cx := i % w
		var cz := i / w
		for d: Vector2i in dirs:
			var nx := cx + d.x
			var nz := cz + d.y
			if nx < 0 or nz < 0 or nx >= w or nz >= h:
				continue
			var j := nz * w + nx
			if blocked[j] == 1:
				continue
			var step := 1.0
			if d.x != 0 and d.y != 0:
				# no cutting a wall's corner diagonally
				if blocked[cz * w + nx] == 1 or blocked[nz * w + cx] == 1:
					continue
				step = 1.4142
			var nc := c0 + step
			if nc < _work[j]:
				_work[j] = nc
				_push(_heap, [nc, j])
	if _heap.is_empty():
		var done := cost
		cost = _work
		_work = done
		_building = false
		builds += 1

## the way to go from `p`: toward the cheapest neighbour (zero when unreachable or already there)
func dir_at(p: Vector3) -> Vector3:
	var c := cell_of(p)
	var i := c.y * w + c.x
	var best := cost[i]
	if best >= UNREACHED:
		return Vector3.ZERO
	var go := Vector2i.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		var nx := c.x + d.x
		var nz := c.y + d.y
		if nx < 0 or nz < 0 or nx >= w or nz >= h:
			continue
		var j := nz * w + nx
		if cost[j] < best:
			if d.x != 0 and d.y != 0 and (blocked[c.y * w + nx] == 1 or blocked[nz * w + c.x] == 1):
				continue
			best = cost[j]
			go = d
	if go == Vector2i.ZERO:
		return Vector3.ZERO
	# toward the chosen cell's centre (smoother than the bare grid direction)
	var to := center(c + go) - Vector2(p.x, p.z)
	return Vector3(to.x, 0.0, to.y).normalized()

func reachable(p: Vector3) -> bool:
	var c := cell_of(p)
	return cost[c.y * w + c.x] < UNREACHED

static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var parent := (i - 1) / 2
		if float(heap[parent][0]) <= float(item[0]):
			break
		heap[i] = heap[parent]
		i = parent
	heap[i] = item

static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	var i := 0
	var n := heap.size()
	while true:
		var l := i * 2 + 1
		if l >= n:
			break
		var r := l + 1
		var m := r if r < n and float(heap[r][0]) < float(heap[l][0]) else l
		if float(heap[m][0]) >= float(last[0]):
			break
		heap[i] = heap[m]
		i = m
	heap[i] = last
	return top
