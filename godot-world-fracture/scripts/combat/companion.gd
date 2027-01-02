extends Node3D
## Companions (owner, Jan 2: Warframe's companions, our own names): a hound, a wolf, a fox or a drone that fights
## beside you. It keeps at your heel, goes for the nearest foe in reach (a bite, or the drone's bolts), gets you up
## when you go down (once every REVIVE_COOLDOWN s: the down time cut short, back on your feet at half hull), and ranks
## up with its kills to RANK_MAX (every rank a little more damage). Stepped by gunplay.gd, so every combat view has
## it; the worn one and the ranks are in the profile (profile.companion, profile.companion_xp {id: xp}).
const Sound := preload("res://scripts/audio/sound.gd")
const Progression := preload("res://scripts/progress/progression.gd")

## kind: ground (runs, bites) or air (hovers at your shoulder, shoots); level: the operator level it opens at
const COMPANIONS := {
	"hound": { "name": "Vanguard Hound", "model": "res://models/animals/shepherd.glb", "kind": "ground", "height": 0.7,
		"speed": 8.0, "reach": 18.0, "damage": 45.0, "rate": 1.1, "stun": 0.0, "level": 1,
		"text": "A war dog: runs down the nearest foe and bites. Gets you up faster." },
	"drone": { "name": "Kestrel Drone", "model": "res://models/military/nexus-drone.glb", "kind": "air", "height": 0.55,
		"speed": 10.0, "reach": 26.0, "damage": 11.0, "rate": 0.32, "stun": 0.0, "level": 5,
		"text": "Hovers at your shoulder and fires bolts at whatever you fight." },
	"wolf": { "name": "Ashwolf", "model": "res://models/animals/wolf.glb", "kind": "ground", "height": 0.8,
		"speed": 9.5, "reach": 20.0, "damage": 62.0, "rate": 1.3, "stun": 0.7, "level": 10,
		"text": "Hits hardest, and its bite staggers." },
	"fox": { "name": "Ember Fox", "model": "res://models/animals/fox.glb", "kind": "ground", "height": 0.45,
		"speed": 11.0, "reach": 16.0, "damage": 30.0, "rate": 0.7, "stun": 0.0, "level": 15, "revive": 45.0,
		"text": "Quick and small; gets you up twice as often." },
}
const RANK_MAX := 30
const XP_PER_KILL := 15        # a foe it finishes
const XP_PER_ASSIST := 5       # a foe you finish while it's out with you
## evolution (owner Jan 2 06:17: "Your companion should be able to level up and evolve"): four stages by rank, each
## bigger, with its own look and one more ability; reaching one mid-fight is the evolve moment (a burst, it grows)
##   PACK       rank 0   —
##   POUNCE     rank 10  a ground companion leaps onto a foe up to 9 m off, staggering it; the drone fires twin bolts
##   RALLY      rank 20  when you're hurt it howls (the drone pulses): a quarter of your hull back, every 30 s
##   APEX       rank 30  its hits burn: the foes round its target take a share, and it glows
const STAGES := [
	{ "rank": 0, "prefix": "Young", "scale": 0.8, "ability": "", "text": "" },
	{ "rank": 10, "prefix": "", "scale": 1.0, "ability": "POUNCE", "text": "Leaps onto foes up to 9 m off and staggers them (the drone: twin bolts)." },
	{ "rank": 20, "prefix": "Elder", "scale": 1.15, "ability": "RALLY", "text": "When you're hurt it gives you a quarter of your hull back, every 30 s." },
	{ "rank": 30, "prefix": "Apex", "scale": 1.3, "ability": "APEX", "text": "Its hits burn the foes round its target, and it glows." },
]
const POUNCE_RANGE := 9.0
const POUNCE_COOLDOWN := 6.0
const RALLY_COOLDOWN := 30.0
const RALLY_BELOW := 0.45      # your hull's share under which it rallies
const APEX_SPLASH := 0.4       # of its hit, to each foe within APEX_RADIUS of its target
const APEX_RADIUS := 3.0
const REVIVE_COOLDOWN := 90.0
const HEEL := 2.2              # how far behind and beside you it keeps

