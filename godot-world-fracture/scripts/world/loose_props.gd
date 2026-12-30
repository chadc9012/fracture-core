extends Node3D
## Loose props you can kick and shove (owner, Dec 25: "Add physics to props and debris so you can kick a can move boxes
## if light enough make the game feel life like"). The Blender-built props (tools/blender/make_props.py →
## models/props/*.glb) lie about the streets; each is a little rigid body of its own — no physics server, a few dozen
## cheap integrations — that the player's body hits: a can or a bottle flies off the foot and clatters along, rolling;
## a cardboard box or a trash bag is booted along; a cone tips and tumbles; a crate or a steel drum only budges, pushed
## slowly while you lean on it. They bounce off the ground, slide to a stop on friction, and settle on their side or
## upright. Heavier = less kick: the hit's push is the player's speed over the prop's mass.
##   var lp := LooseProps.new(); add_child(lp); lp.setup(player, ground_callable); lp.spawn("soda_can", pos)

const PROPS := "res://models/props/"
## mass kg, radius m (the body's reach for hits), height m, rolls (round on its side), how it settles
const KIND := {
	"soda_can": { "mass": 0.4, "r": 0.06, "h": 0.12, "rolls": true },
	"bottle": { "mass": 0.5, "r": 0.06, "h": 0.28, "rolls": true },
	"cardboard_box": { "mass": 2.0, "r": 0.3, "h": 0.32, "rolls": false },
	"traffic_cone": { "mass": 3.0, "r": 0.2, "h": 0.7, "rolls": true },
	"trash_bag": { "mass": 6.0, "r": 0.3, "h": 0.5, "rolls": false },
	"wooden_crate": { "mass": 28.0, "r": 0.45, "h": 0.7, "rolls": false },
	"steel_drum": { "mass": 45.0, "r": 0.32, "h": 0.88, "rolls": true },
}
const G := 9.8
## the wind's hold on each (owner, Dec 26: "any loose item that a breeze can move"): a sail area for weather.gd's
## `last_wind` — a cardboard box slides and a can lying on its side rolls along in a stiff wind or a gust; an upright
## can, a crate or a drum never stirs; calm air moves nothing
const SAIL := { "soda_can": 0.55, "bottle": 0.5, "cardboard_box": 5.5, "trash_bag": 4.0, "traffic_cone": 0.4 }
const WeatherRules := preload("res://scripts/world/weather.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## what each sounds like (owner, Dec 29: "kicking a can, everything in the game needs a corresponding sound"): the kick,
## the landing (each bounce), the roll — tools/make_world_sfx.py's cues
const SOUNDS := {
	"soda_can": { "kick": "can_kick", "land": "can_land", "roll": "can_roll", "db": -2.0 },
	"bottle": { "kick": "bottle_clink", "land": "bottle_clink", "roll": "", "db": -4.0 },
	"cardboard_box": { "kick": "box_thud", "land": "box_thud", "roll": "", "db": -8.0 },
	"traffic_cone": { "kick": "box_thud", "land": "box_thud", "roll": "", "db": -6.0 },
	"trash_bag": { "kick": "bag_rustle", "land": "bag_rustle", "roll": "", "db": -8.0 },
	"wooden_crate": { "kick": "box_thud", "land": "box_thud", "roll": "", "db": -3.0 },
	"steel_drum": { "kick": "metal_clang", "land": "metal_clang", "roll": "", "db": -2.0 },
}
var sounded: Array = []            # [cue, kind] of the sounds made (tests read it)
var wind_override := Vector4.INF     # tests
const PLAYER_R := 0.32
const PLAYER_MASS := 80.0

class Prop:
	var node: Node3D
	var kind := ""
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO      # rad/s about world axes
	var resting := true
	var on_side := false
	var hush := 0.0               # seconds before it can sound again (a lean is one sound, not sixty)
	var rolled := 0.0

var player: Node3D
static var default_player: Node3D   # the player when the host had none yet at setup
var ground: Callable = func(_x: float, _z: float) -> float: return 0.0
var props: Array[Prop] = []
var _cache := {}
var _last_player := Vector3.INF

func setup(p: Node3D, ground_at: Callable) -> void:
	player = p
	ground = ground_at

static func exists(kind: String) -> bool:
	return ResourceLoader.exists(PROPS + kind + ".glb")

func spawn(kind: String, at: Vector3, yaw := 0.0) -> Prop:
	if not KIND.has(kind) or not exists(kind):
		return null
	var path := PROPS + kind + ".glb"
	if not _cache.has(path):
		_cache[path] = load(path)
	var n := (_cache[path] as PackedScene).instantiate() as Node3D
	add_child(n)
	n.position = Vector3(at.x, float(ground.call(at.x, at.z)), at.z)
	n.rotation.y = yaw
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 40.0
		if float(KIND[kind].h) < 0.4:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := Prop.new()
	p.node = n
	p.kind = kind
	props.append(p)
	return p

## a push from outside (a blast, a car): `impulse` in kg·m/s at the prop
func shove(p: Prop, impulse: Vector3) -> void:
	var k: Dictionary = KIND[p.kind]
	p.vel += impulse / float(k.mass)
	p.spin += Vector3(impulse.z, 0.0, -impulse.x) / float(k.mass) * 6.0
	p.resting = false

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var pv := Vector3.ZERO
	var pp := Vector3.INF
	var who: Node3D = player if player and is_instance_valid(player) else default_player
	if who and is_instance_valid(who):
		pp = who.global_position
		if _last_player != Vector3.INF:
			pv = (pp - _last_player) / maxf(dt, 1e-4)
		_last_player = pp
	var w: Vector4 = wind_override if wind_override != Vector4.INF else WeatherRules.last_wind
	var eff := w.z * (0.55 + 0.65 * w.w)
	var wdir := Vector3(w.x, 0.0, w.y).normalized() if Vector2(w.x, w.y).length() > 0.001 else Vector3.ZERO
	for p in props:
		var n := p.node
		var k: Dictionary = KIND[p.kind]
		p.hush = maxf(p.hush - dt, 0.0)
		p.rolled = maxf(p.rolled - dt, 0.0)
		var m := float(k.mass)
		var r := float(k.r)
		# the wind on it: only past what holds it still (its friction on the ground, rolling or sliding)
		var sail := float(SAIL.get(p.kind, 0.0))
		if bool(k.rolls) and not p.on_side:
			sail *= 0.15 if p.kind != "traffic_cone" else 1.0     # an upright can or bottle shows the wind almost nothing
		if sail > 0.0 and wdir != Vector3.ZERO and absf(n.global_position.y - float(ground.call(n.position.x, n.position.z)) - (r if p.on_side else 0.0)) < 0.05:
			var acc := sail * eff * eff * 4.0 / m
			var hold := 3.5 if (bool(k.rolls) and p.on_side) else 7.0
			# no faster than the gust could carry it along the ground (a box tumbles at a walk, a can rolls at a jog)
			if acc > hold and p.vel.dot(wdir) < eff * (2.2 if p.on_side else 1.4):
				p.vel += wdir * acc * dt      # the ground's friction (below) takes `hold` back off it
				p.resting = false
		# the player's body: a hit sends it off the foot (light) or leans on it (heavy)
		if pp != Vector3.INF:
			var d := Vector3(n.global_position.x - pp.x, 0.0, n.global_position.z - pp.z)
			var dist := d.length()
			var feet := n.global_position.y - pp.y
			if dist < r + PLAYER_R and feet > -0.6 and feet < 1.2:
				var dir := d / maxf(dist, 0.001) if dist > 0.001 else Vector3(1, 0, 0)
				var closing := maxf(0.0, pv.dot(dir))
				if closing > 0.3:
					# momentum shared by mass: a can leaves at ~1.4x the foot's speed, a drum at a crawl
					var share := PLAYER_MASS / (PLAYER_MASS + m)
					# a heavy thing takes a shove, not a kick: what a foot can move falls off past ~8 kg
					var want := closing * (1.0 + share * 0.3) * share * clampf(8.0 / m, 0.06, 1.0)
					var add := dir * maxf(0.0, want - p.vel.dot(dir))
					if m < 8.0:
						add.y += closing * 0.35 * share   # a kick lifts it off the ground
					p.vel += add
					if p.hush <= 0.0 and add.length() > 0.25:
						_sound(p, "kick", clampf(closing / 4.0, 0.3, 1.0), pp)
					p.spin += Vector3(dir.z, randf_range(-0.6, 0.6), -dir.x) * closing * share * (4.0 if bool(k.rolls) else 2.0) / maxf(r * 4.0, 0.3) * (1.0 if m < 8.0 else 0.0)   # a heavy thing slides, it doesn't tumble
					p.resting = false
				# never inside the body: pushed out of it
				var pen := r + PLAYER_R - dist
				if pen > 0.0:
					n.global_position += dir * pen * (1.0 if m < 20.0 else 0.04)   # a crate or a drum gives only a little way
		if p.resting:
			continue
		# fly, fall, land, bounce, slide, roll
		p.vel.y -= G * dt
		n.position += p.vel * dt
		var gy := float(ground.call(n.position.x, n.position.z))
		# the origin is the prop's base centre: lying on its side, that sits a radius above the ground
		var floor_y := gy + (r if p.on_side else 0.0)
		if n.position.y < floor_y:
			n.position.y = floor_y
			# coming down onto the ground is heard, even a little drop (a can clinks down off a kick)
			if p.vel.y < -0.6 and (p.hush <= 0.0 or p.kind == "soda_can"):
				_sound(p, "land", clampf(-p.vel.y / 5.0, 0.25, 1.0), pp)
			if p.vel.y < -1.2:
				p.vel.y = -p.vel.y * (0.35 if m < 3.0 else 0.15)   # a can clatters, a crate thumps
				p.spin *= 0.7
				# a light round thing lands on its side and rolls on
				if bool(k.rolls) and m < 4.0:
					p.on_side = true
			else:
				p.vel.y = 0.0
				var fric := (3.5 if (bool(k.rolls) and p.on_side) else 7.0) * dt
				var h := Vector2(p.vel.x, p.vel.z)
				h = h.move_toward(Vector2.ZERO, fric)
				p.vel.x = h.x
				p.vel.z = h.y
				p.spin = p.spin.move_toward(Vector3.ZERO, 6.0 * dt)
				if bool(k.rolls) and p.on_side:
					# rolling: the spin follows the ground speed
					var hv := Vector3(p.vel.x, 0, p.vel.z)
					if hv.length() > 0.05:
						p.spin = Vector3(hv.z, 0, -hv.x) / maxf(r, 0.03) * 0.5
					if hv.length() > 1.0 and p.rolled <= 0.0 and String(SOUNDS.get(p.kind, {}).get("roll", "")) != "":
						p.rolled = 1.4
						_sound(p, "roll", clampf(hv.length() / 4.0, 0.3, 1.0), pp)
		if p.spin.length() > 0.01:
			n.rotate(p.spin.normalized(), p.spin.length() * dt)
		# lying down: a light round prop that has tumbled settles on its side; everything else settles back upright
		if p.vel.length() < 0.05 and n.position.y <= floor_y + 0.001 and p.spin.length() < 0.1:
			var b := n.global_transform.basis
			if p.on_side:
				# lying down: its long axis level with the ground, whichever way it ended up pointing
				var ax := Vector3(b.y.x, 0.0, b.y.z)
				if ax.length() < 0.01:
					ax = Vector3(1, 0, 0)
				ax = ax.normalized()
				var side := ax.cross(Vector3.UP).normalized()
				n.global_transform.basis = Basis(side, ax, side.cross(ax)).orthonormalized()
				n.position.y = gy + r
			else:
				var yaw := atan2(b.z.x, b.z.z)
				n.global_transform.basis = Basis(Vector3.UP, yaw)
				n.position.y = gy
			p.resting = true

## one of its sounds, as loud as the hit (`strength` 0..1), from where it is
func _sound(p: Prop, what: String, strength: float, listener: Vector3) -> void:
	var snd: Dictionary = SOUNDS.get(p.kind, {})
	var cue := String(snd.get(what, ""))
	if cue == "":
		return
	p.hush = 0.12 if what == "land" else 0.35
	sounded.append([cue, p.kind])
	if sounded.size() > 32:
		sounded.pop_front()
	var db := float(snd.get("db", 0.0)) + linear_to_db(clampf(strength, 0.05, 1.0))
	if listener == Vector3.INF:
		Sound.sfx(cue, db)
	else:
		Sound.sfx_at(cue, p.node.global_position if p.node.is_inside_tree() else p.node.position, listener, db)
