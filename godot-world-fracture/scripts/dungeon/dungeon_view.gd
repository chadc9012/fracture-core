extends Control
## A dungeon run (owner, Nov 28: "Start working on the dungeons" — src/game/dungeons.ts is the design): the set from
## dungeon_sets.gd, the operator on foot with its guns, the stage's objective and its enemies. First stage built:
## Sunken Arcology Vaults · Burial Gates — seal the three flood gates (stand at each console for SEAL_T seconds) before
## the sand pressure reaches 100 %, with raiders coming up the causeway; then the Burial Gate opens and the stage clears
## at its foot. A full pressure gauge buries the causeway: the stage restarts.
signal closed

const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Phone := preload("res://scripts/phone.gd")

const DUNGEON := "Sunken Arcology Vaults"
## the dungeon's stages in order (src/game/dungeons.ts arcology_vaults): set, name, kind of objective, pay
const STAGES := [
	{ "set": "burial_gates", "name": "Burial Gates", "kind": "gates", "nex": 300, "xp": 600 },
	{ "set": "memory_stacks", "name": "Archive Corridors", "kind": "groups", "nex": 350, "xp": 700 },
	{ "set": "synthesis_reservoir", "name": "Data Flood Chambers", "kind": "nodes", "nex": 400, "xp": 800 },
]
const SYNC_T := 8.0          # seconds at the right node to synchronise it
const FALSE_T := 1.5         # seconds at the wrong node before the false sequence surges the flood
const FLOOD_T := 210.0       # seconds for the data flood to rise from 0 to 100 %
const VENT_T := 2.0          # seconds on the vent to open it
const VENT_COOL := 25.0
const VENT_RELIEF := 25.0
const FLOOD_DPS := 6.0       # hull a second standing in the data
const GROUP_TYPES := [["raider", "brute", "scout"], ["raider", "marksman", "scout", "brute"], ["brute", "raider", "elite"], ["elite", "marksman", "brute", "raider"]]
const RELAY_T := 6.0         # seconds on the memory relay to secure it
const SEAL_T := 3.0          # seconds at a console to seal its gate
const SEAL_R := 2.4          # how close counts as at the console
const PRESSURE_T := 170.0    # seconds for the sand pressure to go from 0 to 100 % with no gate sealed
const SEAL_RELIEF := 18.0    # % the pressure drops when a gate is sealed
const WAVE_T := 15.0
const MAX_HOSTILE := 5
## the stage to start at (tests and checkpoints)
var stage := 0

## tests and shots: the operator can't go down
var autopilot := false

var world: Node3D
var cam: Camera3D
var controls: Control
var operator: Node3D
var gunplay: Node3D
var enemies: Node3D
var obstacles: Array[AABB] = []
var set_d := {}
var gates: Array = []          # [{gate, console, sealed, t}]
var groups: Array = []         # [{at, spawned: [Enemy], done, shutter}]
var relay_t := 0.0
var _relay_on := false
var nodes: Array = []          # [{at, synced, t, false_t, …set's node}]
var order: Array = []          # the sequence the nodes must be synced in
var vent_t := 0.0
var vent_cool := 0.0
var pressure := 0.0            # %
var cleared := false
var failed := false
var _wave_t := 4.0
var _respawn_t := 0.0
var _end_t := 0.0
var _rng := RandomNumberGenerator.new()
var _title: Label
var _objective: Label
var _gauge_back: ColorRect
var _gauge: ColorRect
var _gauge_label: Label
var _seal_label: Label

