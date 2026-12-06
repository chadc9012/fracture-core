// The owner's shoreline & wet-sand terrain shader, as he sent it (Dec 6, docs/reference/coast-code-dec6/1-…):
// underwater seabed → dark glossy wet shore (roughness 0.12) → matte dry sand (0.88) → grass / rock, from height over
// water_level, with the swash pulsing up the slope.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float water_level : hint_range(-100.0, 100.0) = 0.0;
uniform float wet_band_height : hint_range(0.1, 6.0) = 1.35;
uniform float dry_sand_height : hint_range(0.5, 25.0) = 5.5;
uniform float grass_blend_range : hint_range(0.5, 15.0) = 3.0;
uniform float wash_amplitude : hint_range(0.0, 1.0) = 0.25;
uniform float wash_speed : hint_range(0.0, 4.0) = 1.15;

uniform vec3 seabed_albedo : source_color = vec3(0.42, 0.36, 0.26);
uniform vec3 dry_sand_albedo : source_color = vec3(0.84, 0.74, 0.54);
uniform vec3 wet_sand_tint : source_color = vec3(0.46, 0.42, 0.36);
uniform vec3 grass_albedo : source_color = vec3(0.24, 0.34, 0.17);
uniform vec3 rock_albedo : source_color = vec3(0.28, 0.27, 0.25);

uniform sampler2D sand_normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float uv_scale : hint_range(0.02, 2.0) = 0.18;
uniform float slope_rock_threshold : hint_range(0.1, 1.0) = 0.62;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 world_uv = v_world_pos.xz * uv_scale;

	// Dynamic tidal/wave swash offset along shoreline
	float swash = sin(TIME * wash_speed + v_world_pos.x * 0.12 + v_world_pos.z * 0.09) * wash_amplitude;
	float h_above_water = v_world_pos.y - (water_level + swash);

	// 1. Wetness mask: 1.0 underwater & in swash zone, fading smoothly to 0.0 on dry sand
	float wetness = 1.0 - smoothstep(-0.15, wet_band_height, h_above_water);

	// 2. Sand color: blend seabed -> dry sand -> darkened wet sand
	vec3 base_sand = mix(seabed_albedo, dry_sand_albedo, smoothstep(-1.2, 0.4, h_above_water));
	vec3 sand_col = mix(base_sand, base_sand * wet_sand_tint * 1.45, wetness);

	// 3. Upper terrain transition from dry sand to coastal grass/soil
	float grass_mask = smoothstep(dry_sand_height, dry_sand_height + grass_blend_range, h_above_water);
	vec3 ground_col = mix(sand_col, grass_albedo, grass_mask);

	// 4. Steep cliff/headland rock mask from world normal Y
	float rock_mask = 1.0 - smoothstep(slope_rock_threshold - 0.12, slope_rock_threshold + 0.08, v_world_normal.y);
	ALBEDO = mix(ground_col, rock_albedo, rock_mask);

	// 5. Roughness: glossy wet sand (0.12) vs matte dry sand (0.88) vs grass/rock
	float sand_rough = mix(0.88, 0.12, wetness);
	float ground_rough = mix(sand_rough, 0.85, grass_mask);
	ROUGHNESS = mix(ground_rough, 0.78, rock_mask);
	SPECULAR = mix(0.5, 0.78, wetness * (1.0 - rock_mask));

	// 6. Micro-ripple & rock normal maps (flatten sand ripples slightly where water film sits)
	vec3 sand_n = texture(sand_normal_map, world_uv).rgb;
	vec3 rock_n = texture(rock_normal_map, world_uv * 0.65).rgb;
	NORMAL_MAP = mix(sand_n, rock_n, rock_mask);
	NORMAL_MAP_DEPTH = mix(mix(0.85, 0.35, wetness), 1.15, rock_mask);
}
