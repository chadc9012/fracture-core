extends RefCounted
## A car driven on the street slices (the Dec 4 plan, phase 5): the driving module's rules (drive_physics.gd advance and
## yaw_delta, drive_profile.gd performance from the garage build) applied to a parked car's node, with collisions against
## the scene's obstacle boxes — three discs along the car (nose, middle, tail) are kept out of every box, and a hit scrubs the
## speed — and the slice's bounds. Pure except for moving the node, so tests/driving/street_car_test.gd runs it headless.

const Physics := preload("res://scripts/driving/drive_physics.gd")

const HALF_LENGTH := 2.1
const RADIUS := 1.0

var node: Node3D
var id: String
var profile: Dictionary
var speed := 0.0
var bounds := Rect2(-1000, -1000, 2000, 2000)
var obstacles: Array[AABB] = []
## the index of this car's own box in `obstacles` (shared with the scene), never collided with
var skip := -1
var ground_at: Callable = func(_x: float, _z: float) -> float: return 0.0
var hits := 0
## nitrous (profile `nos` from the garage: 1 street, 1.6 race): the tank empties while boosting and refills slowly
var nos_tank := 1.0
var boosting := false
## the direction the car is actually travelling (its heading pulls it round at the tyres' grip): drift parts (`slide`)
## let it lag, so the tail steps out through a fast corner; slicks (`grip`) hold it tighter
var travel := NAN
## launch control: a harder start for a moment after pulling away from rest
var _launch_t := 0.0

# ------------------------------------------------------------------------------- the feel pass (Dec 4, the owner:
# "driving flying the whole works nothing can be basic")
## THE DRIFT any car can do (NFS / Forza Horizon style): a dab of brake with the wheel turned at speed kicks the tail out;
## held on the throttle with the wheel turned it keeps sliding, scrubbing far less speed than a skid, and it ends when the
## wheel straightens or the car slows. The garage's drift parts (`slide`) make it looser still.
const DRIFT_SPEED := 14.0          # m/s (~50 km/h) to kick a drift
const DRIFT_HOLD := 9.0            # m/s it holds down to
const DRIFT_SLIDE := 0.7           # the slide a drift runs at (a car with drift parts slides at least this, more if fitted)
var drifting := false
var _drift_t := 0.0
## WEIGHT: the body (the node's pitch and roll, never its yaw) leans on its springs — the nose dips under braking, squats
## on a launch, the body rolls out of a corner — and settles back; `jolt` gives it a knock (a crash, a kerb)
const PITCH_K := 0.0045            # rad per m/s² of fore-aft acceleration
const ROLL_K := 0.0055             # rad per m/s² of cornering
const LEAN_MAX := 0.075            # rad, the most it leans either way
var body_pitch := 0.0
var body_roll := 0.0
var _pv := 0.0
var _rv := 0.0
var _speed_was := 0.0
## GEARS for the engine's note: six, the needle climbing through each and dropping on the shift (`gear`, `rpm` 0..1)
const GEARS := 6
var gear := 1
var rpm := 0.0
var shifted := false        # this frame: an upshift (street_slice.gd dips the note)
## telemetry: the best speed this drive (m/s), shown on the dash when the car has the system
var top_speed := 0.0

func _init(car: Node3D, vehicle_id: String, perf: Dictionary) -> void:
	node = car
	id = vehicle_id
	profile = perf
	# it can be damaged: dents, glass, tyres, fire (driving/vehicle_damage.gd; owner Jan 1)
	car.add_to_group("damageable_vehicles")

func yaw() -> float:
	return node.rotation.y

## The fleet GLBs are modelled nose along +z, but drive_vehicle.gd (and this) move a car along -basis.z, so a spawned model
## is turned half a turn inside its node once: the node's -z is then the nose, the camera sits at +z.
static func face_forward(car: Node3D) -> void:
	if car.has_meta("faced"):
		return
	for ch in car.get_children():
		if ch is Node3D:
			(ch as Node3D).rotation.y += PI
			(ch as Node3D).position = Vector3(-(ch as Node3D).position.x, (ch as Node3D).position.y, -(ch as Node3D).position.z)
	car.set_meta("faced", true)

## the forward axis: the node's -z (drive_vehicle.gd moves along -basis.z)
func forward() -> Vector3:
	return -node.transform.basis.z