func _ready() -> void:
	_rng.seed = 911
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	Phone.fit_viewport(vp)
	world = Node3D.new()
	vp.add_child(world)
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.08
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true
	_build()
	controls = TouchControls.new()
	add_child(controls)
	operator = Player.new()
	world.add_child(operator)
	operator.bounds = set_d.bounds
	operator.ground_at = _ground_at
	operator.obstacles = obstacles
	operator.position = set_d.spawn
	operator.heading = PI
	operator.civilian = false
	operator.build()
	operator.attach_camera(cam)
	gunplay = Gunplay.new()
	world.add_child(gunplay)
	gunplay.setup(operator, operator.obstacles)
	enemies = Enemies.new()
	world.add_child(enemies)
	enemies.setup(operator, gunplay)
	enemies.operator_down.connect(_on_operator_down)
	var gear := Gear.load_save()
	gunplay.set_loadout(Gear.loadout(gear))
	var profile := Gear.profile_load()
	enemies.level = Progression.level_for(int(profile.get("xp", 0)))
	enemies.hull_max = Enemies.HULL_MAX + Gear.hull_bonus(gear) + Progression.hull_bonus(profile)
	enemies.hull = enemies.hull_max
	OutfitLook.apply(operator.rig, Gear.outfit(str(gear.get("outfit", ""))))
	_hud()
	_intro()

func _st() -> Dictionary:
	return STAGES[stage]

func _intro() -> void:
	match String(_st().kind):
		"gates":
			controls.toast("%s · %s — seal the three flood gates before the sand buries the causeway" % [DUNGEON, _st().name])
		"groups":
			controls.toast("%s · %s — clear the defenders down the stacks and secure the memory relay" % [DUNGEON, _st().name])
		"nodes":
			controls.toast("%s · %s — synchronise the three nodes in the lit order; vent the flood at the centre" % [DUNGEON, _st().name])

func _build() -> void:
	if set_d.has("root"):
		(set_d.root as Node).queue_free()
	for n in world.get_children():
		if n is WorldEnvironment:
			n.queue_free()
	set_d = Sets.build(String(_st().set), world)
	Sets.environment(world, set_d.env)
	obstacles.assign(set_d.boxes)
	gates.clear()
	for g in set_d.get("gates", []):
		var ring: MeshInstance3D = (g.gate as Node3D).get_node("Ring")
		gates.append({ "gate": g.gate, "ring": ring, "console": g.console, "sealed": false, "t": 0.0 })
	groups.clear()
	var sh: Array = set_d.get("shutters", [])
	for i in set_d.get("groups", []).size():
		groups.append({ "at": set_d.groups[i], "spawned": [], "woke": false, "done": false, "shutter": sh[i] if i < sh.size() else {}, "box": -1 })
	relay_t = 0.0
	_relay_on = false
	nodes.clear()
	for nd in set_d.get("nodes", []):
		var d: Dictionary = (nd as Dictionary).duplicate()
		d.synced = false
		d.t = 0.0
		d.false_t = 0.0
		nodes.append(d)
	order = [0, 1, 2]
	order.shuffle()
	vent_t = 0.0
	vent_cool = 0.0
	_light_nodes()
	pressure = 0.0
	_wave_t = 4.0

func _ground_at(x: float, z: float) -> float:
	if set_d.has("ground"):
		return (set_d.ground as Callable).call(x, z)
	for r: Rect2 in set_d.floors:
		if r.has_point(Vector2(x, z)):
			return float(set_d.floor)
	return float(set_d.sea)

# --------------------------------------------------------------------------------------------- the stage
func sealed_count() -> int:
	var n := 0
	for g in gates:
		if g.sealed:
			n += 1
	return n

