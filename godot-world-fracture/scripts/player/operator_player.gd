extends Node3D
const Sound := preload("res://scripts/audio/sound.gd")
## The operator on foot (owner's Dec 4 plan, phase 2): the saved character (character_store.gd) built by character_rig.gd, walked
## with its own movement rules rather than the physics server — a ground height function, a list of obstacle boxes to slide
## around, a step onto kerbs, a jump — because the street slices are built from merged visual meshes with no collision shapes,
## and this stays cheap on the phone. Metres on a 1.85 m human; the body faces its local +Z (Mixamo), so `heading` is the yaw
## of the direction it walks. A chase camera (yaw, pitch, distance) follows from behind. The body's clips (idle / walk / run)
## follow the speed. `sprint` runs faster. Whoever owns the scene gives it `ground_at`, `obstacles` and `bounds`.

const CoverRules := preload("res://scripts/combat/cover.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const MoveClips := preload("res://scripts/character/move_clips.gd")
const Sovereign := preload("res://scripts/mission/sky_sovereign.gd")
const Settings := preload("res://scripts/front/settings_store.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Feel := preload("res://scripts/combat/feel.gd")

const WALK := 2.3
const RUN := 5.4
const SPRINT := 7.2
const Skills := preload("res://scripts/sports/operator_skills.gd")
const ACCEL := 16.0
const DECEL := 22.0
const TURN := 11.0           # rad/s toward the move direction
const JUMP_V := 5.6
const GRAVITY := 17.0
const RADIUS := 0.36
const STEP := 0.35           # the kerb and small ledges are stepped onto, higher is a wall
const EYE := 1.55

var rig: Node3D
var heading := 0.0           # yaw the body faces
var velocity := Vector3.ZERO
var grounded := true
var y_vel := 0.0
## x0, x1, z0, z1 the operator may walk within
var bounds := Rect2(-1000, -1000, 2000, 2000)
## [Vector3 min, Vector3 max] world boxes to slide around (only those taller than STEP block)
var obstacles: Array[AABB] = []
## ground height under (x, z); set by the scene
var ground_at: Callable = func(_x: float, _z: float) -> float: return 0.0
## the ground for feet at a height (x, z, y): a region's `ground_below`, so a deck overhead is not stood on from under
## it; when unset, `ground_at`
var ground_below: Callable
## (x, z, feet) → the rock ahead is a wall (a blasted cave's: region.cave_wall): the body stops there instead of stepping
## up onto the clifftop
var wall_at: Callable
## what the feet land on (region_3d.gd `surface`): the footstep cue; unset = the paving step
var surface_at: Callable
## each footfall of the operator the camera follows: (position, cue, heading, left foot) — the beaches lay the owner's
## footprints from it (surface_track_spawner.gd, Dec 6)
var on_step: Callable
var _left_foot := false
## a body without the camera (an enemy, a story person walking) is heard from here when it's set — its steps within
## 16 m, at the listener's distance
var listener: Node3D

# camera
var cam: Camera3D
var _step_t := 0.6
var cam_yaw := 0.0
var cam_pitch := -0.18
## the kick the gun adds to the pitch (gunplay.gd), settling back at RECOIL_SETTLE a second
var recoil := 0.0
## camera shake (a tank shot, a blast nearby): 0..~1.5, decays on its own
var shake := 0.0
var _shake_t := 0.0

func add_shake(amount: float) -> void:
	if feel_rig and drive_top <= 0.0:
		# on foot the owner's rig carries it (his decaying trauma, game_feel_rig.gd)
		feel_rig._shake_trauma = clampf(feel_rig._shake_trauma + amount, 0.0, 1.0)
		return
	shake = minf(1.6, shake + amount)

## the owner's game-feel rig (Dec 26, player/game_feel_rig.gd, his code): spring recoil and bob on the gun in hand, the
## sprint FOV and the trauma shake on the camera. Its camera and weapon pivot are stand-ins (FEEL_FOV is his base_fov);
## _feel lays what his rig does to them onto the real camera and the gun.
const GameFeelRig := preload("res://scripts/player/game_feel_rig.gd")
const FEEL_FOV := 75.0
var feel_rig: Node3D = null
var _feel_cam: Camera3D
var _feel_gun: Node3D
var feel_fov := 0.0          # degrees his rig widens the view by (the sprint), eased by his rig

func _make_feel_rig() -> void:
	if feel_rig:
		return
	feel_rig = GameFeelRig.new()
	feel_rig.name = "GameFeelRig"
	_feel_cam = Camera3D.new()
	_feel_cam.current = false
	_feel_cam.fov = FEEL_FOV
	_feel_gun = Node3D.new()
	feel_rig.add_child(_feel_cam)
	feel_rig.add_child(_feel_gun)
	feel_rig.camera = _feel_cam
	feel_rig.weapon_pivot = _feel_gun
	feel_rig.base_fov = FEEL_FOV
	add_child(feel_rig)

## the gun in hand's offset from his rig (kick back along the barrel, muzzle up, the bob), in the gun's own frame
func feel_gun() -> Transform3D:
	if _feel_gun == null:
		return Transform3D.IDENTITY
	return _feel_gun.transform

func _feel(dt: float) -> void:
	if feel_rig == null or drive_top > 0.0:
		feel_fov = 0.0
		return
	var fs := Vector2(velocity.x, velocity.z).length()
	var sprinting := fs > RUN + 0.4
	var ratio := fs / (SPRINT if sprinting else RUN)
	feel_rig.update_feel(minf(dt, 0.1), ratio, grounded, sprinting and ads_blend < 0.5)
	feel_fov = _feel_cam.fov - FEEL_FOV
	if not cam.is_inside_tree():
		return
	if _feel_cam.position != Vector3.ZERO:
		cam.position += cam.global_transform.basis * _feel_cam.position
	if absf(_feel_cam.rotation.z) > 0.00001:
		cam.rotate_object_local(Vector3(0, 0, 1), _feel_cam.rotation.z)
const RECOIL_SETTLE := 1.2
## the chase camera on foot: closer than it was (4.2 m) so the body fills more of the frame, the way Destiny's and GTA's
## third-person cameras hold it (owner, Dec 26: "stiff … doesn't feel like destiny's movement or GTA's")
const FOOT_CAM := 3.6
var cam_dist := FOOT_CAM
var cam_pivot := Vector3(0, 1.55, 0)
const CAM_SIDE := 0.45       # over the right shoulder

var _clip := ""
## seconds the combat stance holds after a shot (gunplay.gd sets it); standing still plays the combat clip meanwhile
var combat_hold := 0.0
## the grapple (asset catalog "Equipment & gear", owner's Destiny / Ready Player One brief): gunplay anchors it on a
## box within range and the mover is reeled there at GRAPPLE_V, over the ground and gravity, until it arrives,
## the line runs out, or something blocks it; the momentum carries on from the release
const GRAPPLE_V := 17.0
const GRAPPLE_S := 2.2
var grapple_anchor := Vector3.INF
var grapple_t := 0.0
var grapple_cool := 0.0

func grappling() -> bool:
	return grapple_anchor != Vector3.INF

## start reeling toward `anchor` (a point on a box face); false while on cooldown
func grapple_to(anchor: Vector3) -> bool:
	if grapple_cool > 0.0 or grappling():
		return false
	grapple_anchor = anchor
	grapple_t = 0.0
	grounded = false
	if cam:
		Sound.sfx("grapple", -6.0)
	return true

func _release_grapple() -> void:
	grapple_anchor = Vector3.INF
	grapple_cool = 1.0
	# the swing's momentum: the flat speed stays (capped), a little lift so the landing is a hop, not a drop
	var flat := Vector3(velocity.x, 0, velocity.z).limit_length(RUN * 1.3)
	velocity = Vector3(flat.x, maxf(velocity.y * 0.5, 2.5), flat.z)
	y_vel = velocity.y

func _step_grapple(dt: float) -> void:
	grapple_t += dt
	var to := grapple_anchor - (position + Vector3(0, 1.2, 0))
	var dist := to.length()
	if dist < 1.6 or grapple_t > GRAPPLE_S:
		_release_grapple()
		return
	var v := to.normalized() * GRAPPLE_V
	var nx := position.x + v.x * dt
	var nz := position.z + v.z * dt
	var ny := maxf(position.y + v.y * dt, floor_at(nx, nz, position.y))
	var p := _slide(Vector2(nx, nz), Vector2(position.x, position.z), ny)
	var moved := Vector2(p.x - position.x, p.y - position.z).length()
	velocity = v
	position = Vector3(p.x, ny, p.y)
	y_vel = v.y
	heading = lerp_angle(heading, atan2(to.x, to.z), minf(1.0, TURN * dt))
	if grapple_t > 0.25 and moved < GRAPPLE_V * dt * 0.2 and absf(v.y) < 2.0:
		_release_grapple()   # stuck on something before the anchor

# ------------------------------------------------------------------------------------------ combat movement (Nov 22)
## a dodge (close_combat.gd): the body is carried DODGE metres along `dodge_dir` over `dodge_t`, untouchable for the
## first `iframes` seconds, the class's roll / flip / charge / blink clip playing; the stick is ignored meanwhile
var dodge_t := 0.0
var dodge_len := 0.0
var dodge_dir := Vector3.ZERO
var dodge_speed := 0.0
var iframes := 0.0
## knockback: a shove that slides the body and fades (a heavy hit, a blast, a boss slam)
var knock_v := Vector3.ZERO
## seconds the stick and jump are ignored (a stagger, a knockdown, a finisher, a heavy swing)
var locked := 0.0
## the guard is up (close_combat.gd): the block pose, and the body walks
var guard := false
## a gun in hand (gunplay sets it): the combat stance holds the gun at the ready
var armed_pose := false
## aiming down the sights: the tighter stance
var sights := false
## aiming down sights, 0..1 (gunplay.gd eases it by the gun's handling): the camera tucks in over the shoulder and the
## body slows to a walk-strafe, the way an over-the-shoulder shooter aims
var ads_blend := 0.0
## the worn hidden class's pace (feats.gd: the Bulwark is slower, the Riftwalker quicker); set by gunplay for the
## player's own body only
var speed_mult := 1.0
var slide_mult := 1.0     # how far a slide carries (an armour set's bonus, gear_store.gd apply_sets)
## Destiny × CoD (feel.gd, Dec 1): the tactical sprint (a second SPRINT press) and the frame's jump in the air (the second
## JUMP press: GOLIATH Lift, NYX double jump, CIPHER glide). Only the player's own body: `jump_ability` stays empty for
## walkers and bots, and the tactical sprint needs `parkour`.
var tac := Feel.tac_new()
var tactical := false
## firing holds the sprint off for this long (gunplay: CoD's firing breaks a sprint)
var fire_hold := 0.0
var jump_ability: Dictionary = {}
var _clock := 0.0
## Destiny's Crucible (owner, Jan 1: "make it look and run like destiny"): a view can raise the ground jump and the air
## control for its fights (arena_view.gd: a Guardian's ~1 m jump and the strafe in the air Destiny keeps); 1.0 / the
## constant everywhere else
var jump_mult := 1.0
var air_control := AIR_CONTROL

## the frame's air jump (gunplay sets it from the class); "" takes it away
func set_jump_frame(frame: String) -> void:
	jump_ability = Feel.jump_new(frame) if frame != "" else {}

## anything that should drop the tactical sprint (firing, a melee, an ability)
func tac_stop() -> void:
	if tactical:
		tac.t = 0.0
		tac.cool = Feel.TAC_RECHARGE
		tactical = false
## a held pose that outranks the moves' own (the skate race's "skate" / "grind", racing/skate_race.gd); "" = none
var stance_override := ""
var _air_t := 0.0

# ------------------------------------------------------------------------------------------ beta feel pass (Dec 3)
## The owner, Dec 3: make the first ten minutes feel better than anything out. The player's own body only (`parkour`):
##   coyote / buffer   the jump forgives a press COYOTE late off a ledge, or JUMP_BUFFER early before touching down
##   fov_kick          degrees the view widens with pace: up to FOV_SPRINT at a full sprint, FOV_TAC on the tactical
##                     sprint, FOV_SLIDE in a slide; eased. gunplay.gd adds it under its own ADS zoom (it owns cam.fov
##                     when it runs: `fov_by_gun`), otherwise this mover puts it on the camera itself
##   landing dip       a real fall pushes the camera down on a spring and it settles back (heavier falls dip deeper)
##   camera clearance  a wall or pillar pulls the camera in at once; it eases back out at CAM_OUT m/s instead of popping
const COYOTE := 0.12
## air control (the owner's game_feel_rig notes, Dec 26: "air control (lower, e.g., 0.25–0.4)"): off the ground the
## stick moves the operator's flat speed this much as fast as it does on foot; a glide (a jump ability) steers fully
const AIR_CONTROL := 0.35
const JUMP_BUFFER := 0.13
const FOV_SPRINT := 5.0
const FOV_TAC := 8.5
const FOV_SLIDE := 7.0
const DIP_W := 13.0             # rad/s, the landing spring (critically damped)
const DIP_MAX_V := 9.0          # m/s pushed into the spring by the hardest landing (~0.26 m deep)
const CAM_OUT := 5.0
var _coyote := 0.0
var _jump_buf := 0.0
var fov_kick := 0.0
## at the wheel (street_slice.gd sets these each frame it drives, 0 on foot): the view widens with the car's speed — up to
## FOV_DRIVE at its top speed — and FOV_NOS more on the nitrous
const FOV_DRIVE := 9.0
const FOV_NOS := 4.5
var drive_top := 0.0
var drive_boost := false
var _pace_kick := 0.0
var fov_by_gun := false
var _fov_applied := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _cam_len := -1.0
## the seat hand-off (owner, Dec 5): getting into or out of a vehicle eases the camera's pivot and distance from where
## they were to the new ones over HAND_OFF seconds (smoothstep), instead of snapping to the roof or to the kerb
const HAND_OFF := 0.4
var _hand_t := 1.0
var _hand_pivot := Vector3.ZERO
var _hand_dist := 0.0
var _last_pivot := Vector3.INF
var _last_dist := 0.0
## a quick view tick (degrees, eases back): a kill confirmed zooms in a hair (gunplay.gd)
var _punch := 0.0
## the aim assist's slowdown (gunplay.gd sets it each frame from aim_assist.gd; 1 = untouched) and this frame's look drag
var look_scale := 1.0
## the sights' slower look (the owner's ADS controller, set by gunplay each frame: 1.0 at the hip, 0.62 down the sights)
var ads_look := 1.0
## a shot's camera roll (gunplay.gd visual kick): rad, eases back at once; never moves where the crosshair points
var _vk_roll := 0.0

func visual_kick(roll: float) -> void:
	_vk_roll = clampf(_vk_roll + roll, -0.04, 0.04)
var look_in := Vector2.ZERO

func punch_fov(deg: float) -> void:
	_punch = clampf(_punch + deg, -6.0, 6.0)

## a landing at `speed` m/s down: the camera dips on its spring, a hard one rumbles
signal landed(speed: float)   # a hard landing, for the ground's dust (foot_dust.gd)
func _land_impact(speed: float) -> void:
	if speed < 3.0:
		return
	landed.emit(speed)
	_dip_v -= minf(speed * 0.5, DIP_MAX_V)
	if speed > 11.0:
		add_shake(clampf((speed - 11.0) * 0.04, 0.0, 0.3))

## the view's width by pace (degrees over the base), eased toward its target
func _step_fov(dt: float) -> void:
	var want := 0.0
	if drive_top > 0.0:
		var vs := Vector2(velocity.x, velocity.z).length()
		want = FOV_DRIVE * clampf((vs - 8.0) / maxf(drive_top - 8.0, 1.0), 0.0, 1.0) + (FOV_NOS if drive_boost else 0.0)
	elif parkour:
		var sp := Vector2(velocity.x, velocity.z).length()
		want = feel_fov if feel_rig else FOV_SPRINT * clampf((sp - RUN) / (SPRINT - RUN), 0.0, 1.0)
		if tactical:
			want = FOV_TAC
		if slide_t > 0.0:
			want = maxf(want, FOV_SLIDE)
		want *= 1.0 - ads_blend
	_pace_kick = want if dt >= 1.0 else lerpf(_pace_kick, want, 1.0 - exp(-6.0 * dt))
	_punch = 0.0 if dt >= 1.0 else _punch * exp(-9.0 * dt)
	fov_kick = _pace_kick + _punch
	if cam and not fov_by_gun:
		cam.fov += fov_kick - _fov_applied
		_fov_applied = fov_kick

# ------------------------------------------------------------------------------------------- movement pass (Nov 28)
## The owner, Nov 28: "lets work on combat and movement" (movement here; combat stays with the combat session). The
## operator's own body (`parkour`, set by attach_camera — walkers and bots sharing this mover skip all of it) stands on
## box tops, crouches, slides out of a sprint, vaults low cover and climbs onto ledges:
##   crouch   the crouch input held / toggled: CROUCH_SPEED, the camera and the body lowered, `aim_y()` low so a waist-high
##            box hides the operator from enemy fire (enemies.gd aims at `aim_y`)
##   slide    crouch pressed at a run: SLIDE_T seconds carried along the run's line, steering a little, ending in a crouch
##   vault    JUMP (or a sprint) into a box whose top is STEP..VAULT_MAX above the feet and no deeper than VAULT_DEPTH, with
##            ground to land on beyond: over it in VAULT_T, a hand on the top
##   mantle   JUMP into a box whose top is up to MANTLE_MAX above the feet (or a ledge met in the air up to LEDGE_AIR above
##            them) with room to stand on top: hauled up onto it in MANTLE_T
## Every rule reads the same obstacle boxes the mover slides around; nothing here is a physics body.
const CROUCH_SPEED := 1.75
const SLIDE_T := 0.85
## the Running Slide clip: started just before its drop, at the rate that brings it back up as SLIDE_T ends
const SLIDE_CLIP_FROM := 0.1
const SLIDE_CLIP_SPEED := 1.5
const SLIDE_BOOST := 1.12
const VAULT_MAX := 1.3
const VAULT_DEPTH := 1.7
const VAULT_T := 0.5
const MANTLE_MAX := 2.35
const LEDGE_AIR := 2.05
const MANTLE_T := 0.78
const REACH := 0.55          # how far past the body's edge a ledge is felt for
const HEADROOM := 1.7        # clear height needed to stand on a top
var parkour := false
var crouched := false
var slide_t := 0.0
var _slide_dir := Vector3.ZERO
var _slide_v := 0.0
var _crouch_was := false
## take cover (Dec 5, scripts/combat/cover.gd): COVER snaps in behind the box ahead; low cover crouches, sights-up peeks
var cover := CoverRules.new()
var blind_fire := false      # firing while hidden behind cover: shots go wide, and the body shows more
var _crouch_k := 0.0         # 0 standing .. 1 crouched, eased (camera and aim height)
## a vault or a mantle in progress: "" when none
var traverse := ""
var _tr_t := 0.0
var _tr_len := 1.0
var _tr_from := Vector3.ZERO
var _tr_to := Vector3.ZERO
var _tr_peak := 0.0
var _tr_exit := 0.0          # flat speed carried on after it
## the mocap clip playing for the traversal ("" = the key-posed one), and how fast each is played: the captures run long
## (a 3.8 s ledge pull-up) and a fight wants them quicker, so the move's time is the clip's length over this
var _tr_clip := ""
const MOCAP_SPEED := { "vault": 1.5, "mantle_low": 1.5, "mantle_high": 2.0, "ledge_catch": 1.1 }
## --- ladders (owner, Dec 29: "Climb up ladders … Let players have a option to slide down ladders for quicker movement
## instead of Climbing down"): any ladder in the "ladders" group (scripts/world/ladder.gd). Walk into its foot (or, up
## top, walk off the edge over it) and the body takes hold; forward climbs, back climbs down, SPRINT or CROUCH while going
## down lets go of the rungs and slides down the rails, fast; JUMP pushes off it. At the top the body is hauled over onto
## the roof (the mantle); at the foot it steps off — off a slide, landing with a thump.
const LADDER_UP := 2.6           # m/s climbing
const LADDER_DOWN := 2.3         # m/s climbing down
const LADDER_SLIDE := 8.0        # m/s sliding (reached at LADDER_SLIDE_ACCEL)
const LADDER_SLIDE_ACCEL := 16.0
const LADDER_GRAB := 0.75        # how near its foot (or its top edge) the body takes hold
const LADDER_OFF := 0.42         # the body's distance from the rungs
var ladder: Node3D = null
## the gun put away while on a ladder (gunplay.gd sets this: its set_holstered)
var gunplay_holster := Callable()
var ladder_sliding := false
var _ladder_v := 0.0
var _ladder_climbed := 0.0       # metres climbed (the climbing cycle follows it)

## a ladder to take hold of, walking `dir` (flat, unit): its foot when you walk into it, its top when you walk off the
## edge above it; {} when none
func ladder_near(dir: Vector3) -> Dictionary:
	if not is_inside_tree() or dir.length() < 0.1:
		return {}
	for l: Node3D in get_tree().get_nodes_in_group("ladders"):
		if not l.is_visible_in_tree():
			continue
		var f: Vector3 = l.foot()
		if absf(f.x - position.x) > 6.0 or absf(f.z - position.z) > 6.0:
			continue
		var o: Vector3 = l.out()
		var top: float = l.top_y()
		var spot := f + o * LADDER_OFF
		var flat := Vector2(position.x - spot.x, position.z - spot.z).length()
		# at the foot (or anywhere up its height, off a ledge beside it), walking at it
		if flat < LADDER_GRAB and position.y > f.y - 0.6 and position.y < top - 1.0 and dir.dot(-o) > 0.55:
			return { "ladder": l, "at": "foot" }
		# up top, at the edge above it, walking out over it
		var lip := f - o * 0.35
		if absf(position.y - top) < 0.45 and Vector2(position.x - lip.x, position.z - lip.z).length() < LADDER_GRAB + 0.15 and dir.dot(o) > 0.55:
			return { "ladder": l, "at": "top" }
	return {}

func on_ladder() -> bool:
	return ladder != null and is_instance_valid(ladder)

func ladder_on(l: Node3D, at := "foot") -> void:
	ladder = l
	ladder_sliding = false
	_ladder_v = 0.0
	_ladder_climbed = 0.0
	slide_t = 0.0
	crouched = false
	grounded = false
	y_vel = 0.0
	velocity = Vector3.ZERO
	var o: Vector3 = l.out()
	var f: Vector3 = l.foot()
	var spot := f + o * LADDER_OFF
	var y := clampf(position.y, f.y, l.top_y() - 1.05)
	if at == "top":
		y = l.top_y() - 1.05     # stepped down over the edge onto the top rungs
	position = Vector3(spot.x, y, spot.z)
	heading = atan2(-o.x, -o.z)
	if gunplay_holster.is_valid():
		gunplay_holster.call(true)
	if cam:
		Sound.sfx("ladder_grab", -8.0, 0.08)

func ladder_off(push := Vector3.ZERO) -> void:
	ladder = null
	ladder_sliding = false
	if rig and rig.action:
		rig.action.stop(0.15)
	if gunplay_holster.is_valid():
		gunplay_holster.call(false)
	velocity = push
	y_vel = push.y
	velocity.y = 0.0

func _step_ladder(dt: float, move: Vector2, jump: bool, sprint: bool, crouch: bool) -> void:
	var l := ladder
	var o: Vector3 = l.out()
	var f: Vector3 = l.foot()
	var top: float = l.top_y()
	if jump:
		ladder_off(o * 3.2 + Vector3(0, 3.0, 0))
		grounded = false
		return
	var going := move.y
	ladder_sliding = going < -0.3 and (sprint or crouch)
	var want := 0.0
	if ladder_sliding:
		_ladder_v = maxf(_ladder_v - LADDER_SLIDE_ACCEL * dt, -LADDER_SLIDE)
	else:
		want = going * (LADDER_UP if going > 0.0 else LADDER_DOWN)
		_ladder_v = move_toward(_ladder_v, want, 14.0 * dt)
	var y := position.y + _ladder_v * dt
	_ladder_climbed += absf(_ladder_v) * dt
	var spot := f + o * LADDER_OFF
	position = Vector3(spot.x, y, spot.z)
	heading = atan2(-o.x, -o.z)
	velocity = Vector3(0, _ladder_v, 0)
	# the body on the rungs: the climbing cycle, one every two rungs climbed; the slide's grip on the rails
	if rig:
		rig.rotation = Vector3(0, heading, 0)
		if rig.has_method("scrub"):
			if ladder_sliding:
				if rig.action and rig.action.current() != "ladder_slide":
					rig.act("ladder_slide")
			else:
				rig.scrub("ladder", _ladder_climbed / 0.6)
	if cam and not ladder_sliding and absf(_ladder_v) > 0.2 and fmod(_ladder_climbed, 0.6) < absf(_ladder_v) * dt:
		Sound.sfx("ladder_step", -14.0, 0.15)
	if ladder_sliding and cam and Engine.get_process_frames() % 6 == 0:
		Sound.sfx("ladder_slide", -12.0, 0.1)
	# the top: hauled over onto the roof
	if y >= top - 1.0 and going > 0.3:
		ladder_off()
		var onto := Vector3(f.x, top, f.z) - o * 0.75
		_start_traverse("mantle", onto, top + 0.25, MANTLE_T, 0.0, "mantle_low")
		return
	# the foot: off it (a slide lands with a thump)
	if y <= f.y + 0.02 and _ladder_v <= 0.0:
		var hit := -_ladder_v
		position.y = f.y
		ladder_off()
		grounded = true
		if hit > 5.0:
			landed.emit(hit)
			if cam:
				Sound.sfx("land", -6.0, 0.1)

## --- weight (owner, Nov 28: "floaty, no weight"): the player's own body (parkour) builds speed and sheds it like a
## person, not a cursor — a run is reached in ~0.7 s and a sprint ~1 s after that, a sprint takes ~0.6 s to stop, the
## direction of travel swings round at a rate that falls with speed (a wide arc at a sprint) and a hard reversal at speed
## brakes first. Walkers and bots keep ACCEL / DECEL / TURN.
const P_ACCEL := Feel.ACCEL          # m/s² from a stand up to RUN (feel.gd: Destiny × CoD, Dec 1)
const P_SPRINT_ACCEL := Feel.SPRINT_ACCEL   # m/s² from RUN up to SPRINT
const P_DECEL := 16.0         # m/s² braking with the stick let go: a sprint stops in ~0.45 s over ~1.6 m (was 11: 0.62 s, a 2 m glide on running feet)
const P_TURN_SLOW := 9.0      # rad/s the travel direction swings at walking pace
const P_TURN_FAST := 2.8      # … and at a full sprint
const P_REVERSE := 2.0        # rad: a change of direction past this at speed brakes before it turns
const P_FACE := 10.0          # rad/s the body turns to face its travel
const P_JUMP_V := 4.7         # the player's jump: ~0.5 m off the ground, a body's jump, not a hop to the first floor
const P_GRAVITY := 22.0

func _weighted(v: Vector3, target: Vector3, dt: float) -> Vector3:
	var speed := v.length()
	var want := target.length()
	if want < 0.02:
		return v.move_toward(Vector3.ZERO, P_DECEL * dt)
	var dir_want := target / want
	if speed < 0.4:
		# from a stand the first step goes where the stick points
		return dir_want * minf(want, speed + P_ACCEL * dt)
	var dir := v / speed
	var ang := dir.signed_angle_to(dir_want, Vector3.UP)
	if absf(ang) > P_REVERSE and speed > RUN * 0.6:
		# a hard reversal at speed: plant and brake before turning
		return v.move_toward(Vector3.ZERO, P_DECEL * 1.3 * dt)
	var turn := lerpf(P_TURN_SLOW, P_TURN_FAST, clampf((speed - WALK) / (SPRINT - WALK), 0.0, 1.0)) * dt
	dir = dir.rotated(Vector3.UP, clampf(ang, -turn, turn))
	var acc := P_ACCEL if speed < RUN else P_SPRINT_ACCEL
	var to := minf(want, speed + acc * dt) if want > speed else maxf(want, speed - P_DECEL * dt)
	# a tight turn bleeds speed
	to *= 1.0 - minf(0.35, absf(ang) * 0.12 * dt * 10.0) if absf(ang) > 0.6 else 1.0
	return dir * to

## the mocap movement clips (move_clips.gd) on the operator's own body, played by its action layer; walkers and bots
## never load them
func _mocap() -> bool:
	return parkour and rig != null and rig.action != null and rig.skeleton != null and MoveClips.has("crouch")

func _mocap_play(name: String, speed := 1.0, fade := 0.18, from := 0.0) -> bool:
	if not _mocap() or not MoveClips.has(name):
		return false
	rig.action.mocap(name, MoveClips.clip(name, rig.skeleton), speed, fade, from)
	return true

func _mocap_off(fade := 0.18) -> void:
	if rig and rig.action and rig.action.mocap_name() != "":
		rig.action.mocap_stop(fade)
## the boxes within NEAR_R of the body, gathered once a frame (the street holds ~1,000; every parkour check reads these)
const NEAR_R := 4.5
var _near: Array[AABB] = []
var _near_at := Vector3.INF

func _gather_near() -> void:
	_near.clear()
	_near_at = position
	var x0 := position.x - NEAR_R
	var x1 := position.x + NEAR_R
	var z0 := position.z - NEAR_R
	var z1 := position.z + NEAR_R
	for box in obstacles:
		if box.end.x < x0 or box.position.x > x1 or box.end.z < z0 or box.position.z > z1:
			continue
		_near.append(box)

## the boxes to test around (x, z): the frame's near list when (x, z) is inside it, else every box
func _boxes_near(x: float, z: float) -> Array[AABB]:
	if _near_at != Vector3.INF and absf(x - _near_at.x) < NEAR_R - 1.0 and absf(z - _near_at.z) < NEAR_R - 1.0:
		return _near
	return obstacles

## COVER: snap in behind the box ahead of the aim, or step out of it again
func toggle_cover() -> bool:
	if cover.active:
		cover.leave()
		return false
	if not parkour or not grounded:
		return false
	var aim := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	return cover.enter(CoverRules.find(position, aim, _boxes_near(position.x, position.z)))

## the share of a hit that lands on the operator from `src` (enemies.gd `_hit_operator`)
func cover_mult(src: Vector3, melee: bool) -> float:
	return cover.shield_mult(src, position, melee, blind_fire)

## where an enemy aims and looks for the body: the chest standing, lower crouched, lower still sliding
func aim_y() -> float:
	if slide_t > 0.0:
		return 0.5
	return lerpf(1.1, 0.62, _crouch_k)

func sliding() -> bool:
	return slide_t > 0.0

func traversing() -> bool:
	return traverse != ""

## the contact shadow (vfx/contact_shadow.gd, under the rig) stays on the floor through a jump or a fall, smaller and
## fainter the higher the body is, and gone past a storey
func _pin_contact() -> void:
	if not rig:
		return
	var cs := rig.get_node_or_null("ContactShadow") as Node3D
	if not cs:
		return
	# on the ground (or a floor the scene's ground query doesn't know, like a sidewalk's top) it stays at the feet; only
	# in the air does it drop to the floor below
	var fl := floor_at(position.x, position.z, position.y + 0.05)
	var h := position.y - fl
	if h < 0.3 or fl > position.y:
		cs.position.y = 0.025
		cs.scale = Vector3.ONE
		cs.visible = true
		return
	cs.visible = h < 4.0
	if cs.visible:
		cs.global_position.y = fl + 0.025
		var k := clampf(1.0 - h * 0.22, 0.35, 1.0)
		cs.scale = Vector3(k, 1.0, k)

## the floor under (x, z) for a body whose feet are at `y`: the scene's ground, or the top of a box the feet are on
## (a crate, a car roof, a ledge climbed onto) when that top is within a step of the feet. Only the operator's body uses
## box tops; everyone else walks the ground as before.
func floor_at(x: float, z: float, y: float) -> float:
	var g := (ground_below.call(x, z, y) as float) if ground_below.is_valid() else (ground_at.call(x, z) as float)
	if not parkour:
		return g
	var m := RADIUS * 0.5
	for box in _boxes_near(x, z):
		var top := box.end.y
		if top <= g or top > y + STEP + 0.02:
			continue
		if x < box.position.x - m or x > box.end.x + m or z < box.position.z - m or z > box.end.z + m:
			continue
		g = top
	return g

## the first box face ahead along `dir` that a body at feet height `y` meets within REACH of its edge: the box, its top
## above the feet, the point on the face and how deep the box runs along `dir` from there. Empty when nothing is there.
func _ledge_ahead(dir: Vector3, y: float) -> Dictionary:
	var o := Vector2(position.x, position.z)
	var d := Vector2(dir.x, dir.z).normalized()
	var reach := RADIUS + REACH
	var best := {}
	var best_t := INF
	for box in _boxes_near(position.x, position.z):
		var rise := box.end.y - y
		if rise <= STEP or rise > MANTLE_MAX + 0.6 or box.position.y > y + 1.0:
			continue
		# the flat ray from the body's centre into the box's footprint (slab test)
		var t0 := -INF
		var t1 := INF
		var ok := true
		for ax in 2:
			var oa := o.x if ax == 0 else o.y
			var da := d.x if ax == 0 else d.y
			var lo := box.position.x if ax == 0 else box.position.z
			var hi := box.end.x if ax == 0 else box.end.z
			if absf(da) < 1e-5:
				if oa < lo or oa > hi:
					ok = false
					break
			else:
				var a := (lo - oa) / da
				var b := (hi - oa) / da
				t0 = maxf(t0, minf(a, b))
				t1 = minf(t1, maxf(a, b))
		if not ok or t1 < maxf(t0, 0.0) or t0 > reach or t0 < -0.05:
			continue
		if t0 < best_t:
			best_t = t0
			best = { "box": box, "rise": rise, "t": maxf(t0, 0.0), "depth": t1 - maxf(t0, 0.0) }
	return best

## no box overlaps the upright body standing with feet at `p` (from a little above the feet up to HEADROOM)
func _room_at(p: Vector3) -> bool:
	if p.x < bounds.position.x + RADIUS or p.x > bounds.end.x - RADIUS or p.z < bounds.position.y + RADIUS or p.z > bounds.end.y - RADIUS:
		return false
	var r := RADIUS * 0.8
	for box in _boxes_near(p.x, p.z):
		if box.end.y <= p.y + STEP or box.position.y >= p.y + HEADROOM:
			continue
		if p.x > box.position.x - r and p.x < box.end.x + r and p.z > box.position.z - r and p.z < box.end.z + r:
			return false
	return true

## a vault or a mantle off the box ahead, if one fits: true when it started
func _try_traverse(dir: Vector3, airborne: bool, auto := false) -> bool:
	if not parkour or traversing() or dir.length() < 0.1:
		return false
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var l := _ledge_ahead(dir, position.y)
	if l.is_empty():
		return false
	var box: AABB = l.box
	var rise := float(l.rise)
	var face := position + dir * float(l.t)
	# over it: a low box, shallow enough to clear, ground beyond within a metre and a half of the feet
	if not airborne and rise <= VAULT_MAX and float(l.depth) <= VAULT_DEPTH:
		var land := face + dir * (float(l.depth) + RADIUS + 0.35)
		land.y = floor_at(land.x, land.z, position.y)
		if absf(land.y - position.y) <= 1.5 and _room_at(land):
			_start_traverse("vault", land, box.end.y + 0.3, VAULT_T, maxf(Vector2(velocity.x, velocity.z).length(), RUN * 0.8), "vault")
			return true
	if auto:
		return false
	# onto it: the top in reach (from the ground, or met in the air), standing room on it
	var reach := LEDGE_AIR if airborne else MANTLE_MAX
	if rise <= reach and rise > (0.6 if airborne else STEP):
		var on := face + dir * minf(maxf(float(l.depth) * 0.5, 0.0), RADIUS + 0.3)
		on.y = box.end.y
		if float(l.depth) >= RADIUS * 1.2 and _room_at(on):
			var clip := "ledge_catch" if airborne else ("mantle_low" if rise <= 1.5 else "mantle_high")
			_start_traverse("mantle", on, box.end.y, MANTLE_T * clampf(rise / MANTLE_MAX, 0.65, 1.0), 0.0, clip)
			return true
	return false

func _start_traverse(kind: String, to: Vector3, peak: float, seconds: float, exit_speed: float, clip := "") -> void:
	_tr_clip = ""
	var sp := float(MOCAP_SPEED.get(clip, 1.0))
	if clip != "" and _mocap_play(clip, sp, 0.1):
		# the captured move sets the time; the body's path is stretched over it
		seconds = MoveClips.length_of(clip) / sp
		_tr_clip = clip
	traverse = kind
	_tr_t = 0.0
	_tr_len = seconds
	_tr_from = position
	_tr_to = to
	_tr_peak = peak
	_tr_exit = exit_speed
	slide_t = 0.0
	grounded = false
	y_vel = 0.0
	heading = atan2(to.x - position.x, to.z - position.z)
	if _tr_clip == "" and rig and rig.has_method("act"):
		rig.act(kind, seconds)
	elif rig and rig.action:
		rig.hold("")    # the capture takes the whole body: no held pose over it
	if cam:
		Sound.sfx("jump", -12.0, 0.1)

func _step_traverse(dt: float) -> void:
	_tr_t += dt
	var u := clampf(_tr_t / maxf(_tr_len, 0.01), 0.0, 1.0)
	var p := Vector3.ZERO
	if traverse == "vault":
		# across in one smooth pass, an arc over the top
		var s := u * u * (3.0 - 2.0 * u)
		p = _tr_from.lerp(_tr_to, s)
		var base := lerpf(_tr_from.y, _tr_to.y, s)
		var top := maxf(_tr_peak, maxf(_tr_from.y, _tr_to.y))
		p.y = base + (top - base) * sin(u * PI)
	else:
		# hauled up first (the hands on the edge), then the body steps in over the top
		var up := clampf(u / 0.62, 0.0, 1.0)
		var over := clampf((u - 0.35) / 0.65, 0.0, 1.0)
		p = _tr_from.lerp(_tr_to, over * over * (3.0 - 2.0 * over))
		p.y = lerpf(_tr_from.y, _tr_to.y, 1.0 - (1.0 - up) * (1.0 - up))
	velocity = (p - position) / maxf(dt, 1e-3)
	position = p
	if u >= 1.0:
		var dir := Vector3(_tr_to.x - _tr_from.x, 0, _tr_to.z - _tr_from.z).normalized()
		traverse = ""
		if _tr_clip != "":
			_mocap_off(0.2)
		_tr_clip = ""
		position = _tr_to
		grounded = true
		y_vel = 0.0
		velocity = dir * _tr_exit
		if cam:
			Sound.sfx("land", -12.0)

func dodge(dir: Vector3, dist: float, seconds: float, inv: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = -Vector3(sin(heading), 0, cos(heading))
	dodge_dir = dir.normalized()
	dodge_t = seconds
	dodge_len = seconds
	dodge_speed = dist / maxf(seconds, 0.05)
	iframes = maxf(iframes, inv)
	if rig and rig.has_method("act"):
		# the variant from the dodge's direction in the body's own frame (x its right, y its front)
		var fwd := Vector3(sin(heading), 0, cos(heading))
		var right := Vector3(-cos(heading), 0, sin(heading))   # the body faces +Z with its left at +X
		var local := Vector2(dodge_dir.dot(right), dodge_dir.dot(fwd))
		rig.act(preload("res://scripts/character/combat_clips.gd").dodge_name(local), seconds)
	if cam:
		Sound.sfx("jump", -9.0, 0.1)

func knock(v: Vector3) -> void:
	v.y = 0.0
	knock_v += v

func dodging() -> bool:
	return dodge_t > 0.0

## out in the city the operator is in their own clothes, urban streetwear (owner, Nov 10: "regular civilian clothing urban
## style"); the armour is for the fights (raids, PvP, Killbox, bosses, Mission 01 after the Fracture)
var civilian := true

func build(look: Dictionary = {}) -> void:
	if rig:
		rig.queue_free()
	rig = Rig.new()
	add_child(rig)
	var l: Dictionary = look if not look.is_empty() else CharacterStore.load_look()
	if civilian:
		l = preload("res://scripts/character/wardrobe.gd").civ(l)
	elif not bool(l.get("civ", false)) and String(l.get("model", "")) == "":
		# in a fight, a worn chest set that has its own Meshy body (catalog.gd armour_body) is worn as that body, with the
		# operator's own face on it (owner, Nov 28: "i want more weapons and armor")
		var G := preload("res://scripts/gear/gear_store.gd")
		# Destiny-style modular armour (owner, Jan 2): every slot's look on its own (armour_parts.gd); the base body is the
		# chest's set, else the legs', else the gauntlets'
		var parts: Dictionary = preload("res://scripts/character/armour_parts.gd").looks(G.load_save(), String(l.get("body", "male")))
		var set_id := String(preload("res://scripts/character/armour_parts.gd").base_set(parts))
		if set_id == "":
			set_id = String(G.worn(G.load_save(), "chest").get("set", ""))
		l = l.duplicate()
		l.armour_set = set_id
		l.armour_parts = parts
		if l.has("hero_suit"):
			l.hero = l.hero_suit        # a rebuild (restyle) of a look that wore an armour body: its own hero choice back
		if Rig.Catalog.armour_body(set_id, String(l.get("body", "male"))) != "":
			l.hero_suit = bool(l.get("hero", false))
			l.hero = false
	rig.build(l)
	rig.rotation.y = heading
	# the Ashen Mark (sky_sovereign.gd): survivors of the Sky Sovereign carry his ash on the left shoulder until he falls
	rig.ashen_mark(Sovereign.is_marked(preload("res://scripts/gear/gear_store.gd").profile_load()))

## the character menu changed the clothes, the appearance or the armour style: the body is rebuilt in the same way it was
## built (in armour, out of uniform, a hero suit) with the saved look's style keys, and its guns go back in hand
const STYLE_KEYS := ["hair", "hairColor", "beard", "marks", "outfit", "hat", "eyes", "wear"]
func restyle(saved: Dictionary, armour_style := "") -> void:
	if not rig:
		return
	var l: Dictionary = rig.look.duplicate(true)
	for k in STYLE_KEYS:
		if saved.has(k):
			l[k] = saved[k]
	if bool(l.get("civ", false)):
		l = preload("res://scripts/character/wardrobe.gd").civ(l)
	var was_visible := rig.visible
	build(l)
	rig.visible = was_visible
	if not civilian and not bool(l.get("civ", false)) and not rig.real_body:
		var G := preload("res://scripts/gear/gear_store.gd")
		preload("res://scripts/gear/outfit_look.gd").apply(rig, G.outfit(armour_style))
	for gp in get_tree().get_nodes_in_group("gunplay"):
		if gp.get("player") == self and gp.has_method("remount"):
			gp.remount()

## First-person on foot (owner's spec, Dec 25: a first-person controller, Destiny's own view): the camera sits at the eyes
## and turns with the look, the body is hidden from it (it still casts its shadow) and the gun in the hands stays in view.
## Settings "First-person view on foot", F5 switches. The third-person camera comes back as it was.
const FP_LAYER := 1 << 18          # the body's meshes go here while first-person; the camera leaves the layer out
var first_person := false
var _fp_sweep := 0
func set_first_person(on: bool) -> void:
	first_person = on
	_fp_layers()
	if cam:
		cam.cull_mask = (0xFFFFF & ~FP_LAYER) if on else 0xFFFFF
		_cam_len = -1.0

## every mesh of the body onto the hidden layer (or back), except the gun in the hands (gunplay marks it fp_keep)
func _fp_layers() -> void:
	if rig == null:
		return
	for g in rig.find_children("*", "GeometryInstance3D", true, false):
		var keep := false
		var n: Node = g
		while n != null and n != rig:
			if n.has_meta("fp_keep"):
				keep = true
				break
			n = n.get_parent()
		var gi := g as GeometryInstance3D
		gi.layers = (gi.layers | FP_LAYER) & ~1 if first_person and not keep else (gi.layers | 1) & ~FP_LAYER

func _unhandled_key_input(e: InputEvent) -> void:
	if cam and e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).keycode == KEY_F5:
		set_first_person(not first_person)
		load("res://scripts/front/settings_store.gd").set_value("first_person", first_person)

func attach_camera(c: Camera3D) -> void:
	cam = c
	_make_feel_rig()
	first_person = bool(load("res://scripts/front/settings_store.gd").get_value("first_person"))
	parkour = true
	_fov_applied = 0.0     # the kick lives on the camera it was put on; a new camera starts clean
	fov_by_gun = false
	_cam_len = -1.0
	add_to_group("operator_body")    # the character menu (front/character_menu.gd) re-dresses the player's own body
	cam_yaw = heading + PI    # behind the body
	_place_camera(1.0)
	set_first_person(first_person)

## `move`: x right / y forward on the screen, relative to the camera; `look`: drag in px; `crouch` the crouch input
## (held or toggled by the controls — touch_controls.gd `crouch`)
## Warframe's movement (owner Jan 2: "faster movement", our own names) — the player's body only (parkour):
##   BULLET JUMP  a jump out of a slide or a crouch throws the body along where the camera looks (up a roof, across a
##                street), fast and high
##   WALL RUN     airborne at speed alongside a tall wall: the body runs along it for up to WALL_RUN_T s, barely
##                falling; a jump kicks off it, away from the wall and up
##   AIM GLIDE    aiming in the air after a jump: the fall slows to a drift for up to AIM_GLIDE_T s, to line up shots
const BULLET_JUMP_V := 15.0       # m/s along the look
const BULLET_JUMP_UP := 9.5       # the least upward speed it leaves the ground with (~3.5 m up, a first-floor roof)
const BULLET_JUMP_GRAVITY := 0.55 # gravity's share through the arc's first BULLET_JUMP_T s: a long, floating throw
const BULLET_JUMP_T := 0.7
var _bj_t := 0.0
const WALL_RUN_T := 1.2
const WALL_RUN_MIN_SPEED := 4.5   # how fast along the wall you must be moving to catch it
const WALL_RUN_REACH := 0.75      # how close to the wall's face
const WALL_RUN_GRAVITY := 0.12
const WALL_KICK_OUT := 6.0
const WALL_KICK_UP := 6.2
const AIM_GLIDE_T := 2.6
const AIM_GLIDE_FALL := -1.6      # m/s, the slowest an aim glide falls
const AIM_GLIDE_GRAVITY := 0.18
var bullet_jumps := 0             # (tests)
var wall_runs := 0                # (tests)
var wall_kicks := 0               # (tests)
var wall_run_t := 0.0             # >0 while running along a wall
var _wall_n := Vector3.ZERO       # the wall's outward normal
var _wall_used := 0.0             # wall run spent this airtime
var aim_glide_t := 0.0            # aim glide spent this airtime
var aim_gliding := false
## the flight suit (combat/skywing.gd: Warframe's Archwing, our names): while `flying` the body flies where the camera
## looks (the move stick: forward along the look, up and down with it, strafe beside it), a jump climbs, crouch dives;
## no gravity; it spends `fly_energy`, which refills on the ground; out of energy it drops into a fall (the aim glide
## still there to soften it)
const FLY_SPEED := 17.0
const FLY_BOOST := 1.6            # sprinting in flight
const FLY_CLIMB := 7.0            # a jump's climb, m/s
const FLY_DRAIN := 6.0            # energy a second in the air (100 full: ~16 s)
const FLY_REFILL := 20.0          # a second on the ground
const FLY_CEILING := 140.0        # how high over the ground it will go
var flying := false
var fly_energy := 100.0
var fly_time := 0.0               # (tests) seconds flown

## the suit on or off (skywing.gd): true when it's now flying
func toggle_fly() -> bool:
	if flying:
		flying = false
		return false
	if not parkour or fly_energy < 15.0 or locked > 0.0:
		return false
	flying = true
	grounded = false
	y_vel = maxf(y_vel, 4.0)
	wall_run_t = 0.0
	return true

## the nearest tall face within reach: {normal, box} or {}
func wall_near(at: Vector3) -> Dictionary:
	var best := WALL_RUN_REACH
	var out := {}
	for b in obstacles:
		if b.size.y < 2.2 or at.y + 0.3 < b.position.y or at.y + 1.4 > b.end.y + 0.4:
			continue
		var cx := clampf(at.x, b.position.x, b.end.x)
		var cz := clampf(at.z, b.position.z, b.end.z)
		var d := Vector2(at.x - cx, at.z - cz)
		var dl := d.length()
		if dl > 0.001 and dl < best:
			best = dl
			out = { "normal": Vector3(d.x, 0, d.y) / dl, "box": b }
	return out

func step(dt: float, move: Vector2, look: Vector2, jump: bool, sprint: bool, crouch := false) -> void:
	_pin_contact()
	# a jump out of a slide or a crouch is a bullet jump (read before the slide spends the press)
	var bullet_jump := parkour and jump and grounded and (slide_t > 0.0 or (crouch and _crouch_was)) and locked <= 0.0 and dodge_t <= 0.0
	# grass, bushes and low branches part round the body (weather.gd body_push)
	if is_inside_tree():
		preload("res://scripts/world/weather.gd").apply_player(global_position, Vector2(velocity.x, velocity.z).length() / 7.0)
	if parkour:
		_gather_near()
	# look
	var sens := Settings.sensitivity() * look_scale * ads_look
	look_in = look
	cam_yaw -= look.x * 0.0045 * sens
	cam_pitch = clampf(cam_pitch - look.y * 0.0035 * sens * (-1.0 if Settings.invert() else 1.0), -0.9, 0.45)
	# the camera looks along -Z of its yaw: forward on the stick walks away from the camera
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var want := (fwd * move.y + right * move.x)
	var mag := minf(want.length(), 1.0)
	# crouch (movement pass): a press at a run starts a slide; a sprint stands the body back up
	var crouch_edge := crouch and not _crouch_was
	_crouch_was = crouch
	if parkour:
		var run_speed := Vector2(velocity.x, velocity.z).length()
		if crouch_edge and grounded and slide_t <= 0.0 and not traversing() and locked <= 0.0 and dodge_t <= 0.0 and run_speed > RUN * 0.9:
			slide_t = SLIDE_T
			_slide_dir = Vector3(velocity.x, 0, velocity.z).normalized()
			_slide_v = maxf(run_speed * SLIDE_BOOST, SPRINT) * (Feel.TAC_SLIDE if tactical else 1.0) * slide_mult
			tac_stop()
			if _mocap_play("slide", SLIDE_CLIP_SPEED, 0.08, SLIDE_CLIP_FROM):
				pass   # the captured slide (Running Slide): from the drop to the rise, stretched over SLIDE_T
			elif rig and rig.has_method("act"):
				rig.act("slide", SLIDE_T)
			if cam:
				Sound.sfx("land", -10.0, 0.1)
		crouched = crouch and grounded and not (sprint and mag > 0.6 and slide_t <= 0.0)
	else:
		crouched = false
	if cover.active:
		if not cover.update(position, sprint, jump, ads_blend > 0.3) or not parkour:
			cover.leave()
		elif cover.forces_crouch():
			crouched = true
	blind_fire = cover.active and not cover.peek and combat_hold > 0.0
	_crouch_k = move_toward(_crouch_k, 1.0 if (crouched or slide_t > 0.0) else 0.0, dt * 6.0)
	_clock += dt
	if fire_hold > 0.0:
		fire_hold = maxf(0.0, fire_hold - dt)
		sprint = false
	if parkour:
		var fast := Vector2(velocity.x, velocity.z).length() > SPRINT * 0.85 and mag > 0.6
		tactical = Feel.tac_step(tac, dt, _clock, sprint and mag > 0.6, fast, ads_blend > 0.3 or crouched or slide_t > 0.0 or guard or locked > 0.0 or dodge_t > 0.0)
	# (the gym's stamina lifts the sprint: operator_skills.gd, up to +6%)
	var top := ((Feel.TAC_SPRINT if tactical else SPRINT * Skills.sprint_mult()) if sprint and ads_blend < 0.5 else RUN) if mag > 0.6 else WALK
	if crouched:
		top = CROUCH_SPEED
	top *= lerpf(1.0, 0.55, ads_blend)
	top *= speed_mult
	if not jump_ability.is_empty() and bool(jump_ability.glide):
		top *= Feel.GLIDE_KEEP      # a glide carries its pace on
	var target := want.normalized() * top * mag if mag > 0.02 else Vector3.ZERO
	var rate := ACCEL if mag > 0.02 else DECEL
	if locked > 0.0:
		locked = maxf(0.0, locked - dt)
		target = Vector3.ZERO
		jump = false
	elif guard:
		target = target.limit_length(WALK)
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(target, rate * dt)
	if parkour and locked <= 0.0 and not guard and not (combat_hold > 0.0 and not sprint) and ads_blend < 0.5:
		flat = _weighted(Vector3(velocity.x, 0, velocity.z), target, dt)
	if not grounded and (jump_ability.is_empty() or not bool(jump_ability.glide)):
		var was := Vector3(velocity.x, 0, velocity.z)
		flat = was + (flat - was) * air_control
	iframes = maxf(0.0, iframes - dt)
	if dodge_t > 0.0:
		dodge_t = maxf(0.0, dodge_t - dt)
		# the dodge carries the body: fast out, easing at the end
		var k := clampf(dodge_t / maxf(dodge_len, 0.01), 0.0, 1.0)
		flat = dodge_dir * dodge_speed * (0.55 + 0.9 * k)
		jump = false
		slide_t = 0.0
	elif slide_t > 0.0:
		# the slide carries the run's speed down its line, steering only a little, and fades into the crouch; a jump
		# springs out of it at that speed
		slide_t = maxf(0.0, slide_t - dt)
		if mag > 0.02:
			_slide_dir = _slide_dir.lerp(want.normalized(), minf(1.0, 1.4 * dt)).normalized()
		flat = _slide_dir * _slide_v * (0.35 + 0.65 * slide_t / SLIDE_T)
		if jump:
			slide_t = 0.0
			if rig and rig.action and rig.action.current() == "slide":
				rig.action.stop()
	if knock_v.length() > 0.05:
		flat += knock_v
		knock_v = knock_v.move_toward(Vector3.ZERO, 14.0 * dt)
	else:
		knock_v = Vector3.ZERO
	if (combat_hold > 0.0 and not sprint) or guard:
		# in a fight the body faces where the camera looks and strafes, the way a shooter plays; it no longer turns to
		# face the camera when the stick pulls back
		heading = lerp_angle(heading, cam_yaw + PI, minf(1.0, TURN * dt))
	elif slide_t > 0.0:
		heading = lerp_angle(heading, atan2(_slide_dir.x, _slide_dir.z), minf(1.0, TURN * dt))
	elif parkour and Vector2(flat.x, flat.z).length() > 1.2 and not crouched:
		# the player's body faces where it is actually going: it arcs through a turn instead of snapping round
		heading = lerp_angle(heading, atan2(flat.x, flat.z), minf(1.0, P_FACE * dt))
	elif mag > 0.02:
		var want_heading := atan2(want.x, want.z)
		heading = lerp_angle(heading, want_heading, minf(1.0, TURN * dt))
	grapple_cool = maxf(0.0, grapple_cool - dt)
	if grappling():
		_step_grapple(dt)
		if rig:
			rig.rotation.y = heading
		_animate(GRAPPLE_V, true)
		_place_camera(dt)
		return
	# on a ladder: the climb (or the slide) is the whole move
	if parkour and not on_ladder() and not traversing() and locked <= 0.0 and dodge_t <= 0.0 and mag > 0.5:
		var lad := ladder_near(want.normalized())
		if not lad.is_empty():
			ladder_on(lad.ladder, lad.at)
	if on_ladder():
		_step_ladder(dt, move, jump, sprint, crouch)
		_place_camera(dt)
		return
	# a vault or a mantle carries the body on its own path until it lands
	if parkour and not traversing() and locked <= 0.0 and dodge_t <= 0.0:
		var ahead := want.normalized() if mag > 0.1 else Vector3(sin(heading), 0, cos(heading))
		if grounded and jump and _try_traverse(ahead, false):
			jump = false
		elif grounded and sprint and mag > 0.6 and slide_t <= 0.0 and _try_traverse(ahead, false, true):
			pass   # a sprint into low cover goes over it
		elif not grounded and mag > 0.5 and y_vel < 3.0 and _try_traverse(ahead, true):
			pass   # a ledge met in the air is caught and climbed
	if traversing():
		_step_traverse(dt)
		if rig:
			rig.rotation.y = heading
			rig.rotation.x = 0.0
			rig.rotation.z = 0.0
		if _tr_clip == "":
			_animate(RUN, false)
		_place_camera(dt)
		return
	# vertical
	var gy := floor_at(position.x, position.z, position.y)
	var was_grounded := grounded
	# the beta feel pass (Dec 3): a press a beat after stepping off a ledge still jumps (coyote time), and a press a beat
	# before touching down jumps on landing (the buffer) — the player's own body only; walkers and bots jump on the frame
	var ground_jump := grounded and jump and not flying
	if parkour:
		_coyote = COYOTE if grounded else maxf(0.0, _coyote - dt)
		_jump_buf = JUMP_BUFFER if jump else maxf(0.0, _jump_buf - dt)
		ground_jump = not flying and (grounded or (_coyote > 0.0 and y_vel <= 0.0)) and (jump or (grounded and _jump_buf > 0.0))
	if ground_jump and bullet_jump:
		_coyote = 0.0
		_jump_buf = 0.0
		jump = false
		var look_dir := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch))
		var v := look_dir.normalized() * BULLET_JUMP_V * jump_mult
		y_vel = maxf(v.y, BULLET_JUMP_UP)
		flat = Vector3(v.x, 0, v.z)
		grounded = false
		slide_t = 0.0
		crouched = false
		_air_t = 0.0
		bullet_jumps += 1
		_bj_t = BULLET_JUMP_T
		if rig and rig.has_method("act") and not (rig.action and rig.action.busy()):
			rig.act("jump")
		if cam:
			Sound.sfx("jump", -6.0)
			Sound.sfx("shield", -12.0, 0.1)
			add_shake(0.12)
			feel_fov = maxf(feel_fov, 9.0)
	elif ground_jump:
		_coyote = 0.0
		_jump_buf = 0.0
		jump = false   # the press is spent on the ground jump, not the frame's air jump as well
		y_vel = (P_JUMP_V * jump_mult) if parkour else JUMP_V
		grounded = false
		_air_t = 0.0
		if rig and rig.has_method("act") and not (rig.action and rig.action.busy()):
			rig.act("jump")
		if cam:
			Sound.sfx("jump", -10.0)
	# the frame's air jump (feel.gd): the second press off the ground, then the Lift's thrust / the glide's slow fall
	var grav_k := 1.0
	if not jump_ability.is_empty() and not flying:
		Feel.jump_tick(jump_ability, dt)
		if not grounded and jump:
			var res := Feel.jump_press(jump_ability, y_vel, flat, _air_t, want)
			if bool(res.fired):
				_jump_buf = 0.0
				y_vel = float(res.y_vel)
				flat = res.flat
				if rig and rig.has_method("act") and String(jump_ability.kind) != "glide":
					rig.act("jump")
				if cam:
					Sound.sfx("jump" if String(jump_ability.kind) == "double" else "shield", -7.0, 0.1)
					add_shake(0.25 if String(jump_ability.kind) == "lift" else 0.08)
		if not grounded:
			var air := Feel.jump_air(jump_ability, dt, y_vel)
			y_vel = float(air.y_vel)
			grav_k = float(air.gravity)
	# the flight suit: flown where the camera looks, no gravity, spending energy
	if flying:
		var fly_fwd := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch))
		var fly_right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		var fly_want := (fly_fwd * move.y + fly_right * move.x) * FLY_SPEED * (FLY_BOOST if sprint else 1.0)
		if crouch:
			fly_want.y -= FLY_CLIMB
		var fly_v := Vector3(flat.x, y_vel, flat.z)
		fly_v = fly_v.lerp(fly_want, clampf(dt * 3.0, 0.0, 1.0))
		if jump:
			fly_v.y += FLY_CLIMB        # a jump: a climb kick
			jump = false
		flat = Vector3(fly_v.x, 0, fly_v.z)
		y_vel = fly_v.y
		if position.y - float(ground_at.call(position.x, position.z)) > FLY_CEILING:
			y_vel = minf(y_vel, 0.0)
		grav_k = 0.0
		fly_energy = maxf(0.0, fly_energy - FLY_DRAIN * dt)
		fly_time += dt
		grounded = false
		if fly_energy <= 0.0:
			flying = false
	elif grounded:
		fly_energy = minf(100.0, fly_energy + FLY_REFILL * dt)
	# the wall run: airborne at speed beside a tall wall, moving along it
	if parkour and not grounded and not flying:
		var along_speed := 0.0
		var wn := {}
		if wall_run_t > 0.0 or _wall_used < WALL_RUN_T:
			wn = wall_near(position)
		if not wn.is_empty():
			var n: Vector3 = wn.normal
			var along := flat - n * flat.dot(n)
			along_speed = along.length()
			if wall_run_t > 0.0:
				if jump:
					# the kick off the wall: away and up
					flat = along + n * WALL_KICK_OUT
					y_vel = WALL_KICK_UP
					wall_run_t = 0.0
					_wall_used = WALL_RUN_T
					wall_kicks += 1
					jump = false
					if cam:
						Sound.sfx("jump", -7.0)
				else:
					wall_run_t = maxf(0.0, wall_run_t - dt)
					_wall_used += dt
					flat = along.normalized() * maxf(along_speed, SPRINT) if along_speed > 0.1 else along
					y_vel = maxf(y_vel, -0.5)
					grav_k = minf(grav_k, WALL_RUN_GRAVITY)
					_wall_n = n
			elif along_speed >= WALL_RUN_MIN_SPEED and absf(flat.normalized().dot(n)) < 0.75 and mag > 0.3 and _wall_used < WALL_RUN_T:
				wall_run_t = WALL_RUN_T - _wall_used
				_wall_n = n
				y_vel = maxf(y_vel, 1.2)
				wall_runs += 1
				if cam:
					Sound.sfx("land", -14.0, 0.1)
		elif wall_run_t > 0.0:
			wall_run_t = 0.0      # the wall ended: on into the air
		# the aim glide: aiming in the air slows the fall
		aim_gliding = false
		if wall_run_t <= 0.0 and ads_blend > 0.5 and y_vel < 0.0 and aim_glide_t < AIM_GLIDE_T:
			aim_gliding = true
			aim_glide_t += dt
			grav_k = minf(grav_k, AIM_GLIDE_GRAVITY)
			y_vel = maxf(y_vel, AIM_GLIDE_FALL)
	if _bj_t > 0.0:
		_bj_t = maxf(0.0, _bj_t - dt)
		if not grounded:
			grav_k = minf(grav_k, BULLET_JUMP_GRAVITY)
	if grounded:
		wall_run_t = 0.0
		_wall_used = 0.0
		aim_glide_t = 0.0
		aim_gliding = false
	if not grounded:
		y_vel -= (P_GRAVITY if parkour else GRAVITY) * grav_k * dt
	var ny := position.y + y_vel * dt
	if ny <= gy and y_vel <= 0.0:
		ny = gy
		if parkour and not was_grounded and cam:
			_land_impact(-y_vel)
		y_vel = 0.0
		grounded = true
	elif ny > gy + 0.02:
		grounded = false
	# horizontal, sliding on obstacles and the bounds
	var nx := position.x + flat.x * dt
	var nz := position.z + flat.z * dt
	var p := _slide(Vector2(nx, nz), Vector2(position.x, position.z), ny)
	if wall_at.is_valid() and bool(wall_at.call(p.x, p.y, ny)):
		p = Vector2(position.x, position.z)   # a cave's rock wall
	if slide_t > 0.0 and (p - Vector2(position.x, position.z)).length() < flat.length() * dt * 0.3:
		slide_t = 0.0   # slid into something: the slide ends there
	nx = p.x
	nz = p.y
	# a kerb or a low ledge is stepped onto; a drop is just a fall
	var g2 := floor_at(nx, nz, ny)
	if grounded and g2 > ny and g2 - ny <= STEP:
		ny = g2
	elif grounded and g2 < ny - 0.02:
		grounded = false
	velocity = Vector3(flat.x, y_vel, flat.z)
	position = Vector3(nx, ny, nz)
	if cover.active:
		# held against the face: the body eases to the sit-point's depth, free to slide along the wall
		var depth := (position - cover.point).dot(cover.normal)
		position -= cover.normal * depth * minf(1.0, dt * 10.0)
	# footsteps and the landing, for the operator the camera follows (walkers and bots share this mover, silently)
	if not grounded:
		_air_t += dt
	if grounded and not was_grounded and not jump_ability.is_empty():
		Feel.jump_land(jump_ability)
	if grounded and not was_grounded and rig and rig.action:
		# the landing: a crouch that absorbs it after a real fall, a let-go of the jump pose after a hop
		if rig.action.current() == "jump" or (_air_t > 0.45 and not rig.action.busy()):
			if _air_t > 0.3:
				rig.act("land")
			else:
				rig.action.stop()
		_air_t = 0.0
	# footsteps: one per stride, the stride lengthening from a walk (1.15 m, ~2 a second) to a sprint (2.3 m, ~3 a
	# second); louder and heavier as the pace picks up; the cue is the ground's (grass, dirt, sand, snow, water, paving)
	var heard := cam != null or (listener != null and is_instance_valid(listener) and listener.global_position.distance_to(global_position) < 16.0)
	if heard:
		if grounded and not was_grounded and y_vel <= 0.0 and cam:
			Sound.sfx("land", -8.0)
		var sp := flat.length()
		if grounded and sp > 0.5:
			_step_t -= dt * sp
			if _step_t <= 0.0:
				_step_t = 0.6 + 0.24 * minf(sp, 7.2)
				var cue := "step"
				if surface_at.is_valid():
					cue = String(surface_at.call(position.x, position.z))
				var db := -16.0 + minf(sp, 7.2) * 0.9
				if cam:
					Sound.sfx(cue, db, 0.15)
					_left_foot = not _left_foot
					if on_step.is_valid():
						on_step.call(global_position, cue, heading, _left_foot)
				else:
					Sound.sfx_at(cue, global_position, listener.global_position, db - 4.0)
		else:
			_step_t = minf(_step_t, 0.6)
	combat_hold = maxf(0.0, combat_hold - dt)
	recoil = maxf(0.0, recoil - RECOIL_SETTLE * dt * maxf(recoil, 0.05) * 4.0)
	if rig:
		rig.rotation.y = heading
		_lean_body(dt, flat.length(), sprint)
		if wall_run_t > 0.0:
			# leaning off the wall as it runs along it
			var side := Vector3(cos(heading), 0, -sin(heading)).dot(_wall_n)
			rig.rotation.z = lerpf(rig.rotation.z, -0.35 * signf(side), minf(1.0, dt * 10.0))
		_head_follow()
	_animate(RUN if wall_run_t > 0.0 else flat.length(), sprint or wall_run_t > 0.0)
	_place_camera(dt)

