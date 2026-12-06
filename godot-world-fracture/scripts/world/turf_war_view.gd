extends Node
## The turf war on the street (world/turf_war.gd's rules; owner, Dec 3: "open world" → part 4). street_slice.gd owns
## one. The war moves on in real time (`tick` on arrival and every TICK_CHECK s after; the news is toasted); each
## district's holder flies its colours on banners at the district's edge on both sidewalks; walking into a district says
## whose it is; walking into a CONTESTED one starts the battle: the holders and the attackers in squads of SQUAD (POOL
## each, reinforcements walking in as they fall) at each other in the road, your side (turf_war.gd `side_of`) on your team
## beside you; the side left standing takes it and the banners change. Walk well away and the fight goes on without you.

const War := preload("res://scripts/world/turf_war.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")

const TICK_CHECK := 30.0
const SQUAD := 3
const POOL := 6
const LEAVE_M := 140.0
const REINFORCE_S := 2.5
const CLEAR_AFTER := 5.0

var slice: Node
var style := ""
var here := ""                    # the district the operator is in
var banners: Array = []           # [{dname, mats: [StandardMaterial3D]}]
var battle := {}                  # {district, center, sides: {id: {team, left, units: []}}, over, t}
var _check := 0.0
var _clear_t := -1.0
var hud: Label
var news: Array = []              # every line said (the tests)

func setup(s: Node) -> void:
	slice = s
	style = String(slice.get("style"))
	if not War.DISTRICTS.has(style):
		style = ""
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 140
	hud.offset_left = -260
	hud.offset_right = 260
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_color", Color(1.0, 0.6, 0.4))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 6)
	hud.visible = false
	layer.add_child(hud)
	_build_banners()
	war_tick()

func _span() -> Vector2:
	var d: Variant = slice.get("district")
	return d.span() if d else Vector2(-float(slice.LENGTH) * 0.5, float(slice.LENGTH) * 0.5)

func _profile_do(f: Callable) -> Variant:
	var p := Gear.profile_load()
	var r: Variant = f.call(p)
	Gear.profile_save(p)
	return r

## the war moves on: news toasted (the first and how many more), banners recoloured
func war_tick(now := -1) -> Array:
	if style == "":
		return []
	var t := now if now >= 0 else int(Time.get_unix_time_from_system())
	var lines: Array = _profile_do(func(p: Dictionary) -> Array: return War.tick(p, style, t))
	if not lines.is_empty():
		_say("TURF WAR · " + String(lines.back()) + ("  (+%d more)" % (lines.size() - 1) if lines.size() > 1 else ""))
		news.append_array(lines)
		_paint_banners()
	return lines

func _say(line: String) -> void:
	news.append(line)
	if slice.get("controls") and slice.controls:
		slice.controls.toast(line)

func step(dt: float) -> void:
	if style == "":
		return
	_check += dt
	if _check >= TICK_CHECK:
		_check = 0.0
		war_tick()
	var op: Vector3 = slice.operator.position if not slice.get("driving_car") else slice.driving_car.node.position
	var now_in := War.district_at(style, _span(), op.z)
	if now_in != here:
		here = now_in
		var d: Dictionary = War.state(Gear.profile_load(), style).districts[here]
		_say("%s — held by %s%s" % [here.to_upper(), War.side_name(String(d.owner)),
			("  ·  CONTESTED by %s" % War.side_name(String(d.attacker))) if bool(d.contested) else ""])
	if _clear_t >= 0.0:
		_clear_t -= dt
		if _clear_t < 0.0:
			_clear_battle()
		return
	if battle.is_empty():
		var d2: Dictionary = War.state(Gear.profile_load(), style).districts[here]
		if bool(d2.contested) and _quiet():
			start_battle(here)
		return
	_step_battle(dt, op)

func _quiet() -> bool:
	if slice.get("controls") and bool(slice.controls.get("scripted")):
		return false
	if slice.get("driving_car"):
		return false
	var life: Node = slice.get("life")
	return not (life and life.has_method("busy") and life.busy())

# --------------------------------------------------------------------------------------------- the battle
func start_battle(dname: String) -> bool:
	var d: Dictionary = War.state(Gear.profile_load(), style).districts[dname]
	var owner := String(d.owner)
	var attacker := String(d.attacker) if String(d.attacker) != "" else ("fdi" if owner != "fdi" else "free")
	var en: Node = slice.get("enemies")
	if en == null:
		return false
	var mine := War.side_of(Gear.profile_load())
	var zs := War.district_span(style, _span(), dname)
	var op: Vector3 = slice.operator.position
	var center := Vector3(0, 0, clampf(op.z + 30.0 * (1.0 if op.z < (zs.x + zs.y) * 0.5 else -1.0), zs.x + 10.0, zs.y - 10.0))
	battle = { "district": dname, "center": center, "over": "", "t": 0.0, "sides": {} }
	var other_team := 2
	for side in [owner, attacker]:
		var team: int = int(en.operator_team) if side == mine else other_team
		if side != mine:
			other_team += 1
		battle.sides[side] = { "team": team, "left": POOL, "units": [], "end": 1.0 if side == owner else -1.0 }
	for side in battle.sides:
		for i in SQUAD:
			_reinforce(String(side))
	hud.visible = true
	_say("TURF WAR · %s: %s defends against %s%s" % [dname.to_upper(), War.side_name(owner), War.side_name(attacker),
		("  ·  you fight for %s" % War.side_name(mine)) if mine in [owner, attacker] else "  ·  stay clear, or pick them off"])
	Sound.sfx("buzzer", -6.0)
	return true

