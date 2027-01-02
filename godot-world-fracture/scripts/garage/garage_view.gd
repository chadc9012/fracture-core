extends Control
const Materials := preload("res://scripts/city/materials.gd")
const Phone := preload("res://scripts/phone.gd")
## The garage (owner's Vehicle Garage design, Nov 2026): drive a car into one of four shops, look it over on the turntable,
## pick paint, body kit, wheels, performance, armour, lights and Fracture mods, see each change on the car and in the stat bars
## before paying, then buy the whole order (or repair the damage) at the shop's prices. Rules: catalog.gd, garage_order.gd,
## garage_state.gd; the parts on the car: garage_kit.gd.

signal closed
## DRIVE OUT (only when the garage stands on a street, `can_drive_out`): the street puts you in this car at the door
signal drive_out(id: String)
var can_drive_out := false
const Dealer := preload("res://scripts/garage/dealership.gd")
const Showroom := preload("res://scripts/garage/showroom_view.gd")
const GearStore := preload("res://scripts/gear/gear_store.gd")
const Wallet := preload("res://scripts/garage/wallet.gd")
## the cars you own (the starters and what the showroom sold you), in the order ◀ ▶ steps through them
var _owned: Array[String] = []
var _showroom: Control

const Catalog := preload("res://scripts/garage/catalog.gd")
const State := preload("res://scripts/garage/garage_state.gd")
const Order := preload("res://scripts/garage/garage_order.gd")
const Kit := preload("res://scripts/garage/garage_kit.gd")

var state
var order
var shop_id := "nexus-customs"
var vehicle_i := 0
var group := "PAINT"

var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _turn: Node3D
var _car: Node3D
var _room: Node3D
var _yaw := 0.7
var _pitch := 17.0
var _dist := 7.2
## the camera's furthest orbit; the bay's furniture stands outside it
const MAX_DIST := 10.0
var _drag := false
var _auto := true

var _split: BoxContainer
var _panel_node: Control
var _title: Label
var _credits: Label
var _shop_pick: OptionButton
var _car_name: Label
var _cond: Label
var _tabs: HBoxContainer
var _list: GridContainer
var _stats: VBoxContainer
var _order_box: VBoxContainer
var _total: Label
var _status: Label
var _buy: Button
var _repair: Button
var _undo: Button
## the order as it was before each change (UNDO steps back through them)
var _history: Array = []

func _ready() -> void:
	state = State.load_or_fresh()
	Wallet.open(state)
	_load_owned()
	var bg := ColorRect.new()
	bg.color = Data.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(_header())
	# landscape: the car large on the left, the customization panel on the right (owner's Nexus Customs sheets);
	# portrait (a phone held upright): the car above, the panel below
	_split = BoxContainer.new()
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 0)
	col.add_child(_split)
	resized.connect(_layout)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_stretch_ratio = 1.15
	svc.gui_input.connect(_input_3d)
	_split.add_child(svc)
	_vp = SubViewport.new()
	Phone.fit_viewport(_vp)
	_vp.own_world_3d = true
	svc.add_child(_vp)
	svc.add_child(_car_bar())
	_panel_node = _panel()
	_split.add_child(_panel_node)
	_layout()
	_world = Node3D.new()
	_vp.add_child(_world)
	_cam = Camera3D.new()
	_cam.fov = 40
	_world.add_child(_cam)
	_turn = Node3D.new()
	_world.add_child(_turn)
	_build_room()
	_enter_shop(shop_id)

# ------------------------------------------------------------------------------------------------ the shop
func _enter_shop(id: String) -> void:
	shop_id = id
	order = Order.new(shop_id, _vehicle().id)
	var sh := Catalog.shop(id)
	_title.text = sh.name.to_upper()
	_title.add_theme_color_override("font_color", Color(sh.accent))
	_build_room()
	var groups := _groups()
	if not (group in groups):
		group = groups[0]
	_load_car()
	_refresh()

## the shop's tabs: its part groups, and TUNING wherever it sells wheels
func _groups() -> Array:
	var out := []
	for g in Catalog.GROUPS:
		if Catalog.shop_slots(shop_id, g).size() > 0:
			out.append(g)
	if "wheels" in Catalog.shop(shop_id).get("slots", []):
		out.append("TUNING")
	return out

## remember the order before a change, so UNDO can put it back
func _remember() -> void:
	_history.append({ "lines": order.lines.duplicate(), "repair": order.repair })
	if _history.size() > 30:
		_history.pop_front()

func _undo_step() -> void:
	if _history.is_empty():
		return
	var h: Dictionary = _history.pop_back()
	order.lines = h.lines
	order.repair = h.repair
	_apply_preview()
	_refresh()

func _vehicle() -> Dictionary:
	return Catalog.vehicle(_owned[clampi(vehicle_i, 0, _owned.size() - 1)])

func _switch_car(d: int) -> void:
	vehicle_i = posmod(vehicle_i + d, _owned.size())
	order = Order.new(shop_id, _vehicle().id)
	_history.clear()
	_load_car()
	_refresh()