## weight in the body (realism pass, Nov 24 — owner: "make game look and feel realistic"): the operator leans into a turn
## by how fast it turns at speed, forward as it speeds up and back as it pulls up, a little more at a sprint; eased, and
## upright while airborne, dodging or held
var _lean := Vector2.ZERO          # x pitch (forward +), y roll
var _lean_prev_heading := 0.0
var _lean_prev_speed := 0.0
## the operator's head turns to where the camera looks (character_rig.gd head_look), and lets go when that is behind the
## body; only the player's mover has a camera, so bots and people are untouched
func _head_follow() -> void:
	if cam == null or not rig.has_method("head_look"):
		return
	var look := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch))
	var body := Vector3(sin(heading), 0, cos(heading))
	if Vector3(look.x, 0, look.z).normalized().dot(body) < -0.1 or dodge_t > 0.0:
		rig.head_look(null)
	else:
		rig.head_look(position + Vector3(0, 1.55, 0) + look * 12.0)

func _lean_body(dt: float, speed: float, sprint: bool) -> void:
	var d := maxf(dt, 1e-3)
	var turn := angle_difference(_lean_prev_heading, heading) / d
	var accel := (speed - _lean_prev_speed) / d
	_lean_prev_heading = heading
	_lean_prev_speed = speed
	var want := Vector2.ZERO
	if grounded and dodge_t <= 0.0 and locked <= 0.0 and not grappling():
		want.y = clampf(-turn * speed * 0.011, -0.16, 0.16)
		want.x = clampf(accel * 0.010, -0.07, 0.09) + (0.06 if sprint and speed > RUN else 0.0)
	_lean = _lean.lerp(want, 1.0 - exp(-7.0 * dt))
	rig.rotation.x = _lean.x
	rig.rotation.z = _lean.y

