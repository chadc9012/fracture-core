extends Node3D
## Monkeys in the trees (owner, Dec 25: "monkeys in trees. The animals just go about there business"): a troop up in
## the canopy round the player in the tropical lands. Each monkey sits up in a tree's crown looking about, now and then
## leaps across to a neighbouring tree, sometimes climbs down to forage on the ground and back up; when the player comes
## within FEAR metres it leaps away from them, tree to tree, until it's well clear, and settles again. A troop is laid
## round the player from the land's tree points (region_3d.gd _tree_pts) and laid again when they've travelled on.
## Model: models/animals/monkey.glb (Meshy, docs/meshy-prompts.md); a plain stand-in until it's there.
##   var t := TreeMonkeys.new(); world.add_child(t); t.setup(player, tree_points, ground_callable)

const MODEL := "res://models/animals/monkey.glb"
const FEAR := 9.0
const LEAP := 13.0            # the farthest one tree-to-tree leap
const TROOP_R := 70.0         # trees within this of the player hold the troop
const PER_TROOP := 6

enum M { SIT, LEAP, DOWN, FORAGE, UP }
const Sound := preload("res://scripts/audio/sound.gd")
var calls := 0                # chatter / screeches played (the tests read it)
var _chat := 4.0              # seconds to the troop's next chatter

class Monkey:
	var node: Node3D
	var tree := Vector2.ZERO
	var perch := Vector3.ZERO
	var state := M.SIT
	var t := 0.0              # time in the state
	var wait := 3.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var dur := 1.0
	var fleeing := 0          # leaps left in a flight
	var phase := 0.0

var player: Node3D
var trees: Array[Vector2] = []
var ground: Callable = func(_x: float, _z: float) -> float: return 0.0
var monkeys: Array[Monkey] = []
var centre := Vector2.INF
var leaps := 0                # for the tests
var _rng := RandomNumberGenerator.new()
var _scene: PackedScene

func setup(who: Node3D, tree_points: Array, ground_at: Callable, seed := 7) -> void:
	player = who
	ground = ground_at
	trees.clear()
	for p in tree_points:
		trees.append(p)
	_rng.seed = seed
	if ResourceLoader.exists(MODEL):
		_scene = load(MODEL)

## the crown's perch over a tree point: up in the canopy, a little off the trunk
func perch_of(p: Vector2) -> Vector3:
	var g := float(ground.call(p.x, p.y))
	var h := 4.5 + fposmod(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453, 1.0) * 3.0
	var a := fposmod(p.x * 0.37 + p.y * 0.11, TAU)
	return Vector3(p.x + cos(a) * 0.6, g + h, p.y + sin(a) * 0.6)

func _near_trees(at: Vector2, r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in trees:
		if p.distance_to(at) < r:
			out.append(p)
	return out

## lay a troop in the trees round `at` (the old one goes)
func lay(at: Vector2) -> void:
	for m in monkeys:
		if is_instance_valid(m.node):
			m.node.queue_free()
	monkeys.clear()
	centre = at
	var near := _near_trees(at, TROOP_R)
	if near.size() < 3:
		return
	# the troop keeps together: round one tree, a little way from the player
	var home: Vector2 = near[_rng.randi() % near.size()]
	var round_home := _near_trees(home, 25.0)
	for i in mini(PER_TROOP, round_home.size()):
		var m := Monkey.new()
		m.tree = round_home[i]
		m.perch = perch_of(m.tree)
		m.wait = _rng.randf_range(1.0, 6.0)
		m.phase = _rng.randf() * TAU
		m.node = _body()
		add_child(m.node)
		m.node.position = m.perch
		monkeys.append(m)

func _body() -> Node3D:
	var root := Node3D.new()
	if _scene:
		var b := _scene.instantiate() as Node3D
		root.add_child(b)
		# fitted to 0.8 m nose to tail-tip, standing on its feet, nose +z (the Meshy monkey's own facing)
		var bb: AABB = preload("res://scripts/wildlife/wildlife_view.gd")._node_aabb(b)
		var k := 0.8 / maxf(maxf(bb.size.x, bb.size.z), 0.001)
		b.scale = Vector3.ONE * k
		b.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * k, -bb.position.y * k, -(bb.position.z + bb.size.z * 0.5) * k)
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 90.0
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.36, 0.25, 0.16)
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.13
		cm.height = 0.5
		body.mesh = cm
		body.rotation.x = PI * 0.5
		body.position.y = 0.2
		body.material_override = mat
		root.add_child(body)
	return root

func _process(dt: float) -> void:
	step(minf(dt, 0.1))

