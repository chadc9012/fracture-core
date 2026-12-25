extends Node
## Water racing, played (owner, Dec 5 list "water … racing"; the Open list's "speedboats round buoys on the coasts"):
## boat_race_game.gd's race on the sea off Sunset Beach (sports_district.gd builds the beach and the water; this puts
## the course on it) — the fleet's Meshy speedboat (models/fleet/craft/corsair-speedboat.glb, never built here) for you
## and five rivals, each with its racing number and colour flying over the cockpit; orange buoys in pairs, the next gate
## ringed in light; a start / finish line between two chequered pylons with its banner; every boat's wake laid on the
## water behind it and spray off its stern, the hull planing up and banking into turns; a chase camera; and the HUD —
## place, lap, speed, the boost bar, the calls, the results. Keyboard: W or Up throttle, S or Down back off, A/D or
## Left/Right steer, Space or Shift boost; on a phone the stick on the left steers and GAS / BOOST sit on the right.
## sports_district.gd starts one with start() and gets `closed` back.

signal closed

const Race := preload("res://scripts/sports/boat_race_game.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const BOAT_GLB := "res://models/fleet/craft/corsair-speedboat.glb"
const BOAT_LEN := 9.0
## the course's centre from the beach's origin: out past the swimmers, over deep water
const OUT := Vector3(0, -1.6, 220)
const COLORS := [Color(0.1, 0.85, 1.0), Color(1.0, 0.45, 0.1), Color(0.95, 0.85, 0.15), Color(0.9, 0.2, 0.35), Color(0.3, 0.95, 0.45), Color(0.7, 0.4, 1.0)]

var game: Race
var world: Node3D
var cam: Camera3D
var origin := Vector3.ZERO      # the course's centre on the water
var boats: Array = []           # [Node3D root, Node3D hull, CPUParticles3D spray, Label3D tag]
var buoy_nodes: Array = []      # per gate: [MeshInstance3D, MeshInstance3D]
var halos: Array = []           # the next gate's two light rings
var wake: MeshInstance3D
var _trails: Array = []         # per boat: [[Vector3 point, float age]...]
var _trail_t := 0.0
var _extras: Array = []         # everything else this put in the world
var engine: AudioStreamPlayer
var hud: Control
var _pos_lbl: Label
var _speed_lbl: Label
var _call: Label
var _call_t := 0.0
var _boost_fill: ColorRect
var _results: VBoxContainer
var _results_lbl: Label
var _stick_knob: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var held := { "gas": false, "boost": false }
## tests drive it: `scripted` with `input` in place of the keys / stick
var scripted := false
var input := {}
var _cam_pos := Vector3.ZERO
var _t := 0.0

func start(w: Node3D, camera: Camera3D, beach: Vector3, parent_ui: Control, seed := 0) -> void:
	world = w
	cam = camera
	origin = beach + OUT
	game = Race.new(seed)
	_course()
	for k in game.boats.size():
		boats.append(_boat(k))
		_trails.append([])
	wake = MeshInstance3D.new()
	wake.mesh = ImmediateMesh.new()
	wake.material_override = _foam_material()
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wake)
	engine = AudioStreamPlayer.new()
	var es: AudioStream = load("res://audio/sfx/engine_super.wav") if ResourceLoader.exists("res://audio/sfx/engine_super.wav") else null
	if es is AudioStreamWAV:
		(es as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(es as AudioStreamWAV).loop_end = (es as AudioStreamWAV).data.size() / 2
	engine.stream = es
	engine.volume_db = -14.0
	add_child(engine)
	if es and not scripted:
		engine.play()
	_build_hud(parent_ui)
	_cam_pos = _world(game.boats[0].pos) + Vector3(0, 5, 0) - _fwd(0) * 13.0
	_sync(0.0)
	Sound.sfx("horn", -8.0, 0.0)

func stop() -> void:
	for b: Array in boats:
		if is_instance_valid(b[0]):
			(b[0] as Node3D).queue_free()
	for pair: Array in buoy_nodes:
		for n in pair:
			if is_instance_valid(n):
				n.queue_free()
	for n: Node in _extras + halos + [wake, hud, engine]:
		if is_instance_valid(n):
			n.queue_free()
	boats.clear()
	buoy_nodes.clear()
	game = null
	set_process(false)

## course space (x along the beach, y out to sea) to the world on the water
func _world(p: Vector2, y := 0.0) -> Vector3:
	return origin + Vector3(p.x, y, p.y)

func _fwd(k: int) -> Vector3:
	var d := Vector2.from_angle(float(game.boats[k].track))
	return Vector3(d.x, 0, d.y)

# --------------------------------------------------------------------------------------------- the course
static func _mat(col: Color, rough := 0.5, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	return m

func _add(n: Node3D) -> Node3D:
	world.add_child(n)
	_extras.append(n)
	return n

func _course() -> void:
	var orange := _mat(Color(1.0, 0.42, 0.05), 0.45)
	var white := _mat(Color(0.95, 0.95, 0.92), 0.5)
	for gi in Race.GATES:
		var pair: Array = []
		for q: Vector2 in game.buoys(gi):
			# a race buoy: an orange ball riding half out of the water with a white band round its waist
			var bnode := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = Race.BUOY_R
			sm.height = Race.BUOY_R * 2.2
			bnode.mesh = sm
			bnode.material_override = orange
			bnode.position = _world(q, 0.35)
			world.add_child(bnode)
			var band := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = Race.BUOY_R * 0.92
			tm.outer_radius = Race.BUOY_R * 1.06
			band.mesh = tm
			band.material_override = white
			bnode.add_child(band)
			pair.append(bnode)
		buoy_nodes.append(pair)
	# the next gate's rings of light (moved gate to gate)
	for i in 2:
		var h := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.6
		tm.outer_radius = 1.85
		h.mesh = tm
		h.material_override = _mat(Color(0.2, 1.0, 1.0), 0.3, 3.0)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(h)
		halos.append(h)
	# the start / finish: two chequered pylons on floats at gate 0's buoys, the banner across between them
	var g0: Dictionary = game.gates[0]
	var bb: Array = game.buoys(0)
	var check := _checker()
	for q: Vector2 in bb:
		var pylon := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.35
		cm.bottom_radius = 0.5
		cm.height = 7.0
		pylon.mesh = cm
		pylon.material_override = check
		pylon.position = _world(q + (g0.dir as Vector2) * 0.0, 3.5) + Vector3(0, 0, 0)
		_add(pylon)
	var mid: Vector2 = g0.at
	var across: Vector2 = g0.n
	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(Race.GATE_W, 1.3, 0.12)
	banner.mesh = bm
	banner.material_override = _mat(Color(0.05, 0.07, 0.12), 0.6)
	banner.position = _world(mid, 6.4)
	banner.rotation.y = -atan2(across.y, across.x)
	_add(banner)
	for side in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "SUNSET SPRINT  ·  START / FINISH"
		lbl.font_size = 64
		lbl.pixel_size = 0.012
		lbl.modulate = Color(1.0, 0.85, 0.2)
		lbl.outline_size = 8
		lbl.position = Vector3(0, 0, 0.07 * side)
		lbl.rotation.y = 0.0 if side > 0 else PI
		banner.add_child(lbl)
	# a committee boat's flag line of pennants along the start: small coloured flags on the banner's top edge
	for i in 9:
		var f := MeshInstance3D.new()
		var fm := PrismMesh.new()
		fm.size = Vector3(0.6, 0.7, 0.02)
		f.mesh = fm
		f.material_override = _mat(COLORS[i % COLORS.size()], 0.6)
		f.position = Vector3(-Race.GATE_W * 0.5 + 1.0 + i * (Race.GATE_W - 2.0) / 8.0, -0.35 - 0.7, 0)
		f.rotation.z = PI
		banner.add_child(f)

static func _checker() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.z, lp.x) / 6.2831853 + 0.5;
	float c = mod(floor(a * 8.0) + floor((lp.y + 10.0) * 1.6), 2.0);
	ALBEDO = mix(vec3(0.05), vec3(0.95), c);
	ROUGHNESS = 0.45;
}"""
	m.shader = sh
	return m

## the wake's foam: churned white broken up into streaks and clots (world-space noise, stretched along x and z), its
## edges frayed, thinning out as it ages (the vertex colour's alpha) — not a sheet of glass
static func _foam_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = COLOR.a;            // fresh (1) → old (0)
	float x = UV.x - 0.5;         // across the wake, -0.5 .. 0.5
	// the churned trail right behind the stern, narrowing and dying first; the two arms of the V at the wake's edges,
	// living longest
	float trail = exp(-pow(x * 5.0, 2.0)) * smoothstep(0.35, 1.0, a);
	float arms = exp(-pow((abs(x) - 0.36) * 14.0, 2.0)) * smoothstep(0.0, 0.5, a) * smoothstep(0.5, 0.43, abs(x));
	// (and nothing at the ribbon's very edge, so it never ends in a hard line)
	trail *= smoothstep(0.5, 0.3, abs(x));
	float f = n(wp.xz * 1.1) * 0.55 + n(wp.xz * 3.1 + 7.0) * 0.3 + n(wp.xz * 8.0 + 3.0) * 0.15;
	float foam = trail * smoothstep(0.25, 0.6, f) + arms * smoothstep(0.35, 0.7, f);
	// (added light, not mixed: a see-through sheet over the see-through sea hid the sea's own sparkle in a hard-edged
	// dark patch; foam only ever brightens)
	ALBEDO = vec3(0.55, 0.6, 0.62) * clamp(foam, 0.0, 1.0);
	ALPHA = 1.0;
}"""
	m.shader = sh
	# (drawn after the sea, which is itself see-through: sorted with it, the old wake left a dark patch on the water)
	m.render_priority = 10
	return m