func _slide(to: Vector2, from: Vector2, y: float) -> Vector2:
	var p := to
	p.x = clampf(p.x, bounds.position.x + RADIUS, bounds.end.x - RADIUS)
	p.y = clampf(p.y, bounds.position.y + RADIUS, bounds.end.y - RADIUS)
	# the boxes within reach this step, found once: every walker, enemy and the operator runs this over every box on the
	# street (~1,000), and most are far away
	var reach := RADIUS + (to - from).length() + 0.5
	var near: Array[AABB] = []
	for box in obstacles:
		if p.x < box.position.x - reach or p.x > box.end.x + reach or p.y < box.position.z - reach or p.y > box.end.z + reach:
			continue
		if box.end.y <= y + STEP or box.position.y > y + 1.7:
			continue
		near.append(box)
	for i in 2:   # two passes settle corners
		for box in near:
			var cx := clampf(p.x, box.position.x, box.end.x)
			var cz := clampf(p.y, box.position.z, box.end.z)
			var d := p - Vector2(cx, cz)
			var dist := d.length()
			if dist >= RADIUS:
				continue
			if dist < 1e-4:
				# inside the box: push out along the shortest axis toward where we came from
				var dl := p.x - box.position.x; var dr := box.end.x - p.x
				var dn := p.y - box.position.z; var df := box.end.z - p.y
				var m := minf(minf(dl, dr), minf(dn, df))
				if m == dl: p.x = box.position.x - RADIUS
				elif m == dr: p.x = box.end.x + RADIUS
				elif m == dn: p.y = box.position.z - RADIUS
				else: p.y = box.end.z + RADIUS
			else:
				p = Vector2(cx, cz) + d / dist * RADIUS
	return p

