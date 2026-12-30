extends SkeletonModifier3D
## Plays combat_clips.gd clips over the body's AnimationPlayer (owner, Nov 21: combat animations). A SkeletonModifier3D runs
## after the animation each frame, so a clip written here sits on top of the walk / run / idle underneath: an "upper" clip
## turns the spine, head and arms and leaves the legs walking, a "full" clip takes every bone it names. Bones a clip never
## names stay as the animation left them. Two channels: `stance` (a held pose — the guard, the gun at the ready, the
## sprint lean; loops) under `action` (a one-off — a swing, a dodge, a reload, a hit, a death). Each fades in and out.
##
##   play(name, clip, speed, seconds)   starts a one-off on the action channel (seconds stretches it to a length)
##   stance(name, clip)                 holds a looping pose ("" clears)
##   stop(fade)                         ends the action (a held one — death, jump — stays until stopped)
## `event(name)` fires as a clip passes one of its event marks (hit, mag_out, mag_in, rack, shell, cast …).

const Clips := preload("res://scripts/character/combat_clips.gd")
const StandIdle := preload("res://scripts/character/stand_idle.gd")
const WorkIdle := preload("res://scripts/character/work_idle.gd")

signal event(name: String)
signal finished(name: String)

const FADE_IN := 0.07
const FADE_OUT := 0.12

var _bones := {}            # role -> bone index
var _unit := 1.0            # skeleton units per metre
var _built := false
var _ch := {
	"stance": { "name": "", "clip": {}, "t": 0.0, "len": 1.0, "w": 0.0, "want": 0.0, "speed": 1.0 },
	"action": { "name": "", "clip": {}, "t": 0.0, "len": 1.0, "w": 0.0, "want": 0.0, "speed": 1.0, "fired": 0 },
}
## seconds advanced by the tests when the modifier is not run by a skeleton update
var manual := false
## look-dev: the clock stands still (a pose held at one moment, freeze_at)
var frozen := false

## look-dev and tests: hold `clip` at `u` (0..1) at full weight
func freeze_at(name: String, clip: Dictionary, u: float) -> void:
	play(name, clip)
	var c: Dictionary = _ch.action
	c.t = u * float(c.len)
	c.w = 1.0
	c.fired = 999
	frozen = true

## a clip whose moment the caller sets every frame (u 0..1, its clock stopped): started on the first call, faded in as
## any action is; another play() or stop() ends it
func scrub(name: String, clip: Dictionary, u: float) -> void:
	if current() != name:
		play(name, clip, 0.0)
	var c: Dictionary = _ch.action
	c.t = fposmod(u, 1.0) * float(c.len) if bool(clip.get("loop", false)) else clampf(u, 0.0, 1.0) * float(c.len)

func _sk() -> Skeleton3D:
	var sk := get_skeleton()
	return sk if sk else get_parent() as Skeleton3D

func _setup() -> void:
	var sk := _sk()
	if not sk:
		return
	var roles := { "hips": "Hips", "spine": "Spine", "spine1": "Spine1", "spine2": "Spine2", "head": "Head", "ra": "RightArm", "re": "RightForeArm", "la": "LeftArm", "le": "LeftForeArm", "rt": "RightUpLeg", "rk": "RightLeg", "lt": "LeftUpLeg", "lk": "LeftLeg" }
	for role in roles:
		var suffix: String = roles[role]
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			if nm.ends_with(suffix) and not (suffix == "Head" and nm.contains("Top")) and not (suffix == "Spine" and (nm.ends_with("Spine1") or nm.ends_with("Spine2"))):
				_bones[role] = i
				break
	if _bones.has("hips"):
		_unit = maxf(sk.get_bone_global_rest(int(_bones.hips)).origin.y / 0.98, 1e-4)
	_built = true

func play(name: String, clip: Dictionary, speed := 1.0, seconds := -1.0) -> void:
	if clip.is_empty():
		return
	var c: Dictionary = _ch.action
	var was := String(c.name)
	c.name = name
	c.clip = clip
	c.t = 0.0
	c.len = seconds if seconds > 0.0 else float(clip.get("len", 0.5)) / maxf(speed, 0.05)
	c.want = 1.0
	c.fired = 0
	if was == "":
		c.w = 0.0

