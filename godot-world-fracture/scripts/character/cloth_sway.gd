extends SkeletonModifier3D
## Loose clothing in the wind (owner, Dec 25: "Idle state movement wind blowing on loose clothing"): the coat tails and
## any other loose chain a body carries (the Warlock frame's coat bones, Bone_0xx — any bone outside the standard rig)
## swing on top of whatever the animation is doing: leaning downwind and fluttering in the gusts while the character
## stands still, trailing behind when they run, settling when the air is calm. Runs after the AnimationPlayer as a
## SkeletonModifier3D, so it never fights the clips.
##   CharacterRig adds one under any skeleton that has such bones (ClothSway.attach(skeleton)).

const WeatherRules := preload("res://scripts/world/weather.gd")

var _bones: Array[int] = []
var _depth: Array[float] = []    # 0 at the root of a chain, 1 at its tip
var _t := 0.0
var _last_pos := Vector3.INF
var _trail := Vector3.ZERO       # the body's recent motion (world), eased
var _last_ms := 0
var indoors := false             # no wind indoors: only the motion trails them

static func loose_bones(sk: Skeleton3D) -> Array[int]:
	var out: Array[int] = []
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if nm.begins_with("Bone_"):
			out.append(i)
	return out

## add the sway to a skeleton that has loose bones; returns it (or null)
static func attach(sk: Skeleton3D) -> Node:
	if sk == null or loose_bones(sk).is_empty() or sk.has_node("ClothSway"):
		return null
	var c: SkeletonModifier3D = (load("res://scripts/character/cloth_sway.gd") as GDScript).new()
	c.name = "ClothSway"
	sk.add_child(c)
	return c

func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_bones = loose_bones(sk)
	for b in _bones:
		# how deep in its chain: count the loose ancestors, normalised by the chain's length below the root
		var d := 0
		var p := sk.get_bone_parent(b)
		while p >= 0 and sk.get_bone_name(p).begins_with("Bone_"):
			d += 1
			p = sk.get_bone_parent(p)
		_depth.append(float(d))
	var mx := 1.0
	for d in _depth:
		mx = maxf(mx, d + 1.0)
	for i in _depth.size():
		_depth[i] = (_depth[i] + 1.0) / mx

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _bones.is_empty():
		return
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1) if _last_ms > 0 else 0.016
	_last_ms = now
	_t += dt
	var pos := sk.global_position
	if _last_pos != Vector3.INF and dt > 0.0:
		var v := (pos - _last_pos) / dt
		v.y = 0.0
		_trail = _trail.lerp(v, clampf(dt * 4.0, 0.0, 1.0))
	_last_pos = pos
	var w := WeatherRules.last_wind
	var wdir := Vector3(w.x, 0.0, w.y)
	var strength := 0.0 if indoors else clampf(w.z, 0.0, 1.0)
	var gust := clampf(w.w, 0.0, 1.0)
	# the push on the cloth: the wind from where it blows, plus the air the body moves through (from ahead of it)
	var push := wdir * strength * (0.6 + 0.6 * gust) - _trail * 0.07
	var pl := push.length()
	if pl < 0.001:
		push = Vector3(0, 0, 0.001)
	var axis_w := Vector3.UP.cross(push.normalized())
	var sk_inv := sk.global_transform.basis.inverse()
	for i in _bones.size():
		var b := _bones[i]
		var k := _depth[i]
		# lean with the push, flutter on top (faster and fuller in a gust), a slow breathing sway even in still air
		var flutter := sin(_t * (5.0 + gust * 4.0) + k * 2.4 + float(b) * 0.7) * (0.06 + 0.12 * strength) * k
		var idle := sin(_t * 1.3 + float(b) * 1.1) * 0.025 * k
		var angle := clampf(pl * 0.35, 0.0, 0.7) * (0.4 + 0.6 * k) + flutter + idle
		var g_basis := sk.get_bone_global_pose(b).basis.orthonormalized()
		var axis_l := (g_basis.inverse() * (sk_inv * axis_w)).normalized()
		if not axis_l.is_finite() or axis_l.length() < 0.5:
			continue
		var rot := sk.get_bone_pose_rotation(b)
		sk.set_bone_pose_rotation(b, rot * Quaternion(axis_l, angle))
