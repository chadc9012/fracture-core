extends Node3D
## Call-down strikes (owner, Jan 2: Helldivers 2's stratagems, our own names). Hold CALL (T on the desk, CALL on the
## phone), put in the strike's arrow code (the arrow keys / the pad's arrows), and its beacon is thrown where you aim;
## a few seconds later the sky answers. Each has its cooldown. Blasts hurt everyone in them, you too (friendly fire),
## and throw the bodies about.
##   SKY LANCE      one heavy orbital shell on the beacon
##   RAPTOR RUN     a jet's pass: five bombs in a line across your aim
##   BURNING HALO   an orbital laser that burns down whoever is nearest the beacon for eight seconds
##   SUPPLY POD     a pod of rounds and grenades: step up to it and everything is full
##   WARDEN SENTRY  an automatic gun that lands on the beacon and fires at the foes near it for forty seconds
## The four carried (profile.strikes, the character sheet changes them) sit on the call pad with their codes and
## cooldowns. Stepped by gunplay.gd, so every combat view has them.
const AbilityFx := preload("res://scripts/vfx/ability_fx.gd")
const CombatFx := preload("res://scripts/vfx/combat_fx.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const U := "U"
const D := "D"
const L := "L"
const R := "R"
const STRIKES := {
	"sky_lance": { "name": "Sky Lance", "code": [U, R, D, D, R], "cooldown": 90.0, "delay": 3.0, "radius": 7.0, "damage": 900.0,
		"color": Color(1.0, 0.45, 0.2), "text": "One heavy orbital shell on the beacon." },
	"raptor_run": { "name": "Raptor Run", "code": [U, R, D, R], "cooldown": 60.0, "delay": 2.2, "radius": 5.0, "damage": 380.0,
		"bombs": 5, "spread": 22.0, "color": Color(1.0, 0.7, 0.3), "text": "A jet's pass: five bombs in a line across your aim." },
	"burning_halo": { "name": "Burning Halo", "code": [R, D, U, R, D], "cooldown": 240.0, "delay": 2.5, "radius": 2.6, "damage": 220.0,
		"secs": 8.0, "reach": 22.0, "color": Color(1.0, 0.25, 0.2), "text": "An orbital laser burns down whoever is nearest, for eight seconds (damage a second)." },
	"supply_pod": { "name": "Supply Pod", "code": [D, D, U, R], "cooldown": 120.0, "delay": 2.0, "radius": 1.4, "damage": 60.0,
		"color": Color(0.45, 0.85, 1.0), "text": "Rounds and grenades: step up to it and every gun and the pouch are full." },
	"warden_sentry": { "name": "Warden Sentry", "code": [D, U, R, R, U], "cooldown": 150.0, "delay": 2.0, "radius": 1.2, "damage": 14.0,
		"secs": 40.0, "reach": 35.0, "rate": 0.12, "color": Color(0.5, 1.0, 0.55), "text": "An automatic gun on the beacon: it fires at foes near it for forty seconds." },
}
const DEFAULT := ["sky_lance", "raptor_run", "supply_pod", "warden_sentry"]
## how they're had (owner Jan 2 06:18, "2&4": bought with Nex once you're at the level, then upgraded): the Supply
## Pod is everyone's; the rest are bought at the ARMORY on the character sheet
const SHOP := {
	"supply_pod": { "level": 1, "price": 0 },
	"sky_lance": { "level": 3, "price": 1500 },
	"raptor_run": { "level": 6, "price": 2500 },
	"warden_sentry": { "level": 10, "price": 3500 },
	"burning_halo": { "level": 18, "price": 6000 },
}
## three marks of upgrade per strike, bought in turn: each takes 15% off the cooldown and adds 10% to the blast and
## its damage; the Raptor Run also drops one more bomb, the Sentry fires 10 s longer, the Halo burns 2 s longer
const UPGRADE_COSTS := [1000, 2500, 5000]
const MARKS := ["Mk I", "Mk II", "Mk III", "Mk IV"]
const SLOTS := 4
const THROW_REACH := 28.0      # the furthest a beacon lands along the aim
const POD_REACH := 2.6         # how close you step to a supply pod to take it
const FF_MULT := 0.25          # what a blast does to the operator (or an ally) caught in it, of its damage

var gunplay: Node3D
var carried: Array = []        # strike ids in their slots
var specs := {}                # id → its numbers at its mark (spec_at)
var cooldown := {}             # id → seconds left
var code: Array = []           # the arrows put in so far
var calling := false           # CALL held / the pad open
var live: Array = []           # beacons, lasers, sentries, pods: { kind, id, pos, t, ... }
var called := 0                # (tests) strikes that came down
var ff_hits := 0               # (tests) times a strike caught the operator
var last_result := ""          # (tests / the HUD) what the last call did
var pad: Control = null        # the phone's call pad (built when there are touch controls)
var _pad_list: Label = null
var _keys_was := {}
var _mats := {}

static func owns(p: Dictionary, id: String) -> bool:
	return STRIKES.has(id) and (int(SHOP[id].price) == 0 or id in (p.get("strikes_owned", []) as Array))

static func owned(p: Dictionary) -> Array:
	return STRIKES.keys().filter(func(id) -> bool: return owns(p, String(id)))

## buys a strike: "" or why not
static func buy(p: Dictionary, id: String) -> String:
	if not STRIKES.has(id):
		return "No such strike."
	if owns(p, id):
		return ""
	var sh: Dictionary = SHOP[id]
	var lvl := int(load("res://scripts/progress/progression.gd").level_for(int(p.get("xp", 0))))
	if lvl < int(sh.level):
		return "%s opens at level %d." % [STRIKES[id].name, int(sh.level)]
	if int(p.get("nex", 0)) < int(sh.price):
		return "%s costs %d Nex." % [STRIKES[id].name, int(sh.price)]
	p.nex = int(p.get("nex", 0)) - int(sh.price)
	if not (p.get("strikes_owned") is Array):
		p.strikes_owned = []
	(p.strikes_owned as Array).append(id)
	var c := carried_in(p)
	if c.size() < SLOTS and not c.has(id):
		c.append(id)
		p.strikes = c
	return ""

static func mark(p: Dictionary, id: String) -> int:
	return clampi(int((p.get("strike_up", {}) as Dictionary).get(id, 0)), 0, UPGRADE_COSTS.size())

## buys the next mark: "" or why not
static func upgrade(p: Dictionary, id: String) -> String:
	if not owns(p, id):
		return "Buy %s first." % STRIKES[id].name
	var m := mark(p, id)
	if m >= UPGRADE_COSTS.size():
		return "%s is at %s." % [STRIKES[id].name, MARKS[m]]
	var cost: int = UPGRADE_COSTS[m]
	if int(p.get("nex", 0)) < cost:
		return "%s costs %d Nex." % [MARKS[m + 1], cost]
	p.nex = int(p.get("nex", 0)) - cost
	if not (p.get("strike_up") is Dictionary):
		p.strike_up = {}
	p.strike_up[id] = m + 1
	return ""

## a strike's numbers at mark m
static func spec_at(id: String, m: int) -> Dictionary:
	var s: Dictionary = (STRIKES[id] as Dictionary).duplicate(true)
	s.cooldown = float(s.cooldown) * pow(0.85, m)
	s.radius = float(s.radius) * pow(1.1, m)
	s.damage = float(s.damage) * pow(1.1, m)
	if s.has("bombs"):
		s.bombs = int(s.bombs) + m
	if id == "warden_sentry":
		s.secs = float(s.secs) + 10.0 * m
	if id == "burning_halo":
		s.secs = float(s.secs) + 2.0 * m
	s.mark = m
	return s

static func carried_in(p: Dictionary) -> Array:
	var c: Array = []
	for id in p.get("strikes", DEFAULT):
		if owns(p, String(id)) and not c.has(String(id)):
			c.append(String(id))
	for id in DEFAULT:
		if c.size() >= SLOTS:
			break
		if owns(p, id) and not c.has(id):
			c.append(id)
	return c.slice(0, SLOTS)

## swaps slot `i` to the next owned strike not carried (the character sheet); "" when there's none to swap in
static func cycle_slot(p: Dictionary, i: int) -> String:
	var c := carried_in(p)
	if i >= c.size():
		return ""
	var ids: Array = STRIKES.keys()
	var at := ids.find(c[i])
	for k in range(1, ids.size() + 1):
		var nid: String = ids[(at + k) % ids.size()]
		if owns(p, nid) and not c.has(nid):
			c[i] = nid
			break
	p.strikes = c
	return c[i]

static func code_text(id: String) -> String:
	var arrows := { "U": "↑", "D": "↓", "L": "←", "R": "→" }
	var s := ""
	for a in STRIKES[id].code:
		s += arrows[a]
	return s

func setup(g: Node3D, profile: Dictionary = {}) -> void:
	gunplay = g
	carried = carried_in(profile)
	for id in STRIKES:
		specs[id] = spec_at(id, mark(profile, id))
		cooldown[id] = 0.0

## an arrow into the code: when the code is one carried strike's and it's ready, the beacon flies (true)
func arrow(a: String) -> bool:
	if not calling:
		return false
	code.append(a)
	var any := false
	for id in carried:
		var c: Array = STRIKES[id].code
		if code.size() <= c.size() and c.slice(0, code.size()) == code:
			any = true
			if code.size() == c.size():
				code.clear()
				return call_strike(id)
	if not any:
		code.clear()
		last_result = "wrong code"
		Sound.sfx("dry", -6.0)
	else:
		Sound.sfx("click", -10.0, 0.02)
	return false

## throws the beacon for `id` along the aim (or at `at`): false while it cools down
func call_strike(id: String, at := Vector3.INF) -> bool:
	if not STRIKES.has(id):
		return false
	if float(cooldown.get(id, 0.0)) > 0.0:
		last_result = "%s ready in %d s" % [STRIKES[id].name, ceili(float(cooldown[id]))]
		Sound.sfx("dry", -6.0)
		return false
	var s: Dictionary = _spec(id)
	var p: Node3D = gunplay.player
	var from: Vector3 = p.position + Vector3(0, 1.5, 0)
	var dir := _aim_dir()
	if at == Vector3.INF:
		at = _landing(from, dir)
	cooldown[id] = float(s.cooldown)
	calling = false
	code.clear()
	last_result = "%s called" % s.name
	var b := { "kind": "beacon", "id": id, "pos": at, "t": float(s.delay), "dir": Vector3(dir.x, 0, dir.z).normalized(), "node": _beacon(at, s.color) }
	live.append(b)
	Sound.sfx("confirm", -4.0)
	return true

func _spec(id: String) -> Dictionary:
	if not specs.has(id):
		specs[id] = spec_at(id, 0)
	return specs[id]

func _aim_dir() -> Vector3:
	var cam: Camera3D = gunplay.get("_aim_cam") if gunplay.get("_aim_cam") else null
	if cam and is_instance_valid(cam):
		return -cam.global_transform.basis.z
	var p: Node3D = gunplay.player
	return -p.global_transform.basis.z if p else Vector3.FORWARD

func _ground(x: float, z: float) -> float:
	var p: Node3D = gunplay.player
	if p and p.get("ground_at") is Callable and (p.ground_at as Callable).is_valid():
		return float(p.ground_at.call(x, z))
	return p.position.y if p else 0.0

## where a beacon thrown along `dir` comes down: the first box or the ground along the aim, up to THROW_REACH
func _landing(from: Vector3, dir: Vector3) -> Vector3:
	var best := THROW_REACH
	var p: Node3D = gunplay.player
	if p and p.get("obstacles") is Array:
		for bx in p.obstacles:
			var hit: Variant = (bx as AABB).intersects_ray(from, dir)
			if hit != null and from.distance_to(hit) < best:
				best = from.distance_to(hit)
	var d := 0.5
	while d < best:
		var q := from + dir * d
		if q.y <= _ground(q.x, q.z):
			best = d
			break
		d += 0.5
	var at := from + dir * maxf(3.0, best)
	at.y = _ground(at.x, at.z)
	return at

# ------------------------------------------------------------------------------------------------ the step
func step(dt: float) -> void:
	for id in cooldown:
		cooldown[id] = maxf(0.0, float(cooldown[id]) - dt)
	_read_keys()
	for e in live.duplicate():
		_step_one(e, dt)
	_pad_text()

func _read_keys() -> void:
	var c: Node = gunplay.controls
	if c == null and gunplay.is_inside_tree():
		c = gunplay.get_tree().get_first_node_in_group("touch_controls")
	if c and bool(c.get("scripted")):
		return
	if c and c.get("mode") != null and String(c.mode) != "foot":
		calling = false
		return
	# the desk: hold T and put the code in with the arrow keys
	var t_down := Input.is_physical_key_pressed(KEY_T)
	if t_down != bool(_keys_was.get("T", false)):
		calling = t_down
		code.clear()
		if pad:
			pad.visible = calling
	_keys_was["T"] = t_down
	if calling:
		for k in [[KEY_UP, U], [KEY_DOWN, D], [KEY_LEFT, L], [KEY_RIGHT, R]]:
			var down := Input.is_physical_key_pressed(k[0])
			if down and not bool(_keys_was.get(k[1], false)):
				arrow(k[1])
			_keys_was[k[1]] = down
	if c and pad == null and c is Control:
		_build_pad(c)

func _step_one(e: Dictionary, dt: float) -> void:
	e.t = float(e.t) - dt
	var s: Dictionary = _spec(e.id)
	match String(e.kind):
		"beacon":
			if is_instance_valid(e.node):
				(e.node as Node3D).rotation.y += dt * 4.0
			if float(e.t) <= 0.0:
				_remove(e)
				_arrive(e, s)
		"laser":
			var tgt = _nearest(e.pos, float(s.reach))
			if tgt:
				var to: Vector3 = _feet(tgt)
				e.pos = (e.pos as Vector3).move_toward(Vector3(to.x, e.pos.y, to.z), 7.0 * dt)
			e.pos.y = _ground(e.pos.x, e.pos.z)
			if is_instance_valid(e.node):
				(e.node as Node3D).global_position = e.pos
			e.tick = float(e.get("tick", 0.0)) - dt
			if float(e.tick) <= 0.0:
				e.tick = 0.25
				_hurt_area(e.pos, float(s.radius), float(s.damage) * 0.25, false)
			if float(e.t) <= 0.0:
				_remove(e)
		"sentry":
			e.cd = float(e.get("cd", 0.0)) - dt
			var tgt = _nearest(e.pos, float(s.reach))
			if tgt and float(e.cd) <= 0.0:
				e.cd = float(s.rate)
				var muzzle: Vector3 = e.pos + Vector3(0, 1.3, 0)
				var aim: Vector3 = tgt.box.get_center()
				if is_instance_valid(e.node):
					(e.node as Node3D).look_at(Vector3(aim.x, e.pos.y, aim.z) + Vector3(0.001, 0, 0), Vector3.UP)
				gunplay.bullet(muzzle, aim, "LMG", e.pos.y)
				gunplay.spark(aim, true)
				gunplay.grenade_hit(tgt, float(s.damage), muzzle)
				e.shots = int(e.get("shots", 0)) + 1
				if int(e.shots) % 3 == 0 and gunplay.player:
					Sound.sfx_at("lmg", muzzle, gunplay.player.position, -9.0)
			if float(e.t) <= 0.0:
				_remove(e)
		"pod":
			var p: Node3D = gunplay.player
			if p and Vector2(p.position.x - e.pos.x, p.position.z - e.pos.z).length() < POD_REACH and absf(p.position.y - e.pos.y) < 2.5:
				resupply()
				last_result = "Supply Pod taken — full"
				_remove(e)
			elif float(e.t) <= 0.0:
				_remove(e)
		"jet":
			if is_instance_valid(e.node):
				(e.node as Node3D).global_position += (e.vel as Vector3) * dt
			for b in (e.bombs as Array).duplicate():
				if float(e.life) - float(e.t) >= float(b.at):
					(e.bombs as Array).erase(b)
					_blast(b.pos, float(s.radius), float(s.damage), s.color)
			if float(e.t) <= 0.0:
				_remove(e)

## the strike comes down on its beacon
func _arrive(e: Dictionary, s: Dictionary) -> void:
	called += 1
	var at: Vector3 = e.pos
	match String(e.id):
		"sky_lance":
			_blast(at, float(s.radius), float(s.damage), s.color, true)
		"raptor_run":
			var across: Vector3 = (e.dir as Vector3).cross(Vector3.UP).normalized()
			if across == Vector3.ZERO:
				across = Vector3.RIGHT
			var n := int(s.bombs)
			var bombs: Array = []
			for i in n:
				var off := (float(i) / float(n - 1) - 0.5) * float(s.spread)
				var bp: Vector3 = at + (e.dir as Vector3) * off
				bp.y = _ground(bp.x, bp.z)
				bombs.append({ "pos": bp, "at": 0.35 + i * 0.12 })
			var jet := _jet_mesh(s.color)
			add_child(jet)
			var start: Vector3 = at - (e.dir as Vector3) * 90.0 + Vector3(0, 40, 0)
			jet.global_position = start
			jet.look_at(at + Vector3(0, 40, 0), Vector3.UP)
			if gunplay.player:
				Sound.sfx_at("jet", at, gunplay.player.position, 0.0)
			live.append({ "kind": "jet", "id": e.id, "pos": at, "t": 2.0, "life": 2.0, "vel": (e.dir as Vector3) * 90.0, "node": jet, "bombs": bombs })
		"burning_halo":
			var beam := _laser_mesh(s.color)
			add_child(beam)
			beam.global_position = at
			live.append({ "kind": "laser", "id": e.id, "pos": at, "t": float(s.secs), "node": beam })
			if gunplay.player:
				Sound.sfx_at("fusion", at, gunplay.player.position, 0.0)
		"supply_pod":
			var pod := _pod_mesh(s.color)
			add_child(pod)
			pod.global_position = at
			_hurt_area(at, float(s.radius), float(s.damage), true)       # don't stand under it
			AbilityFx.burst(self, at, 2.0, s.color)
			if gunplay.player:
				Sound.sfx_at("box_thud", at, gunplay.player.position, 0.0)
			live.append({ "kind": "pod", "id": e.id, "pos": at, "t": 90.0, "node": pod })
		"warden_sentry":
			var st := _sentry_mesh(s.color)
			add_child(st)
			st.global_position = at
			_hurt_area(at, float(s.radius), 80.0, true)
			if gunplay.player:
				Sound.sfx_at("box_thud", at, gunplay.player.position, 0.0)
			live.append({ "kind": "sentry", "id": e.id, "pos": at, "t": float(s.secs), "node": st })

func _blast(at: Vector3, r: float, dmg: float, col: Color, big := false) -> void:
	CombatFx.blast(self, at + Vector3(0, 0.3, 0), r)
	AbilityFx.burst(self, at, r, col)
	CombatFx.flash(self, at + Vector3(0, 1.5, 0), col, 8.0, r * 3.0, 0.4)
	if gunplay.player:
		Sound.sfx_at("explosion_big" if big else "explosion", at, gunplay.player.position, 0.0 if big else -2.0)
	_hurt_area(at, r, dmg, true)
	if gunplay.grenades:
		gunplay.grenades.exploded.emit(at, r, dmg)
	if gunplay.has_method("blast_cover"):
		gunplay.blast_cover(at, r, dmg)

## damage in a ring: foes take it by distance and are thrown; the operator caught in it takes FF_MULT of it
func _hurt_area(at: Vector3, r: float, dmg: float, throw: bool) -> void:
	var g: Node3D = gunplay.grenades
	if g:
		for t in g._near(at, r):
			var d: float = g._flat(t, at)
			var hit := dmg * (1.0 - 0.6 * clampf(d / r, 0.0, 1.0))
			gunplay.grenade_hit(t, hit, at)
			if throw:
				var away: Vector3 = g._feet(t) - at
				away.y = 0.0
				g._move(t, away.normalized() * 3.0 * (1.0 - d / r))
				t.stun = maxf(t.stun, 0.8)
	var p: Node3D = gunplay.player
	if p and gunplay.roster and gunplay.roster.has_method("_hit_operator"):
		var pd := Vector2(p.position.x - at.x, p.position.z - at.z).length()
		if pd < r and absf(p.position.y - at.y) < r:
			gunplay.roster._hit_operator(dmg * FF_MULT * (1.0 - 0.6 * pd / r), at)
			ff_hits += 1

func _nearest(at: Vector3, reach: float):
	var g: Node3D = gunplay.grenades
	if g == null:
		return null
	var best = null
	var bd := reach
	for t in g._near(at, reach):
		var d: float = g._flat(t, at)
		if d < bd:
			bd = d
			best = t
	return best

func _feet(t) -> Vector3:
	return Vector3(t.box.get_center().x, t.box.position.y, t.box.get_center().z)

## fills every carried gun's reserve and magazine, and the grenade pouch
func resupply() -> void:
	for g in gunplay.guns:
		g.reserve = int(g.def().reserve)
		g.mag = g.mag_max()
	var gr: Node3D = gunplay.grenades
	if gr and gr.pouch is Dictionary and gr.pouch.has("charges"):
		gr.pouch.charges = int(gr.def().charges)
	Sound.sfx("pickup", -4.0)

func _remove(e: Dictionary) -> void:
	live.erase(e)
	if e.has("node") and is_instance_valid(e.node):
		(e.node as Node).queue_free()

# ------------------------------------------------------------------------------------------------ looks
func _glow(c: Color, a := 0.85) -> StandardMaterial3D:
	var key := "%s%.2f" % [c.to_html(), a]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, a)
	_mats[key] = m
	return m