func _load_car() -> void:
	if _car:
		_car.queue_free()
		_car = null
	var v := _vehicle()
	var scene: PackedScene = load(v.model)
	if scene == null:
		_status.text = "Couldn't load %s" % v.name
		return
	_car = scene.instantiate()
	_turn.add_child(_car)
	# fit the car on the turntable: its floor on the deck, centred
	_car.position = Vector3.ZERO
	var f := Kit.frame(_car)
	_car.position = Vector3(-f.c.x, 0.12 - f.floor, -f.c.z)
	var length: float = f.hl * 2.0
	_dist = clampf(length * 2.0, 6.0, MAX_DIST)
	_apply_preview()
	_clear_carousel()
	_focus = focus_for(group)
	_target = _focus.target

func _apply_preview() -> void:
	if _car:
		Kit.apply(_car, order.preview_parts(state), _vehicle().paint, state.tune(_vehicle().id))

# ------------------------------------------------------------------------------------------------ the interior
func _build_room() -> void:
	if _room:
		_room.queue_free()
	_room = Node3D.new()
	_world.add_child(_room)
	var accent := Color(Catalog.shop(shop_id).get("accent", "#3fd0ff"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07090c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6a7486")
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	_room.add_child(we)
	# polished concrete floor with painted bay lines; dark panelled walls; a lit ceiling grid
	# (look pass, Dec 1: the walls, door and panels were flat colours — the bay read as a black void round the car;
	# Poly Haven CC0 sets now: worn polished concrete, factory brick-and-render walls, shutter panels, a corrugated door)
	var floor_m := Materials.pbr("concrete_floor_worn_001", Color("#b4b8be"), 3.0, 0.35, 0.1)
	_slab(Vector3(34, 0.2, 34), Vector3(0, -0.1, 0), floor_m)
	var paint := _flat(Color("#e6b422"), 0.6)
	for x in [-3.4, 3.4]:
		_slab(Vector3(0.12, 0.01, 9.5), Vector3(x, 0.005, 0), paint)
	_slab(Vector3(6.92, 0.01, 0.12), Vector3(0, 0.005, -4.75), paint)
	var wall := Materials.pbr("factory_wall", Color("#a4aab4"), 3.0, 0.8)
	_slab(Vector3(34, 9, 0.3), Vector3(0, 4.5, -13), wall)
	_slab(Vector3(0.3, 9, 34), Vector3(-14, 4.5, 0), wall)
	_slab(Vector3(0.3, 9, 34), Vector3(14, 4.5, 0), wall)
	var panel := Materials.pbr("painted_metal_shutter", Color("#9aa3ae"), 2.0, 0.55)
	for i in 7:  # wall panels with seams
		_slab(Vector3(3.3, 5.6, 0.08), Vector3(-10.0 + 2.0 + i * 3.4, 3.4, -12.82), panel)
	_slab(Vector3(34, 0.4, 34), Vector3(0, 8.2, 0), wall)
	# the front wall, with the roller door the cars drive in through
	_slab(Vector3(34, 9, 0.3), Vector3(0, 4.5, 13), wall)
	var door := Materials.pbr("corrugated_iron", Color("#c2c7ce"), 1.5, 0.55)
	for k in 22:
		_slab(Vector3(7.6, 0.24, 0.06), Vector3(0, 0.15 + k * 0.27, 12.8), door)
	for x in [-3.95, 3.95]:
		_slab(Vector3(0.3, 6.2, 0.4), Vector3(x, 3.1, 12.8), panel)
	# neon: the shop's accent along the walls and a sign over the bay
	var neon := StandardMaterial3D.new()
	neon.albedo_color = accent
	neon.emission_enabled = true
	neon.emission = accent
	neon.emission_energy_multiplier = 4.0
	_slab(Vector3(20, 0.06, 0.06), Vector3(0, 6.3, -12.8), neon)
	_slab(Vector3(20, 0.06, 0.06), Vector3(0, 0.6, -12.8), neon)
	for x in [-13.8, 13.8]:
		_slab(Vector3(0.06, 0.06, 26), Vector3(x, 6.3, 0), neon)
	var sign := Label3D.new()
	sign.text = Catalog.shop(shop_id).name.to_upper()
	sign.font_size = 160
	sign.pixel_size = 0.006
	sign.modulate = accent.lightened(0.35)
	sign.outline_modulate = Color(accent, 0.6)
	sign.outline_size = 24
	sign.position = Vector3(0, 5.2, -12.7)
	_room.add_child(sign)
	var sub := Label3D.new()
	sub.text = Catalog.shop(shop_id).blurb.to_upper()
	sub.font_size = 54
	sub.pixel_size = 0.006
	sub.modulate = Color("#c9d6e2")
	sub.position = Vector3(0, 4.25, -12.7)
	_room.add_child(sub)
	# workshop dressing: tool chests, tyre stacks, a two-post lift, a parts shelf
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#a3191b")
	red.roughness = 0.3
	red.metallic = 0.4
	var dark := _flat(Color("#141619"), 0.5)
	for i in 3:
		_slab(Vector3(1.6, 1.1, 0.7), Vector3(-7.6 + i * 1.7, 0.55, -12.3), red)
		for d in 5:
			_slab(Vector3(1.5, 0.02, 0.02), Vector3(-7.6 + i * 1.7, 0.22 + d * 0.18, -11.94), dark)
	var rubber := _flat(Color("#111214"), 0.85)
	for s in 2:
		for k in 4:
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.22; tm.outer_radius = 0.36
			t.mesh = tm
			t.material_override = rubber
			t.position = Vector3(7.4 + s * 0.85, 0.12 + k * 0.26, -11.9)
			_room.add_child(t)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#3d6fa8")
	steel.roughness = 0.35
	steel.metallic = 0.5
	# the lift and the tool shelves stand beyond the camera's orbit (MAX_DIST): the orbit used to pass through the lift
	# posts, a slab filling half the view on the phone (owner, Nov 11: "fix vehicles rendering")
	for x in [9.0, 11.8]:
		_slab(Vector3(0.3, 4.2, 0.3), Vector3(x, 2.1, -8.6), steel)
	_slab(Vector3(3.1, 0.2, 0.3), Vector3(10.4, 4.1, -8.6), steel)
	for y in [0.9, 1.9, 2.9]:
		_slab(Vector3(0.6, 0.06, 3.0), Vector3(-12.4, y, 3.0), dark)
		for k in 4:
			_slab(Vector3(0.4, 0.35, 0.45), Vector3(-12.4, y + 0.2, 3.0 + (k - 1.5) * 0.7), _flat(Color.from_hsv(0.55 + k * 0.08, 0.25, 0.35), 0.6))
	# the turntable: a dark steel disc with a lit rim
	var deck := Materials.pbr("metal_plate_02", Color("#4a5058"), 1.0, 0.35, 0.85)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.3; cm.bottom_radius = 3.35; cm.height = 0.12; cm.radial_segments = 96
	disc.mesh = cm
	disc.material_override = deck
	disc.position = Vector3(0, 0.06, 0)
	_room.add_child(disc)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 3.28; rm.outer_radius = 3.34; rm.rings = 96
	ring.mesh = rm
	ring.material_override = neon
	ring.position = Vector3(0, 0.12, 0)
	_room.add_child(ring)
	# light: a key from above front, a cool fill, strip lights overhead and the accent bouncing off the back wall
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-55, 30, 0)
	key.light_energy = 1.6
	key.light_color = Color("#fff3e4")
	key.shadow_enabled = true
	_room.add_child(key)
	for x in [-3.0, 0.0, 3.0]:
		_slab(Vector3(0.25, 0.06, 7.0), Vector3(x, 7.9, 0), _emit(Color("#f4f7ff"), 3.0))
		var sp := SpotLight3D.new()
		sp.position = Vector3(x, 7.7, 0)
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.spot_range = 14
		sp.spot_angle = 50
		sp.light_energy = 6.0
		sp.light_color = Color("#eef3ff")
		_room.add_child(sp)
	for at in [Vector3(-5, 3, 5), Vector3(5, 3, 5), Vector3(0, 3, -7)]:  # soft fills round the bay
		var fl := OmniLight3D.new()
		fl.position = at
		fl.light_energy = 1.4
		fl.omni_range = 11
		fl.light_color = Color("#dfe8ff")
		_room.add_child(fl)
	# wall washers: the door, the side walls and the back wall lit so their textures read round the car (not a void)
	for wash in [[Vector3(0, 6.5, 9.5), Color("#ffe6c8"), 3.0, 10.0], [Vector3(-10.5, 6.5, 0), Color("#dfe8ff"), 2.0, 11.0], [Vector3(10.5, 6.5, 0), Color("#dfe8ff"), 2.0, 11.0], [Vector3(-8, 6.5, -10), Color("#dfe8ff"), 1.6, 9.0], [Vector3(8, 6.5, -10), Color("#dfe8ff"), 1.6, 9.0]]:
		var wl := OmniLight3D.new()
		wl.position = wash[0]
		wl.light_color = wash[1]
		wl.light_energy = wash[2]
		wl.omni_range = wash[3]
		_room.add_child(wl)
	var back := OmniLight3D.new()
	back.position = Vector3(0, 3.5, -11.5)
	back.light_color = accent
	back.light_energy = 2.5
	back.omni_range = 9
	_room.add_child(back)
	# a reflection probe so the paint and chrome pick up the room
	var probe := ReflectionProbe.new()
	probe.size = Vector3(27, 8.5, 27)
	probe.position = Vector3(0, 2.0, 0)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	probe.box_projection = true
	_room.add_child(probe)

func _slab(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	_room.add_child(mi)
	return mi

func _flat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _emit(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

## a mottled, lightly scuffed concrete (noise, made once)
func _concrete_texture() -> Texture2D:
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	var g := Gradient.new()
	g.set_color(0, Color("#8a8d92"))
	g.set_color(1, Color("#c3c5c8"))
	t.color_ramp = g
	return t

# ------------------------------------------------------------------------------------------------ camera
func _process(delta: float) -> void:
	# the swoop (the owner's Oversteer reel, Jan 2): on a tab change the camera glides to that tab's framing, dipping
	# low on the way so it sweeps under the car's line rather than cutting; the player's drag takes it back at once
	if _swoop > 0.0 and not _drag:
		_swoop = maxf(0.0, _swoop - delta)
		var k := 1.0 - exp(-3.2 * delta)
		_target = _target.lerp(_focus.target, k)
		_dist = lerpf(_dist, float(_focus.dist), k)
		var dip := sin(clampf(1.0 - _swoop / SWOOP_S, 0.0, 1.0) * PI) * 6.0
		_pitch = lerpf(_pitch, float(_focus.pitch) - dip, k)
		if _focus.has("yaw"):
			_yaw = lerp_angle(_yaw, float(_focus.yaw), k)
	elif _auto and not _drag:
		_yaw += delta * (0.06 if group in ["WHEELS", "TUNING"] else 0.18)
	var p := deg_to_rad(_pitch)
	_cam.position = _target + Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p)) * _dist
	_cam.look_at(_target)
	_step_carousel(delta)

# ------------------------------------------------------------------------------------- framing and the rim carousel
const SWOOP_S := 1.4
var _target := Vector3(0, 0.55, 0)
var _focus := { "target": Vector3(0, 0.55, 0), "pitch": 17.0, "dist": 7.2 }
var _swoop := 0.0

## where each tab looks: the whole car for paint, low on the front wheel for rims, tyres and tuning, the nose for the
## lights, the tail for the wing and exhaust (body kit), the side for armour and performance
func focus_for(g: String) -> Dictionary:
	var whole := clampf(_car_len() * 2.0, 6.0, MAX_DIST)
	var wheel := _front_wheel()
	match g:
		"WHEELS", "TUNING":
			if wheel != Vector3.INF:
				# looking at the wheel from its own side, a little ahead of it
				var side := 1.0 if wheel.x >= 0.0 else -1.0
				return { "target": wheel + Vector3(0, 0.05, 0), "pitch": 7.0, "dist": 3.0 if g == "WHEELS" else 3.8,
					"yaw": side * (PI * 0.5 - 0.45) }
		"LIGHTS", "BODY KIT":
			# the nose for the lights, a rear three-quarter for the kit (wing, diffuser, exhaust)
			var fwd := _car_fwd()
			var d := fwd if g == "LIGHTS" else -fwd
			return { "target": Vector3(0, 0.6 if g == "LIGHTS" else 0.75, 0) + d * _car_len() * 0.3, "pitch": 9.0 if g == "LIGHTS" else 15.0,
				"dist": whole * (0.7 if g == "LIGHTS" else 0.85), "yaw": atan2(d.x, d.z) + 0.55 }
	return { "target": Vector3(0, 0.55, 0), "pitch": 17.0, "dist": whole }

func _set_focus(g: String) -> void:
	_focus = focus_for(g)
	_swoop = SWOOP_S

## the car's nose direction in the garage's world (the turntable's turn included)
func _car_fwd() -> Vector3:
	if _car == null:
		return Vector3(0, 0, 1)
	var f: Vector3 = Kit.frame(_car).fwd
	var w: Vector3 = _turn.global_transform.basis * f if _turn else f
	w.y = 0.0
	return w.normalized() if w.length() > 0.01 else Vector3(0, 0, 1)

func _car_len() -> float:
	if _car == null:
		return 4.4
	return float(Kit.frame(_car).hl) * 2.0

## the front wheel's centre in the garage's world (the turntable turns, so it is read each time), INF when the model
## names no wheels
func _front_wheel() -> Vector3:
	var w := _wheel_node()
	return w.global_position if w else Vector3.INF

func _wheel_node() -> Node3D:
	if _car == null:
		return null
	for n in _car.find_children("Wheel*", "Node3D", true, false):
		if String(n.name).substr(5, 1) == "F":
			return n as Node3D
	var any := _car.find_children("Wheel*", "Node3D", true, false)
	return any[0] as Node3D if any.size() > 0 else null

## the rims in a row under the car, the reel's carousel: this car's own wheel in each finish the shop sells (the rims
## recolour the car's wheels, so what spins here is what gets fitted), the picked one big in the middle, the row
## sliding to it, every rim turning slowly on its axle. Only on the WHEELS tab.
var _carousel: Node3D
var _rims: Array = []           # [ { id, node } ]
var _slide := 0.0

const RIM_GAP := 0.5
const RIM_SIZE := 0.4           # metres across, drawn
func _build_carousel() -> void:
	_clear_carousel()
	var w := _wheel_node()
	if w == null or _cam == null:
		return
	_carousel = Node3D.new()
	_carousel.name = "RimCarousel"
	_cam.add_child(_carousel)
	_carousel.position = Vector3(0, -0.34, -2.2)
	# its own soft key light from the camera side, so chrome and candy read against the dark bay (the reel's rims glow)
	var key := OmniLight3D.new()
	key.position = Vector3(0.3, 0.5, 0.9)
	key.omni_range = 3.0
	key.light_energy = 2.2
	key.light_color = Color(1.0, 0.95, 0.88)
	_carousel.add_child(key)
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-0.8, 0.3, -0.6)
	rim_light.omni_range = 2.5
	rim_light.light_energy = 1.2
	rim_light.light_color = Color(0.7, 0.85, 1.0)
	_carousel.add_child(rim_light)
	var items: Array = []
	for it in Catalog.items_for_slot("wheels"):
		if order.block_reason(state, it.id) == "" or state.installed(_vehicle().id).get("wheels", "") == it.id:
			items.append(it)
	for it in items:
		var pivot := Node3D.new()
		_carousel.add_child(pivot)
		var dup := w.duplicate() as Node3D
		dup.transform = Transform3D.IDENTITY
		var holder := Node3D.new()
		holder.add_child(dup)
		pivot.add_child(holder)
		# centre it and size it: its meshes' box in its own space
		var box := AABB()
		var first := true
		for mi in dup.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (dup.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb() if dup.is_inside_tree() else (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		if dup is MeshInstance3D:
			var b0: AABB = (dup as MeshInstance3D).get_aabb()
			box = b0 if first else box.merge(b0)
		var across := maxf(box.size.y, maxf(box.size.x, box.size.z))
		var k := RIM_SIZE / maxf(across, 0.01)
		dup.position = -box.get_center()
		holder.scale = Vector3.ONE * k
		# the axle (the car's x) toward the camera
		holder.rotation = Vector3(0, PI * 0.5 * (1.0 if _front_wheel().x >= 0.0 else -1.0), 0)
		var look: Dictionary = it.look
		Kit._recolor(dup, ["Rim", "WHEEL", "Wheel"], Color(look.color), float(look.metal), float(look.rough))
		_rims.append({ "id": it.id, "node": pivot })

func _clear_carousel() -> void:
	if _carousel and is_instance_valid(_carousel):
		_carousel.queue_free()
	_carousel = null
	_rims = []

## which rim is in the middle: the one in the order, else the one fitted, else the first
func carousel_pick() -> int:
	var want: String = order.lines.get("wheels", state.installed(_vehicle().id).get("wheels", ""))
	for i in _rims.size():
		if _rims[i].id == want:
			return i
	return 0

func _step_carousel(delta: float) -> void:
	if _carousel == null or _rims.is_empty():
		return
	var pick := carousel_pick()
	_slide = lerpf(_slide, float(pick), 1.0 - exp(-8.0 * delta))
	for i in _rims.size():
		var n: Node3D = _rims[i].node
		var off := float(i) - _slide
		var on := absf(off) < 0.5
		n.position = Vector3(off * RIM_GAP, 0.0, -absf(off) * 0.18)
		var sc := lerpf(1.0, 0.62, clampf(absf(off), 0.0, 1.0))
		n.scale = Vector3.ONE * sc
		n.visible = absf(off) < 3.6
		n.rotate_object_local(Vector3(0, 0, 1), delta * (1.6 if on else 0.6))

func _input_3d(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
			_auto = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_dist = maxf(3.0, _dist * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_dist = minf(MAX_DIST, _dist * 1.1)
	elif e is InputEventMouseMotion and _drag:
		var mm := e as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.008
		_pitch = clampf(_pitch + mm.relative.y * 0.2, 2.0, 60.0)
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		_auto = false
		_yaw -= sd.relative.x * 0.008
		_pitch = clampf(_pitch + sd.relative.y * 0.2, 2.0, 60.0)

# ------------------------------------------------------------------------------------------------ UI
func _header() -> Control:
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", Data.box(Data.BG, Data.RULE, 0))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	head.add_child(hb)
	var back := Data.button("← EXIT")
	back.pressed.connect(func(): closed.emit())
	hb.add_child(back)
	_title = Data.label("", 20)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_title)
	_shop_pick = OptionButton.new()
	for s in Catalog.SHOPS:
		_shop_pick.add_item(s.name)
	_shop_pick.item_selected.connect(func(i): _enter_shop(Catalog.SHOPS[i].id))
	hb.add_child(_shop_pick)
	_credits = Data.label("", 18, Data.GOLD)
	hb.add_child(_credits)
	var room := Data.button("SHOWROOM", true)
	room.pressed.connect(open_showroom)
	room.visible = not Catalog.SHOWROOM.is_empty()
	hb.add_child(room)
	var pool := Data.button("MOTOR POOL")
	pool.pressed.connect(open_motor_pool)
	hb.add_child(pool)
	return head

func _car_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 12
	bar.offset_right = -12
	bar.offset_top = 10
	var prev := Data.button("◀")
	prev.pressed.connect(func(): _switch_car(-1))
	bar.add_child(prev)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_car_name = Data.label("", 18)
	_car_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_car_name)
	_cond = Data.label("", 13, Data.MUTED)
	_cond.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_cond)
	bar.add_child(mid)
	var out := Data.button("DRIVE OUT", true)
	out.visible = can_drive_out
	out.pressed.connect(func(): drive_out.emit(_vehicle().id))
	bar.add_child(out)
	var next := Data.button("▶")
	next.pressed.connect(func(): _switch_car(1))
	bar.add_child(next)
	return bar

func _panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Data.box(Data.PANEL, Data.RULE, 0))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var ts := ScrollContainer.new()
	ts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ts.custom_minimum_size = Vector2(0, 46)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	ts.add_child(_tabs)
	v.add_child(ts)
	var ls := ScrollContainer.new()
	ls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = GridContainer.new()
	_list.columns = 3
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 6)
	_list.add_theme_constant_override("v_separation", 6)
	ls.add_child(_list)
	v.add_child(ls)
	# under the parts: the stat bars (now vs with the order) beside the order and its total
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(Data.label("PERFORMANCE", 13, Data.CYAN))
	_stats = VBoxContainer.new()
	left.add_child(_stats)
	foot.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	foot.add_child(right)
	right.add_child(Data.label("ORDER", 13, Data.CYAN))
	var os := ScrollContainer.new()
	os.custom_minimum_size = Vector2(0, 104)
	os.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_order_box = VBoxContainer.new()
	_order_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	os.add_child(_order_box)
	right.add_child(os)
	_total = Data.label("", 18, Data.GOLD)
	right.add_child(_total)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	_repair = Data.button("REPAIR")
	_repair.pressed.connect(_toggle_repair)
	btns.add_child(_repair)
	_undo = Data.button("UNDO")
	_undo.pressed.connect(_undo_step)
	btns.add_child(_undo)
	var clear := Data.button("CLEAR")
	clear.pressed.connect(func():
		_remember()
		order = Order.new(shop_id, _vehicle().id)
		_apply_preview()
		_refresh())
	btns.add_child(clear)
	_buy = Data.button("BUY", true)
	_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy.pressed.connect(_checkout)
	btns.add_child(_buy)
	right.add_child(btns)
	_status = Data.label("", 13, Data.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)
	return panel

