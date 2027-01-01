extends Node3D
## Traffic on the street slices (the Dec 4 plan, phase 5): civilian cars from the fleet running the block's two lanes on
## street_car.gd's rules — right-hand traffic, the near lane (+x) driving -z and the far lane driving +z — each holding its
## lane, keeping a gap behind the car ahead, stopping for the operator (on foot or in a car) in its lane, and looping back
## to the far end of the block when it leaves this one. A fixed budget of cars (the owner's performance notes: pooled
## vehicles, hard counts) whose boxes live in the scene's obstacle list and move with them, so the operator, the troopers
## and the player's car all keep out of them. Pure enough to test headless: give it the boxes, the bounds and a ground.

const StaticBatch = preload("res://scripts/static_batch.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const ContactShadow := preload("res://scripts/vfx/contact_shadow.gd")
const FLEET := "res://models/fleet/"
const Catalog := preload("res://scripts/garage/catalog.gd")
const CarDetail := preload("res://scripts/driving/car_detail.gd")
const Burnt := preload("res://scripts/fx/burnt.gd")
const CRUISE := 9.0            # m/s on an open lane
const GAP := 7.0               # m kept to the car ahead (nose to tail)
const LOOK := 16.0             # m looked ahead for a stop
const LANE_X := 3.0

class Car:
	var sc: RefCounted           # street_car.gd
	var dir := -1.0              # -1 drives -z (near lane), +1 drives +z
	var box_index := -1
	var lane_x := 0.0
	var wait := 0.0
	## a blast threw it (wreck): seconds left tumbling and burning, its flight and its spin
	var wreck := 0.0
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO
	## held up by the operator (on foot in the lane, or their car across it): seconds waiting, and the horn's rest
	var blocked := 0.0
	var honk_cool := 0.0
	## the player's car coming at it fast (head-on in its lane, or up its tail): it eases toward the kerb and brakes,
	## for SHY_S seconds, and leans on the horn (owner, Dec 5 list: traffic weaving — the line through it is a read)
	var shy := 0.0
	## gunfire close by (owner, Dec 26: his traffic_car_ai `_on_gunshot_heard`): seconds left floored, running the reds
	var panic := 0.0

var cars: Array[Car] = []
var obstacles: Array[AABB]
var bounds: Rect2
var ground_at: Callable
var length := 200.0
## the lanes run between span_lo and span_hi (the district's simulated extent); cars are drawn only inside the active
## extent (vis_lo..vis_hi) and keep ticking hidden beyond it
var span_lo := -100.0
var span_hi := 100.0
var vis_lo := -INF
var vis_hi := INF
## the operator's position and radius, and the player's car box when driving (the lane stops for them)
var watch_point := Vector3(0, -100, 0)
var watch_box := AABB()
## the player's car's velocity (street_slice.gd sets it while you drive): traffic reads it to get out of your way
var watch_vel := Vector3.ZERO
const SHY_S := 1.6
const SHY_X := 0.9               # m toward the kerb
const SHY_LOOK := 22.0           # m it watches up and down its lane
const SHY_CLOSING := 10.0        # m/s closing before it reacts
var _rng := RandomNumberGenerator.new()
var _world: Node3D
## a driver held up by the operator long enough leans on the horn (street_slice.gd: the horn, then the driver's word)
signal honked(at: Vector3)
const HONK_AFTER := 2.2
## his panic numbers, scaled to our street (his cruise 14 / panic 24 m/s; ours cruises at 9): floored to PANIC, stopping
## only for something within PANIC_STOP m, for PANIC_S s after a shot within GUNSHOT_R m
const PANIC := 15.5
const PANIC_S := 6.0
const PANIC_STOP := 4.0
const GUNSHOT_R := 50.0

func setup(world: Node3D, boxes: Array[AABB], b: Rect2, ground: Callable, street_length: float, budget := 8, seed := 5) -> void:
	_world = world
	obstacles = boxes
	bounds = b
	ground_at = ground
	length = street_length
	span_lo = -length * 0.5
	span_hi = length * 0.5
	_rng.seed = seed
	var per := budget / 2
	for lane: float in [-1.0, 1.0]:
		for i in per:
			var z: float = -length * 0.5 + 10.0 + (i + 0.5) * (length - 20.0) / per + _rng.randf_range(-4.0, 4.0)
			_spawn(lane, z)

func _spawn(dir: float, z: float) -> Car:
	# everyday cars, weighted (catalog.gd TRAFFIC_MIX): sedans, hatches, SUVs, pickups, vans, now and then a bus or a tuner
	var pool: Array = Catalog.street_mix()
	var f: String = pool[_rng.randi() % pool.size()]
	var path := Catalog.street_cut(f if f.begins_with("res://") else FLEET + f)
	var node: Node3D
	if ResourceLoader.exists(path):
		node = (load(path) as PackedScene).instantiate() as Node3D
	else:
		node = Node3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.9, 1.2, 4.2)
		mi.mesh = bm
		mi.position.y = 0.6
		node.add_child(mi)
	var c := Car.new()
	c.dir = dir
	c.lane_x = -LANE_X * dir     # -z lane on +x (right-hand traffic), +z lane on -x
	node.position = Vector3(c.lane_x, 0, z)
	node.rotation.y = 0.0 if dir < 0 else PI
	StreetCar.face_forward(node)
	StaticBatch.compact(node)   # one draw per look instead of ~40 per car
	ContactShadow.car(node)
	CarDetail.dress(node, (cars.size() * 5 + 3) % CarDetail.PALETTE.size())
	_world.add_child(node)
	c.sc = StreetCar.new(node, "", { "max_speed": 14.0, "acceleration": 6.0, "steering": 1.1, "braking": 14.0 })
	c.sc.smooth_wheel = false      # (an AI driver: the old turn rate its lane-holding is tuned on)
	c.sc.bounds = bounds
	c.sc.ground_at = ground_at
	c.sc.obstacles = obstacles
	c.box_index = obstacles.size()
	obstacles.append(c.sc.box())
	c.sc.skip = c.box_index
	cars.append(c)
	return c