## a stance that replaces another one already showing cross-fades from it over XFADE seconds (movement pass, Nov 28:
## crouch → crouch walk → crouch aim popped from pose to pose); the old one keeps playing underneath until the new one is in
const XFADE := 0.22

func stance(name: String, clip: Dictionary = {}) -> void:
	var c: Dictionary = _ch.stance
	if name == String(c.name) and float(c.want) > 0.0:
		return
	if name == "" or clip.is_empty():
		c.want = 0.0
		return
	if String(c.name) != "" and float(c.w) > 0.05 and not (c.clip as Dictionary).is_empty():
		c.prev = { "clip": c.clip, "t": c.t, "len": c.len }
		c.xf = 0.0
	c.name = name
	c.clip = clip
	c.t = 0.0
	c.len = float(clip.get("len", 1.0))
	c.want = 1.0

func stop(fade := FADE_OUT) -> void:
	_ch.action.want = 0.0
	if fade <= 0.0:
		_ch.action.w = 0.0
		_ch.action.name = ""

func current() -> String:
	return String(_ch.action.name) if float(_ch.action.want) > 0.0 else ""

func stance_name() -> String:
	return String(_ch.stance.name) if float(_ch.stance.want) > 0.0 else ""

## 0..1 through the action
func progress() -> float:
	return clampf(float(_ch.action.t) / maxf(float(_ch.action.len), 1e-4), 0.0, 1.0)

func busy() -> bool:
	return current() != ""

## --- captured clips (move_clips.gd): sampled straight onto the skeleton under the stance and action channels, over the
## AnimationPlayer's walk / run / idle (which keeps running underneath: bones a clip lacks stay as it leaves them). One
## playing, the one it replaced fading out under it.
var _mo := { "name": "", "anim": null, "t": 0.0, "speed": 1.0, "w": 0.0, "want": 0.0, "fade": 0.18, "bones": [] }
var _mo_prev := {}

## plays `anim` (a MoveClips.clip) as `name`; the same name already playing only takes the new speed
func mocap(name: String, anim: Animation, speed := 1.0, fade := 0.18, from := 0.0) -> void:
	if anim == null:
		return
	if name == String(_mo.name) and float(_mo.want) > 0.0:
		_mo.speed = speed
		return
	if String(_mo.name) != "" and float(_mo.w) > 0.02:
		_mo_prev = _mo.duplicate()
	else:
		_mo_prev = {}
	var sk := _sk()
	var bones: Array = []
	for t in anim.get_track_count():
		bones.append(sk.find_bone(String(anim.track_get_path(t))) if sk else -1)
	_mo = { "name": name, "anim": anim, "t": from, "speed": speed, "w": 0.0,
		"want": 1.0, "fade": maxf(fade, 0.0), "bones": bones }
	if fade <= 0.0:
		_mo.w = 1.0

func mocap_stop(fade := 0.18) -> void:
	_mo.want = 0.0
	_mo.fade = fade
	if fade <= 0.0:
		_mo.w = 0.0
		_mo.name = ""

func mocap_speed(speed: float) -> void:
	_mo.speed = speed

## the captured clip playing ("" when none)
func mocap_name() -> String:
	return String(_mo.name) if float(_mo.want) > 0.0 else ""

func _mocap_step(sk: Skeleton3D, c: Dictionary, dt: float, fading_in: bool) -> bool:
	var a: Animation = c.anim
	if a == null:
		return false
	var f := float(c.fade)
	if fading_in:
		c.w = move_toward(float(c.w), float(c.want), dt / f) if f > 0.0 else float(c.want)
	var t := float(c.t) + dt * float(c.speed)
	if a.loop_mode == Animation.LOOP_NONE:
		t = minf(t, a.length)
	else:
		t = fposmod(t, maxf(a.length, 1e-3))
	c.t = t
	var w := float(c.w)
	if w <= 0.0:
		return float(c.want) > 0.0
	var bones: Array = c.bones
	for i in a.get_track_count():
		var b := int(bones[i])
		if b < 0:
			continue
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			_set_rot(sk, b, a.rotation_track_interpolate(i, t), w)
		else:
			var at := a.position_track_interpolate(i, t)
			var base := sk.get_bone_pose_position(b)
			# the slide's track keeps only the hips' height: its x / z stay the walk's
			var to := Vector3(base.x, at.y, base.z) if absf(at.x) < 1e-6 and absf(at.z) < 1e-6 else at
			sk.set_bone_pose_position(b, base.lerp(to, w))
	return true