func _layout() -> void:
	if _split == null:
		return
	var wide := size.x > size.y * 1.1
	_split.vertical = not wide
	_panel_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_node.size_flags_stretch_ratio = 0.8 if wide else 1.0
	_list.columns = 1 if group == "TUNING" else (3 if (size.x * (0.44 if wide else 1.0)) > 470 else 2)

func _refresh() -> void:
	var v := _vehicle()
	var car: Dictionary = state.car(v.id)
	_credits.text = "%s Nex" % Order._money(int(state.credits))
	_car_name.text = v.name.to_upper()
	var rep := int(state.rep.get(shop_id, 0))
	_cond.text = "Condition %d%%  ·  %s  ·  Standing here: %s" % [100 - int(car.get("damage", 0)), Order._cls_label(v.cls).capitalize(), "★".repeat(rep) + "☆".repeat(3 - rep)]
	_shop_pick.select(Catalog.SHOPS.find(Catalog.shop(shop_id)))
	# tabs
	_clear(_tabs)
	for g in _groups():
		var b := Data.button(g, g == group)
		b.pressed.connect(func():
			group = g
			_set_focus(g)
			_refresh())
		_tabs.add_child(b)
	# items in this group, by slot
	_clear(_list)
	_layout()
	if group == "WHEELS":
		if _carousel == null:
			_build_carousel()
	else:
		_clear_carousel()
	if group == "TUNING":
		_tuning()
	if group == "BODY KIT":
		_list.add_child(Data.label("KIT PRESETS", 12, Data.MUTED))
		_pad_row()
		for p in Catalog.PRESETS:
			var pb := Data.button("%s\n%s" % [p.name, p.blurb], true)
			pb.custom_minimum_size = Vector2(0, 58)
			pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pb.pressed.connect(func():
				_remember()
				var n: int = order.add_preset(state, p.id)
				_status.text = "%s: %d parts added to the order" % [p.name.capitalize(), n] if n > 0 else "Nothing in that kit fits this car here"
				_status.add_theme_color_override("font_color", Data.MUTED)
				_apply_preview()
				_refresh())
			_list.add_child(pb)
	for slot in Catalog.shop_slots(shop_id, group):
		_pad_row()
		var head := Data.label(Catalog.SLOTS[slot][1].to_upper(), 12, Data.MUTED)
		_list.add_child(head)
		_pad_row()
		for it in Catalog.items_for_slot(slot):
			_list.add_child(_item_button(it))
	# stats: what the car has now vs with the order fitted
	_clear(_stats)
	var now: Dictionary = Catalog.stats_with(v.id, state.installed(v.id))
	var then: Dictionary = Catalog.stats_with(v.id, order.preview_parts(state))
	for k in [["speed", "Top speed"], ["accel", "Acceleration"], ["handling", "Handling"], ["armor", "Armour"]]:
		_stats.add_child(_stat_bar(k[1], int(now.get(k[0], 0)), int(then.get(k[0], 0))))
	# order lines
	_clear(_order_box)
	for slot in order.lines:
		var it := Catalog.item(order.lines[slot])
		var row := HBoxContainer.new()
		var nl := Data.label(it.name, 13)
		nl.clip_text = true
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nl)
		row.add_child(Data.label("%s Nex" % Order._money(order.price_of(it.id)), 13, Data.GOLD))
		var x := Data.button("✕")
		x.custom_minimum_size = Vector2(30, 26)
		x.add_theme_font_size_override("font_size", 11)
		x.pressed.connect(func():
			_remember()
			order.remove_slot(slot)
			_apply_preview()
			_refresh())
		row.add_child(x)
		_order_box.add_child(row)
	if order.repair:
		_order_box.add_child(Data.label("Repair %d%% damage: %s Nex" % [int(car.damage), Order._money(order.repair_price(state))], 13))
	if order.is_empty():
		_order_box.add_child(Data.label("Pick parts to preview them on the car.", 13, Data.MUTED))
	_total.text = "TOTAL  %s Nex" % Order._money(order.total(state))
	_buy.disabled = order.is_empty()
	_undo.disabled = _history.is_empty()
	var can_fix: bool = Catalog.shop(shop_id).get("repairs", false) and int(car.get("damage", 0)) > 0
	_repair.disabled = not can_fix
	_repair.text = ("REPAIR ✓" if order.repair else "REPAIR %s Nex" % Order._money(order.repair_price(state))) if can_fix else "REPAIR"

