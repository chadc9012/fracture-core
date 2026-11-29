extends RefCounted
## Motion-captured movement (owner, Nov 28: the key-posed crouch / slide / vault / climb looked stiff — "try again", then
## the Mixamo route: real mocap from the owner's own Mixamo account, which licenses the clips for use in games). The FBX
## clips live in models/operators/moves (downloaded "Without Skin", 30 fps; walks "In Place"); their bones carry the bodies'
## own names (mixamorig_*), so `install` copies each into a body's AnimationPlayer as a base clip beside idle / walk / run:
## the track paths are rewritten onto the body's skeleton, bone rotations are kept, and the hips' translation is scaled to
## the body for the in-place clips (the crouch's low hips) or dropped for the one-offs whose travel the mover does itself
## (operator_player.gd moves the body over the box / up the ledge, so a clip's own climb would double it).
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
const DIR := "res://models/operators/moves/"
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
}
const HIPS := "mixamorig_Hips"
## the clips go in their own library on each body's AnimationPlayer ("moves/crouch"): the body's "" library is the imported
## glb's, shared by every walker on that body, and adding clips to it under a playing mixer crashed the engine
const LIB := "moves"

## name -> { anim: Animation (paths "Skeleton3D:<bone>"), hips_y: the clip skeleton's hips rest height }
static var _src := {}
## converted clips shared by bodies on the same skeleton path and hips height (the operator is rebuilt on every view)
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
				out = { "anim": ap.get_animation(list[0]).duplicate(true), "hips_y": sk.get_bone_rest(hb).origin.y if hb >= 0 else 1.0,
					"prefix": String(ap.get_node(ap.root_node).get_path_to(sk)) }
		scene.free()
	_src[name] = out
	return out

## the AnimationPlayer name of a clip ("crouch" -> "moves/crouch")
static func key(name: String) -> String:
	return LIB + "/" + name

## the length of a clip as imported (seconds), 0 when it is missing
static func length_of(name: String) -> float:
	var s := _source(name)
	return (s.anim as Animation).length if s.has("anim") else 0.0

## copies every clip into `anim` (the body's AnimationPlayer driving `sk`); clips already there are left alone
static func install(anim: AnimationPlayer, sk: Skeleton3D) -> void:
	# NOMOCAP=1 leaves the key-posed fallback on (to compare, or to rule the clips out of a crash)
	if OS.has_environment("NOMOCAP"):
		return
	var root := anim.get_node_or_null(anim.root_node)
	if root == null:
		return
	var prefix := String(root.get_path_to(sk))
	var hb := sk.find_bone(HIPS)
	var body_hips_y := sk.get_bone_rest(hb).origin.y if hb >= 0 else 1.0
	var lib: AnimationLibrary = anim.get_animation_library(LIB) if anim.has_animation_library(LIB) else null
	if lib == null:
		lib = AnimationLibrary.new()
		anim.add_animation_library(LIB, lib)
	var key := "%s|%.4f" % [prefix, body_hips_y]
	for name: String in CLIPS:
		if lib.has_animation(name):
			continue
		var ck := key + "|" + name
		if _made.has(ck):
			lib.add_animation(name, _made[ck])
			continue
		var s := _source(name)
		if not s.has("anim"):
			continue
		var looped := bool(CLIPS[name][1])
		var a: Animation = (s.anim as Animation).duplicate(true)
		var k := body_hips_y / maxf(float(s.hips_y), 1e-4)
		for t in range(a.get_track_count() - 1, -1, -1):
			var p := String(a.track_get_path(t))
			var bone := p.substr(p.find(":") + 1) if p.find(":") >= 0 else ""
			if bone == "" or sk.find_bone(bone) < 0:
				a.remove_track(t)
				continue
			a.track_set_path(t, NodePath(prefix + ":" + bone))
			var ty := a.track_get_type(t)
			if ty == Animation.TYPE_POSITION_3D:
				var keep_y: bool = CLIPS[name].size() > 2 and bool(CLIPS[name][2])
				if bone != HIPS or not (looped or keep_y):
					a.remove_track(t)    # only the in-place clips keep the hips' height (the crouch); the rest is the mover's
					continue
				for i in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, i)
					# a travelling clip (the slide) keeps only the hips' drop: the mover carries the body along the ground
					a.track_set_key_value(t, i, Vector3(0.0, v.y * k, 0.0) if keep_y else Vector3(v.x * k, v.y * k, v.z * k))
			elif ty == Animation.TYPE_SCALE_3D:
				a.remove_track(t)
		a.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
		_made[ck] = a
		lib.add_animation(name, a)
