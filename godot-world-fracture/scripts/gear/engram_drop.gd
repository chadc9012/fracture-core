extends Node3D
## An engram on the ground (owner's spec, Dec 25: "spawns a glowing physical pickup matching the rarity color … an upward
## and random outward impulse on spawn so it pops out of defeated enemies … when the player touches it … add_to_inventory
## … and deletes itself"). A faceted glowing crystal in the rarity's colour — white Common, green Uncommon, blue Rare,
## purple Legendary / Epic, gold Relic (Exotic) — pops out of the foe, falls, bounces, then hovers and turns over the
## ground with a light under it. Within MAGNET metres it drifts to the player; within PICK it is theirs: `picked` fires
## (the view puts the line on screen) and it goes. The item itself was rolled at the kill (gear_store.gd roll_drop) and is
## already safe in the inventory — an engram left lying is never lost (LIFETIME, then it goes on its own).
##   var e := EngramDrop.new(); world.add_child(e); e.launch(at, rarity, player, ground_callable)

signal picked(rarity: String)

const COLOURS := { "common": Color(0.92, 0.92, 0.95), "uncommon": Color(0.35, 0.95, 0.45), "rare": Color(0.3, 0.6, 1.0),
	"legendary": Color(0.68, 0.32, 1.0), "epic": Color(0.68, 0.32, 1.0), "exotic": Color(1.0, 0.8, 0.15) }
const MAGNET := 3.5
const PICK := 1.1
const LIFETIME := 60.0
const HOVER := 0.85

var rarity := "common"
var player: Node3D
var ground: Callable = func(_x: float, _z: float) -> float: return 0.0
var vel := Vector3.ZERO
var settled := false
var age := 0.0
var _gem: MeshInstance3D
var _light: OmniLight3D

static func colour(r: String) -> Color:
	return COLOURS.get(r.to_lower(), COLOURS.common)

func launch(at: Vector3, r: String, who: Node3D, ground_at: Callable) -> void:
	rarity = r.to_lower() if r != "" else "common"
	player = who
	ground = ground_at
	position = at + Vector3(0, 0.9, 0)
	var a := randf() * TAU
	vel = Vector3(cos(a), 0.0, sin(a)) * randf_range(1.5, 3.0) + Vector3(0, randf_range(4.5, 6.0), 0)
	var col := colour(rarity)
	_gem = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.36
	sm.radial_segments = 6       # few facets: a cut crystal, not a ball
	sm.rings = 3
	_gem.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.3
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 3.5 if rarity == "exotic" else 2.4
	_gem.material_override = m
	_gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gem)
	_light = OmniLight3D.new()
	_light.light_color = col
	_light.light_energy = 1.6
	_light.omni_range = 3.0
	_light.shadow_enabled = false
	add_child(_light)

func _process(dt: float) -> void:
	step(dt)

## one tick (tests drive it directly)
func step(dt: float) -> void:
	age += dt
	if age > LIFETIME:
		queue_free()
		return
	if _gem:
		_gem.rotation.y += dt * 2.2
		_gem.rotation.x = 0.4
	var gy := float(ground.call(position.x, position.z))
	if not settled:
		vel.y -= 14.0 * dt
		position += vel * dt
		if position.y < gy + 0.2:
			position.y = gy + 0.2
			if absf(vel.y) > 1.5:
				vel = Vector3(vel.x * 0.5, -vel.y * 0.35, vel.z * 0.5)
			else:
				settled = true
	else:
		# hover and bob over the ground
		position.y = lerpf(position.y, gy + HOVER + sin(age * 2.6) * 0.08, minf(1.0, dt * 3.0))
	if player and is_instance_valid(player):
		var to := player.global_position + Vector3(0, 0.9, 0) - global_position
		var d := to.length()
		if d < PICK:
			picked.emit(rarity)
			queue_free()
			return
		if d < MAGNET and age > 0.6:
			global_position += to.normalized() * minf(d, (2.0 + (MAGNET - d) * 3.0) * dt)