## empty a container now (a queue_free'd child still counts until the frame ends, which shifted the grid)
func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

## fill out the grid's current row (section headers start on a fresh row)
func _pad_row() -> void:
	while _list.get_child_count() % _list.columns != 0:
		_list.add_child(Control.new())

func _item_button(it: Dictionary) -> Button:
	var why: String = order.block_reason(state, it.id)
	var picked: bool = order.lines.get(it.slot, "") == it.id
	var fitted: bool = state.installed(_vehicle().id).get(it.slot, "") == it.id
	var price: int = order.price_of(it.id)
	var b := Data.button("%s\n%s" % [it.name, "FITTED" if fitted else ("%s Nex" % Order._money(price) if why == "" else "🔒 " + why.replace("Needs reputation", "Standing").replace(" here", ""))], picked)
	b.custom_minimum_size = Vector2(0, 56)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	b.disabled = why != "" and not fitted
	b.clip_text = true
	if it.slot == "paint":  # a swatch on the button
		var sw := ColorRect.new()
		sw.color = Color(it.look.color)
		sw.custom_minimum_size = Vector2(14, 14)
		sw.position = Vector2(6, 6)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
	b.pressed.connect(func():
		_remember()
		if picked:
			order.remove_slot(it.slot)
		elif not fitted:
			order.add(state, it.id)
		_apply_preview()
		_refresh())
	return b

