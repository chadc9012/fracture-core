extends RefCounted
## The owner's wheel systems (Dec 6, docs/reference/coast-code-dec6) put on one of the game's cars, as his wiring
## checklist says: one TrackEmitterHook and one WheelRoostParticles per wheel (FL, FR, RL, RR, each with its own
## emitter_id), his VehicleWheelDirtController on the car fed every frame from the wheels' contact points, his
## WheelTractionHelper turning the surface's grip into the car's grip (street_car.gd `road_grip`), and his
## SurfaceTrackSpawner laying the tyre tracks. The mud you see is the game's existing overlay (car_mud.gd), driven by
## his controller's dirt amount and tint, so the car's own paint and textures stay.
##
##   var rig := WheelSurfaceRig.new(world, car, water_level, on_soft)
##   rig.step(dt)       # after car.step(...) each frame
##
## `on_soft(pos)`: whether that ground is sand / dirt (else it is a road: asphalt, full grip, no tracks, no roost).

const CarMud := preload("res://scripts/driving/car_mud.gd")
const TREAD := "res://textures/tracks/tyre_tread.png"
const IDS := ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]
## wheel contact points in the car's frame (x across, z along: front is -z, the game's forward)
const AT := [Vector3(-0.82, 0.0, -1.32), Vector3(0.82, 0.0, -1.32), Vector3(-0.82, 0.0, 1.28), Vector3(0.82, 0.0, 1.28)]

var car                       # StreetCar
var sampler: ShorelineSurfaceSampler
var spawner: SurfaceTrackSpawner
var dirt: VehicleWheelDirtController
var traction: WheelTractionHelper
var roost: Array[WheelRoostParticles] = []
var mud: RefCounted
var on_soft: Callable
var _last := []

func _init(world: Node3D, street_car, water_level: float, soft: Callable = Callable(), wet_band := 1.35) -> void:
	car = street_car
	on_soft = soft
	sampler = ShorelineSurfaceSampler.new()
	sampler.water_level = water_level
	sampler.wet_band_height = wet_band
	world.add_child(sampler)
	spawner = SurfaceTrackSpawner.new()
	if ResourceLoader.exists(TREAD):
		spawner.track_texture = load(TREAD)
	world.add_child(spawner)
	dirt = VehicleWheelDirtController.new()
	dirt.shoreline_sampler = sampler
	world.add_child(dirt)
	traction = WheelTractionHelper.new()
	traction.dirt_controller = dirt
	world.add_child(traction)
	for i in 4:
		var hook := TrackEmitterHook.new()
		hook.emitter_id = IDS[i]
		hook.spawner = spawner
		hook.shoreline_sampler = sampler
		world.add_child(hook)
		dirt.wheel_hooks.append(hook)
		# his particle note: 24–48 a wheel, 0.35–0.6 s
		var p := WheelRoostParticles.new()
		p.amount = 36
		p.lifetime = 0.5
		p.emitting = false
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.6, 1)
		pm.spread = 28.0
		pm.gravity = Vector3(0, -9.8, 0)
		pm.scale_min = 0.6
		pm.scale_max = 1.4
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.12, 0.12)
		var qm := StandardMaterial3D.new()
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.vertex_color_use_as_albedo = true
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material = qm
		p.draw_pass_1 = q
		world.add_child(p)
		roost.append(p)
		_last.append(Vector3.INF)
	mud = CarMud.new(car.node)

## one frame, after the car has moved: each wheel's contact into his controller (tracks, grip, dirt), the roost, the mud
func step(dt: float) -> void:
	if dt <= 0.0 or car == null or not is_instance_valid(car.node):
		return
	var n: Node3D = car.node
	var basis: Basis = n.global_transform.basis.orthonormalized()
	var fwd: Vector3 = car.forward()
	var grip_sum := 0.0
	for i in 4:
		var pos: Vector3 = n.global_position + basis * (AT[i] as Vector3)
		pos.y = float(car.ground_at.call(pos.x, pos.z)) if car.ground_at.is_valid() else n.global_position.y
		var vel: Vector3 = (pos - (_last[i] as Vector3)) / dt if (_last[i] as Vector3).is_finite() else fwd * car.speed
		_last[i] = pos
		var normal := Vector3.UP
		var soft: bool = on_soft.call(pos) if on_soft.is_valid() else true
		var info: Dictionary
		if soft:
			info = dirt.update_wheel_contact(i, pos, normal, vel, dt)
		else:
			# a road: his "asphalt" — full grip, no tracks, the dirt drying off slowly
			info = { "tag": "asphalt", "grip_mult": 1.0 }
			dirt.active_surface_tag = "asphalt"
			dirt.current_grip_multiplier = 1.0
			dirt.dirt_amount = maxf(dirt.dirt_amount - 0.012 * dt, 0.0)
		grip_sum += float(info.get("grip_mult", 1.0))
		# the roost off the driven (rear) wheels: wheel speed against how fast it really goes along the ground
		var r: WheelRoostParticles = roost[i]
		if i >= 2:
			var slip := clampf(absf(float(car.speed)) * (1.0 - car.road_grip) * 0.15 + (0.4 if car.drifting else 0.0), 0.0, 1.0)
			r.update_roost(pos, normal, absf(float(car.speed)), slip, String(info.get("tag", "asphalt")))
			if r.emitting and r.process_material is ParticleProcessMaterial:
				(r.process_material as ParticleProcessMaterial).direction = -fwd * signf(car.speed) + Vector3(0, 0.6, 0)
		else:
			r.emitting = false
	# his traction helper: the wheels' grip, smoothed, is the car's grip on this ground
	dirt.current_grip_multiplier = grip_sum / 4.0
	car.road_grip = traction.step_grip(dt)
	# his dirt amount and colour onto the game's mud overlay
	mud.amount = dirt.dirt_amount
	var tint: Color = dirt._accumulated_dirt_tint
	mud.tint(tint, tint.lightened(0.25))
	mud._push()

func free_nodes() -> void:
	for nd in [sampler, spawner, dirt, traction] + roost + dirt.wheel_hooks:
		if is_instance_valid(nd):
			(nd as Node).queue_free()