func _step_stage(dt: float) -> void:
	if cleared or failed:
		return
	if String(_st().kind) == "groups":
		_step_groups(dt)
		return
	if String(_st().kind) == "nodes":
		_step_nodes(dt)
		return
	var open := sealed_count() == gates.size()
	if not open:
		# the sand rises slower with each gate shut
		pressure = minf(100.0, pressure + dt * 100.0 / PRESSURE_T * (1.0 - 0.25 * sealed_count()))
		if pressure >= 100.0:
			_fail()
			return
	var at_console := ""
	for g in gates:
		if g.sealed:
			continue
		var d := Vector2(operator.position.x - g.console.x, operator.position.z - g.console.z).length()
		if d <= SEAL_R and enemies.down <= 0.0:
			g.t += dt
			at_console = "SEALING FLOOD GATE · %d %%" % int(100.0 * g.t / SEAL_T)
			if g.t >= SEAL_T:
				_seal(g)
		else:
			g.t = maxf(0.0, g.t - dt * 0.5)
	_seal_label.text = at_console
	if open:
		var end: Vector3 = set_d.end
		if Vector2(operator.position.x - end.x, operator.position.z - end.z).length() < 4.0:
			_clear()
	# raiders up the causeway, more as the pressure rises
	_wave_t -= dt
	if _wave_t <= 0.0:
		_wave_t = WAVE_T * (1.0 - pressure / 250.0)
		var n := 2 if pressure < 50.0 else 3
		for i in n:
			if _hostiles() >= MAX_HOSTILE:
				break
			var at := Vector3(_rng.randf_range(-3.0, 3.0), 0.0, -56.0 + _rng.randf_range(-2.0, 2.0))
			_spawn("raider" if _rng.randf() < 0.6 else "scout", at, [], 0)

## Archive Corridors: each defender line wakes as you come within 12 m (an ambush drops the shutter behind you until it
## is cleared); with all four down, hold the memory relay for RELAY_T while the last wave comes. The sand keeps rising.
func _step_groups(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / (PRESSURE_T * 1.6))
	if pressure >= 100.0:
		_fail()
		return
	for i in groups.size():
		var g: Dictionary = groups[i]
		if g.done:
			continue
		if not g.woke:
			if operator.position.z < (g.at as Vector3).z + 12.0:
				_wake(i)
			continue
		var alive := 0
		for e in g.spawned:
			if e.target.alive() and not e.has_meta("gone"):
				alive += 1
		if alive == 0:
			g.done = true
			_lift_shutter(g)
			var left := groups.size() - groups_done()
			controls.toast(("Defenders cleared · %d lines to go" % left) if left > 0 else "The stacks are clear · secure the memory relay")
			_refresh()
	if groups_done() < groups.size():
		return
	var relay: Vector3 = set_d.relay
	var near := Vector2(operator.position.x - relay.x, operator.position.z - relay.z).length() < 3.2
	if near and not _relay_on:
		_relay_on = true
		for t in ["elite", "raider", "raider"]:
			_spawn(t, relay + Vector3(_rng.randf_range(-4.0, 4.0), 0, 14.0 + _rng.randf_range(0.0, 6.0)), [], 0)
	if near and enemies.down <= 0.0:
		relay_t += dt
	else:
		relay_t = maxf(0.0, relay_t - dt * 0.5)
	_seal_label.text = ("SECURING THE RELAY · %d %%" % int(100.0 * relay_t / RELAY_T)) if relay_t > 0.0 else ""
	if relay_t >= RELAY_T:
		(set_d.root.get_node("RelayCore") as MeshInstance3D).material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 4.0)
		_clear()

## a dungeon's enemies stay down when beaten (no standing back up) and hunt you when they lose sight
func _spawn(type: String, at: Vector3, beat: Array = [], team := 0):
	var e = enemies.spawn(type, at, beat, team)
	e.stays_down = true
	return e

