extends Node3D
## Ground-fog banks you can move through (owner list Dec 5, "interactive smoke, fog and debris"; the weather row only dims
## enemy sight). A ring of low banks around the operator, each a SmokeField with a slow refill: they drift on the wind,
## thicken and thin with the weather's fog, are parted by the operator, bots, cars, blasts and bullets, and close again
## behind. `sight_mult` is what enemies see through them (grenades.gd folds it in with the Shroud's).
const SmokeField := preload("res://scripts/combat/smoke_field.gd")
const BANKS := 7
const EXTENT := 70.0        # m: the ring's reach around the operator
const REFILL := 0.035       # a bank closes slowly: a lane stays open for half a minute
const OPTICAL := 26.0       # m of full bank that blind: mist, not a grenade's wall
const MIN_STRENGTH := 0.12  # below this much weather fog there are no banks

var strength := 0.0         # 0..1, the weather's fog
var banks: Array = []       # [SmokeField]
var _meshes: Array = []     # per bank: [MeshInstance3D]
var _mat: StandardMaterial3D
var _seed := 3
var floor_at: Callable = func(_x: float, _z: float) -> float: return 0.0

func setup(at: Vector3, seed := 3) -> void:
	_seed = seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.78, 0.82, 0.86, 0.22)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in BANKS:
		var a := rng.randf() * TAU
		var d := 14.0 + rng.randf() * (EXTENT - 14.0)
		var c := at + Vector3(cos(a) * d, 0, sin(a) * d)
		c.y = float(floor_at.call(c.x, c.z))
		_add_bank(c, 13.0 + rng.randf() * 8.0, rng.randi())

func _add_bank(c: Vector3, r: float, seed: int) -> void:
	var f = SmokeField.make(c, r, 20, seed)
	f.refill = REFILL
	f.optical = OPTICAL
	# a bank hugs the ground: puffs low and wide
	for p in f.puffs:
		p.pos.y = c.y + 0.3 + fmod(absf(p.pos.x * 7.3 + p.pos.z * 3.1), 1.8)
		p.r = float(p.r) * 1.7
	banks.append(f)
	var ms: Array = []
	for p in f.puffs:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = float(p.r)
		sp.height = float(p.r) * 0.7
		mi.mesh = sp
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		ms.append(mi)
	_meshes.append(ms)

## per frame: `fog` the weather's fog 0..1, `wind` the world wind, `at` the operator, `movers` [{ "pos", "speed" }]
func step(dt: float, fog: float, wind: Vector3, at: Vector3, movers: Array) -> void:
	strength = fog
	var live := fog >= MIN_STRENGTH
	visible = live
	for i in banks.size():
		var f = banks[i]
		f.step(dt, wind * 0.8, clampf((fog - MIN_STRENGTH) / 0.4, 0.0, 1.0))
		# a bank left behind comes round to the far side, forming again from nothing
		if Vector2(f.center.x - at.x, f.center.z - at.z).length() > EXTENT * 1.3:
			var away := Vector3(f.center.x - at.x, 0, f.center.z - at.z).normalized()
			var shift: Vector3 = -away * EXTENT * 2.0 * 0.9
			f.center += shift
			for p in f.puffs:
				p.pos += shift
				p.d = 0.0
		if not live:
			continue
		for m in movers:
			if float(m.speed) > 1.0:
				f.part(Vector3(m.pos.x, f.center.y + 1.0, m.pos.z), 4.5, dt * 6.0 * minf(float(m.speed) / 6.0, 1.0))
		var ms: Array = _meshes[i]
		for k in f.puffs.size():
			var p = f.puffs[k]
			var mi: MeshInstance3D = ms[k]
			mi.position = (p.pos as Vector3)
			mi.scale = Vector3.ONE * clampf(float(p.d) * float(f.fade), 0.02, 1.0)

func sight_mult(a: Vector3, b: Vector3) -> float:
	if strength < MIN_STRENGTH:
		return 1.0
	var k := 1.0
	for f in banks:
		k = minf(k, float(f.sight_mult(a, b)))
	return k

func part_line(a: Vector3, b: Vector3) -> void:
	if strength < MIN_STRENGTH:
		return
	for f in banks:
		f.part_line(a, b, 0.9, 0.35)

func blast(at: Vector3, radius: float) -> void:
	if strength < MIN_STRENGTH:
		return
	for f in banks:
		f.part(at + Vector3(0, 1.0, 0), radius * 1.5, 1.0)