## `throttle` -1..1, `steer` -1..1 (left positive, as drive_input.gd), `brake` 0..1
## a stunt jump (world/activities_view.gd): height above the road, its climb (m/s), and landings so far
const AIR_G := 12.0
var air := 0.0
var air_v := 0.0
var landed := 0

## off a ramp at `up` m/s: the car flies until it comes down
func launch(up: float) -> void:
	if rig:
		rig.launch(up)
		return
	air_v = maxf(air_v, up)
	air = maxf(air, 0.01)

func airborne() -> bool:
	return air > 0.0

## the weather on the road (world/weather.gd `grip`, `crosswind`; the street sets them): 1 / zero = a dry, still day
var road_grip := 1.0
var wind_push := Vector2.ZERO

## the owner's raycast-suspension car (driving/raycast_rig.gd, his raycast_car_controller.gd), when the player drives:
## his RigidBody does the moving and this car follows it
const RaycastRig := preload("res://scripts/driving/raycast_rig.gd")
var rig: RefCounted = null

func use_raycast(parent: Node) -> void:
	if rig == null:
		rig = RaycastRig.new(self, parent)

func drop_raycast() -> void:
	if rig:
		rig.release()
		rig = null

func step(dt: float, throttle: float, steer: float, brake: float, boost := false) -> void:
	var prof := profile
	var nos := float(profile.get("nos", 0.0))
	boosting = boost and nos > 0.0 and nos_tank > 0.02 and throttle > 0.1
	if boosting:
		nos_tank = maxf(0.0, nos_tank - dt / (2.5 + nos * 1.5))
	else:
		nos_tank = minf(1.0, nos_tank + dt * 0.06)
	if absf(speed) < 1.5 and throttle > 0.5 and float(profile.get("launch", 0.0)) > 0.0:
		_launch_t = 2.5
	_launch_t = maxf(0.0, _launch_t - dt)
	if boosting or _launch_t > 0.0:
		prof = profile.duplicate()
		if boosting:
			prof.acceleration = float(profile.get("acceleration", 8.0)) * (1.35 + 0.25 * nos)
			prof.max_speed = float(profile.get("max_speed", 30.0)) * (1.0 + 0.1 * nos)
		if _launch_t > 0.0:
			prof.acceleration = float(prof.get("acceleration", 8.0)) * 1.35
	# flat tyres (driving/vehicle_damage.gd): slower, less grip, pulling to the flat side, the rims sparking
	var flats := int(node.get_meta("flats", 0))
	if flats > 0:
		if is_same(prof, profile):
			prof = profile.duplicate()
		prof.max_speed = float(prof.get("max_speed", 30.0)) * maxf(0.35, 1.0 - 0.17 * flats)
		prof.acceleration = float(prof.get("acceleration", 8.0)) * maxf(0.4, 1.0 - 0.14 * flats)
		steer = clampf(steer + float(node.get_meta("pull", 0.0)) * clampf(absf(speed) / 12.0, 0.0, 1.0), -1.0, 1.0)
		if node.has_meta("vdmg"):
			node.get_meta("vdmg").rolling(speed)
	if node.has_meta("vdmg") and bool(node.get_meta("vdmg").wrecked):
		throttle = 0.0
		brake = 1.0
	if rig:
		rig.drive(self, dt, throttle, steer, brake)
		rig.sync(self, dt)
		_braking = brake > 0.5 and not drifting
		top_speed = maxf(top_speed, speed)
		_gears()
		return
	# the drift: kicked by the brake with the wheel over at speed, held on the throttle with the wheel over
	var hover := bool(profile.get("hover", false))
	if not hover and not drifting and brake > 0.3 and absf(steer) > 0.5 and speed > DRIFT_SPEED:
		drifting = true
		_drift_t = 0.0
	if drifting:
		_drift_t += dt
		if speed < DRIFT_HOLD or absf(steer) < 0.25 or (_drift_t > 0.45 and throttle < 0.15 and brake < 0.3):
			drifting = false
	# a drift's brake is the kick, not a stop: only a little of it slows the car
	# a wet or snowy road: the brakes bite less
	speed = Physics.advance(speed, throttle, brake * (0.3 if drifting else 1.0) * (0.5 + 0.5 * road_grip), prof, dt)
	_braking = brake > 0.5 and not drifting
	top_speed = maxf(top_speed, speed)
	var slide := clampf(float(profile.get("slide", 0.0)), 0.0, 1.0)
	if drifting:
		slide = maxf(slide, DRIFT_SLIDE)
	# a slick road: the back steps out, the travel lags the heading (the old cars too)
	if road_grip < 1.0 and not hover:
		slide = maxf(slide, (1.0 - road_grip) * 0.9)
	node.rotation.y += _yaw_rate(dt, steer, prof) * dt * (1.0 + slide * 0.35 * clampf(absf(speed) / 20.0, 0.0, 1.0)) * (1.35 if drifting else 1.0)
	# the travel direction follows the heading at the grip's rate (instant on the old cars: no drift parts, no change)
	if is_nan(travel):
		travel = node.rotation.y
	var rate := 14.0 * (1.0 - 0.75 * slide) * (1.0 + clampf(float(profile.get("grip", 0.0)), 0.0, 1.0))
	if slide <= 0.0:
		rate = 1000.0
	travel = lerp_angle(travel, node.rotation.y, minf(1.0, rate * dt))
	var slip := absf(angle_difference(travel, node.rotation.y))
	if slip > 0.05:
		speed = move_toward(speed, 0.0, absf(speed) * sin(slip) * (0.18 if drifting else 0.5) * dt)     # a slide scrubs speed (a drift far less)
	var dir := Vector3(-sin(travel), 0.0, -cos(travel))     # the node's -z at yaw `travel`
	var before := node.position
	var moved := before + dir * speed * dt
	if wind_push != Vector2.ZERO and air <= 0.0:
		var sway := wind_push * clampf(absf(speed) / 20.0, 0.0, 1.0) * (1.6 if hover else 1.0)
		moved += Vector3(sway.x, 0.0, sway.y) * dt
	var p := _resolve(moved)
	if p != moved:
		# a kerb or a wall: head-on the car stops short and loses most of its speed; a glancing scrape along it only
		# bleeds speed (a car pinned at a shallow angle crawled at a walking pace for as long as it touched)
		var push := (p - moved)
		push.y = 0.0
		var head_on := clampf(-push.normalized().dot(dir), 0.0, 1.0) if push.length() > 0.001 else 1.0
		speed = move_toward(speed, 0.0, absf(speed) * (0.6 * head_on * head_on + 1.2 * dt * (1.0 - head_on)) + 2.0 * dt * head_on)
		hits += 1
	p.y = (ground_at.call(p.x, p.z) as float) + (0.9 + sin(Time.get_ticks_msec() * 0.003) * 0.08 if bool(profile.get("hover", false)) else 0.0)
	# a stunt jump in the air (world/activities_view.gd `launch`): up on the ramp's kick, down under gravity, nose with it
	if air > 0.0 or air_v > 0.0:
		air_v -= AIR_G * dt
		air = maxf(0.0, air + air_v * dt)
		if air <= 0.0:
			air_v = 0.0
			landed += 1
		p.y += air
		node.rotation.x = clampf(air_v * 0.025, -0.35, 0.35)
	elif node.rotation.x != 0.0:
		node.rotation.x = move_toward(node.rotation.x, 0.0, dt * 2.0)
	node.position = p
	_lean(dt, steer, slide)
	_gears()

