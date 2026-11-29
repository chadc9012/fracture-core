extends Node3D
## World loot chests (owner, Nov 28: "Make loot boxes" → world chests + earned caches). A host view lays out spots
## ({id, pos, kind, yaw}) and asks each frame which chest is in reach; ENTER opens it: the lid swings up, light spills out,
## the contents (gear_store.gd roll_cache: gear into the bag plus a Nex purse the host pays through Progression) rise as
## rarity shards (loot_drop.gd) and fly into the operator. Chests refill each day (Gear.chest_opened / mark_chest); an
## opened one stays open and dark until then. Rules live in gear_store.gd; this file is the scene side only.
##   chests = LootChests.new(); world.add_child(chests); chests.setup(operator, "street", spots)
##   var id := chests.near(operator.position)  → controls.prompt(chests.label(id)); on ENTER: chests.open(id, …)
## The chest is a built crate (body, lid on a hinge, steel bands and corner guards, a glowing seam in the cache's colour);
## drop an authored model at models/props/loot-chest.glb (a "lid" child node swings, if it has one) and it is used instead.

const Gear := preload("res://scripts/gear/gear_store.gd")
const LootDrop := preload("res://scripts/vfx/loot_drop.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const MODEL := "res://models/props/loot-chest.glb"
const REACH := 2.4

var operator: Node3D
var place := ""
var _chests := {}        # id → { node, lid, seam, light, kind, open }
var _t := 0.0

static func day_index() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

func setup(op: Node3D, place_key: String, spots: Array) -> void:
	operator = op
	place = place_key
	var gear := Gear.load_save()
	var today := day_index()
	for s in spots:
		var id := "%s:%s" % [place, String(s.id)]
		var kind := String(s.get("kind", "supply"))
		var node := _build(kind)
		add_child(node)
		node.global_position = s.pos
		node.rotation.y = float(s.get("yaw", 0.0))
		var c := { "node": node, "lid": node.get_meta("lid"), "seam": node.get_meta("seam"), "light": node.get_meta("light"), "kind": kind, "open": false }
		_chests[id] = c
		if Gear.chest_opened(gear, id, today):
			_set_open(c, true)

## the unopened chest within reach of `pos`, or ""
func near(pos: Vector3) -> String:
	var best := ""
	var bd := REACH
	for id in _chests:
		var c: Dictionary = _chests[id]
		if c.open:
			continue
		var d := Vector2(pos.x - c.node.global_position.x, pos.z - c.node.global_position.z).length()
		if d < bd and absf(pos.y - c.node.global_position.y) < 2.5:
			bd = d
			best = id
	return best

func label(id: String) -> String:
	if not _chests.has(id):
		return ""
	return "OPEN " + String(Gear.CACHES[_chests[id].kind].name).to_upper()

func kind_of(id: String) -> String:
	return String(_chests[id].kind) if _chests.has(id) else ""

## opens the chest: rolls its cache into `gear` (saved), marks it for the day, plays the lid and the shards.
## Returns roll_cache's {name, kind, items, nex} for the host to pay and toast ({} if it was already open).
func open(id: String, gear: Dictionary, op_power: float) -> Dictionary:
	if not _chests.has(id) or _chests[id].open:
		return {}
	var c: Dictionary = _chests[id]
	var res := Gear.roll_cache(gear, String(c.kind), op_power, randi())
	Gear.mark_chest(gear, id, day_index())
	Gear.save(gear)
	_set_open(c, false)
	var at: Vector3 = c.node.global_position + Vector3(0, 0.5, 0)
	var i := 0
	for it in res.get("items", []):
		var item: Dictionary = it
		var delay := 0.35 + 0.28 * i
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_inside_tree():
				LootDrop.spawn(get_parent() as Node3D, at, Gear.rarity(item), operator))
		i += 1
	Sound.sfx_at("confirm", at, operator.global_position if operator else at, -4.0)
	return res

## pays a cache's Nex through Progression and toasts what came out; returns the lines (for a panel)
static func pay(res: Dictionary, controls: Node) -> Array:
	if res.is_empty():
		return []
	var p := Gear.profile_load()
	var g := Progression.grant(p, "cache", int(res.nex), 0, String(res.name))
	Gear.profile_save(p)
	var lines: Array = []
	for it in res.items:
		lines.append("%s · %s (%d power)" % [Gear.rarity(it).to_upper(), String(it.name), int(it.power)])
	lines.append_array(g.lines)
	if controls:
		for l in lines:
			controls.toast(String(l))
	return lines

