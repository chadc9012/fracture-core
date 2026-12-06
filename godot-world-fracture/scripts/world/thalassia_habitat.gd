extends Node
## Thalassia's habitat layer on foot (owner's notes, Dec 6 15:27): the seven districts (thalassia_district_manager.gd) tracked
## from where the operator stands, a toast naming the district / depth / pressure on each crossing, district-coloured light
## pools, the airlock tunnels between the plaza and the harbour (habitat_tunnel_zone.gd, flooding the water tint on the harbour
## side), and the submersible dock at the Thalassia Sub-Dock with the dive to the Verdant Forest (verdant_submersible_dock.gd).

const Manager := preload("res://scripts/world/thalassia_district_manager.gd")
const Tunnel := preload("res://scripts/world/habitat_tunnel_zone.gd")
const Dock := preload("res://scripts/world/verdant_submersible_dock.gd")
## the dock's target zone -> the map it opens
const ZONE_MAP := {"verdant_forest_dock": "verdant-forest"}

signal transit(map_id: String)

var manager
var tunnels: Array = []
var dock
var operator: Node3D
var controls
var _prompt := ""
var counts := {}

func setup(region, op: Node3D, ctl) -> void:
	operator = op
	controls = ctl
	var o: Vector2 = region.origin()
	var pts := {}
	for p in region.m.get("pois", []):
		pts[String(p.id)] = Vector2(float(p.x), float(p.z)) - o
	for a in region.m.get("areas", []):
		pts["area:" + String(a.name)] = Vector2(float(a.x), float(a.z)) - o
	var c := Vector2.ZERO
	var r := 85.0
	for ring in region.m.get("rings", []):
		if ring[3] == "dome" and float(ring[2]) > r - 1.0:
			c = Vector2(float(ring[0]), float(ring[1])) - o
			r = float(ring[2])
	manager = Manager.new()
	add_child(manager)
	manager.setup(pts, c, r)
	manager.district_changed.connect(_on_district)
	region.world().add_child(self)
	# district-coloured light pools
	var n := 0
	for id in manager.sites:
		for q: Vector2 in manager.sites[id]:
			var l := OmniLight3D.new()
			l.light_color = manager.accent(id)
			l.light_energy = 1.3
			l.omni_range = 22.0
			l.shadow_enabled = false
			l.position = Vector3(q.x, region.ground(q.x, q.y) + 6.0, q.y)
			region.world().add_child(l)
			n += 1
			break
	counts["pools"] = n
	# the airlock tunnels: one at the harbour mouth (floods the water tint), one half way back to the plaza (dry, pressurised)
	var env: WorldEnvironment = null
	for we in region.find_children("*", "WorldEnvironment", true, false):
		env = we
	var harbour: Vector2 = pts.get("th-port", c)
	var plaza: Vector2 = pts.get("th-central-plaza", c)
	_tunnel(region, "central_to_harbor_tunnel", harbour, "abyssal_harbor", true, 0.012, Color(0.03, 0.28, 0.42), env)
	_tunnel(region, "harbor_to_central_tunnel", harbour.lerp(plaza, 0.45), "thalassia_central", false, 0.002, Color(0.55, 0.85, 0.95), env)
	# the submersible dock at the Sub-Dock
	if pts.has("base-04"):
		var d: Vector2 = pts["base-04"]
		dock = Dock.new()
		dock.position = Vector3(d.x, region.ground(d.x, d.y), d.y)
		dock.transit_requested.connect(func(zone: String, _spawn: String):
			if ZONE_MAP.has(zone):
				transit.emit(String(ZONE_MAP[zone])))
		region.world().add_child(dock)
		counts["dock"] = 1
	counts["tunnels"] = tunnels.size()

func _tunnel(region, id: String, at: Vector2, target: String, flooded: bool, fog: float, tint: Color, env) -> void:
	var t = Tunnel.new()
	t.tunnel_id = id
	t.target_district_id = target
	t.district_manager = manager
	t.sets_open_water_physics = flooded
	t.fog_density_override = fog
	t.water_tint_override = tint
	t.world_environment = env
	t.position = Vector3(at.x, region.ground(at.x, at.y), at.y)
	region.world().add_child(t)
	tunnels.append(t)

func _on_district(id: String, pressurized: bool, depth_m: float) -> void:
	if controls == null or not is_instance_valid(controls):
		return
	var info: Dictionary = manager.districts[id]
	controls.toast("%s  ·  %d m  ·  %s" % [String(info.label).to_upper(), int(depth_m), "PRESSURISED" if pressurized else "OPEN WATER"])

func _process(_dt: float) -> void:
	if operator == null or not is_instance_valid(operator) or manager == null:
		return
	# the district the operator is standing in (the airlocks override it while crossing)
	if Engine.get_process_frames() % 15 == 0:
		var here: String = manager.locate(Vector2(operator.position.x, operator.position.z))
		if here != manager.current_district_id and not _in_tunnel():
			manager.enter_district(here)
	for t in tunnels:
		t.step(operator)
	var label := ""
	if dock != null and dock.near(operator):
		label = "DIVE  ·  submersible to the Verdant Forest"
		if controls != null and controls.take_enter():
			dock.trigger_transit(operator)
	if label != _prompt:
		_prompt = label
		if controls != null:
			controls.prompt(label)

func _in_tunnel() -> bool:
	for t in tunnels:
		if t._inside:
			return true
	return false
