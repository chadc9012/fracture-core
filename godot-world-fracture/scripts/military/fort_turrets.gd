extends RefCounted
## Fort Kessler's perimeter sentries (owner, Dec 5 22:08, with a starter perimeter_turret.gd + facility_zone_area.gd):
## automated twin-gun turrets inside the wire — two flanking the gate, the rest along the fence. They sweep slowly
## while the base is calm. The moment the base has stars on you (the restricted area breached: fort_view.gd's wanted
## level, the game's own facility zone) they wake, find you within RANGE with a clear line, swing round at TURN_RATE
## and fire bursts once the guns are on you; when the stars are lost they stand down and sweep again.
## Each is a Gunplay.Target, so your guns, grenades and the Humvee minigun (`targets()`) can shoot it out; a downed
## sentry smokes, stays dead, and adds a star. An OPS start (`reset()`) rebuilds them.

const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const FILE := "res://models/military/sentry-turret.glb"
const TALL := 3.2            # metres, footing to the sensor on top
const MUZZLE_Y := 1.95       # the guns' height
const HP := 320.0
const RANGE := 85.0
const TURN_RATE := 1.6       # rad/s while tracking
const SWEEP := 0.35          # rad/s while calm
const ON_TARGET := 0.06      # rad: the guns open up inside this
const BURST := 9             # rounds a burst
const ROUND_S := 0.09        # between rounds
const PAUSE_S := 1.4         # between bursts
const DAMAGE := 5.0          # a round that lands, at four stars and up
## the share of DAMAGE by stars: a trespasser at one star has ~12 s standing still in a gate sentry's sights (the
## operator's hull is 100), a base at war shreds you
const STAR_K := { 1: 0.3, 2: 0.4, 3: 0.65, 4: 1.0, 5: 1.0 }
const SPREAD := 2.4          # metres of scatter at RANGE (less up close)
## the Meshy sentry's guns point along its +z: a half turn puts them on the -z the aim works in
const MODEL_FACING := PI
## the posts, inside the wire, guns out: the gate pair, the long sides, the north fence and the runway's far end
const SPOTS := [
	Vector3(-178.0, 0, 290.0), Vector3(-222.0, 0, 290.0),
	Vector3(-250.0, 0, 120.0), Vector3(-250.0, 0, -260.0),
	Vector3(250.0, 0, 200.0), Vector3(250.0, 0, -120.0),
	Vector3(20.0, 0, -510.0), Vector3(-150.0, 0, -510.0),
]

var v                         # fort_view.gd
var turrets: Array = []       # { "node", "pos", "yaw", "target", "burst", "t", "dead", "sweep" }
var awake := false
var shots := 0                # rounds fired (tests)
var hits := 0                 # rounds that landed on the operator (tests)
var _rng := RandomNumberGenerator.new()

func setup(view) -> void:
	v = view
	_rng.seed = 2212
	for p: Vector3 in SPOTS:
		# guns face out across the nearest fence
		var out := _outward(p)
		var n := _build(p)
		var tg := Gunplay.Target.new(AABB(p + Vector3(-1.3, 0, -1.3), Vector3(2.6, TALL, 2.6)), HP, n)
		tg.set_meta("blood", Color(1.0, 0.75, 0.35))
		v.gunplay.targets.append(tg)
		v.obstacles.append(AABB(p + Vector3(-1.0, 0, -1.0), Vector3(2.0, 1.4, 2.0)))
		var t := { "node": n, "pos": p, "yaw": out, "home": out, "target": tg, "burst": 0, "t": 0.0, "dead": false, "sweep": 1.0 if p.x < 0.0 else -1.0 }
		_turn(t)
		turrets.append(t)

## the yaw (Godot's: -z forward) that faces out of the wire from p
func _outward(p: Vector3) -> float:
	var w: Rect2 = v.WIRE
	var d := { "w": p.x - w.position.x, "e": w.end.x - p.x, "n": p.z - w.position.y, "s": w.end.y - p.z }
	var best := "s"
	for k in d:
		if d[k] < d[best]:
			best = k
	var dir: Vector3 = { "w": Vector3.LEFT, "e": Vector3.RIGHT, "n": Vector3.FORWARD, "s": Vector3.BACK }[best]
	return atan2(-dir.x, -dir.z)

func _build(p: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = p
	v.world.add_child(root)
	if ResourceLoader.exists(FILE):
		var m := (load(FILE) as PackedScene).instantiate() as Node3D
		root.add_child(m)
		var box := AABB()
		var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = m.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var k := TALL / maxf(box.size.y, 0.01)
		m.scale = Vector3.ONE * k
		var c := box.get_center() * k
		m.position = Vector3(-c.x, -box.position.y * k, -c.z)
		m.rotation.y = MODEL_FACING
		return root
	# the stand-in until the Meshy sentry is in: a concrete footing, a steel pedestal, a gun head with twin barrels
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.62, 0.55, 0.42)
	steel.metallic = 0.5
	steel.roughness = 0.6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.12)
	dark.metallic = 0.7
	dark.roughness = 0.45
	var conc := StandardMaterial3D.new()
	conc.albedo_color = Color(0.6, 0.58, 0.54)
	conc.roughness = 0.95
	v._box(Vector3(2.4, 0.5, 2.4), Vector3(0, 0.25, 0), conc, false, root)
	v._cyl(0.55, 1.3, Vector3(0, 1.15, 0), steel, 0.45, 16, root)
	v._box(Vector3(1.5, 0.9, 1.7), Vector3(0, MUZZLE_Y, 0.1), steel, false, root)
	for s in [-0.3, 0.3]:
		v._box(Vector3(0.13, 0.13, 1.6), Vector3(s, MUZZLE_Y, -1.5), dark, false, root)
	v._box(Vector3(0.5, 0.45, 0.6), Vector3(0.95, MUZZLE_Y - 0.15, 0.2), dark, false, root)
	v._box(Vector3(0.35, 0.3, 0.35), Vector3(0, MUZZLE_Y + 0.6, 0.2), dark, false, root)
	return root

