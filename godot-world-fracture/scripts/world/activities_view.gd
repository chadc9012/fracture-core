extends Node
## Open-world activities on the street (world/activities.gd's rules; owner, Dec 3: "open world" → part 3). street_slice
## owns one: the Signal Shards glowing along the street, the stunt ramps on the avenue, the courier kiosk and the freerun
## sign on the west sidewalk (door spots "act:courier", "act:freerun": ENTER starts them), and the taxi fares that hail you
## at the wheel. One job or run at a time; its status shows at the top; progress saves to the profile.

const Act := preload("res://scripts/world/activities.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const KIOSK_Z := 48.0
const FREERUN_Z := 110.0
const PICK_M := 1.8
const DROP_FOOT_M := 3.5
const DROP_CAR_M := 8.0
const FARE_EVERY := Vector2(45.0, 90.0)

var slice: Node
var style := ""
var half := 8.0
var shards: Array = []        # [{i, node}]
var ramps: Array = []         # [{i, pos, dir, node}]
var job := {}                 # courier / taxi: {kind, at, dist, left, from, hits0, stage, walker}
var run := {}                 # freerun: {rings: [Node3D], pos: [Vector3], next, t}
var _jump := {}               # {i, z0, landed0}
var _fare_in := 30.0
var _beacon: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var hud: Label
var log_lines: Array = []     # what was said (the tests)

func setup(s: Node) -> void:
	slice = s
	style = String(slice.get("style"))
	half = float(slice.ROAD_W) * 0.5
	_rng.seed = hash("act:" + style)
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 116
	hud.offset_left = -240
	hud.offset_right = 240
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 6)
	hud.visible = false
	layer.add_child(hud)
	var span := _span()
	var found := Act.shards_found(Gear.profile_load(), style)
	var spots := Act.shard_spots(style, span, half)
	for i in spots.size():
		if i in found:
			continue
		shards.append({ "i": i, "node": _shard_node(spots[i]) })
	var js := Act.jump_spots(style, span)
	for i in js.size():
		ramps.append({ "i": i, "pos": js[i].pos, "dir": float(js[i].dir), "node": _ramp_node(js[i].pos, float(js[i].dir)) })

func _span() -> Vector2:
	var d: Variant = slice.get("district")
	return d.span() if d else Vector2(-float(slice.LENGTH) * 0.5, float(slice.LENGTH) * 0.5)

## the two signs' door spots (street_slice adds them to its own)
func door_spots() -> Array:
	var x := -(half + 2.6)
	return [{ "id": "act:courier", "label": "COURIER JOBS", "pos": Vector3(x, 0.18, KIOSK_Z) },
		{ "id": "act:freerun", "label": "FREERUN · CHECKPOINT RUN", "pos": Vector3(x, 0.18, FREERUN_Z) }]

func busy() -> bool:
	return not job.is_empty() or not run.is_empty()

## ENTER at a sign
func enter(id: String) -> void:
	if busy():
		_say("One job at a time.")
		return
	match id:
		"act:courier":
			start_courier()
		"act:freerun":
			start_freerun()

func _say(line: String) -> void:
	log_lines.append(line)
	if slice.get("controls") and slice.controls:
		slice.controls.toast(line)

func _save(f: Callable) -> Dictionary:
	var p := Gear.profile_load()
	var r: Dictionary = f.call(p)
	Gear.profile_save(p)
	if slice.get("profile") is Dictionary:
		(slice.profile as Dictionary).nex = int(p.get("nex", 0))
	return r

# --------------------------------------------------------------------------------------------- the step
func step(dt: float) -> void:
	var car: RefCounted = slice.get("driving_car")
	var op: Vector3 = car.node.position if car else slice.operator.position
	_step_shards(dt, op)
	_step_ramps(car)
	_step_job(dt, car, op)
	_step_run(dt, car)
	if not busy() and car and _quiet():
		_fare_in -= dt
		if _fare_in <= 0.0:
			_fare_in = _rng.randf_range(FARE_EVERY.x, FARE_EVERY.y)
			hail(car)
	hud.visible = busy()

func _quiet() -> bool:
	if slice.get("controls") and bool(slice.controls.get("scripted")):
		return false
	var wv: Node = slice.get("wanted_view")
	if wv and wv.wanted.level > 0:
		return false
	var life: Node = slice.get("life")
	return not (life and life.has_method("busy") and life.busy())

func _step_shards(dt: float, op: Vector3) -> void:
	var keep: Array = []
	for s in shards:
		var n: Node3D = s.node
		n.rotation.y += dt * 2.0
		if Vector2(op.x - n.position.x, op.z - n.position.z).length() < PICK_M and absf(op.y - n.position.y) < 2.5:
			take_shard(int(s.i))
			n.queue_free()
			continue
		keep.append(s)
	shards = keep

func take_shard(i: int) -> void:
	var r := _save(func(p: Dictionary) -> Dictionary: return Act.take_shard(p, style, i))
	if not r.is_empty():
		_say(String(r.line))
		Sound.sfx("confirm", -6.0)