# ------------------------------------------------------------------------------- steering (owner, Dec 26: "driving …
# stiff … doesn't feel like … GTA's")
## The wheel: it winds on toward the stick at STEER_IN a second and comes back to centre faster (STEER_OUT), so a dab
## is a dab and a full lock builds — the stick no longer snaps the front wheels round in a frame. The car turns the way a
## car does: its yaw rate is the speed over the wheelbase times the tangent of the wheels' angle (tight at a crawl, a
## U-turn in a street), the lock it may use shrinking with speed (speed-sensitive steering, so the motorway is steady), and
## never more than the tyres' grip holds (LAT_G sideways). It used to be one fixed turn rate at any speed over 8 m/s: wide
## and lazy in town (a 17 m circle at 30 km/h), twitchy flat out.
const STEER_IN := 5.5
const STEER_OUT := 8.0
const WHEELBASE := 2.7
const LOCK := 0.6                  # rad, the front wheels' full lock at a crawl (~34°)
const LOCK_FADE := 24.0            # m/s at which the usable lock has halved
const LAT_G := 13.0                # m/s², the grip's cap on cornering (arcade-high: ~1.3 g)
var steer_s := 0.0
## the player's car (true): the wheel winds on and the car turns on the bicycle model above; an AI's (traffic, the racers:
## false) keeps the old fixed turn rate its own lane- and line-holding were tuned on
var smooth_wheel := true

