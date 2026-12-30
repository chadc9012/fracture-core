extends Node
## LIGHT & SHADOW LOD MANAGER (owner's Dec 29 steps): only the few hero lights (headlights, marked lamps) nearest the camera
## keep a shadow map; the rest of them cast light without one, and every shadow comes back as the camera nears. Lights register
## themselves (DesktopLook._upgrade_light -> LightLod.register). Runs a few times a second, never per frame.
const MAX_SHADOWED := 4
const EVERY := 0.3
const HYSTERESIS := 4.0          # m: a light must be this much farther than the last one in to lose its shadow (no flicker)

var lights: Array = []           # of Light3D (only hero lights)
var _t := 0.0
var shadowed := 0                # for tests: how many have a shadow right now

func register(l: Light3D) -> void:
	if l != null and not lights.has(l):
		lights.append(l)

## which of `dists` (metres from the camera) keep a shadow: the nearest `n`; `had` = who had one last time (hysteresis)
static func pick(dists: Array, n: int, had: Array = []) -> Array:
	var idx: Array = range(dists.size())
	idx.sort_custom(func(a, b):
		var da: float = float(dists[a]) - (HYSTERESIS if a < had.size() and bool(had[a]) else 0.0)
		var db: float = float(dists[b]) - (HYSTERESIS if b < had.size() and bool(had[b]) else 0.0)
		return da < db)
	var out: Array = []
	out.resize(dists.size())
	out.fill(false)
	for k in mini(n, idx.size()):
		out[idx[k]] = true
	return out

func _process(dt: float) -> void:
	_t += dt
	if _t < EVERY:
		return
	_t = 0.0
	update_now()

func update_now() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	lights = lights.filter(func(l): return is_instance_valid(l))
	if cam == null or lights.is_empty():
		return
	var dists: Array = []
	var had: Array = []
	for l in lights:
		dists.append(cam.global_position.distance_to((l as Light3D).global_position))
		had.append((l as Light3D).shadow_enabled)
	var keep := pick(dists, MAX_SHADOWED, had)
	shadowed = 0
	for i in lights.size():
		(lights[i] as Light3D).shadow_enabled = bool(keep[i])
		if keep[i]:
			shadowed += 1