func _step_ramps(car: RefCounted) -> void:
	if car == null:
		_jump = {}
		return
	if not _jump.is_empty():
		if int(car.landed) > int(_jump.landed0):
			var dist := absf(car.node.position.z - float(_jump.z0))
			var i := int(_jump.i)
			_jump = {}
			var r := _save(func(p: Dictionary) -> Dictionary: return Act.land_jump(p, style, i, dist))
			_say(String(r.line))
		return
	var p: Vector3 = car.node.position
	for rp in ramps:
		var lip: Vector3 = rp.pos
		var dir := float(rp.dir)
		var along: float = float(car.speed) * -car.node.global_transform.basis.z.z * dir     # speed toward the ramp's way
		if absf(p.x - lip.x) < 2.4 and absf(p.z - lip.z) < 1.6 and along >= Act.JUMP_SPEED:
			car.launch(Act.kick(along))
			_jump = { "i": int(rp.i), "z0": p.z, "landed0": int(car.landed) }
			Sound.sfx("boost", -4.0)
			return

# --------------------------------------------------------------------------------------------- courier and taxi
func start_courier() -> void:
	var from: Vector3 = slice.operator.position
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var dist := _rng.randf_range(200.0, 420.0)
	var span := _span()
	var z := from.z + dir * dist
	if z < span.x + 20.0 or z > span.y - 20.0:
		z = from.z - dir * dist
	var to := Vector3((half + 2.5) * (1.0 if _rng.randf() < 0.5 else -1.0), 0.18, z)
	job = { "kind": "courier", "at": to, "dist": absf(z - from.z), "left": Act.job_time("courier", absf(z - from.z)), "stage": "drop" }
	_show_beacon(to, Color(1.0, 0.75, 0.2))
	_say("COURIER · a parcel to the drop %.0f m %s" % [absf(z - from.z), "down the street" if z > from.z else "up the street"])

## a fare hails from the sidewalk ahead of the car; false when nobody's there
func hail(car: RefCounted) -> bool:
	var civ: Node = slice.get("civilians")
	if civ == null:
		return false
	var fwd: float = -car.node.global_transform.basis.z.z
	var best: RefCounted = null
	for w in civ.walkers:
		if not w.mover.visible:
			continue
		var dz: float = (w.mover.position.z - car.node.position.z) * signf(fwd if absf(fwd) > 0.1 else 1.0)
		if dz > 40.0 and dz < 110.0:
			best = w
			break
	if best == null:
		return false
	job = { "kind": "taxi", "walker": best, "at": best.mover.position, "stage": "pickup", "left": 45.0, "dist": 0.0, "hits0": int(car.hits) }
	best.act_t = 0.0
	_show_beacon(best.mover.position, Color(1.0, 0.9, 0.2))
	_say("TAXI · a fare is hailing you up ahead")
	return true

func _step_job(dt: float, car: RefCounted, op: Vector3) -> void:
	if job.is_empty():
		return
	var kind := String(job.kind)
	job.left = float(job.left) - dt
	if kind == "taxi" and job.stage == "pickup":
		var w: RefCounted = job.walker
		job.at = w.mover.position
		_beacon.position = Vector3(w.mover.position.x, 20.0, w.mover.position.z)
		hud.text = "TAXI · pick the fare up · %ds" % int(ceil(float(job.left)))
		if car == null or float(job.left) <= 0.0:
			_end_job("The fare gave up on you.")
			return
		if op.distance_to(w.mover.position) < 7.0 and absf(float(car.speed)) < 2.0:
			w.mover.visible = false
			var span := _span()
			var dir := 1.0 if _rng.randf() < 0.5 else -1.0
			var dist := _rng.randf_range(250.0, 520.0)
			var z := op.z + dir * dist
			if z < span.x + 20.0 or z > span.y - 20.0:
				z = op.z - dir * dist
			var to := Vector3((half - 2.0) * (1.0 if _rng.randf() < 0.5 else -1.0), 0.0, z)
			job.stage = "drop"
			job.at = to
			job.dist = absf(z - op.z)
			job.left = Act.job_time("taxi", float(job.dist))
			job.hits0 = int(car.hits)
			_show_beacon(to, Color(1.0, 0.9, 0.2))
			_say("\"%s, please — %.0f m.\"" % ["Downtown" if z > op.z else "Uptown", float(job.dist)])
		return
	if kind == "taxi" and job.get("walker"):
		var rider: RefCounted = job.walker
		rider.mover.visible = false            # in the back seat (the walkers' own step shows them again otherwise)
		rider.mover.position = op + Vector3(0, -50.0, 0)
		rider.act_t = 0.0
	var to: Vector3 = job.at
	var d := Vector2(op.x - to.x, op.z - to.z).length()
	hud.text = "%s · %.0f m · %ds" % ["TAXI" if kind == "taxi" else "COURIER", d, int(ceil(float(job.left)))]
	if kind == "taxi" and car == null:
		_end_job("You left the cab: the fare's gone.")
		return
	if float(job.left) <= 0.0:
		_end_job("Out of time — " + ("the fare walked." if kind == "taxi" else "the drop's closed."))
		return
	var near := d < (DROP_CAR_M if car else DROP_FOOT_M)
	if near and (car == null or absf(float(car.speed)) < 2.5):
		var hits := (int(car.hits) - int(job.hits0)) if car else 0
		var dist := float(job.dist)
		var left := float(job.left)
		var r := _save(func(p: Dictionary) -> Dictionary: return Act.finish_job(p, kind, dist, left, hits))
		if kind == "taxi":
			var w2: RefCounted = job.walker
			w2.mover.position = Vector3((half + 2.0) * signf(to.x if to.x != 0.0 else 1.0), 0.18, to.z)
			w2.mover.visible = true
		_end_job(String(r.line))