# --------------------------------------------------------------------------------------------- the boats
func _boat(k: int) -> Array:
	var root := Node3D.new()
	root.name = "RaceBoat%d" % k
	world.add_child(root)
	var hull := Node3D.new()
	root.add_child(hull)
	if ResourceLoader.exists(BOAT_GLB):
		var m := (load(BOAT_GLB) as PackedScene).instantiate() as Node3D
		# the model is 12 m long with its bow to +z: scaled to BOAT_LEN and turned to run along +x, its waterline at
		# about a third of its height (a fifth left it riding on top of the water)
		var s := BOAT_LEN / 12.0
		m.scale = Vector3.ONE * s
		m.rotation.y = PI * 0.5
		m.position.y = -2.59 * s * 0.34
		hull.add_child(m)
	# the racing colours: a pennant on a whip mast over the cockpit, and the number on it
	var mast := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.03
	cm.height = 2.2
	mast.mesh = cm
	mast.material_override = _mat(Color(0.85, 0.85, 0.85), 0.4)
	mast.position = Vector3(-1.6, 2.6, 0)
	hull.add_child(mast)
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.9, 0.55, 0.02)
	flag.mesh = fm
	flag.material_override = _mat(COLORS[k], 0.6, 0.6)
	flag.position = Vector3(-2.1, 3.4, 0)
	hull.add_child(flag)
	var spray := CPUParticles3D.new()
	spray.amount = 60
	spray.lifetime = 0.8
	spray.local_coords = false
	spray.direction = Vector3(-1, 0.6, 0)
	spray.spread = 28.0
	spray.initial_velocity_min = 3.0
	spray.initial_velocity_max = 7.0
	spray.gravity = Vector3(0, -9.8, 0)
	spray.scale_amount_min = 0.06
	spray.scale_amount_max = 0.2
	var dm := SphereMesh.new()
	dm.radius = 0.25
	dm.height = 0.5
	dm.radial_segments = 6
	dm.rings = 3
	spray.mesh = dm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.95, 0.98, 1.0, 0.7)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray.material_override = sm
	spray.position = Vector3(-BOAT_LEN * 0.5, 0.2, 0)
	spray.emitting = false
	root.add_child(spray)
	var tag := Label3D.new()
	tag.text = Race.NAMES[k]
	tag.font_size = 48
	tag.pixel_size = 0.01
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = COLORS[k]
	tag.outline_size = 10
	tag.position = Vector3(0, 5.2, 0)
	tag.visible = k != 0
	tag.no_depth_test = true
	root.add_child(tag)
	return [root, hull, spray, tag]

