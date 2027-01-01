extends Node
## Your ride in the lands (owner, Jan 1 "Start your suggested order": the personal ride — "summon your chosen garage
## vehicle anywhere"). The city already had Destiny's summon and GTA's delivery (city/vehicle_requests.gd); out in the
## twenty-one lands there was no way to ride at all. Here RIDE (or V) calls your personal vehicle — the one you set, else
## your first car; a bike or a hover bike if that's what you have — by transmat beside you (no road for a delivery out
## here), and you are in it. The same drive as the city's (driving/street_car.gd) on the land's own ground, its engine
## and tyres heard, the radio and the chase camera; ENTER at a standstill gets you out and it stays parked where you
## left it (GET IN walks you back in); a new RIDE sends the old one away in light. Not while a fight has you locked.
##   var r := LandRide.new(); r.host = arrival_view; add_child(r)      # then in the host's frame: if r.step(dt): (driving)
const Catalog := preload("res://scripts/garage/catalog.gd")
const Dealership := preload("res://scripts/garage/dealership.gd")
const VehicleRequest := preload("res://scripts/garage/vehicle_request.gd")
const GarageState := preload("res://scripts/garage/garage_state.gd")
const DriveProfile := preload("res://scripts/driving/drive_profile.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const EngineBank := preload("res://scripts/audio/engine_bank.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Settings := preload("res://scripts/front/settings_store.gd")
const Radio := preload("res://scripts/audio/radio.gd")
const VehicleDamage := preload("res://scripts/driving/vehicle_damage.gd")

const COOLDOWN := 8.0
const GET_IN_R := 3.2
const CAM_CAR := 9.0
const CAM_BIKE := 7.0

var host: Node                 # arrival_view.gd: operator, controls, region
var car: RefCounted = null     # the StreetCar being driven
var parked: Node3D = null      # the ride, standing where you left it
var ride_id := ""
var last_call := -1000.0
var _bike := false
var _bank: Dictionary = {}
var _prompt := ""

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func driving() -> bool:
	return car != null

## which ride comes: the personal vehicle you set (or your first car), else the first summonable bike you own
static func pick(profile: Dictionary) -> String:
	var id := VehicleRequest.personal_vehicle(profile)
	if id != "" and ResourceLoader.exists(String(Catalog.vehicle(id).get("model", ""))):
		return id
	for c in VehicleRequest.choices(profile):
		return String(c.id)
	return ""

## RIDE: "" when it is on its way, else why not
func request(blocked := "") -> String:
	if blocked != "":
		return blocked
	if car != null:
		return "Already riding"
	# NOVA's Wayfinder Prism halves it (gear/nova_shells.gd)
	var cool := COOLDOWN * (0.5 if load("res://scripts/gear/nova_shells.gd").perk(Gear.profile_load()) == "wayfinder" else 1.0)
	var wait := cool - (_now() - last_call)
	if wait > 0.0:
		return "Ride recharging — %ds" % ceili(wait)
	var id := pick(Gear.profile_load())
	if id == "":
		return "You don't own a ride yet — the dealerships in the city sell them"
	last_call = _now()
	if parked and is_instance_valid(parked):
		_transmat(parked.position, Color(0.55, 0.85, 1.0))
		parked.queue_free()
	var op: Node3D = host.operator
	var f := Vector3(sin(op.heading), 0, cos(op.heading))
	var at: Vector3 = op.position + f * 2.2
	at.y = float(op.ground_at.call(at.x, at.z))
	var node := (load(String(Catalog.vehicle(id).model)) as PackedScene).instantiate() as Node3D
	StreetCar.face_forward(node)
	node.set_meta("vehicle", id)
	node.position = at
	node.rotation.y = op.heading + PI
	node.scale = Vector3.ONE * 0.05
	host.region.world().add_child(node)
	parked = node
	ride_id = id
	_transmat(at, Color(0.55, 0.85, 1.0))
	Sound.sfx("click", -4.0)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(node) and car == null:
			get_in())
	if host.controls:
		host.controls.toast("%s · transmat" % String(Catalog.vehicle(id).get("name", id)))
	return ""

