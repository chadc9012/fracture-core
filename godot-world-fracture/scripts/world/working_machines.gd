extends Node3D
## Works that keep working (owner, Dec 25: "Machines in factorys will continue working and all props and assists
## should do what they are intended for and not just be a still"). Beside each of a land's bigger industrial buildings,
## a yard of machinery that runs on its own clock whether anyone watches or not:
##   a gantry crane — its trolley runs along the beam, the hook drops, lifts a crate off one stack and sets it on the
##     other, and back again; an amber beacon turns on the trolley while it moves
##   a conveyor — boxes ride the belt in through a slot in the wall, rollers turning
##   a stamping press — the ram comes down, a puff of dust, up again
##   rooftop-style cooling units on the yard's plant house — the fans spin
##   a chimney stack — smoke climbing and leaning with the wind (weather.gd last_wind)
## All procedural parts (no vehicles), one node per works; past FAR metres from the camera nothing moves (it is a few
## pixels) and the smoke stops emitting.
##   var w := WorkingMachines.new(); add_child(w); w.build(at, yaw, ground_callable, size)

const WeatherRules := preload("res://scripts/world/weather.gd")
const Phone := preload("res://scripts/phone.gd")
const FAR := 220.0

var _t := 0.0
var _phase := 0.0
var trolley: Node3D
var hook: Node3D
var cable: MeshInstance3D
var cargo: Node3D
var beacon: MeshInstance3D
var _span := 12.0
var _beam_y := 9.0
var _stack_a := Vector3.ZERO
var _stack_b := Vector3.ZERO
var belt_boxes: Array[Node3D] = []
var _belt_len := 10.0
var rollers: Array[Node3D] = []
var ram: Node3D
var press_puff: GPUParticles3D
var fans: Array[Node3D] = []
var smoke: GPUParticles3D
var _smoke_mat: ParticleProcessMaterial
var crane_state := "to_a"   # for tests: which leg of the cycle the crane is in
var lifts := 0               # crates moved