## the district moved: the lanes cover lo..hi, meshes show between vis_lo..vis_hi
func set_span(lo: float, hi: float, v_lo: float, v_hi: float) -> void:
	span_lo = lo
	span_hi = hi
	vis_lo = v_lo
	vis_hi = v_hi

## the crossings whose light is amber or red for the avenue (infrastructure.gd): a car stops at the line, 7 m short
var red_lines: Array = []

## other cars the lanes stop for (a street race's rivals and the police: street_life.gd)
var watch_boxes: Array = []
## pedestrians out on a crossing (civilians.gd on_road): the lane waits for them
var walker_boxes: Array = []

## a race's grid: the cars within `half` metres of z go back to where their lane comes in
func clear_zone(z: float, half: float) -> void:
	for c in cars:
		var n: Node3D = c.sc.node
		if absf(n.position.z - z) < half:
			n.position = Vector3(c.lane_x, 0, (span_lo + 6.0) if c.dir > 0 else (span_hi - 6.0))
			c.sc.speed = 0.0
			obstacles[c.box_index] = c.sc.box()

## a sanctioned race has the road (street_life.gd): the cars pull off — hidden, their boxes out of the way — until it ends
var closed := false
const OFF_ROAD := AABB(Vector3(0, -1000, 0), Vector3(0.1, 0.1, 0.1))

func step(dt: float) -> void:
	if closed:
		for c in cars:
			c.sc.node.visible = false
			obstacles[c.box_index] = OFF_ROAD
		return
	for c in cars:
		if c.wreck > 0.0:
			_tumble(c, dt)
			continue
		var was: Vector3 = c.sc.node.position
		_drive(c, dt)
		# the player's car is out of the shared boxes while driven (the camera and the troopers must not snag on it), so a
		# lane car never ran into it — it drove straight through (owner, Nov 13): it stops dead against it instead
		if watch_box.size.x > 0.1 and c.sc.box().grow(-0.15).intersects(watch_box):
			c.sc.node.position = was
			c.sc.speed = 0.0
		obstacles[c.box_index] = c.sc.box()
		var n: Node3D = c.sc.node
		n.visible = n.position.z >= vis_lo and n.position.z <= vis_hi

## a shot at `origin`: every car within `radius` panics (his `_on_gunshot_heard`), and leans on the horn
func gunshot(origin: Vector3, radius := GUNSHOT_R) -> int:
	var n := 0
	for c in cars:
		if c.wreck > 0.0:
			continue
		var cn: Node3D = c.sc.node
		if cn.position.distance_to(origin) <= radius:
			if c.panic <= 0.0 and c.honk_cool <= 0.0 and cn.visible:
				c.honk_cool = 4.0
				honked.emit(cn.position)
			c.panic = PANIC_S
			n += 1
	return n

