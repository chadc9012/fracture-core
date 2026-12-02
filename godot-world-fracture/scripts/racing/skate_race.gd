extends Node
## Skate races on the avenue (owner, Nov 29: racing "Jetset radio style" — picked "skate / inline racing"). On foot, on
## inline skates bought at the black market (gear_store.gd CONTRABAND "skates", "skates-pro"):
##   the meet — a ring on the east sidewalk by the spawn (the street's door spot "skate"); ENTER starts it
##   the course — gates down the east sidewalk, across the avenue at the far end and back up the west one (~1.3 km)
##   grind rails — kerb-side rails between the gates: jump near one and you lock on and ride it fast, sparks under you;
##     JUMP again (or the rail's end) pops you off
##   tags — spray spots by the route: skate through one and a crew piece appears on the wall (vfx/graffiti.gd), 2 s off
##     your time
##   the pirate station (audio/radio.gd PIRATE, DJ Volta) plays while you skate, and its line shows under the clock
##   the clock against par: gold / silver / bronze, Nex and XP through Progression ("skate"), best time per city in
##     user://skate.json
## The street look (vfx/cel_post.gd) is on while you skate. No AI skaters: a time trial (the races' own rule, Nov 18).
## Pure rules (`medal`, `prize`, `course`) are static so tests/racing/skate_race_test.gd runs them headless.

signal finished(line: String)

const BoardHud := preload("res://scripts/player/board_hud.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Graffiti := preload("res://scripts/vfx/graffiti.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const JSR := preload("res://scripts/ui/jsr_style.gd")
const Radio := preload("res://scripts/audio/radio.gd")

const SAVE := "user://skate.json"
const MEET := Vector3(11.6, 0.18, 22.0)      # the east sidewalk, just down from the spawn
const SIDE_X := 11.6                          # the sidewalks' running line
const RAIL_X := 9.3                           # the rails stand by the kerb, on the sidewalk side
const RAIL_Y := 0.62
const LEG := 620.0                            # how far down the avenue the course runs before it turns back
const GATES := 6                              # per leg
const GATE_R := 4.2
const TAG_R := 2.6
const TAG_BONUS := 2.0
const SPEED := 1.9                            # the operator's speeds ×, on street skates
const SPEED_PRO := 2.2
const GRIND_BOOST := 1.18                     # a grind carries you faster than skating
const GRIND_BOOST_PRO := 1.3
const GRIND_SNAP := 1.3                       # how near a rail you must be to lock on
## par times for the course, gold / silver / bronze (seconds, before tag bonuses)
const PAR := [100.0, 118.0, 140.0]
const PRIZE := [2400, 1400, 700]              # Nex by medal; finishing without one pays 200
const XP := [260, 180, 120]

var slice: Node                                # the street slice
var state := ""                                # "" | "countdown" | "racing"
var gates: Array = []                          # [{pos, node}]
var rails: Array = []                          # [{a: Vector3, b: Vector3, node}]
var tags: Array = []                           # [{pos, wall: Vector3, normal, done, node}]
var gate_i := 0
var time := 0.0
var bonus := 0.0
var count := 0.0
var grinding := -1                             # rail index or -1
var grind_t := 0.0
var _dir := 1.0                                # which way along the rail
var _speed := 0.0
var _pro := false
var _root: Node3D
var _meet: Node3D
var _hud: CanvasLayer
var _clock: Label
var _info: Label
var _radio: Label
var _radio_was := ""
var _banner: PanelContainer
var _skates: Array = []
var _sparks: GPUParticles3D
var best := {}
var free_pass := false                         # the shot hook's: skates without buying them

# --------------------------------------------------------------------------------------------- pure rules
## the course's gate points: down the east sidewalk from the meet, across, back up the west one, finishing level with it
static func course(z0: float) -> Array:
	var pts: Array = []
	for i in GATES:
		pts.append(Vector3(SIDE_X, 0.18, z0 - LEG * float(i + 1) / float(GATES)))
	for i in GATES:
		pts.append(Vector3(-SIDE_X, 0.18, z0 - LEG + LEG * float(i + 1) / float(GATES)))
	return pts

## rails between the gates on each leg: [a, b] at the kerb, rail height
static func rail_spans(z0: float) -> Array:
	var out: Array = []
	for leg in 2:
		var x := RAIL_X * (1.0 if leg == 0 else -1.0)
		for i in GATES - 1:
			var za := z0 - LEG * (float(i) + 1.25) / float(GATES)
			var zb := z0 - LEG * (float(i) + 1.85) / float(GATES)
			out.append([Vector3(x, RAIL_Y, za), Vector3(x, RAIL_Y, zb)])
	return out

## 0 gold, 1 silver, 2 bronze, -1 none
static func medal(t: float) -> int:
	for i in PAR.size():
		if t <= PAR[i]:
			return i
	return -1

static func prize(m: int) -> int:
	return PRIZE[m] if m >= 0 else 200

static func medal_name(m: int) -> String:
	return ["GOLD", "SILVER", "BRONZE"][m] if m >= 0 else "NO MEDAL"

## who can race: street skates or better from the black market
static func can_skate(gear: Dictionary) -> bool:
	return Gear.has_contraband(gear, "skates")

# --------------------------------------------------------------------------------------------- setup
func setup(s: Node) -> void:
	slice = s
	_root = Node3D.new()
	slice.world.add_child(_root)
	_meet_marker()
	best = _load()

func busy() -> bool:
	return state != ""

func _load() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d.get("best", {}) if d is Dictionary else {}

func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({ "best": best }))