func _mocap_apply(sk: Skeleton3D, dt: float) -> void:
	if not _mo_prev.is_empty():
		# the clip being replaced keeps playing at full weight under the new one until it is in
		_mo_prev.w = float(_mo_prev.w) if float(_mo.w) < 1.0 else 0.0
		_mocap_step(sk, _mo_prev, dt, false)
		if float(_mo.w) >= 1.0:
			_mo_prev = {}
	if String(_mo.name) == "":
		return
	_mocap_step(sk, _mo, dt, true)
	if float(_mo.want) <= 0.0 and float(_mo.w) <= 0.0:
		_mo.name = ""
		_mo.anim = null

# ------------------------------------------------------------------------------------------------ locomotion
## captured locomotion (owner, Dec 3: Mixamo walk / run / sprint in place of the key-posed cycles): a set of looping
## MoveClips (idle, walk ×4 directions, run fwd / back, sprint) blended by weight every frame, written under the one-off
## mocap and the combat stances. The walks and runs share one phase (their feet stay in step through a blend); the idle
## keeps its own clock. `locomotion(clips, weights, rates)` each frame: name -> Animation, name -> wanted weight,
## name -> playback rate; `locomotion_off()` hands the legs back to the body's AnimationPlayer.
var _lc := {}            # name -> { anim, bones, w, want, rate }
var _lc_phase := 0.0
var _lc_idle_t := 0.0
var _lc_on := false
var _lc_arms := true     # false: the arms are left to the body's own cycle (no gun out: the rifle set's arms would hold air)
const LOCO_BLEND := 7.0  # 1/s: how fast the weights follow

func locomotion(clips: Dictionary, weights: Dictionary, rates: Dictionary, arms := true) -> void:
	_lc_on = true
	_lc_arms = arms
	var sk := _sk()
	for n in clips:
		if not _lc.has(n):
			var a: Animation = clips[n]
			if a == null:
				continue
			var bones: Array = []
			var arm: Array = []
			for t in a.get_track_count():
				var bn := String(a.track_get_path(t))
				bones.append(sk.find_bone(bn) if sk else -1)
				arm.append(bn.contains("Shoulder") or bn.contains("Arm") or bn.contains("Hand"))
			_lc[n] = { "anim": a, "bones": bones, "arm": arm, "w": 0.0, "want": 0.0, "rate": 1.0 }
	for n in _lc:
		_lc[n].want = float(weights.get(n, 0.0))
		_lc[n].rate = float(rates.get(n, 1.0))

func locomotion_off() -> void:
	_lc_on = false

func locomotion_on() -> bool:
	return _lc_on

## the blended weights now (tests)
func locomotion_weights() -> Dictionary:
	var out := {}
	for n in _lc:
		out[n] = float(_lc[n].w)
	return out

func _loco_apply(sk: Skeleton3D, dt: float) -> void:
	if _lc.is_empty():
		return
	var total := 0.0
	var cadence := 0.0
	for n in _lc:
		var c: Dictionary = _lc[n]
		var want := float(c.want) if _lc_on else 0.0
		c.w = move_toward(float(c.w), want, dt * LOCO_BLEND)
		total += float(c.w)
		if n != "loco_idle" and float(c.w) > 0.0:
			cadence += float(c.w) * float(c.rate) / maxf((c.anim as Animation).length, 0.1)
	if total <= 0.001:
		return
	var moving := total - float(_lc.get("loco_idle", { "w": 0.0 }).w)
	if moving > 0.001:
		_lc_phase = fposmod(_lc_phase + dt * cadence / moving, 1.0)
	_lc_idle_t += dt
	# per bone: the clips' rotations slerped in by weight, the hips' height lerped; written over what's there by the
	# blend's total weight (all clips share the X Bot skeleton, so one bone list serves every one of them)
	var rots := {}
	var accw := {}
	var hips := {}
	for n in _lc:
		var c: Dictionary = _lc[n]
		var w := float(c.w)
		if w <= 0.001:
			continue
		var a: Animation = c.anim
		var t := fposmod(_lc_idle_t, a.length) if n == "loco_idle" else _lc_phase * a.length
		var bones: Array = c.bones
		var arm: Array = c.arm
		for i in a.get_track_count():
			var b := int(bones[i])
			if b < 0 or (not _lc_arms and bool(arm[i])):
				continue
			var aw := float(accw.get(b, 0.0))
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var q := a.rotation_track_interpolate(i, t)
				rots[b] = q if aw <= 0.0 else (rots[b] as Quaternion).slerp(q, w / (aw + w))
				accw[b] = aw + w
			elif a.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var p := a.position_track_interpolate(i, t)
				var hk := -1 - b
				var hw := float(accw.get(hk, 0.0))
				hips[b] = p if hw <= 0.0 else (hips[b] as Vector3).lerp(p, w / (hw + w))
				accw[hk] = hw + w
	var k := clampf(total, 0.0, 1.0)
	for b in rots:
		_set_rot(sk, int(b), rots[b], k)
	for b in hips:
		var base := sk.get_bone_pose_position(int(b))
		var to: Vector3 = hips[b]
		sk.set_bone_pose_position(int(b), base.lerp(Vector3(base.x, to.y, base.z), k))

