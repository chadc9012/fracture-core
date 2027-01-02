extends CharacterBody3D
## The Operator on foot: the player's own character (character_rig.gd, from the creator's save) with a third-person shoulder
## camera, walk/run/idle/combat animations from the body, and the powers the story wakes (m01_story.gd powers()):
##   0  civilian: walk and run only
##   1  the rifle (hitscan, 30-round magazine) and a melee strike
##   2  + the resonance blast (area burst, cooldown) and a dash
##   3  everything
## Input comes from mission_01.gd (keyboard/mouse or the touch controls) through move/look/aim/fire fields each frame.

signal fired(from: Vector3, to: Vector3, hit: Object)
signal blasted(at: Vector3, radius: float)
signal charging(seconds: float)        # the blast's wind-up has begun (the body lights up)
signal dashed(dir: Vector3)
signal hurt(hp: float)

const Rig := preload("res://scripts/character/character_rig.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## the shot cue per weapon frame (the same cues the open-world gunplay uses; owner, Nov 13: "i dont hear audio when shooting")
const SHOT_CUES := { "AUTO": "rifle", "SNIPER": "sniper", "FUSION": "fusion", "SMG": "smg", "SHOTGUN": "shotgun", "SIDEARM": "sidearm", "LMG": "lmg", "HEAVY": "heavy" }
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const WALK := 2.4
const RUN := 5.6
const MAG := 30
const FIRE_RATE := 9.0
const DAMAGE := 20.0
## the worn weapon (gear_store.gd loadout, phase 2/4 merge): its frame sets the magazine, rate and damage; its model rides
## the hand (the authored rifle GLBs, as gunplay.gd mounts them); the worn outfit tints the body. Bare values are the
## mission's own carbine, so a fresh save plays as before.
var mag_size := MAG
var fire_rate := FIRE_RATE
var damage := DAMAGE
var frame := "AUTO"
var weapon_name := "Resonance carbine"
const MELEE_DAMAGE := 40.0
const BLAST_DAMAGE := 140.0
const BLAST_RADIUS := 6.5
const BLAST_COOLDOWN := 6.0
const BLAST_CHARGE := 0.32             # the wind-up before the release
const DASH_COOLDOWN := 2.5

var rig: Node3D
var yaw_pivot: Node3D
var pitch_pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var rifle: Node3D
var muzzle: Node3D
var _flash: OmniLight3D

# input, written by the mission every frame
var move := Vector2.ZERO        # x right, y forward, length 0..1
var run := false
var fire_held := false
var look_delta := Vector2.ZERO  # pixels this frame

var powers := 0
var hp := 100.0
var max_hp := 100.0     # raised by a well-fed / plated buff (scripts/npc/merchants.gd apply_to)
var run_mult := 1.0     # a coffee or a stim from a shopkeeper quickens the run
var hp_floor := 0.0
var ammo := MAG
var reserve := 210
var blast_cd := 0.0
var dash_cd := 0.0
var _fire_cd := 0.0
var _reload := 0.0
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var _since_hurt := 99.0
var _anim := ""
var pitch := -0.12
var frozen := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	rig = Rig.new()
	add_child(rig)
	rig.build(Store.load_look() if Store.exists() else Store.default_look())
	_lock_root_motion()
	_fit_gear()
	_make_rifle()
	# camera: yaw on the body's position, pitch, a spring arm over the right shoulder
	yaw_pivot = Node3D.new()
	yaw_pivot.top_level = true
	add_child(yaw_pivot)
	pitch_pivot = Node3D.new()
	pitch_pivot.position = Vector3(0, 1.62, 0)
	yaw_pivot.add_child(pitch_pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 2.5
	arm.collision_mask = 1
	arm.margin = 0.15
	arm.position = Vector3(0.62, 0.05, 0)
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	arm.shape = probe
	pitch_pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 1800.0
	arm.add_child(cam)

## Mixamo clips carry the walk in the hips: keep the bob, drop the drift, and loop them
func _lock_root_motion() -> void:
	var ap: AnimationPlayer = rig.anim
	if not ap:
		return
	for nm in ap.get_animation_list():
		var an := ap.get_animation(nm)
		an.loop_mode = Animation.LOOP_LINEAR
		for t in an.get_track_count():
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).ends_with("mixamorig_Hips"):
				var first: Vector3 = an.track_get_key_value(t, 0)
				for k in an.track_get_key_count(t):
					var v: Vector3 = an.track_get_key_value(t, k)
					an.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))

