extends Node
## Street events on the street (world/street_events.gd's rules; owner, Dec 3: "open world" → part 2). street_slice.gd
## owns one. Every EVERY seconds while you're on foot, not wanted, not racing and not in a conversation, something
## happens SPAWN_M up or down the street: a beacon and a call-out mark it, the street people (enemies.gd thug /
## brawler; the fight's two crews on their own teams, at each other's throats) or the one who needs help (a walker
## down in a cower; a crash's two cars) are put there, and the run's status shows at the top until it's done or over.
## Done pays through Progression.grant (source "event", so the daily goals, bounties and the Public Servant triumph
## see it); the scene clears a few seconds after either way.

const Events := preload("res://scripts/world/street_events.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const FLEET := "res://models/fleet/"
const CRASH_CARS := ["luxury-sedan.glb", "muscle-car.glb"]
const CLEAR_AFTER := 5.0

var slice: Node
var run: RefCounted = null          # Events.Run
var at := Vector3.ZERO
var foes: Array = []                # Enemy
var victim: RefCounted = null       # civilians.gd Walker
var props: Array = []               # Node3D (beacon, crash cars)
var next_in := Events.FIRST
var last_kind := ""
var _clear_t := -1.0
var _rng := RandomNumberGenerator.new()
var hud: Label
var paid := 0                       # Nex paid out so far (the tests)
signal ended(kind: String, result: String)

func setup(s: Node) -> void:
	slice = s
	_rng.seed = 77
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 92
	hud.offset_left = -220
	hud.offset_right = 220
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 6)
	hud.visible = false
	layer.add_child(hud)

## may something start now?
func _quiet() -> bool:
	if slice.get("controls") and bool(slice.controls.get("scripted")):
		return false          # a test driving the controls: nothing starts on its own (tests call `start`)
	if slice.get("driving_car"):
		return false
	var wv: Node = slice.get("wanted_view")
	if wv and wv.wanted.level > 0:
		return false
	var life: Node = slice.get("life")
	if life and life.has_method("busy") and life.busy():
		return false
	var npcs: Node = slice.get("npcs")
	if npcs and bool(npcs.get("busy")):
		return false
	return true

func step(dt: float) -> void:
	if _clear_t >= 0.0:
		_clear_t -= dt
		if _clear_t < 0.0:
			_clear()
		return
	if run == null:
		next_in -= dt
		if next_in <= 0.0:
			if _quiet():
				start(Events.pick(_rng, last_kind))
			else:
				next_in = 10.0
		return
	var down := 0
	for e in foes:
		if not e.target.alive():
			down += 1
	var with_them: bool = slice.operator.position.distance_to(at) < Events.HELP_M
	var r: String = run.step(dt, down, with_them)
	hud.text = run.status()
	if r != "":
		_finish(r)

## starts an event of `kind` up or down the street; false when there's no room for it
func start(kind: String) -> bool:
	var op: Vector3 = slice.operator.position
	var dist := _rng.randf_range(Events.SPAWN_M.x, Events.SPAWN_M.y)
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var span := Vector2(-1e9, 1e9)
	var life: Node = slice.get("life")
	if life and life.has_method("_span"):
		span = life._span()
	var z := op.z + dir * dist
	if z < span.x + 15.0 or z > span.y - 15.0:
		z = op.z - dir * dist
	var helping := Events.helping(kind)
	at = Vector3((6.5 if _rng.randf() < 0.5 else -6.5) if not (kind in ["crash", "fight"]) else _rng.randf_range(-2.0, 2.0), op.y, z)
	run = Events.Run.new(kind)
	last_kind = kind
	var d: Dictionary = Events.KINDS[kind]
	_beacon(Color(1.0, 0.25, 0.2) if not helping else Color(0.3, 0.9, 1.0))
	var en: Node = slice.get("enemies")
	var team := 2
	for group in d.foes:
		for i in int(group[1]):
			var p := at + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5))
			var e: RefCounted = en.spawn(String(group[0]), p, [p, p + Vector3(0, 0, 3)], team if kind == "fight" else -1)
			e.stays_down = true
			foes.append(e)
		team += 1
	if kind in ["mugging", "crash", "collapse"]:
		_victim(kind)
	if kind == "crash":
		_crash_cars()
	hud.visible = true
	hud.text = run.status()
	if slice.get("controls") and slice.controls:
		slice.controls.toast(String(d.line))
	Sound.sfx("buzzer", -10.0)
	return true

## the nearest walker becomes the one in trouble: down in a cower where it's happening
func _victim(kind: String) -> void:
	var civ: Node = slice.get("civilians")
	if civ == null:
		return
	var best: RefCounted = null
	var bd := INF
	for w in civ.walkers:
		if not w.mover.visible:
			continue
		var dd: float = w.mover.position.distance_to(at)
		if dd < bd:
			bd = dd
			best = w
	if best == null:
		return
	victim = best
	best.mover.position = at + Vector3(0.0 if kind != "mugging" else 1.2, 0, 0)
	civ._begin(best, "cower", float(run.left) + 10.0, at + Vector3(0, 0, 2))

func _crash_cars() -> void:
	for i in 2:
		var f := FLEET + String(CRASH_CARS[i])
		if not ResourceLoader.exists(f):
			continue
		var car: Node3D = (load(f) as PackedScene).instantiate()
		car.position = at + Vector3(-2.2 if i == 0 else 2.0, 0, -2.5 if i == 0 else 2.0)
		car.rotation.y = 0.5 if i == 0 else 2.4
		slice.world.add_child(car)
		props.append(car)

func _beacon(c: Color) -> void:
	var b := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.5
	cyl.height = 40.0
	b.mesh = cyl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, 0.28)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.material_override = m
	b.position = at + Vector3(0, 20.0, 0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slice.world.add_child(b)
	props.insert(0, b)

func _finish(r: String) -> void:
	var d: Dictionary = Events.KINDS[run.kind]
	var line := String(d.fail)
	if r == "done":
		var p := Gear.profile_load()
		var res := Progression.grant(p, "event", int(d.nex), int(d.xp), String(d.title))
		Gear.profile_save(p)
		paid += int(d.nex)
		line = "%s  +%d Nex" % [String(d.done), int(d.nex)]
		for l in res.get("lines", []):
			if String(l).begins_with("TRIUMPH") or String(l).begins_with("LEVEL") or String(l).begins_with("SEASON"):
				line += "\n" + String(l)
		Sound.sfx("confirm", -4.0)
	if slice.get("controls") and slice.controls:
		slice.controls.toast(line)
	hud.text = ("%s · DONE" if r == "done" else "%s · OVER") % String(d.title)
	ended.emit(run.kind, r)
	_clear_t = CLEAR_AFTER

func _clear() -> void:
	var en: Node = slice.get("enemies")
	for e in foes:
		if en:
			en.remove(e)
	foes = []
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props = []
	if victim and slice.get("civilians"):
		victim.act_t = 0.0
	victim = null
	run = null
	hud.visible = false
	_clear_t = -1.0
	next_in = _rng.randf_range(Events.EVERY.x, Events.EVERY.y)