## Data Flood Chambers: the nodes must be synchronised in the order the lit one shows (standing at it SYNC_T while a
## suppressor pair comes, an adaptive elite after the second); standing at another one surges the flood (the false
## sequence). The flood rises the whole time and lifts the water; the vent in the middle drains it, then cools.
func _step_nodes(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / FLOOD_T)
	var flood: MeshInstance3D = set_d.flood
	flood.position.y = lerpf(-0.9, -0.12, pressure / 100.0)
	if pressure >= 100.0:
		_fail()
		return
	if operator.position.y < -0.4 and not autopilot:
		enemies.hull = maxf(0.0, enemies.hull - FLOOD_DPS * dt)     # the data burns
	var next := next_node()
	var line := ""
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		if nd.synced:
			continue
		var at: Vector3 = nd.at
		var on: bool = Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 3.2 and enemies.down <= 0.0
		if i == next:
			if on:
				if nd.t <= 0.0:
					for t in ["marksman", "marksman"] + (["elite"] if nodes_synced() == 1 else []):
						# they come up the spokes and the ring toward the node
						var a := _rng.randf() * TAU
						_spawn(String(t), Vector3(sin(a), 0, cos(a)) * 23.0)
				nd.t += dt
				line = "SYNCHRONISING NODE · %d %%" % int(100.0 * nd.t / SYNC_T)
				if nd.t >= SYNC_T:
					_sync(i)
			else:
				nd.t = maxf(0.0, nd.t - dt * 0.3)
		elif on:
			nd.false_t += dt
			line = "WRONG NODE"
			if nd.false_t >= FALSE_T:
				nd.false_t = 0.0
				pressure = minf(100.0, pressure + 15.0)
				controls.toast("FALSE SEQUENCE · the flood surges")
		else:
			nd.false_t = 0.0
	# the vent
	vent_cool = maxf(0.0, vent_cool - dt)
	var vent: Vector3 = set_d.vent
	var at_vent := Vector2(operator.position.x - vent.x, operator.position.z - vent.z).length() < 3.0
	if at_vent and vent_cool <= 0.0:
		vent_t += dt
		line = "OPENING THE VENT · %d %%" % int(100.0 * vent_t / VENT_T)
		if vent_t >= VENT_T:
			vent_t = 0.0
			vent_cool = VENT_COOL
			pressure = maxf(0.0, pressure - VENT_RELIEF)
			controls.toast("Pressure vented · the flood drops")
	else:
		vent_t = 0.0
	var vr: MeshInstance3D = set_d.root.get_node("VentRing")
	vr.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 2.6) if vent_cool <= 0.0 else Kit.glyph(Color(0.3, 0.32, 0.4), 0.6)
	_seal_label.text = line
	if nodes_synced() == nodes.size():
		_clear()

func next_node() -> int:
	if nodes.size() != order.size():
		return -1
	for i in order:
		if not nodes[i].synced:
			return int(i)
	return -1

func nodes_synced() -> int:
	var n := 0
	for nd in nodes:
		if nd.synced:
			n += 1
	return n

func _sync(i: int) -> void:
	nodes[i].synced = true
	pressure = maxf(0.0, pressure - 10.0)
	var left := nodes.size() - nodes_synced()
	controls.toast(("Node synchronised · %d to go" % left) if left > 0 else "All three nodes in sync")
	_light_nodes()
	_refresh()

## synced nodes burn cyan, the next one in the sequence pulses white-gold, the rest are dim amber
func _light_nodes() -> void:
	var next := next_node()
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		var col := Color(1.0, 0.55, 0.2)
		var p := 1.2
		if nd.synced:
			col = Color(0.35, 0.85, 1.0)
			p = 3.4
		elif i == next:
			col = Color(1.0, 0.9, 0.65)
			p = 4.0
		var m := Kit.glyph(col, p)
		(nd.core as MeshInstance3D).material_override = m
		for r in nd.rings:
			(r as MeshInstance3D).material_override = m
		(nd.light as OmniLight3D).light_color = col

func groups_done() -> int:
	var n := 0
	for g in groups:
		if g.done:
			n += 1
	return n

func _wake(i: int) -> void:
	var g: Dictionary = groups[i]
	g.woke = true
	var at: Vector3 = g.at
	var types: Array = GROUP_TYPES[i % GROUP_TYPES.size()]
	for k in types.size():
		var e = _spawn(String(types[k]), at + Vector3((k - types.size() * 0.5) * 1.8, 0, -_rng.randf_range(2.0, 7.0)), [], 0)
		g.spawned.append(e)
	if i > 0 and not (g.shutter as Dictionary).is_empty():
		_drop_shutter(g)
		controls.toast("AMBUSH · the shutter drops behind you")