func _yaw_rate(dt: float, steer: float, prof: Dictionary) -> float:
	var want := clampf(steer, -1.0, 1.0)
	var back := absf(want) < absf(steer_s) or (signf(want) != signf(steer_s) and absf(steer_s) > 0.01)
	steer_s = move_toward(steer_s, want, (STEER_OUT if back else STEER_IN) * dt) if smooth_wheel else want
	# a tracked machine turns on the spot, a hovercraft swings on its fans, an AI drives on the old rate: their own rule
	if bool(prof.get("pivot", false)) or bool(prof.get("hover", false)) or not smooth_wheel:
		return Physics.yaw_delta(speed, steer_s, prof, 1.0)
	var k := clampf(float(prof.get("steering", 1.0)), 0.5, 1.8)
	# (in a drift the wheel's full lock is there to throw the car round: no speed fade)
	var lock := LOCK * k / (1.0 if drifting else (1.0 + pow(absf(speed) / LOCK_FADE, 2.0)))
	var rate := speed / WHEELBASE * tan(lock * steer_s)
	var cap := LAT_G * (0.6 + 0.4 * road_grip) * (0.85 + 0.15 * k) / maxf(absf(speed), 1.0)
	if drifting:
		# a drift is the rear tyres letting go: the car rotates past what the grip would hold
		cap *= 4.5
	return clampf(rate, -cap, cap)

## the body on its springs: fore-aft and cornering acceleration lean it, a critically damped spring settles it
func _lean(dt: float, steer: float, slide: float) -> void:
	if dt <= 0.0:
		return
	var accel := (speed - _speed_was) / dt
	_speed_was = speed
	var yaw_rate := Physics.yaw_delta(speed, steer, profile, 1.0)
	var lateral := speed * yaw_rate * (1.0 - 0.4 * slide)
	# nose down under braking (+x tips the node's -z nose down), up on the throttle; roll away from the turn
	var want_p := clampf(-accel * PITCH_K, -LEAN_MAX, LEAN_MAX)
	var want_r := clampf(-lateral * ROLL_K, -LEAN_MAX, LEAN_MAX)
	if bool(profile.get("hover", false)):
		want_p *= 0.4
		want_r *= -0.6          # a hover hull banks into the turn
	var w := 9.0
	var h := minf(dt, 0.05)
	_pv += ((want_p - body_pitch) * w * w - 2.0 * w * _pv) * h
	body_pitch += _pv * h
	_rv += ((want_r - body_roll) * w * w - 2.0 * w * _rv) * h
	body_roll += _rv * h
	body_pitch = clampf(body_pitch, -LEAN_MAX * 1.6, LEAN_MAX * 1.6)
	body_roll = clampf(body_roll, -LEAN_MAX * 1.6, LEAN_MAX * 1.6)
	node.rotation.x = -body_pitch
	node.rotation.z = body_roll

## a knock to the body (a crash: `amount` 0..1), on the same springs
func jolt(amount: float) -> void:
	_pv -= amount * 1.2
	_rv += amount * (0.8 if randf() < 0.5 else -0.8)

## parked: level again (getting out)
func settle() -> void:
	body_pitch = 0.0
	body_roll = 0.0
	_pv = 0.0
	_rv = 0.0
	node.rotation.x = 0.0
	node.rotation.z = 0.0

## the engine's gear and needle from the speed: each gear spans a growing share of the top speed
func _gears() -> void:
	var top := maxf(float(profile.get("max_speed", 30.0)), 1.0)
	var k := clampf(absf(speed) / top, 0.0, 1.0)
	# gear edges on a square-root curve: short low gears, long top gears
	var g := 1
	while g < GEARS and k > sqrt(float(g) / GEARS) * 0.98:
		g += 1
	shifted = g > gear
	gear = g
	var lo := sqrt(float(g - 1) / GEARS) * 0.98 if g > 1 else 0.0
	var hi := sqrt(float(g) / GEARS) * 0.98 if g < GEARS else 1.0
	rpm = clampf((k - lo) / maxf(hi - lo, 0.01), 0.0, 1.0)

## how far the car is sliding (radians between where it points and where it goes)
func slip_angle() -> float:
	return 0.0 if is_nan(travel) else absf(angle_difference(travel, node.rotation.y))