## how far ahead the lane is clear: the nearest car, the operator or the player's car within the lane's width (a
## panicking driver runs the reds)
func clear_ahead(c: Car) -> float:
	var n: Node3D = c.sc.node
	var best := LOOK
	for o in cars:
		if o == c:
			continue
		var on: Node3D = o.sc.node
		var dz := (on.position.z - n.position.z) * c.dir
		if dz > 0.0 and absf(on.position.x - c.lane_x) < 2.2:
			best = minf(best, dz - StreetCar.HALF_LENGTH * 2.0)
	var pz := (watch_point.z - n.position.z) * c.dir
	if pz > 0.0 and absf(watch_point.x - c.lane_x) < 2.0:
		best = minf(best, pz - StreetCar.HALF_LENGTH - 0.6)
	for rz in (red_lines if c.panic <= 0.0 else []):
		var d := (float(rz) - n.position.z) * c.dir - 7.0
		if d > 0.5 and d < LOOK:
			best = minf(best, d)
	for wb: AABB in watch_boxes + walker_boxes:
		var bz := (wb.get_center().z - n.position.z) * c.dir
		if bz > 0.0 and wb.position.x - 1.0 < c.lane_x and wb.end.x + 1.0 > c.lane_x:
			best = minf(best, bz - wb.size.z * 0.5 - StreetCar.HALF_LENGTH)
	if watch_box.size.x > 0.1:
		var wz := ((watch_box.get_center().z) - n.position.z) * c.dir
		if wz > 0.0 and watch_box.position.x - 1.0 < c.lane_x and watch_box.end.x + 1.0 > c.lane_x:
			best = minf(best, wz - watch_box.size.z * 0.5 - StreetCar.HALF_LENGTH)
	return maxf(best, 0.0)

func _drive(c: Car, dt: float) -> void:
	var n: Node3D = c.sc.node
	# past the end of the street (or outside it after the district moved): back in at the far end, pooled
	var past: bool = (n.position.z > span_hi - 4.0) if c.dir > 0 else (n.position.z < span_lo + 4.0)
	if past or n.position.z < span_lo or n.position.z > span_hi:
		n.position = Vector3(c.lane_x, 0, (span_lo + 6.0) if c.dir > 0 else (span_hi - 6.0))
		n.rotation.y = 0.0 if c.dir < 0 else PI
		c.sc.speed = 0.0
	var ahead := clear_ahead(c)
	var want := CRUISE * clampf((ahead - GAP) / 8.0, 0.0, 1.0)
	# gunfire: floored, stopping only for what is within PANIC_STOP m (his "don't stop unless within 4 meters")
	c.panic = maxf(0.0, c.panic - dt)
	if c.panic > 0.0:
		want = PANIC * clampf((ahead - PANIC_STOP) / 4.0, 0.0, 1.0)
	var spd: float = c.sc.speed
	# held up by the operator: on foot in the lane just ahead, or their car across it
	c.honk_cool = maxf(0.0, c.honk_cool - dt)
	var pz := (watch_point.z - n.position.z) * c.dir
	var by_you := pz > 0.0 and pz < 14.0 and absf(watch_point.x - c.lane_x) < 2.0
	if not by_you and watch_box.size.x > 0.1:
		var wz := (watch_box.get_center().z - n.position.z) * c.dir
		by_you = wz > 0.0 and wz < 16.0 and watch_box.position.x - 1.0 < c.lane_x and watch_box.end.x + 1.0 > c.lane_x
	if by_you and spd < 1.0 and n.visible:
		c.blocked += dt
		if c.blocked > HONK_AFTER and c.honk_cool <= 0.0:
			c.honk_cool = 7.0
			honked.emit(n.position)
	else:
		c.blocked = 0.0
	# the player's car bearing down at speed: ease to the kerb, brake, the horn (a read, not luck: always the kerb side)
	c.shy = maxf(0.0, c.shy - dt)
	if watch_box.size.x > 0.1:
		var to := watch_box.get_center() - n.position
		var closing := -(watch_vel.z - c.dir * spd) * signf(to.z) if absf(to.z) > 0.1 else 0.0
		if absf(to.z) < SHY_LOOK and absf(to.x) < 3.2 and closing > SHY_CLOSING:
			if c.shy <= 0.0 and c.honk_cool <= 0.0 and n.visible:
				c.honk_cool = 5.0
				honked.emit(n.position)
			c.shy = SHY_S
	if c.shy > 0.0:
		want *= 0.5
	var throttle := clampf((want - spd) / (1.5 if c.panic > 0.0 else 3.0), -1.0, 1.0)
	var brake := 1.0 if (want < 0.5 and spd > 0.3) else 0.0
	# hold the lane: the heading error plus the lane offset
	var heading := 0.0 if c.dir < 0 else PI
	var err := wrapf(heading - n.rotation.y, -PI, PI)
	var lane := c.lane_x + (signf(c.lane_x) * SHY_X * clampf(c.shy / 0.4, 0.0, 1.0) if c.shy > 0.0 else 0.0)
	var off := (lane - n.position.x) * -c.dir
	var steer := clampf(err * 2.0 + off * 0.35, -1.0, 1.0)
	c.sc.step(dt, throttle, steer, brake)
	if c.sc.speed < 0.0:
		c.sc.speed = 0.0