## the shutter behind the line drops to the floor (a wall in the aisle) until the line is cleared
func _drop_shutter(g: Dictionary) -> void:
	var sh: Dictionary = g.shutter
	var node: Node3D = sh.node
	var z: float = sh.z + 14.0
	node.position.z = z
	var tw := create_tween()
	tw.tween_property(node, "position:y", 3.5, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	obstacles.append(AABB(Vector3(-3.3, 0, z - 0.45), Vector3(6.6, 7.0, 0.9)))
	g.box = obstacles.size() - 1

func _lift_shutter(g: Dictionary) -> void:
	if int(g.box) < 0:
		return
	obstacles[int(g.box)] = AABB(Vector3(0, -500, 0), Vector3(0.1, 0.1, 0.1))   # parked, never removed (indexes hold)
	var node: Node3D = (g.shutter as Dictionary).node
	create_tween().tween_property(node, "position:y", 17.5, 1.2)
	g.box = -1

func _seal(g: Dictionary) -> void:
	g.sealed = true
	g.ring.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 3.2)
	pressure = maxf(0.0, pressure - SEAL_RELIEF)
	var left := gates.size() - sealed_count()
	if left > 0:
		controls.toast("Flood gate sealed · %d to go" % left)
		# a brute comes for the next console
		_spawn("brute", Vector3(_rng.randf_range(-2.0, 2.0), 0.0, -52.0), [], 0)
	else:
		controls.toast("All three gates sealed · the Burial Gate is opening")
		var bg: Node3D = set_d.root.get_node("BurialGate")
		(bg.get_node("Ring") as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.85, 0.5), 5.0)
	_refresh()

func _clear() -> void:
	cleared = true
	var st := _st()
	var p := Gear.profile_load()
	var res := Progression.grant(p, "dungeon", int(st.nex), int(st.xp), "%s · %s" % [DUNGEON, st.name])
	Gear.profile_save(p)
	for line in res.get("lines", []):
		controls.toast(String(line))
	controls.toast("STAGE CLEAR · %s" % st.name)
	if stage + 1 < STAGES.size():
		_objective.text = "Stage clear · on to %s" % String(STAGES[stage + 1].name)
	else:
		_objective.text = "Stage clear · the Core Shaft and the Archive Guardian lie below (coming next)"
	_end_t = 5.0

## the next stage: its set replaces this one, the operator starts at its spawn
func _advance() -> void:
	stage += 1
	cleared = false
	for e in enemies.enemies:
		e.target.hp = 0.0
		e.set_meta("gone", true)
		e.mover.visible = false
	_build()
	operator.bounds = set_d.bounds
	operator.position = set_d.spawn
	operator.velocity = Vector3.ZERO
	_title.text = "%s  ·  %s" % [DUNGEON.to_upper(), String(_st().name).to_upper()]
	_refresh()
	_intro()

func _fail() -> void:
	failed = true
	controls.toast("The sand buried the causeway · the stage restarts")
	_end_t = 4.0

func _restart() -> void:
	failed = false
	for e in enemies.enemies:
		e.target.hp = 0.0
		e.set_meta("gone", true)
		e.mover.visible = false
	_build()
	operator.position = set_d.spawn
	operator.velocity = Vector3.ZERO
	enemies.hull = enemies.hull_max
	_refresh()

func _hostiles() -> int:
	var n := 0
	for e in enemies.enemies:
		if e.team == 0 and e.target.alive() and not e.has_meta("gone"):
			n += 1
	return n

func _on_operator_down() -> void:
	_respawn_t = 4.0
	controls.toast("You're down · back up at the causeway steps")

