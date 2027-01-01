extends Control
## The street's vehicle requests (owner, Dec 25: "a vehicle request system similar to GTA and destiny combine both"): the
## VEHICLES button on the bar (or V) opens a picker of what you own (rules: garage/vehicle_request.gd).
##   SUMMON (a bike / hover bike, Destiny's sparrow): a column of light at your feet, the bike grows out of it and you are
##            riding at once; get off and it dissolves back into light a moment later.
##   DELIVER (a car, GTA's personal vehicle): it comes down the avenue in the kerb lane on your side, slows, stops beside
##            you with a horn, unlocked and yours; a marker stands over it until you get in. Asking again sends the old
##            one away and brings it to the new spot. A wrecked car comes back from the mechanic, later.

const Rules := preload("res://scripts/garage/vehicle_request.gd")
const Catalog := preload("res://scripts/garage/catalog.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const GarageState := preload("res://scripts/garage/garage_state.gd")
const Sound := preload("res://scripts/audio/sound.gd")

var street: Node                  # street_slice.gd
var state := { "last_summon": -1000.0 }
var _panel: PanelContainer
var _list: VBoxContainer
var _delivery: Dictionary = {}    # {node, from, to, t, dur, id}
var _delivered: Node3D            # the personal car standing at the kerb
var _marker: Node3D
var _summoned: Node3D             # the bike called to your feet
var _dismiss_t := -1.0
var _was_driving := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

## why a request can't go ahead right now, from the street ("" if it can)
func _blocked() -> String:
	if street == null or street.operator == null:
		return "Not here"
	if street.driving_car != null:
		return "Get out first"
	if street.garage_overlay and is_instance_valid(street.garage_overlay):
		return "Not inside"
	if street.life and street.life.has_method("busy") and street.life.busy():
		return "Not during a race"
	return ""

# ------------------------------------------------------------------ the picker

func open_picker() -> void:
	if _panel and is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null
		return
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(420, 0)
	_panel.position = Vector2(-210, -220)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.92)
	sb.border_color = Color(0.4, 0.8, 1.0, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	var head := Label.new()
	head.text = "REQUEST A VEHICLE"
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	box.add_child(head)
	var sub := Label.new()
	sub.text = "Bikes are summoned to your feet · cars are delivered to the kerb"
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	box.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(390, 320)
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var profile := Gear.profile_load()
	var st := GarageState.load_or_fresh()
	for c in Rules.choices(profile):
		var row := HBoxContainer.new()
		var b := Button.new()
		var dmg := int(st.cars[c.id].get("damage", 0)) if st.cars.has(c.id) else 0
		var how := "SUMMON" if c.mode == "summon" else ("DELIVER · %ds" % int(Rules.eta(c.id, dmg)))
		b.text = "%s%s   —   %s" % ["★ " if c.personal else "", c.name, how]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		var id: String = c.id
		b.pressed.connect(func():
			_close_picker()
			request(id))
		row.add_child(b)
		if c.mode == "deliver" and not c.personal:
			var star := Button.new()
			star.text = "☆"
			star.tooltip_text = "Make this your personal vehicle"
			star.custom_minimum_size = Vector2(40, 40)
			star.pressed.connect(func():
				var p := Gear.profile_load()
				var line := Rules.set_personal(p, id)
				Gear.profile_save(p)
				_toast(line)
				_close_picker()
				open_picker())
			row.add_child(star)
		_list.add_child(row)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(_close_picker)
	box.add_child(close)
	add_child(_panel)

func _close_picker() -> void:
	if _panel and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null

func _toast(t: String) -> void:
	if street and street.controls:
		street.controls.toast(t)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_V:
		open_picker()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ asking

## asks for `id` (or the personal car when ""): summons or sends for it. Returns "" or why not.
func request(id := "") -> String:
	var profile := Gear.profile_load()
	if id == "":
		id = Rules.personal_vehicle(profile)
	var why := Rules.can_request(id, state, _now(), _blocked(), profile)
	if why != "":
		_toast(why)
		return why
	if Rules.mode(id) == "summon":
		_summon(id)
	else:
		_deliver(id)
	return ""

func _car(id: String) -> Node3D:
	var v := Catalog.vehicle(id)
	var car := (load(String(v.model)) as PackedScene).instantiate() as Node3D
	street.StreetCar.face_forward(car)
	car.set_meta("car", true)
	car.set_meta("vehicle", id)
	car.set_meta("locked", false)
	car.set_meta("yours", true)
	return car

func _park(car: Node3D) -> void:
	# a parked car of the street's: a box for the walker and the camera, in the parked list (so ENTER finds it)
	car.set_meta("box_index", street.operator.obstacles.size())
	street.operator.obstacles.append(street.PARKED_BOX)
	street.parked.append(car)
	car.add_to_group("damageable_vehicles")

func _unpark(car: Node3D) -> void:
	if car == null or not is_instance_valid(car):
		return
	var bi := int(car.get_meta("box_index", -1))
	if bi >= 0 and bi < street.operator.obstacles.size():
		street.operator.obstacles[bi] = street.PARKED_BOX
	street.parked.erase(car)
	car.queue_free()

# ------------------------------------------------------------------ SUMMON: Destiny's sparrow

func _summon(id: String) -> void:
	state.last_summon = _now()
	if _summoned and is_instance_valid(_summoned):
		_unpark(_summoned)
	var op: Node3D = street.operator
	var f := Vector3(sin(op.heading), 0, cos(op.heading))
	var at: Vector3 = op.position + f * 1.2
	at.y = float(street.operator.ground_at.call(at.x, at.z))
	var car := _car(id)
	car.position = at
	car.rotation.y = op.heading + PI
	car.scale = Vector3.ONE * 0.05
	car.set_meta("summoned", true)
	street.world.add_child(car)
	_park(car)
	_summoned = car
	_transmat(at, Color(0.55, 0.85, 1.0))
	Sound.sfx("click", -4.0)
	var tw := car.create_tween()
	tw.tween_property(car, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(car) and street.driving_car == null:
			street.enter_car(car))

## the transmat: a column of light with a ring on the ground, rising and fading (half a second)
func _transmat(at: Vector3, col: Color) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 1.3
	cyl.height = 4.0
	cyl.radial_segments = 16
	beam.mesh = cyl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.75)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 3.0
	beam.material_override = m
	beam.position = at + Vector3(0, 2.0, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.world.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 4.0
	light.omni_range = 8.0
	light.position = at + Vector3(0, 1.0, 0)
	street.world.add_child(light)
	var tw := beam.create_tween().set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(0.2, 1.6, 0.2), 0.55)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(light, "light_energy", 0.0, 0.55)
	tw.chain().tween_callback(func():
		beam.queue_free()
		light.queue_free())

