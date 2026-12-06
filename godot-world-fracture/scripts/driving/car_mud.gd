extends RefCounted
## Mud on a vehicle driven off-road (owner's environment guide, Dec 5: "dynamic mud & dirt accumulation on off-road
## vehicles"): it builds up while you drive on dirt and through mud — heaviest low on the body, along the sills and the
## wheel arches, thrown up in clumps — creeps up the doors the longer you go, dries a little on hard road, and washes off
## when you drive through water. The paint, the model and its own materials stay as they are: the mud is one overlay
## pass drawn over the car's meshes (material_overlay), added the first time the car gets dirty, so a clean car costs
## nothing.
##
##   var mud := CarMud.new(car.node)
##   mud.soil(dt, rate)      # each frame on dirt (rate ~0.05) or in a wallow (~0.6)
##   mud.dry(dt)             # each frame on paved road
##   mud.wash(dt)            # each frame in water
##   mud.amount              # 0 clean .. 1 caked

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform float amount = 0.0;       // 0 clean .. 1 caked
uniform float base_y = 0.0;       // the car's ground in world y
uniform float body_h = 1.6;       // its height
uniform vec3 mud_col : source_color = vec3(0.24, 0.17, 0.1);
uniform vec3 dry_col : source_color = vec3(0.46, 0.38, 0.28);
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// how high up the body: the mud starts at the sills and creeps up as it builds
	float up = clamp((wp.y - base_y) / max(body_h, 0.3), 0.0, 1.2);
	float reach = mix(0.18, 0.85, amount);
	float low = 1.0 - smoothstep(reach * 0.55, reach, up + (n(wp.xz * 3.0 + wp.y * 2.0) - 0.5) * 0.25);
	// splatter: clumps and flecks thrown up off the wheels, sparser higher up
	float clump = n(wp.xz * 4.5 + vec2(wp.y * 3.1, 0.0)) * 0.6 + n(wp.xz * 13.0 + wp.y * 7.0) * 0.4;
	float fleck = smoothstep(0.62, 0.8, clump) * smoothstep(1.0, 0.2, up) * amount;
	// a little dust settles on the bonnet and roof too
	float dust = smoothstep(0.6, 0.95, wn.y) * amount * 0.25;
	float m = clamp(max(low * smoothstep(0.25, 0.7, clump + amount * 0.6), fleck) + dust, 0.0, 1.0) * clamp(amount * 1.6, 0.0, 1.0);
	// wet and dark low down, drier and paler higher up
	vec3 c = mix(mud_col, dry_col, smoothstep(0.1, 0.6, up) * 0.7 + 0.3 * (1.0 - low));
	ALBEDO = c * (0.85 + 0.3 * n(wp.xz * 9.0));
	ROUGHNESS = mix(0.55, 0.95, smoothstep(0.1, 0.6, up));
	SPECULAR = 0.3;
	ALPHA = m * 0.95;
}
"""

static var _shader: Shader

var node: Node3D
var amount := 0.0
var mat: ShaderMaterial
var _h := 1.6

func _init(car: Node3D) -> void:
	node = car

## the overlay on every mesh of the car, made the first time it gets dirty
func _ensure() -> void:
	if mat or not is_instance_valid(node):
		return
	if not _shader:
		_shader = Shader.new()
		_shader.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = _shader
	var top := -INF
	var bottom := INF
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.mesh or mi.name == "ContactShadow" or not mi.visible:
			continue
		# only the body: no glass or light glows that are drawn see-through or unshaded
		var b: AABB = mi.global_transform * mi.mesh.get_aabb() if mi.is_inside_tree() else mi.mesh.get_aabb()
		top = maxf(top, b.end.y)
		bottom = minf(bottom, b.position.y)
		mi.material_overlay = mat
	if top > bottom:
		_h = clampf(top - bottom, 0.8, 4.0)
	mat.set_shader_parameter("body_h", _h)

func _push() -> void:
	if amount <= 0.002 and not mat:
		return
	_ensure()
	if mat:
		mat.set_shader_parameter("amount", amount)
		mat.set_shader_parameter("base_y", node.global_position.y if node.is_inside_tree() else node.position.y)

## driving on dirt or through mud: `rate` per second (a dirt track ~0.04, a mud wallow ~0.6)
func soil(dt: float, rate: float) -> void:
	amount = clampf(amount + rate * dt, 0.0, 1.0)
	_push()

## on a paved road it dries and some flakes off, slowly
func dry(dt: float) -> void:
	if amount <= 0.0:
		return
	amount = maxf(0.0, amount - 0.012 * dt)
	_push()

## through water: it washes off fast
func wash(dt: float) -> void:
	if amount <= 0.0:
		return
	amount = maxf(0.0, amount - 0.35 * dt)
	_push()

## the colour of the land's dirt (a sand island throws up pale dust, a forest track dark mud)
func tint(wet: Color, dry: Color) -> void:
	_ensure()
	mat.set_shader_parameter("mud_col", Vector3(wet.r, wet.g, wet.b))
	mat.set_shader_parameter("dry_col", Vector3(dry.r, dry.g, dry.b))