func _turn(t: Dictionary) -> void:
	(t.node as Node3D).rotation.y = float(t.yaw)

func alive_count() -> int:
	var n := 0
	for t in turrets:
		if not t.dead:
			n += 1
	return n

## live sentries, for the weapons that pick their own targets (the Humvee minigun): [{ "pos", "target" }]
func targets() -> Array:
	var out: Array = []
	for t in turrets:
		if not t.dead:
			out.append({ "pos": t.pos, "target": t.target })
	return out

## an OPS start: every sentry rebuilt, calm and facing out
func reset() -> void:
	awake = false
	for t in turrets:
		var tg = t.target
		tg.hp = HP
		tg.down = 0.0
		t.dead = false
		t.yaw = t.home
		t.burst = 0
		t.t = 0.0
		var n: Node3D = t.node
		n.visible = true
		n.rotation.z = 0.0
		if n.has_meta("smoke"):
			(n.get_meta("smoke") as Node).queue_free()
			n.remove_meta("smoke")
		_turn(t)

func step(dt: float) -> void:
	var hostile: bool = v.stars > 0
	if hostile and not awake:
		awake = true
		v.controls.toast("PERIMETER DEFENCES ONLINE")
		Sound.sfx("alarm", -8.0)
	elif not hostile and awake:
		awake = false
	var me: Vector3 = v.operator.position
	for t in turrets:
		if t.dead:
			continue
		var tg = t.target
		if not tg.alive():
			_destroyed(t)
			continue
		var p: Vector3 = t.pos
		var to := me - p
		var dist := Vector2(to.x, to.z).length()
		var seen: bool = hostile and v.enemies.down <= 0.0 and dist < RANGE \
				and v.enemies._clear(p + Vector3(0, MUZZLE_Y + 0.4, 0), me + Vector3(0, 1.2, 0))
		if not seen:
			# calm, or lost you: sweep a quarter turn either side of the way out
			t.yaw = float(t.yaw) + float(t.sweep) * SWEEP * dt
			var off := wrapf(float(t.yaw) - float(t.home), -PI, PI)
			if absf(off) > PI * 0.25:
				t.sweep = -float(t.sweep)
				t.yaw = float(t.home) + clampf(off, -PI * 0.25, PI * 0.25)
			t.burst = 0
			_turn(t)
			continue
		var want := atan2(-to.x, -to.z)
		var err := wrapf(want - float(t.yaw), -PI, PI)
		t.yaw = float(t.yaw) + clampf(err, -TURN_RATE * dt, TURN_RATE * dt)
		_turn(t)
		t.t = float(t.t) - dt
		if absf(err) > ON_TARGET or float(t.t) > 0.0:
			continue
		_fire(t, me, dist)
		t.burst = int(t.burst) + 1
		if int(t.burst) >= BURST:
			t.burst = 0
			t.t = PAUSE_S
		else:
			t.t = ROUND_S

func _fire(t: Dictionary, me: Vector3, dist: float) -> void:
	shots += 1
	var yaw := float(t.yaw)
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var muzzle: Vector3 = t.pos + Vector3(0, MUZZLE_Y, 0) + fwd * 1.7
	var scatter := SPREAD * clampf(dist / RANGE, 0.45, 1.0)
	# a moving target is harder to hold: up to double the scatter at a sprint
	var speed := Vector2(v.operator.velocity.x, v.operator.velocity.z).length()
	scatter *= 1.0 + clampf(speed / 8.0, 0.0, 1.0)
	var hit := me + Vector3(_rng.randf_range(-scatter, scatter), _rng.randf_range(0.4, 1.6), _rng.randf_range(-scatter, scatter))
	if Vector2(hit.x - me.x, hit.z - me.z).length() < 0.75:
		hits += 1
		v.enemies._hit_operator(DAMAGE * float(STAR_K.get(v.stars, 1.0)), muzzle)
		v.gunplay.spark(hit, true)
	else:
		hit.y = 0.05
		v.gunplay.spark(hit, false)
	if int(t.burst) % 2 == 0:
		v.gunplay.bullet(muzzle, hit, "LMG")      # no bullet line (Jan 2)
	if int(t.burst) % 3 == 0:
		Sound.sfx_at("lmg_far" if dist > 45.0 else "lmg", muzzle, me, -10.0)

func _destroyed(t: Dictionary) -> void:
	t.dead = true
	t.target.down = 1e9
	var n: Node3D = t.node
	n.rotation.z = 0.35        # knocked askew on its pedestal
	var smoke := CPUParticles3D.new()
	smoke.amount = 24
	smoke.lifetime = 3.0
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.initial_velocity_min = 1.2
	smoke.initial_velocity_max = 2.4
	smoke.gravity = Vector3(0.4, 0.6, 0)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.8
	var q := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.15, 0.15, 0.15, 0.5)
	q.material = sm
	smoke.mesh = q
	smoke.position = t.pos + Vector3(0, MUZZLE_Y, 0)
	v.world.add_child(smoke)
	n.set_meta("smoke", smoke)
	v.gunplay.spark(t.pos + Vector3(0, MUZZLE_Y, 0), false)
	Sound.sfx_at("explosion", t.pos, v.operator.position, -4.0)
	v.controls.toast("Sentry destroyed · %d left" % alive_count())
	v._raise(v.stars + 1, "Base defences under attack")
