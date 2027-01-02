extends Node
## Plays a story mission's chapters in its own place (story_site.gd; owner, Jan 2 06:01: "we have a big ol planet why
## reuse existing places if main storyline is asking for then give it"). The story runner (aftershock.gd) asks it for
## every chapter of a mission that has a place (REGISTRY): the place is built where the mission lands in its region, the
## operator's floor (and so every enemy's) becomes the place's floor while inside it, and the chapter's waypoint, relays,
## terminal and boss go on the place's own points. When a chapter of another mission begins, the place comes down and
## the region's floor and things come back.

const REGISTRY := {
	"198": preload("res://scripts/mission/sites/m198_authority_station.gd"),
}

var r: Node                     # the story runner (aftershock.gd)
var mission := ""
var site: Node3D
var _ground0: Callable
var _below0: Callable
var _placed := false

func _init(runner: Node) -> void:
	r = runner

static func has_site(def: Dictionary) -> bool:
	return REGISTRY.has(String(def.get("mission", "")))

func active() -> bool:
	return site != null and is_instance_valid(site) and site.is_inside_tree()

## the place for `def`'s mission is up (in the region the runner is in now) and the operator on it
func ensure(def: Dictionary) -> void:
	var m := String(def.get("mission", ""))
	if active() and m == mission and site.get_parent() == r.region.world():
		return
	teardown()
	if r.region == null or not REGISTRY.has(m):
		return
	mission = m
	site = REGISTRY[m].new()
	r.region.world().add_child(site)
	site.keep = [r.operator, r.enemies, r.waypoint_node, r.boss, r.stage]
	var at: Vector3 = _site_for(site.RADIUS, site.LIFT > 0.0)
	site.build(at, r.operator.obstacles, r.operator.ground_at)
	_ground0 = r.operator.ground_at
	_below0 = r.operator.ground_below
	var s := site
	var g0 := _ground0
	var b0 := _below0
	r.operator.ground_at = func(x: float, z: float) -> float:
		return s.floor_y if is_instance_valid(s) and s.inside(x, z) else float(g0.call(x, z))
	r.operator.ground_below = func(x: float, z: float, y: float) -> float:
		if is_instance_valid(s) and s.inside(x, z):
			return s.floor_y
		return float(b0.call(x, z, y)) if b0.is_valid() else float(g0.call(x, z))
	_placed = false

## where it goes: the ground in the region with the fewest of the region's own things on its footprint, flattest
## (a place on the land) and nearest the operator when tied; a deck in the sky minds only the things
func _site_for(radius: float, lifted: bool) -> Vector3:
	var op: Vector3 = r.operator.position
	var b: Rect2 = r.operator.bounds
	var g: Callable = r.operator.ground_at
	var obs: Array = r.operator.obstacles
	var best := Vector3(op.x, 0, op.z)
	var best_score := INF
	var pad := radius + 4.0
	var x0 := b.position.x + pad
	var x1 := b.end.x - pad
	var z0 := b.position.y + pad
	var z1 := b.end.y - pad
	if x1 < x0 or z1 < z0:
		return Vector3((b.position.x + b.end.x) * 0.5, 0, (b.position.y + b.end.y) * 0.5)
	var stride := maxf(30.0, (x1 - x0) / 14.0)
	var x := x0
	while x <= x1:
		var z := z0
		while z <= z1:
			var hit := 0
			var c := Vector2(x, z)
			for a in obs:
				var ab := a as AABB
				var q := Vector2(clampf(x, ab.position.x, ab.end.x), clampf(z, ab.position.z, ab.end.z))
				if q.distance_to(c) <= radius:
					hit += 1
			var spread := 0.0
			if not lifted:
				var lo := INF
				var hi := -INF
				for k in 9:
					var p := c + (Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * radius * 0.9 if k < 8 else Vector2.ZERO)
					var h := float(g.call(p.x, p.y))
					lo = minf(lo, h)
					hi = maxf(hi, h)
				spread = hi - lo
			var score := hit * 20.0 + spread * 2.0 + c.distance_to(Vector2(op.x, op.z)) * 0.01
			if score < best_score:
				best_score = score
				best = Vector3(x, 0, z)
			z += stride
		x += stride
	return best

## a chapter of the mission begins: the place's moment for it, the operator on the place (the first chapter: at its
## spawn; later ones where they stand, unless they are off it)
func begin(def: Dictionary) -> void:
	ensure(def)
	if not active():
		return
	var id := String(def.get("id", ""))
	if site.has_method("on_chapter"):
		site.on_chapter(id)
	var op: Node3D = r.operator
	if not _placed or not site.inside(op.position.x, op.position.z) or id.ends_with("A"):
		put_operator(site.spawn_point, site.spawn_heading)
		_placed = true

func put_operator(at: Vector3, heading := PI) -> void:
	r.operator.position = at + Vector3(0, 0.05, 0)
	r.operator.velocity = Vector3.ZERO
	if "heading" in r.operator:
		r.operator.heading = heading

func point(chapter_id: String) -> Vector3:
	return site.point_for(chapter_id) if active() else Vector3.INF

func relays(chapter_id: String) -> Array:
	return site.relays_for(chapter_id) if active() else []

## a spot the story asks for on the ground, brought onto the place's walkable floor when it falls inside its footprint
func on_floor(p: Vector3) -> Vector3:
	if not active() or not site.inside(p.x, p.z):
		return Vector3.INF
	var q := Vector3(p.x, site.floor_y, p.z)
	if site.has_method("walkable") and not site.walkable(q.x, q.z):
		var c := site.position
		var d := Vector2(q.x - c.x, q.z - c.z)
		var n := d.length()
		var k := n
		while k > 0.0 and not site.walkable(c.x + d.x / n * k, c.z + d.y / n * k):
			k -= 2.0
		q = Vector3(c.x + d.x / maxf(n, 0.001) * maxf(k, 0.0), site.floor_y, c.z + d.y / maxf(n, 0.001) * maxf(k, 0.0))
	return q

func step(dt: float) -> void:
	if not active():
		return
	site.step(dt)
	var op: Node3D = r.operator
	site.set_mood(site.inside(op.position.x, op.position.z))

func respawn_point(chapter_id: String) -> Vector3:
	if not active():
		return Vector3.INF
	var k := chapter_id.right(1)
	if site.points.has(k):
		return site.points[k]
	return site.spawn_point

func teardown() -> void:
	if r and r.operator and _ground0.is_valid():
		r.operator.ground_at = _ground0
		if _below0.is_valid():
			r.operator.ground_below = _below0
	_ground0 = Callable()
	_below0 = Callable()
	if site and is_instance_valid(site):
		site.queue_free()
	site = null
	mission = ""
	_placed = false

func _exit_tree() -> void:
	teardown()