func _reinforce(side: String) -> void:
	var s: Dictionary = battle.sides[side]
	if int(s.left) <= 0:
		return
	s.left = int(s.left) - 1
	var en: Node = slice.enemies
	var c: Vector3 = battle.center
	var at := c + Vector3(randf_range(-6.0, 6.0), 0, float(s.end) * randf_range(14.0, 20.0))
	var type := String(War.SIDES[side].unit)
	var e: RefCounted = en.spawn(type, at, [at, c], int(s.team))
	e.stays_down = true
	if int(s.team) != int(en.operator_team) and en.has_method("_tint"):
		en._tint(e, War.SIDES[side].color, 0.45)
	(s.units as Array).append(e)

func _alive(side: String) -> int:
	var n := 0
	for e in battle.sides[side].units:
		if e.target.alive():
			n += 1
	return n

func _step_battle(dt: float, op: Vector3) -> void:
	battle.t = float(battle.t) + dt
	if op.distance_to(battle.center) > LEAVE_M:
		_say("You left the fight in %s — it goes on without you." % String(battle.district))
		_clear_battle()
		return
	var standing: Array = []
	var parts: Array = []
	for side in battle.sides:
		var a := _alive(String(side))
		var sd: Dictionary = battle.sides[side]
		sd.cool = float(sd.get("cool", 0.0)) - dt
		if a < SQUAD and int(sd.left) > 0 and float(sd.cool) <= 0.0:
			sd.cool = REINFORCE_S          # the next one walks in a beat later
			_reinforce(String(side))
			a = _alive(String(side))
		var total := a + int(battle.sides[side].left)
		parts.append("%s %d" % [War.side_name(String(side)), total])
		if total > 0:
			standing.append(String(side))
	hud.text = "TURF WAR · %s · %s" % [String(battle.district).to_upper(), " vs ".join(parts)]
	if standing.size() <= 1:
		var winner := String(standing[0]) if standing.size() == 1 else String(battle.sides.keys()[0])
		var dname := String(battle.district)
		var r: Dictionary = _profile_do(func(p: Dictionary) -> Dictionary: return War.settle(p, style, dname, winner))
		_say("TURF WAR · " + String(r.line))
		battle.over = winner
		_paint_banners()
		if int(r.nex) > 0:
			Sound.sfx("confirm", -3.0)
		_clear_t = CLEAR_AFTER

func _clear_battle() -> void:
	var en: Node = slice.get("enemies")
	for side in battle.get("sides", {}):
		for e in battle.sides[side].units:
			if en:
				en.remove(e)
	battle = {}
	_clear_t = -1.0
	if hud:
		hud.visible = false

# --------------------------------------------------------------------------------------------- the banners
func _build_banners() -> void:
	var span := _span()
	var half := float(slice.ROAD_W) * 0.5
	for dname in War.districts(style):
		var zs := War.district_span(style, span, String(dname))
		var mats: Array = []
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.06
			cm.height = 6.0
			pole.mesh = cm
			pole.position = Vector3(side * (half + 0.6), 3.0, zs.x + 4.0)
			slice.world.add_child(pole)
			var flag := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(1.6, 2.4)
			flag.mesh = qm
			var m := StandardMaterial3D.new()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.emission_enabled = true
			flag.material_override = m
			flag.position = Vector3(side * -0.85, 1.6, 0)
			flag.rotation.y = PI * 0.5
			pole.add_child(flag)
			var tag := Label3D.new()
			tag.font_size = 40
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.position = Vector3(0, 3.4, 0)
			pole.add_child(tag)
			mats.append([m, tag])
		banners.append({ "dname": String(dname), "mats": mats })
	_paint_banners()

func _paint_banners() -> void:
	var w := War.state(Gear.profile_load(), style)
	for b in banners:
		var d: Dictionary = w.districts[b.dname]
		var c: Color = War.SIDES.get(String(d.owner), War.SIDES.fdi).color
		for pair in b.mats:
			var m: StandardMaterial3D = pair[0]
			m.albedo_color = c
			m.emission = c * 0.6
			(pair[1] as Label3D).text = "%s · %s%s" % [String(b.dname).to_upper(), War.side_name(String(d.owner)), "  ⚔" if bool(d.contested) else ""]
			(pair[1] as Label3D).modulate = c