# --------------------------------------------------------------------------------------------- the HUD
func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_hud(parent_ui: Control) -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ui.add_child(hud)
	var bug := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.08, 0.12, 0.85)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	bug.add_theme_stylebox_override("panel", sb)
	bug.position = Vector2(16, 14)
	hud.add_child(bug)
	_pos_lbl = _label("", 28, Color.WHITE)
	bug.add_child(_pos_lbl)
	_speed_lbl = _label("", 34, Color(0.85, 0.97, 1.0))
	_speed_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_speed_lbl.position += Vector2(-260, 16)
	_speed_lbl.size.x = 240
	hud.add_child(_speed_lbl)
	_call = _label("", 60, Color(1.0, 0.85, 0.2))
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.position += Vector2(-450, -150)
	_call.size.x = 900
	hud.add_child(_call)
	# the boost bar along the bottom
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.55)
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	back.position += Vector2(-150, -44)
	back.size = Vector2(300, 14)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(back)
	_boost_fill = ColorRect.new()
	_boost_fill.color = Color(0.2, 1.0, 1.0)
	_boost_fill.size = Vector2(0, 14)
	_boost_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_boost_fill)
	var bl := _label("BOOST", 16, Color(0.7, 0.95, 1.0))
	bl.position = Vector2(0, -22)
	bl.size.x = 300
	back.add_child(bl)
	# the stick
	var base := Panel.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	base.position += Vector2(40, -200)
	base.size = Vector2(140, 140)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(base)
	_stick_knob = Panel.new()
	_stick_knob.size = Vector2(52, 52)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(_stick_knob)
	for b in [["GAS", "gas", Vector2(-170, -150)], ["BOOST", "boost", Vector2(-310, -120)]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(120, 80)
		btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position += b[2]
		var key: String = b[1]
		btn.button_down.connect(func(): held[key] = true)
		btn.button_up.connect(func(): held[key] = false)
		hud.add_child(btn)
	var quit := Button.new()
	quit.text = "END RACE"
	quit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quit.position += Vector2(-140, 70)
	quit.pressed.connect(func(): closed.emit())
	hud.add_child(quit)
	_results = VBoxContainer.new()
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.position += Vector2(-170, -60)
	_results.add_theme_constant_override("separation", 10)
	_results.visible = false
	hud.add_child(_results)
	_results_lbl = _label("", 24, Color.WHITE)
	_results_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_results.add_child(_results_lbl)
	var again := Button.new()
	again.text = "RACE AGAIN"
	again.custom_minimum_size = Vector2(300, 56)
	again.pressed.connect(_again)
	_results.add_child(again)
	var leave := Button.new()
	leave.text = "BACK TO THE BEACH"
	leave.custom_minimum_size = Vector2(300, 56)
	leave.pressed.connect(func(): closed.emit())
	_results.add_child(leave)

func _input(e: InputEvent) -> void:
	if hud == null:
		return
	var vp := hud.get_viewport_rect().size
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and t.position.x < vp.x * 0.4 and _stick_id < 0:
			_stick_id = t.index
			_stick_origin = t.position
		elif not t.pressed and t.index == _stick_id:
			_stick_id = -1
			stick = Vector2.ZERO
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _stick_id:
			stick = ((d.position - _stick_origin) / 70.0).limit_length(1.0)

func _keys() -> Dictionary:
	var steer := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		steer -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		steer += 1.0
	var gas := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var back := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	return { "steer": steer, "gas": gas, "back": back,
		"boost": Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_SHIFT) }

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	if game == null or boats.is_empty():
		return
	dt = minf(dt, 0.05)
	var inp := input
	if not scripted:
		var k := _keys()
		var st := stick if stick.length() > 0.1 else Vector2(float(k.steer), 0.0)
		inp = Race.helm(st, held.gas or bool(k.gas), bool(k.back))
		inp.boost = held.boost or bool(k.boost)
	game.tick(dt, inp)
	_sync(dt)