## what plays when the body stands still: "idle", or a job idle (work_idle.gd) set by whoever drives the mover
var idle_clip := "idle"
# captured locomotion (owner, Dec 3: Mixamo walk / run / sprint): the rifle 8-way set blended by pace and by the
# direction of travel against the way the body faces (a strafe plays the side-step, a back-pedal the walk backward)
# over the body's own key-posed cycles. Each clip's playback rate keeps the planted foot under the body: the ground
# speed over the pace the clip was captured at (LOCO_PACE, m/s, measured off the Mixamo previews' travel).
const LOCO_PACE := { "loco_walk": 1.45, "loco_walk_back": 1.25, "loco_strafe_left": 1.3, "loco_strafe_right": 1.3,
	"loco_run": 3.7, "loco_run_back": 3.2, "loco_sprint": 6.2 }
var _loco_clips := {}
var _loco_sk: Skeleton3D = null

func _loco_ready() -> bool:
	if not _mocap() or not MoveClips.has("loco_walk"):
		return false
	if _loco_sk != rig.skeleton or _loco_clips.is_empty():
		_loco_sk = rig.skeleton
		_loco_clips = {}
		for n in ["loco_idle", "loco_walk", "loco_walk_back", "loco_strafe_left", "loco_strafe_right", "loco_run", "loco_run_back", "loco_sprint"]:
			var a := MoveClips.clip(n, rig.skeleton)
			if a:
				_loco_clips[n] = a
	return _loco_clips.has("loco_walk")

