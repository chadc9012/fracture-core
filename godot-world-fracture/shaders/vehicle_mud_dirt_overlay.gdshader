// The owner's vehicle mud / dirt overlay, as he sent it (Dec 6).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 base_color : source_color = vec3(0.24, 0.28, 0.34);
uniform vec3 dirt_color : source_color = vec3(0.22, 0.16, 0.10);
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.25;
uniform float dirt_height_falloff : hint_range(0.2, 5.0) = 1.6;
uniform float metallic_base : hint_range(0.0, 1.0) = 0.65;
uniform float roughness_base : hint_range(0.05, 1.0) = 0.28;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float height_mask = 1.0 - clamp(max(v_local_pos.y, 0.0) / dirt_height_falloff, 0.0, 1.0);
	float d = clamp(dirt_amount * mix(0.45, 1.25, height_mask), 0.0, 1.0);

	ALBEDO = mix(base_color, dirt_color, d);
	METALLIC = mix(metallic_base, 0.0, d);
	ROUGHNESS = mix(roughness_base, 0.90, d);
}
