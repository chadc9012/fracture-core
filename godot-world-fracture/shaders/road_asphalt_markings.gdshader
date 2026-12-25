shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D asphalt_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D marking_mask_tex : filter_linear_mipmap, repeat_enable;
uniform bool use_marking_texture = false;

uniform vec3 asphalt_base_color : source_color = vec3(0.14, 0.15, 0.17);
uniform vec3 worn_track_color : source_color = vec3(0.10, 0.11, 0.12);
uniform vec3 marking_color : source_color = vec3(0.86, 0.84, 0.78);

uniform float length_tile : hint_range(0.05, 5.0) = 0.25;
uniform float noise_scale : hint_range(0.05, 5.0) = 0.65;
uniform float wear_strength : hint_range(0.0, 1.0) = 0.55;
uniform float marking_wear : hint_range(0.0, 1.0) = 0.35;

uniform float rough_asphalt_min : hint_range(0.2, 1.0) = 0.62;
uniform float rough_asphalt_max : hint_range(0.3, 1.0) = 0.92;
uniform float rough_marking : hint_range(0.2, 1.0) = 0.76;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.15;

// Procedural lane stripes across UV.x (0..1 road width) and repeating dashes along UV.y
float procedural_markings(vec2 uv) {
	float edge_l = smoothstep(0.06, 0.072, uv.x) * (1.0 - smoothstep(0.082, 0.094, uv.x));
	float edge_r = smoothstep(0.906, 0.918, uv.x) * (1.0 - smoothstep(0.928, 0.94, uv.x));

	// Double center line around UV.x = 0.5
	float center_a = smoothstep(0.478, 0.484, uv.x) * (1.0 - smoothstep(0.490, 0.496, uv.x));
	float center_b = smoothstep(0.504, 0.510, uv.x) * (1.0 - smoothstep(0.516, 0.522, uv.x));

	// Dashed lane dividers at UV.x = 0.29 and 0.71
	float dash_cycle = fract(uv.y * 0.12);
	float dash_on = step(dash_cycle, 0.55);
	float lane_l = smoothstep(0.284, 0.290, uv.x) * (1.0 - smoothstep(0.296, 0.302, uv.x)) * dash_on;
	float lane_r = smoothstep(0.698, 0.704, uv.x) * (1.0 - smoothstep(0.710, 0.716, uv.x)) * dash_on;

	return clamp(edge_l + edge_r + center_a + center_b + lane_l + lane_r, 0.0, 1.0);
}

void fragment() {
	vec2 road_uv = vec2(UV.x, UV.y * length_tile);
	vec2 noise_uv = vec2(UV.x * 4.0, UV.y * length_tile * noise_scale);

	float n_val = texture(wear_noise_tex, noise_uv).r;
	vec3 n_map = texture(asphalt_normal_tex, road_uv * vec2(2.0, 4.0)).rgb;

	// Subtle wheel-track band variation across road width
	float track_l = exp(-pow((UV.x - 0.19) / 0.055, 2.0));
	float track_r = exp(-pow((UV.x - 0.81) / 0.055, 2.0));
	float track_mask = clamp((track_l + track_r) * wear_strength * smoothstep(0.25, 0.75, n_val), 0.0, 1.0);

	float raw_mark = use_marking_texture ? texture(marking_mask_tex, UV).r : procedural_markings(UV);
	float weathered_mark = clamp(raw_mark * (1.0 - marking_wear * smoothstep(0.55, 0.95, n_val)), 0.0, 1.0);

	vec3 road_col = mix(asphalt_base_color, worn_track_color, track_mask);
	road_col *= mix(0.88, 1.12, n_val);

	ALBEDO = mix(road_col, marking_color, weathered_mark);

	float base_rough = mix(rough_asphalt_max, rough_asphalt_min, clamp(track_mask + (1.0 - n_val) * 0.25, 0.0, 1.0));
	ROUGHNESS = mix(base_rough, rough_marking, weathered_mark);
	METALLIC = 0.0;

	NORMAL_MAP = n_map;
	NORMAL_MAP_DEPTH = normal_strength * (1.0 - weathered_mark * 0.45);
}