## the weights for a ground speed, a sprint and the direction of travel in the body's frame (fwd, side: right +)
static func loco_weights(speed: float, sprint: bool, fwd: float, side: float) -> Dictionary:
	var moving := smoothstep(0.12, 0.6, speed)
	var w := { "loco_idle": 1.0 - moving }
	if moving <= 0.0:
		return w
	var dl := Vector2(side, fwd)
	if dl.length() < 0.01:
		dl = Vector2(0, 1)
	dl = dl.normalized()
	var f := maxf(dl.y, 0.0)
	var b := maxf(-dl.y, 0.0)
	var r := maxf(dl.x, 0.0)
	var l := maxf(-dl.x, 0.0)
	var sum := f + b + r + l
	f /= sum; b /= sum; r /= sum; l /= sum
	var run_k := smoothstep(2.2, 4.2, speed)
	var spr_k := smoothstep(5.4, 6.6, speed) * f if sprint else 0.0
	var walk_k := (1.0 - run_k) * moving
	run_k *= moving * (1.0 - spr_k)
	spr_k *= moving
	w["loco_walk"] = walk_k * f
	w["loco_walk_back"] = walk_k * b
	w["loco_run"] = run_k * f
	w["loco_run_back"] = run_k * b
	# side steps: the strafe walks carry the run's sideways share too, played faster
	w["loco_strafe_left"] = (walk_k + run_k) * l
	w["loco_strafe_right"] = (walk_k + run_k) * r
	w["loco_sprint"] = spr_k
	return w

