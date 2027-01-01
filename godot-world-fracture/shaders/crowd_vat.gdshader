shader_type spatial;
// The far crowd's walk from a vertex animation texture (owner, Jan 1: "Vertex Animation texture"; baked by
// tools/bake_vat.gd). Every vertex finds its own texel (base + VERTEX_ID) in each of the two nearest recorded poses and
// blends them — no skeleton, no animation player, no script per person: a whole pavement of walkers is one MultiMesh.
// INSTANCE_CUSTOM.x = where in the stride this person is (0..1), .y = their pace (1 = the clip's own speed).
// walking = 1 (city/vat_crowd.gd, the sidewalk crowd): each person also walks along its facing at INSTANCE_CUSTOM.z m/s,
// wrapped inside the active z span and shrunk away at its ends, as crowd.gd's walkers did; the stride runs at the
// speed over `stride_mps` so the feet do not slide.
render_mode cull_disabled;

uniform sampler2D vat : filter_nearest, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 albedo : source_color = vec4(1.0);
uniform int base = 0;
uniform int width = 1024;
uniform int rows = 1;
uniform int frames = 24;
uniform vec3 box_min = vec3(0.0);
uniform vec3 box_size = vec3(1.0);
uniform float clip_len = 1.0;
uniform float walking = 0.0;
uniform vec2 span = vec2(-120.0, 120.0);
uniform float stride_mps = 1.35;

vec3 pose_at(int f, ivec2 p) {
	return box_min + texelFetch(vat, ivec2(p.x, p.y + f * rows), 0).rgb * box_size;
}

void vertex() {
	float pace = INSTANCE_CUSTOM.y > 0.0 ? INSTANCE_CUSTOM.y : 1.0;
	float walk_off = 0.0;
	float shrink = 1.0;
	if (walking > 0.5) {
		float speed = INSTANCE_CUSTOM.z;
		pace = max(speed, 0.05) / stride_mps;
		vec3 o = MODEL_MATRIX[3].xyz;
		vec3 fwd = normalize(MODEL_MATRIX[2].xyz);       // the model walks along its own +z
		float dirz = sign(fwd.z);
		float len = max(span.y - span.x, 1.0);
		float z = span.x + mod(o.z - span.x + dirz * speed * TIME, len);
		walk_off = (z - o.z) * dirz;
		shrink = smoothstep(0.0, 6.0, z - span.x) * smoothstep(0.0, 6.0, span.y - z);
	}
	float t = fract(TIME / clip_len * pace + INSTANCE_CUSTOM.x) * float(frames);
	int f0 = int(floor(t)) % frames;
	int f1 = (f0 + 1) % frames;
	int id = base + VERTEX_ID;
	ivec2 p = ivec2(id % width, id / width);
	VERTEX = mix(pose_at(f0, p), pose_at(f1, p), fract(t));
	VERTEX *= shrink;
	VERTEX.z += walk_off;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * albedo;
	ALBEDO = c.rgb;
	ROUGHNESS = 0.8;
}