## a blast at `at` (heavy_weapons.gd): every car within `radius` is thrown up and away, spinning, and charred; it lands,
## burns a few seconds and is towed (back in at its lane's far end). Returns where the wrecks are.
func wreck(at: Vector3, radius: float) -> Array:
	var out: Array = []
	for c in cars:
		var n: Node3D = c.sc.node
		if not n.visible or c.wreck > 0.0:
			continue
		var p := n.position + Vector3(0, 0.8, 0)
		var d := p.distance_to(at)
		if d > radius:
			continue
		var k := 1.0 - d / radius
		var away := Vector3(p.x - at.x, 0, p.z - at.z)
		away = away.normalized() if away.length() > 0.1 else Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
		c.wreck = 6.0
		c.vel = away * (4.0 + 7.0 * k) + Vector3(0, 6.0 + 9.0 * k, 0)
		c.spin = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1, 1)) * (2.5 + 3.0 * k)
		c.sc.speed = 0.0
		# charred and burning until it is towed (fx/burnt.gd; owner, Nov 13: "the way cars looked when destroyed")
		Burnt.char_car(n)
		CarDetail.set_lamps(n, 0.0)
		if not n.has_node("Fire"):
			n.add_child(Burnt.fire(0.9))
		out.append(n.position)
	return out

func _tumble(c: Car, dt: float) -> void:
	var n: Node3D = c.sc.node
	c.wreck -= dt
	var g: float = ground_at.call(n.position.x, n.position.z) if ground_at.is_valid() else 0.0
	if n.position.y > g + 0.01 or c.vel.y > 0.0:
		c.vel.y -= 16.0 * dt
		n.position += c.vel * dt
		n.rotation += c.spin * dt
		if n.position.y <= g:
			n.position.y = g
			c.vel = Vector3(c.vel.x * 0.45, absf(c.vel.y) * 0.25 if absf(c.vel.y) > 3.0 else 0.0, c.vel.z * 0.45)
			c.spin *= 0.4
			# it settles on its wheels or its roof, whichever is nearer
			if c.vel.y == 0.0:
				n.rotation.x = 0.0 if absf(wrapf(n.rotation.x, -PI, PI)) < PI * 0.5 else PI
				n.rotation.z = 0.0
				c.spin = Vector3.ZERO
	n.position.x = clampf(n.position.x, bounds.position.x + 1.0, bounds.end.x - 1.0)
	obstacles[c.box_index] = c.sc.box()
	if c.wreck <= 0.0:
		# towed: clean, upright, back in at the far end of its lane
		Burnt.unchar(n)
		load("res://scripts/driving/vehicle_damage.gd").repair(n)     # dents, glass, tyres too
		if n.has_node("Fire"):
			n.get_node("Fire").queue_free()
		n.rotation = Vector3(0, 0.0 if c.dir < 0 else PI, 0)
		n.position = Vector3(c.lane_x, 0, (span_lo + 6.0) if c.dir > 0 else (span_hi - 6.0))
		c.vel = Vector3.ZERO
		c.sc.speed = 0.0
		obstacles[c.box_index] = c.sc.box()
