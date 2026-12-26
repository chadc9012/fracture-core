shader_type spatial;
// A snake's slither (wildlife_view._slither): the Meshy snake's own textures, its body bent side to side by a wave that
// runs head to tail along its length (+z, the way it faces), stronger the faster it goes (`slither`, set per snake).
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
instance uniform float slither = 0.2;
const float WAVE_M = 0.55;   // one bend every 0.55 m of body
const float AMP_M = 0.07;    // up to 7 cm each side
const float SPEED = 7.0;

void vertex() {
	float s = max(length(MODEL_MATRIX[0].xyz), 1e-4);
	float z_m = VERTEX.z * s;
	// the head (front) moves least, the tail most
	float w = sin(z_m / WAVE_M * 6.2831 + TIME * SPEED * (0.4 + slither));
	VERTEX.x += w * AMP_M * slither / s;
}

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	ALBEDO = a.rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = orm.b * 0.2;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