# --------------------------------------------------------------------------------------------- hud
func _hud() -> void:
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-260, 118)
	top.custom_minimum_size = Vector2(520, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_title = _label(13, Color(1.0, 0.8, 0.5))
	_title.text = "%s  ·  %s" % [DUNGEON.to_upper(), String(_st().name).to_upper()]
	top.add_child(_title)
	_objective = _label(17, Color(0.95, 0.97, 1.0))
	top.add_child(_objective)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(520, 14)
	top.add_child(bar)
	_gauge_back = ColorRect.new()
	_gauge_back.color = Color(0, 0, 0, 0.5)
	_gauge_back.size = Vector2(300, 8)
	_gauge_back.position = Vector2(110, 3)
	bar.add_child(_gauge_back)
	_gauge = ColorRect.new()
	_gauge.color = Color(1.0, 0.62, 0.25)
	_gauge.size = Vector2(0, 8)
	_gauge.position = Vector2(110, 3)
	bar.add_child(_gauge)
	_gauge_label = _label(11, Color(1.0, 0.85, 0.65))
	top.add_child(_gauge_label)
	_seal_label = _label(15, Color(0.45, 0.9, 1.0))
	top.add_child(_seal_label)
	var leave := Button.new()
	leave.text = "LEAVE"
	leave.position = Vector2(250, 8)
	leave.pressed.connect(func(): closed.emit())
	add_child(leave)
	_refresh()

func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _refresh() -> void:
	if cleared:
		return
	if String(_st().kind) == "nodes":
		_objective.text = "Synchronise the nodes in order · %d of %d" % [nodes_synced(), nodes.size()]
		return
	if String(_st().kind) == "groups":
		var left := groups.size() - groups_done()
		_objective.text = ("Clear the defenders · %d of %d" % [groups_done(), groups.size()]) if left > 0 else "Secure the memory relay"
		return
	var left := gates.size() - sealed_count()
	_objective.text = ("Seal the flood gates · %d of %d" % [sealed_count(), gates.size()]) if left > 0 else "Reach the Burial Gate"

# --------------------------------------------------------------------------------------------- frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	enemies.step(dt)
	if autopilot:
		enemies.hull = enemies.hull_max
		enemies.down = 0.0
	controls.show_hull(enemies.hull / enemies.hull_max, enemies.hurt, enemies.down, enemies.shield_frac(), enemies.hull_max, enemies.shield_max)
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			operator.position = set_d.spawn
			operator.velocity = Vector3.ZERO
	if _end_t > 0.0:
		_end_t -= dt
		if _end_t <= 0.0 and failed:
			_restart()
		elif _end_t <= 0.0 and cleared and stage + 1 < STAGES.size():
			_advance()
	for e in enemies.enemies:
		if e.state == Enemies.State.PATROL and e.team == 0:
			e.state = Enemies.State.ENGAGE
	if not cleared:
		operator.step(dt, controls.move, controls.take_look(), controls.take_jump(), controls.sprint, controls.crouch)
		if controls.take_next():
			gunplay.next_weapon()
		gunplay.step(dt, cam, controls.fire, controls.take_reload(), Vector2(operator.velocity.x, operator.velocity.z).length())
	var g = gunplay.gun()
	controls.weapon_name.text = g.display_name()
	controls.ammo.text = ("RELOADING" if g.reloading > 0.0 else g.ammo_text())
	_step_stage(dt)
	_gauge.size.x = 300.0 * pressure / 100.0
	_gauge.color = Color(1.0, 0.62, 0.25).lerp(Color(1.0, 0.25, 0.15), pressure / 100.0)
	var hz := "DATA FLOOD" if String(_st().kind) == "nodes" else "SAND PRESSURE"
	_gauge_label.text = "%s  %d %%" % [hz, int(pressure)] if (gates.is_empty() or sealed_count() < gates.size()) else "%s HELD" % hz