func _stat_bar(label: String, now: int, then: int) -> Control:
	var row := HBoxContainer.new()
	var l := Data.label(label, 12, Data.MUTED)
	l.custom_minimum_size = Vector2(96, 0)
	row.add_child(l)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.draw.connect(func():
		var w := bar.size.x
		bar.draw_rect(Rect2(0, 3, w, 8), Color("#0a1824"))
		bar.draw_rect(Rect2(0, 3, w * minf(now, then) / 100.0, 8), Color("#8ce9ff"))
		if then > now:
			bar.draw_rect(Rect2(w * now / 100.0, 3, w * (then - now) / 100.0, 8), Color("#7dff8a"))
		elif then < now:
			bar.draw_rect(Rect2(w * then / 100.0, 3, w * (now - then) / 100.0, 8), Color("#ff6a5a")))
	row.add_child(bar)
	var d := then - now
	row.add_child(Data.label(("%d" % then) + ("  +%d" % d if d > 0 else ("  %d" % d if d < 0 else "")), 12, Color("#7dff8a") if d > 0 else (Color("#ff6a5a") if d < 0 else Data.TEXT)))
	return row

func _toggle_repair() -> void:
	order.set_repair(state, not order.repair)
	_refresh()

func _checkout() -> void:
	var why: String = order.checkout(state)
	if why != "":
		_status.text = why
		_status.add_theme_color_override("font_color", Color("#ff8a7a"))
		return
	state.save()
	Wallet.close(state)
	_history.clear()
	_status.text = "Done. The work's fitted and paid for."
	_status.add_theme_color_override("font_color", Color("#7dff8a"))
	_apply_preview()
	_refresh()