func _process(dt: float) -> void:
	_t += dt
	for id in _chests:
		var c: Dictionary = _chests[id]
		if c.open:
			continue
		# the seam breathes and the light under it with it
		var k := 0.65 + 0.35 * sin(_t * 2.4 + float(hash(id) % 100))
		(c.seam as MeshInstance3D).transparency = 1.0 - k
		(c.light as OmniLight3D).light_energy = 0.6 + 0.9 * k

## open: the lid up (snap for one opened earlier today), the seam out, a last flare from the light
func _set_open(c: Dictionary, snap: bool) -> void:
	c.open = true
	var lid: Node3D = c.lid
	var seam: MeshInstance3D = c.seam
	var light: OmniLight3D = c.light
	if snap:
		if lid:
			lid.rotation.x = -1.9
		seam.visible = false
		light.visible = false
		return
	if lid:
		var tw := lid.create_tween()
		tw.tween_property(lid, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tl := light.create_tween()
	tl.tween_property(light, "light_energy", 4.0, 0.2)
	tl.tween_property(light, "light_energy", 0.0, 1.4)
	tl.tween_callback(func() -> void: light.visible = false)
	seam.visible = false

## a chest node with "lid", "seam" and "light" metas
func _build(kind: String) -> Node3D:
	var col: Color = Gear.CACHES.get(kind, Gear.CACHES.supply).color
	var root := Node3D.new()
	root.name = "LootChest"
	var lid: Node3D = null
	if ResourceLoader.exists(MODEL):
		var m: Node3D = (load(MODEL) as PackedScene).instantiate()
		root.add_child(m)
		lid = m.find_child("lid", true, false) as Node3D
	else:
		lid = _crate(root, kind)
	# the glowing seam along the lid's front edge and the light that spills from it
	var seam := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.02, 0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col.lightened(0.3)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mat
	seam.mesh = sm
	seam.position = Vector3(0, 0.56, 0.33)
	root.add_child(seam)
	var light := OmniLight3D.new()
	light.light_color = col
	light.omni_range = 3.2
	light.light_energy = 1.2
	light.shadow_enabled = false
	light.position = Vector3(0, 0.75, 0.45)
	root.add_child(light)
	root.set_meta("lid", lid)
	root.set_meta("seam", seam)
	root.set_meta("light", light)
	return root

## the built crate: a 1.1 × 0.55 × 0.65 m gunmetal case with a hinged lid, steel bands and corner guards, a handle each
## end and a lock plate in the cache's colour. Returns the lid's hinge node.
func _crate(root: Node3D, kind: String) -> Node3D:
	var col: Color = Gear.CACHES.get(kind, Gear.CACHES.supply).color
	var body := _mat(Color(0.16, 0.17, 0.19), 0.55, 0.45)
	var steel := _mat(Color(0.42, 0.44, 0.47), 0.35, 0.85)
	var trim := _mat(col.darkened(0.35), 0.4, 0.6)
	# the tub
	_box(root, Vector3(1.0, 0.5, 0.6), Vector3(0, 0.27, 0), body)
	_box(root, Vector3(1.04, 0.06, 0.64), Vector3(0, 0.03, 0), steel)            # plinth
	for x in [-0.36, 0.36]:
		_box(root, Vector3(0.06, 0.5, 0.63), Vector3(x, 0.27, 0), steel)          # bands round the tub
	for cx in [-0.5, 0.5]:
		for cz in [-0.3, 0.3]:
			_box(root, Vector3(0.07, 0.52, 0.07), Vector3(cx, 0.28, cz), steel)   # corner guards
	for hx in [-0.53, 0.53]:
		_box(root, Vector3(0.04, 0.05, 0.22), Vector3(hx, 0.36, 0), steel)        # end handles
	_box(root, Vector3(0.14, 0.12, 0.03), Vector3(0, 0.44, 0.315), trim)         # lock plate
	# the lid, hinged on the back edge
	var hinge := Node3D.new()
	hinge.name = "lid"
	hinge.position = Vector3(0, 0.53, -0.3)
	root.add_child(hinge)
	_box(hinge, Vector3(1.0, 0.1, 0.6), Vector3(0, 0.05, 0.3), body)
	_box(hinge, Vector3(1.04, 0.04, 0.64), Vector3(0, 0.11, 0.3), steel)
	for x in [-0.36, 0.36]:
		_box(hinge, Vector3(0.06, 0.12, 0.63), Vector3(x, 0.06, 0.3), steel)
	_box(hinge, Vector3(0.5, 0.012, 0.3), Vector3(0, 0.135, 0.3), trim)          # the cache's mark on top
	return hinge

func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = at
	parent.add_child(m)

func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m