## the three discs along the car, kept inside the bounds and out of the boxes
func _resolve(p: Vector3) -> Vector3:
	var f := forward()
	var out := p
	# the boxes within reach of the car this step, found once (the street has ~1,000; a car touches a handful)
	var reach := HALF_LENGTH + RADIUS * 2.0 + 1.0
	var near: Array[int] = []
	for bi in obstacles.size():
		if bi == skip:
			continue
		var bb: AABB = obstacles[bi]
		if p.x < bb.position.x - reach or p.x > bb.end.x + reach or p.z < bb.position.z - reach or p.z > bb.end.z + reach:
			continue
		if bb.end.y < 0.3 or bb.position.y > 1.5:
			continue
		near.append(bi)
	for pass_ in 2:
		for k: float in [-1.0, 0.0, 1.0]:
			var c := out + f * (k * HALF_LENGTH)
			var cx := clampf(c.x, bounds.position.x + RADIUS, bounds.end.x - RADIUS)
			var cz := clampf(c.z, bounds.position.y + RADIUS, bounds.end.y - RADIUS)
			if cx != c.x or cz != c.z:
				out += Vector3(cx - c.x, 0, cz - c.z)
				c = Vector3(cx, c.y, cz)
			for bi in near:
				var box: AABB = obstacles[bi]
				if c.x < box.position.x - RADIUS or c.x > box.end.x + RADIUS or c.z < box.position.z - RADIUS or c.z > box.end.z + RADIUS:
					continue
				var qx := clampf(c.x, box.position.x, box.end.x)
				var qz := clampf(c.z, box.position.z, box.end.z)
				var d := Vector2(c.x - qx, c.z - qz)
				var dist := d.length()
				if dist >= RADIUS:
					continue
				var push: Vector2
				if dist < 1e-4:
					var dl := c.x - box.position.x; var dr := box.end.x - c.x
					var dn := c.z - box.position.z; var df := box.end.z - c.z
					var m := minf(minf(dl, dr), minf(dn, df))
					push = Vector2(-(dl + RADIUS), 0) if m == dl else (Vector2(dr + RADIUS, 0) if m == dr else (Vector2(0, -(dn + RADIUS)) if m == dn else Vector2(0, df + RADIUS)))
				else:
					push = d / dist * (RADIUS - dist)
				out += Vector3(push.x, 0, push.y)
				c += Vector3(push.x, 0, push.y)
	return out

## the car's world box, for the operator and the other cars to walk and drive around
func box() -> AABB:
	var f := forward()
	var s := Vector3(f.z, 0, -f.x) * 0.95
	var lo := node.position
	var hi := node.position
	for k: float in [-1.0, 1.0]:
		for j: float in [-1.0, 1.0]:
			var c := node.position + f * (k * HALF_LENGTH) + s * j
			lo = Vector3(minf(lo.x, c.x), 0, minf(lo.z, c.z))
			hi = Vector3(maxf(hi.x, c.x), 1.6, maxf(hi.z, c.z))
	lo.y = node.position.y
	hi.y = node.position.y + 1.6
	return AABB(lo, hi - lo)

## the nitrous flame: two blue cones out of the tail while the car boosts (made on first use, kept with the car)
func nitro_fx() -> void:
	var c: Node3D = node
	var fx: Node3D = c.get_node_or_null("NitroFx")
	if not boosting:
		if fx:
			fx.visible = false
		return
	if not fx:
		fx = Node3D.new()
		fx.name = "NitroFx"
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.35, 0.6, 1.0, 0.8)
		for sx: float in [-0.45, 0.45]:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.13
			cm.height = 0.9
			cm.radial_segments = 8
			mi.mesh = cm
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# the tail is the node's +z (the nose is -z); the cone points backwards
			mi.position = Vector3(sx, 0.42, HALF_LENGTH + 0.55)
			mi.rotation.x = PI * 0.5
			fx.add_child(mi)
		c.add_child(fx)
	fx.visible = true
	fx.scale = Vector3(1, 1, 0.8 + randf() * 0.5)

# --------------------------------------------------------------------------------- driving effects (catalog §8)
## exhaust puffs at the tail, tyre smoke and skid marks under the rear wheels when the car slides or brakes hard
## (asset catalog "Vehicles & transportation": exhaust effects, tire smoke). CPU particles, two small emitters and one
## ring of 240 skid quads a car: nothing on traffic, only the car you drive (and race rivals through race_view).
const SKID_N := 240
var _exhaust: Array = []
var _smoke: Array = []
var _skid: MultiMeshInstance3D
var _skid_i := 0
var _skid_last := Vector3.INF
var _skidding := false
var _bonnet: CPUParticles3D
## settled snow on the road (0..1, street_slice.gd road_snow): the wheels throw it up behind (the owner's Oversteer reel,
## Jan 2: a slide in the snow raising a white wake); a slide in it swaps the tyre smoke for powder
var snow := 0.0
var _spray: Array = []