## for the screenshot hook and tests: put items in the order as if tapped
func pick(ids: Array) -> void:
	for id in ids:
		if String(id).begins_with("kit-"):
			order.add_preset(state, String(id).substr(4))
		else:
			order.add(state, id)
	_apply_preview()
	_refresh()

func show_car(id: String) -> void:
	for i in _owned.size():
		if _owned[i] == id:
			vehicle_i = i
	order = Order.new(shop_id, _vehicle().id)
	_load_car()
	_refresh()

# ------------------------------------------------------------------------------------------------ tuning (free)
## ride height, camber and rim size on sliders, the decal's text and colour: free, fitted as you set them (the owner's
## garage file); what they show is drawn by garage_kit.gd, the decals themselves are parts in the DECALS tab
func _tuning() -> void:
	var id: String = _vehicle().id
	var t: Dictionary = state.tune(id)
	_list.add_child(Data.label("TUNING · free, fitted as you set it", 12, Data.MUTED))
	for row in [["ride", "Ride height", " mm"], ["camber", "Wheel camber", "°"], ["rim", "Rim diameter", " in"]]:
		var key: String = row[0]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var name_l := Data.label(row[1], 13)
		name_l.custom_minimum_size = Vector2(120, 0)
		line.add_child(name_l)
		var sl := HSlider.new()
		sl.min_value = float(Catalog.TUNE_LIMITS[key][0])
		sl.max_value = float(Catalog.TUNE_LIMITS[key][1])
		sl.step = 1.0
		sl.value = float(t[key])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size = Vector2(0, 32)
		var val := Data.label("%d%s" % [int(t[key]), row[2]], 13, Data.GOLD)
		val.custom_minimum_size = Vector2(64, 0)
		sl.value_changed.connect(func(v: float):
			val.text = "%d%s" % [int(v), row[2]]
			set_tune(key, int(v)))
		line.add_child(sl)
		line.add_child(val)
		_list.add_child(line)
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 10)
	var tn := Data.label("Decal text", 13)
	tn.custom_minimum_size = Vector2(120, 0)
	tl.add_child(tn)
	var edit := LineEdit.new()
	edit.max_length = 12
	edit.text = String(t.text)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_submitted.connect(func(v: String): set_tune("text", v))
	edit.focus_exited.connect(func(): set_tune("text", edit.text))
	tl.add_child(edit)
	_list.add_child(tl)
	var cl := HBoxContainer.new()
	cl.add_theme_constant_override("separation", 6)
	var cn := Data.label("Decal colour", 13)
	cn.custom_minimum_size = Vector2(120, 0)
	cl.add_child(cn)
	for c in Catalog.DECAL_COLORS:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(34, 34)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(c)
		st.border_color = Color.WHITE if String(t.decal_color) == c else Color(0.2, 0.25, 0.3)
		st.set_border_width_all(3 if String(t.decal_color) == c else 1)
		st.set_corner_radius_all(17)
		for k in ["normal", "hover", "pressed", "focus"]:
			sw.add_theme_stylebox_override(k, st)
		sw.pressed.connect(func():
			set_tune("decal_color", c)
			_refresh())
		cl.add_child(sw)
	_list.add_child(cl)
	_list.add_child(Data.label("Decals show once a decal set is fitted (DECALS tab).", 12, Data.MUTED))

