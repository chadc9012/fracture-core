shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D wall_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wall_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D zone_mask_tex : filter_linear_mipmap, repeat_enable;

uniform float uv_scale : hint_range(0.02, 2.0) = 0.15;
uniform float grime_scale : hint_range(0.01, 1.0) = 0.06;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.45;
uniform float base_height_bias : hint_range(0.0, 1.0) = 0.35;
uniform float base_height_span : hint_range(1.0, 40.0) = 12.0;

uniform vec3 grime_color : source_color = vec3(0.16, 0.15, 0.13);
uniform vec3 trim_color : source_color = vec3(0.34, 0.37, 0.42);
uniform vec3 window_color : source_color = vec3(0.08, 0.16, 0.22);
uniform vec3 window_emission : source_color = vec3(0.12, 0.24, 0.32);

uniform float wall_roughness : hint_range(0.1, 1.0) = 0.85;
uniform float trim_roughness : hint_range(0.05, 1.0) = 0.32;
uniform float window_roughness : hint_range(0.01, 0.5) = 0.08;
uniform float trim_metallic : hint_range(0.0, 1.0) = 0.82;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

vec3 sample_triplanar(sampler2D tex, vec3 wpos, vec3 wnorm, float scale) {
	vec3 blend = abs(wnorm);
	blend = pow(blend, vec3(4.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	vec3 tx = texture(tex, wpos.zy * scale).rgb;
	vec3 ty = texture(tex, wpos.xz * scale).rgb;
	vec3 tz = texture(tex, wpos.xy * scale).rgb;
	return tx * blend.x + ty * blend.y + tz * blend.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 base_uv = UV * (uv_scale * 6.0);
	vec3 wall_col = texture(wall_albedo_tex, base_uv).rgb;
	vec3 wall_n = texture(wall_normal_tex, base_uv).rgb;

	vec3 mask_val = texture(zone_mask_tex, UV).rgb;
	float trim_mask = clamp(mask_val.g, 0.0, 1.0);
	float win_mask = clamp(mask_val.b, 0.0, 1.0);

	// World-space triplanar grime + stronger accumulation near lower building base
	float grime_raw = sample_triplanar(grime_noise_tex, v_world_pos, v_world_normal, grime_scale).r;
	float low_zone = (1.0 - clamp(max(v_world_pos.y, 0.0) / max(base_height_span, 0.01), 0.0, 1.0)) * base_height_bias;
	float grime_factor = clamp((smoothstep(0.35, 0.8, grime_raw) + low_zone) * grime_strength * (1.0 - win_mask * 0.8), 0.0, 1.0);

	vec3 base_albedo = mix(wall_col, trim_color, trim_mask);
	base_albedo = mix(base_albedo, window_color, win_mask);

	ALBEDO = mix(base_albedo, grime_color, grime_factor);

	float base_rough = mix(wall_roughness, trim_roughness, trim_mask);
	base_rough = mix(base_rough, window_roughness, win_mask);
	ROUGHNESS = mix(base_rough, 0.90, grime_factor);

	float base_metal = mix(0.0, trim_metallic, trim_mask) * (1.0 - win_mask);
	METALLIC = base_metal * (1.0 - grime_factor * 0.7);

	NORMAL_MAP = wall_n;
	NORMAL_MAP_DEPTH = mix(0.85, 0.35, grime_factor);
	EMISSION = window_emission * win_mask * (1.0 - grime_factor * 0.6);
}