static func mat(col: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _box(size: Vector3, at: Vector3, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi

func _cyl(r: float, h: float, at: Vector3, m: Material, parent: Node3D = self, sides := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi

## `at`: the yard's centre on the ground (local to the parent), `yaw`: the building's facing, `stack_h`: how tall
## the chimney stands (the building's height and a bit)
func build(at: Vector3, yaw: float, stack_h := 18.0) -> void:
	position = at
	rotation.y = yaw
	var steel := mat(Color(0.42, 0.44, 0.46), 0.45, 0.7)
	var yellow := mat(Color(0.95, 0.72, 0.08), 0.5, 0.2)
	var dark := mat(Color(0.08, 0.08, 0.09), 0.85)
	var concrete := mat(Color(0.4, 0.39, 0.36), 0.95)
	var crate_m := mat(Color(0.45, 0.31, 0.17), 0.85)
	var box_m := mat(Color(0.6, 0.45, 0.27), 0.9)
	# the yard's slab, deep enough to meet the ground where it falls away
	_box(Vector3(24, 3.0, 18), Vector3(0, -1.42, 0), mat(Color(0.36, 0.35, 0.33), 0.95))
	# --- the gantry crane: two yellow A-frames on rails and a beam across
	for sx: float in [-_span * 0.5, _span * 0.5]:
		for sz: float in [-2.5, 2.5]:
			var leg := _box(Vector3(0.45, _beam_y, 0.45), Vector3(sx, _beam_y * 0.5, sz), yellow)
			leg.rotation.x = -0.12 if sz < 0 else 0.12
		_box(Vector3(0.5, 0.6, 6.0), Vector3(sx, _beam_y, 0), yellow)
		_box(Vector3(0.35, 0.15, 7.0), Vector3(sx, 0.08, 0), steel)   # the rail
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(_span + 0.8, 0.7, 0.5), Vector3(0, _beam_y + 0.5, sz), yellow)
	trolley = Node3D.new()
	add_child(trolley)
	trolley.position = Vector3(-_span * 0.35, _beam_y + 0.5, 0)
	_box(Vector3(1.6, 0.8, 2.6), Vector3(0, 0.6, 0), yellow, trolley)
	beacon = _box(Vector3(0.25, 0.25, 0.25), Vector3(0, 1.15, 0), mat(Color(1.0, 0.55, 0.05), 0.4, 0.0, 3.0), trolley)
	cable = _cyl(0.035, 1.0, Vector3.ZERO, dark, trolley, 6)
	hook = Node3D.new()
	trolley.add_child(hook)
	_box(Vector3(0.6, 0.35, 0.6), Vector3.ZERO, steel, hook)
	# the two stacks of crates it shuffles between
	_stack_a = Vector3(-_span * 0.35, 0, 0)
	_stack_b = Vector3(_span * 0.35, 0, 0)
	for k in 3:
		_box(Vector3(1.4, 1.1, 1.4), _stack_a + Vector3(0, 0.55 + k * 1.1, 0) + Vector3(0, 0, -1.8), crate_m)
		_box(Vector3(1.4, 1.1, 1.4), _stack_b + Vector3(0, 0.55 + k * 1.1, 0) + Vector3(0, 0, 1.8), crate_m)
	cargo = _box(Vector3(1.4, 1.1, 1.4), _stack_a + Vector3(0, 0.55, 0), crate_m)
	# --- the conveyor: a belt on legs running into the building's wall (local -z side)
	var belt := Node3D.new()
	add_child(belt)
	belt.position = Vector3(8.5, 0, -2.0)
	_box(Vector3(1.3, 0.25, _belt_len), Vector3(0, 1.0, 0), dark, belt)
	for side: float in [-0.72, 0.72]:
		_box(Vector3(0.12, 0.35, _belt_len), Vector3(side, 1.05, 0), steel, belt)
	for z in range(-4, 5, 2):
		for side: float in [-0.6, 0.6]:
			_box(Vector3(0.1, 1.0, 0.1), Vector3(side, 0.5, z), steel, belt)
	for z in range(-4, 5):
		var rl := _cyl(0.09, 1.25, Vector3(0, 0.88, z + 0.5), steel, belt, 8)
		rl.rotation.z = PI * 0.5
		rollers.append(rl)
	for k in 5:
		var b := _box(Vector3(0.7, 0.5, 0.7), Vector3(0, 1.38, -_belt_len * 0.5 + k * _belt_len / 5.0), box_m, belt)
		belt_boxes.append(b)
	# --- the stamping press
	var press := Node3D.new()
	add_child(press)
	press.position = Vector3(-8.5, 0, 4.0)
	_box(Vector3(2.4, 1.2, 2.0), Vector3(0, 0.6, 0), steel, press)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.35, 4.2, 0.35), Vector3(sx, 2.1, 0), yellow, press)
	_box(Vector3(2.6, 0.6, 1.0), Vector3(0, 4.3, 0), yellow, press)
	ram = Node3D.new()
	press.add_child(ram)
	_box(Vector3(1.5, 0.7, 1.2), Vector3.ZERO, dark, ram)
	_cyl(0.18, 1.6, Vector3(0, 0.9, 0), steel, ram, 8)
	ram.position = Vector3(0, 3.2, 0)
	press_puff = _dust(Vector3(0, 1.25, 0), press)
	# --- the plant house with its cooling fans
	var plant := Node3D.new()
	add_child(plant)
	plant.position = Vector3(-8.0, 0, -5.0)
	_box(Vector3(5.0, 3.0, 3.2), Vector3(0, 1.5, 0), concrete, plant)
	for fx: float in [-1.2, 1.2]:
		_cyl(0.85, 0.5, Vector3(fx, 3.25, 0), steel, plant, 16)
		var fan := Node3D.new()
		plant.add_child(fan)
		fan.position = Vector3(fx, 3.55, 0)
		for b in 4:
			var blade := _box(Vector3(1.4, 0.04, 0.22), Vector3.ZERO, dark, fan)
			blade.rotation.y = b * PI * 0.25 * 2.0
			blade.rotation.x = 0.25
		fans.append(fan)
	# --- the chimney stack and its smoke
	var stack_at := Vector3(10.0, 0, 6.5)
	_cyl(0.9, stack_h, stack_at + Vector3(0, stack_h * 0.5, 0), mat(Color(0.5, 0.45, 0.42), 0.9), self, 14)
	for band in 2:
		_cyl(0.95, 0.5, stack_at + Vector3(0, stack_h - 1.5 - band * 1.4, 0), mat(Color(0.75, 0.15, 0.12), 0.7), self, 14)
	smoke = _smoke(stack_at + Vector3(0, stack_h + 0.3, 0))
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 420.0

func _dust(at: Vector3, parent: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 1.2
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0.3, 0)
	m.spread = 90.0
	m.initial_velocity_min = 0.8
	m.initial_velocity_max = 2.0
	m.gravity = Vector3(0, 0.2, 0)
	m.scale_min = 0.6
	m.scale_max = 1.4
	p.process_material = m
	p.draw_pass_1 = _puff_mesh(0.5, Color(0.7, 0.66, 0.6, 0.45))
	p.position = at
	parent.add_child(p)
	return p