func _locomotion(speed: float, sprint: bool, off: bool) -> void:
	if not rig or not rig.action:
		return
	if off or (slide_t > 0.0) or not _loco_ready():
		if rig.action.locomotion_on():
			rig.action.locomotion_off()
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	var fw := Vector3(sin(heading), 0, cos(heading))
	var rt := fw.cross(Vector3.UP)
	var d := flat.normalized() if flat.length() > 0.05 else fw
	var w := loco_weights(speed, sprint, d.dot(fw), d.dot(rt))
	if not armed_pose:
		w["loco_idle"] = 0.0   # no gun out: the body's own idle stands, and the arms keep its swing (below)
	var rates := {}
	for n in LOCO_PACE:
		rates[n] = clampf(speed / float(LOCO_PACE[n]), 0.6, 1.8)
	rig.action.locomotion(_loco_clips, w, rates, armed_pose)

func _animate(speed: float, sprint: bool) -> void:
	if not rig or not rig.anim:
		return
	if rig.action:
		# the held pose under the moves: the guard, the gun at the ready (or at the sights) in a fight, the sprint lean
		var want := ""
		var aiming := armed_pose and (sights or combat_hold > 0.0)
		if stance_override != "":
			want = stance_override
		elif crouched and not guard and _mocap():
			want = ""    # the captured crouch clips below carry the whole body
		elif crouched and not guard:
			if speed > 0.3:
				want = "crouch_aim_walk" if aiming else "crouch_walk"
			else:
				want = "crouch_aim" if aiming else "crouch"
		elif guard:
			want = "block"
		elif armed_pose and sights:
			want = "aim_sights"
		elif armed_pose and combat_hold > 0.0 and not (sprint and speed > RUN):
			want = "aim"
		elif sprint and speed > RUN * 0.9:
			want = "sprint_lean"
		if want != rig.action.stance_name():
			rig.hold(want)
	if slide_t > 0.0 and rig.action and rig.action.mocap_name() == "slide":
		return   # the captured slide plays out; the crouch takes over as it ends
	var clip := idle_clip if rig.anim.has_animation(idle_clip) else "idle"
	var crouch_clip := crouched and not guard and _mocap()
	_locomotion(speed, sprint and not crouch_clip, crouch_clip)
	if crouch_clip:
		# the captured crouch: the rifle set with a gun out, aiming crouched when the sights are up or in a fight
		var mo := ""
		if speed > 0.3:
			mo = "crouch_walk_rifle" if armed_pose else "crouch_walk"
		else:
			mo = ("crouch_aim" if (sights or combat_hold > 0.0) else "crouch_rifle") if armed_pose else "crouch"
		var msp := clampf(speed / CROUCH_SPEED, 0.6, 1.4) if speed > 0.3 else 1.0
		_mocap_play(mo, msp)
	else:
		_mocap_off()
	if crouch_clip:
		pass   # the body's own clip underneath: the idle
	elif speed > 2.5:     # past a brisk walk the run takes over (the walk clip covers ~1.35 m/s: at 3.2 it would be at 2.4×)
		clip = "run"
	elif speed > 0.3:
		clip = "walk"
	elif combat_hold > 0.0 and rig.anim.has_animation("combat"):
		clip = "combat"
	var anim: AnimationPlayer = rig.anim
	if clip != _clip and anim.has_animation(clip):
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		anim.play(clip, 0.18)
		_clip = clip
	if _clip == "run" or _clip == "walk":
		# the stride matches the ground covered: the speed over what the body's own clip covers (character_rig
		# clip_speed), so the planted foot stays put; the old fixed rates (speed / RUN, speed / WALK) skated the feet
		var natural: float = rig.clip_speed(_clip)
		if natural <= 0.0:
			natural = RUN if _clip == "run" else WALK
		anim.speed_scale = clampf(speed / natural, 0.5, 2.4)
	else:
		anim.speed_scale = 1.0