## the worn primary from the inventory (gear_store.gd): frame numbers in the mission's units, the outfit on the body
func _fit_gear() -> void:
	var gear := Gear.load_save()
	var lo := Gear.loadout(gear)
	if not lo.is_empty():
		var w: Dictionary = lo[0]
		frame = String(w.frame)
		weapon_name = String(w.name)
		var f: Dictionary = Weapons.FRAMES[frame]
		mag_size = int(f.mag)
		fire_rate = float(f.burst) / float(f.fire_rate) if int(f.burst) > 1 else 1.0 / float(f.fire_rate)
		damage = DAMAGE * float(f.damage) * float(w.mult) / (1.0 if int(f.burst) <= 1 else 1.4)
		ammo = mag_size
		reserve = int(f.reserve)
	if not civilian:
		OutfitLook.apply(rig, Gear.outfit(str(gear.get("outfit", ""))))

func _make_rifle() -> void:
	var sk: Skeleton3D = rig.skeleton
	if not sk:
		return
	var hand := sk.find_bone("mixamorig_RightHand")
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	rifle = Node3D.new()
	rifle.position = Vector3(0.0, 0.1, 0.05)
	rifle.rotation_degrees = Vector3(0, 0, -90)
	att.add_child(rifle)
	# the worn weapon's authored model when it exists (gunplay.gd's mount: bone scale undone; the models point their barrel down -Z)
	var model_path: String = "res://models/weapons/" + String(Weapons.FRAMES[frame].model)
	if ResourceLoader.exists(model_path):
		var held := Node3D.new()
		held.scale = Vector3.ONE / maxf(att.global_transform.basis.get_scale().y, 1e-4)
		held.rotation.y = PI
		att.add_child(held)
		held.add_child((load(model_path) as PackedScene).instantiate())
		rifle.visible = false
		rifle.set_meta("authored", held)
		muzzle = Node3D.new()
		muzzle.position = Vector3(0, 0.07, -(0.8 + float(Weapons.FRAMES[frame].muzzle_dz)))
		held.add_child(muzzle)
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.8, 0.5)
		_flash.omni_range = 4.0
		_flash.light_energy = 0.0
		muzzle.add_child(_flash)
		held.visible = false
		return
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.09, 0.095, 0.1)
	body.metallic = 0.7
	body.roughness = 0.35
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.3, 0.85, 1.0)
	accent.emission_enabled = true
	accent.emission = Color(0.3, 0.85, 1.0)
	accent.emission_energy_multiplier = 3.0
	var part := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		mi.mesh = b
		mi.position = pos
		mi.material_override = mat
		rifle.add_child(mi)
	# a compact carbine: receiver, barrel and shroud, stock, magazine, optic, the Resonance strip
	part.call(Vector3(0.05, 0.09, 0.42), Vector3(0, 0, 0.12), body)
	part.call(Vector3(0.03, 0.03, 0.3), Vector3(0, 0.015, 0.48), body)
	part.call(Vector3(0.045, 0.055, 0.2), Vector3(0, 0.01, 0.38), body)
	part.call(Vector3(0.04, 0.1, 0.18), Vector3(0, -0.01, -0.17), body)
	part.call(Vector3(0.035, 0.13, 0.06), Vector3(0, -0.1, 0.12), body)
	part.call(Vector3(0.035, 0.04, 0.1), Vector3(0, 0.07, 0.1), body)
	part.call(Vector3(0.052, 0.012, 0.3), Vector3(0, 0.03, 0.15), accent)
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.015, 0.64)
	rifle.add_child(muzzle)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.8, 0.5)
	_flash.omni_range = 4.0
	_flash.light_energy = 0.0
	muzzle.add_child(_flash)
	rifle.visible = false

