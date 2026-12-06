extends Node
## Traffic weaving on the street (driving/weaving.gd's rules; owner, Dec 5 list). street_slice.gd owns one and steps it
## while you drive: your car's box against every lane car's, the near misses and the chain on a HUD line, the banked
## chain paid in Nex. `clipped(car, speed_was)` is called when the car hit something: if it was a lane car the chain is
## lost and, at speed, the hit spins you out and stops the other car dead — a sloppy line costs you.

const Weave := preload("res://scripts/driving/weaving.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const SPIN_SPEED := 10.0          # m/s: a clip under this is a scrape, over it a spin-out
const TOUCH := 0.6                # m: a hit this near a lane car was that car

var slice: Node
var rules := Weave.new()
var hud: Label
var log_lines: Array = []         # every event's line (the tests)
var _hud_t := 0.0

func setup(s: Node) -> void:
	slice = s
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 176
	hud.offset_left = -260
	hud.offset_right = 260
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 7)
	hud.visible = false
	layer.add_child(hud)

func _traffic() -> Array:
	var tr: Node = slice.get("traffic")
	if tr == null or bool(tr.get("closed")):
		return []
	var out: Array = []
	for i in tr.cars.size():
		var c: Variant = tr.cars[i]
		var n: Node3D = c.sc.node
		if not n.visible or float(c.wreck) > 0.0:
			continue
		out.append({ "id": i, "box": c.sc.box(), "vz": float(c.dir) * float(c.sc.speed), "car": c })
	return out

func step(dt: float) -> void:
	var car: RefCounted = slice.get("driving_car")
	if car == null:
		if rules.chain > 0:
			_show(rules.bank())
		return
	var vz: float = (car.forward() as Vector3).z * float(car.speed)
	for ev: Dictionary in rules.step(dt, car.box(), float(car.speed), vz, _traffic()):
		_show(ev)
	_hud_t -= dt
	if rules.chain > 0:
		hud.visible = true
		hud.text = "WEAVE ×%d  ·  %d  ·  x%.2f" % [rules.chain, rules.points, rules.mult()]
	elif _hud_t <= 0.0:
		hud.visible = false

## the car hit something this frame: was it a lane car?
func clipped(car: RefCounted, speed_was: float) -> bool:
	var me: AABB = car.box()
	var hit: Dictionary = {}
	for o: Dictionary in _traffic():
		if Weave.gap(me, o.box) <= TOUCH:
			hit = o
			break
	if hit.is_empty():
		return false
	_show(rules.clip())
	if speed_was >= SPIN_SPEED:
		# the spin: away from the car you clipped, harder the faster you were going; most of the speed gone
		var other: Vector3 = (hit.box as AABB).get_center()
		var side := signf(car.node.position.x - other.x)
		if side == 0.0:
			side = 1.0
		car.node.rotation.y += side * clampf(speed_was / 35.0, 0.35, 1.2)
		car.speed = float(car.speed) * 0.4
		if car.has_method("jolt"):
			car.jolt(clampf(speed_was / 30.0, 0.3, 1.0))
		var tc: Variant = hit.car
		tc.sc.speed = 0.0
		(tc.sc.node as Node3D).rotation.y += -side * 0.25
		Sound.sfx("debris", -3.0)
	return true

func _show(ev: Dictionary) -> void:
	log_lines.append(String(ev.line))
	match String(ev.kind):
		"near":
			Sound.sfx("swing", -6.0)
			hud.visible = true
			hud.text = "%s  ·  ×%d" % [String(ev.line), rules.chain]
			_hud_t = 1.2
		"bank":
			if int(ev.nex) > 0:
				var p := Gear.profile_load()
				p.nex = int(p.get("nex", 0)) + int(ev.nex)
				Gear.profile_save(p)
				Sound.sfx("confirm", -4.0)
			hud.visible = true
			hud.text = String(ev.line)
			_hud_t = 2.5
		"clip":
			hud.visible = true
			hud.text = String(ev.line)
			_hud_t = 2.0
	var ctl: Variant = slice.get("controls")
	if ctl and String(ev.kind) != "near":
		ctl.toast(String(ev.line))