func _glow(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## the meet: a yellow ring on the sidewalk with a sprayed board and a light column you see from down the street
func _meet_marker() -> void:
	_meet = Node3D.new()
	_meet.position = MEET
	_root.add_child(_meet)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.9
	tm.outer_radius = 2.3
	tm.rings = 40
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale = Vector3(1, 0.08, 1)
	ring.material_override = _glow(JSR.YELLOW)
	_meet.add_child(ring)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.45
	cm.height = 18.0
	cm.radial_segments = 12
	beam.mesh = cm
	beam.position.y = 9.0
	# a soft column at night; by day an additive one reads as a solid yellow slab across the sidewalk
	beam.material_override = _glow(JSR.YELLOW, 0.07 if slice.get("night") else 0.05)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meet.add_child(beam)
	var l := Label3D.new()
	l.text = "SKATE RACE\nGRIND · TAG · RACE THE CLOCK"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 3.4
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = 0.0045
	l.modulate = JSR.YELLOW.lightened(0.3)
	l.outline_modulate = JSR.INK
	l.visibility_range_end = 40.0
	l.visibility_range_begin = 6.0      # standing in the ring it would fill the screen; the ENTER prompt says it there
	_meet.add_child(l)
	# the crews' wall behind it, on the facade
	Graffiti.piece(_root, "grind-kings", Vector3(14.82, 2.2, MEET.z), Vector3.LEFT, 9.0, -0.03)

## the street's door spot for the meet (street_slice _door_spots)
func door_spot() -> Dictionary:
	return { "id": "skate", "label": "SKATE RACE", "pos": MEET }

# --------------------------------------------------------------------------------------------- the race
## ENTER at the meet: starts the countdown, or says what you need
func begin() -> String:
	var gear := Gear.load_save()
	if not can_skate(gear) and not free_pass:
		return "You need skates · Rusty Trigger (the black market) sells them"
	if slice.get("driving_car"):
		return "On foot for the skate race"
	_pro = Gear.has_contraband(gear, "skates-pro")
	_build_course(MEET.z)
	gate_i = 0
	time = 0.0
	bonus = 0.0
	count = 3.0
	grinding = -1
	state = "countdown"
	var op: Node3D = slice.operator
	op.position = MEET
	op.heading = PI          # down the avenue (-z)
	op.cam_yaw = 0.0
	op.velocity = Vector3.ZERO
	op.speed_mult = SPEED_PRO if _pro else SPEED
	_wear_skates(true)
	_ui()
	_meet.visible = false
	_radio_was = Sound.radio_station()
	Sound.radio_on(Radio.PIRATE)
	Sound.sfx("confirm", -4.0)
	return ""

func _build_course(z0: float) -> void:
	for c in _root.get_children():
		if c != _meet and c.get_meta("course", false):
			c.queue_free()
	gates.clear()
	rails.clear()
	tags.clear()
	var pts := course(z0)
	for i in pts.size():
		var p: Vector3 = pts[i]
		var g := Node3D.new()
		g.set_meta("course", true)
		g.position = p
		_root.add_child(g)
		var arch := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = GATE_R - 0.25
		tm.outer_radius = GATE_R
		tm.rings = 36
		tm.ring_segments = 6
		arch.mesh = tm
		arch.rotation.x = PI * 0.5
		arch.position.y = 1.6
		arch.scale = Vector3(1, 1, 0.5)
		var c: Color = JSR.PALETTE[i % JSR.PALETTE.size()]
		arch.material_override = _glow(c, 0.75)
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(arch)
		gates.append({ "pos": p, "node": g })
	# the rails: a steel pipe on short posts, painted in stripes so they read as grindable
	var pipe := StandardMaterial3D.new()
	pipe.albedo_color = Color(0.9, 0.92, 1.0)
	pipe.metallic = 0.6
	pipe.roughness = 0.25
	pipe.emission_enabled = true          # lit enough to read as the line to ride at night
	pipe.emission = Color(0.55, 0.6, 0.75)
	pipe.emission_energy_multiplier = 0.6
	var post_m := StandardMaterial3D.new()
	post_m.albedo_color = JSR.YELLOW.darkened(0.1)
	for sp in rail_spans(z0):
		var a: Vector3 = sp[0]
		var b: Vector3 = sp[1]
		var r := Node3D.new()
		r.set_meta("course", true)
		_root.add_child(r)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.075
		cm.bottom_radius = 0.075
		cm.height = a.distance_to(b)
		cm.radial_segments = 10
		mi.mesh = cm
		mi.material_override = pipe
		mi.position = (a + b) * 0.5
		mi.rotation.x = PI * 0.5
		r.add_child(mi)
		var n := int(a.distance_to(b) / 6.0) + 1
		for k in n + 1:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.06
			pm.bottom_radius = 0.075
			pm.height = RAIL_Y
			pm.radial_segments = 8
			post.mesh = pm
			post.material_override = post_m
			post.position = a.lerp(b, float(k) / float(n)) - Vector3(0, RAIL_Y * 0.5, 0)
			r.add_child(post)
		rails.append({ "a": a, "b": b, "node": r })
	# the tags: a spray can sign by each leg's second and fifth gate, the piece goes up on the facade behind
	for i in [1, 4, 7, 10]:
		var gp: Vector3 = pts[i]
		var tp := gp + Vector3(0, 0, 40.0 * (1.0 if i < GATES else -1.0))
		var sx := signf(gp.x)
		var t := Node3D.new()
		t.set_meta("course", true)
		t.position = tp
		_root.add_child(t)
		var l := Label3D.new()
		l.text = "TAG"
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 1.6
		l.font_size = 72
		l.outline_size = 18
		l.pixel_size = 0.007
		l.modulate = JSR.PINK.lightened(0.3)
		l.outline_modulate = JSR.INK
		t.add_child(l)
		var disc := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = TAG_R
		cy.bottom_radius = TAG_R
		cy.height = 0.02
		cy.radial_segments = 24
		disc.mesh = cy
		disc.material_override = _glow(JSR.PINK, 0.35)
		disc.position.y = 0.04
		t.add_child(disc)
		tags.append({ "pos": tp, "wall": Vector3(sx * 14.82, 2.3, tp.z), "normal": Vector3(-sx, 0, 0), "done": false, "node": t, "key": "skate%d" % i })

## inline skates on the feet: a boot shell, the frame and four wheels, in the street colours
func _wear_skates(on: bool) -> void:
	for n in _skates:
		if is_instance_valid(n):
			n.queue_free()
	_skates.clear()
	var op = slice.operator
	if not op or not op.rig:
		return
	op.stance_override = ""
	if not on or not op.rig.get("skeleton"):
		return
	var sk: Skeleton3D = op.rig.skeleton
	var boot := StandardMaterial3D.new()
	boot.albedo_color = JSR.PINK if not _pro else JSR.CYAN
	boot.roughness = 0.45
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.12, 0.12, 0.14)
	frame.metallic = 0.6
	frame.roughness = 0.35
	var wheel := StandardMaterial3D.new()
	wheel.albedo_color = JSR.YELLOW if not _pro else JSR.LIME
	wheel.roughness = 0.5
	for b in sk.get_bone_count():
		var nm := sk.get_bone_name(b)
		if not (nm.ends_with("LeftFoot") or nm.ends_with("RightFoot")):
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = nm
		sk.add_child(att)
		var inv := 1.0 / maxf(sk.global_transform.basis.get_scale().x, 1e-4)
		var s := Node3D.new()
		s.top_level = false
		s.scale = Vector3.ONE * inv
		att.add_child(s)
		# the skate below the foot, along the foot's forward: built in metres, the bone scale undone
		var shell := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.07, 0.26)
		shell.mesh = bm
		shell.material_override = boot
		shell.position = Vector3(0, -0.06, 0.05)
		s.add_child(shell)
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.03, 0.04, 0.28)
		rail.mesh = rm
		rail.material_override = frame
		rail.position = Vector3(0, -0.11, 0.05)
		s.add_child(rail)
		for k in 4:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.034
			wm.bottom_radius = 0.034
			wm.height = 0.024
			wm.radial_segments = 14
			w.mesh = wm
			w.material_override = wheel
			w.rotation.z = PI * 0.5
			w.position = Vector3(0, -0.135, -0.055 + k * 0.07)
			s.add_child(w)
		_skates.append(att)
	op.stance_override = "skate"