func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.6
	m.roughness = 0.45
	return m

## the thrown beacon: a small stake with a light and a thin beam to the sky in the strike's colour
func _beacon(at: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "StrikeBeacon"
	add_child(n)
	n.global_position = at
	var stake := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.08
	cm.height = 0.5
	stake.mesh = cm
	stake.material_override = _metal(Color(0.2, 0.2, 0.22))
	stake.position = Vector3(0, 0.25, 0)
	n.add_child(stake)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.12
	bm.bottom_radius = 0.12
	bm.height = 120.0
	bm.radial_segments = 8
	beam.mesh = bm
	beam.material_override = _glow(col, 0.5)
	beam.position = Vector3(0, 60.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.5
	l.omni_range = 5.0
	l.position = Vector3(0, 0.6, 0)
	n.add_child(l)
	return n

func _jet_mesh(col: Color) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.6, 1.0, 9.0)
	body.mesh = b
	body.material_override = _metal(Color(0.28, 0.3, 0.34))
	n.add_child(body)
	var wing := MeshInstance3D.new()
	var w := BoxMesh.new()
	w.size = Vector3(11.0, 0.18, 3.2)
	wing.mesh = w
	wing.material_override = body.material_override
	wing.position = Vector3(0, 0, 0.8)
	n.add_child(wing)
	var burn := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	burn.mesh = sm
	burn.material_override = _glow(col, 0.9)
	burn.position = Vector3(0, 0, 4.8)
	n.add_child(burn)
	return n

func _laser_mesh(col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "StrikeLaser"
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.0
	bm.bottom_radius = 1.6
	bm.height = 200.0
	bm.radial_segments = 12
	beam.mesh = bm
	beam.material_override = _glow(col, 0.75)
	beam.position = Vector3(0, 100.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.5
	cm.height = 200.0
	core.mesh = cm
	core.material_override = _glow(Color(1, 0.95, 0.85), 0.95)
	core.position = Vector3(0, 100.0, 0)
	n.add_child(core)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 6.0
	l.omni_range = 12.0
	l.position = Vector3(0, 1.0, 0)
	n.add_child(l)
	return n

func _pod_mesh(col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "SupplyPod"
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.6
	cm.height = 1.8
	cm.radial_segments = 10
	body.mesh = cm
	body.material_override = _metal(Color(0.3, 0.32, 0.36))
	body.position = Vector3(0, 0.9, 0)
	n.add_child(body)
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.62
	bm.bottom_radius = 0.62
	bm.height = 0.14
	band.mesh = bm
	band.material_override = _glow(col, 0.9)
	band.position = Vector3(0, 1.2, 0)
	n.add_child(band)
	return n

func _sentry_mesh(col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "WardenSentry"
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.7
	cm.height = 1.0
	base.mesh = cm
	base.material_override = _metal(Color(0.26, 0.28, 0.3))
	base.position = Vector3(0, 0.5, 0)
	n.add_child(base)
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.5, 0.4, 0.7)
	head.mesh = hb
	head.material_override = base.material_override
	head.position = Vector3(0, 1.2, 0)
	n.add_child(head)
	var barrel := MeshInstance3D.new()
	var bb := CylinderMesh.new()
	bb.top_radius = 0.06
	bb.bottom_radius = 0.06
	bb.height = 1.0
	barrel.mesh = bb
	barrel.material_override = _metal(Color(0.12, 0.12, 0.13))
	barrel.rotation = Vector3(PI / 2, 0, 0)
	barrel.position = Vector3(0, 1.25, -0.75)
	n.add_child(barrel)
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.07
	em.height = 0.14
	eye.mesh = em
	eye.material_override = _glow(col, 1.0)
	eye.position = Vector3(0, 1.32, -0.36)
	n.add_child(eye)
	return n

# ------------------------------------------------------------------------------------------------ the phone's pad
func _build_pad(c: Node) -> void:
	pad = Control.new()
	pad.name = "StrikePad"
	pad.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	pad.position = Vector2(24, -150)
	pad.visible = false
	(c as Node).add_child(pad)
	_pad_list = Label.new()
	_pad_list.position = Vector2(0, 0)
	_pad_list.add_theme_font_size_override("font_size", 14)
	_pad_list.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_pad_list.add_theme_constant_override("outline_size", 4)
	pad.add_child(_pad_list)
	if not bool(c.get("touch_ui")):
		return              # the desk: T opens the list, the arrow keys put the code in
	var call := Button.new()
	call.name = "StrikeCall"
	call.text = "CALL"
	call.focus_mode = Control.FOCUS_NONE
	call.custom_minimum_size = Vector2(96, 56)
	call.add_theme_font_size_override("font_size", 16)
	call.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	call.position = Vector2(-372, -300)
	call.modulate = Color(1, 1, 1, 0.85)
	call.pressed.connect(func() -> void:
		calling = not calling
		code.clear()
		pad.visible = calling)
	(c as Node).add_child(call)
	var arrows := { U: ["▲", Vector2(70, 150)], L: ["◀", Vector2(0, 214)], R: ["▶", Vector2(140, 214)], D: ["▼", Vector2(70, 278)] }
	for a in arrows:
		var b := Button.new()
		b.name = "StrikeArrow_" + a
		b.text = arrows[a][0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(66, 60)
		b.position = arrows[a][1]
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func() -> void: arrow(a))
		pad.add_child(b)

func _pad_text() -> void:
	if pad == null or not pad.visible:
		return
	if not calling:
		pad.visible = false
		return
	var lines := PackedStringArray()
	var done := code.size()
	for id in carried:
		var cd := float(cooldown.get(id, 0.0))
		lines.append("%s   %s%s" % [STRIKES[id].name.to_upper(), code_text(id), ("   %ds" % ceili(cd)) if cd > 0.0 else ""])
	lines.append("CODE  " + "".join(code.map(func(x): return { "U": "↑", "D": "↓", "L": "←", "R": "→" }[x])) if done > 0 else "PUT IN A CODE")
	_pad_list.text = "\n".join(lines)

## for the HUD / the desk: the carried strikes with their codes and cooldowns
func hud() -> Array:
	var out: Array = []
	for id in carried:
		out.append({ "id": id, "name": STRIKES[id].name, "code": code_text(id), "cooldown": float(cooldown.get(id, 0.0)) })
	return out