func _smoke(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var hi := Phone.tier() == "high"
	p.amount = 60 if hi else 28
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 60, 80))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 1, 0)
	m.spread = 12.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 2.5
	m.gravity = Vector3(0, 0.15, 0)
	m.scale_min = 1.0
	m.scale_max = 1.8
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.12, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	_smoke_mat = m
	p.draw_pass_1 = _puff_mesh(1.4, Color(0.78, 0.77, 0.75, 0.5))
	p.position = at
	add_child(p)
	return p

func _puff_mesh(size: float, col: Color) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = tex
	q.material = m
	return q

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and cam.global_position.distance_to(global_position) > FAR:
		if smoke:
			smoke.emitting = false
		return
	run(dt)

## one tick of the works (the tests drive it directly)
func run(dt: float) -> void:
	_t += dt
	if smoke:
		smoke.emitting = true
		var w := WeatherRules.last_wind
		var wl := to_local(global_position + Vector3(w.x, 0, w.y)) - to_local(global_position)
		_smoke_mat.gravity = Vector3(wl.x, 0.0, wl.z) * (0.4 + w.z * 3.0) + Vector3(0, 0.15, 0)
	# fans
	for f in fans:
		f.rotation.y += dt * 9.0
	# the conveyor: 0.8 m/s, a box that reaches the wall slot goes in and a new one comes on at the start
	for r in rollers:
		r.rotation.x += dt * 0.8 / 0.09
	for b in belt_boxes:
		b.position.z -= dt * 0.8
		if b.position.z < -_belt_len * 0.5:
			b.position.z += _belt_len
	# the press: down fast, a dwell, up slow, a pause (3.2 s a cycle)
	var pc := fmod(_t, 3.2)
	var was_low := ram.position.y < 1.8
	if pc < 0.25:
		ram.position.y = lerpf(3.2, 1.6, pc / 0.25)
	elif pc < 0.6:
		ram.position.y = 1.6
	elif pc < 1.8:
		ram.position.y = lerpf(1.6, 3.2, (pc - 0.6) / 1.2)
	else:
		ram.position.y = 3.2
	if ram.position.y <= 1.6 and not was_low and press_puff:
		press_puff.restart()
	_crane(dt)

## the crane's cycle: run over the pick-up, lower, hook on, raise, run over the drop, lower, set down, raise — and back
var _leg := 0.0
var _carry := false
func _crane(dt: float) -> void:
	var from_a := (lifts % 2) == 0
	var pick := _stack_a if from_a else _stack_b
	var drop := _stack_b if from_a else _stack_a
	var hook_top := 1.2
	_leg += dt
	var tx := trolley.position.x
	var drop_y := -(_beam_y + 0.5) + 1.1 + 0.2   # hook at the crate's top
	match crane_state:
		"to_a":
			trolley.position.x = move_toward(tx, pick.x, dt * 1.6)
			hook.position.y = move_toward(hook.position.y, -hook_top, dt * 1.2)
			if absf(trolley.position.x - pick.x) < 0.01:
				crane_state = "lower_a"
		"lower_a":
			hook.position.y = move_toward(hook.position.y, drop_y, dt * 1.2)
			if absf(hook.position.y - drop_y) < 0.01:
				_carry = true
				crane_state = "raise_a"
		"raise_a":
			hook.position.y = move_toward(hook.position.y, -hook_top - 0.6, dt * 1.0)
			if absf(hook.position.y + hook_top + 0.6) < 0.01:
				crane_state = "to_b"
		"to_b":
			trolley.position.x = move_toward(tx, drop.x, dt * 1.3)
			if absf(trolley.position.x - drop.x) < 0.01:
				crane_state = "lower_b"
		"lower_b":
			hook.position.y = move_toward(hook.position.y, drop_y, dt * 0.9)
			if absf(hook.position.y - drop_y) < 0.01:
				_carry = false
				cargo.position = drop + Vector3(0, 0.55, 0)
				lifts += 1
				crane_state = "raise_b"
		"raise_b":
			hook.position.y = move_toward(hook.position.y, -hook_top, dt * 1.2)
			if absf(hook.position.y + hook_top) < 0.01:
				crane_state = "to_a"
	if _carry:
		cargo.position = trolley.position + hook.position + Vector3(0, -0.75, 0)
	# the cable from the trolley down to the hook
	var len := maxf(0.05, -hook.position.y)
	(cable.mesh as CylinderMesh).height = len
	cable.position = Vector3(0, -len * 0.5, 0)
	# the beacon turns (flashes) while the trolley or the hook is moving
	var moving := crane_state in ["to_a", "to_b", "lower_a", "lower_b", "raise_a", "raise_b"]
	beacon.visible = not moving or fmod(_t, 0.8) < 0.45