var gunplay: Node3D
var id := "hound"
var body: Node3D = null
var anim: AnimationPlayer = null
var pos := Vector3.ZERO
var target = null              # the Gunplay.Target it's after
var attack_cd := 0.0
var revive_cd := 0.0
var revived := 0               # (tests)
var hits := 0                  # (tests)
var kills := 0
var xp := 0
var _saved_xp := 0
var _bob := 0.0
var pounce_cd := 0.0
var rally_cd := 0.0
var pounces := 0               # (tests)
var splashed := 0              # (tests) apex burns
var rallies := 0               # (tests)
var evolved := 0               # (tests) stages reached this fight
var _stage := 0
var _model: Node3D = null
var _base_scale := Vector3.ONE
var _glow: OmniLight3D = null
var _op_kills := -1

static func unlocked(p: Dictionary, cid: String) -> bool:
	return COMPANIONS.has(cid) and Progression.level_for(int(p.get("xp", 0))) >= int(COMPANIONS[cid].level)

static func worn(p: Dictionary) -> String:
	var cid := String(p.get("companion", "hound"))
	if cid == "none":
		return "none"
	return cid if unlocked(p, cid) else "hound"

static func xp_for(r: int) -> int:
	return 10 * r * (r + 1)      # rank 10 at 1,100 XP, rank 20 at 4,200, rank 30 (apex) at 9,300

static func rank_of(xp_total: int) -> int:
	var r := 0
	while r < RANK_MAX and xp_total >= xp_for(r + 1):
		r += 1
	return r

static func stage_of(r: int) -> int:
	var st := 0
	for i in STAGES.size():
		if r >= int(STAGES[i].rank):
			st = i
	return st

## "Elder Ashwolf", "Kestrel Drone" (the grown stage has no prefix)
static func stage_name(cid: String, r: int) -> String:
	var pre := String(STAGES[stage_of(r)].prefix)
	return (pre + " " if pre != "" else "") + String(COMPANIONS[cid].name)

## the abilities it has at rank r
static func abilities(r: int) -> Array:
	var out: Array = []
	for i in range(1, stage_of(r) + 1):
		out.append(String(STAGES[i].ability))
	return out

func has(ability: String) -> bool:
	return ability in abilities(rank_of(xp))

static func rank(p: Dictionary, cid: String) -> int:
	return rank_of(int((p.get("companion_xp", {}) as Dictionary).get(cid, 0)))

## the next one (or "none": no companion) the operator has opened, for the character sheet
static func cycle(p: Dictionary) -> String:
	var ids: Array = COMPANIONS.keys()
	ids.append("none")
	var at := ids.find(worn(p))
	for k in range(1, ids.size() + 1):
		var nid: String = ids[(at + k) % ids.size()]
		if nid == "none" or unlocked(p, nid):
			p.companion = nid
			return nid
	return worn(p)

func def() -> Dictionary:
	return COMPANIONS[id]

func damage() -> float:
	return float(def().damage) * (1.0 + 0.03 * rank_of(xp))

func setup(g: Node3D, p: Dictionary) -> void:
	gunplay = g
	id = worn(p)
	if id == "none":
		return
	xp = int((p.get("companion_xp", {}) as Dictionary).get(id, 0))
	_saved_xp = xp
	var pl: Node3D = g.player
	pos = (pl.position if pl else Vector3.ZERO) + Vector3(1.5, 0, 1.5)
	_build()