## one tick (the tests drive it directly)
func step(dt: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var pp := player.global_position
	var at := Vector2(pp.x, pp.z)
	if centre == Vector2.INF or centre.distance_to(at) > TROOP_R * 1.5:
		lay(at)
	# the troop talking among itself now and then, from one of them
	_chat -= dt
	if _chat <= 0.0 and not monkeys.is_empty():
		_chat = _rng.randf_range(5.0, 14.0)
		_call("monkey_chatter", monkeys[_rng.randi() % monkeys.size()], pp, -8.0)
	for m in monkeys:
		m.t += dt
		m.phase += dt
		var d := Vector2(m.node.position.x - pp.x, m.node.position.z - pp.z).length()
		if d < FEAR and m.state in [M.SIT, M.FORAGE, M.DOWN, M.UP] and m.fleeing == 0:
			m.fleeing = 3
			# the alarm: a screech as it goes (the sound pass, Dec 30)
			_call("monkey_screech", m, pp, -2.0)
			if m.state != M.SIT:
				# on the ground or climbing: straight back up its tree first
				_go(m, M.UP, m.node.position, m.perch, 0.6)
				continue
			_flee_leap(m, pp)
			continue
		match m.state:
			M.SIT:
				# looking about, the tail and the body shifting a little
				m.node.rotation.y += sin(m.phase * 0.7) * 0.6 * dt
				m.node.position = m.perch + Vector3(0, absf(sin(m.phase * 1.3)) * 0.03, 0)
				if m.t > m.wait:
					if m.fleeing > 0:
						_flee_leap(m, pp)
					elif _rng.randf() < 0.65:
						_leap_to(m, _pick_tree(m, pp, false))
					else:
						var gp := Vector3(m.tree.x + _rng.randf_range(-2.0, 2.0), 0.0, m.tree.y + _rng.randf_range(-2.0, 2.0))
						gp.y = float(ground.call(gp.x, gp.z))
						_go(m, M.DOWN, m.perch, gp, 1.4)
			M.LEAP:
				var k := clampf(m.t / m.dur, 0.0, 1.0)
				var arc := sin(k * PI) * (1.2 + m.from.distance_to(m.to) * 0.12)
				m.node.position = m.from.lerp(m.to, k) + Vector3(0, arc, 0)
				m.node.rotation.x = lerpf(-0.5, 0.4, k)   # stretched out, then landing
				if k >= 1.0:
					m.node.rotation.x = 0.0
					m.perch = m.to
					_settle(m, pp)
			M.DOWN, M.UP:
				var k2 := clampf(m.t / m.dur, 0.0, 1.0)
				m.node.position = m.from.lerp(m.to, k2)
				if k2 >= 1.0:
					if m.state == M.DOWN:
						_go(m, M.FORAGE, m.to, m.to, _rng.randf_range(3.0, 7.0))
					else:
						_settle(m, pp)
						if m.fleeing > 0:
							_flee_leap(m, pp)
			M.FORAGE:
				# picking about on the ground, a few steps
				m.node.position.x += cos(m.phase * 0.9) * 0.15 * dt
				m.node.position.z += sin(m.phase * 0.8) * 0.15 * dt
				m.node.rotation.y += sin(m.phase) * dt
				if m.t > m.dur:
					_go(m, M.UP, m.node.position, m.perch, 1.1)

func _go(m: Monkey, s: M, a: Vector3, b: Vector3, dur: float) -> void:
	m.state = s
	m.t = 0.0
	m.from = a
	m.to = b
	m.dur = dur
	var flat := Vector2(b.x - a.x, b.z - a.z)
	if flat.length() > 0.05:
		m.node.rotation.y = atan2(flat.x, flat.y)

func _settle(m: Monkey, _pp: Vector3) -> void:
	m.state = M.SIT
	m.t = 0.0
	m.wait = _rng.randf_range(0.2, 0.5) if m.fleeing > 0 else _rng.randf_range(4.0, 12.0)

## a neighbouring tree: away from the player when fleeing, any near one otherwise
func _pick_tree(m: Monkey, pp: Vector3, away: bool) -> Vector2:
	var best := m.tree
	var best_score := -INF
	for p in _near_trees(m.tree, LEAP):
		if p == m.tree or p.distance_to(m.tree) < 2.5:
			continue
		var score := _rng.randf()
		if away:
			score = p.distance_to(Vector2(pp.x, pp.z)) - Vector2(m.tree).distance_to(Vector2(pp.x, pp.z)) + _rng.randf()
		if score > best_score:
			best_score = score
			best = p
	return best

func _flee_leap(m: Monkey, pp: Vector3) -> void:
	m.fleeing -= 1
	var p := _pick_tree(m, pp, true)
	if p == m.tree:
		m.fleeing = 0
		_settle(m, pp)
		return
	_leap_to(m, p)

func _leap_to(m: Monkey, p: Vector2) -> void:
	if p == m.tree:
		_settle(m, Vector3.ZERO)
		return
	leaps += 1
	var to := perch_of(p)
	_go(m, M.LEAP, m.perch, to, 0.45 + m.perch.distance_to(to) * 0.05)
	m.tree = p

func _call(cue: String, m: Monkey, pp: Vector3, db: float) -> void:
	calls += 1
	var at := m.node.global_position if m.node.is_inside_tree() else m.node.position
	Sound.sfx_at(cue, at, pp, db)