func _process_modification_with_delta(delta: float) -> void:
	if manual:
		return
	apply(delta)

## advance the channels by `dt` and write the pose (the modifier calls this; tests call it by hand)
func apply(dt: float) -> void:
	if frozen:
		dt = 0.0
	if not _built:
		_setup()
	var sk := _sk()
	if not sk or not _built:
		return
	_loco_apply(sk, dt)
	_mocap_apply(sk, dt)
	for key in ["stance", "action"]:
		var c: Dictionary = _ch[key]
		if String(c.name) == "":
			continue
		var target := float(c.want)
		var clip_fade := float((c.clip as Dictionary).get("fade", FADE_IN))
		c.w = move_toward(float(c.w), target, dt / (clip_fade if target > float(c.w) else maxf(FADE_OUT, clip_fade)))
		if float(c.w) <= 0.0 and target <= 0.0:
			if key == "action":
				finished.emit(String(c.name))
			c.name = ""
			continue
		var clip: Dictionary = c.clip
		var len := maxf(float(c.len), 1e-3)
		c.t = float(c.t) + dt
		var u := float(c.t) / len
		if bool(clip.get("loop", false)):
			u = fposmod(u, 1.0)
		elif u >= 1.0:
			u = 1.0
			if key == "action" and not bool(clip.get("hold", false)) and float(c.want) > 0.0:
				c.want = 0.0
		if key == "action":
			var evs: Array = clip.get("events", [])
			while int(c.fired) < evs.size() and float(evs[int(c.fired)][0]) <= u:
				event.emit(String(evs[int(c.fired)][1]))
				c.fired = int(c.fired) + 1
		var w_new := float(c.w)
		if key == "stance" and c.has("prev"):
			# the stance being replaced, still playing, under the new one easing in
			var pv: Dictionary = c.prev
			pv.t = float(pv.t) + dt
			var pclip: Dictionary = pv.clip
			var pu := fposmod(float(pv.t) / maxf(float(pv.len), 1e-3), 1.0) if bool(pclip.get("loop", false)) else minf(1.0, float(pv.t) / maxf(float(pv.len), 1e-3))
			_write(sk, Clips.sample(pclip, pu), String(pclip.get("mask", "full")), float(c.w))
			c.xf = minf(1.0, float(c.xf) + dt / XFADE)
			w_new = float(c.w) * float(c.xf)
			if float(c.xf) >= 1.0:
				c.erase("prev")
		_write(sk, Clips.sample(clip, u), String(clip.get("mask", "full")), w_new)

func _allowed(mask: String, param: String) -> bool:
	match mask:
		"upper":
			return not (param in ["hp", "hr", "hy", "drop", "fwd", "rt", "lt", "rk", "lk"])
		"arms":
			return param in ["ra", "la", "re", "le"]
		"spine":
			return param in ["lean", "twist", "side", "head", "head_turn"]
	return true