func _build() -> void:
	body = Node3D.new()
	body.name = "Companion"
	add_child(body)
	var d := def()
	if ResourceLoader.exists(String(d.model)):
		var m := (load(String(d.model)) as PackedScene).instantiate() as Node3D
		body.add_child(m)
		_model = m
		if id == "fox":
			m.scale = Vector3.ONE * 0.011 * (float(d.height) / 0.6)    # the sample fox is in centimetres, faces -z
			m.rotation.y = PI
		else:
			var box := _aabb(m)
			var k := float(d.height) / maxf(box.size.y if d.kind == "ground" else maxf(box.size.x, box.size.z), 0.001)
			if d.kind == "air":
				k = 0.75 / maxf(maxf(box.size.x, box.size.z), 0.001)
			m.scale = Vector3.ONE * k
			m.position = Vector3(-(box.position.x + box.size.x * 0.5) * k, -box.position.y * k, -(box.position.z + box.size.z * 0.5) * k)
			if d.kind == "air":
				m.rotation.y = PI / 2.0        # the drone model looks down -X
		anim = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and anim.get_animation_list().size() > 0:
			for n in anim.get_animation_list():
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
			anim.play(anim.get_animation_list()[0])
	if d.kind == "air":
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.85, 1.0)
		l.light_energy = 1.2
		l.omni_range = 3.0
		body.add_child(l)
	body.global_position = pos
	_stage = stage_of(rank_of(xp))
	_look(false)

## the stage's size and look: bigger each stage (the model's fitted scale and offset, both times the stage's), the apex
## glowing in embers
func _look(grow: bool) -> void:
	if _model == null:
		return
	if _pos0 == Vector3.INF:
		_pos0 = _model.position
		_base_scale = _model.scale
	var k := float(STAGES[_stage].scale)
	var want := _base_scale * k
	_model.position = _pos0 * k
	if grow and is_inside_tree():
		var tw := _model.create_tween()
		tw.tween_property(_model, "scale", want * 1.15, 0.25)
		tw.tween_property(_model, "scale", want, 0.2)
	else:
		_model.scale = want
	if _stage >= 3 and _glow == null:
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.55, 0.2)
		_glow.light_energy = 2.0
		_glow.omni_range = 3.5
		_glow.position = Vector3(0, 0.6, 0)
		body.add_child(_glow)
		var ov := StandardMaterial3D.new()
		ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ov.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ov.albedo_color = Color(1.0, 0.45, 0.15, 0.18)
		for mi in _model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = ov

var _pos0 := Vector3.INF

## the rank crossed into a new stage: the evolve moment
func _check_evolve() -> void:
	var st := stage_of(rank_of(xp))
	if st <= _stage:
		return
	_stage = st
	evolved += 1
	_look(true)
	var d := def()
	var c := _controls()
	if c and c.has_method("toast"):
		c.toast("%s EVOLVED — %s: %s" % [String(d.name).to_upper(), stage_name(id, rank_of(xp)), String(STAGES[st].text)])
	Sound.sfx("level_up" if ResourceLoader.exists("res://audio/sfx/level_up.wav") else "confirm", -3.0)
	if is_inside_tree():
		load("res://scripts/vfx/ability_fx.gd").burst(self, pos + Vector3(0, 0.5, 0), 2.5, Color(1.0, 0.75, 0.3))

func _controls() -> Node:
	var c: Node = gunplay.controls
	if c == null and gunplay.is_inside_tree():
		c = gunplay.get_tree().get_first_node_in_group("touch_controls")
	return c

