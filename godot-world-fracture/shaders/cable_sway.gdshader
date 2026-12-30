shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Overhead cables that move in the wind (owner's Dec 29 steps: vertex wind / world-position offset on foliage, cables, cloth).
// Vertex colour R = how far along the span (0 at a pole, 1 mid-span, so the ends never move): the cable swings across the
// wind and bobs with the gusts. The same global `wind` as the trees, cloth and water (scripts/world/weather.gd).
global uniform vec4 wind;   // x, y = where it blows, z = strength, w = gust
uniform vec3 cable_color : source_color = vec3(0.025, 0.025, 0.028);
uniform float sway_m = 0.22;       // metres of swing at mid-span in a full wind

void vertex() {
	float span = COLOR.r;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 wd = length(wind.xy) > 0.01 ? normalize(wind.xy) : vec2(1.0, 0.0);
	float strength = 0.08 + wind.z * (0.7 + 0.6 * wind.w);
	float t = TIME * (1.1 + wind.w * 1.4) + dot(wp.xz, vec2(0.21, 0.17));
	float swing = (sin(t) + 0.35 * sin(t * 2.3 + 1.7)) * strength * sway_m * span;
	vec3 off = vec3(wd.x, 0.0, wd.y) * swing + vec3(0.0, sin(t * 1.7) * 0.2 * strength * sway_m * span, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
}

void fragment() {
	ALBEDO = cable_color;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