## set one tuning value on the car in the bay, save it, and redraw the car
func set_tune(key: String, value) -> void:
	state.set_tune(_vehicle().id, key, value)
	state.save()
	_apply_preview()

# ------------------------------------------------------------------------------------------------ the showroom
## the cars you own (dealership.gd): the starters plus anything bought; a bought car gets a garage record on first sight
func _load_owned() -> void:
	_owned = Dealer.owned(GearStore.profile_load())
	for id in _owned:
		if not state.cars.has(id):
			state.cars[id] = { "paint": "", "finish": "finish-gloss", "parts": {}, "damage": 0 }

## the Military Motor Pool (facility_view.gd) next door: armour, powertrains and camouflage for the military fleet
func open_motor_pool() -> void:
	if _showroom:
		return
	_showroom = load("res://scripts/garage/facility_view.gd").new()
	_showroom.fac = "military"
	_showroom.state = state
	_showroom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showroom.closed.connect(close_showroom)
	add_child(_showroom)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

func open_showroom() -> void:
	if _showroom:
		return
	_showroom = Showroom.new()
	_showroom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showroom.closed.connect(close_showroom)
	_showroom.bought.connect(func(id: String):
		_load_owned()
		show_car(id))
	add_child(_showroom)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

func close_showroom() -> void:
	if _showroom:
		_showroom.queue_free()
		_showroom = null
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Wallet.open(state)     # the showroom spent Nex from the profile: pick up what's left
	_load_owned()
	_refresh()