## Mission 01 opens at home: the operator wakes in regular clothes (a sweater, jeans and trainers; the civ bodies,
## scripts/build-operator-civilian.py) and is only in the armour the player built once the Fracture wakes their powers
## (owner, Nov 10: "have on regular clothes instead of armor"). A robot stays a robot.
var civilian := false

func dress(civ: bool) -> void:
	if civ == civilian:
		return
	var look: Dictionary = Store.load_look() if Store.exists() else Store.default_look()
	if civ and String(look.get("body", "male")) == "robot":
		return
	civilian = civ
	if civ:
		look = preload("res://scripts/character/wardrobe.gd").civ(look)
	rig.build(look)
	_lock_root_motion()
	_fit_gear()
	_make_rifle()
	set_powers(powers)

func set_powers(p: int) -> void:
	powers = p
	if p >= 1 and civilian:
		dress(false)
		return
	if rifle:
		var held: Variant = rifle.get_meta("authored") if rifle.has_meta("authored") else null
		if held != null:
			(held as Node3D).visible = p >= 1
		else:
			rifle.visible = p >= 1

## the point the camera's centre looks at (for aiming and the crosshair)
func aim_ray() -> Array:
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	return [from, dir]

func _physics_process(delta: float) -> void:
	yaw_pivot.global_position = global_position
	if frozen:
		velocity = Vector3.ZERO
		_play("idle")
		return
	# look
	yaw_pivot.rotation.y -= look_delta.x * 0.005
	pitch = clampf(pitch - look_delta.y * 0.004, -1.1, 0.75)
	pitch_pivot.rotation.x = pitch
	look_delta = Vector2.ZERO
	# move relative to the camera
	var basis_y := Basis(Vector3.UP, yaw_pivot.rotation.y)
	var wish := basis_y * Vector3(move.x, 0, -move.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var speed := RUN * run_mult if run and not fire_held else WALK
	grapple_cd = maxf(0.0, grapple_cd - delta)
	if grappling():
		_step_grapple(delta)
		return
	if _charge_t > 0.0:
		_charge_t -= delta
		if _charge_t <= 0.0:
			_blast_release()
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity.x = _dash_dir.x * 14.0
		velocity.z = _dash_dir.z * 14.0
	else:
		var target := wish * speed
		velocity.x = move_toward(velocity.x, target.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, target.z, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	# face where we go, or where we aim when armed and shooting
	var face_dir := Vector3.ZERO
	if powers >= 1 and fire_held:
		face_dir = basis_y * Vector3.FORWARD
	elif Vector2(velocity.x, velocity.z).length() > 0.3:
		face_dir = Vector3(velocity.x, 0, velocity.z)
	if face_dir != Vector3.ZERO:
		var want := atan2(face_dir.x, face_dir.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, want, minf(1.0, 12.0 * delta))
	# animation
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 3.6:
		_play("run")
	elif flat_speed > 0.4:
		_play("walk")
	elif powers >= 1:
		_play("combat")
	else:
		_play("idle")
	_point_rifle()
	# weapon
	_fire_cd -= delta
	blast_cd = maxf(0.0, blast_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	if _flash:
		_flash.light_energy = maxf(0.0, _flash.light_energy - delta * 40.0)
	_shoulder(delta)
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			Sound.sfx("click", -8.0)
			var take := mini(mag_size - ammo, reserve)
			ammo += take
			reserve -= take
	elif powers >= 1 and fire_held and _fire_cd <= 0.0:
		if ammo > 0:
			_shoot()
		else:
			reload()
	# health comes back after a few quiet seconds
	_since_hurt += delta
	if _since_hurt > 4.0 and hp < max_hp:
		hp = minf(max_hp, hp + 12.0 * delta)

## the authored rifle points down the camera's line from the hand (the walk and run clips swing an empty hand, which
## left the gun pointing at the sky or hanging upside down; owner's phone test, Nov 9)
func _point_rifle() -> void:
	if not rifle or not cam or not rifle.has_meta("authored"):
		return
	var held: Node3D = rifle.get_meta("authored")
	if not held.visible:
		return
	var at := held.global_position
	var r := aim_ray()
	var target: Vector3 = r[0] + r[1] * 30.0
	var dir := (target - at).normalized()
	if absf(dir.y) > 0.98:
		return
	held.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)

func _play(nm: String) -> void:
	if _anim == nm or not rig.anim or not rig.anim.has_animation(nm):
		return
	_anim = nm
	rig.anim.play(nm, 0.2)

func reload() -> void:
	if _reload > 0.0 or ammo >= mag_size or reserve <= 0:
		return
	_reload = float(Weapons.FRAMES[frame].reload) if Weapons.FRAMES.has(frame) else 1.6
	if ammo <= 0:
		Sound.sfx("dry", -6.0)
	Sound.sfx("reload", -4.0)

func reloading() -> bool:
	return _reload > 0.0

func _shoot() -> void:
	_fire_cd = 1.0 / fire_rate
	ammo -= 1
	Sound.sfx(SHOT_CUES.get(frame, "rifle"), -2.0, 0.05)
	var r := aim_ray()
	var from: Vector3 = r[0]
	var dir: Vector3 = (r[1] as Vector3).rotated(Vector3.UP, randf_range(-0.008, 0.008))
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from + dir * 1.0, from + dir * 90.0, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var to: Vector3 = hit.position if hit else from + dir * 90.0
	var collider: Object = hit.collider if hit else null
	if collider and collider.has_method("take_damage"):
		collider.take_damage(damage)
		Sound.sfx("hitmarker", -9.0, 0.04)
	if _flash:
		_flash.light_energy = 3.0
	fired.emit(muzzle.global_position if muzzle else global_position + Vector3(0, 1.4, 0), to, collider)

## the last melee swing's time (the tutorial reads it: front/tutor.gd via mission_01.gd)
var melee_at := -99.0
func melee() -> void:
	if powers < 1:
		return
	melee_at = Time.get_ticks_msec() / 1000.0
	var fwd := Basis(Vector3.UP, rig.rotation.y) * Vector3.BACK
	Sound.sfx("stagger", -4.0)
	for e in get_tree().get_nodes_in_group("echo"):
		var n := e as Node3D
		var d := n.global_position - global_position
		if d.length() < 2.4 and d.normalized().dot(fwd) > 0.2:
			n.call("take_damage", MELEE_DAMAGE)

var _charge_t := 0.0

func blast() -> bool:
	if powers < 2 or blast_cd > 0.0 or _charge_t > 0.0:
		return false
	blast_cd = BLAST_COOLDOWN
	_charge_t = BLAST_CHARGE
	charging.emit(BLAST_CHARGE)
	return true

## the release, after the wind-up
func _blast_release() -> void:
	var fwd := Basis(Vector3.UP, yaw_pivot.rotation.y) * Vector3.FORWARD
	var at := global_position + fwd * 3.5 + Vector3(0, 1.0, 0)
	for e in get_tree().get_nodes_in_group("echo"):
		var n := e as Node3D
		if n.global_position.distance_to(at) < BLAST_RADIUS:
			n.call("take_damage", BLAST_DAMAGE)
			if n.has_method("knock"):
				n.call("knock", (n.global_position - global_position).normalized() * 9.0)
	Sound.sfx("shield_break", -2.0)
	Sound.sfx("explosion_2", -6.0)
	blasted.emit(at, BLAST_RADIUS)

## the grapple (the on-foot stack's operator_player.gd has the same move): a physics ray from the camera finds a wall
## or ledge within GRAPPLE_RANGE and the body is reeled there over gravity; released short of it with the momentum
const GRAPPLE_RANGE := 34.0
const GRAPPLE_V := 17.0
var _grapple_anchor := Vector3.INF
var _grapple_t := 0.0
var grapple_cd := 0.0
var _cable: MeshInstance3D

func grappling() -> bool:
	return _grapple_anchor != Vector3.INF

func grapple() -> bool:
	if powers < 2 or grapple_cd > 0.0 or grappling() or cam == null or frozen:
		return false
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (GRAPPLE_RANGE + from.distance_to(global_position)))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.collider is CharacterBody3D):
		return false
	_grapple_anchor = hit.position
	_grapple_t = 0.0
	Sound.sfx("grapple", -6.0)
	return true

