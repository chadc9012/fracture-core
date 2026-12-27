extends RefCounted
## Cloth in the wind (owner, Dec 26: "Wind or a breeze that moves loose clothing trees leafs grass hair trash on the
## street … and any loose item that a breeze can move"): flags on their masts, the banners on the lamp posts, washing on
## the lines. A thin box of cloth (the way the districts build them) is turned into the same box finely cut and a shader
## that bends it by the `wind` shader global (scripts/world/weather.gd): held along one edge, the rest blown out the way
## the wind goes and rippling, harder in the gusts, the free edge most; still indoors (interior_view calms the wind).
##   WindCloth.apply(mesh_instance, WindCloth.HANG)     a banner, a shirt on a line: held along its top edge
##   WindCloth.apply(mesh_instance, WindCloth.FLAG, Vector3(0, 0, -1))   held along the edge on that side (the mast)
##   WindCloth.apply(mesh_instance, WindCloth.TIED)     a lamp-post banner tied top and bottom: it only billows
## The cloth is kept out of the static batcher (meta "dynamic"): merged, it would lose its own shape.
const WeatherRules := preload("res://scripts/world/weather.gd")

const HANG := 0
const FLAG := 1
const TIED := 2

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
""" + WeatherRules.WIND_GLSL + """
uniform vec3 albedo : source_color = vec3(0.5);
uniform vec3 emit : source_color = vec3(0.0);
uniform float rough = 0.85;
// the cloth's own axes (model space): from the held edge toward the free one, across its thickness, and its length
uniform vec3 free_axis = vec3(0.0, -1.0, 0.0);
uniform vec3 thin_axis = vec3(0.0, 0.0, 1.0);
uniform float free_len = 1.0;
uniform float limp = 1.0;     // a hanging shirt swings more than a stiff flag streams
uniform float tied = 0.0;     // held at both ends (a banner on a post): a belly that billows, no streaming
varying float v_t;
void vertex() {
	// 0 at the held edge, 1 at the free one
	float t = clamp(dot(VERTEX, free_axis) / free_len + 0.5, 0.0, 1.0);
	v_t = t;
	vec3 wl = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(wind.x, 0.0, wind.y) + vec3(1e-4));
	float s = wind.z * (0.55 + 0.65 * wind.w);                          // the strength with its gusts
	float ph = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.29;
	if (tied > 0.5) {
		// the belly bows back from its printed face (+thin side, where the mark and name are) and breathes in the gusts
		float belly = sin(3.14159 * t);
		VERTEX += thin_axis * belly * (-abs(dot(wl, thin_axis)) * s * 0.07 - (0.5 + 0.5 * sin(TIME * (2.0 + 3.0 * s) + ph + t * 2.0)) * (0.006 + 0.025 * s));
	} else {
	// blown out the way the wind goes, across the cloth (its normal) and along it (a flag streams)
	float across = dot(wl, thin_axis);
	float bend = pow(t, 1.4) * free_len;
	vec3 push = thin_axis * across * s * bend * 0.55 * limp;
	// waves running from the held edge to the free one, faster and bigger in a stiff wind
	float wave = sin(t * free_len * 3.6 - TIME * (4.0 + 7.0 * s) + ph) + 0.45 * sin(t * free_len * 7.3 - TIME * (6.5 + 9.0 * s) + ph * 1.7);
	push += thin_axis * wave * (0.035 + 0.11 * s) * free_len * t * (0.35 + limp * 0.4);
	// a hanging thing also swings sideways a little in the gusts
	vec3 side = cross(free_axis, thin_axis);
	push += side * sin(TIME * (1.3 + s) + ph) * s * 0.12 * bend * limp;
	// a flag in still air hangs down its mast; the wind lifts it out (a hanging thing hangs already)
	if (limp < 0.99) {
		float droop = (1.0 - clamp(s * 1.8, 0.0, 1.0)) * t * free_len;
		push += vec3(0.0, -1.0, 0.0) * droop * 0.55 - free_axis * droop * 0.3;
	}
	VERTEX += push;
	}
}
void fragment() {
	// the folds darken a little in their troughs
	ALBEDO = albedo * (0.88 + 0.12 * sin(v_t * 18.0));
	ROUGHNESS = rough;
	EMISSION = emit;
}
"""
static var _shader: Shader

## turn a thin cloth box into blowing cloth. `held`: for FLAG, the model-space direction of the held edge (toward the
## mast); HANG is always held along its top (+y)
static func apply(mi: MeshInstance3D, mode := HANG, held := Vector3.ZERO) -> MeshInstance3D:
	if mi == null or not (mi.mesh is BoxMesh):
		return mi
	var box := mi.mesh as BoxMesh
	var sz := box.size
	# the thin axis is the box's smallest side
	var thin := Vector3(1, 0, 0) if sz.x <= sz.y and sz.x <= sz.z else (Vector3(0, 1, 0) if sz.y <= sz.z else Vector3(0, 0, 1))
	var free := Vector3(0, -1, 0)
	if mode == FLAG and held != Vector3.ZERO:
		free = -held.normalized()
	var flen := absf(sz.dot(free.abs()))
	var cut := BoxMesh.new()
	cut.size = sz
	# finely cut along the cloth (the bends need vertices), not across its thickness
	cut.subdivide_width = 0 if thin.x > 0.5 else clampi(int(sz.x * 8.0), 4, 24)
	cut.subdivide_height = 0 if thin.y > 0.5 else clampi(int(sz.y * 8.0), 4, 24)
	cut.subdivide_depth = 0 if thin.z > 0.5 else clampi(int(sz.z * 8.0), 4, 24)
	mi.mesh = cut
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	var src := mi.material_override as BaseMaterial3D
	if src == null and box.material is BaseMaterial3D:
		src = box.material as BaseMaterial3D
	if src == null and mi.get_surface_override_material_count() > 0:
		src = mi.get_surface_override_material(0) as BaseMaterial3D
	if src:
		m.set_shader_parameter("albedo", Vector3(src.albedo_color.r, src.albedo_color.g, src.albedo_color.b))
		m.set_shader_parameter("rough", src.roughness)
		if src.emission_enabled:
			var e := src.emission * src.emission_energy_multiplier
			m.set_shader_parameter("emit", Vector3(e.r, e.g, e.b))
	m.set_shader_parameter("free_axis", free)
	m.set_shader_parameter("thin_axis", thin)
	m.set_shader_parameter("free_len", maxf(flen, 0.05))
	m.set_shader_parameter("limp", 1.0 if mode == HANG else 0.6)
	m.set_shader_parameter("tied", 1.0 if mode == TIED else 0.0)
	mi.material_override = m
	mi.set_meta("wind_cloth", true)
	mi.set_meta("dynamic", true)
	return mi