## start an eased camera hand-off from the view as it is now (street_slice.gd: enter_car / exit_car)
func hand_off() -> void:
	if _last_pivot == Vector3.INF:
		return
	_hand_t = 0.0
	_hand_pivot = _last_pivot
	_hand_dist = _last_dist

func _place_camera(dt: float) -> void:
	if not cam:
		return
	_step_fov(dt)
	# the landing spring (critically damped): pushed by _land_impact, settles back to 0
	if absf(_dip) > 0.0005 or absf(_dip_v) > 0.0005:
		var h := minf(dt, 0.05)
		_dip_v += (-DIP_W * DIP_W * _dip - 2.0 * DIP_W * _dip_v) * h
		_dip += _dip_v * h
	var pivot := position + cam_pivot - Vector3(0, 0.5 * _crouch_k, 0) + Vector3(0, _dip, 0)
	var dist := cam_dist
	if _hand_t < 1.0:
		_hand_t = minf(1.0, _hand_t + minf(dt, 0.1) / HAND_OFF)
		var e := _hand_t * _hand_t * (3.0 - 2.0 * _hand_t)
		pivot = _hand_pivot.lerp(pivot, e)
		dist = lerpf(_hand_dist, cam_dist, e)
	_last_pivot = pivot
	_last_dist = dist
	if first_person:
		_place_eyes(dt)
		return
	var pitch := clampf(cam_pitch + recoil, -0.9, 0.6)
	# (Dec 26 feel) on foot the camera rides the stride a little — a soft rise and fall with each step at a run, more at a
	# sprint — so the run has a rhythm instead of gliding on rails; nothing while driving, aiming or standing
	if drive_top <= 0.0 and grounded:
		var fs := Vector2(velocity.x, velocity.z).length()
		_cam_bob_t += minf(dt, 0.1) * fs * 1.75
		var k_bob := smoothstep(2.0, SPRINT, fs) * (1.0 - ads_blend)
		pivot.y += absf(sin(_cam_bob_t)) * 0.045 * k_bob - 0.02 * k_bob
		pivot += Vector3(cos(cam_yaw), 0, -sin(cam_yaw)) * sin(_cam_bob_t) * 0.018 * k_bob
	var back := Vector3(sin(cam_yaw) * cos(pitch), -sin(pitch), cos(cam_yaw) * cos(pitch))
	var side := Vector3(cos(cam_yaw), 0, -sin(cam_yaw)) * CAM_SIDE
	var want := pivot + back * dist * (1.0 - 0.4 * ads_blend) + side * (1.0 + 0.3 * ads_blend)
	# keep the camera out of the walls: pull it in along the bounds, and never below the ground
	want.x = clampf(want.x, bounds.position.x + 0.3, bounds.end.x - 0.3)
	want.z = clampf(want.z, bounds.position.y + 0.3, bounds.end.y - 0.3)
	want.y = maxf(want.y, (ground_at.call(want.x, want.z) as float) + 0.4)
	want = _clear_camera(pivot, want)
	# in at once, out at CAM_OUT: passing a pillar no longer pops the camera back to full distance in one frame
	var reach := want - pivot
	var reach_len := reach.length()
	if _cam_len < 0.0 or dt >= 1.0 or reach_len <= _cam_len:
		_cam_len = reach_len
	else:
		_cam_len = minf(reach_len, _cam_len + CAM_OUT * dt)
		want = pivot + reach * (_cam_len / maxf(reach_len, 0.001))
	# pulled in by a box right behind (a pillar, the overpass): never into the operator's head — up and over instead,
	# looking down past the shoulder (owner, Nov 11: the view was a face filling the screen)
	if (want - pivot).length() < 1.4:
		want = pivot + Vector3(back.x, 0.0, back.z).normalized() * 1.4 + Vector3(0, 1.1, 0)
	var k := 1.0 if dt >= 1.0 else 1.0 - exp(-14.0 * dt)
	cam.position = cam.position.lerp(want, k)
	if not cam.is_inside_tree():
		_feel(dt)
		return   # a camera not yet in a scene (a headless test): placed, not aimed
	cam.look_at(pivot + side * 0.6 + Vector3(0, 0.1, 0))
	# …and tilts a touch with the body as it leans into a turn at speed (a third of its roll), on foot only
	if drive_top <= 0.0 and rig:
		_cam_roll = lerpf(_cam_roll, -_lean.y * 0.3 * (1.0 - ads_blend), 1.0 - exp(-6.0 * minf(dt, 0.1)))
		cam.rotate_object_local(Vector3(0, 0, 1), _cam_roll)
	if absf(_vk_roll) > 0.0002:
		cam.rotate_object_local(Vector3(0, 0, 1), _vk_roll)   # roll about the view axis: the crosshair's point stays put
		_vk_roll *= exp(-16.0 * minf(dt, 0.1))
	if shake > 0.001:
		# a fast rumble plus a jolt, both fading with the shake (squared, so a big hit kicks and a small one tickles)
		_shake_t += maxf(dt, 0.016)
		var s := shake * shake
		cam.position += cam.global_transform.basis * Vector3(sin(_shake_t * 61.0) * 0.18, cos(_shake_t * 53.0) * 0.14, 0.0) * s
		cam.rotate_object_local(Vector3(0, 0, 1), sin(_shake_t * 47.0) * 0.035 * s)
		cam.rotate_object_local(Vector3(1, 0, 0), cos(_shake_t * 39.0) * 0.02 * s)
		shake = maxf(0.0, shake - (2.2 * dt if dt < 1.0 else shake))
	_feel(dt)