# ------------------------------------------------------------------ DELIVER: GTA's personal vehicle

func _deliver(id: String) -> void:
	var st := GarageState.load_or_fresh()
	var dmg := int(st.cars[id].get("damage", 0)) if st.cars.has(id) else 0
	var eta := Rules.eta(id, dmg)
	_toast(Rules.on_its_way(id, dmg))
	if dmg >= Rules.WRECKED:
		st.cars[id].damage = 0          # the mechanic's repair
		st.save()
	# the old one leaves (GTA: one personal vehicle on the street)
	if _delivered and is_instance_valid(_delivered):
		_unpark(_delivered)
	if not _delivery.is_empty() and is_instance_valid(_delivery.node):
		_delivery.node.queue_free()
	var op: Node3D = street.operator
	var side := 1.0 if op.position.x >= 0.0 else -1.0
	var lane_x: float = side * (street.ROAD_W * 0.5 - 1.4)
	# the stop: beside you at the kerb, nudged along until it clears the parked row
	var stop_z: float = op.position.z + 3.0
	for k in 12:
		var clear := true
		for p in street.parked:
			if is_instance_valid(p) and absf(p.position.x - lane_x) < 2.0 and absf(p.position.z - stop_z) < 5.5:
				clear = false
				break
		if clear:
			break
		stop_z += 6.0 * (1.0 if k % 2 == 0 else -1.0) * (k / 2 + 1)
	# it comes up the avenue from behind you, as far back as the street goes (a real drive, shortened to the ETA)
	var from_z := stop_z - 120.0
	var car := _car(id)
	car.position = Vector3(lane_x, 0.0, from_z)
	car.rotation.y = 0.0
	street.StreetCar.face_forward(car)
	street.world.add_child(car)
	_delivery = { "node": car, "from": from_z, "to": stop_z, "t": 0.0, "dur": eta, "id": id, "x": lane_x }

func _process(dt: float) -> void:
	if street == null:
		return
	# a delivery on its way: it waits out the ETA off-street, then drives the last 120 m in, slowing to stop
	if not _delivery.is_empty():
		var d: Dictionary = _delivery
		if not is_instance_valid(d.node):
			_delivery = {}
		else:
			d.t = float(d.t) + dt
			var drive := 7.0                     # seconds of the run-in
			var start := maxf(0.0, float(d.dur) - drive)
			var car: Node3D = d.node
			car.visible = float(d.t) >= start
			var k := clampf((float(d.t) - start) / drive, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - k, 2.2)      # eases off into the stop
			car.position = Vector3(float(d.x), float(street.operator.ground_at.call(float(d.x), car.position.z)), lerpf(float(d.from), float(d.to), e))
			if k >= 1.0:
				_park(car)
				_delivered = car
				_delivery = {}
				_mark(car)
				Sound.sfx("car_chirp", -4.0)
				_toast("Your %s is at the kerb" % String(Catalog.vehicle(String(d.id)).get("name", d.id)))
	# the marker goes once you're in it
	if _marker and is_instance_valid(_marker) and street.driving_car != null and street.driving_car.node == _delivered:
		_marker.queue_free()
		_marker = null
	# a summoned bike dissolves a moment after you get off it
	var driving: bool = street.driving_car != null
	if _was_driving and not driving and _summoned and is_instance_valid(_summoned):
		_dismiss_t = 2.5
	_was_driving = driving
	if _dismiss_t > 0.0:
		_dismiss_t -= dt
		if driving and street.driving_car.node == _summoned:
			_dismiss_t = -1.0
		elif _dismiss_t <= 0.0 and _summoned and is_instance_valid(_summoned):
			var at: Vector3 = _summoned.position
			_transmat(at, Color(0.55, 0.85, 1.0))
			var bike := _summoned
			_summoned = null
			var tw := bike.create_tween()
			tw.tween_property(bike, "scale", Vector3.ONE * 0.05, 0.3)
			tw.tween_callback(func(): _unpark(bike))

## a marker over the delivered car: a light pillar you can see down the street
func _mark(car: Node3D) -> void:
	if _marker and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.18
	c.bottom_radius = 0.18
	c.height = 6.0
	_marker.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.4, 0.85, 1.0, 0.45)
	_marker.material_override = m
	_marker.position = Vector3(0, 5.0, 0)
	car.add_child(_marker)