func drive_fx(dt: float) -> void:
	var c: Node3D = node
	if _exhaust.is_empty():
		_build_fx()
	var sp := absf(speed)
	var hover := bool(profile.get("hover", false))
	# exhaust: idling breath, a heavier plume on the throttle, none on a hover hull
	for e in _exhaust:
		var p := e as CPUParticles3D
		p.emitting = not hover
		p.speed_scale = 1.0 + clampf(sp / 25.0, 0.0, 1.5)
		# CPU particles have no amount ratio: the plume grows with the throttle instead
		p.scale_amount_max = 0.7 + clampf(sp / 30.0, 0.0, 1.0) * 0.8 if not boosting else 1.6
	# tyre smoke and marks: a slide past ~14 degrees at speed, or a hard stop from speed
	var slide := slip_angle() > 0.25 and sp > 8.0
	var hard := _braking and sp > 12.0
	var skidding := (slide or hard) and not hover
	for s in _smoke:
		(s as CPUParticles3D).emitting = skidding
		# in snow a slide throws powder, not rubber smoke
		var sc: Color = Color(0.95, 0.97, 1.0) if snow > 0.2 else (s as CPUParticles3D).get_meta("smoke", Color(0.85, 0.85, 0.85))
		(s as CPUParticles3D).color_ramp.set_color(0, Color(sc.r, sc.g, sc.b, 0.55))
	# the snow wake: any driving through settled snow kicks a spray off the rear wheels, much more in a slide
	var wake := 0.0 if hover or snow < 0.15 else clampf((sp - 4.0) / 12.0, 0.0, 1.0) * (1.0 + (1.5 if slide else 0.0))
	for w in _spray:
		var sp_p := w as CPUParticles3D
		sp_p.emitting = wake > 0.05
		sp_p.speed_scale = 0.8 + wake * 0.5
		sp_p.scale_amount_max = 0.35 + wake * 0.35 * snow
	# a badly damaged hull (the garage's repair state past 60) smokes from the bonnet
	if _bonnet:
		_bonnet.emitting = int(c.get_meta("damage", 0)) >= 60
	if skidding:
		_lay_skid(dt)
	elif _skidding:
		_skid_last = Vector3.INF   # the next mark starts fresh
	_skidding = skidding

var _braking := false

