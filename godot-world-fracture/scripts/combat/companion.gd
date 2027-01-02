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
const XP_PER_KILL := 10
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

static func unlocked(p: Dictionary, cid: String) -> bool:
	return COMPANIONS.has(cid) and Progression.level_for(int(p.get("xp", 0))) >= int(COMPANIONS[cid].level)

static func worn(p: Dictionary) -> String:
	var cid := String(p.get("companion", "hound"))
	if cid == "none":
		return "none"
	return cid if unlocked(p, cid) else "hound"

static func rank_of(xp_total: int) -> int:
	# a rank every 100 XP more than the one before (rank 30 at 46,500)
	var r := 0
	while r < RANK_MAX and xp_total >= 50 * (r + 1) * (r + 2):
		r += 1
	return r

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
	var c: Node = gunplay.controls
	if c == null and gunplay.is_inside_tree():
		c = gunplay.get_tree().get_first_node_in_group("touch_controls")
	if c and c.get("mode") != null and String(c.mode) != "foot":
		body.visible = false
		pos = p.position + Vector3(1.5, 0, 1.5)
		return
	body.visible = true
	attack_cd = maxf(0.0, attack_cd - dt)
	revive_cd = maxf(0.0, revive_cd - dt)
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

## the ranks earned this fight into the profile (gunplay's _exit_tree and the tests)
func save_xp(p: Dictionary) -> bool:
	if id == "none" or xp == _saved_xp:
		return false
	if not (p.get("companion_xp") is Dictionary):
		p.companion_xp = {}
	p.companion_xp[id] = xp
	_saved_xp = xp
	return true