## in: the drive takes over; the operator rides inside (astride a bike), the chase camera follows
func get_in() -> void:
	if parked == null or not is_instance_valid(parked) or car != null:
		return
	var op = host.operator
	var id := String(parked.get_meta("vehicle", ride_id))
	var perf: Dictionary = DriveProfile.performance(GarageState.load_or_fresh(), id)
	if perf.is_empty():
		perf = { "max_speed": 28.0, "acceleration": 7.0, "steering": 1.0, "braking": 12.0 }
	car = StreetCar.new(parked, id, perf)
	car.ground_at = op.ground_at
	car.bounds = op.bounds
	car.obstacles = op.obstacles
	car.skip = -1
	_bike = String(Catalog.vehicle(id).get("cls", "")) == "bike"
	if op.rig:
		op.rig.visible = _bike
		if _bike:
			op.idle_clip = "ride"
	op.hand_off()
	op.cam_dist = CAM_BIKE if _bike else CAM_CAR
	op.cam_pivot = Vector3(0, 2.4, 0)
	op.cam_yaw = parked.rotation.y
	host.controls.set_mode("drive")
	host.controls.prompt("")
	_prompt = ""
	host.controls.toast("Riding " + String(Catalog.vehicle(id).get("name", id)) + " · EXIT at a stop to get out")
	_bank = EngineBank.for_vehicle(id, String(Catalog.vehicle(id).get("cls", "street")), String(Catalog.vehicle(id).get("cat", "")))
	Sound.loop("engine", "hover" if bool(perf.get("hover", false)) else String(_bank.sample), -9.0 + float(_bank.db), 0.8)
	if not bool(perf.get("hover", false)):
		Sound.loop("tyres_off", "tyre_gravel", -60.0, 1.0)      # out here mostly off the asphalt
	Sound.radio_bass(float(perf.get("bass", 0.0)))
	var saved := String(Settings.get_value("radio"))
	if saved != "" and Radio.station_def(saved).size() > 0:
		Sound.radio_on(saved)

## out: it stays parked; you step out beside it
func get_out() -> void:
	if car == null:
		return
	var op = host.operator
	var c: Node3D = car.node
	car.settle()
	var f: Vector3 = car.forward()
	var side := Vector3(f.z, 0, -f.x)
	car = null
	op.hand_off()
	op.position = c.position - side * 2.3
	op.position.y = op.ground_at.call(op.position.x, op.position.z)
	op.velocity = Vector3.ZERO
	op.heading = c.rotation.y + PI
	if op.rig:
		op.rig.visible = true
		op.idle_clip = "idle"
	op.cam_dist = op.FOOT_CAM
	op.cam_pivot = Vector3(0, 1.55, 0)
	op.drive_top = 0.0
	host.controls.set_mode("foot")
	Sound.loop_stop("engine")
	Sound.loop_stop("tyres_off")
	Sound.radio_bass(0.0)
	Sound.radio_off()