func _end_job(line: String) -> void:
	if String(job.get("kind", "")) == "taxi" and job.get("walker") and not (job.walker as RefCounted).mover.visible:
		(job.walker as RefCounted).mover.visible = true
	job = {}
	_hide_beacon()
	_say(line)

# --------------------------------------------------------------------------------------------- freerun
func start_freerun() -> void:
	if slice.get("driving_car"):
		_say("On foot for the freerun.")
		return
	var start: Vector3 = slice.operator.position
	var pos := Act.freerun_rings(start, 1.0 if start.z < _span().y - 260.0 else -1.0, half)
	var rings: Array = []
	for p in pos:
		rings.append(_ring_node(p))
	run = { "rings": rings, "pos": pos, "next": 0, "t": 0.0 }
	_mark_next()
	_say("FREERUN · %d checkpoints — GO" % pos.size())

func _step_run(dt: float, car: RefCounted) -> void:
	if run.is_empty():
		return
	if car:
		_end_run("FREERUN called off — on foot only.")
		return
	run.t = float(run.t) + dt
	var i := int(run.next)
	var p: Vector3 = run.pos[i]
	hud.text = "FREERUN · %d / %d · %.1f s" % [i, (run.pos as Array).size(), float(run.t)]
	var op: Vector3 = slice.operator.position
	if Vector2(op.x - p.x, op.z - p.z).length() < 2.4:
		(run.rings[i] as Node3D).queue_free()
		run.next = i + 1
		Sound.sfx("confirm", -10.0)
		if int(run.next) >= (run.pos as Array).size():
			var secs := float(run.t)
			var r := _save(func(pr: Dictionary) -> Dictionary: return Act.finish_run(pr, style, secs))
			_end_run(String(r.line))
			return
		_mark_next()
	elif float(run.t) > 120.0:
		_end_run("FREERUN — out of time.")

func _mark_next() -> void:
	for k in (run.rings as Array).size():
		var n: Variant = run.rings[k]
		if is_instance_valid(n):
			(n as Node3D).scale = Vector3.ONE * (1.3 if k == int(run.next) else 0.8)

func _end_run(line: String) -> void:
	for n: Variant in run.get("rings", []):
		if is_instance_valid(n):
			(n as Node3D).queue_free()
	run = {}
	_say(line)

# --------------------------------------------------------------------------------------------- the looks
func _glow(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _shard_node(at: Vector3) -> Node3D:
	var n := MeshInstance3D.new()
	var m := PrismMesh.new()
	m.size = Vector3(0.45, 0.8, 0.45)
	n.mesh = m
	n.material_override = _glow(Color(0.35, 0.95, 1.0))
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 0.95, 1.0)
	light.omni_range = 3.0
	light.light_energy = 0.8
	n.add_child(light)
	slice.world.add_child(n)
	return n

func _ramp_node(lip: Vector3, dir: float) -> Node3D:
	var n := MeshInstance3D.new()
	var m := PrismMesh.new()
	m.left_to_right = 1.0
	m.size = Vector3(8.0, 1.3, 4.2)       # 8 m long, the high end at the lip
	n.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.55, 0.1)
	mat.roughness = 0.7
	n.material_override = mat
	n.position = lip + Vector3(0, 0.65, -dir * 4.0)
	n.rotation.y = PI * 0.5 if dir > 0.0 else -PI * 0.5
	slice.world.add_child(n)
	var tag := Label3D.new()
	tag.text = "STUNT JUMP"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 64
	tag.modulate = Color(1.0, 0.8, 0.2)
	tag.position = Vector3(0, 2.4, 0)
	n.add_child(tag)
	return n

func _ring_node(at: Vector3) -> Node3D:
	var n := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.0
	t.outer_radius = 1.25
	n.mesh = t
	n.material_override = _glow(Color(0.4, 1.0, 0.55))
	n.position = at
	n.rotation.x = PI * 0.5
	slice.world.add_child(n)
	return n

func _show_beacon(at: Vector3, c: Color) -> void:
	_hide_beacon()
	_beacon = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 40.0
	_beacon.mesh = cyl
	_beacon.material_override = _glow(c, 0.3)
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.position = Vector3(at.x, 20.0, at.z)
	slice.world.add_child(_beacon)

func _hide_beacon() -> void:
	if _beacon and is_instance_valid(_beacon):
		_beacon.queue_free()
	_beacon = null