func _aabb(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		var xf: Transform3D = (mi as MeshInstance3D).transform
		var pa: Node = mi.get_parent()
		while pa != n and pa is Node3D:
			xf = (pa as Node3D).transform * xf
			pa = pa.get_parent()
		b = xf * b
		box = b if first else box.merge(b)
		first = false
	return box

func _ground(x: float, z: float) -> float:
	var p: Node3D = gunplay.player
	if p and p.get("ground_at") is Callable and (p.ground_at as Callable).is_valid():
		return float(p.ground_at.call(x, z))
	return p.position.y if p else 0.0

func _foes() -> Array:
	return gunplay.grenades._foes() if gunplay.grenades else []

func step(dt: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	var p: Node3D = gunplay.player
	if p == null:
		return
	var d := def()
	# out of a fight on foot (in a car, a jet, a menu): it waits out of sight and comes back at your side
	var c: Node = _controls()
	if c and c.get("mode") != null and String(c.mode) != "foot":
		body.visible = false
		pos = p.position + Vector3(1.5, 0, 1.5)
		return
	body.visible = true
	attack_cd = maxf(0.0, attack_cd - dt)
	revive_cd = maxf(0.0, revive_cd - dt)
	pounce_cd = maxf(0.0, pounce_cd - dt)
	rally_cd = maxf(0.0, rally_cd - dt)
	# your kills while it's out with you count toward its rank too
	var ok_now := int(gunplay.get("kills")) if gunplay.get("kills") != null else 0
	if _op_kills < 0:
		_op_kills = ok_now
	elif ok_now > _op_kills:
		xp += XP_PER_ASSIST * (ok_now - _op_kills)
		_op_kills = ok_now
		_check_evolve()
	# RALLY: you're hurt — it gives you a quarter of your hull back
	var ro0: Node = gunplay.roster
	if has("RALLY") and rally_cd <= 0.0 and ro0 and float(ro0.get("down")) <= 0.0 and float(ro0.hull) < float(ro0.hull_max) * RALLY_BELOW:
		ro0.hull = minf(float(ro0.hull_max), float(ro0.hull) + float(ro0.hull_max) * 0.25)
		rally_cd = RALLY_COOLDOWN
		rallies += 1
		Sound.sfx("shield_up" if ResourceLoader.exists("res://audio/sfx/shield_up.wav") else "confirm", -6.0)
		load("res://scripts/vfx/ability_fx.gd").burst(self, p.position + Vector3(0, 0.8, 0), 1.6, Color(0.5, 1.0, 0.6))
	# the revive: you went down — it gets you up early, at half hull
	var ro: Node = gunplay.roster
	if ro and float(ro.get("down")) > 1.5 and revive_cd <= 0.0:
		ro.down = 1.2
		revive_cd = float(d.get("revive", REVIVE_COOLDOWN))
		revived += 1
		pos = p.position + Vector3(0.8, 0, 0.8)
		Sound.sfx("confirm", -6.0)
		if c and c.has_method("toast"):
			c.toast("%s gets you up" % d.name)
	# pick the nearest foe within reach of you
	if target == null or not target.alive() or _flat(target.box.get_center(), p.position) > float(d.reach) * 1.3:
		target = null
		var bd := float(d.reach)
		for t in _foes():
			var dd := _flat(t.box.get_center(), p.position)
			if dd < bd:
				bd = dd
				target = t
	var want: Vector3
	var speed := float(d.speed)
	var moving := false
	if d.kind == "air":
		var side: Vector3 = p.global_transform.basis.x
		want = p.position + side * 0.9 + Vector3(0, 2.1 + sin(_bob * 2.0) * 0.08, 0) - p.global_transform.basis.z * -0.4
		pos = pos.lerp(want, clampf(dt * 6.0, 0.0, 1.0))
		if target and attack_cd <= 0.0:
			attack_cd = float(d.rate)
			var aim: Vector3 = target.box.get_center()
			gunplay.bullet(pos, aim, "TRACE", pos.y - 2.0, 0.35)
			gunplay.spark(aim, true)
			_hit(target, aim)
			if has("POUNCE") and target and target.alive():       # the drone's second stage: twin bolts
				_hit(target, aim)
			Sound.sfx_at("smg", pos, p.position, -12.0)
		var look: Vector3 = (target.box.get_center() if target else pos - p.global_transform.basis.z)
		if Vector2(look.x - pos.x, look.z - pos.z).length() > 0.1:
			body.look_at(Vector3(look.x, pos.y, look.z), Vector3.UP)
	else:
		if target:
			var tc: Vector3 = target.box.get_center()
			want = Vector3(tc.x, 0, tc.z)
		else:
			var back: Vector3 = p.global_transform.basis.z
			var side: Vector3 = p.global_transform.basis.x
			want = p.position + back * HEEL * 0.6 + side * HEEL * 0.7
			speed = float(d.speed) if _flat(want, pos) > 4.0 else 3.0
		var to := Vector3(want.x - pos.x, 0, want.z - pos.z)
		var dist := to.length()
		# POUNCE: a leap onto a foe a few metres off, staggering it
		if target and has("POUNCE") and pounce_cd <= 0.0 and dist > 2.5 and dist < POUNCE_RANGE:
			pounce_cd = POUNCE_COOLDOWN
			pounces += 1
			pos += to.normalized() * (dist - 1.0)
			to = Vector3(want.x - pos.x, 0, want.z - pos.z)
			dist = to.length()
			target.stun = maxf(target.stun, 0.8)
			attack_cd = 0.0
			if _model and is_inside_tree():
				var tw := _model.create_tween()
				tw.tween_property(_model, "position:y", _model.position.y + 0.8, 0.12)
				tw.tween_property(_model, "position:y", _model.position.y, 0.15)
		var stop := 1.2 if target else 0.6
		moving = dist > stop
		if moving:
			pos += to.normalized() * minf(speed * dt, dist - stop)
		if _flat(pos, p.position) > 45.0:
			pos = p.position + Vector3(1.5, 0, 1.5)     # left far behind: it catches up
		pos.y = _ground(pos.x, pos.z)
		if target and dist <= 1.8 and attack_cd <= 0.0:
			attack_cd = float(d.rate)
			_hit(target, target.box.get_center())
			Sound.sfx_at("melee_hit" if ResourceLoader.exists("res://audio/sfx/melee_hit.wav") else "hitmarker", pos, p.position, -8.0)
			if float(d.stun) > 0.0:
				target.stun = maxf(target.stun, float(d.stun))
		if dist > 0.05:
			var face: Vector3 = pos + (to.normalized() if moving else (target.box.get_center() - pos) if target else -p.global_transform.basis.z)
			if Vector2(face.x - pos.x, face.z - pos.z).length() > 0.05:
				body.look_at(Vector3(face.x, pos.y, face.z), Vector3.UP)
				body.rotate_y(PI)      # the models face +z
		if anim and anim.get_animation_list().has("Run"):
			var clip := "Run" if moving and speed > 5.0 else ("Walk" if moving else "Survey")
			if anim.current_animation != clip:
				anim.play(clip, 0.2)
	_bob += dt
	var y := pos.y
	if d.kind == "ground" and anim == null and moving:
		y += absf(sin(_bob * 11.0)) * 0.06      # no clips: a trot's bob
	body.global_position = Vector3(pos.x, y, pos.z)

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _hit(t, at: Vector3) -> void:
	var was: bool = t.alive()
	gunplay.grenade_hit(t, damage(), at)
	hits += 1
	if was and not t.alive():
		kills += 1
		xp += XP_PER_KILL
	# APEX: the hit burns the foes round it
	if has("APEX") and gunplay.grenades:
		for o in gunplay.grenades._near(at, APEX_RADIUS):
			if o != t and o.alive():
				var ow: bool = o.alive()
				gunplay.grenade_hit(o, damage() * APEX_SPLASH, at)
				splashed += 1
				if ow and not o.alive():
					kills += 1
					xp += XP_PER_KILL
	_check_evolve()

## the ranks earned this fight into the profile (gunplay's _exit_tree and the tests)
func save_xp(p: Dictionary) -> bool:
	if id == "none" or xp == _saved_xp:
		return false
	if not (p.get("companion_xp") is Dictionary):
		p.companion_xp = {}
	p.companion_xp[id] = xp
	_saved_xp = xp
	return true