## the host's frame: true while driving (the host skips the operator's own step)
func step(dt: float) -> bool:
	if car == null:
		_foot()
		return false
	var controls = host.controls
	var op = host.operator
	if controls.take_enter() and absf(car.speed) < 2.0:
		get_out()
		return false
	var throttle: float = 1.0 if controls.gas() else controls.move.y
	var steer: float = -controls.move.x
	if not controls.touch_ui and not controls.scripted:
		throttle = (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0)
		steer = (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0)
	var speed_was: float = absf(car.speed)
	var hits_was: int = car.hits
	car.step(dt, throttle, steer, controls.brake(), controls.nitro())
	if car.hits > hits_was and speed_was > 2.0:
		Sound.sfx("car_crash" if speed_was > 14.0 else "car_bump", clampf(-14.0 + speed_was * 0.5, -14.0, 0.0), 0.08)
		# the dent, the glass, the tyres (driving/vehicle_damage.gd)
		var fw: Vector3 = car.forward() * (1.0 if car.speed >= -0.5 else -1.0)
		VehicleDamage.of(car.node).crash(car.node.global_position + fw * StreetCar.HALF_LENGTH + Vector3(0, 0.6, 0), speed_was)
		op.add_shake(clampf((speed_was - absf(car.speed)) / 30.0, 0.1, 0.8))
	car.drive_fx(dt)
	var c: Node3D = car.node
	op.position = c.position
	op.velocity = car.forward() * car.speed
	if _bike and op.rig:
		var bb: AABB = car.box()
		op.position = c.position + Vector3(0, bb.size.y * 0.48 - 0.72, 0) - car.forward() * 0.12
		op.heading = c.rotation.y + PI
		op.rig.rotation.y = op.heading
		op.rig.position = Vector3.ZERO
		op._animate(0.0, false)
	var look: Vector2 = controls.take_look()
	op.cam_yaw -= look.x * 0.0045
	var aim_yaw: float = c.rotation.y
	if absf(car.speed) > 3.0 and not is_nan(car.travel):
		aim_yaw = car.travel
	op.cam_yaw = lerp_angle(op.cam_yaw, aim_yaw, minf(1.0, 2.8 * dt) if look.x == 0.0 else 0.0)
	op.drive_top = maxf(float(car.profile.get("max_speed", 28.0)), 1.0)
	op._place_camera(dt)
	var sp := absf(car.speed)
	var rpm := clampf(sp / maxf(float(car.profile.get("max_speed", 28.0)), 1.0), 0.0, 1.0)
	# the note through the gears, as in the city (engine_bank.gd note)
	if bool(car.profile.get("hover", false)):
		Sound.loop_set("engine", 0.8 + rpm * 1.1, -12.0 + rpm * 6.0)
	else:
		Sound.loop_set("engine", EngineBank.note(_bank, int(car.gear), float(car.rpm)), -13.0 + float(_bank.get("db", 0.0)) + rpm * 5.0 + (2.0 if throttle > 0.1 else -2.0))
	Sound.loop_set("tyres_off", 0.7 + rpm * 0.6, -60.0 if sp < 0.5 else -24.0 + rpm * 14.0)
	if controls.ammo:
		controls.ammo.text = "%d km/h" % int(sp * 3.6)
	return true

## on foot: GET IN when you walk up to it
func _foot() -> void:
	var want := ""
	if parked and is_instance_valid(parked) and not (parked.has_meta("vdmg") and bool(parked.get_meta("vdmg").wrecked)):
		var op = host.operator
		if Vector2(op.position.x - parked.position.x, op.position.z - parked.position.z).length() < GET_IN_R:
			want = "GET IN  ·  " + String(Catalog.vehicle(String(parked.get_meta("vehicle", ""))).get("name", "your ride"))
	if want != _prompt:
		_prompt = want
		host.controls.prompt(want)
	if want != "" and host.controls.take_enter():
		_prompt = ""
		get_in()

## the light it comes in (and goes) by
func _transmat(at: Vector3, col: Color) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 1.3
	cyl.height = 4.0
	cyl.radial_segments = 16
	beam.mesh = cyl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.75)
	beam.material_override = m
	beam.position = at + Vector3(0, 2.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.name = "Transmat"
	host.region.world().add_child(beam)
	var tw := beam.create_tween().set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(0.2, 1.6, 0.2), 0.55)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(beam.queue_free)

func _enter_tree() -> void:
	add_to_group(VehicleDamage.LISTENERS)

## your ride went up: out you come
func vehicle_wrecked(n: Node3D) -> void:
	if car != null and car.node == n:
		get_out()
		host.controls.toast("Your ride's gone up — get clear")
	if parked == n:
		parked = null

func _exit_tree() -> void:
	if car != null:
		Sound.loop_stop("engine")
		Sound.loop_stop("tyres_off")
		Sound.radio_off()
