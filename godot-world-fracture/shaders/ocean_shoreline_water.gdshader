// The owner's depth-based ocean & shoreline foam shader, as he sent it (Dec 6, docs/reference/coast-code-dec6/1-…).
// One change, for the phone's GL Compatibility renderer only: its depth buffer is -1..1, so the depth read is remapped
// there (marked below); Forward+ and Mobile run his line unchanged.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D wave_normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_normal_b : hint_normal, filter_linear_mipmap, repeat_enable;

uniform vec3 shallow_color : source_color = vec3(0.06, 0.76, 0.82);
uniform vec3 deep_color : source_color = vec3(0.015, 0.09, 0.24);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);

uniform float depth_fade_distance : hint_range(0.5, 30.0) = 6.5;
uniform float refraction_strength : hint_range(0.0, 0.1) = 0.025;
uniform float wave_scale : hint_range(0.005, 0.5) = 0.045;
uniform float wave_speed : hint_range(0.0, 2.0) = 0.06;
uniform float wave_height : hint_range(0.0, 1.5) = 0.18;

uniform float foam_depth_max : hint_range(0.05, 3.0) = 0.85;
uniform float foam_wave_freq : hint_range(1.0, 25.0) = 9.0;
uniform float foam_speed : hint_range(0.0, 6.0) = 2.4;

// the reflection (scripts/vfx/planar_reflection.gd, owner Dec 25: "Reflection in water"): the mirrored world, read at
// this pixel (left-right mirrored), rippled by the waves; 0 on phones, where his Fresnel and the sky do the work
uniform sampler2D reflection_tex : source_color, filter_linear;
uniform float reflection_on = 0.0;
varying vec3 v_world_pos;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float swell = sin(wpos.x * 0.18 + TIME * 1.3) * cos(wpos.z * 0.15 + TIME * 1.1);
	VERTEX.y += swell * wave_height;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Reconstruct linear seabed depth behind water surface
	float raw_depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth * 2.0 - 1.0);   // (the GL remap)
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
#endif
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	float linear_depth = max(-view_pos.z - (-VERTEX.z), 0.0);

	// Dual scrolling wave normals
	vec2 uv_a = v_world_pos.xz * wave_scale + vec2(TIME * wave_speed, TIME * wave_speed * 0.6);
	vec2 uv_b = v_world_pos.xz * (wave_scale * 1.65) - vec2(TIME * wave_speed * 0.8, -TIME * wave_speed * 0.5);
	vec3 n_a = texture(wave_normal_a, uv_a).rgb;
	vec3 n_b = texture(wave_normal_b, uv_b).rgb;
	vec3 blended_n = normalize(mix(n_a, n_b, 0.5) * 2.0 - 1.0);

	// Refracted seabed color + Beer-Lambert style depth tint
	vec2 refract_uv = clamp(SCREEN_UV + blended_n.xy * refraction_strength * clamp(linear_depth, 0.0, 1.0), 0.001, 0.999);
	vec3 seabed_col = texture(screen_tex, refract_uv).rgb;
	float depth_factor = 1.0 - exp(-linear_depth / max(depth_fade_distance, 0.01));
	vec3 water_tint = mix(shallow_color, deep_color, depth_factor);
	vec3 water_col = mix(seabed_col * mix(vec3(1.0), shallow_color, 0.45), water_tint, clamp(depth_factor * 1.15, 0.0, 0.96));

	// Animated shoreline surf foam lines where water meets sand/rocks
	float shore_band = 1.0 - smoothstep(0.0, foam_depth_max, linear_depth);
	float surf_ripples = sin(linear_depth * foam_wave_freq - TIME * foam_speed + blended_n.x * 3.0);
	float foam_mask = clamp(smoothstep(0.35, 0.85, surf_ripples) * shore_band + smoothstep(0.18, 0.0, linear_depth), 0.0, 1.0);

	// Fresnel grazing reflection boost
	float fresnel = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 4.0);

	ALBEDO = mix(water_col, foam_color, foam_mask);
	ROUGHNESS = mix(0.05, 0.65, foam_mask);
	SPECULAR = mix(0.85, 0.25, foam_mask);
	METALLIC = fresnel * 0.15 * (1.0 - foam_mask);
	NORMAL_MAP = mix(n_a, n_b, 0.5);
	NORMAL_MAP_DEPTH = mix(0.75, 0.15, foam_mask);
	ALPHA = clamp(smoothstep(0.0, 0.08, linear_depth) + foam_mask * 0.85, 0.0, 1.0);
	if (reflection_on > 0.0) {
		vec2 ruv = clamp(vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + blended_n.xy * 0.025, 0.001, 0.999);
		float rk = clamp(0.18 + fresnel * 0.85, 0.0, 0.88) * (1.0 - foam_mask) * reflection_on * smoothstep(0.0, 0.25, linear_depth);
		EMISSION = texture(reflection_tex, ruv).rgb * rk;
		ALBEDO *= 1.0 - rk;
		ALPHA = max(ALPHA, rk);
	}
}