func _write(sk: Skeleton3D, p: Dictionary, mask: String, w: float) -> void:
	var has := func(names: Array) -> bool:
		for n in names:
			if p.has(n) and _allowed(mask, n):
				return true
		return false
	var g := func(n: String, d := 0.0) -> float:
		return float(p[n]) if p.has(n) and _allowed(mask, n) else d
	# the spine: lean / twist / side split over its three bones
	if has.call(["lean", "twist", "side"]):
		var q := Quaternion(Vector3.UP, deg_to_rad(g.call("twist") / 3.0)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(-g.call("side") / 3.0)) * Quaternion(Vector3(1, 0, 0), deg_to_rad(g.call("lean") / 3.0))
		for role in ["spine", "spine1", "spine2"]:
			if _bones.has(role):
				_set_rot(sk, int(_bones[role]), StandIdle._turned(sk, int(_bones[role]), q), w)
	if has.call(["head", "head_turn"]) and _bones.has("head"):
		var hq := Quaternion(Vector3.UP, deg_to_rad(g.call("head_turn"))) * Quaternion(Vector3(1, 0, 0), deg_to_rad(g.call("head")))
		_set_rot(sk, int(_bones.head), StandIdle._turned(sk, int(_bones.head), hq), w)
	if _bones.has("hips"):
		var hi := int(_bones.hips)
		if has.call(["hp", "hr", "hy"]):
			var q2 := Quaternion(Vector3.UP, deg_to_rad(g.call("hy"))) * Quaternion(Vector3(0, 0, 1), deg_to_rad(-g.call("hr"))) * Quaternion(Vector3(1, 0, 0), deg_to_rad(g.call("hp")))
			_set_rot(sk, hi, StandIdle._turned(sk, hi, q2), w)
		if has.call(["drop", "fwd"]):
			var base := sk.get_bone_pose_position(hi)
			var off := Vector3(0, -g.call("drop"), g.call("fwd")) * _unit
			sk.set_bone_pose_position(hi, base + off * w)
	for arm in ARMS:
		if p.has(arm) and _allowed(mask, arm) and _bones.has(arm):
			var a: Array = p[arm]
			_set_rot(sk, int(_bones[arm]), _arm(sk, int(_bones[arm]), float(a[0]), float(a[1]), float(a[2]) if a.size() > 2 else 0.0), w)
	for fore in ["re", "le"]:
		if p.has(fore) and _allowed(mask, fore) and _bones.has(fore):
			_set_rot(sk, int(_bones[fore]), WorkIdle._elbow(sk, int(_bones[fore]), float(p[fore])), w)
	for th in ["rt", "lt"]:
		if p.has(th) and _allowed(mask, th) and _bones.has(th):
			var t: Array = p[th]
			_set_rot(sk, int(_bones[th]), _thigh(sk, int(_bones[th]), float(t[0]), float(t[1]) if t.size() > 1 else 0.0), w)
	for kn in ["rk", "lk"]:
		if p.has(kn) and _allowed(mask, kn) and _bones.has(kn):
			var i := int(_bones[kn])
			_set_rot(sk, i, StandIdle._turned(sk, i, WorkIdle._bend(WorkIdle._dir(sk, i), -float(p[kn]))), w)

const ARMS := ["ra", "la"]

func _set_rot(sk: Skeleton3D, i: int, q: Quaternion, w: float) -> void:
	if w >= 0.999:
		sk.set_bone_pose_rotation(i, q)
	else:
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(q, w))

## an upper arm: lowered from the rest A-pose as the stand lowers it, raised back out by `out`, swung forward by `fwd`
## and across the body by `across` (work_idle.gd's arm with the abduction added)
static func _arm(sk: Skeleton3D, i: int, fwd: float, across: float, out: float) -> Quaternion:
	var ad := WorkIdle._dir(sk, i)
	var side := signf(ad.x)
	var lower := maxf(atan2(absf(ad.x), -ad.y) - deg_to_rad(9.0), 0.0) - deg_to_rad(out)
	var lowq := Quaternion(Vector3(0, 0, 1), -side * lower)
	var d := lowq * ad
	var r := Quaternion(Vector3(0, 1, 0), -side * deg_to_rad(across)) * WorkIdle._bend(d, fwd) * lowq
	return StandIdle._turned(sk, i, r)

## a thigh swung forward by `fwd` and out to its side by `out`
static func _thigh(sk: Skeleton3D, i: int, fwd: float, out: float) -> Quaternion:
	var d := WorkIdle._dir(sk, i)
	var side := signf(sk.get_bone_global_rest(i).origin.x)
	var outq := Quaternion(Vector3(0, 0, 1), side * deg_to_rad(out))
	return StandIdle._turned(sk, i, WorkIdle._bend(outq * d, fwd) * outq)
