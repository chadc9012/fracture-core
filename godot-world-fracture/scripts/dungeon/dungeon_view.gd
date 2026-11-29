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
const STAGE := "Burial Gates"
const SEAL_T := 3.0          # seconds at a console to seal its gate
const SEAL_R := 2.4          # how close counts as at the console
const PRESSURE_T := 170.0    # seconds for the sand pressure to go from 0 to 100 % with no gate sealed
const SEAL_RELIEF := 18.0    # % the pressure drops when a gate is sealed
const WAVE_T := 15.0
const MAX_HOSTILE := 5
const PAY_NEX := 450
const PAY_XP := 900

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
	controls.toast("%s · %s — seal the three flood gates before the sand buries the causeway" % [DUNGEON, STAGE])

func _build() -> void:
	set_d = Sets.build("burial_gates", world)
	Sets.environment(world, set_d.env)
	obstacles.assign(set_d.boxes)
	gates.clear()
	for g in set_d.gates:
		var ring: MeshInstance3D = (g.gate as Node3D).get_node("Ring")
		gates.append({ "gate": g.gate, "ring": ring, "console": g.console, "sealed": false, "t": 0.0 })

func _ground_at(x: float, z: float) -> float:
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
			enemies.spawn("raider" if _rng.randf() < 0.6 else "scout", at, [], 0)

func _seal(g: Dictionary) -> void:
	g.sealed = true
	g.ring.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 3.2)
	pressure = maxf(0.0, pressure - SEAL_RELIEF)
	var left := gates.size() - sealed_count()
	if left > 0:
		controls.toast("Flood gate sealed · %d to go" % left)
		# a brute comes for the next console
		enemies.spawn("brute", Vector3(_rng.randf_range(-2.0, 2.0), 0.0, -52.0), [], 0)
	else:
		controls.toast("All three gates sealed · the Burial Gate is opening")
		var bg: Node3D = set_d.root.get_node("BurialGate")
		(bg.get_node("Ring") as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.85, 0.5), 5.0)
	_refresh()

func _clear() -> void:
	cleared = true
	var p := Gear.profile_load()
	var res := Progression.grant(p, "dungeon", PAY_NEX, PAY_XP, "%s · %s" % [DUNGEON, STAGE])
	Gear.profile_save(p)
	for line in res.get("lines", []):
		controls.toast(String(line))
	controls.toast("STAGE CLEAR · %s" % STAGE)
	_objective.text = "Stage clear · the vaults below are next"
	_end_t = 6.0

func _fail() -> void:
	failed = true
	controls.toast("The sand buried the causeway · the stage restarts")
	_end_t = 4.0

func _restart() -> void:
	failed = false
	pressure = 0.0
	_wave_t = 4.0
	for e in enemies.enemies:
		e.target.hp = 0.0
		e.set_meta("gone", true)
		e.mover.visible = false
	for g in gates:
		g.sealed = false
		g.t = 0.0
		g.ring.material_override = Kit.glyph(Color(1.0, 0.62, 0.25), 2.2)
	(set_d.root.get_node("BurialGate/Ring") as MeshInstance3D).material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 2.6)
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
	_title.text = "%s  ·  %s" % [DUNGEON.to_upper(), STAGE.to_upper()]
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
	_gauge_label.text = "SAND PRESSURE  %d %%" % int(pressure) if sealed_count() < gates.size() else "SAND PRESSURE HELD"
