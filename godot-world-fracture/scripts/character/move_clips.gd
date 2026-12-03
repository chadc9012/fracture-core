extends RefCounted
## Motion-captured movement (owner, Nov 28: the key-posed crouch / slide / vault / climb looked stiff — "try again", then
## the Mixamo route: real mocap from the owner's own Mixamo account, which licenses the clips for use in games). The FBX
## clips live in models/operators/moves (downloaded "Without Skin", 30 fps; walks "In Place"); their bones carry the bodies'
## own names (mixamorig_*). They are NOT added to the body's AnimationPlayer: action_layer.gd samples them straight onto the
## skeleton (`mocap`), over the walk / run / idle the player keeps running — adding them to the mixer and cross-fading into
## them crashed Godot 4.6 (signal 11, inside AnimationPlayer.play, depending on which clips were in its libraries).
## `clip(name, sk)` builds a body's copy: rotation tracks per bone (path = the bone name), the hips' translation scaled to
## the body for the in-place clips (the crouch's low hips) and the slide (its drop only), dropped for the one-offs whose
## travel the mover does itself (operator_player.gd moves the body over the box / up the ledge).
##
##   name                 file                      loop   from the owner's pick on Mixamo
##   crouch               crouch.fbx                yes    Crouch Idle
##   crouch_walk          crouch_walk.fbx           yes    Crouched Walking (In Place)
##   crouch_rifle         crouch_rifle.fbx          yes    Idle Crouching (rifle)
##   crouch_aim           crouch_aim.fbx            yes    Idle Crouching Aiming (rifle)
##   crouch_walk_rifle    crouch_walk_rifle.fbx     yes    Rifle Crouch Walk (In Place)
##   vault                vault.fbx                 no     Jumping Over An Obstacle With 1 Hand Planted
##   mantle_low           mantle_low.fbx            no     Climbing Onto A Box Or Short Fence
##   mantle_high          mantle_high.fbx           no     Pulling Up To A Ledge
##   ledge_catch          ledge_catch.fbx           no     Braced Hang To Crouch
##   slide                slide.fbx                 no     Running Slide (keeps the hips' drop; its travel is the mover's)
##   loco_idle            idle.fbx                  yes    Rifle Idle
##   loco_walk / _back    walk.fbx / walk_back.fbx  yes    Walk Forward / Walk Backward (rifle 8-way, In Place)
##   loco_strafe_left/right strafe_*.fbx            yes    Walk Left / Walk Right (rifle 8-way, In Place)
##   loco_run / _back     run.fbx / run_back.fbx    yes    Run Forward / Run Backward (rifle 8-way, In Place)
##   loco_sprint          sprint.fbx                yes    Sprint Forward (rifle 8-way, In Place)
const DIR := "res://models/operators/moves/"
## name -> [file, loops, keeps only the hips' drop]
const CLIPS := {
	"crouch": ["crouch.fbx", true],
	"crouch_walk": ["crouch_walk.fbx", true],
	"crouch_rifle": ["crouch_rifle.fbx", true],
	"crouch_aim": ["crouch_aim.fbx", true],
	"crouch_walk_rifle": ["crouch_walk_rifle.fbx", true],
	"vault": ["vault.fbx", false],
	"mantle_low": ["mantle_low.fbx", false],
	"mantle_high": ["mantle_high.fbx", false],
	"ledge_catch": ["ledge_catch.fbx", false],
	"slide": ["slide.fbx", false, true],
	# locomotion (owner, Dec 3: "do all 4" → Mixamo walk / run / sprint; the rifle 8-way set on X Bot, In Place) —
	# action_layer.gd `locomotion` blends these by speed and direction over the body's own walk / run / idle
	"loco_idle": ["idle.fbx", true],
	"loco_walk": ["walk.fbx", true],
	"loco_walk_back": ["walk_back.fbx", true],
	"loco_strafe_left": ["strafe_left.fbx", true],
	"loco_strafe_right": ["strafe_right.fbx", true],
	"loco_run": ["run.fbx", true],
	"loco_run_back": ["run_back.fbx", true],
	"loco_sprint": ["sprint.fbx", true],
}
const HIPS := "mixamorig_Hips"

## name -> { anim: the imported Animation (paths "Skeleton3D:<bone>"), hips_y: the clip skeleton's hips rest height }
static var _src := {}
## converted clips by hips height + name (the operator's body is rebuilt on every view)
static var _made := {}

static func _source(name: String) -> Dictionary:
	if _src.has(name):
		return _src[name]
	var out := {}
	var path := DIR + String(CLIPS[name][0])
	if ResourceLoader.exists(path):
		var scene: Node = (load(path) as PackedScene).instantiate()
		var aps := scene.find_children("*", "AnimationPlayer", true, false)
		var sks := scene.find_children("*", "Skeleton3D", true, false)
		if not aps.is_empty() and not sks.is_empty():
			var ap: AnimationPlayer = aps[0]
			var sk: Skeleton3D = sks[0]
			var list := ap.get_animation_list()
			if not list.is_empty():
				var hb := sk.find_bone(HIPS)
				out = { "anim": ap.get_animation(list[0]), "hips_y": sk.get_bone_rest(hb).origin.y if hb >= 0 else 1.0 }
		scene.free()
	_src[name] = out
	return out

static func has(name: String) -> bool:
	return CLIPS.has(name) and _source(name).has("anim")

static func loops(name: String) -> bool:
	return CLIPS.has(name) and bool(CLIPS[name][1])

## the length of a clip as imported (seconds), 0 when it is missing
static func length_of(name: String) -> float:
	var s := _source(name) if CLIPS.has(name) else {}
	return (s.anim as Animation).length if s.has("anim") else 0.0

## the clip fitted to `sk`: tracks named by bone, rotations kept, the hips' height scaled to this body; null when missing
static func clip(name: String, sk: Skeleton3D) -> Animation:
	if not CLIPS.has(name) or sk == null:
		return null
	var hb := sk.find_bone(HIPS)
	var body_hips_y := sk.get_bone_rest(hb).origin.y if hb >= 0 else 1.0
	var ck := "%.4f|%s" % [body_hips_y, name]
	if _made.has(ck):
		return _made[ck]
	var s := _source(name)
	if not s.has("anim"):
		return null
	var looped := bool(CLIPS[name][1])
	var keep_y: bool = CLIPS[name].size() > 2 and bool(CLIPS[name][2])
	var src: Animation = s.anim
	var k := body_hips_y / maxf(float(s.hips_y), 1e-4)
	var a := Animation.new()
	a.length = src.length
	a.step = src.step
	a.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	for t in src.get_track_count():
		var p := String(src.track_get_path(t))
		var bone := p.substr(p.find(":") + 1) if p.find(":") >= 0 else ""
		if bone == "" or sk.find_bone(bone) < 0:
			continue
		var ty := src.track_get_type(t)
		if ty == Animation.TYPE_POSITION_3D:
			if bone != HIPS or not (looped or keep_y):
				continue
		elif ty != Animation.TYPE_ROTATION_3D:
			continue
		var nt := a.add_track(ty)
		a.track_set_path(nt, NodePath(bone))
		for i in src.track_get_key_count(t):
			var tm := src.track_get_key_time(t, i)
			if ty == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(nt, tm, src.track_get_key_value(t, i))
			else:
				var v: Vector3 = src.track_get_key_value(t, i)
				# the slide keeps only the hips' drop: the mover carries the body along the ground
				a.position_track_insert_key(nt, tm, Vector3(0.0, v.y * k, 0.0) if keep_y else v * k)
	_made[ck] = a
	return a