func _sync(dt: float) -> void:
	_t += dt
	for k in boats.size():
		var b: Dictionary = game.boats[k]
		var n: Array = boats[k]
		var root: Node3D = n[0]
		var hull: Node3D = n[1]
		var sp := float(b.speed)
		var vmax: float = Race.CRAFT[game.craft].vmax
		root.position = _world(b.pos, 0.0)
		root.rotation.y = -float(b.head)
		# planing: the bow up as it gets on the plane, settling flatter at full speed; a bank into the turn; the swell
		var plane := clampf(sp / 10.0, 0.0, 1.0) * (1.0 - 0.4 * clampf((sp - 12.0) / 12.0, 0.0, 1.0))
		var turn := wrapf(float(b.head) - float(b.track), -PI, PI)
		hull.rotation.z = lerpf(hull.rotation.z, plane * 0.09 + sin(_t * 1.7 + k) * 0.012, clampf(dt * 4.0, 0.0, 1.0))
		hull.rotation.x = lerpf(hull.rotation.x, clampf(turn * 1.6, -0.3, 0.3) * clampf(sp / vmax, 0.0, 1.0), clampf(dt * 5.0, 0.0, 1.0))
		hull.position.y = sin(_t * 1.3 + k * 1.7) * 0.12 + plane * 0.15
		var spray: CPUParticles3D = n[2]
		spray.emitting = sp > 6.0
		spray.initial_velocity_max = 3.0 + 6.0 * clampf(sp / vmax, 0.0, 1.0)
		var tag: Label3D = n[3]
		if k != 0:
			tag.text = "%d  %s" % [int(b.place), Race.NAMES[k]]
	_halos()
	_wakes(dt)
	_camera(dt)
	_events()
	if hud:
		_hud(dt)
	if engine and engine.playing:
		engine.pitch_scale = 0.7 + 0.9 * clampf(float(game.boats[0].speed) / 24.0, 0.0, 1.3)