func _ui() -> void:
	if _hud:
		_hud.queue_free()
	_hud = CanvasLayer.new()
	_hud.layer = 40
	slice.add_child(_hud)
	var box := VBoxContainer.new()
	box.position = Vector2(16, BoardHud.view_line_y(get_viewport().get_visible_rect().size.x))      # the HUD rule: a view's own line goes at y >= 118
	box.add_theme_constant_override("separation", 8)
	_hud.add_child(box)
	var head := JSR.sticker("SKATE RACE", JSR.YELLOW, 22, JSR.INK)
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(head)
	_clock = Label.new()
	JSR.title(_clock, 38, Color.WHITE)
	box.add_child(_clock)
	_info = Label.new()
	JSR.title(_info, 18, JSR.LIME)
	box.add_child(_info)
	_radio = Label.new()
	JSR.title(_radio, 15, JSR.CYAN)
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.custom_minimum_size = Vector2(440, 0)
	box.add_child(_radio)
	_banner = JSR.sticker("3", JSR.PINK, 64)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.position = Vector2(-60, -120)
	_hud.add_child(_banner)
	_refresh_hud()

static func fmt(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

func _refresh_hud() -> void:
	if not _clock:
		return
	_clock.text = fmt(maxf(0.0, time - bonus))
	var tagged := tags.filter(func(t): return t.done).size()
	_radio.text = "♪ " + Sound.radio_line()
	_info.text = "GATE %d / %d   ·   TAGS %d / %d%s" % [mini(gate_i + 1, gates.size()), gates.size(), tagged, tags.size(), "   ·   GRIND!" if grinding >= 0 else ""]

func _show_banner(t: String, c: Color, secs := 1.0) -> void:
	if not _banner:
		return
	var l: Label = _banner.get_child(0)
	l.text = t
	_banner.add_theme_stylebox_override("panel", JSR.box(c))
	_banner.visible = true
	_banner.set_meta("left", secs)

# --------------------------------------------------------------------------------------------- the step
## after the operator has stepped: the clock, the gates, the grinds, the tags. `jumped` is this frame's JUMP press.
func step(dt: float, jumped: bool) -> void:
	if state == "":
		return
	var op: Node3D = slice.operator
	if _banner and _banner.visible and _banner.has_meta("left"):
		var left := float(_banner.get_meta("left")) - dt
		_banner.set_meta("left", left)
		if left <= 0.0 and state == "racing":
			_banner.visible = false
	if state == "countdown":
		op.position = Vector3(MEET.x, op.position.y, MEET.z)
		op.velocity = Vector3.ZERO
		var before := int(ceil(count))
		count -= dt
		if int(ceil(count)) != before and count > 0.0:
			_show_banner(str(int(ceil(count))), JSR.PINK, 1.0)
			Sound.sfx("click", -6.0)
		if count <= 0.0:
			state = "racing"
			_show_banner("GO!", JSR.LIME, 0.8)
			Sound.sfx("confirm", -2.0)
		return
	time += dt
	# the grind: locked to the rail, carried along it; JUMP or the end pops you off
	if grinding >= 0:
		var r: Dictionary = rails[grinding]
		var a: Vector3 = r.a
		var b: Vector3 = r.b
		var dirv := (b - a).normalized() * _dir
		var along := (op.position - a).dot((b - a).normalized())
		var L := a.distance_to(b)
		op.position += dirv * _speed * dt
		var t := clampf((op.position - a).dot((b - a).normalized()) / L, 0.0, 1.0)
		op.position = a.lerp(b, t) + Vector3(0, 0.08, 0)
		op.velocity = dirv * _speed
		op.y_vel = 0.0
		op.heading = atan2(dirv.x, dirv.z)
		grind_t += dt
		if _sparks:
			_sparks.global_position = op.position
		var at_end := (along >= L - 0.3 and _dir > 0.0) or (along <= 0.3 and _dir < 0.0)
		if jumped or at_end:
			grinding = -1
			op.y_vel = 4.6
			op.grounded = false
			op.stance_override = "skate"
			if _sparks:
				_sparks.emitting = false
	elif not op.grounded:
		# in the air near a rail: lock on (the way you're going decides the direction)
		for i in rails.size():
			var r: Dictionary = rails[i]
			var a: Vector3 = r.a
			var b: Vector3 = r.b
			var ab := b - a
			var t := clampf((op.position - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var p := a + ab * t
			if Vector2(op.position.x - p.x, op.position.z - p.z).length() < GRIND_SNAP and op.position.y > RAIL_Y - 0.4 and t > 0.02 and t < 0.98:
				grinding = i
				_dir = 1.0 if op.velocity.dot(ab) >= 0.0 else -1.0
				_speed = maxf(Vector2(op.velocity.x, op.velocity.z).length(), 9.0) * (GRIND_BOOST_PRO if _pro else GRIND_BOOST)
				grind_t = 0.0
				op.stance_override = "grind"
				_sparks_on(op.position)
				Sound.sfx("click", -8.0)
				break
	# the gates in order
	if gate_i < gates.size():
		var g: Vector3 = gates[gate_i].pos
		if Vector2(op.position.x - g.x, op.position.z - g.z).length() < GATE_R + 1.0:
			(gates[gate_i].node as Node3D).visible = false
			gate_i += 1
			Sound.sfx("click", -4.0)
			if gate_i >= gates.size():
				_finish()
				return
	# the tags
	for tg in tags:
		if not tg.done and Vector2(op.position.x - tg.pos.x, op.position.z - tg.pos.z).length() < TAG_R:
			tg.done = true
			bonus += TAG_BONUS
			(tg.node as Node3D).visible = false
			var piece := Graffiti.piece(_root, Graffiti.pick(String(tg.key)), tg.wall, tg.normal, 7.0, 0.04)
			piece.set_meta("course", true)
			_show_banner("TAGGED!  -%ds" % int(TAG_BONUS), JSR.PURPLE, 0.9)
			Sound.sfx("confirm", -6.0)
	_refresh_hud()

func _sparks_on(p: Vector3) -> void:
	if not _sparks:
		_sparks = GPUParticles3D.new()
		_sparks.amount = 40
		_sparks.lifetime = 0.35
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 70.0
		pm.initial_velocity_min = 2.0
		pm.initial_velocity_max = 5.0
		pm.gravity = Vector3(0, -12, 0)
		pm.scale_min = 0.03
		pm.scale_max = 0.06
		_sparks.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.08, 0.08)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.85, 0.3)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		_sparks.draw_pass_1 = q
		_root.add_child(_sparks)
	_sparks.global_position = p
	_sparks.emitting = true

func _finish() -> void:
	var t := maxf(0.0, time - bonus)
	var m := medal(t)
	var key := String(slice.get("style"))
	var was := float(best.get(key, 0.0))
	var new_best := was <= 0.0 or t < was
	if new_best:
		best[key] = t
		_save()
	var pr := Gear.profile_load()
	var got := Progression.grant(pr, "skate", prize(m), XP[m] if m >= 0 else 60, "Skate race")
	Gear.profile_save(pr)
	if slice.get("wallet") is Dictionary and not (slice.wallet as Dictionary).is_empty():
		slice.wallet = pr
	var line := "%s · %s%s\n+%d Nex" % [medal_name(m), fmt(t), "  · NEW BEST" if new_best else "", prize(m)]
	_show_banner(medal_name(m), [JSR.YELLOW, Color(0.8, 0.85, 0.9), JSR.ORANGE][m] if m >= 0 else JSR.PURPLE, 3.0)
	finished.emit(line)
	for l in got.get("lines", []):
		finished.emit(String(l))
	stop()

## leaves the race (finished, or the player walks off / opens a menu)
func stop() -> void:
	state = ""
	grinding = -1
	if _sparks:
		_sparks.emitting = false
	var op = slice.operator
	if op:
		op.speed_mult = 1.0
	_wear_skates(false)
	if not slice.get("driving_car"):
		if _radio_was == "":
			Sound.radio_off()
		elif _radio_was != Radio.PIRATE:
			Sound.radio_on(_radio_was)
	if _hud:
		var h := _hud
		_hud = null
		get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(h): h.queue_free())
	for c in _root.get_children():
		if c != _meet and c.get_meta("course", false):
			c.queue_free()
	gates.clear()
	rails.clear()
	tags.clear()
	_meet.visible = true