func _step_grapple(delta: float) -> void:
	_grapple_t += delta
	var to: Vector3 = _grapple_anchor - (global_position + Vector3(0, 1.2, 0))
	if to.length() < 1.6 or _grapple_t > 2.2 or (_grapple_t > 0.25 and get_slide_collision_count() > 0 and velocity.length() < 2.0):
		_grapple_anchor = Vector3.INF
		grapple_cd = 1.0
		var flat := Vector3(velocity.x, 0, velocity.z).limit_length(RUN * run_mult * 1.3)
		velocity = Vector3(flat.x, maxf(velocity.y * 0.5, 2.5), flat.z)
		if _cable:
			_cable.visible = false
		return
	velocity = to.normalized() * GRAPPLE_V
	move_and_slide()
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(to.x, to.z), minf(1.0, 12.0 * delta))
	_play("run")
	if _cable == null:
		_cable = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, 1.0)
		_cable.mesh = bm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.9, 0.95, 1.0)
		m.emission_enabled = true
		m.emission = Color(0.5, 0.8, 1.0)
		m.emission_energy_multiplier = 2.0
		_cable.material_override = m
		_cable.top_level = true
		add_child(_cable)
	var a := global_position + Vector3(0, 1.3, 0)
	var len := a.distance_to(_grapple_anchor)
	_cable.visible = len > 0.1
	if len > 0.1:
		_cable.global_position = (a + _grapple_anchor) * 0.5
		_cable.look_at(_grapple_anchor, Vector3.UP if absf((_grapple_anchor - a).normalized().y) < 0.99 else Vector3.RIGHT)
		_cable.scale = Vector3(1, 1, len)