## the first-person camera: at the eyes (lower in a crouch or a slide), a little bob with the stride, turned by the look and
## kicked by the recoil and the landing spring; the shake rides on top as in third person
var _bob_t := 0.0
var _cam_bob_t := 0.0
var _cam_roll := 0.0
func _place_eyes(dt: float) -> void:
	_fp_sweep += 1
	if _fp_sweep % 30 == 0:
		_fp_layers()      # a gun swap or a re-dress brings new meshes
	var flat := Vector2(velocity.x, velocity.z).length()
	_bob_t += minf(dt, 0.1) * flat * 1.6 if grounded else 0.0
	var bob := Vector3(cos(_bob_t * 0.5) * 0.025, absf(sin(_bob_t)) * 0.035, 0.0) * clampf(flat / 6.0, 0.0, 1.0)
	var at := position + Vector3(0, EYE - 0.55 * _crouch_k + _dip, 0)
	var yaw_b := Basis(Vector3.UP, cam_yaw)
	cam.position = at + yaw_b * bob + yaw_b * Vector3(0, 0, -0.12)
	cam.rotation = Vector3(clampf(cam_pitch + recoil, -1.3, 1.3), cam_yaw, 0.0)
	if absf(_vk_roll) > 0.0002:
		cam.rotate_object_local(Vector3(0, 0, 1), _vk_roll)
		_vk_roll *= exp(-16.0 * minf(dt, 0.1))
	if shake > 0.001:
		_shake_t += maxf(dt, 0.016)
		var s := shake * shake
		cam.rotate_object_local(Vector3(0, 0, 1), sin(_shake_t * 47.0) * 0.035 * s)
		cam.rotate_object_local(Vector3(1, 0, 0), cos(_shake_t * 39.0) * 0.02 * s)
		shake = maxf(0.0, shake - (2.2 * dt if dt < 1.0 else shake))
	_feel(dt)

## where the eyes are, for anything that wants to look from the operator
func eye() -> Vector3:
	return position + Vector3(0, EYE, 0)

## the camera pulled in toward the pivot until it sits outside every obstacle (a facade, a parked car, a planter)
func _clear_camera(pivot: Vector3, want: Vector3) -> Vector3:
	# the first box the line from the pivot to the camera crosses: the camera stops just short of it
	var best := 1.0
	var dir := want - pivot
	var len := dir.length()
	if len < 0.01:
		return want
	var lo := Vector3(minf(pivot.x, want.x), minf(pivot.y, want.y), minf(pivot.z, want.z)) - Vector3.ONE * 0.25
	var hi := Vector3(maxf(pivot.x, want.x), maxf(pivot.y, want.y), maxf(pivot.z, want.z)) + Vector3.ONE * 0.25
	var lift := 0.0
	for box in obstacles:
		# only boxes the camera line's own bounds touch (a cheap reject for the ~1,000 on the street)
		if box.end.x < lo.x or box.position.x > hi.x or box.end.z < lo.z or box.position.z > hi.z or box.end.y < lo.y or box.position.y > hi.y:
			continue
		var g := box.grow(0.25)
		if g.has_point(pivot):
			continue
		var hit: Variant = g.intersects_segment(pivot, want)
		if hit != null:
			# a low box (a parked car, a planter, a bollard) lifts the camera over itself instead of pulling it in:
			# the chase camera used to snap in against every car beside the one you drive
			if g.end.y < pivot.y + 1.8 and g.end.y + 0.45 - want.y < 2.2:
				lift = maxf(lift, g.end.y + 0.45 - want.y)
				continue
			best = minf(best, maxf(0.15, (pivot.distance_to(hit) - 0.3) / len))
	var out := pivot.lerp(want, best)
	if lift > 0.0 and best >= 1.0:
		out.y += lift
	return out