func _halos() -> void:
	var gi: int = int(game.boats[0].gate) % Race.GATES
	var bb: Array = game.buoys(gi)
	for i in 2:
		var h: MeshInstance3D = halos[i]
		h.position = _world(bb[i], 0.4 + sin(_t * 3.0) * 0.15)
		h.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 4.0))
		h.visible = game.phase != "over"

## the wakes: every boat leaves a V of churned white behind it, widening and fading as it ages
func _wakes(dt: float) -> void:
	_trail_t += dt
	var drop := _trail_t > 0.08
	if drop:
		_trail_t = 0.0
	for k in boats.size():
		var tr: Array = _trails[k]
		for p: Array in tr:
			p[1] = float(p[1]) + dt
		while not tr.is_empty() and float(tr[0][1]) > 3.2:
			tr.pop_front()
		var b: Dictionary = game.boats[k]
		if drop and float(b.speed) > 3.0:
			var stern := _world(b.pos, 0.12) - _fwd(k) * BOAT_LEN * 0.45
			tr.append([stern, 0.0, float(b.speed)])
	var im: ImmediateMesh = wake.mesh
	im.clear_surfaces()
	var any := false
	for k in boats.size():
		if (_trails[k] as Array).size() >= 2:
			any = true
	if not any:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in boats.size():
		var tr: Array = _trails[k]
		if tr.size() < 2:
			continue
		# one side vector per point (the mean of the segments either side), so neighbouring quads share their edge and no
		# wedge opens between them in a turn
		var sides: Array = []
		for i in tr.size():
			var pa: Vector3 = tr[maxi(i - 1, 0)][0]
			var pb: Vector3 = tr[mini(i + 1, tr.size() - 1)][0]
			var d := pb - pa
			sides.append(Vector3(-d.z, 0, d.x).normalized() if d.length() > 0.01 else Vector3.RIGHT)
		for i in range(1, tr.size()):
			var a: Array = tr[i - 1]
			var c: Array = tr[i]
			var pa: Vector3 = a[0]
			var pc: Vector3 = c[0]
			var sa: Vector3 = sides[i - 1]
			var sc: Vector3 = sides[i]
			var wa := 1.2 + float(a[1]) * 4.0
			var wc := 1.2 + float(c[1]) * 4.0
			var aa := clampf(1.0 - float(a[1]) / 3.2, 0.0, 1.0) * clampf(float(a[2]) / 14.0, 0.3, 1.0)
			var ac := clampf(1.0 - float(c[1]) / 3.2, 0.0, 1.0) * clampf(float(c[2]) / 14.0, 0.3, 1.0)
			var ca := Color(1, 1, 1, aa)
			var cc := Color(1, 1, 1, ac)
			var q := [pa - sa * wa, pa + sa * wa, pc + sc * wc, pc - sc * wc]
			var cs := [ca, ca, cc, cc]
			var us := [0.0, 1.0, 1.0, 0.0]
			for j in [0, 1, 2, 0, 2, 3]:
				im.surface_set_color(cs[j])
				im.surface_set_uv(Vector2(us[j], 0.0))
				im.surface_add_vertex(q[j])
	im.surface_end()