func dash() -> bool:
	if powers < 2 or dash_cd > 0.0:
		return false
	dash_cd = DASH_COOLDOWN
	var basis_y := Basis(Vector3.UP, yaw_pivot.rotation.y)
	_dash_dir = (basis_y * Vector3(move.x, 0, -move.y)).normalized() if move.length() > 0.2 else basis_y * Vector3.FORWARD
	_dash_t = 0.22
	Sound.sfx("jet", -8.0, 0.1)
	dashed.emit(_dash_dir)
	return true

func take_damage(d: float) -> void:
	Sound.sfx("hurt", -6.0)
	hp = maxf(hp_floor, hp - d)
	_since_hurt = 0.0
	hurt.emit(hp)

## face the camera the way the body faces (after a teleport)
func snap_camera(yaw: float) -> void:
	yaw_pivot.rotation.y = yaw
	rig.rotation.y = yaw + PI
	pitch = -0.12

## the over-the-shoulder offset gives way to a wall at the side (the spring arm only shortens backwards, so in the
## Residences' corridor the camera stood in the wall and showed the city through it; owner, Nov 15)
func _shoulder(delta: float) -> void:
	if arm == null or not is_inside_tree():
		return
	var from := pitch_pivot.global_position
	var side := pitch_pivot.global_transform.basis.x.normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + side * 1.0, 1, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	var want := 0.62
	if h:
		want = clampf(from.distance_to(h.position) - 0.38, 0.0, 0.62)
	arm.position.x = want if want < arm.position.x else move_toward(arm.position.x, want, delta * 2.0)