func _build_fx() -> void:
	var c: Node3D = node
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.albedo_color = Color(0.55, 0.55, 0.58, 0.28)
	grey.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grey.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	quad.material = grey
	for sx: float in [-0.4, 0.4]:
		var p := CPUParticles3D.new()
		p.name = "Exhaust"
		p.mesh = quad
		p.amount = 24
		p.lifetime = 1.1
		p.explosiveness = 0.0
		p.direction = Vector3(0, 0.3, 1)
		p.spread = 18.0
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 2.2
		p.gravity = Vector3(0, 0.6, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.0
		p.scale_amount_curve = _fade_curve(0.6, 2.4)
		p.color_ramp = _fade_ramp(Color(0.5, 0.5, 0.52, 0.35), Color(0.6, 0.6, 0.62, 0.0))
		p.position = Vector3(sx, 0.32, HALF_LENGTH + 0.15)
		p.local_coords = false
		c.add_child(p)
		_exhaust.append(p)
	var smoke_q := QuadMesh.new()
	smoke_q.size = Vector2(1.2, 1.2)
	smoke_q.material = grey
	for sx: float in [-0.85, 0.85]:
		var p := CPUParticles3D.new()
		p.name = "TyreSmoke"
		p.mesh = smoke_q
		p.amount = 36
		p.lifetime = 1.6
		p.emitting = false
		p.direction = Vector3(0, 0.6, 0.8)
		p.spread = 40.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 3.5
		p.gravity = Vector3(0, 0.9, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		p.scale_amount_curve = _fade_curve(0.5, 3.0)
		# coloured smoke when the car carries it (catalog.gd `smoke`: the shop's tyre smoke), else the tyres' white-grey
		var sc: Color = load("res://scripts/garage/catalog.gd").smoke_color(profile) if float(profile.get("smoke", 0.0)) > 0.0 else Color(0.85, 0.85, 0.85)
		p.color_ramp = _fade_ramp(Color(sc.r, sc.g, sc.b, 0.55), Color(sc.r, sc.g, sc.b, 0.0))
		p.set_meta("smoke", sc)
		p.position = Vector3(sx, 0.15, HALF_LENGTH * 0.72)
		p.local_coords = false
		c.add_child(p)
		_smoke.append(p)
	# the snow wake: white clods and powder thrown back and up off the rear tyres, falling again
	var snow_m := StandardMaterial3D.new()
	snow_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	snow_m.vertex_color_use_as_albedo = true
	var snow_q := QuadMesh.new()
	snow_q.size = Vector2(0.35, 0.35)
	snow_q.material = snow_m
	for sx: float in [-0.8, 0.8]:
		var p := CPUParticles3D.new()
		p.name = "SnowSpray"
		p.mesh = snow_q
		p.amount = 40
		p.lifetime = 0.9
		p.emitting = false
		p.direction = Vector3(signf(sx) * 0.25, 0.55, 1.0)
		p.spread = 22.0
		p.initial_velocity_min = 2.5
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -7.0, 0)
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.6
		p.color_ramp = _fade_ramp(Color(0.97, 0.98, 1.0, 0.85), Color(0.95, 0.96, 1.0, 0.0))
		p.position = Vector3(sx, 0.12, HALF_LENGTH * 0.72)
		p.local_coords = false
		c.add_child(p)
		_spray.append(p)
	_bonnet = CPUParticles3D.new()
	_bonnet.name = "BonnetSmoke"
	_bonnet.mesh = smoke_q
	_bonnet.amount = 30
	_bonnet.lifetime = 2.2
	_bonnet.emitting = false
	_bonnet.direction = Vector3(0, 1, 0.2)
	_bonnet.spread = 25.0
	_bonnet.initial_velocity_min = 0.8
	_bonnet.initial_velocity_max = 1.6
	_bonnet.gravity = Vector3(0, 1.2, 0)
	_bonnet.scale_amount_min = 0.5
	_bonnet.scale_amount_max = 1.0
	_bonnet.scale_amount_curve = _fade_curve(0.4, 2.6)
	_bonnet.color_ramp = _fade_ramp(Color(0.25, 0.25, 0.27, 0.55), Color(0.4, 0.4, 0.42, 0.0))
	_bonnet.position = Vector3(0, 0.9, -HALF_LENGTH * 0.55)
	_bonnet.local_coords = false
	c.add_child(_bonnet)
	# the skid ring lives in the world, not on the car
	_skid = MultiMeshInstance3D.new()
	_skid.name = "SkidMarks"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = SKID_N
	mm.visible_instance_count = 0
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.05, 0.05, 0.05, 0.55)
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	km.roughness = 1.0
	km.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = km
	mm.mesh = q
	_skid.multimesh = mm
	_skid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.get_parent().add_child(_skid)

func _lay_skid(dt: float) -> void:
	var c: Node3D = node
	var mm := _skid.multimesh
	var here := c.global_position
	if _skid_last != Vector3.INF and here.distance_to(_skid_last) < 0.9:
		return
	var along := (here - _skid_last) if _skid_last != Vector3.INF else -c.global_basis.z
	along.y = 0.0
	if along.length() < 0.01:
		along = -c.global_basis.z
	var seg := along.length() if _skid_last != Vector3.INF else 1.0
	var b := Basis.looking_at(along.normalized(), Vector3.UP)
	for sx: float in [-0.85, 0.85]:
		var at := here + c.global_basis.x * sx - along * 0.5
		at.y = (ground_at.call(at.x, at.z) as float) + 0.03
		var xf := Transform3D(b.scaled(Vector3(1.0, 1.0, maxf(seg, 0.8))), at)
		mm.set_instance_transform(_skid_i, xf)
		_skid_i = (_skid_i + 1) % SKID_N
		mm.visible_instance_count = mini(SKID_N, mm.visible_instance_count + 1)
	_skid_last = here

static func _fade_curve(a: float, b: float) -> Curve:
	var cv := Curve.new()
	cv.add_point(Vector2(0.0, a))
	cv.add_point(Vector2(1.0, b))
	return cv

static func _fade_ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g
