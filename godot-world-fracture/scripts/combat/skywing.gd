extends Node3D
## The flight suit — the Skywing (owner, Jan 2 11:24 "Warframe": Warframe's Archwing, our names). Built once in the
## foundry (foundry.gd bp-skywing → profile.skywing); then Y on the desk / FLY on the phone puts it on or takes it
## off, anywhere on foot in a fight. Flying is the player body's (operator_player.gd flying: where you look, no
## gravity, on an energy meter that refills on the ground); this adds the wings on the back, the thrust light and
## sound, the meter, and the button. Stepped by gunplay.gd.
const Sound := preload("res://scripts/audio/sound.gd")
const KEY := KEY_Y

var gunplay: Node3D
var owned := false
var wings: Node3D = null
var button: Button = null
var meter: ProgressBar = null
var toggles := 0               # (tests)
var _key_was := false
var _hum := 0.0

static func owns(p: Dictionary) -> bool:
	return bool(p.get("skywing", false))

func setup(g: Node3D, p: Dictionary) -> void:
	gunplay = g
	owned = owns(p)

func _controls() -> Node:
	var c: Node = gunplay.controls
	if c == null and gunplay.is_inside_tree():
		c = gunplay.get_tree().get_first_node_in_group("touch_controls")
	return c

## the suit on or off (the key, the button, the tests): true when now flying
func toggle() -> bool:
	var p: Node3D = gunplay.player
	if not owned or p == null or not p.has_method("toggle_fly"):
		return false
	var on: bool = p.toggle_fly()
	toggles += 1
	Sound.sfx("shield" if on else "land", -6.0, 0.05)
	var c := _controls()
	if on and c and c.has_method("toast") and toggles == 1:
		c.toast("SKYWING — fly where you look · JUMP climbs · CROUCH dives · RUN boosts")
	return on

func step(dt: float) -> void:
	if not owned:
		return
	var p: Node3D = gunplay.player
	if p == null:
		return
	var c := _controls()
	var on_foot := c == null or c.get("mode") == null or String(c.mode) == "foot"
	if not on_foot and bool(p.get("flying")):
		p.flying = false
	var scripted := c != null and bool(c.get("scripted"))
	if not scripted and on_foot:
		var down := Input.is_physical_key_pressed(KEY)
		if down and not _key_was:
			toggle()
		_key_was = down
	if c and button == null and c is Control:
		_build_ui(c)
	var flying := bool(p.get("flying"))
	_wings(p, flying, dt)
	if meter:
		meter.visible = on_foot and (flying or float(p.fly_energy) < 99.0)
		meter.value = float(p.fly_energy)
	if button:
		button.visible = on_foot
		button.text = "LAND" if flying else "FLY"
	if flying:
		_hum -= dt
		if _hum <= 0.0:
			_hum = 0.6
			Sound.sfx("jet" if ResourceLoader.exists("res://audio/sfx/jet.wav") else "shield", -22.0, 0.1)

func _wings(p: Node3D, flying: bool, dt: float) -> void:
	if wings == null:
		wings = Node3D.new()
		wings.name = "Skywing"
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.22, 0.26)
		mat.metallic = 0.7
		mat.roughness = 0.35
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(0.45, 0.85, 1.0)
		for sx in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(1.5, 0.05, 0.55)
			w.mesh = pm
			w.material_override = mat
			w.position = Vector3(sx * 0.75, 0.0, 0.0)
			w.rotation = Vector3(0, 0, sx * 0.25)
			wings.add_child(w)
			var edge := MeshInstance3D.new()
			var em := BoxMesh.new()
			em.size = Vector3(1.4, 0.03, 0.04)
			edge.mesh = em
			edge.material_override = glow
			edge.position = Vector3(sx * 0.75, 0.03, 0.26)
			edge.rotation = Vector3(0, 0, sx * 0.25)
			wings.add_child(edge)
		var pack := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.36, 0.5, 0.18)
		pack.mesh = bm
		pack.material_override = mat
		wings.add_child(pack)
		var l := OmniLight3D.new()
		l.name = "Thrust"
		l.light_color = Color(0.45, 0.85, 1.0)
		l.light_energy = 0.0
		l.omni_range = 4.0
		l.position = Vector3(0, -0.4, 0.2)
		wings.add_child(l)
		add_child(wings)
	wings.visible = flying or wings.scale.x > 0.05
	var k := clampf(wings.scale.x + (dt * 4.0 if flying else -dt * 4.0), 0.01, 1.0)
	wings.scale = Vector3(k, 1.0, 1.0)
	var back: Vector3 = p.global_transform.basis.z
	var yaw := float(p.get("heading")) if p.get("heading") != null else 0.0
	wings.global_position = p.global_position + Vector3(0, 1.35, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 0.18 * (1.0 if back != Vector3.ZERO else 1.0)
	wings.rotation = Vector3(0, yaw, 0)
	(wings.get_node("Thrust") as OmniLight3D).light_energy = 2.5 if flying else 0.0

func _build_ui(c: Node) -> void:
	meter = ProgressBar.new()
	meter.name = "SkywingMeter"
	meter.show_percentage = false
	meter.max_value = 100.0
	meter.custom_minimum_size = Vector2(160, 8)
	meter.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	meter.position = Vector2(-80, -150)
	meter.visible = false
	(c as Node).add_child(meter)
	if not bool(c.get("touch_ui")):
		button = null
		return
	button = Button.new()
	button.name = "SkywingFly"
	button.text = "FLY"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(86, 52)
	button.add_theme_font_size_override("font_size", 15)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = Vector2(-474, -300)
	button.modulate = Color(1, 1, 1, 0.85)
	button.pressed.connect(func() -> void: toggle())
	(c as Node).add_child(button)