## the chase camera: behind your hull's track and up, looking past the bow; it swings wide a little in a slide
func _camera(dt: float) -> void:
	var b: Dictionary = game.boats[0]
	var at := _world(b.pos, 0.0)
	var want := at - _fwd(0) * 13.0 + Vector3(0, 4.6, 0)
	_cam_pos = want if dt == 0.0 else _cam_pos.lerp(want, clampf(dt * 3.5, 0.0, 1.0))
	cam.position = _cam_pos
	cam.look_at(at + _fwd(0) * 10.0 + Vector3(0, 1.2, 0))

func _events() -> void:
	for e: Dictionary in game.events:
		var by := int(e.get("by", -1))
		match String(e.type):
			"call":
				_say(String(e.text))
				if String(e.text) == "GO!":
					Sound.sfx("horn", -4.0, 0.0)
			"gate":
				if by == 0:
					Sound.sfx("confirm", -12.0, 0.05)
			"missed":
				if by == 0:
					_say("MISSED GATE — GO BACK")
			"lap":
				if by == 0:
					_say("FINAL LAP" if int(e.lap) == Race.LAPS else "LAP %d" % int(e.lap))
			"buoy":
				if by == 0:
					Sound.sfx("step_water", 0.0, 0.1)
			"boost":
				if by == 0:
					Sound.sfx("nitro", -4.0, 0.05)
			"over":
				_say(String(e.text))
				_show_results()
				if int(e.place) == 1 and not scripted:
					preload("res://scripts/progress/trophies.gd").note("boat_race_won")
	game.events.clear()

func _say(t: String) -> void:
	_call.text = t
	_call_t = 1.6

func _hud(dt: float) -> void:
	var b: Dictionary = game.boats[0]
	var lap := mini(int(b.lap) + 1, Race.LAPS)
	_pos_lbl.text = "POS %d / %d     LAP %d / %d" % [int(b.place), game.boats.size(), lap, Race.LAPS]
	_speed_lbl.text = "%d KM/H" % int(round(float(b.speed) * 3.6))
	_boost_fill.size.x = 300.0 * (clampf(float(b.boost_t) / Race.BOOST_S, 0.0, 1.0) if float(b.boost_t) > 0.0 else float(b.boost))
	_boost_fill.color = Color(1.0, 0.85, 0.2) if float(b.boost_t) > 0.0 else (Color(0.2, 1.0, 1.0) if float(b.boost) >= 1.0 else Color(0.2, 0.6, 0.7))
	_call_t -= dt
	_call.visible = _call_t > 0.0
	if bool(b.missed) and _call_t <= 0.0 and game.phase == "race":
		_say("MISSED GATE — GO BACK")
	var kn := stick if stick.length() > 0.05 else Vector2.ZERO
	_stick_knob.position = Vector2(44, 44) + kn * 44.0

func _show_results() -> void:
	var lines := ["RESULTS"]
	for k in game.standings():
		var b: Dictionary = game.boats[k]
		var t := "%.1f s" % float(b.time) if b.done else "—"
		lines.append("%d.  %s   %s" % [int(b.place), Race.NAMES[k], t])
	_results_lbl.text = "\n".join(lines)
	_results.visible = true

func _again() -> void:
	var seed: int = game.rng.seed + 1
	game = Race.new(seed)
	for tr: Array in _trails:
		tr.clear()
	_results.visible = false
	_sync(0.0)
	Sound.sfx("horn", -8.0, 0.0)
